---
title: Receipt Report Archiver システム実装仕様書
subtitle: バージョン 1.0.0
author: RDAS Project
date: 2025-11-25
documentclass: article
geometry: margin=1in
fontsize: 11pt
lang: ja
---

\newpage

# 1. システム概要

## 1.1 目的

本システムは、オンライン請求システム（社保・国保・労災）からダウンロードしたレセプト関連帳票を自動的に分類・整理し、ネットワークサーバーおよびBoxクラウドストレージへアーカイブするWindowsバッチシステムである。

## 1.2 主要機能

1. **自動ファイル分類**: 23種類の帳票IDを自動判定、26個のフォルダに分類
2. **階層的フォルダ管理**: 半期・月・カテゴリ別の自動フォルダ作成
3. **ネットワーク認証**: SMB共有への自動認証・接続（ネットワークストレージ統合）
4. **セットアップ自動化**: 4桁店舗コード入力で5桁コード・フォルダ名・認証情報を自動生成
5. **Boxアップロード**: クラウドストレージへの自動バックアップ
6. **JSON設定管理**: 柔軟な環境設定とテンプレート機能

## 1.3 対象帳票（26フォルダ構成）

**23種類の帳票ID + レセプト + 労災 + その他 = 26フォルダ**

| No. | フォルダ名 | 帳票ID | 判定方法 |
|-----|-----------|--------|---------|
| 01 | 送信データ集計表 | pjry | CSV ID: pjry |
| 02 | 請求確定状況 | fixf | CSV ID: fixf |
| 03 | 受付事務点検ASP結果 | hasp | CSV ID: hasp |
| 04 | 受付処理結果 | uasp | CSV ID: uasp |
| 05 | オンライン受領書 | hjry | CSV ID: hjry |
| 06 | オンライン確認試験結果 | kasp | CSV ID: kasp |
| 07 | 振込額明細 | fmei | CSV ID: fmei |
| 08 | 振込額合計 | fggk | CSV ID: fggk |
| 09 | 当座口振込通知書 | tgft | CSV ID: tgft, PDF: 03_ |
| 10 | 増減点連絡書 | zogn | CSV ID: zogn |
| 11 | 返戻内訳書 | henr | CSV ID: henr |
| 12 | 突合点検調整額連絡票 | tttr | CSV ID: tttr |
| 13 | 突合点検調整額通知票 | shst | CSV ID: shst |
| 14 | 資格確認結果原審査 | skkg | CSV ID: skkg |
| 15 | 資格確認結果再審査 | skks | CSV ID: skks |
| 16 | 枝番特定結果 | edbn | CSV ID: edbn |
| 17 | レセプト訂正内容確認 | chng | CSV ID: chng |
| 18 | 再審査結果連絡書 | sakr | CSV ID: sakr |
| 19 | 再審査等支払調整額通知票 | sast | CSV ID: sast |
| 20 | 支払調書 | hsst | CSV ID: hsst, PDF: 05_ |
| 21 | 電子証明書領収書 | dskr | CSV ID: dskr, PDF: 04_ |
| 22 | 受付エラー連絡票 | uket | CSV ID: uket |
| 23 | 連絡文書 | rrbs | CSV ID: rrbs |
| 24 | レセプト | receipt | キーワード: レセプト |
| 25 | 労災関連 | rousai | キーワード: 労災 |
| 99 | その他 | other | 上記に該当しない |

**判定優先順位:**
1. CSV ファイルID（最優先）
2. PDFプレフィックス
3. キーワード検索

\newpage

# 2. システムアーキテクチャ

## 2.1 プロジェクト構成

```
receipt-report-archiver/
├── config/
│   ├── config.json              # 環境固有設定（Git管理外）
│   └── config.json.template     # 設定テンプレート
├── src/
│   ├── main.bat                 # メイン処理
│   ├── setup.bat                # 初期設定CLI
│   ├── load_config.bat          # 設定読み込み
│   ├── json_parser.ps1          # JSON解析（PowerShell）
│   ├── check_network.bat        # ネットワーク接続確認
│   ├── folder_manager.bat       # フォルダ管理
│   ├── file_detector.bat        # ファイル判定
│   ├── file_mover.bat           # ファイル移動
│   ├── upload_to_box.bat        # Boxアップロード
│   └── test_connection.bat      # 接続テスト
├── docs/
│   ├── system_specification.md
│   └── implementation_spec.md
├── logs/                        # 実行ログ
├── .gitignore
└── README.md
```

