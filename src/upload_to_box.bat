@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

REM ========================================
REM Box アップロードモジュール v1.0
REM ========================================

REM 設定ファイル読み込み（親スクリプトから引き継ぎ）
if "%BOX_ENABLED%"=="" (
    echo [ERROR] Box設定が読み込まれていません
    exit /b 1
)

if "%BOX_ENABLED%"=="false" (
    echo [INFO] Box アップロードは無効です
    exit /b 0
)

REM アップロード対象フォルダの確認
set UPLOAD_TARGET=%1
if "%UPLOAD_TARGET%"=="" (
    echo [ERROR] アップロード対象フォルダが指定されていません
    echo [USAGE] upload_to_box.bat [FOLDER_PATH]
    exit /b 1
)

if not exist "%UPLOAD_TARGET%" (
    echo [ERROR] アップロード対象フォルダが存在しません: %UPLOAD_TARGET%
    exit /b 1
)

echo ========================================
echo Box アップロード開始
echo ========================================
echo [INFO] 対象フォルダ: %UPLOAD_TARGET%
echo [INFO] アップロード方法: %BOX_METHOD%
echo.

REM ========================================
REM Box CLI チェック
REM ========================================
if "%BOX_METHOD%"=="cli" (
    echo [INFO] Box CLI の確認中...
    where box >nul 2>&1
    if errorlevel 1 (
        echo [ERROR] Box CLI がインストールされていません
        echo [INFO] 以下のコマンドでインストールしてください:
        echo         npm install -g @box/cli
        echo         または https://github.com/box/boxcli からダウンロード
        exit /b 1
    )
    echo [OK] Box CLI が見つかりました
    echo.

    REM Box CLI 認証確認
    box users:get --me >nul 2>&1
    if errorlevel 1 (
        echo [WARN] Box CLI が認証されていません
        echo [INFO] 以下のコマンドで認証してください:
        echo         box configure:environments:add
        choice /C YN /M "今すぐ認証設定を行いますか？ (Y/N)"
        if errorlevel 2 (
            echo [INFO] 認証をスキップしました
            exit /b 1
        )
        box configure:environments:add
        if errorlevel 1 (
            echo [ERROR] 認証に失敗しました
            exit /b 1
        )
    )
    echo [OK] Box CLI 認証済み
    echo.
)

REM ========================================
REM アップロード実行
REM ========================================
if "%BOX_METHOD%"=="cli" (
    call :UploadWithCLI "%UPLOAD_TARGET%"
) else if "%BOX_METHOD%"=="file_request" (
    call :UploadWithFileRequest "%UPLOAD_TARGET%"
) else (
    echo [ERROR] 不明なアップロード方法: %BOX_METHOD%
    exit /b 1
)

echo.
echo ========================================
echo Box アップロード完了
echo ========================================
exit /b 0

REM ========================================
REM Box CLI によるアップロード
REM ========================================
:UploadWithCLI
set FOLDER_PATH=%~1

if "%BOX_FOLDER_ID%"=="" (
    echo [ERROR] Box フォルダIDが設定されていません
    exit /b 1
)

echo [INFO] Box CLI でアップロード中...
echo [INFO] アップロード先フォルダID: %BOX_FOLDER_ID%

REM フォルダ内のすべてのファイルをアップロード
for /R "%FOLDER_PATH%" %%F in (*.*) do (
    set FILE_PATH=%%F
    set FILE_NAME=%%~nxF

    echo [INFO] アップロード: !FILE_NAME!
    box files:upload "!FILE_PATH!" --parent-id %BOX_FOLDER_ID% >nul 2>&1
    if errorlevel 1 (
        echo [WARN] アップロード失敗: !FILE_NAME!
    ) else (
        echo [OK] アップロード成功: !FILE_NAME!
    )
)

exit /b 0

REM ========================================
REM File Request URL によるアップロード
REM ========================================
:UploadWithFileRequest
set FOLDER_PATH=%~1

if "%BOX_FILE_REQUEST_URL%"=="" (
    echo [ERROR] File Request URL が設定されていません
    exit /b 1
)

REM curlの存在確認
where curl >nul 2>&1
if errorlevel 1 (
    echo [ERROR] curl がインストールされていません
    echo [INFO] Windows 10/11 には標準でインストールされています
    exit /b 1
)

echo [INFO] File Request URL でアップロード中...
echo [INFO] URL: %BOX_FILE_REQUEST_URL%

REM フォルダ内のすべてのファイルをアップロード
for /R "%FOLDER_PATH%" %%F in (*.*) do (
    set FILE_PATH=%%F
    set FILE_NAME=%%~nxF

    echo [INFO] アップロード: !FILE_NAME!
    curl -X POST -F "file=@!FILE_PATH!" "%BOX_FILE_REQUEST_URL%" >nul 2>&1
    if errorlevel 1 (
        echo [WARN] アップロード失敗: !FILE_NAME!
    ) else (
        echo [OK] アップロード成功: !FILE_NAME!
    )
)

exit /b 0
