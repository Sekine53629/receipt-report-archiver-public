---
title: RDAS詳細設計書
subtitle: Receipt Document Archive System - Detailed Design Specification
author: RDAS Project
date: 2025-11-28
version: 1.0.0
---

\newpage

# 目次

1. [設計書の目的](#1-設計書の目的)
2. [システムアーキテクチャ](#2-システムアーキテクチャ)
3. [配置パターン詳細](#3-配置パターン詳細)
4. [モジュール設計](#4-モジュール設計)
5. [データモデル設計](#5-データモデル設計)
6. [インターフェース設計](#6-インターフェース設計)
7. [セキュリティ詳細設計](#7-セキュリティ詳細設計)
8. [テスト設計](#8-テスト設計)
9. [実装ガイドライン](#9-実装ガイドライン)
10. [付録](#10-付録)

\newpage

---

# 1. 設計書の目的

## 1.1 本書の位置づけ

本書は、RDAS（Receipt Document Archive System）の実装レベルの詳細設計を記載した技術文書です。

### 関連文書
- **上位文書**: [PROJECT_SPECIFICATION.md](PROJECT_SPECIFICATION.md) - プロジェクト仕様書
- **並行文書**: [RDAS_CONCEPT_DESIGN.md](RDAS_CONCEPT_DESIGN.md) - コンセプトデザイン
- **参照文書**: [MANUAL_PROCEDURE.md](MANUAL_PROCEDURE.md) - 手作業手順書（ベースライン）
- **参照文書**: [RDAS_PROPOSAL.md](RDAS_PROPOSAL.md) - 導入効果説明資料

## 1.2 対象読者

- システム開発者
- テストエンジニア
- 保守担当者

## 1.3 設計原則

### 1.3.1 SOLID原則の適用
- **S (Single Responsibility)**: 各モジュールは単一の責務を持つ
- **O (Open/Closed)**: 拡張に開放、修正に閉鎖
- **L (Liskov Substitution)**: モジュールの置換可能性
- **I (Interface Segregation)**: 必要最小限のインターフェース
- **D (Dependency Inversion)**: 抽象に依存、具象に依存しない

### 1.3.2 設計方針
1. **シンプルさ**: 複雑さを避け、理解しやすいコードを書く
2. **保守性**: メンテナンスが容易な構造
3. **拡張性**: 新規帳票種類・フローパターンに柔軟に対応
4. **堅牢性**: エラーハンドリングとリトライ機能
5. **監査可能性**: 全処理をログに記録

---

\newpage

# 2. システムアーキテクチャ

## 2.1 全体アーキテクチャ

### 2.1.1 レイヤー構成

```
┌─────────────────────────────────────────────────────────┐
│                  Presentation Layer                     │  ← CLI / Future GUI
├─────────────────────────────────────────────────────────┤
│                  Application Layer                      │  ← main.py, setup.bat
├─────────────────────────────────────────────────────────┤
│                  Business Logic Layer                   │  ← File Detector, Renamer, etc.
├─────────────────────────────────────────────────────────┤
│                  Data Access Layer                      │  ← ネットワークストレージ SMB, Box API
├─────────────────────────────────────────────────────────┤
│                  Infrastructure Layer                   │  ← OS, Network, Storage
└─────────────────────────────────────────────────────────┘
```

### 2.1.2 コンポーネント構成図

```
┌────────────────────────────────────────────────────────────────┐
│                        RDAS System                             │
├────────────────────────────────────────────────────────────────┤
│                                                                │
│  ┌──────────────────┐  ┌──────────────────┐  ┌──────────────┐ │
│  │  Config Manager  │  │  File Detector   │  │  File Renamer│ │
│  │  (config.json)   │  │  (3-stage logic) │  │  (5 patterns)│ │
│  └────────┬─────────┘  └────────┬─────────┘  └──────┬───────┘ │
│           │                     │                    │         │
│           └──────────┬──────────┴────────────────────┘         │
│                      │                                         │
│           ┌──────────▼─────────┐                               │
│           │  Flow Router        │                               │
│           │  (フロー分岐判定)   │                               │
│           └──────────┬─────────┘                               │
│                      │                                         │
│        ┌─────────────┼─────────────┬─────────────┐             │
│        │             │             │             │             │
│  ┌─────▼──────┐ ┌───▼──────┐ ┌───▼──────┐ ┌───▼──────┐       │
│  │  Folder    │ │  File    │ │  Box     │ │  Logger  │       │
│  │  Classifier│ │  Copier  │ │  Uploader│ │          │       │
│  └─────┬──────┘ └───┬──────┘ └───┬──────┘ └───┬──────┘       │
│        │            │            │            │               │
│        └────────────┴────────────┴────────────┘               │
│                              │                                │
│                   ┌──────────▼──────────┐                     │
│                   │  Data Access Layer  │                     │
│                   │  - ネットワークストレージ SMB       │                     │
│                   │  - Box SDK          │                     │
│                   │  - File System      │                     │
│                   └─────────────────────┘                     │
│                                                                │
└────────────────────────────────────────────────────────────────┘
```

---

## 2.2 デプロイメント構成

### 2.2.1 配置パターンA: レセコンPC配置（完全自動化）

```
┌────────────────────────────────────────┐
│  レセコンPC                            │
│  ┌──────────────────────────────────┐ │
│  │  RDAS Agent (Full Version)       │ │
│  │  ────────────────────────────────│ │
│  │  1. レセコン Folder Watcher         │ │
│  │     - フォルダ監視（ポーリング） │ │
│  │  2. File Detector                │ │
│  │     - 3段階判定                  │ │
│  │  3. File Renamer                 │ │
│  │     - 5パターンリネーム          │ │
│  │  4. Flow Router                  │ │
│  │     - フロー分岐（A-F）          │ │
│  │  5. ネットワークストレージ Uploader              │ │
│  │     - SMB自動アップロード        │ │
│  │  6. Folder Classifier            │ │
│  │     - 半期/月/カテゴリ振り分け   │ │
│  │  7. Box Uploader                 │ │
│  │     - 電帳法3種自動アップロード  │ │
│  │  8. File Copier                  │ │
│  │     - フロー分岐コピー           │ │
│  └──────────────────────────────────┘ │
│                                        │
│  実行方式:                             │
│  - Windowsサービス（自動起動）         │
│  - フォルダ監視（5分間隔ポーリング）   │
└────────────────────────────────────────┘
         ↓ SMB (自動)
┌────────────────────────────────────────┐
│  ネットワークストレージサーバー                        │
│  \\vol\20_事業部名\...\{店舗}\           │
│  ├─ 2025年度下期\                     │
│  │  └─ 11月\                          │
│  │     ├─ 送信データ集計表\           │
│  │     ├─ 増減点連絡書\               │
│  │     └─ ...                         │
│  └─ ...                                │
└────────────────────────────────────────┘
```

**メリット**:
- 完全自動化（64%削減効果）
- 店舗スタッフの作業: ダウンロードのみ

**デメリット**:
- レセコンPCのセキュリティリスク
- 本部承認必要

---

### 2.2.2 配置パターンB: 事務用PC配置（一元管理）

```
┌────────────────────────────────────────┐
│  レセコンPC                            │
│  - ダウンロード（手動）                │
│  - レセコン受信（手動）                   │
│  - ネットワークストレージ __INCOMING__ に手動アップロード│
└────────────────────────────────────────┘
         ↓ SMB (手動)
┌────────────────────────────────────────┐
│  ネットワークストレージサーバー                        │
│  \\vol\20_事業部名\...\{店舗}\           │
│  └─ __INCOMING__\                      │
│     └─ pjry_20251010_123456.csv        │
└────────────────────────────────────────┘
         ↓ RDAS監視（自動・5分間隔）
┌────────────────────────────────────────┐
│  事務用PC                                  │
│  ┌──────────────────────────────────┐ │
│  │  RDAS Engine (Full Version)      │ │
│  │  ────────────────────────────────│ │
│  │  1. __INCOMING__ Watcher         │ │
│  │     - フォルダ監視（ポーリング） │ │
│  │  2. File Detector                │ │
│  │     - 3段階判定                  │ │
│  │  3. File Renamer                 │ │
│  │     - 5パターンリネーム          │ │
│  │  4. Flow Router                  │ │
│  │     - フロー分岐（A-F）          │ │
│  │  5. Folder Classifier            │ │
│  │     - 半期/月/カテゴリ振り分け   │ │
│  │  6. ネットワークストレージ File Mover            │ │
│  │     - __INCOMING__ → 正規フォルダ│ │
│  │  7. Box Uploader                 │ │
│  │     - 電帳法3種自動アップロード  │ │
│  │  8. File Copier                  │ │
│  │     - フロー分岐コピー           │ │
│  └──────────────────────────────────┘ │
│                                        │
│  実行方式:                             │
│  - Windowsサービス（自動起動）         │
│  - __INCOMING__監視（5分間隔）         │
└────────────────────────────────────────┘
```

**メリット**:
- 一元管理（全店舗共通）
- セキュア（レセコンに影響なし）
- 本部承認不要

**デメリット**:
- 手動アップロード必要（56%削減効果）

---

### 2.2.3 配置パターンC: ハイブリッド（推奨）

```
┌────────────────────────────────────────┐
│  レセコンPC                            │
│  ┌──────────────────────────────────┐ │
│  │  RDAS Uploader (Lightweight)     │ │
│  │  ────────────────────────────────│ │
│  │  1. レセコン Folder Watcher         │ │
│  │     - フォルダ監視（軽量）       │ │
│  │  2. ネットワークストレージ Auto Copier           │ │
│  │     - __INCOMING__に自動コピーのみ│ │
│  │     - リネーム・分類なし         │ │
│  └──────────────────────────────────┘ │
│                                        │
│  実行方式:                             │
│  - タスクスケジューラ（5分間隔）       │
│  - 軽量処理（CPU/メモリ負荷最小）      │
└────────────────────────────────────────┘
         ↓ SMB (自動コピー)
┌────────────────────────────────────────┐
│  ネットワークストレージサーバー                        │
│  \\vol\20_事業部名\...\{店舗}\           │
│  └─ __INCOMING__\                      │
│     └─ pjry_20251010_123456.csv        │
└────────────────────────────────────────┘
         ↓ RDAS監視（自動・5分間隔）
┌────────────────────────────────────────┐
│  事務用PC                                  │
│  ┌──────────────────────────────────┐ │
│  │  RDAS Engine (Full Version)      │ │
│  │  （パターンBと同じ機能）         │ │
│  └──────────────────────────────────┘ │
└────────────────────────────────────────┘
```

**メリット**:
- セキュリティとメンテナンス性のバランス
- 64%削減効果
- レセコンPCへの影響最小

**デメリット**:
- 二段階の処理が必要
- 軽微な本部承認必要（コピーのみ）

---

\newpage

# 3. 配置パターン詳細

## 3.1 配置パターン比較表

| 項目 | パターンA<br>(レセコンPC) | パターンB<br>(事務用PC) | パターンC<br>(ハイブリッド) |
|------|-------------------------|-------------------|--------------------------|
| **削減効果** | 64% | 56% | 64% |
| **削減工数** | 32h/年/店舗 | 28h/年/店舗 | 32h/年/店舗 |
| **開発コスト** | ¥600,000 | ¥400,000 | ¥500,000 |
| **導入コスト** | ¥5,000,000 | ¥1,250,000 | ¥2,500,000 |
| **初期投資** | ¥5,600,000 | ¥1,650,000 | ¥3,000,000 |
| **ROI（1年目）** | 329% | **1,173%** | 700% |
| **投資回収期間** | 85日 | **29日** | 46日 |
| **本部承認** | 必要 | **不要** | 軽微 |
| **セキュリティ** | ⚠️ 中 | ✅ 高 | ✅ 高 |
| **メンテナンス性** | ❌ 店舗ごと | ✅ 一元管理 | ✅ 一元管理 |

**推奨**: **フェーズ1: パターンB** → **フェーズ2: パターンC**

---

\newpage

# 4. モジュール設計

## 4.1 Config Manager（設定管理モジュール）

### 4.1.1 責務
- config.jsonの読み込み・解析
- 設定値の検証
- デフォルト値の提供

### 4.1.2 インターフェース

```python
class ConfigManager:
    """
    設定管理クラス
    """
    def __init__(self, config_path: str):
        """
        コンストラクタ
        :param config_path: config.jsonのパス
        """
        pass

    def load_config(self) -> dict:
        """
        設定ファイルを読み込む
        :return: 設定辞書
        """
        pass

    def validate_config(self, config: dict) -> bool:
        """
        設定の妥当性を検証
        :param config: 設定辞書
        :return: 検証結果
        """
        pass

    def get(self, key: str, default=None):
        """
        設定値を取得
        :param key: 設定キー（ドット区切りパス: "network.server_ip"）
        :param default: デフォルト値
        :return: 設定値
        """
        pass
```

### 4.1.3 設定ファイル構造（config.json）

```json
{
  "version": "1.0.0",
  "store": {
    "store_code": "00001",
    "store_name": "サンプル店",
    "store_folder": "00001_サンプル店"
  },
  "network": {
    "enabled": true,
    "server_ip": "192.168.1.100",
    "path_structure": {
      "volume": "vol",
      "division": "20_事業部名",
      "department": "10_部門名",
      "section": "01_課名",
      "store_prefix": "0000001_サンプル店"
    },
    "credentials": {
      "use_credentials": true,
      "username": "EXAMPLE-DOMAIN\\00001-user"
    }
  },
  "paths": {
    "source_folder": "C:\\ReceiptReports",
    "local_archive": "%USERPROFILE%\\Documents\\ReceiptArchive",
    "incoming_folder": "__INCOMING__",
    "temp_folder": "C:\\RDAS\\temp"
  },
  "fiscal": {
    "h1_start_month": 4,
    "h1_end_month": 9,
    "h2_start_month": 10,
    "h2_end_month": 3
  },
  "box": {
    "enabled": true,
    "client_id": "xxxxx",
    "client_secret": "xxxxx",
    "access_token": "xxxxx",
    "refresh_token": "xxxxx",
    "target_docs": ["dskr", "tgft", "hsst"]
  },
  "file_patterns": {
    "csv_master": "sample_data/csv_y_converted.csv",
    "flow_master": "sample_data/how_to_manage.csv"
  },
  "logging": {
    "level": "INFO",
    "folder": "C:\\RDAS\\logs",
    "max_size_mb": 10,
    "retention_days": 365
  }
}
```

---

## 4.2 File Detector（ファイル判定モジュール）

### 4.2.1 責務
- ファイル種類の自動判定（3段階ロジック）
- CSV IDマスタとの照合
- フロー判定

### 4.2.2 インターフェース

```python
class FileDetector:
    """
    ファイル判定クラス
    """
    def __init__(self, csv_master_path: str, flow_master_path: str):
        """
        コンストラクタ
        :param csv_master_path: csv_y_converted.csv のパス
        :param flow_master_path: how_to_manage.csv のパス
        """
        pass

    def detect(self, filename: str) -> DetectionResult:
        """
        ファイル種類を判定
        :param filename: ファイル名
        :return: 判定結果
        """
        pass

    def _detect_by_csv_id(self, filename: str) -> Optional[str]:
        """
        CSV IDによる判定（優先度1）
        :param filename: ファイル名
        :return: 帳票ID
        """
        pass

    def _detect_by_pdf_prefix(self, filename: str) -> Optional[str]:
        """
        PDFプレフィックスによる判定（優先度2）
        :param filename: ファイル名
        :return: 帳票ID
        """
        pass

    def _detect_by_keyword(self, filename: str) -> Optional[str]:
        """
        キーワードによる判定（優先度3）
        :param filename: ファイル名
        :return: 帳票ID
        """
        pass
```

### 4.2.3 判定ロジック詳細

#### Stage 1: CSV ID判定
```python
def _detect_by_csv_id(self, filename: str) -> Optional[str]:
    """
    CSV ID判定
    例: pjry_20251010_123456.csv → pjry
    """
    # CSV_IDマスタから既知のIDリストを取得
    known_ids = self.csv_master['csv_id'].tolist()

    # ファイル名から候補IDを抽出
    for csv_id in known_ids:
        if filename.lower().startswith(csv_id.lower()):
            return csv_id

    return None
```

#### Stage 2: PDFプレフィックス判定
```python
def _detect_by_pdf_prefix(self, filename: str) -> Optional[str]:
    """
    PDFプレフィックス判定
    例: 03_MTtgft10445145626202509000.pdf → tgft
    """
    if not filename.endswith('.pdf'):
        return None

    # プレフィックスマッピング
    prefix_map = {
        '03_': 'tgft',  # 当座口振込通知書
        '04_': 'zogn',  # 増減点連絡書
        '05_': 'henr',  # 返戻内訳書
    }

    prefix = filename[:3]
    return prefix_map.get(prefix, None)
```

#### Stage 3: キーワード判定
```python
def _detect_by_keyword(self, filename: str) -> Optional[str]:
    """
    キーワード判定
    例: "増減点" → zogn
    """
    keyword_map = {
        '増減点': 'zogn',
        '返戻': 'henr',
        '振込': 'tgft',
        '請求確定': 'fixf',
        '資格確認': 'skkg',
        # ... 他のキーワード
    }

    for keyword, doc_id in keyword_map.items():
        if keyword in filename:
            return doc_id

    return None
```

---

## 4.3 File Renamer（リネームモジュール）

### 4.3.1 責務
- ファイル名を標準形式にリネーム
- メタデータ抽出（日付、店舗、支払機関）
- 5パターンの命名規則対応

### 4.3.2 インターフェース

```python
class FileRenamer:
    """
    ファイルリネームクラス
    """
    def __init__(self, config: dict):
        """
        コンストラクタ
        :param config: 設定辞書
        """
        pass

    def rename(self, original_filename: str, doc_id: str) -> str:
        """
        ファイル名を標準形式にリネーム
        :param original_filename: 元のファイル名
        :param doc_id: 帳票ID
        :return: 新しいファイル名
        """
        pass

    def _extract_metadata(self, filename: str, doc_id: str) -> RenameMetadata:
        """
        ファイル名からメタデータを抽出
        :param filename: ファイル名
        :param doc_id: 帳票ID
        :return: メタデータ
        """
        pass

    def _format_filename(self, metadata: RenameMetadata) -> str:
        """
        メタデータから標準ファイル名を生成
        :param metadata: メタデータ
        :return: 標準ファイル名
        """
        pass
```

### 4.3.3 標準ファイル名形式

```
YYYYMMDD_{帳票名}_{店舗番号5桁}_{店舗名}.{拡張子}

例:
20251115_増減点連絡書_00001_サンプル店.pdf
20251020_請求確定状況_00123_サンプル2号店.csv
```

### 4.3.4 リネームパターン詳細

#### Pattern 1: PDF (西暦YYYYMM)
```
元ファイル名: 03_MTtgft10445145626202509000.pdf
パターン: {prefix}_{type}{csv_id}{insurance_code}{station_code}{office_code}{YYYYMM}{sequence}.pdf

抽出:
- prefix: 03_
- type: MT (Medical = 国保)
- csv_id: tgft
- insurance_code: 10445
- station_code: 14562
- office_code: 6
- YYYYMM: 202509
- sequence: 000

標準ファイル名:
20251127_00001_サンプル店_国保_当座口振込通知書_令和07年09月調剤分.pdf
```

#### Pattern 2: CSV (和暦 EraCode + YY + MM)
```
元ファイル名: RThenr2044514562650706.csv
パターン: {type}{csv_id}{payer_cd}{pref_cd}{point_tbl}{pharm_cd}{era_code}{era_year}{month}.csv

文字数: 25文字
正規表現: ^([A-Z]{2})([a-z]{4})(\d)(\d{2})(\d)(\d{7})(\d)(\d{2})(\d{2})$

抽出:
- type: RT (Receipt = 社保)
- csv_id: henr (返戻内訳書)
- payer_cd: 2 (Kokuho = 国保)
- pref_cd: 04 (都道府県コード)
- point_tbl: 4 (点数表: 調剤)
- pharm_cd: 5145626 (薬局コード7桁)
- era_code: 5 (令和)
- era_year: 07 (令和7年)
- month: 06 (6月)

和暦変換アルゴリズム:
- era_code=5 → 令和 (StartYear=2019)
- 西暦年 = StartYear + era_year - 1
  = 2019 + 7 - 1 = 2025年
- BillYr = 2025, BillMo = 6
- DispenseDate = BillDate - 1ヶ月 = 2025年5月

標準ファイル名:
20250610_返戻内訳書_00001_サンプル店.csv
```

---

## 4.4 Flow Router（フロー分岐モジュール）

### 4.4.1 責務
- フロー判定（A-F）
- ファイルコピーの自動実行
- フロー別処理の振り分け

### 4.4.2 インターフェース

```python
class FlowRouter:
    """
    フロー分岐クラス
    """
    def __init__(self, config: dict, flow_master_path: str):
        """
        コンストラクタ
        :param config: 設定辞書
        :param flow_master_path: how_to_manage.csv のパス
        """
        pass

    def determine_flow(self, doc_id: str, extension: str) -> str:
        """
        フロー判定
        :param doc_id: 帳票ID
        :param extension: 拡張子
        :return: フロー（A-F）
        """
        pass

    def route(self, original_file: str, renamed_file: str, flow: str):
        """
        フロー別にファイルをルーティング
        :param original_file: 元のファイルパス
        :param renamed_file: リネーム後のファイル名
        :param flow: フロー（A-F）
        """
        pass
```

### 4.4.3 フロー定義

| フロー | 工程 | 対象帳票数 | 処理内容 |
|-------|------|-----------|---------|
| **A** | O → R → Z | 19種類 | ネットワークストレージ正規フォルダに移動のみ |
| **B** | O → R → Z → P → RC | 5種類 | ネットワークストレージ + 事務用PC印刷用コピー |
| **C** | O → R → S → PHA → P → RC | 4種類 | RDAS対象外（スキップ） |
| **D** | O → R → Z → G → [B + P → RC] | 3種類 | ネットワークストレージ + Box + 事務用PC印刷用コピー |
| **E** | O → R → Z → S → PHA | 2種類 | ネットワークストレージ + 事務用PC 基幹システム用コピー（元ファイル名） |
| **F** | O → R → P → RC | 5種類 | RDAS対象外（ファイルなし） |

### 4.4.4 ルーティングロジック

```python
def route(self, original_file: str, renamed_file: str, flow: str):
    """
    フロー別ルーティング
    """
    if flow == 'A':
        # フローA: ネットワークストレージ正規フォルダに移動のみ
        self.folder_classifier.move_to_network(renamed_file)

    elif flow == 'B':
        # フローB: ネットワークストレージ + 事務用PC印刷用コピー
        self.folder_classifier.move_to_network(renamed_file)
        self.file_copier.copy_to_office_pc_print(renamed_file)

    elif flow == 'C':
        # フローC: RDAS対象外（スキップ）
        logger.info(f"Flow C: Skipped {original_file}")

    elif flow == 'D':
        # フローD: ネットワークストレージ + Box + 事務用PC印刷用コピー
        self.folder_classifier.move_to_network(renamed_file)
        self.file_copier.copy_to_office_pc_box(renamed_file)
        self.file_copier.copy_to_office_pc_print(renamed_file)

    elif flow == 'E':
        # フローE: ネットワークストレージ + 事務用PC 基幹システム用コピー（元ファイル名保持）
        self.folder_classifier.move_to_network(renamed_file)
        self.file_copier.copy_to_office_pc_core_system(original_file)  # ← 元ファイル名

    elif flow == 'F':
        # フローF: RDAS対象外（ファイルなし）
        logger.info(f"Flow F: Skipped {original_file}")
```

---

## 4.5 Folder Classifier（フォルダ分類モジュール）

### 4.5.1 責務
- 半期・月・カテゴリ別フォルダ構造生成
- ファイル移動
- フォルダ自動作成

### 4.5.2 インターフェース

```python
class FolderClassifier:
    """
    フォルダ分類クラス
    """
    def __init__(self, config: dict):
        """
        コンストラクタ
        :param config: 設定辞書
        """
        pass

    def classify(self, doc_id: str, date: datetime) -> str:
        """
        フォルダパスを生成
        :param doc_id: 帳票ID
        :param date: 調剤日
        :return: フォルダパス
        """
        pass

    def move_to_network(self, renamed_file: str):
        """
        ネットワークストレージ正規フォルダに移動
        :param renamed_file: リネーム後のファイル名
        """
        pass

    def _get_fiscal_period(self, date: datetime) -> Tuple[int, str]:
        """
        年度・半期を判定
        :param date: 日付
        :return: (年度, 半期)
        """
        pass

    def _create_folder_if_not_exists(self, folder_path: str):
        """
        フォルダが存在しなければ作成
        :param folder_path: フォルダパス
        """
        pass
```

### 4.5.3 フォルダ構造生成ロジック

```python
def classify(self, doc_id: str, date: datetime) -> str:
    """
    フォルダパス生成
    例: 2025年度下期\11月\増減点連絡書\
    """
    # 1. 年度・半期を判定
    fiscal_year, half_year = self._get_fiscal_period(date)
    # 例: 2025, "下期"

    # 2. 月度を抽出
    month = date.strftime('%m月')
    # 例: "11月"

    # 3. 帳票名フォルダを取得
    doc_name = DOC_ID_TO_NAME[doc_id]
    # 例: "増減点連絡書"

    # 4. フォルダパスを生成
    folder_path = f"{fiscal_year}年度{half_year}\\{month}\\{doc_name}\\"
    # 例: 2025年度下期\11月\増減点連絡書\

    return folder_path
```

---

## 4.6 Box Uploader（Boxアップロードモジュール）

### 4.6.1 責務
- Box電帳法アップロード（3種類のみ）
- 7年保管設定の自動適用
- アップロード進捗管理

### 4.6.2 インターフェース

```python
class BoxUploader:
    """
    Box アップロードクラス
    """
    def __init__(self, config: dict):
        """
        コンストラクタ
        :param config: 設定辞書
        """
        pass

    def upload(self, file_path: str, doc_id: str, date: datetime):
        """
        Boxにアップロード
        :param file_path: ファイルパス
        :param doc_id: 帳票ID
        :param date: 調剤日
        """
        pass

    def _is_box_target(self, doc_id: str) -> bool:
        """
        Box対象ファイルか判定
        :param doc_id: 帳票ID
        :return: True if Box対象
        """
        pass

    def _set_retention_policy(self, box_file, years: int = 7):
        """
        保管期限設定
        :param box_file: Boxファイルオブジェクト
        :param years: 保管年数
        """
        pass
```

### 4.6.3 Box対象ファイル

```python
BOX_TARGET_DOCS = ['dskr', 'tgft', 'hsst']

def _is_box_target(self, doc_id: str) -> bool:
    """
    Box対象ファイルか判定
    """
    return doc_id in BOX_TARGET_DOCS
```

---

\newpage

# 5. データモデル設計

## 5.1 DetectionResult（判定結果）

```python
@dataclass
class DetectionResult:
    """
    ファイル判定結果
    """
    doc_id: str              # 帳票ID (e.g., "tgft")
    doc_name: str            # 帳票名 (e.g., "当座口振込通知書")
    flow: str                # フロー (A-F)
    detection_method: str    # 判定方法 ("csv_id", "pdf_prefix", "keyword")
    confidence: float        # 判定信頼度 (0.0-1.0)
```

## 5.2 RenameMetadata（リネームメタデータ）

```python
@dataclass
class RenameMetadata:
    """
    リネームメタデータ
    """
    date: datetime           # 調剤日
    store_code: str          # 店舗コード（5桁）
    store_name: str          # 店舗名
    doc_name: str            # 帳票名
    extension: str           # 拡張子
    insurance_type: str      # 保険種別 ("社保", "国保")
    wareki_year: int         # 和暦年
    wareki_month: int        # 和暦月
```

## 5.3 CSV Master（帳票ID定義マスタ）

### csv_y_converted.csv

| 列名 | データ型 | 説明 | 例 |
|------|---------|------|---|
| csv_id | str | 帳票ID | tgft |
| doc_name_jp | str | 日本語名称 | 当座口振込通知書 |
| doc_name_en | str | 英語名 | TozaguchiNotice |
| category | str | カテゴリ | payment |
| rt_mt | str | 保険種別 | MT |

### how_to_manage.csv

| 列名 | データ型 | 説明 | 例 |
|------|---------|------|---|
| 帳票ID | str | 帳票ID | tgft |
| 帳票保存フロー | str | フロー | D：O → R → Z → G →〔B＋P → RC〕 |
| RC | str | 紙台帳分類 | RC6 |
| 電帳法 | str | 電帳法対象 | 対象 |

---

\newpage

# 6. インターフェース設計

## 6.1 ネットワークストレージ SMB インターフェース

### 6.1.1 接続仕様

```python
class NetworkStorageClient:
    """
    ネットワークストレージ SMB クライアント
    """
    def __init__(self, server_ip: str, username: str, password: str):
        """
        コンストラクタ
        :param server_ip: サーバーIP
        :param username: ユーザー名
        :param password: パスワード
        """
        pass

    def connect(self) -> bool:
        """
        SMB接続
        :return: 接続成功/失敗
        """
        pass

    def upload(self, local_path: str, remote_path: str):
        """
        ファイルアップロード
        :param local_path: ローカルファイルパス
        :param remote_path: リモートファイルパス
        """
        pass

    def move(self, src_path: str, dst_path: str):
        """
        ファイル移動
        :param src_path: 移動元パス
        :param dst_path: 移動先パス
        """
        pass

    def list_files(self, folder_path: str) -> List[str]:
        """
        フォルダ内ファイル一覧
        :param folder_path: フォルダパス
        :return: ファイル名リスト
        """
        pass
```

### 6.1.2 SMB接続パラメータ

| パラメータ | 値 | 説明 |
|-----------|---|------|
| **Protocol** | SMB 3.0 | セキュアSMBプロトコル |
| **Port** | 445 | 標準SMBポート |
| **Authentication** | NTLM / Kerberos | Windows認証 |
| **Timeout** | 30秒 | 接続タイムアウト |
| **Retry** | 3回 | リトライ回数 |
| **Retry Interval** | 5秒 | リトライ間隔 |

### 6.1.3 パス構造

```
\\{server_ip}\{volume}\{division}\{department}\{section}\{store_prefix}\
\\192.168.1.100\vol\20_事業部名\10_部門名\01_課名\0000001_サンプル店\
```

---

## 6.2 Box API インターフェース

### 6.2.1 認証

```python
from boxsdk import OAuth2, Client

def initialize_box_client(config: dict) -> Client:
    """
    Box SDK初期化
    """
    oauth = OAuth2(
        client_id=config['box']['client_id'],
        client_secret=config['box']['client_secret'],
        access_token=config['box']['access_token'],
        refresh_token=config['box']['refresh_token'],
    )

    # トークンリフレッシュ
    access_token, refresh_token = oauth.refresh(None)

    # 新しいトークンを保存
    save_tokens_to_config(access_token, refresh_token)

    return Client(oauth)
```

### 6.2.2 アップロードAPI

```python
def upload_to_box(file_path: str, box_folder_path: str):
    """
    Boxにアップロード
    """
    client = initialize_box_client(config)

    # フォルダを取得（存在しなければ作成）
    box_folder = get_or_create_folder(client, box_folder_path)

    # ファイルをアップロード
    with open(file_path, 'rb') as f:
        uploaded_file = box_folder.upload_stream(f, os.path.basename(file_path))

    # 7年保管設定
    set_retention_policy(uploaded_file, years=7)

    logger.info(f"Box upload success: {file_path} → {box_folder_path}")
```

---

\newpage

# 7. セキュリティ詳細設計

## 7.1 認証情報の保護

### 7.1.1 設定ファイル暗号化

```python
from cryptography.fernet import Fernet

def encrypt_config(config_data: dict) -> bytes:
    """
    設定ファイル暗号化
    """
    # 暗号化キーを生成（初回のみ）
    key = Fernet.generate_key()
    save_key_to_secure_store(key)

    # 設定データをJSON化
    json_data = json.dumps(config_data).encode()

    # 暗号化
    cipher = Fernet(key)
    encrypted_data = cipher.encrypt(json_data)

    return encrypted_data

def decrypt_config(encrypted_data: bytes) -> dict:
    """
    設定ファイル復号化
    """
    # 暗号化キーを取得
    key = get_key_from_secure_store()

    # 復号化
    cipher = Fernet(key)
    decrypted_data = cipher.decrypt(encrypted_data)

    # JSON解析
    config_data = json.loads(decrypted_data.decode())

    return config_data
```

### 7.1.2 Windows資格情報マネージャー連携

```python
import keyring

def save_password_to_credential_manager(service_name: str, username: str, password: str):
    """
    パスワードをWindows資格情報マネージャーに保存
    """
    keyring.set_password(service_name, username, password)

def get_password_from_credential_manager(service_name: str, username: str) -> str:
    """
    Windows資格情報マネージャーからパスワードを取得
    """
    return keyring.get_password(service_name, username)
```

---

## 7.2 監査ログ

### 7.2.1 ログ形式

```json
{
  "timestamp": "2025-11-28T14:30:15+09:00",
  "level": "INFO",
  "operation": "file_move",
  "filename": "20251115_増減点連絡書_00001_*****.pdf",
  "source": "__INCOMING__\\pjry_20251010_123456.csv",
  "destination": "2025年度下期\\11月\\増減点連絡書\\20251115_増減点連絡書_00001_*****.pdf",
  "result": "success",
  "user": "RDAS_Engine",
  "hostname": "事務用PC-01",
  "duration_ms": 1234
}
```

### 7.2.2 ログ記録項目

| 項目 | 説明 | 例 |
|------|------|---|
| timestamp | 処理日時 | 2025-11-28T14:30:15+09:00 |
| level | ログレベル | INFO, WARNING, ERROR |
| operation | 操作種別 | file_move, file_rename, box_upload |
| filename | ファイル名（マスキング） | 20251115_増減点連絡書_00001_*****.pdf |
| result | 処理結果 | success, failure |
| user | 実行ユーザー | RDAS_Engine |
| hostname | ホスト名 | 事務用PC-01 |
| duration_ms | 処理時間（ミリ秒） | 1234 |

---

\newpage

# 8. テスト設計

## 8.1 単体テスト（Unit Test）

### 8.1.1 File Detector テスト

```python
import unittest

class TestFileDetector(unittest.TestCase):
    def setUp(self):
        self.detector = FileDetector('csv_y_converted.csv', 'how_to_manage.csv')

    def test_detect_by_csv_id_pjry(self):
        """
        CSV ID判定: pjry
        """
        result = self.detector.detect('pjry_20251010_123456.csv')
        self.assertEqual(result.doc_id, 'pjry')
        self.assertEqual(result.detection_method, 'csv_id')

    def test_detect_by_pdf_prefix_tgft(self):
        """
        PDFプレフィックス判定: tgft
        """
        result = self.detector.detect('03_MTtgft10445145626202509000.pdf')
        self.assertEqual(result.doc_id, 'tgft')
        self.assertEqual(result.detection_method, 'pdf_prefix')

    def test_detect_by_keyword(self):
        """
        キーワード判定
        """
        result = self.detector.detect('増減点連絡書_20251115.pdf')
        self.assertEqual(result.doc_id, 'zogn')
        self.assertEqual(result.detection_method, 'keyword')
```

### 8.1.2 File Renamer テスト

```python
class TestFileRenamer(unittest.TestCase):
    def setUp(self):
        config = load_config('config.json')
        self.renamer = FileRenamer(config)

    def test_rename_pattern1_pdf(self):
        """
        Pattern 1: PDF (西暦YYYYMM)
        """
        original = '03_MTtgft10445145626202509000.pdf'
        renamed = self.renamer.rename(original, 'tgft')
        expected = '20251127_当座口振込通知書_00001_サンプル店.pdf'
        self.assertEqual(renamed, expected)

    def test_rename_pattern2_csv(self):
        """
        Pattern 2: CSV (和暦GYYMM)
        """
        original = 'RThenr2044514562650706.csv'
        renamed = self.renamer.rename(original, 'henr')
        expected = '20230810_返戻内訳書_00001_サンプル店.csv'
        self.assertEqual(renamed, expected)
```

---

## 8.2 結合テスト（Integration Test）

### 8.2.1 エンドツーエンドテスト

```python
class TestEndToEnd(unittest.TestCase):
    def test_flow_a_complete(self):
        """
        フローA: O → R → Z の完全テスト
        """
        # 1. テストファイルを準備
        test_file = 'pjry_20251010_123456.csv'
        create_test_file(__INCOMING__, test_file)

        # 2. RDAS Engineを実行
        rdas = RDASEngine(config)
        rdas.process_incoming_files()

        # 3. 検証: ネットワークストレージ正規フォルダに移動されたか
        expected_path = '2025年度下期\\10月\\送信データ集計表\\20251010_送信データ集計表_00001_サンプル店.csv'
        self.assertTrue(file_exists(expected_path))

        # 4. 検証: ログに記録されたか
        logs = read_log_file()
        self.assertIn('file_move: success', logs)

    def test_flow_d_box_upload(self):
        """
        フローD: Box自動アップロードテスト
        """
        # 1. テストファイルを準備
        test_file = '03_MTtgft10445145626202509000.pdf'
        create_test_file(__INCOMING__, test_file)

        # 2. RDAS Engineを実行
        rdas = RDASEngine(config)
        rdas.process_incoming_files()

        # 3. 検証: Boxにアップロードされたか
        box_file = get_box_file('/電帳法対象帳票/2025年度下期/11月/当座口振込通知書/20251127_当座口振込通知書_00001_サンプル店.pdf')
        self.assertIsNotNone(box_file)

        # 4. 検証: 7年保管設定が適用されたか
        retention = get_retention_policy(box_file)
        self.assertEqual(retention.years, 7)
```

---

## 8.3 性能テスト（Performance Test）

### 8.3.1 スループットテスト

```python
def test_throughput_100_files():
    """
    100ファイル処理のスループットテスト
    """
    # 1. 100ファイルを準備
    for i in range(100):
        create_test_file(__INCOMING__, f'pjry_20251010_{i:06d}.csv')

    # 2. 処理時間を測定
    start_time = time.time()

    rdas = RDASEngine(config)
    rdas.process_incoming_files()

    end_time = time.time()
    duration = end_time - start_time

    # 3. スループットを計算
    throughput = 100 / duration  # ファイル/秒
    print(f"Throughput: {throughput:.2f} files/sec")

    # 4. 要件: 100ファイル/分 = 1.67ファイル/秒以上
    assert throughput >= 1.67, f"Throughput too low: {throughput:.2f} files/sec"
```

---

\newpage

# 9. 実装ガイドライン

## 9.1 コーディング規約

### 9.1.1 Python

- **スタイル**: PEP 8準拠
- **命名規則**:
  - クラス: `PascalCase`
  - 関数: `snake_case`
  - 定数: `UPPER_SNAKE_CASE`
- **ドキュメント**: Googleスタイルdocstring

```python
def example_function(param1: str, param2: int) -> bool:
    """
    関数の説明を記載します。

    Args:
        param1 (str): パラメータ1の説明
        param2 (int): パラメータ2の説明

    Returns:
        bool: 戻り値の説明

    Raises:
        ValueError: エラー発生時の説明
    """
    pass
```

### 9.1.2 Batch Script

- **命名規則**: `snake_case.bat`
- **コメント**: 日本語可
- **エラーハンドリング**: 全コマンドで`if errorlevel 1`チェック

```batch
REM ファイルをコピー
copy "%SOURCE%" "%DEST%"
if errorlevel 1 (
    echo [ERROR] ファイルコピーに失敗しました
    exit /b 1
)
```

---

## 9.2 エラーハンドリング

### 9.2.1 リトライロジック

```python
import time
from functools import wraps

def retry(max_attempts=3, delay=5):
    """
    リトライデコレータ
    """
    def decorator(func):
        @wraps(func)
        def wrapper(*args, **kwargs):
            for attempt in range(max_attempts):
                try:
                    return func(*args, **kwargs)
                except Exception as e:
                    if attempt < max_attempts - 1:
                        logger.warning(f"Retry {attempt + 1}/{max_attempts}: {e}")
                        time.sleep(delay * (attempt + 1))
                    else:
                        logger.error(f"Failed after {max_attempts} attempts: {e}")
                        raise
        return wrapper
    return decorator

@retry(max_attempts=3, delay=5)
def upload_to_network(file_path: str, remote_path: str):
    """
    ネットワークストレージにアップロード（リトライ付き）
    """
    network_client.upload(file_path, remote_path)
```

---

## 9.3 ログ記録

### 9.3.1 ログレベル

| レベル | 用途 | 例 |
|--------|------|---|
| **DEBUG** | デバッグ情報 | ファイル名抽出、メタデータ解析 |
| **INFO** | 通常処理 | ファイル移動成功、Box アップロード成功 |
| **WARNING** | 警告 | リトライ発生、判定不能ファイル |
| **ERROR** | エラー | 接続失敗、ファイル移動失敗 |
| **CRITICAL** | 致命的エラー | 設定ファイル破損、認証失敗 |

---

\newpage

# 10. 付録

## 10.1 用語集

| 用語 | 説明 |
|------|------|
| **RDAS** | Receipt Document Archive System - 本システムの正式名称 |
| **CSV ID** | 帳票種別を識別する固有ID（例: pjry, tgft, henr） |
| **ネットワークストレージ** | 共有フォルダを提供するファイルサーバー／NAS |
| **Box** | クラウドストレージサービス |
| **SMB** | Server Message Block - ファイル共有プロトコル |
| **電帳法** | 電子帳簿保存法 - 7年保管義務 |
| **半期** | 会計半期（上期4-9月、下期10-3月） |
| **フローA-F** | 帳票処理フローの6パターン |
| **レセコンPC** | レセプトコンピュータ（調剤薬局の業務PC） |
| **事務用PC** | 事務作業用のPC |

## 10.2 FAQ

**Q1: 新規帳票種類を追加するには？**
A: csv_y_converted.csv と how_to_manage.csv にエントリを追加するだけです。コード修正不要。

**Q2: フォルダ構造をカスタマイズするには？**
A: config.json の `fiscal` セクションで半期の開始月を変更できます。

**Q3: Box アップロードを無効化するには？**
A: config.json の `box.enabled` を `false` に設定します。

**Q4: ログの保存期間は？**
A: デフォルト365日。config.json の `logging.retention_days` で変更可能。

**Q5: リトライ回数を増やすには？**
A: ソースコード内の `@retry(max_attempts=3)` デコレータの引数を変更します。

---

**文書管理番号:** RDAS-DETAIL-2025-001
**最終更新日:** 2025-11-28
**承認者:** （未定）

---

*本文書は、RDAS（Receipt Document Archive System）の詳細設計書です。*
*実装時には本書を参照し、設計に従ってコーディングしてください。*
