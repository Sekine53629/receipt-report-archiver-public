---
title: RDAS データベース設計仕様書
subtitle: Receipt Document Archive System - Database Specification
author: RDAS Project
date: 2025-11-30
version: 1.0.0
project: RDAS (Receipt Document Archive System)
---

# RDAS データベース設計仕様書

**目的**: RDASで管理するファイルのメタデータをデータベースで管理し、他システムからの検索・抽出を可能にする

---

## 目次

1. [概要](#1-概要)
2. [データベース構成](#2-データベース構成)
3. [rdas_master.db スキーマ](#3-rdas_masterdb-スキーマ)
4. [rdas_index.db スキーマ](#4-rdas_indexdb-スキーマ)
5. [インデックス設計](#5-インデックス設計)
6. [クエリサンプル](#6-クエリサンプル)
7. [マスタデータ初期値](#7-マスタデータ初期値)

---

## 1. 概要

### 1.1 データベースの役割

RDASのデータベースは以下の責務を担う：

1. **ファイルインデックス管理**: 全ファイルの登録情報とメタデータ
2. **マスタデータ管理**: 帳票種別、支払機関、元号コードなどの基準情報
3. **検索・抽出機能**: 決算期、帳票種別、支払機関などでの高速検索
4. **処理ログ管理**: ファイル処理の履歴と監査証跡

### 1.2 データベース技術

- **DBMS**: SQLite 3.x
- **ファイル形式**: .db（SQLiteデータベースファイル）
- **文字エンコーディング**: UTF-8
- **トランザクション**: ACID特性を保証

**SQLiteを選択した理由**:
- ファイルベースで管理が容易
- サーバー不要（インストール不要）
- 十分な性能（数十万件のファイルに対応可能）
- PowerShell/Pythonからの容易なアクセス
- 複数プロジェクトからの参照可能

### 1.3 データベースファイルの配置

```
c:\Receipt\RDAS\database\
├─ rdas_master.db      # マスタデータ（変更頻度低）
└─ rdas_index.db       # ファイルインデックス（変更頻度高）
```

---

## 2. データベース構成

### 2.1 データベース分離の理由

| データベース | 用途 | 更新頻度 | サイズ |
|-------------|------|---------|--------|
| **rdas_master.db** | マスタデータ | 低（年1-2回程度） | 小（数MB） |
| **rdas_index.db** | ファイルインデックス | 高（月2回） | 中-大（数十MB-数GB） |

**分離のメリット**:
1. マスタデータの安定性（誤更新防止）
2. ファイルインデックスの独立したバックアップ
3. パフォーマンスの最適化（インデックスの分離）

### 2.2 テーブル一覧

#### rdas_master.db

| テーブル名 | 用途 | レコード数（想定） |
|-----------|------|------------------|
| document_types | 帳票種別マスタ | 23件 |
| payer_types | 支払機関マスタ | 3件 |
| era_codes | 元号コードマスタ | 5件 |
| prefecture_codes | 都道府県コードマスタ | 47件 |
| return_reason_master | 返戻事由コードマスタ | 4,000-5,000件 |
| error_code_master | エラーコードマスタ | 数百件 |

#### rdas_index.db

| テーブル名 | 用途 | レコード数（想定） |
|-----------|------|------------------|
| file_registry | ファイル登録情報 | 約1,000件/年/店舗 |
| settlement_periods | 決算期情報 | 2件/年 |
| processing_log | 処理ログ | 24件/年（月2回） |

---

## 3. rdas_master.db スキーマ

### 3.1 document_types（帳票種別マスタ）

**出典**: FILE_PATTERN_SPEC.md 6. 帳票ID一覧

```sql
CREATE TABLE document_types (
    doc_id TEXT PRIMARY KEY,                -- 帳票ID（4文字、例: fixf, henr）
    doc_name_en TEXT NOT NULL,              -- 英語名（例: SeikakuteiStatus）
    doc_name_ja TEXT NOT NULL,              -- 日本語名（例: 請求確定状況）
    sub_id TEXT NOT NULL,                   -- サブシステムID（RT/MT）
    has_csv BOOLEAN NOT NULL DEFAULT 0,     -- CSV形式の有無（0/1）
    has_pdf BOOLEAN NOT NULL DEFAULT 0,     -- PDF形式の有無（0/1）
    flow_type TEXT,                         -- 帳票保存フロー（A-F）
    rc_category TEXT,                       -- RC分類（RC6, RC7, RC12など）
    is_main_document BOOLEAN DEFAULT 0,     -- 主要帳票フラグ（決算処理で必須）
    description TEXT,                       -- 説明
    source_ref TEXT,                        -- 出典（how_to_manage.csv行番号など）
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- インデックス
CREATE INDEX idx_doc_types_sub_id ON document_types(sub_id);
CREATE INDEX idx_doc_types_main ON document_types(is_main_document);
```

**主要帳票の定義**（is_main_document = 1）:
- fixf: 請求確定状況
- fmei: 振込額明細
- henr: 返戻内訳書
- zogn: 増減点連絡書

### 3.2 payer_types（支払機関マスタ）

**出典**: FILE_PATTERN_SPEC.md 5.2 審査支払機関コード

```sql
CREATE TABLE payer_types (
    payer_code TEXT PRIMARY KEY,            -- 支払機関コード（1/2/3）
    payer_name_en TEXT NOT NULL,            -- 英語名（Shaho, Kokuho, Rosai）
    payer_name_ja TEXT NOT NULL,            -- 日本語名（社保、国保、労災）
    payer_full_name TEXT NOT NULL,          -- 正式名称
    description TEXT,                       -- 説明
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- 初期データ
INSERT INTO payer_types (payer_code, payer_name_en, payer_name_ja, payer_full_name) VALUES
('1', 'Shaho', '社保', '社会保険診療報酬支払基金'),
('2', 'Kokuho', '国保', '国民健康保険団体連合会'),
('3', 'Rosai', '労災', '労災保険');
```

### 3.3 era_codes（元号コードマスタ）

**出典**: FILE_PATTERN_SPEC.md 5.1 元号コード

```sql
CREATE TABLE era_codes (
    era_code TEXT PRIMARY KEY,              -- 元号コード（1-5）
    era_name TEXT NOT NULL,                 -- 元号名（明治、大正、昭和、平成、令和）
    era_short TEXT NOT NULL,                -- 略称（M, T, S, H, R）
    start_year INTEGER NOT NULL,            -- 開始年（西暦）
    end_year INTEGER,                       -- 終了年（西暦、現在の元号はNULL）
    description TEXT,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- 初期データ
INSERT INTO era_codes (era_code, era_name, era_short, start_year, end_year) VALUES
('1', '明治', 'M', 1868, 1912),
('2', '大正', 'T', 1912, 1926),
('3', '昭和', 'S', 1926, 1989),
('4', '平成', 'H', 1989, 2019),
('5', '令和', 'R', 2019, NULL);
```

### 3.4 prefecture_codes（都道府県コードマスタ）

**出典**: FILE_PATTERN_SPEC.md 5.5 都道府県コード

```sql
CREATE TABLE prefecture_codes (
    pref_code TEXT PRIMARY KEY,             -- 都道府県コード（01-47）
    pref_name TEXT NOT NULL,                -- 都道府県名
    region TEXT,                            -- 地方区分（北海道、東北、関東など）
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- 初期データ（全47都道府県）
INSERT INTO prefecture_codes (pref_code, pref_name, region) VALUES
('01', '北海道', '北海道'),
('02', '青森', '東北'),
('03', '岩手', '東北'),
('04', '宮城', '東北'),
('05', '秋田', '東北'),
('06', '山形', '東北'),
('07', '福島', '東北'),
('08', '茨城', '関東'),
('09', '栃木', '関東'),
('10', '群馬', '関東'),
('11', '埼玉', '関東'),
('12', '千葉', '関東'),
('13', '東京', '関東'),
('14', '神奈川', '関東'),
('15', '新潟', '中部'),
('16', '富山', '中部'),
('17', '石川', '中部'),
('18', '福井', '中部'),
('19', '山梨', '中部'),
('20', '長野', '中部'),
('21', '岐阜', '中部'),
('22', '静岡', '中部'),
('23', '愛知', '中部'),
('24', '三重', '中部'),
('25', '滋賀', '近畿'),
('26', '京都', '近畿'),
('27', '大阪', '近畿'),
('28', '兵庫', '近畿'),
('29', '奈良', '近畿'),
('30', '和歌山', '近畿'),
('31', '鳥取', '中国'),
('32', '島根', '中国'),
('33', '岡山', '中国'),
('34', '広島', '中国'),
('35', '山口', '中国'),
('36', '徳島', '四国'),
('37', '香川', '四国'),
('38', '愛媛', '四国'),
('39', '高知', '四国'),
('40', '福岡', '九州'),
('41', '佐賀', '九州'),
('42', '長崎', '九州'),
('43', '熊本', '九州'),
('44', '大分', '九州'),
('45', '宮崎', '九州'),
('46', '鹿児島', '九州'),
('47', '沖縄', '九州');
```

### 3.5 return_reason_master（返戻事由コードマスタ）

**注**: 現在は基本的な返戻事由コードのみ定義。将来的にスクレイピングで拡充予定

```sql
CREATE TABLE return_reason_master (
    code TEXT PRIMARY KEY,                  -- 返戻事由コード（000011-000024, 4000番台, 5000番台など）
    category TEXT,                          -- 大分類（資格関係、記載誤り、など）
    subcategory TEXT,                       -- 中分類
    description_short TEXT,                 -- 短い説明
    description_full TEXT,                  -- 詳細説明
    applicable_to TEXT,                     -- 適用対象（調剤、医科、歯科など）
    frequency INTEGER DEFAULT 0,            -- 発生頻度（統計用）
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- 基本的な返戻事由コード（出典: FILE_PATTERN_SPEC.md補足、csv_y_converted.csv行1679-1692）
INSERT INTO return_reason_master (code, category, description_short, applicable_to) VALUES
('000011', '資格関係等', '記号・番号の誤り', '調剤'),
('000012', '資格関係等', '患者名の誤り', '調剤'),
('000013', '資格関係等', '認定外家族', '調剤'),
('000014', '資格関係等', '該当者なし', '調剤'),
('000015', '資格関係等', '保険者番号と記号の不一致', '調剤'),
('000016', '資格関係等', '旧証によるもの', '調剤'),
('000017', '資格関係等', '本人・家族の誤り', '調剤'),
('000018', '資格関係等', '資格喪失後の受診', '調剤'),
('000019', '資格関係等', '重複請求', '調剤'),
('000020', '給付対象外', '給付対象外傷病（業務上）', '調剤'),
('000021', '給付対象外', '給付対象外傷病（適用外）（全てが給付対象外であるもの）', '調剤'),
('000022', '資格関係等', '老人保健・国保該当', '調剤'),
('000023', '資格関係等', '給付期間満了', '調剤'),
('000024', 'その他', 'その他', '調剤');

-- インデックス
CREATE INDEX idx_return_reason_category ON return_reason_master(category);
CREATE INDEX idx_return_reason_freq ON return_reason_master(frequency DESC);
```

**注**: 4000番台、5000番台の返戻事由コードは将来的にスクレイピングで取得・登録予定

### 3.6 error_code_master（エラーコードマスタ）

**注**: 将来的に拡充予定

```sql
CREATE TABLE error_code_master (
    code TEXT PRIMARY KEY,                  -- エラーコード
    category TEXT,                          -- 分類（受付エラー、点検エラーなど）
    description TEXT,                       -- 説明
    severity TEXT,                          -- 重要度（エラー、警告、情報）
    action_required TEXT,                   -- 対応方法
    frequency INTEGER DEFAULT 0,            -- 発生頻度（統計用）
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- インデックス
CREATE INDEX idx_error_code_category ON error_code_master(category);
CREATE INDEX idx_error_code_severity ON error_code_master(severity);
```

---

## 4. rdas_index.db スキーマ

### 4.1 file_registry（ファイル登録情報）

**RDASの中核テーブル**: 全ファイルのメタデータとパスを管理

```sql
CREATE TABLE file_registry (
    file_id TEXT PRIMARY KEY,               -- ファイルID（UUID v4）
    original_filename TEXT NOT NULL,        -- 元ファイル名
    file_path_local TEXT NOT NULL,          -- レセコンローカルパス（相対パス）
    file_path_network_receipt TEXT,          -- ネットワークストレージレセプト保存フォルダパス（相対パス）
    file_path_network_archive TEXT,          -- ネットワークストレージ .ReceiptArchiveパス（相対パス）
    file_type TEXT NOT NULL,                -- ファイル形式（csv/pdf）
    file_size INTEGER,                      -- ファイルサイズ（バイト）
    file_hash TEXT,                         -- SHA256ハッシュ（重複チェック用）

    -- ファイル名から抽出したメタデータ
    document_type TEXT NOT NULL,            -- 帳票ID（fixf, henr, etc.）
    payer_type TEXT NOT NULL,               -- 支払機関（社保、国保、労災）
    payer_code TEXT NOT NULL,               -- 支払機関コード（1/2/3）
    pharmacy_code TEXT,                     -- 薬局コード（7桁）
    prefecture_code TEXT,                   -- 都道府県コード（2桁）

    -- 日付情報
    dispense_ym TEXT NOT NULL,              -- 調剤年月（YYYYMM形式、例: 202502）
    billing_ym TEXT NOT NULL,               -- 請求年月（YYYYMM形式、例: 202503）
    settlement_period TEXT NOT NULL,        -- 決算期（例: 2025H1）

    -- 処理情報
    downloaded_at DATETIME,                 -- ダウンロード日時
    processed_at DATETIME DEFAULT CURRENT_TIMESTAMP,  -- 処理日時
    exported_to TEXT,                       -- エクスポート先（JSON配列、例: ["settlement-processor", "return-analyzer"]）

    -- 追加メタデータ（JSON形式）
    metadata_json TEXT,                     -- その他のメタデータ（Pattern固有の情報など）

    -- 外部キー
    FOREIGN KEY (document_type) REFERENCES document_types(doc_id),
    FOREIGN KEY (payer_code) REFERENCES payer_types(payer_code)
);

-- インデックス
CREATE INDEX idx_file_registry_doc_type ON file_registry(document_type);
CREATE INDEX idx_file_registry_payer ON file_registry(payer_type);
CREATE INDEX idx_file_registry_dispense_ym ON file_registry(dispense_ym);
CREATE INDEX idx_file_registry_settlement ON file_registry(settlement_period);
CREATE INDEX idx_file_registry_hash ON file_registry(file_hash);
CREATE INDEX idx_file_registry_processed ON file_registry(processed_at DESC);

-- 複合インデックス（よく使われる検索条件）
CREATE INDEX idx_file_registry_settlement_doc ON file_registry(settlement_period, document_type);
CREATE INDEX idx_file_registry_settlement_payer ON file_registry(settlement_period, payer_type);
```

**file_id の生成**（PowerShell例）:
```powershell
$fileId = [guid]::NewGuid().ToString()
# 例: "a1b2c3d4-e5f6-7890-abcd-ef1234567890"
```

**metadata_json の例**:
```json
{
  "pattern": "Pattern 3 (CSV和暦)",
  "era_code": "5",
  "era_year": "07",
  "month": "06",
  "send_count": null,
  "pdf_prefix": null,
  "download_datetime": null
}
```

### 4.2 settlement_periods（決算期情報）

```sql
CREATE TABLE settlement_periods (
    period_id TEXT PRIMARY KEY,             -- 決算期ID（例: 2025H1, 2025H2）
    fiscal_year INTEGER NOT NULL,           -- 年度（例: 2025）
    half_period TEXT NOT NULL,              -- 半期（H1/H2）
    start_ym TEXT NOT NULL,                 -- 開始年月（YYYYMM、例: 202502）
    end_ym TEXT NOT NULL,                   -- 終了年月（YYYYMM、例: 202507）
    period_name TEXT NOT NULL,              -- 決算期名称（例: 2025年度上半期_2025-02_2025-07）
    status TEXT DEFAULT 'active',           -- ステータス（active/closed）
    total_files INTEGER DEFAULT 0,          -- 総ファイル数
    total_csv INTEGER DEFAULT 0,            -- CSVファイル数
    total_pdf INTEGER DEFAULT 0,            -- PDFファイル数
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    closed_at DATETIME,
    note TEXT
);

-- インデックス
CREATE INDEX idx_settlement_periods_year ON settlement_periods(fiscal_year);
CREATE INDEX idx_settlement_periods_status ON settlement_periods(status);

-- トリガー: ファイル数の自動更新
CREATE TRIGGER update_settlement_file_count
AFTER INSERT ON file_registry
BEGIN
    UPDATE settlement_periods
    SET total_files = total_files + 1,
        total_csv = total_csv + CASE WHEN NEW.file_type = 'csv' THEN 1 ELSE 0 END,
        total_pdf = total_pdf + CASE WHEN NEW.file_type = 'pdf' THEN 1 ELSE 0 END
    WHERE period_id = NEW.settlement_period;
END;
```

**初期データ例**:
```sql
INSERT INTO settlement_periods (period_id, fiscal_year, half_period, start_ym, end_ym, period_name) VALUES
('2025H1', 2025, 'H1', '202502', '202507', '2025年度上半期_2025-02_2025-07'),
('2024H2', 2024, 'H2', '202408', '202501', '2024年度下半期_2024-08_2025-01'),
('2025H2', 2025, 'H2', '202508', '202601', '2025年度下半期_2025-08_2026-01');
```

### 4.3 processing_log（処理ログ）

```sql
CREATE TABLE processing_log (
    log_id INTEGER PRIMARY KEY AUTOINCREMENT,
    process_type TEXT NOT NULL,             -- 処理タイプ（import/export/rename/sync/cleanup）
    target_period TEXT,                     -- 対象決算期（例: 2025H1）
    target_date TEXT,                       -- 対象日付（YYYY-MM-DD）
    files_processed INTEGER DEFAULT 0,      -- 処理ファイル数
    files_succeeded INTEGER DEFAULT 0,      -- 成功ファイル数
    files_failed INTEGER DEFAULT 0,         -- 失敗ファイル数
    files_skipped INTEGER DEFAULT 0,        -- スキップファイル数
    error_message TEXT,                     -- エラーメッセージ
    started_at DATETIME,                    -- 処理開始日時
    completed_at DATETIME,                  -- 処理完了日時
    duration_seconds REAL,                  -- 処理時間（秒）
    user_name TEXT,                         -- 実行ユーザー
    hostname TEXT,                          -- 実行ホスト名
    note TEXT
);

-- インデックス
CREATE INDEX idx_processing_log_type ON processing_log(process_type);
CREATE INDEX idx_processing_log_period ON processing_log(target_period);
CREATE INDEX idx_processing_log_date ON processing_log(target_date DESC);
CREATE INDEX idx_processing_log_started ON processing_log(started_at DESC);

-- トリガー: duration_seconds の自動計算
CREATE TRIGGER calculate_duration
AFTER UPDATE OF completed_at ON processing_log
WHEN NEW.completed_at IS NOT NULL AND NEW.started_at IS NOT NULL
BEGIN
    UPDATE processing_log
    SET duration_seconds = (julianday(NEW.completed_at) - julianday(NEW.started_at)) * 86400
    WHERE log_id = NEW.log_id;
END;
```

---

## 5. インデックス設計

### 5.1 インデックス一覧

| テーブル | インデックス名 | カラム | 用途 |
|---------|--------------|--------|------|
| file_registry | idx_file_registry_doc_type | document_type | 帳票種別での検索 |
| file_registry | idx_file_registry_payer | payer_type | 支払機関での検索 |
| file_registry | idx_file_registry_dispense_ym | dispense_ym | 調剤年月での検索 |
| file_registry | idx_file_registry_settlement | settlement_period | 決算期での検索 |
| file_registry | idx_file_registry_hash | file_hash | 重複チェック |
| file_registry | idx_file_registry_settlement_doc | settlement_period, document_type | 決算期+帳票種別での検索 |
| file_registry | idx_file_registry_settlement_payer | settlement_period, payer_type | 決算期+支払機関での検索 |

### 5.2 インデックス選択の根拠

**単一カラムインデックス**:
- 単独での検索頻度が高いカラムに設定
- 例: document_type（帳票種別で絞り込むケースが多い）

**複合インデックス**:
- よく組み合わせて検索されるカラムに設定
- 例: (settlement_period, document_type) → 「2025年度上半期の返戻内訳書」を検索

**ハッシュインデックス**:
- 重複チェック用（同じファイルの再登録防止）
- 完全一致検索のみ

---

## 6. クエリサンプル

### 6.1 基本的な検索

**決算期でファイルを検索**:
```sql
SELECT
    file_id,
    original_filename,
    document_type,
    payer_type,
    dispense_ym,
    file_path_local
FROM file_registry
WHERE settlement_period = '2025H1'
ORDER BY dispense_ym, payer_type, document_type;
```

**主要4帳票のみを抽出**:
```sql
SELECT
    fr.file_id,
    fr.original_filename,
    fr.document_type,
    dt.doc_name_ja,
    fr.payer_type,
    fr.dispense_ym,
    fr.file_path_local
FROM file_registry fr
JOIN document_types dt ON fr.document_type = dt.doc_id
WHERE fr.settlement_period = '2025H1'
  AND dt.is_main_document = 1
ORDER BY fr.dispense_ym, fr.payer_type, fr.document_type;
```

**返戻内訳書（henr）のみを抽出**:
```sql
SELECT
    file_id,
    original_filename,
    payer_type,
    dispense_ym,
    file_path_local,
    file_path_network_receipt
FROM file_registry
WHERE settlement_period = '2025H1'
  AND document_type = 'henr'
ORDER BY dispense_ym, payer_type;
```

### 6.2 集計クエリ

**決算期ごとのファイル数集計**:
```sql
SELECT
    settlement_period,
    document_type,
    payer_type,
    COUNT(*) as file_count,
    SUM(file_size) as total_size
FROM file_registry
GROUP BY settlement_period, document_type, payer_type
ORDER BY settlement_period, document_type, payer_type;
```

**調剤年月ごとの帳票種別集計**:
```sql
SELECT
    dispense_ym,
    document_type,
    COUNT(*) as count,
    SUM(CASE WHEN file_type = 'csv' THEN 1 ELSE 0 END) as csv_count,
    SUM(CASE WHEN file_type = 'pdf' THEN 1 ELSE 0 END) as pdf_count
FROM file_registry
WHERE settlement_period = '2025H1'
GROUP BY dispense_ym, document_type
ORDER BY dispense_ym, document_type;
```

**支払機関別の集計**:
```sql
SELECT
    payer_type,
    COUNT(*) as total_files,
    COUNT(DISTINCT document_type) as doc_types,
    MIN(dispense_ym) as earliest_ym,
    MAX(dispense_ym) as latest_ym
FROM file_registry
WHERE settlement_period = '2025H1'
GROUP BY payer_type;
```

### 6.3 他プロジェクト向けエクスポート

**決算処理システム向けデータ抽出**:
```sql
SELECT
    fr.file_id,
    fr.original_filename,
    fr.file_path_network_archive,
    fr.document_type,
    dt.doc_name_ja,
    fr.payer_type,
    fr.dispense_ym,
    fr.billing_ym,
    fr.file_type,
    fr.file_size,
    fr.processed_at
FROM file_registry fr
JOIN document_types dt ON fr.document_type = dt.doc_id
WHERE fr.settlement_period = '2025H1'
  AND fr.document_type IN ('fixf', 'fmei', 'henr', 'zogn')
ORDER BY fr.dispense_ym, fr.payer_type, fr.document_type;
```

**返戻分析システム向けデータ抽出**:
```sql
SELECT
    fr.file_id,
    fr.original_filename,
    fr.file_path_network_archive,
    fr.payer_type,
    fr.dispense_ym,
    fr.billing_ym,
    fr.file_type
FROM file_registry fr
WHERE fr.settlement_period = '2025H1'
  AND fr.document_type = 'henr'
ORDER BY fr.dispense_ym, fr.payer_type;
```

### 6.4 重複チェック

**同じファイルの重複登録を防止**:
```sql
-- 登録前のチェック
SELECT file_id, original_filename, processed_at
FROM file_registry
WHERE file_hash = ?  -- SHA256ハッシュ
LIMIT 1;
```

**同一ファイル名の登録履歴**:
```sql
SELECT
    file_id,
    original_filename,
    file_hash,
    processed_at
FROM file_registry
WHERE original_filename = ?
ORDER BY processed_at DESC;
```

### 6.5 処理ログの検索

**最新の処理ログ**:
```sql
SELECT
    log_id,
    process_type,
    target_period,
    files_processed,
    files_succeeded,
    files_failed,
    started_at,
    completed_at,
    duration_seconds
FROM processing_log
ORDER BY started_at DESC
LIMIT 10;
```

**エラーが発生した処理ログ**:
```sql
SELECT
    log_id,
    process_type,
    target_period,
    target_date,
    files_failed,
    error_message,
    started_at
FROM processing_log
WHERE files_failed > 0
ORDER BY started_at DESC;
```

**処理タイプ別の統計**:
```sql
SELECT
    process_type,
    COUNT(*) as execution_count,
    SUM(files_processed) as total_files,
    SUM(files_succeeded) as total_succeeded,
    SUM(files_failed) as total_failed,
    AVG(duration_seconds) as avg_duration
FROM processing_log
WHERE started_at >= date('now', '-30 days')
GROUP BY process_type
ORDER BY execution_count DESC;
```

---

## 7. マスタデータ初期値

### 7.1 document_types 初期データ

**出典**: FILE_PATTERN_SPEC.md 6. 帳票ID一覧、how_to_manage.csv

```sql
INSERT INTO document_types (doc_id, doc_name_en, doc_name_ja, sub_id, has_csv, has_pdf, flow_type, is_main_document, source_ref) VALUES
-- 主要4帳票
('fixf', 'SeikakuteiStatus', '請求確定状況', 'RT', 1, 0, 'E', 1, 'how_to_manage.csv:Row106'),
('fmei', 'FurikomiDetail', '振込額明細', 'RT/MT', 1, 0, 'E', 1, 'how_to_manage.csv:Row113-114'),
('henr', 'HenreiDetail', '返戻内訳書', 'RT/MT', 1, 1, 'B', 1, 'how_to_manage.csv:Row18,25,109-110'),
('zogn', 'ZogenNotice', '増減点連絡書', 'RT/MT', 1, 1, 'B', 1, 'how_to_manage.csv:Row11,23,107-108'),

-- その他の帳票
('tgft', 'TozaguchiNotice', '当座口振込通知書', 'MT', 1, 1, 'A/D', 0, 'how_to_manage.csv:Row27,40,118'),
('skkg', 'ShikakuResult', '資格確認結果連絡書（原審査）', 'RT', 1, 1, 'A', 0, 'how_to_manage.csv:Row4,21,112'),
('skks', 'ShikakuResultSai', '資格確認結果連絡書（再審査）', 'RT', 1, 1, 'A', 0, 'how_to_manage.csv:Row3,20,113'),
('sakr', 'SaishinsaResult', '再審査結果連絡書（原審どおり）', 'MT', 1, 1, 'A', 0, 'how_to_manage.csv:Row2,34,121'),
('sast', 'SaishinsaAdjust', '再審査等支払調整額通知票', 'MT', 1, 1, 'A/B', 0, 'how_to_manage.csv:Row9,35,119'),
('shst', 'TogoAdjust', '突合点検調整額通知票', 'MT', 1, 1, 'A/B', 0, 'how_to_manage.csv:Row13,36,120'),
('tttr', 'TogoNotice', '突合点検調整額連絡票', 'MT', 1, 1, 'A', 0, 'how_to_manage.csv:Row6,32,122'),
('dskr', 'CertReceipt', '電子証明書発行料等領収証書', 'MT', 0, 1, 'D', 0, 'how_to_manage.csv:Row26'),
('hsst', 'PaymentRecord', '報酬等支払調書', 'MT', 0, 1, 'D', 0, 'how_to_manage.csv:Row29'),
('edbn', 'EdabanResult', '枝番特定結果', 'RT', 1, 0, 'A', 0, 'how_to_manage.csv:Row30,111'),
('chng', 'TeiseiConfirm', 'レセプト訂正内容確認', 'RT', 1, 0, 'A', 0, 'how_to_manage.csv:Row38,43,114'),
('fggk', 'FurikomiTotal', '振込額合計', 'MT', 1, 0, 'A', 0, 'how_to_manage.csv:Row39,115'),
('hjry', 'OnlineReceipt', 'オンライン受領書', 'RT', 1, 0, 'F', 0, 'how_to_manage.csv:Row47,105'),
('hasp', 'AspResult', '受付・事務点検ASP結果リスト', 'RT', 1, 0, '-', 0, 'how_to_manage.csv:Row50,102'),
('pjry', 'SendDataSummary', '送信データ集計表', 'RT', 1, 0, '-', 0, 'how_to_manage.csv:Row45,101'),
('uasp', 'UketukeResult', '受付処理結果リスト', 'RT', 1, 0, '-', 0, 'how_to_manage.csv:Row103'),
('uket', 'UketukeError', '受付エラー連絡票', 'RT', 0, 1, 'A', 0, 'how_to_manage.csv:Row5'),
('rrbs', 'RenrakuDoc', '連絡文書', 'MT', 0, 1, 'A', 0, 'how_to_manage.csv:Row8'),
('kasp', 'OnlineTestResult', 'オンライン確認試験結果リスト', 'RT', 1, 0, '-', 0, 'how_to_manage.csv:Row104');
```

### 7.2 データベース初期化スクリプト

**init_rdas_databases.sql**:
```sql
-- rdas_master.db 初期化スクリプト
-- 実行方法: sqlite3 rdas_master.db < init_rdas_databases.sql

-- テーブル作成（上記のCREATE TABLE文を全て実行）

-- 初期データ投入
-- payer_types, era_codes, prefecture_codes, document_types

-- rdas_index.db 初期化スクリプト
-- テーブル作成（file_registry, settlement_periods, processing_log）

-- 初期決算期データ
INSERT INTO settlement_periods (period_id, fiscal_year, half_period, start_ym, end_ym, period_name) VALUES
('2024H2', 2024, 'H2', '202408', '202501', '2024年度下半期_2024-08_2025-01'),
('2025H1', 2025, 'H1', '202502', '202507', '2025年度上半期_2025-02_2025-07'),
('2025H2', 2025, 'H2', '202508', '202601', '2025年度下半期_2025-08_2026-01');
```

---

**文書管理番号**: RDAS-DB-SPEC-2025-001
**作成日**: 2025-11-30
**更新日**: 2025-11-30
**関連ドキュメント**:
- FILE_PATTERN_SPEC.md v1.0.0
- RDAS_DIRECTORY_SPEC.md v1.0.0
- RDAS_PROCESSING_FLOW.md
- RDAS_API_SPEC.md

**変更履歴**:
- v1.0.0 (2025-11-30): 初版作成
