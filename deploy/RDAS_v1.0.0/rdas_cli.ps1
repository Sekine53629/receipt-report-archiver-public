#!/usr/bin/env pwsh
# RDAS CLI v1.0.0 - Receipt Document Archive System
# 対話形式のアーカイブ管理CLI（単独ファイル版）
#
# 使用方法:
#   .\rdas_cli.ps1                 # 対話メニュー
#   .\rdas_cli.ps1 -Setup          # 初期設定
#   .\rdas_cli.ps1 -Preview        # プレビュー
#   .\rdas_cli.ps1 -Archive        # アーカイブ実行
#   .\rdas_cli.ps1 -Extract        # ZIP解凍
#   .\rdas_cli.ps1 -UseDesktop     # デスクトップテストモード

param(
    [switch]$Setup,           # 初期設定モード
    [switch]$Archive,         # アーカイブ実行
    [switch]$Preview,         # プレビューモード
    [switch]$Extract,         # ZIP解凍
    [switch]$Config,          # 設定確認・編集
    [switch]$Help,            # ヘルプ表示
    [string]$InputPath,       # 入力フォルダ指定
    [switch]$UseDesktop,      # デスクトップテストモード
    [switch]$Silent           # サイレントモード
)

# Encoding
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

# Paths - スクリプトと同じディレクトリにconfigフォルダを作成
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
if ([string]::IsNullOrEmpty($ScriptDir)) {
    $ScriptDir = Get-Location
}
$ConfigDir = Join-Path $ScriptDir "config"
$UserConfigFile = Join-Path $ConfigDir "user_config.json"

#region ========== File Renamer Core ==========

$EraData = @{
    "1" = @{ Short="M"; StartYear=1868 }
    "2" = @{ Short="T"; StartYear=1912 }
    "3" = @{ Short="S"; StartYear=1926 }
    "4" = @{ Short="H"; StartYear=1989 }
    "5" = @{ Short="R"; StartYear=2019 }
}

$PayerData = @{ "1"="Shaho"; "2"="Kokuho"; "3"="Rosai" }

$DocData = @{
    "tgft"="TozaguchiNotice"; "henr"="HenreiDetail"; "zogn"="ZogenNotice"
    "fmei"="FurikomiDetail"; "fixf"="SeikakuteiStatus"; "skkg"="ShikakuResult"
    "sakr"="SaishinsaResult"; "sast"="SaishinsaAdjust"; "shst"="TogoAdjust"
    "tttr"="TogoNotice"; "dskr"="CertReceipt"; "hsst"="PaymentRecord"
    "edbn"="EdabanResult"; "chng"="TeiseiConfirm"; "fggk"="FurikomiTotal"
    "hjry"="OnlineReceipt"; "hasp"="AspResult"; "pjry"="SendDataSummary"
    "uasp"="UketukeResult"; "uket"="UketukeError"; "rrbs"="RenrakuDoc"
    "kasp"="OnlineTestResult"; "skks"="ShikakuResultSai"
}

$CategoryData = @{
    "pjry"="01_レセプト"; "hasp"="01_レセプト"; "uasp"="01_レセプト"
    "kasp"="01_レセプト"; "hjry"="01_レセプト"
    "fixf"="02_請求確定状況"
    "fmei"="03_振込額明細"; "fggk"="03_振込額明細"
    "tgft"="08_振込通知書"
    "zogn"="04_増減点連絡書"
    "henr"="05_返戻内訳書"
    "shst"="06_突合点検結果"; "tttr"="06_突合点検結果"
    "skkg"="07_資格確認結果"; "skks"="07_資格確認結果"; "edbn"="07_資格確認結果"
    "sast"="10_過誤再審査"; "sakr"="10_過誤再審査"
    "chng"="99_その他"; "dskr"="12_電子証明書領収書"
    "hsst"="11_支払調書"; "uket"="99_その他"; "rrbs"="99_その他"
    # 特殊形式
    "dokuji"="99_その他"; "snkst"="99_その他"; "kago"="10_過誤再審査"; "kouki"="10_過誤再審査"
}