## 2.2 処理フロー

```
[main.bat]
    ↓
1. load_config.bat ─→ 設定ファイル読み込み
    ↓
2. check_network.bat ─→ ネットワーク接続確認・認証
    ↓
3. folder_manager.bat ─→ 半期・月・カテゴリフォルダ作成
    ↓
4. file_detector.bat ─→ ファイル種別判定
    ↓
5. file_mover.bat ─→ ファイル移動
    ↓
6. upload_to_box.bat ─→ Boxアップロード（オプション）
    ↓
[完了]
```

\newpage

# 3. 設定ファイル仕様（config.json）

## 3.1 基本情報

- **ファイル名**: `config.json`
- **場所**: `config/config.json`
- **形式**: JSON (UTF-8)
- **バージョン**: 1.0.0

## 3.2 設定項目詳細

### 3.2.1 ネットワーク設定

```json
{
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
    "credentials": {
      "username": "",
      "password_encrypted": "",
      "use_credentials": false,
      "save_credentials": false
    },
    "fallback_servers": []
  }
}
```

**パラメータ説明:**

- `server_ip`: サーバーIPアドレス
- `server_protocol`: プロトコル（smb固定）
- `connection_timeout`: 接続タイムアウト（秒）
- `path_structure`: パス構成要素
  - `volume`: ボリューム名
  - `division`: 事業部名
  - `department`: 部門名
  - `section`: 課名
  - `store_prefix`: 店舗プレフィックス
- `path_template`: 動的パス生成テンプレート
- `server_share`: 完全なUNCパス
- `credentials`: ネットワーク認証情報
  - `username`: ユーザー名（domain\username形式）
  - `password_encrypted`: パスワード（平文、将来暗号化予定）
  - `use_credentials`: 認証使用フラグ
  - `save_credentials`: 認証情報保存フラグ

### 3.2.2 店舗情報

```json
{
  "store": {
    "store_code": "00001",
    "store_name": "サンプル店",
    "store_folder": "00001_サンプル店"
  }
}
```

### 3.2.3 パス設定

```json
{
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
}
```

**出力先パス例:**

```
\\XXX.XXX.XXX.XXX\vol\20_事業部名\10_部門名\01_課名\0000001_サンプル店\
  └── 00001_サンプル店\
      └── 2025H1_上期\
          └── 202511\
              ├── 01_レセプト\
              ├── 02_請求確定状況\
              ...
              └── 99_その他\
```

### 3.2.4 半期決算設定

```json
{
  "fiscal": {
    "h1_start_month": 2,
    "h1_end_month": 7,
    "h2_start_month": 8,
    "h2_end_month": 1,
    "h1_label": "上期",
    "h2_label": "下期"
  }
}
```

**デフォルト半期:**
- 上期（H1）: 2月～7月
- 下期（H2）: 8月～1月

### 3.2.5 ファイルパターン設定

```json
{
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
  }
}
```

**判定優先順位:**
1. CSV ファイルID（最優先）
2. PDFプレフィックス
3. キーワード検索

### 3.2.6 Boxアップロード設定

```json
{
  "box_upload": {
    "enabled": false,
    "method": "cli",
    "folder_id": "",
    "file_request_url": "",
    "access_token": "",
    "upload_after_archive": true
  }
}
```

**アップロード方法:**

1. **Box CLI（推奨）**
   - `method`: "cli"
   - `folder_id`: Box フォルダID
   - OAuth 2.0認証

2. **File Request URL**
   - `method`: "file_request"
   - `file_request_url`: File Request URL
   - URL内蔵認証

### 3.2.7 オプション設定

```json
{
  "options": {
    "delete_source_after_copy": false,
    "create_backup": true,
    "log_level": "INFO",
    "debug_mode": true
  }
}
```

\newpage

# 4. モジュール仕様

## 4.1 setup.bat - 初期設定CLI

**機能:** 対話型インターフェースで設定ファイルを生成

**処理フロー:**

1. **ネットワーク設定入力**
   - サーバーIP（デフォルト: 192.168.1.100）
   - パス構造確認（Y/N）
     - Y: デフォルト値使用（volume, division, department, section）
     - N: カスタム値入力
   - デフォルトパス構造:
     - volume: vol
     - division: 20_事業部名
     - department: 10_部門名
     - section: 01_課名

2. **店舗情報入力**
   - 店舗コード（4桁）: 例 0001
   - 店舗名: 例 サンプル店

