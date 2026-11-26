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
    echo [INFO] PANDOC_INSTALL_GUIDE.md を参照してインストールしてください
    echo.
    echo [INFO] インストール方法:
    echo   1. https://github.com/jgm/pandoc/releases/latest
    echo   2. pandoc-x.x.x-windows-x86_64.msi をダウンロード
    echo   3. インストール時に "Add to PATH" にチェック
    echo.
    pause
    exit /b 1
)

echo [INFO] Pandoc バージョン:
pandoc --version | findstr /C:"pandoc"
echo.

REM 入力ファイルの存在確認
if not exist "implementation_spec.md" (
    echo [ERROR] 入力ファイルが見つかりません: implementation_spec.md
    pause
    exit /b 1
)

echo [INFO] 入力ファイル: implementation_spec.md
echo [INFO] 出力ファイル: implementation_spec.docx
echo.

REM 既存ファイルの確認
if exist "implementation_spec.docx" (
    echo [WARN] 出力ファイルが既に存在します
    choice /C YN /M "上書きしますか？ (Y/N)"
    if errorlevel 2 (
        echo [INFO] 変換をキャンセルしました
        pause
        exit /b 0
    )
    echo.
)

REM 変換実行
echo [INFO] 変換中...
echo [INFO] オプション: --toc --toc-depth=3 --number-sections
echo.

pandoc implementation_spec.md -o implementation_spec.docx --toc --toc-depth=3 --number-sections

if errorlevel 1 (
    echo.
    echo [ERROR] 変換に失敗しました
    echo [INFO] エラー詳細を確認してください
    pause
    exit /b 1
)

if exist "implementation_spec.docx" (
    echo.
    echo ========================================
    echo [SUCCESS] 変換完了
    echo ========================================
    echo.
    echo 出力ファイル: implementation_spec.docx
    echo.

    REM ファイルサイズ表示
    for %%F in (implementation_spec.docx) do (
        set SIZE=%%~zF
        set /a SIZE_KB=%%~zF/1024
        echo ファイルサイズ: !SIZE_KB! KB
    )
    echo.

    echo [INFO] Word文書を開きますか？
    choice /C YN /M "開く (Y/N)"
    if not errorlevel 2 (
        start implementation_spec.docx
    )
) else (
    echo [ERROR] 出力ファイルが生成されませんでした
    pause
    exit /b 1
)

echo.
pause
exit /b 0
