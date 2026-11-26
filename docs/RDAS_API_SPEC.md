# RDAS API 仕様書 (RDAS API Specification)

**Document Version:** 1.0.0
**Last Updated:** 2025-11-30
**System:** RDAS (Receipt Document Archive System)

---

## 目次 (Table of Contents)

1. [概要 (Overview)](#1-概要-overview)
2. [API設計方針 (API Design Policy)](#2-api設計方針-api-design-policy)
3. [連携プロジェクト定義 (Integration Projects)](#3-連携プロジェクト定義-integration-projects)
4. [データ提供API (Data Provision API)](#4-データ提供api-data-provision-api)
5. [JSONフォーマット定義 (JSON Format Specification)](#5-jsonフォーマット定義-json-format-specification)
6. [エンドポイント一覧 (Endpoint List)](#6-エンドポイント一覧-endpoint-list)
7. [エラーハンドリング (Error Handling)](#7-エラーハンドリング-error-handling)
8. [セキュリティ仕様 (Security Specification)](#8-セキュリティ仕様-security-specification)
9. [将来拡張 (Future Extensions)](#9-将来拡張-future-extensions)
10. [変更履歴 (Changelog)](#10-変更履歴-changelog)

---

## 1. 概要 (Overview)

### 1.1 目的

RDAS APIは、レセプト帳票アーカイブシステム（RDAS）が他システムに対してデータを提供するためのインターフェース仕様です。

**主な目的:**
- ファイルメタデータの検索・取得
- 決算期データの集計・エクスポート
- プロジェクト間のデータ連携
- 統一されたJSONフォーマットでのデータ交換

### 1.2 API種別

RDASは以下の2種類のAPIを提供します:

| API種別 | 実装方式 | 用途 | 優先度 |
|---------|---------|------|--------|
| **File-based API** | JSONファイル出力 | バッチ処理、データエクスポート | Phase 1（必須） |
| **REST API** | HTTP/JSON | リアルタイム検索、Web連携 | Phase 2（将来拡張） |

**Phase 1（v1.0.0）では、File-based APIのみを実装します。**

### 1.3 前提システム

RDASは以下のシステムコンポーネントに依存します:

- **file_renamer3.ps1** - ファイル名解析エンジン
- **rdas_master.db** - マスターデータベース
- **rdas_index.db** - ファイルインデックスデータベース
- **ネットワークストレージ Network Storage** - ファイル実体保存先

---

## 2. API設計方針 (API Design Policy)

### 2.1 基本方針

1. **データ中心設計**
   RDASは「データ提供者」として、ファイルメタデータとパス情報を提供します。
   業務ロジック（決算処理、返戻分析等）は連携プロジェクト側で実装します。

2. **疎結合アーキテクチャ**
   各プロジェクトは独立して開発・デプロイ可能とします。
   JSONファイルによる非同期データ連携を基本とします。

3. **標準フォーマット**
   すべてのJSONデータは統一されたスキーマに従います。
   日付はISO 8601形式（`YYYY-MM-DD`）、文字コードはUTF-8を使用します。

4. **後方互換性**
   APIバージョンアップ時も既存フィールドの削除は行いません。
   新規フィールドの追加は常に`nullable`とします。

### 2.2 命名規則

**JSONファイル命名:**
```
{api_name}_{target}_{settlement_period}.json
```

**例:**
- `file_list_all_2025年度上半期_2025-02_2025-07.json`
- `settlement_summary_fixf_2025年度上半期_2025-02_2025-07.json`
- `export_metadata_henr_202505.json`

**フィールド命名:**
- **snake_case** を使用（例: `file_id`, `settlement_period`）
- **日本語フィールド名は使用しない**（コメントで日本語説明を付与）

### 2.3 出力先ディレクトリ

```
c:\Receipt\RDAS\
├─ api\
│   ├─ exports\             # データエクスポート（JSON）
│   │   ├─ file_list\       # ファイル一覧
│   │   ├─ settlement\      # 決算期集計
│   │   └─ metadata\        # メタデータ抽出
│   ├─ requests\            # API要求（将来拡張）
│   └─ responses\           # API応答（将来拡張）
```

---

## 3. 連携プロジェクト定義 (Integration Projects)

### 3.1 連携プロジェクト一覧

| プロジェクト名 | 英名 | 役割 | 主要データ |
|--------------|------|------|-----------|
| 決算処理システム | settlement-processor | 決算期ごとの請求・振込確認 | fixf, fmei |
| 返戻分析システム | return-analyzer | 返戻理由分析・対策立案 | henr, zogn |
| Box提出管理システム | box-upload-manager | Box経由での本部提出管理 | 全帳票PDF |
| エラー分析システム | error-analyzer | エラーレセプト分析 | sakr, sast |

### 3.2 各プロジェクトのデータニーズ

#### 3.2.1 settlement-processor（決算処理システム）

**目的:** 決算期ごとの請求確定状況と振込額を確認

**必要データ:**
- 請求確定状況（fixf）のCSVファイルパス
- 振込額明細（fmei）のCSVファイルパス
- 決算期（settlement_period）別の集計

**API要求:**
```json
{
  "api": "file_list",
  "settlement_period": "2025年度上半期_2025-02_2025-07",
  "document_types": ["fixf", "fmei"]
}
```

**期待出力:** ファイルパス一覧（後述 4.1参照）

#### 3.2.2 return-analyzer（返戻分析システム）

**目的:** 返戻理由の集計・分析・対策立案

**必要データ:**
- 返戻内訳書（henr）のCSVファイルパス
- 増減点連絡書（zogn）のCSVファイルパス
- 調剤年月（dispense_ym）ごとの集計

**API要求:**
```json
{
  "api": "file_list",
  "settlement_period": "2025年度上半期_2025-02_2025-07",
  "document_types": ["henr", "zogn"]
}
```

#### 3.2.3 box-upload-manager（Box提出管理システム）

**目的:** Boxクラウドへの帳票提出とバージョン管理

**必要データ:**
- ネットワークストレージ上の`レセプト保存フォルダ`のパス
- ファイルハッシュ（重複チェック用）
- 支払機関別のフォルダ構造

**API要求:**
```json
{
  "api": "file_list",
  "settlement_period": "2025年度上半期_2025-02_2025-07",
  "file_type": "pdf",
  "include_network_receipt_path": true
}
```

#### 3.2.4 error-analyzer（エラー分析システム）

**目的:** 再審査・エラーレセプトの分析

**必要データ:**
- 再審査請求書（sakr）のCSVファイルパス
- 再審査決定通知書（sast）のCSVファイルパス

**API要求:**
```json
{
  "api": "file_list",
  "document_types": ["sakr", "sast"]
}
```

---

## 4. データ提供API (Data Provision API)

### 4.1 API-001: ファイル一覧取得 (File List Export)

**概要:** 指定条件に合致するファイルのメタデータ一覧をJSON出力

**入力パラメータ（PowerShellスクリプト）:**

```powershell
param(
    [string]$SettlementPeriod,      # 決算期（例: "2025年度上半期_2025-02_2025-07"）
    [string[]]$DocumentTypes,       # 帳票種別（例: @("fixf", "fmei")）
    [string]$PayerType,             # 支払機関種別（"社保", "国保", "労災"）
    [string]$FileType,              # ファイル種別（"csv", "pdf"）
    [string]$DispenseYM,            # 調剤年月（例: "202505"）
    [string]$BillingYM,             # 請求年月（例: "202506"）
    [bool]$IncludeNetworkPath = $false  # ネットワークストレージパス含む
)
```

**実装例:**

```powershell
# Export-FileList.ps1
param(
    [Parameter(Mandatory=$true)]
    [string]$SettlementPeriod,

    [string[]]$DocumentTypes = @(),
    [string]$PayerType = $null,
    [string]$FileType = $null,
    [bool]$IncludeNetworkPath = $false
)

# SQLite接続
$dbPath = "c:\Receipt\RDAS\database\rdas_index.db"
Add-Type -Path "System.Data.SQLite.dll"
$conn = New-Object System.Data.SQLite.SQLiteConnection
$conn.ConnectionString = "Data Source=$dbPath;Version=3;"
$conn.Open()

# クエリ構築
$query = @"
SELECT
    file_id,
    original_filename,
    file_path_local,
    file_path_network_receipt,
    file_path_network_archive,
    file_type,
    file_size,
    file_hash,
    document_type,
    payer_type,
    payer_code,
    pharmacy_code,
    prefecture_code,
    dispense_ym,
    billing_ym,
    settlement_period,
    downloaded_at,
    processed_at,
    exported_to
FROM file_registry
WHERE settlement_period = @settlement
"@

# パラメータ追加
$params = @{ settlement = $SettlementPeriod }

if ($DocumentTypes.Count -gt 0) {
    $docList = ($DocumentTypes | ForEach-Object { "'$_'" }) -join ","
    $query += " AND document_type IN ($docList)"
}

if ($PayerType) {
    $query += " AND payer_type = @payer"
    $params.payer = $PayerType
}

if ($FileType) {
    $query += " AND file_type = @filetype"
    $params.filetype = $FileType
}

$query += " ORDER BY dispense_ym, document_type, payer_type"

# 実行
$cmd = $conn.CreateCommand()
$cmd.CommandText = $query
foreach ($key in $params.Keys) {
    $cmd.Parameters.AddWithValue("@$key", $params[$key]) | Out-Null
}

$reader = $cmd.ExecuteReader()
$files = @()

while ($reader.Read()) {
    $file = @{
        file_id           = $reader["file_id"]
        filename          = $reader["original_filename"]
        local_path        = $reader["file_path_local"]
        file_type         = $reader["file_type"]
        file_size         = $reader["file_size"]
        file_hash         = $reader["file_hash"]
        document_type     = $reader["document_type"]
        payer_type        = $reader["payer_type"]
        payer_code        = $reader["payer_code"]
        pharmacy_code     = $reader["pharmacy_code"]
        prefecture_code   = $reader["prefecture_code"]
        dispense_ym       = $reader["dispense_ym"]
        billing_ym        = $reader["billing_ym"]
        settlement_period = $reader["settlement_period"]
        downloaded_at     = $reader["downloaded_at"]
        processed_at      = $reader["processed_at"]
    }

    if ($IncludeNetworkPath) {
        $file.network_receipt_path = $reader["file_path_network_receipt"]
        $file.network_archive_path = $reader["file_path_network_archive"]
    }

    $files += $file
}

$reader.Close()
$conn.Close()

# JSON出力
$output = @{
    api_version       = "1.0.0"
    generated_at      = (Get-Date -Format "yyyy-MM-dd HH:mm:ss")
    settlement_period = $SettlementPeriod
    total_files       = $files.Count
    filters_applied   = @{
        document_types = $DocumentTypes
        payer_type     = $PayerType
        file_type      = $FileType
    }
    files = $files
}

$outputFile = "c:\Receipt\RDAS\api\exports\file_list\file_list_$($SettlementPeriod).json"
$output | ConvertTo-Json -Depth 10 | Out-File -FilePath $outputFile -Encoding UTF8

Write-Host "Exported $($files.Count) files to $outputFile" -ForegroundColor Green
```

**出力JSONサンプル:**

```json
{
  "api_version": "1.0.0",
  "generated_at": "2025-11-30 14:35:22",
  "settlement_period": "2025年度上半期_2025-02_2025-07",
  "total_files": 2,
  "filters_applied": {
    "document_types": ["fixf", "fmei"],
    "payer_type": null,
    "file_type": "csv"
  },
  "files": [
    {
      "file_id": "a3c5e7f9-1234-5678-90ab-cdef12345678",
      "filename": "01_5107070001030620250625.csv",
      "local_path": "archive\\2025年度上半期_2025-02_2025-07\\202505_令和07年05月\\社保\\01_5107070001030620250625.csv",
      "file_type": "csv",
      "file_size": 1024567,
      "file_hash": "sha256:abc123...",
      "document_type": "fixf",
      "payer_type": "社保",
      "payer_code": "01",
      "pharmacy_code": "0001030",
      "prefecture_code": "07",
      "dispense_ym": "202505",
      "billing_ym": "202506",
      "settlement_period": "2025年度上半期_2025-02_2025-07",
      "downloaded_at": "2025-06-25 09:15:30",
      "processed_at": "2025-06-25 09:16:02"
    },
    {
      "file_id": "b4d6f8a0-2345-6789-01bc-def123456789",
      "filename": "04_5107070001030620250625.csv",
      "local_path": "archive\\2025年度上半期_2025-02_2025-07\\202505_令和07年05月\\社保\\04_5107070001030620250625.csv",
      "file_type": "csv",
      "file_size": 856234,
      "file_hash": "sha256:def456...",
      "document_type": "fmei",
      "payer_type": "社保",
      "payer_code": "01",
      "pharmacy_code": "0001030",
      "prefecture_code": "07",
      "dispense_ym": "202505",
      "billing_ym": "202506",
      "settlement_period": "2025年度上半期_2025-02_2025-07",
      "downloaded_at": "2025-06-25 09:15:35",
      "processed_at": "2025-06-25 09:16:04"
    }
  ]
}
```

---

### 4.2 API-002: 決算期集計 (Settlement Summary Export)

**概要:** 決算期ごとのファイル数・ファイル種別・支払機関別の集計データをJSON出力

**入力パラメータ:**

```powershell
param(
    [string]$SettlementPeriod   # 決算期（省略時は全決算期）
)
```

**実装例:**

```powershell
# Export-SettlementSummary.ps1
param(
    [string]$SettlementPeriod = $null
)

$dbPath = "c:\Receipt\RDAS\database\rdas_master.db"
$conn = New-Object System.Data.SQLite.SQLiteConnection
$conn.ConnectionString = "Data Source=$dbPath;Version=3;"
$conn.Open()

$query = @"
SELECT
    settlement_period,
    start_date,
    end_date,
    total_files,
    csv_count,
    pdf_count
FROM settlement_periods
"@

if ($SettlementPeriod) {
    $query += " WHERE settlement_period = @period"
}

$query += " ORDER BY start_date DESC"

$cmd = $conn.CreateCommand()
$cmd.CommandText = $query

if ($SettlementPeriod) {
    $cmd.Parameters.AddWithValue("@period", $SettlementPeriod) | Out-Null
}

$reader = $cmd.ExecuteReader()
$periods = @()

while ($reader.Read()) {
    $period = @{
        settlement_period = $reader["settlement_period"]
        start_date        = $reader["start_date"]
        end_date          = $reader["end_date"]
        total_files       = $reader["total_files"]
        csv_count         = $reader["csv_count"]
        pdf_count         = $reader["pdf_count"]
    }
    $periods += $period
}

$reader.Close()
$conn.Close()

# 詳細集計（rdas_index.dbから）
foreach ($p in $periods) {
    $dbIndex = "c:\Receipt\RDAS\database\rdas_index.db"
    $connIdx = New-Object System.Data.SQLite.SQLiteConnection
    $connIdx.ConnectionString = "Data Source=$dbIndex;Version=3;"
    $connIdx.Open()

    $queryDetail = @"
SELECT
    document_type,
    payer_type,
    COUNT(*) as file_count,
    SUM(file_size) as total_size
FROM file_registry
WHERE settlement_period = @period
GROUP BY document_type, payer_type
ORDER BY document_type, payer_type
"@

    $cmdDetail = $connIdx.CreateCommand()
    $cmdDetail.CommandText = $queryDetail
    $cmdDetail.Parameters.AddWithValue("@period", $p.settlement_period) | Out-Null

    $readerDetail = $cmdDetail.ExecuteReader()
    $breakdown = @()

    while ($readerDetail.Read()) {
        $breakdown += @{
            document_type = $readerDetail["document_type"]
            payer_type    = $readerDetail["payer_type"]
            file_count    = $readerDetail["file_count"]
            total_size_mb = [math]::Round($readerDetail["total_size"] / 1MB, 2)
        }
    }

    $readerDetail.Close()
    $connIdx.Close()

    $p.breakdown = $breakdown
}

# JSON出力
$output = @{
    api_version  = "1.0.0"
    generated_at = (Get-Date -Format "yyyy-MM-dd HH:mm:ss")
    periods      = $periods
}

$outputFile = "c:\Receipt\RDAS\api\exports\settlement\settlement_summary.json"
if ($SettlementPeriod) {
    $outputFile = "c:\Receipt\RDAS\api\exports\settlement\settlement_summary_$SettlementPeriod.json"
}

$output | ConvertTo-Json -Depth 10 | Out-File -FilePath $outputFile -Encoding UTF8

Write-Host "Exported settlement summary to $outputFile" -ForegroundColor Green
```

**出力JSONサンプル:**

```json
{
  "api_version": "1.0.0",
  "generated_at": "2025-11-30 14:40:15",
  "periods": [
    {
      "settlement_period": "2025年度上半期_2025-02_2025-07",
      "start_date": "2025-02-01",
      "end_date": "2025-07-31",
      "total_files": 125,
      "csv_count": 100,
      "pdf_count": 25,
      "breakdown": [
        {
          "document_type": "fixf",
          "payer_type": "社保",
          "file_count": 6,
          "total_size_mb": 5.43
        },
        {
          "document_type": "fixf",
          "payer_type": "国保",
          "file_count": 6,
          "total_size_mb": 4.87
        },
        {
          "document_type": "fmei",
          "payer_type": "社保",
          "file_count": 6,
          "total_size_mb": 3.21
        },
        {
          "document_type": "henr",
          "payer_type": "社保",
          "file_count": 5,
          "total_size_mb": 2.15
        }
      ]
    }
  ]
}
```

---

### 4.3 API-003: メタデータ検索 (Metadata Search)

**概要:** ファイルハッシュ、調剤年月、帳票種別などで横断検索

**入力パラメータ:**

```powershell
param(
    [string]$FileHash,          # ファイルハッシュ（完全一致）
    [string]$DocumentType,      # 帳票種別
    [string]$DispenseYM,        # 調剤年月
    [string]$PayerCode,         # 支払機関コード
    [string]$PharmacyCode,      # 保険薬局コード
    [int]$Limit = 100           # 最大取得件数
)
```

**実装例:**

```powershell
# Search-FileMetadata.ps1
param(
    [string]$FileHash = $null,
    [string]$DocumentType = $null,
    [string]$DispenseYM = $null,
    [string]$PayerCode = $null,
    [string]$PharmacyCode = $null,
    [int]$Limit = 100
)

$dbPath = "c:\Receipt\RDAS\database\rdas_index.db"
$conn = New-Object System.Data.SQLite.SQLiteConnection
$conn.ConnectionString = "Data Source=$dbPath;Version=3;"
$conn.Open()

$query = "SELECT * FROM file_registry WHERE 1=1"
$params = @{}

if ($FileHash) {
    $query += " AND file_hash = @hash"
    $params.hash = $FileHash
}

if ($DocumentType) {
    $query += " AND document_type = @doctype"
    $params.doctype = $DocumentType
}

if ($DispenseYM) {
    $query += " AND dispense_ym = @dispym"
    $params.dispym = $DispenseYM
}

if ($PayerCode) {
    $query += " AND payer_code = @payer"
    $params.payer = $PayerCode
}

if ($PharmacyCode) {
    $query += " AND pharmacy_code = @pharmacy"
    $params.pharmacy = $PharmacyCode
}

$query += " ORDER BY processed_at DESC LIMIT @limit"
$params.limit = $Limit

$cmd = $conn.CreateCommand()
$cmd.CommandText = $query

foreach ($key in $params.Keys) {
    $cmd.Parameters.AddWithValue("@$key", $params[$key]) | Out-Null
}

$reader = $cmd.ExecuteReader()
$results = @()

while ($reader.Read()) {
    $results += @{
        file_id           = $reader["file_id"]
        filename          = $reader["original_filename"]
        local_path        = $reader["file_path_local"]
        document_type     = $reader["document_type"]
        payer_type        = $reader["payer_type"]
        dispense_ym       = $reader["dispense_ym"]
        billing_ym        = $reader["billing_ym"]
        settlement_period = $reader["settlement_period"]
        file_hash         = $reader["file_hash"]
        processed_at      = $reader["processed_at"]
    }
}

$reader.Close()
$conn.Close()

$output = @{
    api_version  = "1.0.0"
    generated_at = (Get-Date -Format "yyyy-MM-dd HH:mm:ss")
    total_found  = $results.Count
    search_params = @{
        file_hash      = $FileHash
        document_type  = $DocumentType
        dispense_ym    = $DispenseYM
        payer_code     = $PayerCode
        pharmacy_code  = $PharmacyCode
        limit          = $Limit
    }
    results = $results
}

$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$outputFile = "c:\Receipt\RDAS\api\exports\metadata\search_result_$timestamp.json"
$output | ConvertTo-Json -Depth 10 | Out-File -FilePath $outputFile -Encoding UTF8

Write-Host "Found $($results.Count) files, exported to $outputFile" -ForegroundColor Green
```

---

### 4.4 API-004: 決算期判定 (Settlement Period Determination)

**概要:** 調剤年月から決算期を自動判定

**入力パラメータ:**

```powershell
param(
    [Parameter(Mandatory=$true)]
    [string]$DispenseYM   # 調剤年月（例: "202505"）
)
```

**実装例:**

```powershell
# Get-SettlementPeriod.ps1
param(
    [Parameter(Mandatory=$true)]
    [string]$DispenseYM
)

function Get-SettlementPeriodFromDispenseYM {
    param([string]$dispYM)

    $year = [int]$dispYM.Substring(0, 4)
    $month = [int]$dispYM.Substring(4, 2)

    if ($month -ge 2 -and $month -le 7) {
        # 上半期: 2月～7月
        $fiscalYear = $year
        $period = "上半期"
        $startDate = "$year-02-01"
        $endDate = "$year-07-31"
        $periodName = "${year}年度上半期_${year}-02_${year}-07"
    }
    elseif ($month -ge 8) {
        # 下半期: 8月～1月（翌年）
        $fiscalYear = $year
        $nextYear = $year + 1
        $period = "下半期"
        $startDate = "$year-08-01"
        $endDate = "$nextYear-01-31"
        $periodName = "${year}年度下半期_${year}-08_${nextYear}-01"
    }
    else {
        # 1月 → 前年度下半期
        $fiscalYear = $year - 1
        $period = "下半期"
        $startDate = "$fiscalYear-08-01"
        $endDate = "$year-01-31"
        $periodName = "${fiscalYear}年度下半期_${fiscalYear}-08_${year}-01"
    }

    return @{
        dispense_ym       = $dispYM
        settlement_period = $periodName
        fiscal_year       = $fiscalYear
        period_type       = $period
        start_date        = $startDate
        end_date          = $endDate
    }
}

$result = Get-SettlementPeriodFromDispenseYM -dispYM $DispenseYM

$output = @{
    api_version = "1.0.0"
    generated_at = (Get-Date -Format "yyyy-MM-dd HH:mm:ss")
    result = $result
}

$outputFile = "c:\Receipt\RDAS\api\exports\settlement\period_determination_$DispenseYM.json"
$output | ConvertTo-Json -Depth 5 | Out-File -FilePath $outputFile -Encoding UTF8

Write-Host "Settlement period for $DispenseYM is: $($result.settlement_period)" -ForegroundColor Green

return $result
```

**出力JSONサンプル:**

```json
{
  "api_version": "1.0.0",
  "generated_at": "2025-11-30 15:00:00",
  "result": {
    "dispense_ym": "202505",
    "settlement_period": "2025年度上半期_2025-02_2025-07",
    "fiscal_year": 2025,
    "period_type": "上半期",
    "start_date": "2025-02-01",
    "end_date": "2025-07-31"
  }
}
```

---

## 5. JSONフォーマット定義 (JSON Format Specification)

### 5.1 共通ヘッダーフォーマット

すべてのJSON出力は以下の共通ヘッダーを含みます:

```json
{
  "api_version": "1.0.0",
  "generated_at": "2025-11-30 14:35:22",
  "data_source": "rdas_index.db",
  ...
}
```

| フィールド | 型 | 必須 | 説明 |
|-----------|-----|------|------|
| `api_version` | string | ✓ | APIバージョン（セマンティックバージョニング） |
| `generated_at` | string | ✓ | JSON生成日時（ISO 8601拡張形式） |
| `data_source` | string | - | データソース（DB名またはファイル名） |

### 5.2 ファイルメタデータフォーマット

```json
{
  "file_id": "a3c5e7f9-1234-5678-90ab-cdef12345678",
  "filename": "01_5107070001030620250625.csv",
  "local_path": "archive\\2025年度上半期_2025-02_2025-07\\202505_令和07年05月\\社保\\01_5107070001030620250625.csv",
  "network_receipt_path": "Z:\\receipt-archive\\0000001_サンプル店\\レセプト保存フォルダ\\2025\\05_5月\\社保\\01_5107070001030620250625.csv",
  "network_archive_path": "Z:\\receipt-archive\\0000001_サンプル店\\.ReceiptArchive\\2025年度上半期_2025-02_2025-07\\01_5107070001030620250625.csv",
  "file_type": "csv",
  "file_size": 1024567,
  "file_hash": "sha256:abc123def456...",
  "document_type": "fixf",
  "payer_type": "社保",
  "payer_code": "01",
  "pharmacy_code": "0001030",
  "prefecture_code": "07",
  "dispense_ym": "202505",
  "billing_ym": "202506",
  "settlement_period": "2025年度上半期_2025-02_2025-07",
  "downloaded_at": "2025-06-25 09:15:30",
  "processed_at": "2025-06-25 09:16:02",
  "exported_to": null,
  "metadata_json": null
}
```

| フィールド | 型 | Nullable | 説明 |
|-----------|-----|----------|------|
| `file_id` | string(UUID) | ✗ | ファイル一意識別子（UUID v4） |
| `filename` | string | ✗ | 元ファイル名（リネームなし） |
| `local_path` | string | ✗ | ローカルストレージ相対パス |
| `network_receipt_path` | string | ✓ | ネットワークストレージ人間用フォルダパス |
| `network_archive_path` | string | ✓ | ネットワークストレージシステム用フォルダパス |
| `file_type` | string | ✗ | ファイル種別（csv/pdf） |
| `file_size` | integer | ✓ | ファイルサイズ（バイト） |
| `file_hash` | string | ✓ | SHA256ハッシュ（プレフィックス付き） |
| `document_type` | string | ✗ | 帳票種別（DocId、例: fixf） |
| `payer_type` | string | ✗ | 支払機関種別（社保/国保/労災） |
| `payer_code` | string | ✗ | 支払機関コード（2桁） |
| `pharmacy_code` | string | ✓ | 保険薬局コード（7桁） |
| `prefecture_code` | string | ✓ | 都道府県コード（2桁） |
| `dispense_ym` | string | ✗ | 調剤年月（YYYYMM形式） |
| `billing_ym` | string | ✗ | 請求年月（YYYYMM形式） |
| `settlement_period` | string | ✗ | 決算期名称 |
| `downloaded_at` | string | ✓ | ダウンロード日時 |
| `processed_at` | string | ✗ | 処理完了日時 |
| `exported_to` | string | ✓ | エクスポート先（Box等） |
| `metadata_json` | string | ✓ | 追加メタデータ（JSON文字列） |

### 5.3 決算期集計フォーマット

```json
{
  "settlement_period": "2025年度上半期_2025-02_2025-07",
  "start_date": "2025-02-01",
  "end_date": "2025-07-31",
  "total_files": 125,
  "csv_count": 100,
  "pdf_count": 25,
  "breakdown": [
    {
      "document_type": "fixf",
      "payer_type": "社保",
      "file_count": 6,
      "total_size_mb": 5.43
    }
  ]
}
```

| フィールド | 型 | Nullable | 説明 |
|-----------|-----|----------|------|
| `settlement_period` | string | ✗ | 決算期名称 |
| `start_date` | string | ✗ | 開始日（YYYY-MM-DD） |
| `end_date` | string | ✗ | 終了日（YYYY-MM-DD） |
| `total_files` | integer | ✗ | 総ファイル数 |
| `csv_count` | integer | ✗ | CSVファイル数 |
| `pdf_count` | integer | ✗ | PDFファイル数 |
| `breakdown` | array | ✗ | 帳票・支払機関別内訳 |
| `breakdown[].document_type` | string | ✗ | 帳票種別 |
| `breakdown[].payer_type` | string | ✗ | 支払機関種別 |
| `breakdown[].file_count` | integer | ✗ | ファイル数 |
| `breakdown[].total_size_mb` | number | ✗ | 合計サイズ（MB、小数第2位） |

### 5.4 エラーフォーマット

APIエラー時のJSON応答:

```json
{
  "api_version": "1.0.0",
  "generated_at": "2025-11-30 15:10:00",
  "status": "error",
  "error": {
    "code": "DB_CONNECTION_FAILED",
    "message": "データベース接続に失敗しました",
    "details": "Unable to open database: c:\\Receipt\\RDAS\\database\\rdas_index.db",
    "timestamp": "2025-11-30 15:10:00"
  }
}
```

| エラーコード | 説明 |
|------------|------|
| `DB_CONNECTION_FAILED` | データベース接続失敗 |
| `INVALID_PARAMETER` | 不正なパラメータ |
| `FILE_NOT_FOUND` | ファイルが見つからない |
| `PERMISSION_DENIED` | アクセス権限不足 |
| `QUERY_TIMEOUT` | クエリタイムアウト |

---

## 6. エンドポイント一覧 (Endpoint List)

### 6.1 File-based API（Phase 1 実装）

| API名 | スクリプトファイル | 入力 | 出力 | 用途 |
|-------|------------------|------|------|------|
| API-001 | Export-FileList.ps1 | 決算期、帳票種別等 | file_list_{period}.json | ファイル一覧取得 |
| API-002 | Export-SettlementSummary.ps1 | 決算期 | settlement_summary_{period}.json | 決算期集計 |
| API-003 | Search-FileMetadata.ps1 | ハッシュ、帳票種別等 | search_result_{timestamp}.json | メタデータ検索 |
| API-004 | Get-SettlementPeriod.ps1 | 調剤年月 | period_determination_{ym}.json | 決算期判定 |

### 6.2 実行例

**決算処理システム用データエクスポート:**

```batch
@echo off
REM settlement-processor用データ出力
PowerShell -ExecutionPolicy Bypass -File "%~dp0Export-FileList.ps1" ^
  -SettlementPeriod "2025年度上半期_2025-02_2025-07" ^
  -DocumentTypes "fixf","fmei" ^
  -FileType "csv"

echo データエクスポート完了
pause
```

**返戻分析システム用データエクスポート:**

```batch
@echo off
REM return-analyzer用データ出力
PowerShell -ExecutionPolicy Bypass -File "%~dp0Export-FileList.ps1" ^
  -SettlementPeriod "2025年度上半期_2025-02_2025-07" ^
  -DocumentTypes "henr","zogn" ^
  -FileType "csv"

echo データエクスポート完了
pause
```

**Box提出管理システム用データエクスポート:**

```batch
@echo off
REM box-upload-manager用データ出力（ネットワークストレージパス含む）
PowerShell -ExecutionPolicy Bypass -File "%~dp0Export-FileList.ps1" ^
  -SettlementPeriod "2025年度上半期_2025-02_2025-07" ^
  -FileType "pdf" ^
  -IncludeNetworkPath $true

echo データエクスポート完了
pause
```

### 6.3 REST API（Phase 2 将来拡張）

将来、Webベースのダッシュボードやリアルタイム検索が必要になった場合、REST APIとして実装します。

**想定エンドポイント:**

```
GET  /api/v1/files?settlement_period={period}&document_type={type}
GET  /api/v1/files/{file_id}
GET  /api/v1/settlements/{period}/summary
POST /api/v1/search
GET  /api/v1/period?dispense_ym={ym}
```

**実装方法（案）:**
- ASP.NET Core Minimal API
- または Node.js + Express
- または Python FastAPI

---

## 7. エラーハンドリング (Error Handling)

### 7.1 エラー分類

| レベル | 分類 | 対処方法 |
|--------|------|---------|
| **FATAL** | システムエラー（DB破損等） | 処理中断、管理者通知 |
| **ERROR** | 予期しないエラー（接続失敗等） | リトライ後失敗ならログ出力 |
| **WARN** | 警告（データ不整合等） | ログ出力、処理継続 |
| **INFO** | 情報（正常完了等） | ログ出力のみ |

### 7.2 エラーハンドリング実装例

```powershell
function Invoke-SafeQuery {
    param(
        [Parameter(Mandatory=$true)]
        [System.Data.SQLite.SQLiteConnection]$Connection,

        [Parameter(Mandatory=$true)]
        [string]$Query,

        [hashtable]$Parameters = @{},

        [int]$RetryCount = 3,
        [int]$RetryDelay = 5
    )

    $attempt = 0
    $success = $false
    $lastError = $null

    while (-not $success -and $attempt -lt $RetryCount) {
        try {
            $attempt++

            $cmd = $Connection.CreateCommand()
            $cmd.CommandText = $Query

            foreach ($key in $Parameters.Keys) {
                $cmd.Parameters.AddWithValue("@$key", $Parameters[$key]) | Out-Null
            }

            $reader = $cmd.ExecuteReader()
            $success = $true

            return $reader
        }
        catch {
            $lastError = $_
            Write-Log -Level "WARN" -Message "Query failed (attempt $attempt/$RetryCount): $($_.Exception.Message)"

            if ($attempt -lt $RetryCount) {
                Start-Sleep -Seconds ($RetryDelay * $attempt)
            }
        }
    }

    if (-not $success) {
        Write-Log -Level "ERROR" -Message "Query failed after $RetryCount attempts"
        throw $lastError
    }
}
```

### 7.3 ログ出力

すべてのAPI実行ログは以下に出力:

```
c:\Receipt\RDAS\logs\api_yyyyMMdd.log
```

**ログフォーマット:**

```
2025-11-30 14:35:22 [INFO] API-001 Export-FileList.ps1 started
2025-11-30 14:35:22 [INFO] Parameters: SettlementPeriod=2025年度上半期_2025-02_2025-07, DocumentTypes=fixf,fmei
2025-11-30 14:35:23 [INFO] Database query executed: 125 rows returned
2025-11-30 14:35:24 [INFO] JSON exported: c:\Receipt\RDAS\api\exports\file_list\file_list_2025年度上半期_2025-02_2025-07.json
2025-11-30 14:35:24 [INFO] API-001 Export-FileList.ps1 completed (2.1s)
```

---

## 8. セキュリティ仕様 (Security Specification)

### 8.1 アクセス制御

**Phase 1（File-based API）:**
- Windowsファイルシステムのアクセス権限に依存
- `c:\Receipt\RDAS\api\exports\` フォルダへの読み取り権限が必要

**Phase 2（REST API）:**
- Windows統合認証（NTLM/Kerberos）
- または OAuth 2.0 / JWT認証

### 8.2 データ保護

1. **機密情報の除外**
   JSON出力には個人情報（患者名等）を含めない（ファイルパスのみ）

2. **ハッシュ検証**
   ファイル整合性チェックにSHA256ハッシュを使用

3. **通信暗号化**
   将来のREST API実装時はHTTPS必須

### 8.3 監査ログ

すべてのAPI呼び出しは以下の情報を記録:

- 実行日時
- 実行ユーザー（`$env:USERNAME`）
- 実行コンピュータ（`$env:COMPUTERNAME`）
- API名とパラメータ
- 処理結果（成功/失敗）

```powershell
function Write-AuditLog {
    param(
        [string]$ApiName,
        [hashtable]$Parameters,
        [string]$Result
    )

    $auditEntry = @{
        timestamp   = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
        user        = $env:USERNAME
        computer    = $env:COMPUTERNAME
        api_name    = $ApiName
        parameters  = $Parameters
        result      = $Result
    }

    $auditFile = "c:\Receipt\RDAS\logs\audit_$(Get-Date -Format 'yyyyMM').log"
    $auditEntry | ConvertTo-Json -Compress | Add-Content -Path $auditFile -Encoding UTF8
}
```

---

## 9. 将来拡張 (Future Extensions)

### 9.1 Phase 2: REST API実装

**想定技術スタック:**
- ASP.NET Core 8.0 Minimal API
- Entity Framework Core (SQLite)
- Swagger/OpenAPI自動生成

**実装例（C#）:**

```csharp
// Program.cs
var builder = WebApplication.CreateBuilder(args);
builder.Services.AddDbContext<RdasDbContext>(options =>
    options.UseSqlite("Data Source=c:\\Receipt\\RDAS\\database\\rdas_index.db"));

var app = builder.Build();

app.MapGet("/api/v1/files", async (RdasDbContext db,
    string? settlementPeriod,
    string? documentType) =>
{
    var query = db.FileRegistry.AsQueryable();

    if (!string.IsNullOrEmpty(settlementPeriod))
        query = query.Where(f => f.SettlementPeriod == settlementPeriod);

    if (!string.IsNullOrEmpty(documentType))
        query = query.Where(f => f.DocumentType == documentType);

    var files = await query.ToListAsync();

    return Results.Ok(new
    {
        api_version = "1.0.0",
        generated_at = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss"),
        total_files = files.Count,
        files = files
    });
});

app.Run();
```

### 9.2 Phase 3: リアルタイムダッシュボード

**想定機能:**
- 決算期別ファイル数のグラフ表示
- 返戻率の推移分析
- 支払機関別の統計
- ファイルアップロード状況の可視化

**技術候補:**
- フロントエンド: React + Chart.js
- バックエンド: REST API (Phase 2)

### 9.3 Phase 4: 他システム連携強化

**想定連携先:**
- **電子カルテシステム** - 返戻情報の自動反映
- **調剤システム** - エラーレセプトの原因調査
- **会計システム** - 振込額の自動照合
- **Box API** - アップロード自動化

---

## 10. 変更履歴 (Changelog)

### Version 1.0.0 (2025-11-30)

**初版リリース**

- File-based API 4種類を定義
  - API-001: ファイル一覧取得
  - API-002: 決算期集計
  - API-003: メタデータ検索
  - API-004: 決算期判定
- 連携プロジェクト定義（4プロジェクト）
  - settlement-processor
  - return-analyzer
  - box-upload-manager
  - error-analyzer
- JSONフォーマット標準化
  - 共通ヘッダーフォーマット
  - ファイルメタデータフォーマット
  - 決算期集計フォーマット
  - エラーフォーマット
- エラーハンドリング・ログ仕様
- セキュリティ仕様（アクセス制御、監査ログ）
- 将来拡張計画（REST API、ダッシュボード）

---

## 付録A: サンプルスクリプト集

### A.1 統合エクスポートスクリプト

すべての連携プロジェクト用にデータを一括エクスポート:

```powershell
# Export-AllProjects.ps1
param(
    [Parameter(Mandatory=$true)]
    [string]$SettlementPeriod
)

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "RDAS 全プロジェクト用データエクスポート" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "決算期: $SettlementPeriod" -ForegroundColor Yellow
Write-Host ""

# 1. 決算処理システム用
Write-Host "[1/4] settlement-processor 用データ出力中..." -ForegroundColor Green
& "$PSScriptRoot\Export-FileList.ps1" `
    -SettlementPeriod $SettlementPeriod `
    -DocumentTypes @("fixf", "fmei") `
    -FileType "csv"

# 2. 返戻分析システム用
Write-Host "[2/4] return-analyzer 用データ出力中..." -ForegroundColor Green
& "$PSScriptRoot\Export-FileList.ps1" `
    -SettlementPeriod $SettlementPeriod `
    -DocumentTypes @("henr", "zogn") `
    -FileType "csv"

# 3. Box提出管理システム用
Write-Host "[3/4] box-upload-manager 用データ出力中..." -ForegroundColor Green
& "$PSScriptRoot\Export-FileList.ps1" `
    -SettlementPeriod $SettlementPeriod `
    -FileType "pdf" `
    -IncludeNetworkPath $true

# 4. エラー分析システム用
Write-Host "[4/4] error-analyzer 用データ出力中..." -ForegroundColor Green
& "$PSScriptRoot\Export-FileList.ps1" `
    -DocumentTypes @("sakr", "sast") `
    -FileType "csv"

# 5. 決算期集計
Write-Host "[5/5] 決算期集計データ出力中..." -ForegroundColor Green
& "$PSScriptRoot\Export-SettlementSummary.ps1" `
    -SettlementPeriod $SettlementPeriod

Write-Host ""
Write-Host "全プロジェクト用データエクスポート完了" -ForegroundColor Cyan
Write-Host "出力先: c:\Receipt\RDAS\api\exports\" -ForegroundColor Yellow
```

### A.2 定期エクスポートタスクスケジューラ登録

```batch
@echo off
REM タスクスケジューラに毎月1日9:00のエクスポートタスクを登録

schtasks /create ^
  /tn "RDAS_MonthlyExport" ^
  /tr "PowerShell.exe -ExecutionPolicy Bypass -File c:\Receipt\RDAS\api\Export-AllProjects.ps1 -SettlementPeriod '2025年度上半期_2025-02_2025-07'" ^
  /sc monthly ^
  /d 1 ^
  /st 09:00 ^
  /ru SYSTEM

echo タスクスケジューラに登録完了
pause
```

---

## 付録B: 連携プロジェクト側の実装例

### B.1 settlement-processor（決算処理システム）

```powershell
# settlement-processor/Import-RdasData.ps1
param(
    [Parameter(Mandatory=$true)]
    [string]$SettlementPeriod
)

# RDASからJSONインポート
$jsonFile = "c:\Receipt\RDAS\api\exports\file_list\file_list_$SettlementPeriod.json"

if (-not (Test-Path $jsonFile)) {
    Write-Error "JSONファイルが見つかりません: $jsonFile"
    exit 1
}

$data = Get-Content -Path $jsonFile -Encoding UTF8 | ConvertFrom-Json

Write-Host "インポート完了: $($data.total_files) ファイル" -ForegroundColor Green

# fixf（請求確定状況）のCSVを解析
$fixfFiles = $data.files | Where-Object { $_.document_type -eq "fixf" }

foreach ($file in $fixfFiles) {
    $csvPath = "c:\Receipt\RDAS\$($file.local_path)"

    if (Test-Path $csvPath) {
        Write-Host "処理中: $($file.filename)" -ForegroundColor Yellow

        # CSV読み込み（Shift-JIS）
        $csv = Import-Csv -Path $csvPath -Encoding Default

        # 決算処理ロジック
        # ...
    }
}
```

### B.2 return-analyzer（返戻分析システム）

```powershell
# return-analyzer/Analyze-Returns.ps1
param(
    [Parameter(Mandatory=$true)]
    [string]$SettlementPeriod
)

$jsonFile = "c:\Receipt\RDAS\api\exports\file_list\file_list_$SettlementPeriod.json"
$data = Get-Content -Path $jsonFile -Encoding UTF8 | ConvertFrom-Json

# henr（返戻内訳書）の解析
$henrFiles = $data.files | Where-Object { $_.document_type -eq "henr" }

$returnStats = @{}

foreach ($file in $henrFiles) {
    $csvPath = "c:\Receipt\RDAS\$($file.local_path)"

    if (Test-Path $csvPath) {
        $csv = Import-Csv -Path $csvPath -Encoding Default

        # 返戻理由ごとに集計
        foreach ($row in $csv) {
            $reason = $row."返戻理由"

            if (-not $returnStats.ContainsKey($reason)) {
                $returnStats[$reason] = 0
            }

            $returnStats[$reason]++
        }
    }
}

# 集計結果を出力
$returnStats.GetEnumerator() | Sort-Object Value -Descending | Format-Table
```

---

**END OF DOCUMENT**