function Parse-ReceiptFileName {
    param([string]$fn)
    $r = @{ Original=$fn; Valid=$false; SubId=""; DocId=""; DocName=""
            PayerCd=""; PayerNm=""; PrefCd=""; PointTbl=""
            PharmCd=""; BillYr=0; BillMo=0; DispYr=0; DispMo=0
            Ext=""; PdfPre=""; DateFmt=""; SpecialType="" }

    $base = [IO.Path]::GetFileNameWithoutExtension($fn)
    $r.Ext = [IO.Path]::GetExtension($fn)

    # プレフィックス除去 (03_, 04_, 05_, 33_, 57_, 58_, 89_, 90_ など)
    $cleanBase = $base
    if ($base -match "^(\d{2}_)(.+)$") {
        $r.PdfPre = $Matches[1]
        $cleanBase = $Matches[2]
    }

    # Pattern 1: PDF/CSV seireki long format (MT/RTtgft1044514562620250900)
    if ($cleanBase -match "^([A-Z]{2})([a-z]{4})(\d)(\d{2})(\d)(\d{7})(\d{6})(\d{3})$") {
        $r.SubId=$Matches[1]; $r.DocId=$Matches[2]; $r.PayerCd=$Matches[3]
        $r.PrefCd=$Matches[4]; $r.PointTbl=$Matches[5]; $r.PharmCd=$Matches[6]
        $ym=$Matches[7]; $r.DateFmt="seireki"
        $r.BillYr=[int]$ym.Substring(0,4); $r.BillMo=[int]$ym.Substring(4,2)
        $bd=Get-Date -Year $r.BillYr -Month $r.BillMo -Day 1
        $dd=$bd.AddMonths(-1); $r.DispYr=$dd.Year; $r.DispMo=$dd.Month; $r.Valid=$true
    }
    # Pattern 2: CSV wareki (MThenr1044514562650706)
    if (-not $r.Valid -and $cleanBase -match "^([A-Z]{2})([a-z]{4})(\d)(\d{2})(\d)(\d{7})(\d)(\d{2})(\d{2})$") {
        $r.SubId=$Matches[1]; $r.DocId=$Matches[2]; $r.PayerCd=$Matches[3]
        $r.PrefCd=$Matches[4]; $r.PointTbl=$Matches[5]; $r.PharmCd=$Matches[6]
        $ec=$Matches[7]; $yj=[int]$Matches[8]; $mo=[int]$Matches[9]; $r.DateFmt="wareki"
        if ($EraData.ContainsKey($ec)) {
            $e=$EraData[$ec]; $r.BillYr=$e.StartYear+$yj-1; $r.BillMo=$mo
            $bd=Get-Date -Year $r.BillYr -Month $r.BillMo -Day 1
            $dd=$bd.AddMonths(-1); $r.DispYr=$dd.Year; $r.DispMo=$dd.Month; $r.Valid=$true
        }
    }
    # Pattern 3: CSV seireki (edbn/skkg/skks)
    if (-not $r.Valid -and $cleanBase -match "^([A-Z]{2})(edbn|skkg|skks)(\d{1})(\d{2})(\d{7})(\d{6})$") {
        $r.SubId=$Matches[1]; $r.DocId=$Matches[2]; $r.PayerCd=$Matches[3]
        $r.PrefCd=$Matches[4]; $r.PointTbl="4"; $r.PharmCd=$Matches[5]
        $ym=$Matches[6]; $r.DateFmt="seireki_ym"
        $r.BillYr=[int]$ym.Substring(0,4); $r.BillMo=[int]$ym.Substring(4,2)
        $bd=Get-Date -Year $r.BillYr -Month $r.BillMo -Day 1
        $dd=$bd.AddMonths(-1); $r.DispYr=$dd.Year; $r.DispMo=$dd.Month; $r.Valid=$true
    }
    # Pattern 4: CSV nodate
    if (-not $r.Valid -and $cleanBase -match "^([A-Z]{2})([a-z]{4})(\d{1})(\d{2})(\d{1})(\d{7})(\d{3})$") {
        $r.SubId=$Matches[1]; $r.DocId=$Matches[2]; $r.PayerCd=$Matches[3]
        $r.PrefCd=$Matches[4]; $r.PointTbl=$Matches[5]; $r.PharmCd=$Matches[6]
        $r.DateFmt="nodate"; $today=Get-Date
        $r.BillYr=$today.Year; $r.BillMo=$today.Month
        $r.DispYr=$today.Year; $r.DispMo=$today.Month; $r.Valid=$true
    }
    # Pattern 5: CSV extended
    if (-not $r.Valid -and $cleanBase -match "^([A-Z]{2})([a-z]{4})(\d{1})(\d{2})(\d{1})(\d{7})(\d{2})(\d{3})(\d{3})$") {
        $r.SubId=$Matches[1]; $r.DocId=$Matches[2]; $r.PayerCd=$Matches[3]
        $r.PrefCd=$Matches[4]; $r.PointTbl=$Matches[5]; $r.PharmCd=$Matches[6]
        $r.DateFmt="nodate"; $today=Get-Date
        $r.BillYr=$today.Year; $r.BillMo=$today.Month
        $r.DispYr=$today.Year; $r.DispMo=$today.Month; $r.Valid=$true
    }

    # Pattern 6: DOKUJI形式 (DOKUJI001_202502_0143041812_医療機関等へのお知らせ.pdf)
    if (-not $r.Valid -and $base -match "^DOKUJI\d+_(\d{4})(\d{2})_(\d{10})_(.+)$") {
        $r.BillYr=[int]$Matches[1]; $r.BillMo=[int]$Matches[2]
        $r.PharmCd=$Matches[3]; $r.DocName=$Matches[4]
        $r.DocId="dokuji"; $r.SpecialType="DOKUJI"; $r.DateFmt="seireki_ym"
        $bd=Get-Date -Year $r.BillYr -Month $r.BillMo -Day 1
        $dd=$bd.AddMonths(-1); $r.DispYr=$dd.Year; $r.DispMo=$dd.Month; $r.Valid=$true
    }
    # Pattern 7: SNKST形式 (SNKST0063_202502_0143041812_20250228224639_764.PDF)
    if (-not $r.Valid -and $base -match "^SNKST\d+_(\d{4})(\d{2})_(\d{10})_\d+_\d+$") {
        $r.BillYr=[int]$Matches[1]; $r.BillMo=[int]$Matches[2]
        $r.PharmCd=$Matches[3]; $r.DocId="snkst"; $r.DocName="審査支払通知"
        $r.SpecialType="SNKST"; $r.DateFmt="seireki_ym"
        $bd=Get-Date -Year $r.BillYr -Month $r.BillMo -Day 1
        $dd=$bd.AddMonths(-1); $r.DispYr=$dd.Year; $r.DispMo=$dd.Month; $r.Valid=$true
    }
    # Pattern 8: 過誤再審査結果通知書 (0143041812_00000000P05101過誤再審査結果通知書20250301002402.pdf)
    if (-not $r.Valid -and $base -match "^(\d{10})_\d+P\d+(.+?)(\d{4})(\d{2})(\d{2})\d+$") {
        $r.PharmCd=$Matches[1]; $r.DocName=$Matches[2]
        $r.BillYr=[int]$Matches[3]; $r.BillMo=[int]$Matches[4]
        $r.DocId="kago"; $r.SpecialType="KAGO"; $r.DateFmt="seireki_ymd"
        $bd=Get-Date -Year $r.BillYr -Month $r.BillMo -Day 1
        $dd=$bd.AddMonths(-1); $r.DispYr=$dd.Year; $r.DispMo=$dd.Month; $r.Valid=$true
    }
    # Pattern 9: 後期高齢者過誤調整 (0143041812_P05201後期高齢者過誤調整結果通知書_医療機関用20250301003019.pdf)
    if (-not $r.Valid -and $base -match "^(\d{10})_P\d+(.+?)(\d{4})(\d{2})(\d{2})\d+$") {
        $r.PharmCd=$Matches[1]; $r.DocName=$Matches[2]
        $r.BillYr=[int]$Matches[3]; $r.BillMo=[int]$Matches[4]
        $r.DocId="kouki"; $r.SpecialType="KOUKI"; $r.DateFmt="seireki_ymd"
        $bd=Get-Date -Year $r.BillYr -Month $r.BillMo -Day 1
        $dd=$bd.AddMonths(-1); $r.DispYr=$dd.Year; $r.DispMo=$dd.Month; $r.Valid=$true
    }
    # Pattern 10: 国保独自形式 増減点返戻通知書Z形式 (0143041531_00000000Z00601増減点返戻通知書20230930152646.pdf)
    if (-not $r.Valid -and $base -match "^(\d{10})_\d+Z\d+(.+?)(\d{4})(\d{2})(\d{2})\d+$") {
        $r.PharmCd=$Matches[1]; $r.DocName=$Matches[2]
        $r.BillYr=[int]$Matches[3]; $r.BillMo=[int]$Matches[4]
        $r.DocId="zogn"; $r.SpecialType="KOKUHO_Z"; $r.DateFmt="seireki_ymd"
        $r.PayerCd="2"  # 国保独自形式
        $bd=Get-Date -Year $r.BillYr -Month $r.BillMo -Day 1
        $dd=$bd.AddMonths(-1); $r.DispYr=$dd.Year; $r.DispMo=$dd.Month; $r.Valid=$true
    }
    # Pattern 11: 労災レセプト RMT/RRT + r付きDocId (RMTfggkr01438684, RMTtgftr01438684, RRTfmeir01438684)
    # fmeir=振込額明細(fmei), fggkr=振込額合計(fggk), tgftr=振込通知書(tgft)
    # 年月情報なし → DispMo=0で「その他」フォルダ行き
    if (-not $r.Valid -and $cleanBase -match "^([A-Z]{3})([a-z]{4})r(\d{2})(\d{7})$") {
        $r.SubId=$Matches[1]; $r.DocId=$Matches[2]; $r.PrefCd=$Matches[3]; $r.PharmCd=$Matches[4]
        $r.PayerCd="3"  # RMT/RRT両方とも労災
        $r.DateFmt="nodate"; $r.SpecialType="ROUSAI_NODATE"
        $r.BillYr=0; $r.BillMo=0
        $r.DispYr=0; $r.DispMo=0; $r.Valid=$true
    }
    # Pattern 12: RT + hasp + 日時形式 (RThasp2014304153120240508154744)
    if (-not $r.Valid -and $cleanBase -match "^([A-Z]{2})(hasp)(\d)(\d{10})(\d{4})(\d{2})(\d{2})\d+$") {
        $r.SubId=$Matches[1]; $r.DocId=$Matches[2]; $r.PayerCd=$Matches[3]
        $r.PharmCd=$Matches[4]
        $r.BillYr=[int]$Matches[5]; $r.BillMo=[int]$Matches[6]
        $r.DateFmt="seireki_ymd"; $r.SpecialType="HASP"
        $bd=Get-Date -Year $r.BillYr -Month $r.BillMo -Day 1
        $dd=$bd.AddMonths(-1); $r.DispYr=$dd.Year; $r.DispMo=$dd.Month; $r.Valid=$true
    }

    # Pattern 13: 労災タイムスタンプ形式 30文字 (ARTfixfr0140599220230609181251.csv)
    # Format: {SubID2-3}{DocID4-5}{PharmCode8}{YYYYMMDDhhmmss14}
    # Note: 労災 DocID can have optional 'r' suffix (fixfr, fmeir, etc)
    # Note: 労災 PharmCode is 8 digits (not 10 like 社保/国保)
    if (-not $r.Valid -and $cleanBase -match "^([A-Z]{2,3})([a-z]{4,5})(\d{8})(\d{14})$") {
        $r.SubId=$Matches[1]; $r.DocId=$Matches[2]; $r.PharmCd=$Matches[3]
        $r.PayerCd="3"  # 労災
        $timestamp=$Matches[4]
        $r.BillYr=[int]$timestamp.Substring(0,4); $r.BillMo=[int]$timestamp.Substring(4,2)
        $r.DateFmt="seireki_timestamp"; $r.SpecialType="ROUSAI_TIMESTAMP"
        $bd=Get-Date -Year $r.BillYr -Month $r.BillMo -Day 1
        $dd=$bd.AddMonths(-1); $r.DispYr=$dd.Year; $r.DispMo=$dd.Month; $r.Valid=$true
    }

    # Pattern 14: タイムスタンプ形式 31文字 (RTfixf2014294351320230208165259.csv)
    # Format: {SubID2}{DocID4}{Payer1}{PharmCode10}{YYYYMMDDhhmmss14}
    if (-not $r.Valid -and $cleanBase -match "^([A-Z]{2})([a-z]{4})(\d)(\d{10})(\d{14})$") {
        $r.SubId=$Matches[1]; $r.DocId=$Matches[2]; $r.PayerCd=$Matches[3]
        $r.PharmCd=$Matches[4]
        $timestamp=$Matches[5]
        $r.BillYr=[int]$timestamp.Substring(0,4); $r.BillMo=[int]$timestamp.Substring(4,2)
        $r.DateFmt="seireki_timestamp"; $r.SpecialType="TIMESTAMP"
        $bd=Get-Date -Year $r.BillYr -Month $r.BillMo -Day 1
        $dd=$bd.AddMonths(-1); $r.DispYr=$dd.Year; $r.DispMo=$dd.Month; $r.Valid=$true
    }

    # Pattern 15: 労災簡略形式 16文字 (AMTfggkr01405992.csv)
    # Format: {SubID}{DocID4-5}{PharmCode8} (日付なし)
    # Note: 労災 DocID can have optional 'r' suffix (fggkr, tgftr, etc)
    if (-not $r.Valid -and $cleanBase -match "^([A-Z]{2,3})([a-z]{4,5})(\d{8})$") {
        $r.SubId=$Matches[1]; $r.DocId=$Matches[2]; $r.PharmCd=$Matches[3]
        $r.PayerCd="3"  # 労災
        $r.DateFmt="nodate"; $r.SpecialType="ROUSAI_SHORT"
        $r.BillYr=0; $r.BillMo=0
        $r.DispYr=0; $r.DispMo=0; $r.Valid=$true
    }

    # Pattern 16: 特殊形式 24文字 (RTRW01429435135000000000.pdf)
    # Format: {SubID}{UnknownCode}{PharmCode?}{Padding?}
    if (-not $r.Valid -and $cleanBase -match "^([A-Z]{2})([A-Z]{2})(\d{20})$") {
        $r.SubId=$Matches[1]; $r.DocId="unknown"; $r.PharmCd=$Matches[3].Substring(0,11)
        $r.PayerCd="2"  # 推定国保 (RT prefix)
        $r.DateFmt="nodate"; $r.SpecialType="UNKNOWN_24"
        $r.DocName=$Matches[2]  # RW, SR, ZG等
        $r.BillYr=0; $r.BillMo=0
        $r.DispYr=0; $r.DispMo=0; $r.Valid=$true
    }

    # Pattern 17: アンダースコア区切り形式 (SNTST0407_202409_0142943513_20241021141522_740.PDF)
    # Format: {Code}_{YYYYMM6}_{PharmCode10}_{Timestamp14}_{Seq}
    # Note: 再審査分の資格確認結果連絡書
    if (-not $r.Valid -and $cleanBase -match "^([A-Z]+\d+)_(\d{6})_(\d{10})_(\d{14})_(\d+)$") {
        $code=$Matches[1]
        $yyyymm=$Matches[2]
        $r.PharmCd=$Matches[3]
        $timestamp=$Matches[4]
        $seq=$Matches[5]

        # 再審査分の資格確認結果連絡書として処理
        $r.SubId=$code
        $r.DocId="skks"  # 資格確認結果・再審査
        $r.PayerCd="0"  # 判定不可（フォルダ名から判定）

        # YYYYMMから年月を取得
        $r.BillYr=[int]$yyyymm.Substring(0,4)
        $r.BillMo=[int]$yyyymm.Substring(4,2)
        $r.DateFmt="seireki_ym"; $r.SpecialType="UNDERSCORE"
        $bd=Get-Date -Year $r.BillYr -Month $r.BillMo -Day 1
        $dd=$bd.AddMonths(-1); $r.DispYr=$dd.Year; $r.DispMo=$dd.Month; $r.Valid=$true
    }

    if ($r.Valid) {
        if ($DocData.ContainsKey($r.DocId)) { $r.DocName=$DocData[$r.DocId] }
        if ($PayerData.ContainsKey($r.PayerCd)) { $r.PayerNm=$PayerData[$r.PayerCd] }
    }
    return $r
}

