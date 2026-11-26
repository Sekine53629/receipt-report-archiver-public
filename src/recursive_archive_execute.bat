@echo off
chcp 65001 > nul
title RDAS v1.0 - Recursive Archive (Execute)

echo ========================================
echo  RDAS v1.0 - Recursive Archive Execute
echo ========================================
echo.
echo このツールは以下の処理を行います:
echo  - フォルダを再帰的にスキャン
echo  - ZIPファイルを自動解凍
echo  - RDAS設定に基づいてアーカイブ
echo.
echo 実行モード: ファイルを実際にコピーします
echo.
echo ※user_config.jsonの設定を使用します
echo.
echo 本当に実行しますか？
pause

cd /d "%~dp0"
powershell -ExecutionPolicy Bypass -File "%~dp0recursive_archive.ps1" -Execute

echo.
echo 処理が完了しました。
pause
