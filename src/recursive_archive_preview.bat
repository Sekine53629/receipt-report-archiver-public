@echo off
chcp 65001 > nul
title RDAS v1.0 - Recursive Archive (Preview)

echo ========================================
echo  RDAS v1.0 - Recursive Archive Preview
echo ========================================
echo.
echo このツールは以下の処理を行います:
echo  - フォルダを再帰的にスキャン
echo  - ZIPファイルを自動解凍
echo  - RDAS設定に基づいてアーカイブ
echo.
echo プレビューモード: ファイルは実際にコピーされません
echo.
echo ※事前に rdas_cli.ps1 -Setup で設定してください
echo.
pause

cd /d "%~dp0"
powershell -ExecutionPolicy Bypass -File "%~dp0recursive_archive.ps1" -Preview

echo.
echo 処理が完了しました。
pause