3. **自動生成（店舗コード・店舗名から）**
   - 店舗コード5桁: `0{4桁}` → 00001
   - 店舗フォルダ名: `{5桁}_{店舗名}` → 00001_サンプル店
   - ネットワークストレージフォルダ名（store_prefix）: `000{4桁}_{店舗名}` → 0000001_サンプル店
   - 認証ユーザー名: `EXAMPLE-DOMAIN\0{4桁}-user` → EXAMPLE-DOMAIN\00001-user

4. **パス設定入力**
   - ソースフォルダ（デフォルト: C:\ReceiptReports）
   - ローカルアーカイブパス（デフォルト: %USERPROFILE%\Documents\ReceiptArchive）

5. **半期決算設定**
   - デフォルト: 2-7月（上期）/ 8-1月（下期）

6. **Boxアップロード設定**
   - 有効/無効
   - アップロード方法選択（cli/file_request）
   - 認証情報入力

7. **JSON生成・保存**
   - config/config.json に保存

**使用方法:**

```batch
cd src
setup.bat
```

**所要時間:**
- デフォルト構成: 約30秒
- カスタム構成: 約2分

## 4.2 load_config.bat - 設定読み込みモジュール

**機能:** config.jsonを読み込み、環境変数にエクスポート

**技術仕様:**

- PowerShellスクリプト（json_parser.ps1）を使用してJSON解析
- 67個の設定項目を環境変数化
- エラーハンドリング実装

**主要な環境変数:**

- `SERVER_IP`, `SERVER_SHARE`
- `NET_VOLUME`, `NET_DIVISION`, `NET_DEPARTMENT`, `NET_SECTION`
- `NET_USERNAME`, `NET_PASSWORD`, `USE_CREDENTIALS`
- `STORE_CODE`, `STORE_NAME`, `STORE_FOLDER`
- `BOX_ENABLED`, `BOX_METHOD`, `BOX_FOLDER_ID`
- 14種類のフォルダ変数（`FOLDER_RECEIPT` 等）

## 4.3 check_network.bat - ネットワーク接続確認

**機能:** サーバーへの接続確認と自動認証

**処理フロー:**

1. Ping接続テスト（3回リトライ）
2. ネットワーク認証（`USE_CREDENTIALS=true`の場合）
   - 既存接続切断
   - `net use`コマンドで認証接続
3. 共有フォルダ存在確認

**エラーハンドリング:**

- Ping失敗 → エラー終了
- 認証失敗 → エラーメッセージ表示・終了
- フォルダアクセス不可 → 警告表示・終了

## 4.4 folder_manager.bat - フォルダ管理モジュール

**機能:** 階層的フォルダ構造の自動作成

**フォルダ階層:**

```
{server_share}\
  └── {store_folder}\
      └── {fiscal_year}H{semester}_{semester_label}\
          └── {YYYYMM}\
              ├── 01_レセプト
              ├── 02_請求確定状況
              ...
              └── 99_その他
```

**処理内容:**

1. 現在の年月から半期判定
2. 店舗フォルダ作成
3. 半期フォルダ作成
4. 月フォルダ作成
5. 14種別カテゴリフォルダ作成

## 4.5 file_detector.bat - ファイル種別判定モジュール

**機能:** ファイル名から帳票種別を自動判定

**判定ロジック（3段階）:**

1. **第1段階: CSV ファイルID判定**
   - ファイル名から4文字のIDを抽出
   - 対応表（fixf, fmei, henr, zogn, togo, sikk）と照合

2. **第2段階: PDFプレフィックス判定**
   - ファイル名の先頭文字列（03_, 04_, 05_）を確認

3. **第3段階: キーワード検索**
   - ファイル名に含まれる日本語キーワードで判定

**未判定ファイル:** 99_その他 に分類

## 4.6 file_mover.bat - ファイル移動モジュール

**機能:** 判定されたファイルを適切なフォルダへ移動

**処理内容:**

1. ソースフォルダ内のファイルスキャン
2. ファイル種別に応じた移動先決定
3. ファイルコピー/移動
4. ログ記録
5. オプションに応じた元ファイル削除

**ログ出力:**

```
[INFO] 移動: レセプト.pdf → 01_レセプト
[OK] 成功: レセプト.pdf
```

## 4.7 upload_to_box.bat - Boxアップロードモジュール

**機能:** アーカイブ済みファイルをBoxへアップロード

