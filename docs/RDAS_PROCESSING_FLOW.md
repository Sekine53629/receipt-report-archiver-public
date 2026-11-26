---
title: RDAS 処理フロー仕様書
subtitle: Receipt Document Archive System - Processing Flow Specification
author: RDAS Project
date: 2025-11-30
version: 1.0.0
project: RDAS (Receipt Document Archive System)
---

# RDAS 処理フロー仕様書

**目的**: レセプトオンライン請求システムからダウンロードしたファイルを、アーカイブ・ネットワークストレージ同期・DB登録まで自動処理するフローを定義する

---

## 目次

1. [概要](#1-概要)
2. [全体フロー](#2-全体フロー)
3. [フェーズ1: ダウンロード（手動）](#3-フェーズ1-ダウンロード手動)
4. [フェーズ2: ファイル解析](#4-フェーズ2-ファイル解析)
5. [フェーズ3: ローカルアーカイブ](#5-フェーズ3-ローカルアーカイブ)
6. [フェーズ4: ネットワークストレージ同期（2系統）](#6-フェーズ4-network同期2系統)
7. [フェーズ5: データベース登録](#7-フェーズ5-データベース登録)
8. [エラーハンドリング](#8-エラーハンドリング)
9. [ログ出力](#9-ログ出力)
10. [運用手順](#10-運用手順)

---

## 1. 概要

### 1.1 処理の全体像

RDASの処理フローは、以下の5つのフェーズで構成される：

| フェーズ | 処理内容 | 実行方法 | 所要時間 |
|---------|---------|---------|---------|
| **1. ダウンロード** | レセプトオンラインシステムからファイル取得 | 手動 | 15-30分 |
| **2. ファイル解析** | ファイル名から帳票種別・調剤年月等を抽出 | 自動 | 1-2秒 |
| **3. ローカルアーカイブ** | レセコンローカルに振り分け保存 | 自動 | 5-10秒 |
| **4. ネットワークストレージ同期** | レセプト保存フォルダ + .ReceiptArchiveに同期 | 自動 | 30-60秒 |
| **5. DB登録** | file_registryにメタデータ登録 | 自動 | 5-10秒 |

**合計処理時間**: 約1-2分（ダウンロードを除く）

### 1.2 自動化の範囲

```
[手動] レセプトオンラインシステムからダウンロード
  ↓
  input/ フォルダに配置
  ↓
[バッチ実行] process_receipt_files.bat をダブルクリック
  ↓
  ┌─────────────────────────────┐
  │ 以下、全て自動処理          │
  │ - ファイル解析              │
  │ - ローカルアーカイブ        │
  │ - ネットワークストレージ同期（2系統）       │
  │ - データベース登録          │
  │ - ログ出力                  │
  └─────────────────────────────┘
  ↓
[完了] 処理結果を画面表示 + ログファイル出力
```

### 1.3 使用するツール

| ツール | 用途 | 言語 | 場所 |
|--------|------|------|------|
| **process_receipt_files.bat** | メイン処理バッチ | Batch | tools/ |
| **file_processor.ps1** | ファイル処理オーケストレーター | PowerShell | tools/ |
| **file_renamer3.ps1** | ファイル名解析（既存） | PowerShell | tools/ |
| **csv_parser.py** | CSV解析（オプション） | Python | tools/ |
| **metadata_builder.py** | メタデータ構築（オプション） | Python | tools/ |

---

## 2. 全体フロー

### 2.1 フローチャート

```
┌────────────────────────────────────────────────────────────┐
│ フェーズ1: ダウンロード（手動）                            │
└────────────────────────────────────────────────────────────┘
    │
    │ レセプトオンラインシステムからダウンロード
    │
    ↓
c:\Receipt\RDAS\input\csv\
c:\Receipt\RDAS\input\pdf\
    │
    │ [ユーザー操作] process_receipt_files.bat 実行
    │
    ↓
┌────────────────────────────────────────────────────────────┐
│ フェーズ2: ファイル解析（自動）                            │
│ - file_renamer3.ps1 で全ファイル解析                       │
│ - 帳票種別、支払機関、調剤年月、決算期を判定              │
└────────────────────────────────────────────────────────────┘
    │
    ↓
┌────────────────────────────────────────────────────────────┐
│ フェーズ3: ローカルアーカイブ（自動）                      │
│ archive/決算期/調剤年月/支払機関/ にファイルコピー         │
└────────────────────────────────────────────────────────────┘
    │
    ↓
┌────────────────────────────────────────────────────────────┐
│ フェーズ4: ネットワークストレージ同期（2系統、自動）                       │
│ A. レセプト保存フォルダ: 西暦/月/支払機関/               │
│ B. .ReceiptArchive: 決算期/（フラット）                   │
└────────────────────────────────────────────────────────────┘
    │
    ↓
┌────────────────────────────────────────────────────────────┐
│ フェーズ5: データベース登録（自動）                        │
│ - file_registry にメタデータ登録                          │
│ - settlement_periods のファイル数更新                     │
│ - processing_log に処理ログ記録                           │
└────────────────────────────────────────────────────────────┘
    │
    ↓
┌────────────────────────────────────────────────────────────┐
│ 完了: input/ フォルダをクリーンアップ                      │
│ - 処理成功ファイルを削除                                   │
│ - 処理結果を画面表示                                       │
│ - ログファイル出力                                         │
└────────────────────────────────────────────────────────────┘
```

### 2.2 処理の前提条件

**必須条件**:
1. レセプトオンラインシステムからファイルをダウンロード済み
2. input/csv/ または input/pdf/ にファイルが配置されている
3. ネットワークドライブ（Z:）にアクセス可能
4. rdas_master.db と rdas_index.db が初期化されている

**推奨条件**:
1. 管理者権限でログイン（ネットワークストレージ書き込み権限）
2. 十分なディスク容量（ローカル: 10GB以上、ネットワークストレージ: 50GB以上）
3. ネットワーク接続が安定している

---

## 3. フェーズ1: ダウンロード（手動）

### 3.1 ダウンロード操作

**操作者**: 店舗スタッフ（レセプト担当者）
**頻度**: 月2回
**所要時間**: 15-30分

**手順**:
1. レセプトオンラインシステムにログイン
2. 各種帳票等メニューから帳票をダウンロード
   - CSVファイル: 一括ダウンロード機能を使用
   - PDFファイル: 個別ダウンロードまたは一括ダウンロード
3. ダウンロード先として以下のフォルダを指定:
   ```
   c:\Receipt\RDAS\input\csv\
   c:\Receipt\RDAS\input\pdf\
   ```

### 3.2 ダウンロード対象ファイル

**主要4帳票（必須）**:
- fixf: 請求確定状況
- fmei: 振込額明細
- henr: 返戻内訳書（CSV + PDF）
- zogn: 増減点連絡書（CSV + PDF）

**補助帳票（推奨）**:
- fggk: 振込額合計
- sast: 再審査等支払調整額通知票
- shst: 突合点検調整額通知票
- tttr: 突合点検調整額連絡票
- その他必要に応じて

### 3.3 ダウンロード後の確認

**チェックポイント**:
1. input/csv/ と input/pdf/ にファイルが存在する
2. ファイル名が正しい形式（RTxxxx..., MTxxxx...）
3. ファイルサイズが0バイトでない
4. 社保・国保・労災の3支払機関分が揃っている（該当する場合）

---

## 4. フェーズ2: ファイル解析

### 4.1 実行トリガー

**実行方法**: process_receipt_files.bat をダブルクリック

**バッチファイルの内容**:
```batch
@echo off
echo ========================================
echo RDAS ファイル処理バッチ
echo ========================================
echo.

REM PowerShell実行ポリシーの一時変更
PowerShell -ExecutionPolicy Bypass -File "%~dp0file_processor.ps1"

echo.
echo 処理が完了しました。
echo ログファイル: logs\rdas_%date:~0,4%%date:~5,2%%date:~8,2%.log
echo.
pause
```

### 4.2 ファイル解析処理（file_processor.ps1）

**処理内容**:
1. input/ フォルダ内の全ファイルをスキャン
2. 各ファイルに対して file_renamer3.ps1 を呼び出し
3. ファイル名から以下の情報を抽出:
   - 帳票種別（DocId: fixf, henr, etc.）
   - 支払機関コード（PayerCd: 1=社保, 2=国保, 3=労災）
   - 調剤年月（DispenseYM: YYYYMM）
   - 請求年月（BillingYM: YYYYMM）
   - 決算期（SettlementPeriod: 2025H1, etc.）

**file_renamer3.ps1 の呼び出し例**:
```powershell
# ファイル解析
$result = & "$PSScriptRoot\file_renamer3.ps1" -FilePath $file.FullName -ParseOnly

if ($result.Valid) {
    $fileInfo = @{
        OriginalFilename = $file.Name
        DocumentType     = $result.DocId
        PayerCode        = $result.PayerCd
        PayerType        = Get-PayerTypeName $result.PayerCd  # 1→社保, 2→国保, 3→労災
        DispenseYM       = "{0:D4}{1:D2}" -f $result.DispYr, $result.DispMo
        BillingYM        = "{0:D4}{1:D2}" -f $result.BillYr, $result.BillMo
        SettlementPeriod = Get-SettlementPeriod $result.DispYr $result.DispMo
        FileType         = $file.Extension.TrimStart('.')
        FileSize         = $file.Length
        FileHash         = Get-FileHash -Path $file.FullName -Algorithm SHA256 | Select-Object -ExpandProperty Hash
    }
}
```

### 4.3 決算期の判定ロジック

**調剤年月から決算期を判定**:
```powershell
function Get-SettlementPeriod {
    param(
        [int]$year,   # 調剤年（例: 2025）
        [int]$month   # 調剤月（例: 2）
    )

    if ($month -ge 2 -and $month -le 7) {
        # 上半期（2-7月）
        $half = "H1"
        $periodName = "${year}年度上半期_${year}-02_${year}-07"
        $periodId = "${year}H1"
    } elseif ($month -ge 8) {
        # 下半期（8-12月）→ その年度
        $half = "H2"
        $nextYear = $year + 1
        $periodName = "${year}年度下半期_${year}-08_${nextYear}-01"
        $periodId = "${year}H2"
    } else {
        # 1月 → 前年度の下半期
        $prevYear = $year - 1
        $half = "H2"
        $periodName = "${prevYear}年度下半期_${prevYear}-08_${year}-01"
        $periodId = "${prevYear}H2"
    }

    return @{
        PeriodId   = $periodId
        PeriodName = $periodName
        Half       = $half
    }
}
```

### 4.4 エラー検出

**解析エラーの条件**:
- ファイル名が既知のパターンに一致しない
- 必須フィールド（DocId, PayerCd, など）が抽出できない
- 日付が不正（例: 13月、00月）

**エラー時の処理**:
1. エラーログに記録
2. input/error/ フォルダに移動
3. 処理継続（他のファイルは処理する）
4. 最終的にエラーファイル一覧を表示

---

## 5. フェーズ3: ローカルアーカイブ

### 5.1 ディレクトリ生成

**ターゲットパス構築**:
```powershell
# 例: RThenr2044514562650706.csv
# → 調剤年月: 202502, 支払機関: 国保, 決算期: 2025H1

$targetPath = Join-Path $archiveRoot @(
    "2025年度上半期_2025-02_2025-07",
    "202502_令和07年02月",
    "国保",
    "RThenr2044514562650706.csv"
)
```

**ディレクトリ作成ロジック**:
```powershell
# 決算期フォルダ
$periodFolder = Join-Path $archiveRoot $fileInfo.SettlementPeriod.PeriodName
if (-not (Test-Path $periodFolder)) {
    New-Item -Path $periodFolder -ItemType Directory -Force | Out-Null
}

# 調剤年月フォルダ
$dispenseFolder = "{0}_令和{1:D2}年{2:D2}月" -f $fileInfo.DispenseYM, $eraYear, $month
$dispenseFullPath = Join-Path $periodFolder $dispenseFolder
if (-not (Test-Path $dispenseFullPath)) {
    New-Item -Path $dispenseFullPath -ItemType Directory -Force | Out-Null
}

# 支払機関フォルダ
$payerFolder = Join-Path $dispenseFullPath $fileInfo.PayerType
if (-not (Test-Path $payerFolder)) {
    New-Item -Path $payerFolder -ItemType Directory -Force | Out-Null
}
```

### 5.2 ファイルコピー

**コピー処理**:
```powershell
$sourcePath = $file.FullName
$destPath = Join-Path $payerFolder $file.Name

# 既存ファイルチェック
if (Test-Path $destPath) {
    # ハッシュ値で同一ファイルか確認
    $existingHash = Get-FileHash -Path $destPath -Algorithm SHA256 | Select-Object -ExpandProperty Hash
    if ($existingHash -eq $fileInfo.FileHash) {
        Write-Log "INFO" "ファイル既存（スキップ）: $($file.Name)"
        return $null  # スキップ
    } else {
        # 異なるファイル → タイムスタンプ付きで保存
        $timestamp = Get-Date -Format "yyyyMMddHHmmss"
        $baseName = [System.IO.Path]::GetFileNameWithoutExtension($file.Name)
        $extension = [System.IO.Path]::GetExtension($file.Name)
        $destPath = Join-Path $payerFolder "${baseName}_${timestamp}${extension}"
        Write-Log "WARN" "ファイル重複（タイムスタンプ付き保存）: $($file.Name)"
    }
}

# ファイルコピー
Copy-Item -Path $sourcePath -Destination $destPath -Force
Write-Log "INFO" "ローカルアーカイブ完了: $destPath"
```

### 5.3 metadata.json の生成

**決算期メタデータファイル**:
```json
{
  "settlement_period": "2025H1",
  "period_name": "2025年度上半期_2025-02_2025-07",
  "start_ym": "202502",
  "end_ym": "202507",
  "created_at": "2025-03-01T10:00:00",
  "total_files": 504,
  "total_csv": 252,
  "total_pdf": 252,
  "months": [
    {
      "ym": "202502",
      "name": "202502_令和07年02月",
      "file_count": 84
    },
    {
      "ym": "202503",
      "name": "202503_令和07年03月",
      "file_count": 84
    }
  ]
}
```

**生成タイミング**: 決算期フォルダの初回作成時 + 処理完了時に更新

---

## 6. フェーズ4: ネットワークストレージ同期（2系統）

### 6.1 ネットワークストレージ接続確認

**前提条件チェック**:
```powershell
# ネットワークストレージドライブの存在確認
$networkDrive = "Z:"
if (-not (Test-Path $networkDrive)) {
    Write-Log "ERROR" "ネットワークストレージドライブ（Z:）にアクセスできません"
    throw "ネットワークストレージドライブが見つかりません"
}

# 店舗フォルダの確認
$storeFolder = "0000001_サンプル店"  # config.json から取得
$networkStorePath = Join-Path $networkDrive "receipt-archive" $storeFolder
if (-not (Test-Path $networkStorePath)) {
    New-Item -Path $networkStorePath -ItemType Directory -Force | Out-Null
    Write-Log "INFO" "ネットワークストレージ店舗フォルダ作成: $networkStorePath"
}
```

### 6.2 系統A: レセプト保存フォルダ

**ターゲットパス構築**:
```powershell
# 例: RThenr2044514562650706.csv
# → 調剤年月: 202502, 支払機関: 国保
# → Z:\receipt-archive\0000001_サンプル店\レセプト保存フォルダ\2025\02_2月\国保\

$year = $fileInfo.DispenseYM.Substring(0, 4)  # 2025
$month = $fileInfo.DispenseYM.Substring(4, 2)  # 02

$targetPath = Join-Path $networkStorePath @(
    "レセプト保存フォルダ",
    $year,
    "${month}_${month}月",
    $fileInfo.PayerType,
    $file.Name
)
```

**ディレクトリ生成とコピー**:
```powershell
$receiptFolder = Join-Path $networkStorePath "レセプト保存フォルダ"
$yearFolder = Join-Path $receiptFolder $year
$monthFolder = Join-Path $yearFolder "${month}_${month}月"
$payerFolder = Join-Path $monthFolder $fileInfo.PayerType

# ディレクトリ作成
if (-not (Test-Path $payerFolder)) {
    New-Item -Path $payerFolder -ItemType Directory -Force | Out-Null
}

# ファイルコピー
$destPath = Join-Path $payerFolder $file.Name
Copy-Item -Path $sourcePath -Destination $destPath -Force
Write-Log "INFO" "ネットワークストレージレセプト保存フォルダ同期完了: $destPath"
```

### 6.3 系統B: .ReceiptArchive（システム用）

**ターゲットパス構築**:
```powershell
# 例: RThenr2044514562650706.csv
# → 決算期: 2025年度上半期_2025-02_2025-07
# → Z:\receipt-archive\0000001_サンプル店\.ReceiptArchive\2025年度上半期_2025-02_2025-07\

$targetPath = Join-Path $networkStorePath @(
    ".ReceiptArchive",
    $fileInfo.SettlementPeriod.PeriodName,
    $file.Name
)
```

**隠しフォルダの作成**:
```powershell
$archiveFolder = Join-Path $networkStorePath ".ReceiptArchive"

# .ReceiptArchive フォルダ作成（隠しフォルダ）
if (-not (Test-Path $archiveFolder)) {
    New-Item -Path $archiveFolder -ItemType Directory -Force | Out-Null
    # 隠し属性を設定
    (Get-Item $archiveFolder).Attributes += 'Hidden'
    Write-Log "INFO" ".ReceiptArchive フォルダ作成（隠しフォルダ）: $archiveFolder"
}

# 決算期フォルダ作成
$periodFolder = Join-Path $archiveFolder $fileInfo.SettlementPeriod.PeriodName
if (-not (Test-Path $periodFolder)) {
    New-Item -Path $periodFolder -ItemType Directory -Force | Out-Null
}

# ファイルコピー（フラット構造）
$destPath = Join-Path $periodFolder $file.Name
Copy-Item -Path $sourcePath -Destination $destPath -Force
Write-Log "INFO" "ネットワークストレージ .ReceiptArchive 同期完了: $destPath"
```

### 6.4 同期エラーハンドリング

**ネットワークエラー時の処理**:
```powershell
try {
    Copy-Item -Path $sourcePath -Destination $destPath -Force -ErrorAction Stop
} catch {
    Write-Log "ERROR" "ネットワークストレージ同期エラー: $destPath"
    Write-Log "ERROR" "エラー詳細: $($_.Exception.Message)"

    # リトライ処理（3回まで）
    $retryCount = 0
    $maxRetries = 3
    $success = $false

    while ($retryCount -lt $maxRetries -and -not $success) {
        Start-Sleep -Seconds 5
        $retryCount++
        Write-Log "INFO" "リトライ $retryCount/$maxRetries : $destPath"

        try {
            Copy-Item -Path $sourcePath -Destination $destPath -Force -ErrorAction Stop
            $success = $true
            Write-Log "INFO" "リトライ成功: $destPath"
        } catch {
            Write-Log "WARN" "リトライ失敗: $($_.Exception.Message)"
        }
    }

    if (-not $success) {
        # 3回失敗 → エラーリストに追加
        $script:networkErrors += $file.Name
    }
}
```

---

## 7. フェーズ5: データベース登録

### 7.1 file_registry への登録

**SQL INSERT文の生成**:
```powershell
$fileId = [guid]::NewGuid().ToString()

$sql = @"
INSERT INTO file_registry (
    file_id, original_filename,
    file_path_local, file_path_network_receipt, file_path_network_archive,
    file_type, file_size, file_hash,
    document_type, payer_type, payer_code,
    pharmacy_code, prefecture_code,
    dispense_ym, billing_ym, settlement_period,
    downloaded_at, processed_at,
    metadata_json
) VALUES (
    '$fileId', '$($fileInfo.OriginalFilename)',
    '$localRelPath', '$networkReceiptRelPath', '$networkArchiveRelPath',
    '$($fileInfo.FileType)', $($fileInfo.FileSize), '$($fileInfo.FileHash)',
    '$($fileInfo.DocumentType)', '$($fileInfo.PayerType)', '$($fileInfo.PayerCode)',
    '$($fileInfo.PharmacyCode)', '$($fileInfo.PrefectureCode)',
    '$($fileInfo.DispenseYM)', '$($fileInfo.BillingYM)', '$($fileInfo.SettlementPeriod.PeriodId)',
    datetime('now'), datetime('now'),
    '$metadataJson'
)
"@
```

**SQLiteへの登録**:
```powershell
# SQLiteコマンドの実行
$dbPath = "c:\Receipt\RDAS\database\rdas_index.db"
$result = sqlite3 $dbPath $sql

if ($LASTEXITCODE -eq 0) {
    Write-Log "INFO" "DB登録成功: $($fileInfo.OriginalFilename) (ID: $fileId)"
} else {
    Write-Log "ERROR" "DB登録失敗: $($fileInfo.OriginalFilename)"
    $script:dbErrors += $file.Name
}
```

### 7.2 重複チェック

**ハッシュ値による重複検出**:
```powershell
# 登録前に重複チェック
$checkSql = @"
SELECT file_id, original_filename, processed_at
FROM file_registry
WHERE file_hash = '$($fileInfo.FileHash)'
LIMIT 1
"@

$existing = sqlite3 $dbPath $checkSql

if ($existing) {
    Write-Log "WARN" "ファイル重複（DB登録スキップ）: $($fileInfo.OriginalFilename)"
    Write-Log "WARN" "既存レコード: $existing"
    return $null  # スキップ
}
```

### 7.3 settlement_periods の更新

**ファイル数カウントの更新**:

トリガーで自動更新されるが、手動更新も可能：
```sql
UPDATE settlement_periods
SET total_files = (
    SELECT COUNT(*) FROM file_registry
    WHERE settlement_period = '2025H1'
),
total_csv = (
    SELECT COUNT(*) FROM file_registry
    WHERE settlement_period = '2025H1' AND file_type = 'csv'
),
total_pdf = (
    SELECT COUNT(*) FROM file_registry
    WHERE settlement_period = '2025H1' AND file_type = 'pdf'
)
WHERE period_id = '2025H1';
```

### 7.4 processing_log への記録

**処理ログの記録**:
```powershell
$logSql = @"
INSERT INTO processing_log (
    process_type, target_period, target_date,
    files_processed, files_succeeded, files_failed, files_skipped,
    started_at, completed_at,
    user_name, hostname, note
) VALUES (
    'import', '$periodId', '$targetDate',
    $totalFiles, $successCount, $errorCount, $skipCount,
    '$startTime', datetime('now'),
    '$env:USERNAME', '$env:COMPUTERNAME', '$note'
)
"@

sqlite3 $dbPath $logSql
```

---

## 8. エラーハンドリング

### 8.1 エラーの分類

| エラー種別 | 説明 | 対処 |
|-----------|------|------|
| **解析エラー** | ファイル名が既知パターンに一致しない | input/error/ に移動、手動確認 |
| **ディスク容量不足** | ローカルディスクまたはネットワークストレージの容量不足 | 処理中断、容量確保後に再実行 |
| **ネットワークエラー** | ネットワークストレージ接続不可 | リトライ3回、失敗後はエラーリスト記録 |
| **DB登録エラー** | SQLite書き込み失敗 | エラーログ記録、処理継続 |
| **重複ファイル** | 同じファイルが既に登録済み | スキップ（ログに記録） |

### 8.2 エラー時の処理フロー

```powershell
try {
    # メイン処理
    Process-File $file
} catch {
    $errorType = Get-ErrorType $_.Exception

    switch ($errorType) {
        "ParseError" {
            # input/error/ に移動
            Move-Item -Path $file.FullName -Destination $errorFolder -Force
            Write-Log "ERROR" "解析エラー: $($file.Name) → error/ に移動"
        }
        "DiskSpaceError" {
            # 処理中断
            Write-Log "FATAL" "ディスク容量不足: 処理を中断します"
            throw "ディスク容量不足"
        }
        "NetworkError" {
            # リトライ後、エラーリストに追加
            $script:networkErrors += $file.Name
            Write-Log "ERROR" "ネットワークエラー: $($file.Name)"
        }
        default {
            # その他のエラー
            $script:unknownErrors += $file.Name
            Write-Log "ERROR" "予期しないエラー: $($file.Name) - $($_.Exception.Message)"
        }
    }
}
```

### 8.3 エラーログの出力

**ログファイル形式**:
```
2025-11-30 10:00:00 [INFO] 処理開始: 15ファイル
2025-11-30 10:00:01 [INFO] ファイル解析完了: RTfixf....csv
2025-11-30 10:00:02 [INFO] ローカルアーカイブ完了: archive/2025H1/202502/社保/RTfixf....csv
2025-11-30 10:00:03 [INFO] ネットワークストレージ同期完了: Z:\...\2025\02_2月\社保\RTfixf....csv
2025-11-30 10:00:04 [INFO] DB登録成功: RTfixf....csv (ID: a1b2c3d4-...)
2025-11-30 10:00:05 [WARN] ファイル重複（スキップ）: RThenr....csv
2025-11-30 10:00:06 [ERROR] ネットワークストレージ同期エラー: RTzogn....csv - ネットワークエラー
2025-11-30 10:00:10 [INFO] 処理完了: 成功13, 失敗1, スキップ1
```

---

## 9. ログ出力

### 9.1 ログファイルの配置

```
c:\Receipt\RDAS\logs\
├─ rdas_20251130.log       # 本日のログ
├─ rdas_20251129.log       # 前日のログ
└─ ...
```

### 9.2 ログレベル

| レベル | 用途 | 例 |
|--------|------|-----|
| **INFO** | 通常処理 | ファイル解析完了、コピー完了、DB登録成功 |
| **WARN** | 警告（処理継続） | ファイル重複、リトライ成功 |
| **ERROR** | エラー（処理継続） | ネットワークストレージ同期失敗、DB登録失敗 |
| **FATAL** | 致命的エラー（処理中断） | ディスク容量不足、ネットワークストレージアクセス不可 |

### 9.3 ログ出力関数

```powershell
function Write-Log {
    param(
        [string]$Level,    # INFO, WARN, ERROR, FATAL
        [string]$Message
    )

    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logMessage = "$timestamp [$Level] $Message"

    # コンソール出力（色分け）
    switch ($Level) {
        "INFO"  { Write-Host $logMessage -ForegroundColor Green }
        "WARN"  { Write-Host $logMessage -ForegroundColor Yellow }
        "ERROR" { Write-Host $logMessage -ForegroundColor Red }
        "FATAL" { Write-Host $logMessage -ForegroundColor Magenta }
    }

    # ログファイル出力
    $logFile = "c:\Receipt\RDAS\logs\rdas_$(Get-Date -Format 'yyyyMMdd').log"
    Add-Content -Path $logFile -Value $logMessage -Encoding UTF8
}
```

### 9.4 ログローテーション

**自動削除ルール**:
- 30日以上前のログファイルは自動削除
- 合計サイズが1GBを超えた場合、古いログから削除

```powershell
# ログローテーション（処理開始時に実行）
$logFolder = "c:\Receipt\RDAS\logs"
$retentionDays = 30

Get-ChildItem -Path $logFolder -Filter "rdas_*.log" |
    Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-$retentionDays) } |
    Remove-Item -Force

Write-Log "INFO" "ログローテーション完了: $retentionDays 日以上前のログを削除"
```

---

## 10. 運用手順

### 10.1 日常運用（月2回）

**手順**:
1. レセプトオンラインシステムからファイルをダウンロード
   - ダウンロード先: `c:\Receipt\RDAS\input\csv\` および `input\pdf\`
2. `process_receipt_files.bat` をダブルクリック
3. 処理完了を待つ（約1-2分）
4. 処理結果を確認
   - 成功件数、失敗件数、スキップ件数
   - エラーがある場合は `logs\rdas_YYYYMMDD.log` を確認

### 10.2 初回セットアップ

**手順**:
1. RDASフォルダ構造を作成
   ```batch
   mkdir c:\Receipt\RDAS\config
   mkdir c:\Receipt\RDAS\input\csv
   mkdir c:\Receipt\RDAS\input\pdf
   mkdir c:\Receipt\RDAS\archive
   mkdir c:\Receipt\RDAS\database
   mkdir c:\Receipt\RDAS\export
   mkdir c:\Receipt\RDAS\logs
   mkdir c:\Receipt\RDAS\tools
   ```

2. データベースを初期化
   ```powershell
   cd c:\Receipt\RDAS\database
   sqlite3 rdas_master.db < init_rdas_master.sql
   sqlite3 rdas_index.db < init_rdas_index.sql
   ```

3. 設定ファイルを作成
   - `config\config.json`: 店舗コード、ネットワークストレージパスなど
   - `config\document_type_mapping.json`: 帳票種別マッピング

4. ツールを配置
   - `tools\process_receipt_files.bat`
   - `tools\file_processor.ps1`
   - `tools\file_renamer3.ps1`（既存）

5. ネットワークドライブをマッピング
   ```batch
   net use Z: \\network-server\receipt-archive
   ```

### 10.3 トラブルシューティング

**問題: ネットワークストレージにアクセスできない**
- 原因: ネットワークドライブが切断されている
- 対処: `net use Z: \\network-server\receipt-archive` を再実行

**問題: DB登録エラーが発生する**
- 原因: rdas_index.db が破損している可能性
- 対処:
  1. `database\rdas_index.db` をバックアップ
  2. `sqlite3 rdas_index.db "PRAGMA integrity_check;"`で整合性チェック
  3. 破損している場合は再初期化

**問題: input/ フォルダのファイルが処理されない**
- 原因: ファイル名が既知パターンに一致しない
- 対処: `logs\` でエラー内容を確認、必要に応じて手動処理

### 10.4 定期メンテナンス

**月次メンテナンス**:
1. ログファイルの確認（エラーの傾向分析）
2. ディスク容量の確認
3. ネットワークストレージバックアップの検証

**四半期メンテナンス**:
1. データベースの最適化
   ```sql
   VACUUM;
   ANALYZE;
   ```
2. 古いログファイルの手動削除（30日以上前）
3. 処理統計の確認
   ```sql
   SELECT process_type, COUNT(*), AVG(duration_seconds)
   FROM processing_log
   WHERE started_at >= date('now', '-90 days')
   GROUP BY process_type;
   ```

---

**文書管理番号**: RDAS-FLOW-SPEC-2025-001
**作成日**: 2025-11-30
**更新日**: 2025-11-30
**関連ドキュメント**:
- FILE_PATTERN_SPEC.md v1.0.0
- RDAS_DIRECTORY_SPEC.md v1.0.0
- RDAS_DATABASE_SPEC.md v1.0.0
- RDAS_API_SPEC.md

**変更履歴**:
- v1.0.0 (2025-11-30): 初版作成
