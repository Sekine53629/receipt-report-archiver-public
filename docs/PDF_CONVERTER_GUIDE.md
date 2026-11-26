# PDF to CSV/Excel Converter 使用ガイド

## 📋 概要

PDFファイルから表形式データを自動抽出し、CSV/Excel形式に変換するPythonツールです。

### 主な機能

- ✅ PDFファイルからテーブル自動抽出
- ✅ 複数ページにまたがる表の自動結合
- ✅ CSV/Excel形式での出力
- ✅ ディレクトリ一括変換
- ✅ 日本語文字完全サポート（UTF-8 BOM付き）
- ✅ ページ範囲指定
- ✅ ヘッダー重複自動削除

---

## 🔧 必要な環境

### システム要件

- **Python 3.7以上**
- Windows 10/11

### 必要なライブラリ

```bash
pip install pdfplumber pandas openpyxl
```

**各ライブラリの役割:**
- `pdfplumber`: PDFからテーブル構造を抽出
- `pandas`: データ整形・CSV/Excel出力
- `openpyxl`: Excel形式（.xlsx）の読み書き

---

## 🚀 使い方

### 方法1: バッチファイルを使用（推奨）

**単一ファイル変換:**
```cmd
convert_pdf.bat input.pdf output.csv
```

**ディレクトリ一括変換:**
```cmd
convert_pdf.bat --dir C:\pdfs --output-dir C:\csvs
```

**Excel形式で出力:**
```cmd
convert_pdf.bat input.pdf output.xlsx --format excel
```

### 方法2: Pythonスクリプトを直接実行

**基本的な使い方:**
```bash
python pdf_to_csv_converter.py input.pdf output.csv
```

**ページ範囲指定（1～5ページのみ）:**
```bash
python pdf_to_csv_converter.py input.pdf output.csv --start 0 --end 5
```

**ディレクトリ一括変換:**
```bash
python pdf_to_csv_converter.py --dir ./pdfs --output-dir ./csvs
```

**Excel形式で出力:**
```bash
python pdf_to_csv_converter.py input.pdf output.xlsx --format excel
```

**詳細ログ表示:**
```bash
python pdf_to_csv_converter.py input.pdf output.csv --verbose
```

---

## 📝 コマンドラインオプション

| オプション | 説明 | デフォルト値 |
|-----------|------|-------------|
| `input` | 入力PDFファイルパス | - |
| `output` | 出力ファイルパス | - |
| `--dir` | 入力PDFディレクトリ（一括変換） | - |
| `--output-dir` | 出力ディレクトリ（一括変換） | `input_dir/output` |
| `--format` | 出力形式（`csv` または `excel`） | `csv` |
| `--start` | 開始ページ番号（0始まり） | `0` |
| `--end` | 終了ページ番号 | 最後まで |
| `--pattern` | PDFファイル検索パターン | `*.pdf` |
| `--verbose` | 詳細ログを表示 | - |

---

## 💡 使用例

### 例1: 社保の帳票管理表PDFをCSVに変換

```cmd
python pdf_to_csv_converter.py "帳票管理表_社保.pdf" "receipt_management.csv"
```

**出力イメージ:**
```csv
ページ番号,区分,ダウンロード方法,該当ファイル,帳票ID,拡張子,...
1p,社保,各種帳票等 > 増減点連絡書等(PDF),再審査結果連絡書,sakr,.pdf,...
1p,社保,各種帳票等 > 増減点連絡書等(PDF),資格確認結果連絡書,skkg,.pdf,...
```

### 例2: 複数ページのPDFを結合してExcel出力

```cmd
python pdf_to_csv_converter.py "multi_page.pdf" "output.xlsx" --format excel
```

### 例3: フォルダ内のPDFを一括変換

```cmd
python pdf_to_csv_converter.py --dir "C:\Documents\PDFs" --output-dir "C:\Documents\CSVs"
```

**処理結果:**
```
[INFO] 3個のPDFファイルを検出しました
=== PDF変換開始: document1.pdf ===
[INFO] PDFを開きました: document1.pdf (総ページ数: 5)
[INFO] ページ 1/5 を処理中...
[INFO] ページ 1: 15行のデータを抽出
...
[INFO] CSVファイルを保存しました: C:\Documents\CSVs\document1.csv

=== 一括変換完了 ===
成功: 3/3 ファイル
```

### 例4: 特定のページ範囲のみ抽出（1～3ページ）

```cmd
python pdf_to_csv_converter.py report.pdf report_partial.csv --start 0 --end 3
```

---

## 🔍 高度な設定

### テーブル抽出設定のカスタマイズ

スクリプト内の `extract_tables_from_pdf()` 関数で、以下のパラメータを調整できます：

