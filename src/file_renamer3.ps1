# Receipt File Renamer v1.0

param(
    [string]$FileName,
    [string]$SourceFolder,
    [string]$StoreCode = "0000001",
    [string]$StoreName = "test",
    [switch]$TestMode,
    [switch]$Execute,
    [switch]$Preview
)

# Config
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$cfgFile = "$ScriptDir\..\config\config.json"

if (Test-Path $cfgFile) {
    $cfg = Get-Content $cfgFile -Raw -Encoding UTF8 | ConvertFrom-Json
    $StoreCode = $cfg.network.path_structure.store_prefix -replace '_.*', ''
    $StoreName = $cfg.store.store_name
}

# Era codes (1=Meiji,2=Taisho,3=Showa,4=Heisei,5=Reiwa)
$EraData = @{
    "1" = @{ Short="M"; StartYear=1868 }
    "2" = @{ Short="T"; StartYear=1912 }
    "3" = @{ Short="S"; StartYear=1926 }
    "4" = @{ Short="H"; StartYear=1989 }
    "5" = @{ Short="R"; StartYear=2019 }
}

# Payer codes
$PayerData = @{ "1"="Shaho"; "2"="Kokuho"; "3"="Rosai" }

# Document types (based on Shaho online system CSV data)
$DocData = @{
    # Original mappings
    "tgft"="TozaguchiNotice"      # 当座口振込通知書
    "henr"="HenreiDetail"          # 返戻内訳書
    "zogn"="ZogenNotice"           # 増減点連絡書
    "fmei"="FurikomiDetail"        # 振込額明細
    "fixf"="SeikakuteiStatus"      # 請求確定状況
    "skkg"="ShikakuResult"         # 資格確認結果連絡書（原審査）
    "sakr"="SaishinsaResult"       # 再審査結果連絡書（原審どおり）
    "sast"="SaishinsaAdjust"       # 再審査等支払調整額通知票
    "shst"="TogoAdjust"            # 突合点検調整額通知票
    "tttr"="TogoNotice"            # 突合点検調整額連絡票
    "dskr"="CertReceipt"           # 電子証明書領収書
    "hsst"="PaymentRecord"         # 支払調書
    "edbn"="EdabanResult"          # 枝番特定結果
    "chng"="TeiseiConfirm"         # レセプト訂正内容確認
    "fggk"="FurikomiTotal"         # 振込額合計
    "hjry"="OnlineReceipt"         # オンライン受領書
    "hasp"="AspResult"             # 受付・事務点検ASP結果リスト
    "pjry"="SendDataSummary"       # 送信データ集計表
    "uasp"="UketukeResult"         # 受付処理結果リスト
    "uket"="UketukeError"          # 受付エラー連絡票
    "rrbs"="RenrakuDoc"            # 連絡文書
    # Additional mappings from CSV (newly added)
    "kasp"="OnlineTestResult"      # オンライン確認試験結果リスト
    "skks"="ShikakuResultSai"      # 資格確認結果連絡書（再審査）
}