function Get-JapaneseLabels {
    param([hashtable]$p)
    $labels = @{ Payer=""; Doc=""; Era=""; EraYear=0 }

    switch ($p.PayerCd) {
        "1" { $labels.Payer = "社保" }
        "2" { $labels.Payer = "国保" }
        "3" { $labels.Payer = "労災" }
    }

    $docMap = @{
        "tgft"="当座口振込通知書"; "henr"="返戻内訳書"; "zogn"="増減点連絡書"
        "fmei"="振込額明細"; "fixf"="請求確定状況"; "skkg"="資格確認結果"
        "sakr"="再審査結果"; "sast"="支払調整通知"; "shst"="突合調整通知"
        "tttr"="突合連絡"; "edbn"="枝番特定"; "chng"="訂正内容"
        "fggk"="振込合計"; "hjry"="受領書"; "hasp"="ASP結果"
        "pjry"="送信集計"; "uasp"="受付結果"; "kasp"="確認試験"; "skks"="資格再審"
        "dskr"="電子証明書"; "hsst"="支払調書"; "uket"="受付エラー"; "rrbs"="連絡文書"
        # 特殊形式
        "dokuji"="独自通知"; "snkst"="審査支払通知"; "kago"="過誤再審査"; "kouki"="後期高齢者"
    }
    if ($docMap.ContainsKey($p.DocId)) { $labels.Doc = $docMap[$p.DocId] }
    elseif ($p.DocName) { $labels.Doc = $p.DocName }
    else { $labels.Doc = $p.DocId }

    $dyj = $p.DispYr - 2018
    if ($dyj -lt 1) { $dyj = $p.DispYr - 1988; $labels.Era = "平成" }
    else { $labels.Era = "令和" }
    $labels.EraYear = $dyj

    return $labels
}