```python
table_settings = {
    "vertical_strategy": "lines",      # 縦線検出方法（"lines", "text", "explicit"）
    "horizontal_strategy": "lines",    # 横線検出方法
    "snap_tolerance": 3,               # セル境界の許容誤差（ピクセル）
    "join_tolerance": 3,               # 線の結合許容範囲
    "edge_min_length": 3,              # 最小エッジ長さ
    "min_words_vertical": 3,           # 縦方向の最小単語数
    "min_words_horizontal": 1,         # 横方向の最小単語数
}
```

**設定例:**

- **罫線のないテーブル:** `"vertical_strategy": "text"`
- **複雑なレイアウト:** `snap_tolerance` を大きくする（5～10）
- **細かい線を無視:** `edge_min_length` を大きくする

---

## ⚠️ トラブルシューティング

### 問題1: テーブルが抽出されない

**症状:**
```
[WARNING] ページ 1: テーブルが見つかりませんでした
```

**原因と対策:**

1. **PDFが画像ベースの場合**
   - OCR処理が必要（このツールはテキストベースPDFのみ対応）
   - Adobe AcrobatやOCRツールで前処理が必要

2. **罫線がない表の場合**
   - スクリプトの `table_settings` で `"vertical_strategy": "text"` に変更

3. **複雑なレイアウトの場合**
   - `snap_tolerance` を5～10に増やす

### 問題2: 列がずれる・データが正しく抽出されない

**対策:**

```python
# より厳密な設定
table_settings = {
    "vertical_strategy": "explicit",
    "horizontal_strategy": "explicit",
    "explicit_vertical_lines": [...],  # 手動で線の位置を指定
    "explicit_horizontal_lines": [...],
}
```

### 問題3: 日本語が文字化けする

**確認事項:**

1. CSVの文字エンコーディングが `utf-8-sig` か確認
2. Excelで開く場合：「データ」→「テキストファイル」→「UTF-8」を選択

**解決策:**
```python
# スクリプト内で明示的に指定
df.to_csv(output_path, index=False, encoding='utf-8-sig')
```

### 問題4: メモリ不足エラー

**大量のPDFを処理する場合:**

```python
# 処理を分割
import time

for i, pdf_file in enumerate(pdf_files):
    process_single_pdf(pdf_file, ...)

    # 30ファイルごとに休止
    if (i + 1) % 30 == 0:
        time.sleep(3)
```

---

## 📊 出力形式

### CSV形式

- **エンコーディング:** UTF-8 BOM付き
- **区切り文字:** カンマ（`,`）
- **行末:** CRLF（Windows形式）

**例:**
```csv
ページ番号,Column1,Column2,Column3
1p,データ1,データ2,データ3
2p,データ4,データ5,データ6
```

### Excel形式

- **ファイル形式:** `.xlsx`（Excel 2007以降）
- **エンジン:** openpyxl
- **シート名:** Sheet1（デフォルト）

---

## 🛠️ カスタマイズ例

### 例1: ファイル名にタイムスタンプを追加

```python
from datetime import datetime

output_path = Path(f"output_{datetime.now().strftime('%Y%m%d_%H%M%S')}.csv")
```

### 例2: 特定の列のみを抽出

```python
# 抽出後にフィルタリング
df_filtered = df[['区分', '帳票ID', '拡張子']]
```

### 例3: データクレンジング

```python
# 空白行を削除
df = df.dropna(how='all')

# 特定の値を除外
df = df[df['区分'] != '']

# 重複行を削除
df = df.drop_duplicates()
```

---

## 📚 参考資料

### 公式ドキュメント

- [pdfplumber Documentation](https://github.com/jsvine/pdfplumber)
- [pandas Documentation](https://pandas.pydata.org/docs/)
- [openpyxl Documentation](https://openpyxl.readthedocs.io/)

### Qiita記事（本スクリプトの参考元）

- [【pdfplumber・pandas】PDFテーブルデータを一括CSV化するPython自動化ツール](https://qiita.com/broken_t-rex/items/e1af3fbcb0e6b7f82f61)
- [pdfplumberでPDFからCSVに変換](https://qiita.com/barobaro/items/4656bc3321ebcce1038b)
- [PDF表抽出で試したpdfplumber → Camelot切替とエラー解決の記録](https://qiita.com/maskot1977/items/e6ec1784151fed975506)

---

## 📝 ライセンス

このスクリプトはMITライセンスのもとで公開されています。

---

## 🔄 更新履歴

| バージョン | 日付 | 変更内容 |
|-----------|------|---------|
| 1.0.0 | 2025-11-27 | 初版リリース |

---

## 📞 サポート

問題が発生した場合は、以下を確認してください：

1. ✅ Python 3.7以上がインストールされているか
2. ✅ 必要なライブラリがインストールされているか
3. ✅ PDFファイルがテキストベース（画像ではない）か
4. ✅ `--verbose` オプションで詳細ログを確認

---

**作成者:** Receipt Report Archiver開発チーム
**最終更新:** 2025年11月27日
