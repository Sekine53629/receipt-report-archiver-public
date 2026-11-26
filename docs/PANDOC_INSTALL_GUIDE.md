# Pandoc インストールガイド

## Windows環境でのPandocインストール方法

### 方法1: 公式インストーラー（推奨）

#### 1. ダウンロード

以下のURLにアクセスしてインストーラーをダウンロード:

```
https://github.com/jgm/pandoc/releases/latest
```

または直接ダウンロード:

```
https://github.com/jgm/pandoc/releases/download/3.1.11.1/pandoc-3.1.11.1-windows-x86_64.msi
```

#### 2. インストール

1. ダウンロードした `.msi` ファイルをダブルクリック
2. セットアップウィザードの指示に従う
3. インストール先はデフォルト（`C:\Program Files\Pandoc`）を推奨
4. "Add to PATH" オプションにチェックを入れる（重要）

#### 3. インストール確認

コマンドプロンプトまたはPowerShellで以下を実行:

```cmd
pandoc --version
```

正常にインストールされていれば、バージョン情報が表示されます:

```
pandoc 3.1.11.1
Features: +server +lua
Scripting engine: Lua 5.4
```

### 方法2: Chocolatey（パッケージマネージャー使用）

Chocolateyがインストール済みの場合:

```cmd
choco install pandoc -y
```

### 方法3: winget（Windows 10/11標準パッケージマネージャー）

Windows 10/11の場合:

```cmd
winget install --id JohnMacFarlane.Pandoc -e
```

### 方法4: ポータブル版（インストール不要）

#### 1. ダウンロード

```
https://github.com/jgm/pandoc/releases/latest
```

から `pandoc-x.x.x-windows-x86_64.zip` をダウンロード

#### 2. 解凍

任意のフォルダに解凍（例: `C:\Tools\pandoc`）

#### 3. パスを通す

環境変数 `PATH` に解凍先フォルダを追加:

1. システムのプロパティ → 環境変数
2. システム環境変数の `Path` を編集
3. 新規追加: `C:\Tools\pandoc`

## Word文書への変換手順

### 基本的な変換

```cmd
cd %USERPROFILE%\Documents\GitHub\receipt-report-archiver\docs
pandoc implementation_spec.md -o implementation_spec.docx
```

### 推奨オプション付き変換

```cmd
pandoc implementation_spec.md -o implementation_spec.docx --toc --toc-depth=3 --number-sections
```

**オプション説明:**
- `--toc`: 目次を自動生成
- `--toc-depth=3`: 目次の深さを3レベルまで（###まで）
- `--number-sections`: セクション番号を自動付与（1. 1.1 1.1.1 形式）

### カスタムテンプレート使用

Wordのスタイルをカスタマイズしたい場合:

```cmd
pandoc implementation_spec.md -o implementation_spec.docx --reference-doc=custom_template.docx
```

## トラブルシューティング

### エラー: `pandoc: command not found`

**原因:** Pandocがインストールされていないか、PATHが通っていない

**対処法:**
1. 再インストール時に "Add to PATH" を確認
2. 手動でPATH環境変数に追加
3. コマンドプロンプトを再起動

### エラー: 日本語フォントが正しく表示されない

**対処法:**

```cmd
pandoc implementation_spec.md -o implementation_spec.docx --variable mainfont="MS Gothic"
```

### エラー: 画像が表示されない

**原因:** Markdown内の画像パスが相対パスになっている

**対処法:**
- 画像ファイルを同じフォルダに配置
- 絶対パスを使用する場合は注意

## 実行用バッチファイル

便利なバッチファイルを作成しました:

### convert_to_word.bat

```batch
@echo off
chcp 65001 >nul
setlocal

echo ========================================
echo Pandoc - Markdown to Word 変換
echo ========================================
echo.

REM Pandocの存在確認
where pandoc >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Pandocがインストールされていません
    echo [INFO] PANDOC_INSTALL_GUIDE.md を参照してください
    pause
    exit /b 1
)

echo [INFO] Pandoc バージョン:
pandoc --version | findstr /C:"pandoc"
echo.

REM 変換実行
echo [INFO] 変換中...
pandoc implementation_spec.md -o implementation_spec.docx --toc --toc-depth=3 --number-sections

if exist implementation_spec.docx (
    echo [SUCCESS] 変換完了: implementation_spec.docx
    echo.
    echo [INFO] ファイルを開きますか？
    choice /C YN /M "Word文書を開く (Y/N)"
    if not errorlevel 2 (
        start implementation_spec.docx
    )
) else (
    echo [ERROR] 変換に失敗しました
)

pause
```

## 変換後の確認事項

Word文書を開いて以下を確認:

1. ✓ 目次が正しく生成されている
2. ✓ セクション番号が付与されている
3. ✓ 日本語が正しく表示されている
4. ✓ コードブロックの体裁が整っている
5. ✓ 表が正しく変換されている
6. ✓ 改ページが適切に挿入されている（`\newpage`）

## 参考資料

- Pandoc公式サイト: https://pandoc.org/
- Pandocユーザーガイド: https://pandoc.org/MANUAL.html
- GitHubリポジトリ: https://github.com/jgm/pandoc

---

**作成日**: 2025年11月25日
**対象OS**: Windows 10/11
**Pandocバージョン**: 3.1.11以降