# 13進数変換（0-9, A, B, C）
function ConvertTo-Base13 {
    param([int]$num)
    if ($num -eq 0) { return "0" }
    $chars = "0123456789ABC"
    $result = ""
    while ($num -gt 0) {
        $result = $chars[$num % 13] + $result
        $num = [Math]::Floor($num / 13)
    }
    return $result
}

function Get-NewFileName {
    param([hashtable]$p, [string]$sc, [string]$sn, [DateTime]$dt = (Get-Date), [int]$seqNum = 0)
    if (-not $p.Valid) { return $null }
    $labels = Get-JapaneseLabels -p $p
    $dts = $dt.ToString("yyyyMMdd")

    # 年月情報がない場合（労災等）は13進数連番を付与
    if ($p.DispYr -eq 0 -or $p.DispMo -eq 0) {
        $payerLabel = if ($labels.Payer) { "_$($labels.Payer)" } else { "" }
        $seq13 = ConvertTo-Base13 -num $seqNum
        return "{0}_{1}_{2}{3}_{4}_その他_{5}{6}" -f $dts,$sc,$sn,$payerLabel,$labels.Doc,$seq13,$p.Ext
    }

    # 特殊形式の場合は簡略化したファイル名
    if ($p.SpecialType) {
        $payerLabel = if ($labels.Payer) { "_$($labels.Payer)" } else { "" }
        return "{0}_{1}_{2}{3}_{4}_{5}{6:D2}年{7:D2}月{8}" -f $dts,$sc,$sn,$payerLabel,$labels.Doc,$labels.Era,$labels.EraYear,$p.DispMo,$p.Ext
    }

    return "{0}_{1}_{2}_{3}_{4}_{5}{6:D2}年{7:D2}月調剤分{8}" -f $dts,$sc,$sn,$labels.Payer,$labels.Doc,$labels.Era,$labels.EraYear,$p.DispMo,$p.Ext
}

function Get-FiscalPeriod {
    param([int]$year, [int]$month)
    if ($month -ge 2 -and $month -le 7) {
        return @{ FiscalYear=$year; Semester="H1"; SemesterLabel="上期"; YearMonth="{0:D4}{1:D2}" -f $year,$month }
    } else {
        $fy = if ($month -eq 1) { $year - 1 } else { $year }
        return @{ FiscalYear=$fy; Semester="H2"; SemesterLabel="下期"; YearMonth="{0:D4}{1:D2}" -f $year,$month }
    }
}

function Get-CategoryFolder {
    param([string]$docId)
    if ($CategoryData.ContainsKey($docId)) { return $CategoryData[$docId] }
    return "99_その他"
}

#endregion

#region ========== Directory Structure Functions ==========

function Get-WarekiYear {
    param([int]$year)
    $reiwaStart = 2019
    if ($year -ge $reiwaStart) {
        return @{ Era = "令和"; EraYear = $year - $reiwaStart + 1 }
    } else {
        return @{ Era = "平成"; EraYear = $year - 1988 }
    }
}

function Get-PayerFolder {
    # 支払機関コードからフォルダ名を取得
    param([string]$payerCd)

    switch ($payerCd) {
        "1" { return "01_社保" }
        "2" { return "02_国保" }
        "3" { return "03_労災" }
        default { return "99_その他" }
    }
}

function Get-GyomuPath {
    # 業務連絡タイプ: 令和6年/1月/01_社保, 02_国保, 03_労災
    param([int]$year, [int]$month, [string]$payerCd, [string]$baseFolder)

    $payerFolder = Get-PayerFolder -payerCd $payerCd

    # 年月情報がない場合は「その他」フォルダ直下
    if ($year -eq 0 -or $month -eq 0) {
        return Join-Path $baseFolder (Join-Path "その他" $payerFolder)
    }

    $wareki = Get-WarekiYear -year $year
    $yearFolder = "$($wareki.Era)$($wareki.EraYear)年"
    $monthFolder = if ($month -ge 1 -and $month -le 12) { "{0}月" -f $month } else { "その他" }

    return Join-Path $baseFolder (Join-Path $yearFolder (Join-Path $monthFolder $payerFolder))
}

function Get-KessanPath {
    # 決算期タイプ: 2024H1_上期/202402/カテゴリ/01_社保
    param([int]$year, [int]$month, [string]$docId, [string]$payerCd, [string]$baseFolder)

    $category = Get-CategoryFolder -docId $docId
    $payerFolder = Get-PayerFolder -payerCd $payerCd

    # 年月情報がない場合は「その他」フォルダ直下
    if ($year -eq 0 -or $month -eq 0) {
        return Join-Path $baseFolder (Join-Path "その他" (Join-Path $category $payerFolder))
    }

    $fiscal = Get-FiscalPeriod -year $year -month $month
    $periodFolder = "$($fiscal.FiscalYear)$($fiscal.Semester)_$($fiscal.SemesterLabel)"
    $yearMonthFolder = $fiscal.YearMonth

    return Join-Path $baseFolder (Join-Path $periodFolder (Join-Path $yearMonthFolder (Join-Path $category $payerFolder)))
}

function Get-OutputPath {
    param(
        [string]$structure,  # "gyomu" or "kessan"
        [int]$year,
        [int]$month,
        [string]$docId,
        [string]$payerCd,
        [string]$baseFolder
    )

    if ($structure -eq "kessan") {
        return Get-KessanPath -year $year -month $month -docId $docId -payerCd $payerCd -baseFolder $baseFolder
    } else {
        # デフォルト: 業務連絡タイプ
        return Get-GyomuPath -year $year -month $month -payerCd $payerCd -baseFolder $baseFolder
    }
}

# 本部提出用ファイル（Boxアップローダー提出用）かどうか判定
function Test-BoxUploadFile {
    param(
        [string]$docId,
        [string]$payerCd,
        [string]$ext
    )
    # PDFのみ対象
    if ($ext -notin @(".pdf", ".PDF")) { return $false }

    # dskr: 電子証明書領収書, tgft: 振込通知書, hsst: 支払調書 (PDF)
    # 社保・国保・労災すべて対象
    if ($docId -in @("dskr", "tgft", "hsst")) { return $true }

    return $false
}

