@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

REM ========================================
REM ネットワーク接続確認モジュール
REM ========================================

REM JSON設定ファイル読み込み（親スクリプトから引き継ぎ）
if "%SERVER_IP%"=="" (
    echo [ERROR] 設定が読み込まれていません
    exit /b 1
)

echo [INFO] ネットワーク接続確認: %SERVER_IP%

REM Pingテスト（3回試行）
set PING_SUCCESS=0
for /L %%i in (1,1,3) do (
    ping -n 1 -w 1000 %SERVER_IP% >nul 2>&1
    if !errorlevel!==0 (
        set PING_SUCCESS=1
        goto :PingSuccess
    )
    echo [WARN] Ping試行 %%i/3 失敗...
    timeout /t 2 /nobreak >nul
)

:PingSuccess
if %PING_SUCCESS%==0 (
    echo [ERROR] サーバーに接続できません: %SERVER_IP%
    echo [ERROR] ネットワーク設定を確認してください
    exit /b 1
)

echo [OK] サーバーに接続しました: %SERVER_IP%

REM ========================================
REM ネットワーク認証（必要な場合）
REM ========================================
if "%USE_CREDENTIALS%"=="true" (
    echo [INFO] ネットワーク認証を実施中...

    REM 既存の接続を切断
    net use "%SERVER_SHARE%" /delete /yes >nul 2>&1

    REM 認証情報を使用して接続
    net use "%SERVER_SHARE%" /user:%NET_USERNAME% %NET_PASSWORD% >nul 2>&1
    if errorlevel 1 (
        echo [ERROR] ネットワーク認証に失敗しました
        echo [ERROR] ユーザー名とパスワードを確認してください
        exit /b 1
    )
    echo [OK] ネットワーク認証に成功しました
)

REM 共有フォルダの存在確認
if not exist "%SERVER_SHARE%" (
    echo [WARN] 共有フォルダにアクセスできません: %SERVER_SHARE%
    echo [WARN] アクセス権限を確認してください
    REM 共有フォルダが存在しない場合でも処理を継続する（後で作成される可能性があるため）
    exit /b 1
) else (
    echo [OK] 共有フォルダにアクセスできました: %SERVER_SHARE%
)

exit /b 0