**対応方法:**

### 4.7.1 Box CLI方式

**前提条件:**

```batch
npm install -g @box/cli
box configure:environments:add
```

**処理フロー:**

1. Box CLI インストール確認
2. 認証状態確認
3. フォルダ内ファイル列挙
4. `box files:upload`コマンドで一括アップロード

**コマンド例:**

```batch
box files:upload "C:\path\to\file.pdf" --parent-id FOLDER_ID
```

### 4.7.2 File Request URL方式

**処理フロー:**

1. curl インストール確認
2. フォルダ内ファイル列挙
3. curlでPOSTアップロード

**コマンド例:**

```batch
curl -X POST -F "file=@C:\path\to\file.pdf" FILE_REQUEST_URL
```

## 4.8 test_connection.bat - 接続テストスクリプト

**機能:** ローカル環境での接続テスト

**テスト項目:**

1. Ping接続テスト
2. 共有フォルダ接続テスト（認証付き）
3. 読み取り権限テスト
4. 書き込み権限テスト

**テスト結果:**

```
テスト結果サマリー
1. Ping接続:           PASS
2. 共有フォルダ接続:   PASS
3. 読み取り権限:       PASS
4. 書き込み権限:       PASS

[SUCCESS] すべてのテストに合格しました！
```

\newpage

# 5. 運用手順

## 5.1 初回セットアップ

### 5.1.1 設定ファイル作成

```batch
cd src
setup.bat
```

**入力項目:**

**Step 1: ネットワーク設定**
1. サーバーIPアドレス（デフォルト: 192.168.1.100）
2. パス構造確認（Y/N）
   - Y: デフォルト値使用
   - N: カスタム値入力（volume, division, department, section）

**Step 2: 店舗情報**
3. 店舗コード（4桁）
4. 店舗名

**Step 3: 自動生成**
- 店舗コード5桁（0{4桁}）
- 店舗フォルダ名（{5桁}_{店舗名}）
- ネットワークストレージフォルダ名（000{4桁}_{店舗名}）
- 認証ユーザー名（EXAMPLE-DOMAIN\0{4桁}-user）

**Step 4: その他設定**
5. ソースフォルダパス（デフォルト: C:\ReceiptReports）
6. ローカルアーカイブパス（デフォルト: %USERPROFILE%\Documents\ReceiptArchive）
7. 半期設定（デフォルト: 2-7月/8-1月）
8. Boxアップロード設定
9. オプション設定

### 5.1.2 接続テスト実行

```batch
cd src
test_connection.bat
```

すべてのテストがPASSであることを確認。

### 5.1.3 Box CLI セットアップ（Box CLI使用時）

```batch
npm install -g @box/cli
box configure:environments:add
box users:get --me
```

## 5.2 日常運用

### 5.2.1 通常実行

```batch
cd src
main.bat
```

**処理内容:**

1. 設定ファイル読み込み
2. ネットワーク接続確認・認証
3. フォルダ構造作成
4. ファイル検出・分類
5. ファイル移動
6. Boxアップロード（有効時）

### 5.2.2 手動Boxアップロード

```batch
cd src
upload_to_box.bat "\\server\path\to\folder"
```

## 5.3 ログ確認

ログファイル場所: `logs\archive_YYYYMMDD.log`

**ログ例:**

```
========================================
実行開始: 2025-11-25 10:30:00
========================================
[INFO] 設定読み込み完了
[OK] サーバーに接続しました: XXX.XXX.XXX.XXX
[OK] ネットワーク認証に成功しました
[INFO] フォルダ作成完了: 2025H1_上期\202511
[INFO] ファイル検出: 15件
[INFO] 移動: レセプト.pdf → 01_レセプト
[OK] Boxアップロード完了
========================================
実行終了: 2025-11-25 10:35:00
========================================
```

\newpage

# 6. トラブルシューティング

## 6.1 ネットワーク接続エラー

**エラー:**

```
[ERROR] サーバーに接続できません: XXX.XXX.XXX.XXX
```

**対処方法:**

1. ネットワーク接続確認
2. サーバーIPアドレス確認
3. ファイアウォール設定確認

## 6.2 認証エラー

**エラー:**

```
[ERROR] ネットワーク認証に失敗しました
```

**対処方法:**

1. ユーザー名・パスワード確認
2. ドメイン名確認（domain\username形式）
3. アカウント有効性確認

## 6.3 Box CLI エラー

