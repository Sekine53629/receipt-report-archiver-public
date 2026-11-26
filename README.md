# RDAS - Receipt Document Archive System

レセプト関連帳票をローカルアーカイブに自動整理・保管するシステム

**正式名称**: RDAS (Receipt Document Archive System) - 診療報酬請求書類アーカイブシステム

## 概要

オンライン請求システムからダウンロードした帳票ファイル（PDF/CSV/ZIP）を自動分類し、ローカルアーカイブフォルダに整理保管するWindows バッチスクリプトシステムです。

保険請求管理システムの一部として、調剤薬局の帳票管理業務を効率化します。

## 特徴

- **対話型初期設定CLI**: setup.bat で簡単に設定可能
- **JSON設定管理**: config.json で一元的に設定を管理
- **柔軟な半期設定**: 会計年度の上期・下期を自由に設定可能
- **自動フォルダ作成**: 半期・月・帳票種別ごとのフォルダ構成を自動生成
- **ファイル種別自動判定**: CSV ID、PDFプレフィックス、キーワードの3段階判定
- **26種別対応**: レセプト関連帳票を26カテゴリに個別分類（23種類の帳票ID + レセプト + 労災 + その他）
- **詳細ログ記録**: 処理結果を日付別ログファイルに保存
- **インテリジェントリネーム**: 5種類のファイル命名パターンを自動認識
- **PDF表データ抽出**: pdfplumber を使った PDF からの表形式データ変換

## 対象支払機関

| 略称 | 正式名称 |
|------|----------|
| 社保 | 社会保険診療報酬支払基金 |
| 国保 | 国民健康保険団体連合会 |
| 労災 | 労働者災害補償保険 |

## フォルダ構成

ローカル環境フォルダ（26種類の個別フォルダ）
```
C:\Users\○○○○\Documents\receipt_archive
└── [店舗コード]_[店舗名]\
    └── [年度]\
        └── [半期(H1/H2)]\
            └── [月(YYYYMM)]\
                ├── 01_送信データ集計表\ (pjry)
                ├── 02_請求確定状況\ (fixf)
                ├── 03_受付事務点検ASP結果\ (hasp)
                ├── 04_受付処理結果\ (uasp)
                ├── 05_オンライン受領書\ (hjry)
                ├── 06_オンライン確認試験結果\ (kasp)
                ├── 07_振込額明細\ (fmei)
                ├── 08_振込額合計\ (fggk)
                ├── 09_当座口振込通知書\ (tgft)
                ├── 10_増減点連絡書\ (zogn)
                ├── 11_返戻内訳書\ (henr)
                ├── 12_突合点検調整額連絡票\ (tttr)
                ├── 13_突合点検調整額通知票\ (shst)
                ├── 14_資格確認結果原審査\ (skkg)
                ├── 15_資格確認結果再審査\ (skks)
                ├── 16_枝番特定結果\ (edbn)
                ├── 17_レセプト訂正内容確認\ (chng)
                ├── 18_再審査結果原審どおり\ (sakr)
                ├── 19_再審査等支払調整額通知\ (sast)
                ├── 20_支払調書\ (hsst)
                ├── 21_電子証明書領収書\ (dskr)
                ├── 22_受付エラー連絡票\ (uket)
                ├── 23_連絡文書\ (rrbs)
                ├── 24_レセプト\ (receipt)
                ├── 25_労災関連\ (rousai)
                └── 99_その他\ (other)
```

## 半期の定義

- **上期 (H1)**: 2月〜7月（デフォルト、変更可能）
- **下期 (H2)**: 8月〜1月（デフォルト、変更可能）

## ファイル種別判定

3段階の優先度で自動判定（23種類のCSV ID対応）：

1. **CSV ファイルID** (最優先): 23種類対応
   - 請求系: fixf, pjry, hasp, uasp, hjry, kasp
   - 振込系: fmei, fggk, tgft
   - 査定系: zogn, henr, sakr, sast
   - 突合系: tttr, shst
   - 資格系: skkg, skks, edbn
   - その他: chng, hsst, dskr, uket, rrbs
2. **PDF プレフィックス**: 03_, 04_, 05_
3. **キーワード検索**: 日本語ファイル名から判定

## 使い方

### 初回セットアップ

```batch
cd src
setup.bat
```

対話形式で以下を設定：

**1. ネットワーク設定**
- サーバーIP（デフォルト: 192.168.1.100）
- パス構造確認（デフォルト値を表示、変更が必要な場合のみカスタマイズ）
  - ボリューム名: vol
  - 事業部名: 20_事業部名
  - 部門名: 10_部門名
  - 課名: 01_課名

**2. 店舗情報**
- 店舗コード（4桁、例: 0001）
- 店舗名（例: サンプル店）