# Parse function
function Parse-ReceiptFileName {
    param([string]$fn)

    $r = @{
        Original=$fn; Valid=$false; SubId=""; DocId=""; DocName=""
        PayerCd=""; PayerNm=""; PrefCd=""; PointTbl=""
        PharmCd=""; BillYr=0; BillMo=0; DispYr=0; DispMo=0
        Ext=""; PdfPre=""; DateFmt=""
    }

    $base = [IO.Path]::GetFileNameWithoutExtension($fn)
    $r.Ext = [IO.Path]::GetExtension($fn)

    # Pattern 1: PDF (03_MTtgft10445145626202509000.pdf)
    $p1 = "^(0[345]_)([A-Z]{2})([a-z]{4})(\d)(\d{2})(\d)(\d{7})(\d{6})(\d{3})$"
    if ($base -match $p1) {
        $r.PdfPre = $Matches[1]
        $r.SubId = $Matches[2]
        $r.DocId = $Matches[3]
        $r.PayerCd = $Matches[4]
        $r.PrefCd = $Matches[5]
        $r.PointTbl = $Matches[6]
        $r.PharmCd = $Matches[7]
        $ym = $Matches[8]
        $r.DateFmt = "seireki"
        $r.BillYr = [int]$ym.Substring(0,4)
        $r.BillMo = [int]$ym.Substring(4,2)
        $bd = Get-Date -Year $r.BillYr -Month $r.BillMo -Day 1
        $dd = $bd.AddMonths(-1)
        $r.DispYr = $dd.Year
        $r.DispMo = $dd.Month
        $r.Valid = $true
    }

    # Pattern 2: CSV with wareki date (RThenr2044514562650706.csv - 22 chars)
    # Format: SS dddd a bb c ddddddd G YY MM
    $p2 = "^([A-Z]{2})([a-z]{4})(\d)(\d{2})(\d)(\d{7})(\d)(\d{2})(\d{2})$"
    if (-not $r.Valid -and $base -match $p2) {
        $r.SubId = $Matches[1]
        $r.DocId = $Matches[2]
        $r.PayerCd = $Matches[3]
        $r.PrefCd = $Matches[4]
        $r.PointTbl = $Matches[5]
        $r.PharmCd = $Matches[6]
        $ec = $Matches[7]
        $yj = [int]$Matches[8]
        $mo = [int]$Matches[9]
        $r.DateFmt = "wareki"
        if ($EraData.ContainsKey($ec)) {
            $e = $EraData[$ec]
            $r.BillYr = $e.StartYear + $yj - 1
            $r.BillMo = $mo
            $bd = Get-Date -Year $r.BillYr -Month $r.BillMo -Day 1
            $dd = $bd.AddMonths(-1)
            $r.DispYr = $dd.Year
            $r.DispMo = $dd.Month
            $r.Valid = $true
        }
    }

    # Pattern 3: CSV with seireki YYYYMM without PointTbl (RTedbn1044514562202511.csv - 22 chars)
    # Format: SS dddd a bb ddddddd YYYYMM (no PointTbl for edbn/skkg/skks)
    $p3 = "^([A-Z]{2})(edbn|skkg|skks)(\d{1})(\d{2})(\d{7})(\d{6})$"
    if (-not $r.Valid -and $base -match $p3) {
        $r.SubId = $Matches[1]
        $r.DocId = $Matches[2]
        $r.PayerCd = $Matches[3]
        $r.PrefCd = $Matches[4]
        $r.PointTbl = "4"  # Default for pharmacy
        $r.PharmCd = $Matches[5]
        $ym = $Matches[6]
        $r.DateFmt = "seireki_ym"
        $r.BillYr = [int]$ym.Substring(0,4)
        $r.BillMo = [int]$ym.Substring(4,2)
        $bd = Get-Date -Year $r.BillYr -Month $r.BillMo -Day 1
        $dd = $bd.AddMonths(-1)
        $r.DispYr = $dd.Year
        $r.DispMo = $dd.Month
        $r.Valid = $true
    }

    # Pattern 4: CSV with send count only (RTpjry1044514562001.csv - 20 chars)
    $p4 = "^([A-Z]{2})([a-z]{4})(\d{1})(\d{2})(\d{1})(\d{7})(\d{3})$"
    if (-not $r.Valid -and $base -match $p4) {
        $r.SubId = $Matches[1]
        $r.DocId = $Matches[2]
        $r.PayerCd = $Matches[3]
        $r.PrefCd = $Matches[4]
        $r.PointTbl = $Matches[5]
        $r.PharmCd = $Matches[6]
        # No date info - use current date
        $r.DateFmt = "nodate"
        $today = Get-Date
        $r.BillYr = $today.Year
        $r.BillMo = $today.Month
        $r.DispYr = $today.Year
        $r.DispMo = $today.Month
        $r.Valid = $true
    }

    # Pattern 5: CSV with extended info (RTfixf10445145626501002003.csv - 25 chars)
    $p5 = "^([A-Z]{2})([a-z]{4})(\d{1})(\d{2})(\d{1})(\d{7})(\d{2})(\d{3})(\d{3})$"
    if (-not $r.Valid -and $base -match $p5) {
        $r.SubId = $Matches[1]
        $r.DocId = $Matches[2]
        $r.PayerCd = $Matches[3]
        $r.PrefCd = $Matches[4]
        $r.PointTbl = $Matches[5]
        $r.PharmCd = $Matches[6]
        # No date info - use current date
        $r.DateFmt = "nodate"
        $today = Get-Date
        $r.BillYr = $today.Year
        $r.BillMo = $today.Month
        $r.DispYr = $today.Year
        $r.DispMo = $today.Month
        $r.Valid = $true
    }

    if ($r.Valid) {
        if ($DocData.ContainsKey($r.DocId)) { $r.DocName = $DocData[$r.DocId] }
        else { $r.DocName = "Unknown" }
        if ($PayerData.ContainsKey($r.PayerCd)) { $r.PayerNm = $PayerData[$r.PayerCd] }
    }
    return $r
}

