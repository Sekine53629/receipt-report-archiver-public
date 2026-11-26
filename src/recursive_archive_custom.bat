@echo off
chcp 65001 > nul
title Recursive Archive Manager - Custom Folder

echo ========================================
echo  Recursive Archive Manager - Custom
echo ========================================
echo.
echo 処理対象のフォルダを指定してください。
echo 例: C:\MyDownloads
echo.
set /p SOURCE_FOLDER="フォルダパス: "

if "%SOURCE_FOLDER%"=="" (
    echo エラー: フォルダパスが指定されていません。
    pause
    exit /b
)

if not exist "%SOURCE_FOLDER%" (
    echo エラー: 指定されたフォルダが存在しません: %SOURCE_FOLDER%
    pause
    exit /b
)

echo.
echo 対象フォルダ: %SOURCE_FOLDER%
echo.
echo 1. プレビューモード（実際にコピーしない）
echo 2. 実行モード（実際にコピーする）
echo.
set /p MODE="選択 (1 or 2): "

cd /d "%~dp0"

if "%MODE%"=="1" (
    powershell -ExecutionPolicy Bypass -File "%~dp0recursive_archive.ps1" -SourceFolder "%SOURCE_FOLDER%" -Preview
) else if "%MODE%"=="2" (
    echo.
    echo 本当に実行しますか？
    pause
    powershell -ExecutionPolicy Bypass -File "%~dp0recursive_archive.ps1" -SourceFolder "%SOURCE_FOLDER%" -Execute
) else (
    echo エラー: 無効な選択です。
)

echo.
echo 処理が完了しました。
pause