#endregion

#region ========== UI Functions ==========

function Show-Banner {
    Write-Host ""
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "  RDAS - Receipt Document Archive System" -ForegroundColor Cyan
    Write-Host "  v1.0.0" -ForegroundColor DarkCyan
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host ""
}

function Show-Help {
    Show-Banner
    Write-Host "使用方法: .\rdas_cli.ps1 [オプション]" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "オプション:"
    Write-Host "  -Setup       初期設定ウィザード"
    Write-Host "  -Archive     ファイルをアーカイブ（実行）"
    Write-Host "  -Preview     アーカイブのプレビュー"
    Write-Host "  -Extract     ZIPファイルを解凍"
    Write-Host "  -Config      現在の設定を表示"
    Write-Host "  -UseDesktop  デスクトップテストモード"
    Write-Host "  -Help        このヘルプを表示"
    Write-Host ""
    Write-Host "例:"
    Write-Host "  .\rdas_cli.ps1 -Setup         # 初期設定"
    Write-Host "  .\rdas_cli.ps1 -Preview       # プレビュー"
    Write-Host "  .\rdas_cli.ps1 -Archive       # 実行"
    Write-Host "  .\rdas_cli.ps1 -UseDesktop -Archive  # デスクトップでテスト実行"
    Write-Host ""
}

function Read-UserInput {
    param([string]$Prompt, [string]$Default="", [switch]$Required)
    $dp = if ($Default) { "$Prompt [$Default]" } else { $Prompt }
    Write-Host "$dp : " -NoNewline -ForegroundColor Yellow
    $in = Read-Host
    if ([string]::IsNullOrWhiteSpace($in)) {
        if ($Default) { return $Default }
        if ($Required) {
            Write-Host "  [!] 入力が必要です" -ForegroundColor Red
            return Read-UserInput -Prompt $Prompt -Default $Default -Required
        }
    }
    return $in
}

function Read-YesNo {
    param([string]$Prompt, [bool]$Default=$true)
    $ds = if ($Default) { "Y/n" } else { "y/N" }
    Write-Host "$Prompt [$ds]: " -NoNewline -ForegroundColor Yellow
    $in = Read-Host
    if ([string]::IsNullOrWhiteSpace($in)) { return $Default }
    return $in -match '^[Yy]'
}

function Select-FromList {
    param([string]$Prompt, [array]$Options, [int]$Default=0)
    Write-Host ""; Write-Host $Prompt -ForegroundColor Yellow
    for ($i=0; $i -lt $Options.Count; $i++) {
        $m = if ($i -eq $Default) { "*" } else { " " }
        Write-Host "  $m [$($i+1)] $($Options[$i])"
    }
    Write-Host "選択 [1-$($Options.Count)]: " -NoNewline -ForegroundColor Yellow
    $in = Read-Host
    if ([string]::IsNullOrWhiteSpace($in)) { return $Default }
    $sel = [int]$in - 1
    if ($sel -ge 0 -and $sel -lt $Options.Count) { return $sel }
    return $Default
}

#endregion

#region ========== Config Functions ==========

function Get-UserConfig {
    if (Test-Path $UserConfigFile) {
        try { return Get-Content $UserConfigFile -Raw -Encoding UTF8 | ConvertFrom-Json }
        catch { return $null }
    }
    return $null
}

function Save-UserConfig {
    param($Config)
    if (-not (Test-Path $ConfigDir)) { New-Item -ItemType Directory -Path $ConfigDir -Force | Out-Null }
    $Config | ConvertTo-Json -Depth 10 | Out-File -FilePath $UserConfigFile -Encoding UTF8
    Write-Host "[OK] 設定を保存しました" -ForegroundColor Green
}

function Show-ConfigSummary {
    param($Config)
    $dirStructLabel = if ($Config.directory_structure -eq "kessan") { "決算期タイプ" } else { "業務連絡タイプ" }
    Write-Host ""
    Write-Host "┌─────────────────────────────────────┐" -ForegroundColor DarkGray
    Write-Host "│ 店舗: $($Config.store_code) - $($Config.store_name)" -ForegroundColor White
    Write-Host "│ 入力: $($Config.input_folder)" -ForegroundColor DarkGray
    Write-Host "│ 出力ルート: $($Config.output_root)" -ForegroundColor DarkGray
    Write-Host "│ システム用: $($Config.folder_name_system)" -ForegroundColor DarkGray
    Write-Host "│ ディレクトリ構成: $dirStructLabel" -ForegroundColor DarkGray
    Write-Host "│ 出力モード: $($Config.output_mode)" -ForegroundColor DarkGray
    Write-Host "│ ZIP自動解凍: $(if($Config.auto_extract_zip){'ON'}else{'OFF'})" -ForegroundColor DarkGray
    Write-Host "└─────────────────────────────────────┘" -ForegroundColor DarkGray
    Write-Host ""
}

#endregion

#region ========== Setup Wizard ==========