# Get Japanese labels
function Get-JapaneseLabels {
    param([hashtable]$p)

    $labels = @{ Payer=""; Doc=""; Era="" }

    # Payer
    switch ($p.PayerCd) {
        "1" { $labels.Payer = [char]0x793E + [char]0x4FDD }  # Shaho
        "2" { $labels.Payer = [char]0x56FD + [char]0x4FDD }  # Kokuho
        "3" { $labels.Payer = [char]0x52B4 + [char]0x707D }  # Rosai
    }

    # Document type (comprehensive Japanese mappings)
    $docMap = @{
        # Core documents
        "tgft"=[char]0x5F53+[char]0x5EA7+[char]0x53E3+[char]0x632F+[char]0x8FBC+[char]0x901A+[char]0x77E5+[char]0x66F8  # 当座口振込通知書
        "henr"=[char]0x8FD4+[char]0x623B+[char]0x5185+[char]0x8A33+[char]0x66F8  # 返戻内訳書
        "zogn"=[char]0x5897+[char]0x6E1B+[char]0x70B9+[char]0x9023+[char]0x7D61+[char]0x66F8  # 増減点連絡書
        "fmei"=[char]0x632F+[char]0x8FBC+[char]0x984D+[char]0x660E+[char]0x7D30  # 振込額明細
        "fixf"=[char]0x8ACB+[char]0x6C42+[char]0x78BA+[char]0x5B9A+[char]0x72B6+[char]0x6CC1  # 請求確定状況
        # Extended documents
        "skkg"=[char]0x8CC7+[char]0x683C+[char]0x78BA+[char]0x8A8D+[char]0x7D50+[char]0x679C  # 資格確認結果
        "sakr"=[char]0x518D+[char]0x5BE9+[char]0x67FB+[char]0x7D50+[char]0x679C  # 再審査結果
        "sast"=[char]0x652F+[char]0x6255+[char]0x8ABF+[char]0x6574+[char]0x901A+[char]0x77E5  # 支払調整通知
        "shst"=[char]0x7A81+[char]0x5408+[char]0x8ABF+[char]0x6574+[char]0x901A+[char]0x77E5  # 突合調整通知
        "tttr"=[char]0x7A81+[char]0x5408+[char]0x9023+[char]0x7D61  # 突合連絡
        "edbn"=[char]0x679D+[char]0x756A+[char]0x7279+[char]0x5B9A  # 枝番特定
        "chng"=[char]0x8A02+[char]0x6B63+[char]0x5185+[char]0x5BB9  # 訂正内容
        "fggk"=[char]0x632F+[char]0x8FBC+[char]0x5408+[char]0x8A08  # 振込合計
        "hjry"=[char]0x53D7+[char]0x9818+[char]0x66F8  # 受領書
        "hasp"="ASP"+[char]0x7D50+[char]0x679C  # ASP結果
        "pjry"=[char]0x9001+[char]0x4FE1+[char]0x96C6+[char]0x8A08  # 送信集計
        "uasp"=[char]0x53D7+[char]0x4ED8+[char]0x7D50+[char]0x679C  # 受付結果
        "kasp"=[char]0x78BA+[char]0x8A8D+[char]0x8A66+[char]0x9A13  # 確認試験
        "skks"=[char]0x8CC7+[char]0x683C+[char]0x518D+[char]0x5BE9  # 資格再審
    }
    if ($docMap.ContainsKey($p.DocId)) { $labels.Doc = $docMap[$p.DocId] }
    else { $labels.Doc = $p.DocId }

    # Era
    $dyj = $p.DispYr - 2018
    if ($dyj -lt 1) {
        $dyj = $p.DispYr - 1988
        $labels.Era = [char]0x5E73 + [char]0x6210  # Heisei
    } else {
        $labels.Era = [char]0x4EE4 + [char]0x548C  # Reiwa
    }
    $labels.EraYear = $dyj

    return $labels
}

# Generate new filename
function Get-NewFileName {
    param([hashtable]$p, [string]$sc, [string]$sn, [DateTime]$dt = (Get-Date))

    if (-not $p.Valid) { return $null }

    $labels = Get-JapaneseLabels -p $p
    $dys = "{0:D2}" -f $labels.EraYear
    $dms = "{0:D2}" -f $p.DispMo
    $dts = $dt.ToString("yyyyMMdd")

    # Dispense suffix
    $suffix = [char]0x8ABF + [char]0x5264 + [char]0x5206  # Chozaibun

    return "{0}_{1}_{2}_{3}_{4}_{5}{6}{7}{8}{9}{10}{11}" -f $dts,$sc,$sn,$labels.Payer,$labels.Doc,$labels.Era,$dys,([char]0x5E74),$dms,([char]0x6708),$suffix,$p.Ext
}

