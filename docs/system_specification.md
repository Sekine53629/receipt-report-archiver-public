---
title: "Receipt Report Archiver システム仕様書"
author: RDAS Project
date: "2025年11月22日"
geometry: "a4paper, margin=25mm"
fontsize: 10.5pt
header-includes:
  - \usepackage{xeCJK}
  - \setCJKmainfont{Yu Gothic}
  - \usepackage{titlesec}
  - \titleformat{\section}{\fontsize{18pt}{22pt}\selectfont\bfseries}{\thesection}{1em}{}
  - \titleformat{\subsection}{\fontsize{14pt}{18pt}\selectfont\bfseries}{\thesubsection}{1em}{}
---

# 1. システム概要

Receipt Report Archiver は、オンライン請求システムからダウンロードした帳票ファイル（PDF/CSV/ZIP）を自動分類し、ローカルアーカイブフォルダに整理保管するWindows バッチスクリプトシステムです。

## 1.1 対象支払機関

| 略称 | 正式名称 | 主なファイル形式 |
|------|----------|------------------|
| 社保 | 社会保険診療報酬支払基金 | CSV, PDF |
| 国保 | 国民健康保険団体連合会 | PDF |
| 労災 | 労働者災害補償保険 | PDF |

## 1.2 システム構成

```
receipt-report-archiver/
├── config/
│   ├── config.json          # 環境別設定（.gitignore対象）
│   └── config.json.template # 設定テンプレート
├── src/
│   ├── main.bat             # メインスクリプト
│   ├── load_config.bat      # 設定読み込み
│   ├── file_detector.bat    # ファイル種別判定
│   ├── folder_manager.bat   # フォルダ作成・管理
│   ├── file_mover.bat       # ファイル移動処理
│   └── json_parser.ps1      # JSON解析（PowerShell）
└── docs/
    └── system_specification.md
```

# 2. フォルダ構成

## 2.1 アーカイブフォルダ階層

```
%USERPROFILE%\Documents\ReceiptArchive\
└── {店舗フォルダ}/
    └── {年度}/
        └── {半期(H1/H2)}/
            └── {月(01-12)}/
                ├── 01_レセプト/
                ├── 02_請求確定状況/
                ├── 03_振込額明細/
                ├── 04_増減点連絡書/
                ├── 05_返戻内訳書/
                ├── 06_突合点検結果/
                ├── 07_資格確認結果/
                ├── 08_振込通知書/
                ├── 09_支払額決定通知書/
                ├── 10_過誤再審査/
                ├── 11_支払調書/
                ├── 12_電子証明書領収書/
                ├── 13_労災関連/
                └── 99_その他/
```

## 2.2 フォルダ種別一覧（14種別）

| No. | フォルダ名 | 内部ID | 説明 |
|-----|-----------|--------|------|
| 01 | レセプト | Receipt | レセプト電算データ |
| 02 | 請求確定状況 | ClaimStatus | 請求確定状況一覧 |
| 03 | 振込額明細 | TransferDetail | 振込額明細書 |
| 04 | 増減点連絡書 | AdjustmentNotice | 増減点連絡書 |
| 05 | 返戻内訳書 | ReturnDetail | 返戻内訳書 |
| 06 | 突合点検結果 | MatchingCheck | 突合点検結果表 |
| 07 | 資格確認結果 | QualificationCheck | 資格確認結果・枝番特定 |
| 08 | 振込通知書 | TransferNotice | 振込通知書 |
| 09 | 支払額決定通知書 | PaymentDecision | 支払額決定通知書 |
| 10 | 過誤再審査 | ErrorAdjustment | 過誤・再審査関連 |
| 11 | 支払調書 | PaymentRecord | 支払調書 |
| 12 | 電子証明書領収書 | CertificateReceipt | 電子証明書領収書 |
| 13 | 労災関連 | Rousai | 労災・アフターケア関連 |
| 99 | その他 | Other | 分類不能ファイル |

# 3. ファイル名判定ロジック

## 3.1 判定フロー（優先度順）

ファイル種別の判定は以下の3段階で実行されます：