**エラー:**

```
[ERROR] Box CLI がインストールされていません
```

**対処方法:**

```batch
npm install -g @box/cli
box configure:environments:add
```

**エラー:**

```
[WARN] Box CLI が認証されていません
```

**対処方法:**

```batch
box configure:environments:add
```

## 6.4 ファイルが「その他」に分類される

**原因:**

- ファイル名にCSV ID、PDFプレフィックス、キーワードが含まれていない

**対処方法:**

1. `config.json` の `file_patterns` にパターン追加
2. ファイル名を変更してキーワードを含める

\newpage

# 7. セキュリティ考慮事項

## 7.1 認証情報の保管

**現状:**

- パスワードは `config.json` に平文で保存
- `password_encrypted` という名前だが暗号化未実装

**推奨対策:**

1. `config.json` のファイル権限を制限
2. `.gitignore` で Git管理から除外（実装済み）
3. 可能であれば Windows資格情報マネージャー使用

## 7.2 ネットワークセキュリティ

- SMBプロトコルによる暗号化通信
- 初回接続後はWindows資格情報マネージャーに保存される可能性

## 7.3 Box アップロードセキュリティ

**Box CLI:**

- OAuth 2.0による安全な認証
- トークンは Box CLI により管理

**File Request URL:**

- URL自体がトークンとして機能
- URLの共有範囲に注意

\newpage

# 8. 今後の拡張予定

## 8.1 実装予定機能

1. **パスワード暗号化**
   - AES暗号化実装
   - Windows DPAPI利用

2. **代替サーバー機能**
   - `fallback_servers` の実装
   - 自動フェイルオーバー

3. **動的パス生成**
   - `path_template` の実装
   - テンプレートエンジン統合

4. **ファイルリネーム機能**
   - 支払機関プレフィックス付与
   - 統一命名規則適用

5. **エラー通知機能**
   - メール通知
   - Slack/Teams連携

## 8.2 開発状況

- [x] プロジェクト構成作成
- [x] JSON設定システム実装
- [x] 対話型初期設定CLI実装
- [x] フォルダ自動作成機能（14種別対応）
- [x] ファイル種別自動判定（CSV ID/PDFプレフィックス/キーワード）
- [x] ファイル移動処理
- [x] ネットワーク認証機能
- [x] Boxアップロード機能（Box CLI/File Request URL）
- [x] 接続テストスクリプト
- [ ] パスワード暗号化
- [ ] 代替サーバー機能
- [ ] ファイルリネーム機能
- [ ] エラー通知機能
- [ ] 総合テスト

\newpage

# 9. 技術仕様

## 9.1 システム要件

**OS:**
- Windows 10/11
- Windows Server 2016以降

**必須コンポーネント:**
- PowerShell 5.1以降
- .NET Framework 4.5以降

**オプショナルコンポーネント:**
- Node.js（Box CLI使用時）
- curl（File Request URL使用時、Windows 10標準搭載）

## 9.2 ファイル形式

**対応拡張子:**
- `.pdf`, `.PDF`
- `.csv`, `.CSV`
- `.zip`, `.ZIP`

**設定ファイル:**
- JSON (UTF-8)
- 改行: CRLF

## 9.3 文字コード

**バッチファイル:**
- UTF-8 with BOM
- `chcp 65001` で UTF-8 モード有効化

**JSON:**
- UTF-8 without BOM

**ログファイル:**
- UTF-8

## 9.4 エラーコード

| コード | 意味 |
|-------|------|
| 0 | 正常終了 |
| 1 | 一般エラー |
| 127 | コマンド未検出 |

\newpage

# 10. バージョン履歴

## v1.0.0

- 初回リリース

\newpage

# 11. 付録

## 11.1 設定ファイル完全サンプル

