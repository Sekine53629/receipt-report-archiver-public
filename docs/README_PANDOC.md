# 実装仕様書のWord変換手順

## Pandocのインストール

### Windows環境

1. **Pandocのダウンロード**
   - 公式サイト: https://pandoc.org/installing.html
   - Windows Installerをダウンロード
   - または Chocolatey を使用: `choco install pandoc`

2. **インストール確認**
   ```cmd
   pandoc --version
   ```

## Word文書への変換

### 基本的な変換コマンド

```cmd
cd %USERPROFILE%\Documents\GitHub\receipt-report-archiver\docs
pandoc implementation_spec.md -o implementation_spec.docx
```

### カスタムスタイルを適用する場合

```cmd
pandoc implementation_spec.md -o implementation_spec.docx --reference-doc=custom_template.docx
```

### 目次を自動生成する場合

```cmd
pandoc implementation_spec.md -o implementation_spec.docx --toc
```

### 全オプション適用

```cmd
pandoc implementation_spec.md -o implementation_spec.docx --toc --toc-depth=3 --number-sections
```

## オプション説明

- `--toc`: 目次を自動生成
- `--toc-depth=3`: 目次の深さを3レベルまで
- `--number-sections`: セクション番号を自動付与
- `--reference-doc`: カスタムWordテンプレートを使用

## Pandoc以外の変換方法

### オンライン変換ツール

1. **Dillinger** (https://dillinger.io/)
   - Markdownエディタ＋エクスポート機能
   - Export to → Word

2. **Markdown to Word Converter** (https://products.aspose.app/words/conversion/md-to-docx)
   - ファイルアップロード＋変換

### Visual Studio Code拡張機能

1. **Markdown All in One** + **Markdown PDF** 拡張機能をインストール
2. 右クリック → Export to Word

### Microsoft Word直接インポート

1. Word を開く
2. ファイル → 開く → implementation_spec.md を選択
3. Markdownファイルとして開く（一部機能制限あり）

## 出力ファイル

変換後、以下のファイルが生成されます:
```
docs/implementation_spec.docx
```

## トラブルシューティング

### エラー: pandoc: command not found
- Pandocがインストールされていません
- 上記「Pandocのインストール」を参照

### 日本語フォントが正しく表示されない
```cmd
pandoc implementation_spec.md -o implementation_spec.docx --variable mainfont="MS Gothic"
```

### 画像が表示されない
- Markdown内の画像パスが相対パスになっているか確認
- 絶対パスを使用する場合は注意

## 推奨設定

実装仕様書の変換には以下のコマンドを推奨します:

```cmd
pandoc implementation_spec.md -o implementation_spec.docx --toc --toc-depth=3 --number-sections
```

これにより、以下が適用されます:
- 自動目次生成
- 3階層までの見出しを目次に含める
- セクション番号の自動付与（1. 1.1 1.1.1 形式）