# Process folder function
function Process-Folder {
    param([string]$folder, [bool]$doRename)

    $files = Get-ChildItem -Path $folder -File | Where-Object { $_.Extension -match '\.(pdf|csv|PDF|CSV)$' }
    $successCount = 0
    $skipCount = 0
    $errorCount = 0
    $results = @()

    Write-Host ""
    Write-Host "========================================"
    if ($doRename) {
        Write-Host "  Receipt File Renamer - EXECUTE"
    } else {
        Write-Host "  Receipt File Renamer - Preview"
    }
    Write-Host "========================================"
    Write-Host ""
    Write-Host "Folder: $folder"
    Write-Host "Store:  $StoreCode - $StoreName"
    Write-Host "Files:  $($files.Count)"
    Write-Host ""

    foreach ($file in $files) {
        $p = Parse-ReceiptFileName -fn $file.Name
        if ($p.Valid) {
            $newName = Get-NewFileName -p $p -sc $StoreCode -sn $StoreName
            $newPath = Join-Path $folder $newName

            if ($doRename) {
                if (Test-Path $newPath) {
                    Write-Host "[SKIP] $($file.Name)"
                    Write-Host "       Target exists: $newName"
                    $skipCount++
                } else {
                    try {
                        Rename-Item -Path $file.FullName -NewName $newName -ErrorAction Stop
                        Write-Host "[OK] $($file.Name)"
                        Write-Host "  -> $newName"
                        $successCount++
                    } catch {
                        Write-Host "[ERROR] $($file.Name)"
                        Write-Host "        $($_.Exception.Message)"
                        $errorCount++
                    }
                }
            } else {
                Write-Host "[Preview] $($file.Name)"
                Write-Host "       -> $newName"
                $successCount++
            }
        } else {
            Write-Host "[SKIP] $($file.Name) (cannot parse)"
            $skipCount++
        }
        Write-Host ""
    }

    Write-Host "========================================"
    Write-Host "  Results"
    Write-Host "========================================"
    if ($doRename) {
        Write-Host "  Renamed: $successCount"
    } else {
        Write-Host "  Will rename: $successCount"
    }
    Write-Host "  Skipped: $skipCount"
    Write-Host "  Errors:  $errorCount"
    Write-Host "========================================"
}

# Main execution
if ($SourceFolder) {
    if (-not (Test-Path $SourceFolder)) {
        Write-Host "[ERROR] Folder not found: $SourceFolder"
        exit 1
    }
    Process-Folder -folder $SourceFolder -doRename $Execute
}
elseif ($TestMode) {
    Write-Host ""
    Write-Host "========================================"
    Write-Host "  Receipt File Renamer - Test"
    Write-Host "========================================"
    Write-Host ""

    $tests = @("03_MTtgft10445145626202509000.pdf","RThenr2044514562650706.csv")
    if ($FileName) { $tests = @($FileName) }

    foreach ($f in $tests) {
        Write-Host "----------------------------------------"
        Write-Host "Input: $f"
        Write-Host "----------------------------------------"
        $p = Parse-ReceiptFileName -fn $f
        if ($p.Valid) {
            Write-Host "  [OK] Parsed"
            Write-Host "  SubsystemID:  $($p.SubId)"
            Write-Host "  DocID:        $($p.DocId)"
            Write-Host "  Payer:        $($p.PayerCd) ($($p.PayerNm))"
            Write-Host "  Prefecture:   $($p.PrefCd)"
            Write-Host "  PharmCode:    $($p.PharmCd)"
            Write-Host "  BillingDate:  $($p.BillYr)/$($p.BillMo)"
            Write-Host "  DispenseDate: $($p.DispYr)/$($p.DispMo)"
            $nn = Get-NewFileName -p $p -sc $StoreCode -sn $StoreName
            Write-Host ""
            Write-Host "  NewName: $nn"
        } else {
            Write-Host "  [FAIL] Could not parse"
        }
        Write-Host ""
    }
}
elseif ($FileName) {
    $p = Parse-ReceiptFileName -fn $FileName
    if ($p.Valid) {
        $nn = Get-NewFileName -p $p -sc $StoreCode -sn $StoreName
        Write-Host $nn
    } else {
        Write-Host "[ERROR] Cannot parse: $FileName"
    }
}