```json
{
  "version": "1.0.0",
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
    "credentials": {
      "username": "domain\\username",
      "password_encrypted": "password",
      "use_credentials": true,
      "save_credentials": true
    },
    "fallback_servers": []
  },
  "store": {
    "store_code": "00001",
    "store_name": "サンプル店",
    "store_folder": "00001_サンプル店"
  },
  "paths": {
    "source_folder": "C:\\ReceiptReports",
    "local_archive": "C:\\Users\\username\\Documents\\ReceiptArchive",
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
  },
  "fiscal": {
    "h1_start_month": 2,
    "h1_end_month": 7,
    "h2_start_month": 8,
    "h2_end_month": 1,
    "h1_label": "上期",
    "h2_label": "下期"
  },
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
    },
    "transfer_detail": {
      "csv_ids": ["fmei"],
      "pdf_prefixes": [],
      "keywords": ["振込額明細"]
    },
    "adjustment_notice": {
      "csv_ids": ["zogn"],
      "pdf_prefixes": [],
      "keywords": ["増減点"]
    },
    "return_detail": {
      "csv_ids": ["henr"],
      "pdf_prefixes": [],
      "keywords": ["返戻内訳"]
    },
    "matching_check": {
      "csv_ids": ["togo"],
      "pdf_prefixes": [],
      "keywords": ["突合点検", "突合"]
    },
    "qualification_check": {
      "csv_ids": ["sikk"],
      "pdf_prefixes": [],
      "keywords": ["資格確認", "枝番特定"]
    },
    "transfer_notice": {
      "csv_ids": [],
      "pdf_prefixes": ["03_"],
      "keywords": ["振込通知", "当座口振込"]
    },
    "payment_decision": {
      "csv_ids": [],
      "pdf_prefixes": [],
      "keywords": ["支払額決定", "決定通知書"]
    },
    "error_adjustment": {
      "csv_ids": [],
      "pdf_prefixes": [],
      "keywords": ["過誤", "再審査", "支払調整"]
    },
    "payment_record": {
      "csv_ids": [],
      "pdf_prefixes": ["05_"],
      "keywords": ["支払調書"]
    },
    "certificate_receipt": {
      "csv_ids": [],
      "pdf_prefixes": ["04_"],
      "keywords": ["電子証明書"]
    },
    "rousai": {
      "csv_ids": [],
      "pdf_prefixes": [],
      "keywords": ["労災", "労働者災害", "アフターケア"]
    }
  },
  "folders": {
    "receipt": "01_レセプト",
    "claim_status": "02_請求確定状況",
    "transfer_detail": "03_振込額明細",
    "adjustment_notice": "04_増減点連絡書",
    "return_detail": "05_返戻内訳書",
    "matching_check": "06_突合点検結果",
    "qualification_check": "07_資格確認結果",
    "transfer_notice": "08_振込通知書",
    "payment_decision": "09_支払額決定通知書",
    "error_adjustment": "10_過誤再審査",
    "payment_record": "11_支払調書",
    "certificate_receipt": "12_電子証明書領収書",
    "rousai": "13_労災関連",
    "other": "99_その他"
  },
  "box_upload": {
    "enabled": true,
    "method": "cli",
    "folder_id": "123456789",
    "file_request_url": "",
    "access_token": "",
    "upload_after_archive": true
  },
  "options": {
    "delete_source_after_copy": false,
    "create_backup": true,
    "log_level": "INFO",
    "debug_mode": true
  }
}
```

## 11.2 環境変数一覧

| 環境変数 | 説明 | 例 |
|---------|------|-----|
| SERVER_IP | サーバーIP | XXX.XXX.XXX.XXX |
| SERVER_SHARE | UNCパス | \\\\XXX.XXX.XXX.XXX\\vol\\... |
| NET_VOLUME | ボリューム名 | vol |
| NET_DIVISION | 事業部名 | 20_事業部名 |
| NET_DEPARTMENT | 部門名 | 10_部門名 |
| NET_SECTION | 課名 | 01_課名 |
| NET_STORE_PREFIX | 店舗プレフィックス | 0000001_サンプル店 |
| NET_USERNAME | ユーザー名 | domain\\username |
| NET_PASSWORD | パスワード | password |
| USE_CREDENTIALS | 認証使用 | true/false |
| STORE_CODE | 店舗コード | 00001 |
| STORE_NAME | 店舗名 | サンプル店 |
| SOURCE_FOLDER | ソースフォルダ | C:\\ReceiptReports |
| LOCAL_ARCHIVE | ローカルアーカイブ | C:\\Users\\...\\ReceiptArchive |
| BOX_ENABLED | Box有効 | true/false |
| BOX_METHOD | Box方法 | cli/file_request |
| BOX_FOLDER_ID | BoxフォルダID | 123456789 |
| FOLDER_RECEIPT | レセプトフォルダ | 01_レセプト |
| ...（14種別分） | | |

---

**文書作成日**: 2025年11月25日
**作成者**: RDAS Project
**バージョン**: 1.0.0
**管理番号**: IMPL-SPEC-20251125
