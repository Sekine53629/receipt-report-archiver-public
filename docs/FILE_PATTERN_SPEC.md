---
title: ファイル名パターン仕様書
subtitle: File Naming Pattern Specification (Based on csv_y_converted.csv)
author: RDAS Project
date: 2025-11-28
version: 1.0.0
source: csv_y_converted.csv (1782 rows) + file_renamer3.ps1 (291 lines)
---

# ファイル名パターン仕様書

**注意**: 本仕様書は、csv_y_converted.csvとfile_renamer3.ps1から抽出した**実際の情報のみ**を記載しています。推測や予測による情報は一切含まれていません。

---

## 目次

1. [ダウンロード方式による命名規則の違い](#1-ダウンロード方式による命名規則の違い)
2. [CSVファイル命名規則（11p/13p: 一括ダウンロード）](#2-csvファイル命名規則11p13p-一括ダウンロード)
3. [CSVファイル命名規則（15p: 個別ダウンロード）](#3-csvファイル命名規則15p-個別ダウンロード)
4. [PDFファイル命名規則（108p-110p）](#4-pdfファイル命名規則108p-110p)
5. [コード定義](#5-コード定義)
6. [帳票ID（DocId）一覧](#6-帳票iddocid一覧)
7. [標準ファイル名生成アルゴリズム](#7-標準ファイル名生成アルゴリズム)
8. [検証済みサンプルファイル](#8-検証済みサンプルファイル)
9. [補足事項](#9-補足事項)

---

## 1. ダウンロード方式による命名規則の違い

**出典**: csv_y_converted.csv 行番号101-122（11p/13p）、156-170（15p）

レセプトオンライン請求システムには、**2つのダウンロード方式**があり、それぞれ異なるファイル命名規則を使用します：

### 1.1 一括ダウンロード（11p/13p）

- **対象帳票**: 全23種類のCSV帳票
- **特徴**: 帳票種別ごとに異なるパターン（日付形式が複数）
- **命名規則**: 5つのパターンに分類
- **セクション**: [2. CSVファイル命名規則（11p/13p）](#2-csvファイル命名規則11p13p-一括ダウンロード)

### 1.2 個別ダウンロード（15p）

- **対象帳票**: 6種類のみ（pjry, hasp, uasp, kasp, hjry, fixf）
- **特徴**: ダウンロード日時情報を含む
- **命名規則**: 統一パターン（yyyymmddhhmmssTEST）
- **セクション**: [3. CSVファイル命名規則（15p）](#3-csvファイル命名規則15p-個別ダウンロード)

### 1.3 PDF形式（108p-110p）

- **対象帳票**: 24種類のPDF帳票
- **特徴**: プレフィックス付き（03_～97_）
- **セクション**: [4. PDFファイル命名規則](#4-pdfファイル命名規則108p-110p)

---

## 2. CSVファイル命名規則（11p/13p: 一括ダウンロード）

**出典**: csv_y_converted.csv 行番号101-122（ファイル名一覧）、123-155（変数定義）

一括ダウンロード時のCSVファイルは、帳票種別により**5つのパターン**に分類されます。

---

### 2.1 Pattern 1: 送信関連帳票（日付情報なし）

**出典**: csv_y_converted.csv 行番号101-105, 114

```
パターン: {SubId}{DocId}{PayerCd}{PrefCd}{PointTbl}{PharmCd}{SendCount}.csv
正規表現: ^([A-Z]{2})([a-z]{4})(\d{1})(\d{2})(\d{1})(\d{7})(\d{3})$
文字数: 20文字
例: RTpjry1044514562001.csv
```

| フィールド | 位置 | 長さ | 説明 | 例 | 定義行番号 |
|-----------|------|------|------|-----|----------|
| SubId | 1-2 | 2 | サブシステムID | RT | 123 |
| DocId | 3-6 | 4 | 帳票ID | pjry | 124-128 |
| PayerCd | 7 | 1 | 審査支払機関コード | 1 | 143 |
| PrefCd | 8-9 | 2 | 都道府県番号 | 04 | 144 |
| PointTbl | 10 | 1 | 点数表区分 | 4 | 145 |
| PharmCd | 11-17 | 7 | 薬局コード（7桁） | 5145626 | 146 |
| SendCount | 18-20 | 3 | 送信回 | 001 | 148 |

**対象帳票**:
- Row 101: RTpjryabbcdddddddfff.csv - 送信データ集計表
- Row 102: RThaspabbcdddddddfff.csv - 受付・事務点検ASP結果リスト
- Row 103: RTuaspabbcdddddddfff.csv - 受付処理結果リスト
- Row 104: RTkaspabbcdddddddfff.csv - オンライン確認試験結果リスト
- Row 105: RThjryabbcdddddddfff.csv - オンライン受領書
- Row 114: RTchngabbcdddddddhhh.csv - レセプト訂正内容確認（訂正完了後送信回）

**日付情報**: なし（DateFmt = "nodate"）
**日付取得**: 現在日時を使用

**変数説明**（csv_y_converted.csv 行番号143-148）:
- `a` = 審査支払機関コード（1：社会保険診療報酬支払基金、2：国民健康保険団体連合会）
- `bb` = 都道府県番号
- `c` = 点数表区分（4：調剤）
- `ddddddd` = 薬局コード（7桁）
- `fff` = 送信回
- `hhh` = 訂正完了後送信回（訂正完了前は"000"固定）

---

### 2.2 Pattern 2: 請求確定状況（拡張情報付き）

**出典**: csv_y_converted.csv 行番号106, 129, 147, 149

```
パターン: {SubId}{DocId}{PayerCd}{PrefCd}{PointTbl}{PharmCd}{DiagDept}{SendCount}{FixedCount}.csv
正規表現: ^([A-Z]{2})([a-z]{4})(\d{1})(\d{2})(\d{1})(\d{7})(\d{2})(\d{3})(\d{3})$
文字数: 25文字
例: RTfixf10445145626501002003.csv
```

| フィールド | 位置 | 長さ | 説明 | 例 | 定義行番号 |
|-----------|------|------|------|-----|----------|
| SubId | 1-2 | 2 | サブシステムID | RT | 123 |
| DocId | 3-6 | 4 | 帳票ID | fixf | 129 |
| PayerCd | 7 | 1 | 審査支払機関コード | 1 | 143 |
| PrefCd | 8-9 | 2 | 都道府県番号 | 04 | 144 |
| PointTbl | 10 | 1 | 点数表区分 | 4 | 145 |
| PharmCd | 11-17 | 7 | 薬局コード（7桁） | 5145626 | 146 |
| DiagDept | 18-19 | 2 | 診療科コード | 50 | 147 |
| SendCount | 20-22 | 3 | 送信回 | 010 | 148 |
| FixedCount | 23-25 | 3 | 請求確定回 | 003 | 149 |

**対象帳票**:
- Row 106: RTfixfabbcdddddddeefffggg.csv - 請求確定状況

**日付情報**: なし（DateFmt = "nodate"）
**日付取得**: 現在日時を使用

**変数説明**（csv_y_converted.csv 行番号147, 149）:
- `ee` = 診療科コード（"50"固定）
- `fff` = 送信回
- `ggg` = 請求確定回（"001"～"009"）

---

### 2.3 Pattern 3: 和暦日付（GYYMM形式）

**出典**: csv_y_converted.csv 行番号107-110, 115-122, 130, 132, 136-142, 151-152

```
パターン: {SubId}{DocId}{PayerCd}{PrefCd}{PointTbl}{PharmCd}{EraCode}{EraYear}{Month}.csv
正規表現: ^([A-Z]{2})([a-z]{4})(\d)(\d{2})(\d)(\d{7})(\d)(\d{2})(\d{2})$
文字数: 25文字
例: RThenr2044514562650706.csv
```

| フィールド | 位置 | 長さ | 説明 | 例 | 値 | 定義行番号 |
|-----------|------|------|------|-----|-----|----------|
| SubId | 1-2 | 2 | サブシステムID | RT | RT/MT | 123 |
| DocId | 3-6 | 4 | 帳票ID | henr | - | 130,132,136-142 |
| PayerCd | 7 | 1 | 審査支払機関コード | 2 | 1/2 | 143 |
| PrefCd | 8-9 | 2 | 都道府県番号 | 04 | 01-47 | 144 |
| PointTbl | 10 | 1 | 点数表区分 | 4 | 4=調剤 | 145 |
| PharmCd | 11-17 | 7 | 薬局コード（7桁） | 5145626 | - | 146 |
| EraCode | 18 | 1 | 処理年月日年号 | 5 | 1-5 | 151 |
| EraYear | 19-20 | 2 | 元号年 | 07 | 01-99 | 152 |
| Month | 21-22 | 2 | 月 | 06 | 01-12 | 152 |

**対象帳票**:
- Row 107: RTzognabbcdddddddGYYMM.csv - 増減点連絡書（電子レセプト分）
- Row 108: MTzognabbcdddddddGYYMM.csv - 増減点連絡書（紙レセプト分）
- Row 109: RThenrabbcdddddddGYYMM.csv - 返戻内訳書（電子レセプト分）
- Row 110: MThenrabbcdddddddGYYMM.csv - 返戻内訳書（紙レセプト分）
- Row 115: MTfggkabbcdddddddGYYMM.csv - 振込額合計
- Row 116: RTfmeiabbcdddddddGYYMM.csv - 振込額明細（電子レセプト分）
- Row 117: MTfmeiabbcdddddddGYYMM.csv - 振込額明細（紙レセプト分）
- Row 118: MTtgftabbcdddddddGYYMM.csv - 当座口振込通知書
- Row 119: MTsastabbcdddddddGYYMM.csv - 再審査等支払調整額通知票
- Row 120: MTshstabbcdddddddGYYMM.csv - 突合点検調整額通知票
- Row 121: MTsakrabbcdddddddGYYMM.csv - 再審査結果連絡書（原審どおり）
- Row 122: MTtttrabbcdddddddGYYMM.csv - 突合点検調整額連絡票

**日付情報**: 和暦（DateFmt = "wareki"）
**西暦変換アルゴリズム** (file_renamer3.ps1 行番号105-117):

```powershell
$ec = $Matches[7]          # 元号コード: 5（令和）
$yj = [int]$Matches[8]     # 元号年: 07
$mo = [int]$Matches[9]     # 月: 06

# 元号データ（file_renamer3.ps1 行番号20-27）
$EraData = @{
    "1" = @{ Short="M"; StartYear=1868 }  # 明治
    "2" = @{ Short="T"; StartYear=1912 }  # 大正
    "3" = @{ Short="S"; StartYear=1926 }  # 昭和
    "4" = @{ Short="H"; StartYear=1989 }  # 平成
    "5" = @{ Short="R"; StartYear=2019 }  # 令和
}

if ($EraData.ContainsKey($ec)) {
    $e = $EraData[$ec]
    $r.BillYr = $e.StartYear + $yj - 1
    $r.BillMo = $mo
}

# 例: 令和7年6月
# 請求年 BillYr = 2019 + 7 - 1 = 2025年
# 請求月 BillMo = 6月
```

**調剤年月の計算** (file_renamer3.ps1 行番号114-117):

```powershell
$bd = Get-Date -Year $r.BillYr -Month $r.BillMo -Day 1
$dd = $bd.AddMonths(-1)
$r.DispYr = $dd.Year
$r.DispMo = $dd.Month

# 例: 請求年月2025年6月
# 調剤年月 = 2025年5月
```

**変数説明**（csv_y_converted.csv 行番号151-152）:
- `G` = 処理年月日年号（元号コード：1-5）
- `YYMM` = 処理年月（和暦）（YY=元号年2桁、MM=月2桁）

---

### 2.4 Pattern 4: 西暦日付（YYYYMM形式）

**出典**: csv_y_converted.csv 行番号111-113, 133-135, 153

```
パターン: {SubId}{DocId}{PayerCd}{PrefCd}{PharmCd}{YYYYMM}.csv
正規表現: ^([A-Z]{2})([a-z]{4})(\d{1})(\d{2})(\d{7})(\d{6})$
文字数: 22文字
例: RTedbn1044514562202511.csv
```

| フィールド | 位置 | 長さ | 説明 | 例 | 定義行番号 |
|-----------|------|------|------|-----|----------|
| SubId | 1-2 | 2 | サブシステムID | RT | 123 |
| DocId | 3-6 | 4 | 帳票ID | edbn | 133-135 |
| PayerCd | 7 | 1 | 審査支払機関コード | 1 | 143 |
| PrefCd | 8-9 | 2 | 都道府県番号 | 04 | 144 |
| PharmCd | 10-16 | 7 | 薬局コード（7桁） | 4514562 | 146 |
| YYYYMM | 17-22 | 6 | 処理年月（西暦） | 202511 | 153 |

**対象帳票**:
- Row 111: RTedbnabbdddddddYYYYMM.csv - 枝番特定結果
- Row 112: RTskkgabbdddddddYYYYMM.csv - 資格確認結果連絡書（原審査）
- Row 113: RTskksabbdddddddYYYYMM.csv - 資格確認結果連絡書（再審査）

**日付情報**: 西暦（DateFmt = "seireki_ym"）
**日付取得アルゴリズム** (file_renamer3.ps1 行番号122-138):

```powershell
$ym = $Matches[6]                        # 202511
$r.PointTbl = "4"                        # Default for pharmacy
$r.BillYr = [int]$ym.Substring(0,4)      # 2025
$r.BillMo = [int]$ym.Substring(4,2)      # 11

$bd = Get-Date -Year $r.BillYr -Month $r.BillMo -Day 1
$dd = $bd.AddMonths(-1)
$r.DispYr = $dd.Year                     # 2025
$r.DispMo = $dd.Month                    # 10
```

**注意**: PointTbl（点数表）はファイル名に含まれないため、デフォルト値"4"（調剤）を使用

**変数説明**（csv_y_converted.csv 行番号153）:
- `YYYYMM` = 処理年月（西暦）（YYYY=西暦年4桁、MM=月2桁）

---

## 3. CSVファイル命名規則（15p: 個別ダウンロード）

**出典**: csv_y_converted.csv 行番号156-170

個別ダウンロード時は、**6種類の帳票のみ**が対象で、**ダウンロード日時情報**を含む統一パターンを使用します。

### 3.1 Pattern 5: 個別ダウンロード（ダウンロード日時付き）

```
パターン: {SubId}{DocId}{PayerCd}{PrefCd}{PointTbl}{PharmCd}{DownloadDate}{DownloadTime}[TEST].csv
正規表現: ^([A-Z]{2})([a-z]{4})(\d{1})(\d{2})(\d{1})(\d{7})(\d{8})(\d{6})(TEST)?$
文字数: 32文字（TEST無し）、36文字（TEST付き）
例: RTpjry104451456262025112814253000.csv
例: RTkasp104451456262025112814253000TEST.csv
```

| フィールド | 位置 | 長さ | 説明 | 例 | 定義行番号 |
|-----------|------|------|------|-----|----------|
| SubId | 1-2 | 2 | サブシステムID | RT | 156 |
| DocId | 3-6 | 4 | 帳票ID | pjry | 157-162 |
| PayerCd | 7 | 1 | 審査支払機関コード | 1 | 163 |
| PrefCd | 8-9 | 2 | 都道府県番号 | 04 | 164 |
| PointTbl | 10 | 1 | 点数表区分 | 4 | 165 |
| PharmCd | 11-17 | 7 | 薬局コード（7桁） | 5145626 | 166 |
| DownloadDate | 18-25 | 8 | ダウンロード年月日 | 20251128 | 167 |
| DownloadTime | 26-31 | 6 | ダウンロード時間 | 142530 | 168 |
| TEST | 32-35 | 4 | オンライン確認試験識別子 | TEST | 169 |

**対象帳票**（csv_y_converted.csv 行番号157-162）:
- Row 157: RTpjry - 送信データ集計表
- Row 158: RThasp - 受付・事務点検ASP結果リスト
- Row 159: RTuasp - 受付処理結果リスト
- Row 160: RTkasp - オンライン確認試験結果リスト
- Row 161: RThjry - オンライン受領書
- Row 162: RTfixf - 請求確定状況

**変数説明**（csv_y_converted.csv 行番号163-170）:
- `a` = 審査支払機関コード（1：社会保険診療報酬支払基金、2：国民健康保険団体連合会）
- `bb` = 都道府県番号
- `c` = 点数表区分（4：調剤）
- `ddddddd` = 薬局コード（7桁）
- `eeeeeeee` = ダウンロード年月日（yyyymmdd形式）
- `ffffff` = ダウンロード時間（hhmmss形式）
- `TEST` = オンライン確認試験の場合の識別子（オプション）
- `.csv` = 拡張子

**日付情報**: ダウンロード日時（DateFmt = "download_datetime"）
**日付取得**: ダウンロード実行時のシステム日時を使用

**重要**: 同じ帳票でも、ダウンロード方式により命名規則が異なります：
- **一括ダウンロード（11p/13p）**: Pattern 1または2（日付なし、拡張情報）
- **個別ダウンロード（15p）**: Pattern 5（ダウンロード日時付き）

---

## 4. PDFファイル命名規則（108p-110p）

**出典**: csv_y_converted.csv 行番号1585-1608（ファイル名一覧）、1609-1630（変数定義）

### 4.1 Pattern 6: PDF形式（プレフィックス + 西暦日付）

```
パターン: {Prefix}_{SubId}{DocId}{PayerCd}{PrefCd}{PointTbl}{PharmCd}{YYYYMM}{Seq}.pdf
正規表現: ^(\d{2}_)([A-Z]{2})([a-z]{4})(\d)(\d{2})(\d)(\d{7})(\d{6})(\d{3})$
文字数: 30文字
例: 03_MTtgft10445145626202509000.pdf
```

| フィールド | 位置 | 長さ | 説明 | 例 | 値 | 定義行番号 |
|-----------|------|------|------|-----|-----|----------|
| Prefix | 1-3 | 3 | PDFプレフィックス（連番） | 03_ | 03-97 | 1609 |
| SubId | 4-5 | 2 | サブシステムID | MT | RT/MT | 1610 |
| DocId | 6-9 | 4 | 帳票ID | tgft | - | 1611-1623 |
| PayerCd | 10 | 1 | 審査支払機関コード | 1 | 1 | 1624 |
| PrefCd | 11-12 | 2 | 都道府県番号 | 04 | 01-47 | 1625 |
| PointTbl | 13 | 1 | 点数表区分 | 4 | 4=調剤 | 1626 |
| PharmCd | 14-20 | 7 | 薬局コード（7桁） | 5145626 | - | 1627 |
| YYYYMM | 21-26 | 6 | 処理年月（西暦） | 202509 | - | 1628 |
| Seq | 27-29 | 3 | 枝番号 | 000 | - | 1629 |

**対象帳票**（csv_y_converted.csv 行番号1585-1608）:
- Row 1585: 03_MTtgftabbcdddddddYYYYMMhhh.pdf - 当座口振込通知書（第８７号のＡ）
- Row 1586: 04_MTdskrabbcdddddddYYYYMMhhh.pdf - 電子証明書発行料等領収証書（第８７号のＤ）
- Row 1587: 05_MThsstabbcdddddddYYYYMMhhh.pdf - 報酬等支払調書（第３７０号）
- Row 1588: 17_MThenrabbcdddddddYYYYMMhhh.pdf - 返戻内訳書（紙）（第２０号の２）
- Row 1589: 21_RThenrabbcdddddddYYYYMMhhh.pdf - 返戻内訳書（電子）（第２０号の２）
- Row 1590: 23_MTsastabbcdddddddYYYYMMhhh.pdf - 再審査等支払調整額通知票（返戻分）（紙）（第１０１号）
- Row 1591: 33_RTsastabbcdddddddYYYYMMhhh.pdf - 再審査等支払調整額通知票（電子）（第１０１号）
- Row 1592: 35_MTshstabbcdddddddYYYYMMhhh.pdf - 突合再審査調整額通知票（返戻分）（紙）（第１２０号の２）
- Row 1593: 42_RTshstabbcdddddddYYYYMMhhh.pdf - 突合再審査調整額通知票（電子）（第１２０号の２）
- Row 1594: 44_MTsastabbcdddddddYYYYMMhhh.pdf - 再審査等支払調整額通知票（補正・査定分）（紙）（第１０１号）
- Row 1595: 45_MTshstabbcdddddddYYYYMMhhh.pdf - 突合再審査調整額通知票（補正・査定分）（紙）（第１２０号の２）
- Row 1596: 56_RTuketabbcdddddddYYYYMMhhh.pdf - 受付エラー連絡票（第５０１号）
- Row 1597: 57_RTskkgabbcdddddddYYYYMMhhh.pdf - 資格確認結果連絡書（原審査）（第５０２号の１）
- Row 1598: 58_RTskksabbcdddddddYYYYMMhhh.pdf - 資格確認結果連絡書（再審査）（第５０２号の２）
- Row 1599: 60_MTrrbsabbcdddddddYYYYMMhhh.pdf - 連絡文書（第２０号の３）
- Row 1600: 61_MTzognabbcdddddddYYYYMMhhh.pdf - 増減点連絡書（紙）（第２０号の１）
- Row 1601: 89_RTzognabbcdddddddYYYYMMhhh.pdf - 増減点連絡書（電子）（第２０号の１）
- Row 1602: 90_MTtttrabbcdddddddYYYYMMhhh.pdf - 突合点検調整額連絡票（薬局）（紙）（第１２０号の４）
- Row 1603: 91_MTshstabbcdddddddYYYYMMhhh.pdf - 突合点検調整額通知票（薬局）（紙）（第１２０号の７）
- Row 1604: 92_MTsakrabbcdddddddYYYYMMhhh.pdf - 再審査結果連絡書（原審どおり）（第９０８号）
- Row 1605: 94_MTtttrabbcdddddddYYYYMMhhh.pdf - 突合点検調整額連絡票（薬局）（再審査）（第１２０号の４）
- Row 1606: 95_MTshstabbcdddddddYYYYMMhhh.pdf - 突合点検調整額通知票（薬局）（再審査）（第１２０号の７）
- Row 1607: 96_RTtttrabbcdddddddYYYYMMhhh.pdf - 突合点検調整額連絡票（薬局）（電子）（第１２０号の４）
- Row 1608: 97_RTshstabbcdddddddYYYYMMhhh.pdf - 突合点検調整額通知票（薬局）（電子）（第１２０号の７）

**日付情報**: 西暦（DateFmt = "seireki"）
**日付取得アルゴリズム** (file_renamer3.ps1 行番号75-93):

```powershell
$ym = $Matches[8]                        # 202509
$r.BillYr = [int]$ym.Substring(0,4)      # 2025
$r.BillMo = [int]$ym.Substring(4,2)      # 09

$bd = Get-Date -Year $r.BillYr -Month $r.BillMo -Day 1
$dd = $bd.AddMonths(-1)
$r.DispYr = $dd.Year                     # 2025
$r.DispMo = $dd.Month                    # 08
```

**変数説明**（csv_y_converted.csv 行番号1609-1630）:
- `03～97` = 連番（PDFプレフィックス）
- `RT・MT` = サブシステムID（調剤）
- `a` = 審査支払機関コード（1：社会保険診療報酬支払基金）
- `bb` = 都道府県番号
- `c` = 点数表区分（4：調剤）
- `ddddddd` = 薬局コード（7桁）
- `YYYYMM` = 処理年月（西暦）
- `hhh` = 枝番号
- `.pdf` = 拡張子

---

## 5. コード定義

### 5.1 元号コード（EraCode）

**出典**: file_renamer3.ps1 行番号20-27、csv_y_converted.csv 行番号151

| コード | 元号 | 略称 | 開始年（西暦） |
|--------|------|------|--------------|
| 1 | 明治 | M | 1868 |
| 2 | 大正 | T | 1912 |
| 3 | 昭和 | S | 1926 |
| 4 | 平成 | H | 1989 |
| 5 | 令和 | R | 2019 |

---

### 5.2 審査支払機関コード（PayerCd）

**出典**: file_renamer3.ps1 行番号29-30、csv_y_converted.csv 行番号143, 163, 1624

| コード | 名称（英語） | 名称（日本語） | 説明 |
|--------|------------|--------------|------|
| 1 | Shaho | 社保 | 社会保険診療報酬支払基金 |
| 2 | Kokuho | 国保 | 国民健康保険団体連合会 |
| 3 | Rosai | 労災 | 労災保険 |

**注意**: CSV仕様書（csv_y_converted.csv）には、1と2のみ記載されています（行番号143, 163, 1624）。file_renamer3.ps1には3（労災）も含まれています。

---

### 5.3 サブシステムID（SubId）

**出典**: csv_y_converted.csv 行番号123, 156, 1610

| ID | 説明 | 用途 |
|----|------|------|
| RT | Receipt (電子レセプト) | 電子レセプト分の帳票 |
| MT | Material (紙レセプト) | 紙レセプト分の帳票 |

---

### 5.4 点数表区分（PointTbl）

**出典**: file_renamer3.ps1 行番号128（コメント）、csv_y_converted.csv 行番号145, 165, 1626

| コード | 説明 |
|--------|------|
| 4 | 調剤 (pharmacy) |

**注意**: 他の点数表コードは確認できませんでした。

---

### 5.5 都道府県コード（PrefCd）

**出典**: csv_y_converted.csv 行番号1663-1678（113p）

| コード | 都道府県名 | コード | 都道府県名 | コード | 都道府県名 |
|--------|-----------|--------|-----------|--------|-----------|
| 01 | 北海道 | 17 | 石川 | 33 | 岡山 |
| 02 | 青森 | 18 | 福井 | 34 | 広島 |
| 03 | 岩手 | 19 | 山梨 | 35 | 山口 |
| 04 | 宮城 | 20 | 長野 | 36 | 徳島 |
| 05 | 秋田 | 21 | 岐阜 | 37 | 香川 |
| 06 | 山形 | 22 | 静岡 | 38 | 愛媛 |
| 07 | 福島 | 23 | 愛知 | 39 | 高知 |
| 08 | 茨城 | 24 | 三重 | 40 | 福岡 |
| 09 | 栃木 | 25 | 滋賀 | 41 | 佐賀 |
| 10 | 群馬 | 26 | 京都 | 42 | 長崎 |
| 11 | 埼玉 | 27 | 大阪 | 43 | 熊本 |
| 12 | 千葉 | 28 | 兵庫 | 44 | 大分 |
| 13 | 東京 | 29 | 奈良 | 45 | 宮崎 |
| 14 | 神奈川 | 30 | 和歌山 | 46 | 鹿児島 |
| 15 | 新潟 | 31 | 鳥取 | 47 | 沖縄 |
| 16 | 富山 | 32 | 島根 |  |  |

---

## 6. 帳票ID（DocId）一覧

**出典**: file_renamer3.ps1 行番号32-59、csv_y_converted.csv 行番号124-142（13p）、157-162（15p）、1611-1623（110p）

| 帳票ID | 英語名 | 日本語名 | CSV有無 | PDF有無 | 出典行番号 |
|--------|--------|---------|---------|---------|----------|
| tgft | TozaguchiNotice | 当座口振込通知書 | ○ | ○ | PS1:35, CSV:138,1611 |
| henr | HenreiDetail | 返戻内訳書 | ○ | ○ | PS1:36, CSV:132,1614 |
| zogn | ZogenNotice | 増減点連絡書 | ○ | ○ | PS1:37, CSV:130,1621 |
| fmei | FurikomiDetail | 振込額明細 | ○ | - | PS1:38, CSV:136,137 |
| fixf | SeikakuteiStatus | 請求確定状況 | ○ | - | PS1:39, CSV:129,162 |
| skkg | ShikakuResult | 資格確認結果連絡書（原審査） | ○ | ○ | PS1:40, CSV:134,1618 |
| sakr | SaishinsaResult | 再審査結果連絡書（原審どおり） | ○ | ○ | PS1:41, CSV:141,1623 |
| sast | SaishinsaAdjust | 再審査等支払調整額通知票 | ○ | ○ | PS1:42, CSV:139,1615 |
| shst | TogoAdjust | 突合点検調整額通知票 | ○ | ○ | PS1:43, CSV:140,1616 |
| tttr | TogoNotice | 突合点検調整額連絡票 | ○ | ○ | PS1:44, CSV:142,1622 |
| dskr | CertReceipt | 電子証明書領収書 | - | ○ | PS1:45, CSV:1612 |
| hsst | PaymentRecord | 支払調書 | - | ○ | PS1:46, CSV:1613 |
| edbn | EdabanResult | 枝番特定結果 | ○ | - | PS1:47, CSV:133 |
| chng | TeiseiConfirm | レセプト訂正内容確認 | ○ | - | PS1:48, CSV:131 |
| fggk | FurikomiTotal | 振込額合計 | ○ | - | PS1:49, CSV:- |
| hjry | OnlineReceipt | オンライン受領書 | ○ | - | PS1:50, CSV:128,161 |
| hasp | AspResult | 受付・事務点検ASP結果リスト | ○ | - | PS1:51, CSV:125,158 |
| pjry | SendDataSummary | 送信データ集計表 | ○ | - | PS1:52, CSV:124,157 |
| uasp | UketukeResult | 受付処理結果リスト | ○ | - | PS1:53, CSV:126,159 |
| uket | UketukeError | 受付エラー連絡票 | - | ○ | PS1:54, CSV:1617 |
| rrbs | RenrakuDoc | 連絡文書 | - | ○ | PS1:55, CSV:1620 |
| kasp | OnlineTestResult | オンライン確認試験結果リスト | ○ | - | PS1:57, CSV:127,160 |
| skks | ShikakuResultSai | 資格確認結果連絡書（再審査） | ○ | ○ | PS1:58, CSV:135,1619 |

**合計**: 23種類（CSV: 19種類、PDF: 16種類、両方: 12種類）

**注記**:
- PS1 = file_renamer3.ps1
- CSV = csv_y_converted.csv

---

## 7. 標準ファイル名生成アルゴリズム

**出典**: file_renamer3.ps1 行番号240-255

### 7.1 生成ロジック

```powershell
function Get-NewFileName {
    param([hashtable]$p, [string]$sc, [string]$sn, [DateTime]$dt = (Get-Date))

    if (-not $p.Valid) { return $null }

    $labels = Get-JapaneseLabels -p $p
    $dys = "{0:D2}" -f $labels.EraYear
    $dms = "{0:D2}" -f $p.DispMo
    $dts = $dt.ToString("yyyyMMdd")

    # Dispense suffix
    $suffix = [char]0x8ABF + [char]0x5264 + [char]0x5206  # Chozaibun (調剤分)

    return "{0}_{1}_{2}_{3}_{4}_{5}{6}{7}{8}{9}{10}{11}" -f $dts,$sc,$sn,$labels.Payer,$labels.Doc,$labels.Era,$dys,([char]0x5E74),$dms,([char]0x6708),$suffix,$p.Ext
}
```

### 7.2 標準ファイル名形式

```
{処理日_YYYYMMDD}_{店舗コード}_{店舗名}_{支払機関}_{帳票名}_{元号}{元号年}年{月}月調剤分{拡張子}

例:
20251128_0000001_test_社保_返戻内訳書_令和07年06月調剤分.csv
```

### 7.3 元号年の計算

**出典**: file_renamer3.ps1 行番号228-235

```powershell
# Era
$dyj = $p.DispYr - 2018
if ($dyj -lt 1) {
    $dyj = $p.DispYr - 1988
    $labels.Era = [char]0x5E73 + [char]0x6210  # Heisei (平成)
} else {
    $labels.Era = [char]0x4EE4 + [char]0x548C  # Reiwa (令和)
}
$labels.EraYear = $dyj
```

**計算ロジック**:
- 調剤年が2019年以降 → 令和、元号年 = 調剤年 - 2018
- 調剤年が2018年以前 → 平成、元号年 = 調剤年 - 1988

**例**:
- 調剤年 = 2025年 → 令和、元号年 = 2025 - 2018 = 7年
- 調剤年 = 2018年 → 平成、元号年 = 2018 - 1988 = 30年

---

## 8. 検証済みサンプルファイル

**出典**: file_renamer3.ps1 行番号265

| サンプルファイル名 | パターン | 説明 |
|------------------|---------|------|
| 03_MTtgft10445145626202509000.pdf | Pattern 6 (PDF) | 当座口振込通知書 |
| RThenr2044514562650706.csv | Pattern 3 (CSV和暦) | 返戻内訳書 |

これらのサンプルファイル名は、file_renamer3.ps1のテストモードで動作確認されています。

---

## 9. 補足事項

### 9.1 確認できなかった情報

以下の情報は、csv_y_converted.csvまたはfile_renamer3.ps1に記載がなかったため、本仕様書には含まれていません：

- 点数表コード（4以外）の定義
- TEST識別子の厳密な使用ルール
- 枝番号（hhh）の採番ルール
- PDFプレフィックス（03～97）の連番ルールと意味

### 9.2 ファイル名パターンの変数表記

csv_y_converted.csvのファイル名パターンでは、以下の変数表記が使用されています：

**13p（一括ダウンロード）の変数**（行番号143-154）:
- `a` = 審査支払機関コード（1桁）
- `bb` = 都道府県番号（2桁）
- `c` = 点数表区分（1桁）
- `ddddddd` = 薬局コード（7桁）
- `ee` = 診療科コード（2桁、"50"固定）
- `fff` = 送信回（3桁）
- `ggg` = 請求確定回（3桁、"001"～"009"）
- `hhh` = 訂正完了後送信回（3桁、訂正完了前は"000"固定）
- `G` = 処理年月日年号（元号コード、1桁）
- `YYMM` = 処理年月（和暦、4桁）
- `YYYYMM` = 処理年月（西暦、6桁）
- `TEST` = オンライン確認試験の場合の識別子
- `.csv` = 拡張子

**15p（個別ダウンロード）の変数**（行番号163-170）:
- `a` = 審査支払機関コード（1桁）
- `bb` = 都道府県番号（2桁）
- `c` = 点数表区分（1桁）
- `ddddddd` = 薬局コード（7桁）
- `eeeeeeee` = ダウンロード年月日（8桁、yyyymmdd形式）
- `ffffff` = ダウンロード時間（6桁、hhmmss形式）
- `TEST` = オンライン確認試験の場合の識別子
- `.csv` = 拡張子

**110p（PDF）の変数**（行番号1609-1630）:
- `03～97` = 連番（PDFプレフィックス）
- `RT・MT` = サブシステムID
- `a` = 審査支払機関コード（1桁）
- `bb` = 都道府県番号（2桁）
- `c` = 点数表区分（1桁）
- `ddddddd` = 薬局コード（7桁）
- `YYYYMM` = 処理年月（西暦、6桁）
- `hhh` = 枝番号（3桁）
- `.pdf` = 拡張子

### 9.3 パターン判定の優先順位

**出典**: file_renamer3.ps1 行番号62-177

ファイル名の解析は以下の順序で試行されます：

1. **Pattern 1 (PDF)**: 正規表現 `^(0[345]_)([A-Z]{2})([a-z]{4})(\d)(\d{2})(\d)(\d{7})(\d{6})(\d{3})$`
2. **Pattern 2 (CSV和暦)**: 正規表現 `^([A-Z]{2})([a-z]{4})(\d)(\d{2})(\d)(\d{7})(\d)(\d{2})(\d{2})$`
3. **Pattern 3 (CSV西暦)**: 正規表現 `^([A-Z]{2})([a-z]{4})(\d{1})(\d{2})(\d{7})(\d{6})$`
4. **Pattern 4 (CSV送信)**: 正規表現 `^([A-Z]{2})([a-z]{4})(\d{1})(\d{2})(\d{1})(\d{7})(\d{3})$`
5. **Pattern 5 (CSV拡張)**: 正規表現 `^([A-Z]{2})([a-z]{4})(\d{1})(\d{2})(\d{1})(\d{7})(\d{2})(\d{3})(\d{3})$`

各パターンは、前のパターンが一致しなかった場合にのみ試行されます（`if (-not $r.Valid -and $base -match $pN)`）。

**注意**: file_renamer3.ps1では個別ダウンロード形式（15p）のパターンは実装されていません。

### 9.4 ダウンロード方式の識別

同じ帳票IDでも、ダウンロード方式により異なるファイル名になります：

**例: fixf（請求確定状況）**

1. **一括ダウンロード（11p/13p）**:
   - ファイル名: `RTfixf10445145626501002003.csv`
   - パターン: Pattern 2（拡張情報付き、25文字）
   - 含まれる情報: 診療科コード、送信回、請求確定回

2. **個別ダウンロード（15p）**:
   - ファイル名: `RTfixf104451456262025112814253000.csv`
   - パターン: Pattern 5（ダウンロード日時付き、32文字）
   - 含まれる情報: ダウンロード年月日、ダウンロード時間

**識別方法**: ファイル名の文字数とパターンで判別可能

---

**文書管理番号**: FILE-PATTERN-SPEC-2025-002
**作成日**: 2025-11-28
**更新日**: 2025-11-28
**情報源**:
- csv_y_converted.csv (1782行)
- file_renamer3.ps1 (291行)

**本仕様書の制限**:
- 推測・予測による情報は一切含まれていません
- 上記2つのファイルに明示的に記載されている情報のみを記載しています
- 不明な項目は「確認できませんでした」と明記しています

**変更履歴**:
- v1.0.0 (2025-11-28): 初版作成