function Start-SetupWizard {
    Show-Banner
    Write-Host "初期設定ウィザード" -ForegroundColor Green
    Write-Host "─────────────────────────────────────"

    $config = Get-UserConfig
    if (-not $config) {
        $config = @{}
    } else {
        # PSCustomObjectをハッシュテーブルに変換（プロパティ追加を可能にする）
        $hash = @{}
        $config.PSObject.Properties | ForEach-Object { $hash[$_.Name] = $_.Value }
        $config = $hash
    }

    # Step 1: Store Info
    Write-Host ""
    Write-Host "[1/4] 店舗情報" -ForegroundColor Cyan
    $defCode = if ($config.store_code) { $config.store_code } else { "" }
    $defName = if ($config.store_name) { $config.store_name } else { "" }
    $config.store_code = Read-UserInput -Prompt "店舗コード (例: 1234)" -Default $defCode -Required
    $config.store_name = Read-UserInput -Prompt "店舗名 (例: テスト店舗)" -Default $defName -Required
    $config.store_code_full = "{0:D7}" -f [int]$config.store_code

    # Step 2: Input Folder
    Write-Host ""
    Write-Host "[2/4] 入力フォルダ" -ForegroundColor Cyan
    $defInput = if ($config.input_folder) { $config.input_folder } else { "C:\ReceiptReports" }
    $config.input_folder = Read-UserInput -Prompt "入力フォルダパス" -Default $defInput

    # Step 3: Directory Structure
    Write-Host ""
    Write-Host "[3/4] ディレクトリ構成" -ForegroundColor Cyan
    Write-Host "  業務連絡タイプ: 令和6年/1月, 2月, ... 12月 ※推奨" -ForegroundColor DarkGray
    Write-Host "  決算期タイプ:   2024H1_上期/202402/カテゴリ" -ForegroundColor DarkGray
    $defStructure = if ($config.directory_structure) { if ($config.directory_structure -eq "kessan") { 1 } else { 0 } } else { 0 }
    $structChoice = Select-FromList -Prompt "ディレクトリ構成:" -Options @(
        "業務連絡タイプ（年度/月）※推奨",
        "決算期タイプ（決算期/年月/カテゴリ）"
    ) -Default $defStructure
    $config.directory_structure = if ($structChoice -eq 1) { "kessan" } else { "gyomu" }
    Write-Host "  選択: $(if ($config.directory_structure -eq 'kessan') { '決算期タイプ' } else { '業務連絡タイプ' })" -ForegroundColor Green

    # システム用フォルダは固定値
    $config.folder_name_system = ".receipt_archive"

    # Step 4: Output Mode
    Write-Host ""
    Write-Host "[4/4] 出力先設定" -ForegroundColor Cyan
    Write-Host "  ※ネットワーク共有はネットワークストレージの店舗フォルダパスをそのまま貼り付け" -ForegroundColor DarkGray
    $defOutput = if ($config.output_root) { 1 } else { 0 }
    $choice = Select-FromList -Prompt "出力先:" -Options @(
        "デスクトップ（テスト用）",
        "ネットワーク共有（本番用）"
    ) -Default $defOutput

    $desktop = [Environment]::GetFolderPath('Desktop')

    switch ($choice) {
        0 {
            # デスクトップを直接ルートに（令和〇年フォルダが直下に作られる）
            $config.output_root = $desktop
            $config.output_network_system = Join-Path $desktop $config.folder_name_system
            $config.output_mode = "desktop"
            # システム用フォルダ作成（隠し属性）
            if (-not (Test-Path $config.output_network_system)) {
                New-Item -ItemType Directory -Path $config.output_network_system -Force | Out-Null
            }
            $sysItem = Get-Item $config.output_network_system -Force
            $sysItem.Attributes = $sysItem.Attributes -bor [System.IO.FileAttributes]::Hidden
            Write-Host "  [OK] デスクトップをルートに設定" -ForegroundColor Green
            Write-Host "  例: $desktop\令和7年\1月\" -ForegroundColor DarkGray
        }
        1 {
            # ネットワーク共有（フルパス直接入力）
            Write-Host ""
            Write-Host "  ネットワークストレージの店舗フォルダパスを貼り付けてください" -ForegroundColor Yellow
            Write-Host "  例: \\192.168.1.100\share\店舗フォルダ\0001234_テスト店舗" -ForegroundColor DarkGray
            $defPath = if ($config.output_root -and $config.output_mode -ne "desktop") { $config.output_root } else { "" }
            $config.output_root = Read-UserInput -Prompt "出力先パス" -Default $defPath -Required
            $config.output_network_system = Join-Path $config.output_root $config.folder_name_system
            $config.output_mode = "network"
            Write-Host "  [OK] ネットワーク共有に設定" -ForegroundColor Green
            Write-Host "  例: $($config.output_root)\令和7年\1月\" -ForegroundColor DarkGray
        }
    }

    # ZIP Settings
    Write-Host ""
    $config.auto_extract_zip = Read-YesNo -Prompt "ZIPを自動解凍しますか？"
    $config.delete_zip_after_extract = $false

    # Save
    Write-Host ""
    Show-ConfigSummary -Config $config
    if (Read-YesNo -Prompt "保存しますか？") {
        Save-UserConfig -Config $config
        Write-Host ""
        Write-Host "次のコマンド:" -ForegroundColor Yellow
        Write-Host "  .\rdas_cli.ps1 -Preview   # プレビュー"
        Write-Host "  .\rdas_cli.ps1 -Archive   # 実行"
    }
}

#endregion

#region ========== ZIP Extraction ==========

function Start-ZipExtraction {
    param([string]$SourcePath)

    Show-Banner
    Write-Host "ZIP解凍" -ForegroundColor Green

    $config = Get-UserConfig
    if (-not $SourcePath) {
        if ($config -and $config.input_folder) { $SourcePath = $config.input_folder }
        else { $SourcePath = Read-UserInput -Prompt "ZIPフォルダ" }
    }

    if (-not (Test-Path $SourcePath)) {
        Write-Host "[ERROR] パスが存在しません" -ForegroundColor Red
        return
    }

    $zips = Get-ChildItem -Path $SourcePath -Filter "*.zip" -File
    if ($zips.Count -eq 0) {
        Write-Host "[INFO] ZIPファイルなし" -ForegroundColor Yellow
        return
    }

    Write-Host "ZIPファイル: $($zips.Count)件"
    foreach ($z in $zips) {
        Write-Host "  解凍: $($z.Name)" -NoNewline
        try {
            # Windows標準のtarコマンドを使用（より互換性が高い）
            $targetDir = $z.DirectoryName
            $result = & tar -xf "$($z.FullName)" -C "$targetDir" 2>&1
            if ($LASTEXITCODE -eq 0) {
                Write-Host " [OK]" -ForegroundColor Green
                if ($config -and $config.delete_zip_after_extract) {
                    Remove-Item $z.FullName -Force
                }
            } else {
                Write-Host " [ERROR]" -ForegroundColor Red
            }
        } catch {
            Write-Host " [ERROR]" -ForegroundColor Red
        }
    }
}

#endregion

#region ========== Archive Processing ==========