以下が自動生成されます：
- 店舗コード5桁: 0{4桁店舗番号}（例: 00001）
- 店舗フォルダ名: {5桁}_{店舗名}（例: 00001_サンプル店）
- ネットワークストレージフォルダ名: 000{4桁}_{店舗名}（例: 0000001_サンプル店）
- 認証ユーザー名: EXAMPLE-DOMAIN\0{4桁}-user（例: EXAMPLE-DOMAIN\00001-user）

**3. その他の設定**
- レセプト帳票の保存フォルダ
- 半期決算期間（デフォルト: 2-7月 / 8-1月）
- オプション設定（元ファイル削除、バックアップ作成など）

**4. config.json が自動生成されます**

### 日常的な使用方法

```batch
cd src
main.bat
```

処理フロー：
1. 設定ファイル読み込み
2. 半期・月フォルダ自動作成
3. ファイル種別自動判定（3段階）
4. ファイル移動・整理
5. ログ記録

## プロジェクト構成

```
receipt-report-archiver/
├── config/
│   ├── config.json              # JSON設定ファイル（setup.batで生成）
│   └── config.json.template     # テンプレート
├── src/
│   ├── setup.bat                # 初期設定CLI
│   ├── main.bat                 # メイン処理
│   ├── load_config.bat          # JSON設定読み込み
│   ├── json_parser.ps1          # JSON解析（PowerShell）
│   ├── folder_manager.bat       # フォルダ作成・管理
│   ├── file_detector.bat        # ファイル種別判定
│   ├── file_mover.bat           # ファイル移動処理
│   ├── file_renamer3.ps1        # インテリジェントファイルリネーム
│   ├── pdf_to_csv_converter.py  # PDF表データ抽出ツール
│   ├── test_pdf_converter.py    # PDF変換テストスイート
│   ├── convert_pdf.bat          # PDF変換バッチラッパー
│   └── extract_file_patterns.py # CSV パターン抽出ユーティリティ
├── docs/
│   ├── PROJECT_SPECIFICATION.md # RDAS プロジェクト仕様書
│   ├── DESIGN_PROPOSAL.md       # SDMS 設計提案書
│   ├── PDF_CONVERTER_GUIDE.md   # PDF変換ツール使用ガイド
│   └── system_specification.md  # システム仕様書
├── sample_data/
│   └── csv_y_converted.csv      # 変換済みCSV（帳票ID定義）
├── logs/                         # 実行ログ
├── .gitignore
└── README.md
```

## 設定項目（config.json）

### ネットワーク設定
```json
"network": {
  "server_ip": "XXX.XXX.XXX.XXX",
  "server_protocol": "smb",
  "connection_timeout": 30,
  "path_structure": {
    "volume": "vol",
    "division": "20_事業部名",
    "department": "10_部門名",
    "section": "01_課名",
    "store_prefix": "0000001_サンプル店"
  },
  "path_template": "\\\\{server_ip}\\{volume}\\{division}\\{department}\\{section}\\{store_prefix}",
  "server_share": "\\\\XXX.XXX.XXX.XXX\\vol\\20_事業部名\\10_部門名\\01_課名\\0000001_サンプル店",
  "fallback_servers": []
}
```

**設定のポイント:**
- `path_structure`: サーバーパスを構成要素ごとに分解して管理
- `path_template`: 動的にパスを生成するテンプレート
- `server_share`: 実際に使用される完全なUNCパス
- `fallback_servers`: 代替サーバー設定（障害時の切り替え用）

### パス設定
```json
"paths": {
  "source_folder": "C:\\ReceiptReports",
  "local_archive": "%USERPROFILE%\\Documents\\ReceiptArchive",
  "template_folder": "template",
  "output_folder": "output",
  "output_structure": {
    "use_store_folder": true,
    "use_fiscal_period": true,
    "use_monthly_folder": true,
    "category_folder_format": "{number}_{name}"
  },
  "output_destinations": [
    {
      "type": "network",
      "enabled": true,
      "path_template": "{server_share}\\{store_folder}\\{fiscal_year}H{semester}_{semester_label}\\{year_month}\\{category_folder}"
    },
    {
      "type": "local_backup",
      "enabled": false,
      "path_template": "{local_archive}\\{fiscal_year}H{semester}_{semester_label}\\{year_month}\\{category_folder}"
    }
  ]
}
```

**新機能:**
- `local_archive`: ローカルバックアップ先のパス
- `output_structure`: 出力フォルダ構造のルール定義
- `output_destinations`: 複数出力先対応（ネットワーク + ローカルバックアップ）

### 店舗情報
```json
"store": {
  "store_code": "00001",
  "store_name": "サンプル店",
  "store_folder": "00001_サンプル店"
}
```

### 半期決算設定
```json
"fiscal": {
  "h1_start_month": 2,
  "h1_end_month": 7,
  "h2_start_month": 8,
  "h2_end_month": 1,
  "h1_label": "上期",
  "h2_label": "下期"
}
```

