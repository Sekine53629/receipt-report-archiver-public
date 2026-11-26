@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

REM ========================================
REM Receipt Report Archiver - メイン処理
REM ========================================

echo ========================================
echo Receipt Report Archiver
echo レセプト帳票アーカイブシステム
echo ========================================
echo.

REM JSON設定ファイル読み込み
call "%~dp0load_config.bat"
if errorlevel 1 (
    echo [ERROR] 設定ファイルの読み込みに失敗しました
    echo [INFO] setup.bat を実行して初期設定を行ってください
    pause
    exit /b 1
)

echo [INFO] 設定読み込み完了
echo [INFO] サーバー: %SERVER_SHARE%
echo [INFO] 店舗: %STORE_FOLDER%
echo.

REM ログフォルダ作成
if not exist "%LOG_FOLDER%" mkdir "%LOG_FOLDER%"

REM ログ開始
echo ========================================>> "%LOG_FILE%"
echo 実行開始: %date% %time% >> "%LOG_FILE%"
echo ========================================>> "%LOG_FILE%"

echo [INFO] Starting process...
echo.

REM 1. Network connection check
echo [STEP 1] Checking network connection...
call "%~dp0check_network.bat"
if errorlevel 1 (
    echo [ERROR] ネットワーク接続に失敗しました
    goto :ErrorExit
)

REM 2. 半期・月フォルダ作成
echo [STEP 2] フォルダ構成作成中...
call "%~dp0folder_manager.bat"
if errorlevel 1 (
    echo [ERROR] フォルダ作成に失敗しました
    goto :ErrorExit
)

REM 3. ファイル検出・分類
echo [STEP 3] ファイル検出中...
call "%~dp0file_detector.bat"
if errorlevel 1 (
    echo [ERROR] ファイル検出に失敗しました
    goto :ErrorExit
)

REM 4. ファイル移動
echo [STEP 4] ファイル移動中...
call "%~dp0file_mover.bat"
if errorlevel 1 (
    echo [ERROR] ファイル移動に失敗しました
    goto :ErrorExit
)

REM 5. Box アップロード（有効な場合）
if "%BOX_ENABLED%"=="true" (
    if "%BOX_UPLOAD_AFTER_ARCHIVE%"=="true" (
        echo [STEP 5] Box アップロード中...
        call "%~dp0upload_to_box.bat" "%SERVER_SHARE%\%STORE_FOLDER%"
        if errorlevel 1 (
            echo [WARN] Box アップロードに失敗しました
            echo [WARN] アーカイブは完了しています
        ) else (
            echo [OK] Box アップロード完了
        )
    )
)

echo.
echo ========================================
echo 処理完了
echo ========================================
echo ログファイル: %LOG_FILE%
echo.

REM ログ終了
echo ========================================>> "%LOG_FILE%"
echo 実行終了: %date% %time% >> "%LOG_FILE%"
echo ========================================>> "%LOG_FILE%"
echo. >> "%LOG_FILE%"

pause
exit /b 0

:ErrorExit
echo.
echo ========================================
echo 処理中断
echo ========================================
echo ログファイル: %LOG_FILE%
echo.
echo [ERROR] エラーが発生しました >> "%LOG_FILE%"
pause
exit /b 1