function Start-ArchiveProcess {
    param([switch]$Execute, [string]$CustomInputPath)

    Show-Banner

    $config = Get-UserConfig
    if (-not $config) {
        Write-Host "[!] 設定がありません。-Setup で初期設定してください。" -ForegroundColor Yellow
        return
    }

    # 設定値の検証
    $inputFolder = if ($CustomInputPath) { $CustomInputPath } else { $config.input_folder }
    $outputRoot = if ($config.output_root) { $config.output_root } else { [Environment]::GetFolderPath('Desktop') }
    $networkSystemFolder = if ($config.output_network_system) { $config.output_network_system } else { Join-Path $outputRoot ".receipt_archive" }
    $dirStructure = if ($config.directory_structure) { $config.directory_structure } else { "gyomu" }

    # 処理済みフォルダのパス
    $processedFolder = Join-Path $inputFolder "_処理済み"

    # 必須値が空の場合のエラーチェック
    if ([string]::IsNullOrEmpty($outputRoot)) {
        Write-Host "[ERROR] 出力先が設定されていません。-Setup で再設定してください。" -ForegroundColor Red
        return
    }

    # システムフォルダが存在しない場合は作成
    if (-not (Test-Path $networkSystemFolder)) {
        New-Item -ItemType Directory -Path $networkSystemFolder -Force | Out-Null
        $sysItem = Get-Item $networkSystemFolder -Force
        $sysItem.Attributes = $sysItem.Attributes -bor [System.IO.FileAttributes]::Hidden
    }

    # エラーファイル記録用
    $zipExtractErrors = @()
    $parseErrors = @()

    # Auto-extract ZIPs (再帰的に)
    if ($config.auto_extract_zip) {
        $zips = Get-ChildItem -Path $inputFolder -Filter "*.zip" -File -Recurse -ErrorAction SilentlyContinue | Where-Object { $_.DirectoryName -notlike "*_処理済み*" }
        if ($zips.Count -gt 0) {
            Write-Host "[INFO] ZIPを解凍中..." -ForegroundColor Cyan
            foreach ($z in $zips) {
                Write-Host "  解凍: $($z.Name)" -NoNewline
                try {
                    # Windows標準のtarコマンドを使用（より互換性が高い）
                    $targetDir = $z.DirectoryName
                    $result = & tar -xf "$($z.FullName)" -C "$targetDir" 2>&1
                    if ($LASTEXITCODE -eq 0) {
                        Write-Host " [OK]" -ForegroundColor Green
                    } else {
                        Write-Host " [ERROR]" -ForegroundColor Red
                        $zipExtractErrors += $z.FullName
                    }
                } catch {
                    Write-Host " [ERROR]" -ForegroundColor Red
                    $zipExtractErrors += $z.FullName
                }
            }
            Write-Host ""
        }
    }

    # Header
    Write-Host "========================================"
    if ($Execute) { Write-Host "  アーカイブ実行" -ForegroundColor Green }
    else { Write-Host "  プレビュー" -ForegroundColor Yellow }
    Write-Host "========================================"
    Write-Host "店舗: $($config.store_code) - $($config.store_name)"
    Write-Host "入力: $inputFolder"
    Write-Host "処理済み: $processedFolder"
    Write-Host ""

    if (-not (Test-Path $inputFolder)) {
        Write-Host "[ERROR] 入力フォルダが存在しません" -ForegroundColor Red
        return
    }

    # 再帰的にファイルを取得（処理済みフォルダを除外）
    $files = Get-ChildItem -Path $inputFolder -File -Recurse | Where-Object {
        $_.Extension -match '\.(pdf|csv|xls|PDF|CSV|XLS)$' -and
        $_.DirectoryName -notlike "*_処理済み*"
    }
    Write-Host "対象ファイル: $($files.Count)件 (再帰的)"
    Write-Host ""

    if ($files.Count -eq 0) {
        Write-Host "[INFO] 処理対象なし" -ForegroundColor Yellow
        return
    }

    $ok = 0; $skip = 0; $err = 0; $boxCount = 0
    $boxUploadFolder = Join-Path $outputRoot "Boxアップローダー提出用"
    $savedPaths = @()  # 保存先パスを記録
    $processedFiles = @()  # 処理成功したファイル
    $nodateSeq = 0  # 年月なしファイル用連番

    foreach ($file in $files) {
        Write-Host "────────────────────────────────────"
        # フォルダ名も表示（再帰的なので）
        $relativePath = $file.FullName.Substring($inputFolder.Length).TrimStart('\')
        Write-Host "File: $relativePath"

        $p = Parse-ReceiptFileName -fn $file.Name
        if (-not $p.Valid) {
            Write-Host "  [SKIP] 解析不可" -ForegroundColor Yellow
            $parseErrors += $relativePath
            $skip++; continue
        }

        # 年月なしの場合は連番をインクリメント
        $seqNum = 0
        if ($p.DispYr -eq 0 -or $p.DispMo -eq 0) {
            $seqNum = $nodateSeq
            $nodateSeq++
        }

        $newName = Get-NewFileName -p $p -sc $config.store_code_full -sn $config.store_name -seqNum $seqNum
        Write-Host "  新名: $newName" -ForegroundColor Cyan

        # 本部提出用ファイル（Boxアップローダー提出用）かどうか判定
        $isBoxFile = Test-BoxUploadFile -docId $p.DocId -payerCd $p.PayerCd -ext $p.Ext

        # ディレクトリ構成に応じたパス生成
        $humanPath = Get-OutputPath -structure $dirStructure -year $p.DispYr -month $p.DispMo -docId $p.DocId -payerCd $p.PayerCd -baseFolder $outputRoot
        $humanDest = Join-Path $humanPath $newName
        $systemDest = Join-Path $networkSystemFolder $file.Name

        # Boxアップローダー提出用パス
        $boxDest = if ($isBoxFile) { Join-Path $boxUploadFolder $newName } else { $null }

        # 支払機関名を取得
        $payerName = Get-PayerFolder -payerCd $p.PayerCd

        # 表示用情報
        if ($dirStructure -eq "kessan") {
            $fiscal = Get-FiscalPeriod -year $p.DispYr -month $p.DispMo
            $category = Get-CategoryFolder -docId $p.DocId
            Write-Host "  期間: $($fiscal.FiscalYear)$($fiscal.Semester)_$($fiscal.SemesterLabel), 分類: $category, 支払機関: $payerName"
        } else {
            $wareki = Get-WarekiYear -year $p.DispYr
            Write-Host "  保存先: $($wareki.Era)$($wareki.EraYear)年/$($p.DispMo)月/$payerName"
        }

        if ($isBoxFile) {
            Write-Host "  [本部提出用] Boxアップローダー提出用フォルダにもコピー" -ForegroundColor Magenta
        }

        if ($Execute) {
            try {
                # 人間用フォルダに保存
                $humanDir = Split-Path $humanDest -Parent
                if (-not (Test-Path $humanDir)) { New-Item -ItemType Directory -Path $humanDir -Force | Out-Null }
                Copy-Item -Path $file.FullName -Destination $humanDest -Force

                # システム用フォルダに保存
                Copy-Item -Path $file.FullName -Destination $systemDest -Force

                # 本部提出用ファイルはBoxアップローダー提出用フォルダにもコピー
                if ($isBoxFile -and $boxDest) {
                    if (-not (Test-Path $boxUploadFolder)) { New-Item -ItemType Directory -Path $boxUploadFolder -Force | Out-Null }
                    Copy-Item -Path $file.FullName -Destination $boxDest -Force
                    $boxCount++
                    Write-Host "  [OK] 3箇所にアーカイブ" -ForegroundColor Green
                } else {
                    Write-Host "  [OK] 2箇所にアーカイブ" -ForegroundColor Green
                }

                # 保存先パスを記録（ユニークなフォルダのみ）
                $humanDir = Split-Path $humanDest -Parent
                if ($savedPaths -notcontains $humanDir) { $savedPaths += $humanDir }

                # 処理成功したファイルを記録
                $processedFiles += $file

                $ok++
            } catch {
                Write-Host "  [ERROR] $($_.Exception.Message)" -ForegroundColor Red
                $err++
            }
        } else {
            if ($isBoxFile) {
                Write-Host "  [Preview] 人間用 / システム用 / Box提出用" -ForegroundColor DarkGray
            } else {
                Write-Host "  [Preview] 人間用 / システム用" -ForegroundColor DarkGray
            }
            $ok++
        }
    }

    # 処理成功したファイルを処理済みフォルダに移動
    if ($Execute -and $processedFiles.Count -gt 0) {
        Write-Host ""
        Write-Host "[INFO] 処理済みファイルを移動中..." -ForegroundColor Cyan
        foreach ($pf in $processedFiles) {
            try {
                # 元のフォルダ構造を維持して処理済みフォルダに移動
                $relDir = $pf.DirectoryName.Substring($inputFolder.Length).TrimStart('\')
                $destDir = if ($relDir) { Join-Path $processedFolder $relDir } else { $processedFolder }
                if (-not (Test-Path $destDir)) { New-Item -ItemType Directory -Path $destDir -Force | Out-Null }
                Move-Item -Path $pf.FullName -Destination (Join-Path $destDir $pf.Name) -Force
            } catch {
                Write-Host "  [WARN] 移動失敗: $($pf.Name)" -ForegroundColor Yellow
            }
        }
        Write-Host "  $($processedFiles.Count)件を処理済みフォルダに移動" -ForegroundColor Green
    }

    Write-Host ""
    Write-Host "========================================"
    Write-Host "結果: 成功=$ok, スキップ=$skip, エラー=$err"
    if ($boxCount -gt 0) {
        Write-Host "本部提出用: $boxCount 件"
    }
    Write-Host "========================================"

    # エラーサマリー表示
    if ($zipExtractErrors.Count -gt 0 -or $parseErrors.Count -gt 0) {
        Write-Host ""
        Write-Host "[エラーサマリー]" -ForegroundColor Red

        if ($zipExtractErrors.Count -gt 0) {
            Write-Host ""
            Write-Host "ZIP解凍エラー ($($zipExtractErrors.Count)件):" -ForegroundColor Yellow
            foreach ($e in $zipExtractErrors) {
                $relPath = if ($e.StartsWith($inputFolder)) { $e.Substring($inputFolder.Length).TrimStart('\') } else { $e }
                Write-Host "  $relPath" -ForegroundColor DarkYellow
            }
        }

        if ($parseErrors.Count -gt 0) {
            Write-Host ""
            Write-Host "ファイル名解析エラー ($($parseErrors.Count)件):" -ForegroundColor Yellow
            foreach ($e in $parseErrors) {
                Write-Host "  $e" -ForegroundColor DarkYellow
            }
        }
    }

    # エラーログファイル出力
    $timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
    $logFile = Join-Path $ScriptDir "rdas_error_$timestamp.log"

    if ($zipExtractErrors.Count -gt 0 -or $parseErrors.Count -gt 0) {
        try {
            $logContent = @()
            $logContent += "RDAS v1.0.0 エラーログ"
            $logContent += "実行日時: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
            $logContent += "入力フォルダ: $inputFolder"
            $logContent += "=" * 60
            $logContent += ""

            if ($zipExtractErrors.Count -gt 0) {
                $logContent += "【ZIP解凍エラー】 $($zipExtractErrors.Count)件"
                $logContent += "-" * 60
                foreach ($e in $zipExtractErrors) {
                    $relPath = if ($e.StartsWith($inputFolder)) { $e.Substring($inputFolder.Length).TrimStart('\') } else { $e }
                    $logContent += $relPath
                }
                $logContent += ""
            }

            if ($parseErrors.Count -gt 0) {
                $logContent += "【ファイル名解析エラー】 $($parseErrors.Count)件"
                $logContent += "-" * 60
                foreach ($e in $parseErrors) {
                    $logContent += $e
                }
                $logContent += ""
            }

            $logContent += "=" * 60
            $logContent += "処理結果: 成功=$ok, スキップ=$skip, エラー=$err"

            $logContent | Out-File -FilePath $logFile -Encoding UTF8
            Write-Host ""
            Write-Host "[INFO] エラーログを出力しました: $logFile" -ForegroundColor Cyan
        } catch {
            Write-Host "[WARN] エラーログ出力失敗: $($_.Exception.Message)" -ForegroundColor Yellow
        }
    }

    # 保存先パスを表示
    if ($Execute -and $savedPaths.Count -gt 0) {
        Write-Host ""
        Write-Host "[保存先フォルダ]" -ForegroundColor Cyan
        foreach ($path in $savedPaths | Sort-Object) {
            Write-Host "  $path" -ForegroundColor DarkGray
        }
        if ($boxCount -gt 0) {
            Write-Host "  $boxUploadFolder" -ForegroundColor Magenta
        }
        Write-Host "  $networkSystemFolder (システム用)" -ForegroundColor DarkGray
    }

    if (-not $Execute -and $ok -gt 0) {
        Write-Host ""
        Write-Host "実行: .\rdas_cli.ps1 -Archive" -ForegroundColor Yellow
    }
}

#endregion

#region ========== Main ==========

# UseDesktop mode
if ($UseDesktop) {
    $desktop = [Environment]::GetFolderPath('Desktop')
    $existingConfig = Get-UserConfig
    $tempConfig = @{
        store_code = if ($existingConfig -and $existingConfig.store_code) { $existingConfig.store_code } else { "0001" }
        store_name = if ($existingConfig -and $existingConfig.store_name) { $existingConfig.store_name } else { "テスト店舗" }
        store_code_full = if ($existingConfig -and $existingConfig.store_code_full) { $existingConfig.store_code_full } else { "0000001" }
        input_folder = Join-Path $desktop "Input"
        folder_name_system = ".receipt_archive"
        output_root = $desktop  # デスクトップを直接ルートに（令和〇年フォルダが直下）
        output_network_system = Join-Path $desktop ".receipt_archive"
        output_mode = "desktop"
        directory_structure = "gyomu"  # デフォルト: 業務連絡タイプ
        auto_extract_zip = $true
        delete_zip_after_extract = $false
    }
    # システム用フォルダを隠し属性に
    $sysFolder = $tempConfig.output_network_system
    if (-not (Test-Path $sysFolder)) {
        New-Item -ItemType Directory -Path $sysFolder -Force | Out-Null
    }
    $sysItem = Get-Item $sysFolder -Force
    $sysItem.Attributes = $sysItem.Attributes -bor [System.IO.FileAttributes]::Hidden

    Save-UserConfig -Config $tempConfig
    Write-Host "[INFO] デスクトップモード設定完了" -ForegroundColor Cyan
    Write-Host "  出力先: $desktop\令和〇年\〇月\" -ForegroundColor DarkGray
}

# Route
if ($Help) { Show-Help }
elseif ($Setup) { Start-SetupWizard }
elseif ($Config) { Show-Banner; $c=Get-UserConfig; if($c){Show-ConfigSummary -Config $c}else{Write-Host "設定なし"} }
elseif ($Extract) { Start-ZipExtraction -SourcePath $InputPath }
elseif ($Archive) { Start-ArchiveProcess -Execute -CustomInputPath $InputPath }
elseif ($Preview) { Start-ArchiveProcess -CustomInputPath $InputPath }
else {
    # Interactive menu loop
    $exitMenu = $false
    while (-not $exitMenu) {
        Show-Banner
        $userCfg = Get-UserConfig
        if (-not $userCfg) { Write-Host "[!] 初期設定が必要です" -ForegroundColor Yellow; Write-Host "" }

        $choice = Select-FromList -Prompt "操作を選択:" -Options @(
            "初期設定 (Setup)",
            "プレビュー (Preview)",
            "アーカイブ実行 (Archive)",
            "ZIP解凍 (Extract)",
            "設定確認 (Config)",
            "ヘルプ (Help)",
            "終了"
        ) -Default 0

        switch ($choice) {
            0 { Start-SetupWizard }
            1 { Start-ArchiveProcess }
            2 { Start-ArchiveProcess -Execute }
            3 { Start-ZipExtraction }
            4 { $c=Get-UserConfig; if($c){Show-ConfigSummary -Config $c}else{Write-Host "設定なし"} }
            5 { Show-Help }
            6 {
                Write-Host "終了します..." -ForegroundColor DarkGray
                $exitMenu = $true
            }
        }

        if (-not $exitMenu) {
            Write-Host ""
            Write-Host "Enterキーでメニューに戻ります..." -ForegroundColor DarkGray
            Read-Host | Out-Null
        }
    }
}

#endregion