### ファイルパターン設定
```json
"target_extensions": [".pdf", ".PDF", ".csv", ".CSV", ".zip", ".ZIP"],
"file_patterns": {
  "receipt": {
    "csv_ids": [],
    "pdf_prefixes": [],
    "keywords": ["レセプト"]
  },
  "claim_status": {
    "csv_ids": ["fixf"],
    "pdf_prefixes": [],
    "keywords": ["請求確定"]
  }
  // ... 14種別すべてに対応
}
```

### フォルダ設定（26種別完全対応）
```json
"folders": {
  "pjry": "01_送信データ集計表",
  "fixf": "02_請求確定状況",
  "hasp": "03_受付事務点検ASP結果",
  "uasp": "04_受付処理結果",
  "hjry": "05_オンライン受領書",
  "kasp": "06_オンライン確認試験結果",
  "fmei": "07_振込額明細",
  "fggk": "08_振込額合計",
  "tgft": "09_当座口振込通知書",
  "zogn": "10_増減点連絡書",
  "henr": "11_返戻内訳書",
  "tttr": "12_突合点検調整額連絡票",
  "shst": "13_突合点検調整額通知票",
  "skkg": "14_資格確認結果原審査",
  "skks": "15_資格確認結果再審査",
  "edbn": "16_枝番特定結果",
  "chng": "17_レセプト訂正内容確認",
  "sakr": "18_再審査結果原審どおり",
  "sast": "19_再審査等支払調整額通知",
  "hsst": "20_支払調書",
  "dskr": "21_電子証明書領収書",
  "uket": "22_受付エラー連絡票",
  "rrbs": "23_連絡文書",
  "receipt": "24_レセプト",
  "rousai": "25_労災関連",
  "other": "99_その他"
}
```

### オプション
```json
"options": {
  "delete_source_after_copy": false,
  "create_backup": true,
  "log_level": "INFO",
  "debug_mode": true
}
```

## 開発状況

### Phase 1: Core Features (完了)
- [x] プロジェクト構成作成
- [x] JSON設定システム実装
- [x] 対話型初期設定CLI実装
- [x] フォルダ自動作成機能（26種別対応）
- [x] ファイル種別自動判定（CSV ID/PDFプレフィックス/キーワード）
- [x] ファイル移動処理

### Phase 2: Advanced Features (進行中)
- [x] PDF表データ抽出ツール (pdfplumber/pandas/openpyxl)
- [x] インテリジェントファイルリネーム (5パターン対応)
  - [x] Pattern 1-3: 完全実装
  - [x] Pattern 4-5: 実装済み（実ファイルで検証必要）
- [x] 帳票ID定義マスタ (23種別)
- [ ] main.bat への統合
- [ ] 総合テスト

### Phase 3: Future Roadmap
- [ ] SDMS (Server Directory Management System) 実装
  - [ ] リアルタイムディレクトリ監視
  - [ ] ディスク使用量分析・可視化
  - [ ] ハッシュベース重複検出
  - [ ] 自動アーカイブ・圧縮
  - [ ] メタデータ検索エンジン (SQLite FTS5)
- [ ] ネットワークストレージサーバー自動同期機能
- [ ] Box.com クラウドバックアップ統合

## トラブルシューティング

### Q: setup.bat で設定ファイルが作成されない
A: 管理者権限で実行してください。または、configフォルダの書き込み権限を確認してください。

### Q: ファイルが移動されない
A: 以下を確認してください：
- ソースフォルダのパスが正しいか
- 対象ファイル（PDF/CSV/ZIP）が存在するか
- ファイル名に判定可能なキーワードが含まれているか

### Q: 「その他」フォルダに分類される
A: ファイル名にCSV ID、PDFプレフィックス、または日本語キーワードが含まれていない場合、99_その他に分類されます。

## 注意事項

- 初回実行前に必ず setup.bat で設定を行ってください
- ログは logs/ フォルダに日付別に保存されます
- `delete_source_after_move: true` に設定すると元ファイルが削除されます（注意）
- config.json には環境固有の情報が含まれるため、.gitignore対象です

## ライセンス

未設定（公開前に LICENSE ファイルを追加してください）

## ドキュメント

- [PROJECT_SPECIFICATION.md](docs/PROJECT_SPECIFICATION.md) - RDAS プロジェクト仕様書
- [DESIGN_PROPOSAL.md](docs/DESIGN_PROPOSAL.md) - SDMS 設計提案書
- [PDF_CONVERTER_GUIDE.md](docs/PDF_CONVERTER_GUIDE.md) - PDF変換ツール使用ガイド
- [system_specification.md](docs/system_specification.md) - システム仕様書

## 更新履歴

### v1.0.0
- 初回リリース
