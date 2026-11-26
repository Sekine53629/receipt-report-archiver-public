@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

REM ========================================
REM ネットワーク接続テストスクリプト v1.0
REM ローカル環境でのテスト用
REM ========================================

echo ========================================
echo ネットワーク接続テスト
echo ========================================
echo.

REM 設定ファイル読み込み
call "%~dp0load_config.bat"
if errorlevel 1 (
    echo [ERROR] 設定ファイルの読み込みに失敗しました。
    pause
    exit /b 1
)

echo [INFO] 設定情報:
echo   - サーバーIP: %SERVER_IP%
echo   - 共有パス: %SERVER_SHARE%
echo   - 認証使用: %USE_CREDENTIALS%
if /i "%USE_CREDENTIALS%"=="true" (
    echo   - ユーザー名: %NET_USERNAME%
)
echo.

REM ========================================
REM テスト1: サーバーへのPing
REM ========================================
echo ========================================
echo テスト1: サーバーへのPing
echo ========================================
echo.

ping -n 3 %SERVER_IP% >nul 2>&1
if errorlevel 1 (
    echo [FAIL] サーバー %SERVER_IP% にPingが届きません。
    echo        ネットワーク接続を確認してください。
    set TEST1_RESULT=FAIL
) else (
    echo [PASS] サーバー %SERVER_IP% にPingが届きました。
    set TEST1_RESULT=PASS
)
echo.

REM ========================================
REM テスト2: 共有ルートへのアクセス
REM ========================================
echo ========================================
echo テスト2: 共有ルートへのアクセス
echo ========================================
echo.

REM 共有ルートパスを構築
set SHARE_ROOT=\\%SERVER_IP%\%NET_VOLUME%

echo [INFO] 共有ルートを確認中: %SHARE_ROOT%
dir "%SHARE_ROOT%" >nul 2>&1

if errorlevel 1 (
    echo [FAIL] 共有ルートにアクセスできません: %SHARE_ROOT%
    echo        ネットワーク接続または認証情報を確認してください
    set TEST2_RESULT=FAIL
) else (
    echo [PASS] 共有ルート %SHARE_ROOT% にアクセスできました。
    set TEST2_RESULT=PASS
)
echo.

REM ========================================
REM テスト3: 店舗フォルダの読み取り権限
REM ========================================
echo ========================================
echo テスト3: 店舗フォルダの読み取り権限
echo ========================================
echo.

if "%TEST2_RESULT%"=="PASS" (
    echo [INFO] 店舗フォルダを確認中: %SERVER_SHARE%
    if exist "%SERVER_SHARE%" (
        echo [PASS] 店舗フォルダにアクセスできました。
        set TEST3_RESULT=PASS
    ) else (
        echo [FAIL] 店舗フォルダが存在しないか、アクセスできません。
        echo        パスまたはアクセス権限を確認してください。
        set TEST3_RESULT=FAIL
    )
) else (
    echo [SKIP] 接続に失敗したため、スキップします。
    set TEST3_RESULT=SKIP
)
echo.

REM ========================================
REM テスト4: 書き込み権限テスト
REM ========================================
echo ========================================
echo テスト4: 書き込み権限テスト
echo ========================================
echo.

if "%TEST3_RESULT%"=="PASS" (
    set TEST_FILE=%SERVER_SHARE%\test_write_%RANDOM%.tmp
    echo test > "!TEST_FILE!" 2>&1
    if exist "!TEST_FILE!" (
        echo [PASS] フォルダに書き込めました。
        del "!TEST_FILE!" >nul 2>&1
        set TEST4_RESULT=PASS
    ) else (
        echo [FAIL] フォルダに書き込めません
        echo        書き込み権限を確認してください
        set TEST4_RESULT=FAIL
    )
) else (
    echo [SKIP] 読み取りに失敗したため、スキップします。
    set TEST4_RESULT=SKIP
)
echo.

REM ========================================
REM テストサマリー
REM ========================================
echo ========================================
echo テスト結果サマリー
echo ========================================
echo.
echo 1. Ping接続:           %TEST1_RESULT%
echo 2. 共有フォルダ接続:   %TEST2_RESULT%
echo 3. 読み取り権限:       %TEST3_RESULT%
echo 4. 書き込み権限:       %TEST4_RESULT%
echo.

if "%TEST1_RESULT%%TEST2_RESULT%%TEST3_RESULT%%TEST4_RESULT%"=="PASSPASSPASSPASS" (
    echo [SUCCESS] すべてのテストに合格しました！
    echo           main.bat を実行できます。
    set EXIT_CODE=0
) else (
    echo [WARNING] 一部のテストが失敗しました
    echo           設定を確認してください
    set EXIT_CODE=1
)
echo.

echo.
pause
exit /b %EXIT_CODE%
