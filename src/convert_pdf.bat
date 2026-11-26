@echo off
chcp 65001 > nul
setlocal enabledelayedexpansion

REM ========================================
REM PDF to CSV/Excel Converter Wrapper
REM ========================================
REM
REM 使い方:
REM   convert_pdf.bat <入力PDF> <出力CSV>
REM   convert_pdf.bat --dir <PDFフォルダ> --output <出力フォルダ>
REM
REM 例:
REM   convert_pdf.bat input.pdf output.csv
REM   convert_pdf.bat --dir .\pdfs --output .\csvs
REM ========================================

echo.
echo ========================================
echo   PDF to CSV Converter
echo ========================================
echo.

REM Pythonの存在確認
python --version >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Pythonが見つかりません
    echo Pythonをインストールしてください: https://www.python.org/
    pause
    exit /b 1
)

REM 必要なライブラリの確認
echo [INFO] 必要なライブラリを確認中...
python -c "import pdfplumber, pandas, openpyxl" >nul 2>&1
if errorlevel 1 (
    echo [WARN] 必要なライブラリがインストールされていません
    echo.
    echo 以下のコマンドでインストールしてください:
    echo   pip install pdfplumber pandas openpyxl
    echo.
    set /p INSTALL="今すぐインストールしますか？ (y/n): "
    if /i "!INSTALL!"=="y" (
        echo.
        echo [INFO] ライブラリをインストール中...
        pip install pdfplumber pandas openpyxl
        if errorlevel 1 (
            echo [ERROR] インストールに失敗しました
            pause
            exit /b 1
        )
        echo [INFO] インストール完了
        echo.
    ) else (
        echo [ERROR] 必要なライブラリがありません
        pause
        exit /b 1
    )
)

REM スクリプトのパスを取得
set SCRIPT_DIR=%~dp0
set PYTHON_SCRIPT=%SCRIPT_DIR%pdf_to_csv_converter.py

if not exist "%PYTHON_SCRIPT%" (
    echo [ERROR] Pythonスクリプトが見つかりません: %PYTHON_SCRIPT%
    pause
    exit /b 1
)

REM 引数をPythonスクリプトに渡す
echo [INFO] 変換を開始します...
echo.
python "%PYTHON_SCRIPT%" %*

if errorlevel 1 (
    echo.
    echo [ERROR] 変換に失敗しました
    pause
    exit /b 1
)

echo.
echo [SUCCESS] 変換が完了しました
echo.
pause
exit /b 0