```
[入力ファイル]
     │
     ▼
┌─────────────────┐
│ 1. CSV ファイルID │  ← 最優先
│    (fixf, fmei等) │
└────────┬────────┘
         │ マッチなし
         ▼
┌─────────────────┐
│ 2. PDF プレフィックス │
│    (03_, 04_, 05_)  │
└────────┬────────┘
         │ マッチなし
         ▼
┌─────────────────┐
│ 3. キーワード検索   │
│    (日本語ファイル名) │
└────────┬────────┘
         │ マッチなし
         ▼
    [99_その他]
```

## 3.2 CSV ファイルID判定

社保オンラインシステムのCSVファイルは、ファイル名に固有のIDが含まれます。

| ファイルID | 種別 | ファイル名例 |
|------------|------|--------------|
| `fixf` | 請求確定状況 | RTfixfabbcddddddd.csv |
| `fmei` | 振込額明細 | R*fmei*.csv |
| `henr` | 返戻内訳書 | R*henr*.csv |
| `zogn` | 増減点連絡書 | R*zogn*.zip |
| `togo` | 突合点検結果 | R*togo*.csv |
| `sikk` | 資格確認結果 | R*sikk*.csv |

**ファイル名構造**: `R[T/I][fileID][機関コード][請求年月].csv`

- RT: 調剤レセプト
- RI: 医科レセプト

## 3.3 PDF プレフィックス判定

社保から発行されるPDFファイルは、特定のプレフィックスで始まります。

| プレフィックス | 種別 | 内容 |
|----------------|------|------|
| `03_` | 振込通知書 | 当座口振込通知書 |
| `04_` | 電子証明書領収書 | 電子証明書発行手数料領収書 |
| `05_` | 支払調書 | 診療報酬等支払調書 |

## 3.4 キーワード判定

ファイル名に含まれる日本語キーワードで判定します。

| 種別 | 検索キーワード |
|------|---------------|
| レセプト | レセプト |
| 請求確定状況 | 請求確定 |
| 振込額明細 | 振込額明細 |
| 増減点連絡書 | 増減点 |
| 返戻内訳書 | 返戻内訳 |
| 突合点検結果 | 突合点検, 突合 |
| 資格確認結果 | 資格確認, 枝番特定 |
| 振込通知書 | 振込通知, 当座口振込 |
| 支払額決定通知書 | 支払額決定, 決定通知書 |
| 過誤再審査 | 過誤, 再審査, 支払調整 |
| 支払調書 | 支払調書 |
| 電子証明書領収書 | 電子証明書 |
| 労災関連 | 労災, 労働者災害, アフターケア |

# 4. 設定ファイル

## 4.1 主要設定項目

```json
{
  "version": "1.0.0",
  "paths": {
    "source_folder": "C:\\ReceiptReports",
    "local_archive": "%USERPROFILE%\\Documents\\ReceiptArchive"
  },
  "target_extensions": [".pdf", ".PDF", ".csv", ".CSV", ".zip", ".ZIP"],
  "store": {
    "store_code": "001",
    "store_name": "サンプル薬局"
  },
  "fiscal": {
    "h1_start_month": 2,
    "h1_end_month": 7,
    "h2_start_month": 8,
    "h2_end_month": 1
  }
}
```

## 4.2 初期セットアップ

```batch
> setup.bat
```

対話形式で以下を設定：

1. 店舗コード・店舗名
2. ソースフォルダパス
3. ネットワーク設定（オプション）

# 5. 今後の拡張予定

| 項目 | 内容 | 予定 |
|------|------|------|
| リモート同期 | ネットワークストレージサーバーへの非個人情報ファイル同期 | 火曜日以降 |
| ファイルリネーム | 支払機関プレフィックス付与（社保_, 国保_, 労災_） | 要件確定後 |
| ログ機能強化 | 処理結果の詳細ログ出力 | 随時 |

---

**文書情報**

- バージョン: 1.0.0
- 作成日: 2025年11月22日
- リポジトリ: https://github.com/your-org/receipt-report-archiver
