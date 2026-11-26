@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

REM ========================================
REM JSON設定ファイル読み込みモジュール v1.0
REM 14種別フォルダ対応版
REM ========================================

set CONFIG_FILE=%~dp0..\config\config.json
set PS_SCRIPT=%~dp0json_parser.ps1

REM 設定ファイルの存在確認
if not exist "%CONFIG_FILE%" (
    echo [ERROR] 設定ファイルが見つかりません: %CONFIG_FILE%
    echo [INFO] setup.bat を先に実行してください。
    exit /b 1
)

REM PowerShellスクリプトの存在確認
if not exist "%PS_SCRIPT%" (
    echo [ERROR] JSON解析スクリプトが見つかりません: %PS_SCRIPT%
    exit /b 1
)

REM JSON読み込み関数
REM 使用例: call :LoadConfig "network.server_ip" SERVER_IP

REM ネットワーク設定
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "network.server_ip"') do set SERVER_IP=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "network.server_share"') do set SERVER_SHARE=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "network.server_protocol"') do set SERVER_PROTOCOL=%%i

REM ネットワークパス構造設定（新規）
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "network.path_structure.volume"') do set NET_VOLUME=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "network.path_structure.division"') do set NET_DIVISION=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "network.path_structure.department"') do set NET_DEPARTMENT=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "network.path_structure.section"') do set NET_SECTION=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "network.path_structure.store_prefix"') do set NET_STORE_PREFIX=%%i

REM ネットワーク認証情報設定（新規）
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "network.credentials.username"') do set NET_USERNAME=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "network.credentials.password_encrypted"') do set NET_PASSWORD=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "network.credentials.use_credentials"') do set USE_CREDENTIALS=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "network.credentials.save_credentials"') do set SAVE_CREDENTIALS=%%i

REM 店舗情報
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "store.store_code"') do set STORE_CODE=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "store.store_name"') do set STORE_NAME=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "store.store_folder"') do set STORE_FOLDER=%%i

REM パス設定
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "paths.source_folder"') do set SOURCE_FOLDER=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "paths.local_archive"') do set LOCAL_ARCHIVE=%%i

REM 出力構造設定（新規）
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "paths.output_structure.use_store_folder"') do set USE_STORE_FOLDER=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "paths.output_structure.use_fiscal_period"') do set USE_FISCAL_PERIOD=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "paths.output_structure.use_monthly_folder"') do set USE_MONTHLY_FOLDER=%%i

REM 半期設定
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "fiscal.h1_start_month"') do set H1_START=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "fiscal.h1_end_month"') do set H1_END=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "fiscal.h2_start_month"') do set H2_START=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "fiscal.h2_end_month"') do set H2_END=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "fiscal.h1_label"') do set H1_LABEL=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "fiscal.h2_label"') do set H2_LABEL=%%i

REM Folder settings (14 types)
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "folders.receipt"') do set FOLDER_RECEIPT=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "folders.claim_status"') do set FOLDER_CLAIM_STATUS=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "folders.transfer_detail"') do set FOLDER_TRANSFER_DETAIL=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "folders.adjustment_notice"') do set FOLDER_ADJUSTMENT_NOTICE=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "folders.return_detail"') do set FOLDER_RETURN_DETAIL=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "folders.matching_check"') do set FOLDER_MATCHING_CHECK=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "folders.qualification_check"') do set FOLDER_QUALIFICATION_CHECK=%%i

for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "folders.transfer_notice"') do set FOLDER_TRANSFER_NOTICE=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "folders.payment_decision"') do set FOLDER_PAYMENT_DECISION=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "folders.error_adjustment"') do set FOLDER_ERROR_ADJUSTMENT=%%i

for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "folders.payment_record"') do set FOLDER_PAYMENT_RECORD=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "folders.certificate_receipt"') do set FOLDER_CERTIFICATE_RECEIPT=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "folders.rousai"') do set FOLDER_ROUSAI=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "folders.other"') do set FOLDER_OTHER=%%i

REM Box アップロード設定（新規）
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "box_upload.enabled"') do set BOX_ENABLED=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "box_upload.method"') do set BOX_METHOD=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "box_upload.folder_id"') do set BOX_FOLDER_ID=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "box_upload.file_request_url"') do set BOX_FILE_REQUEST_URL=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "box_upload.upload_after_archive"') do set BOX_UPLOAD_AFTER_ARCHIVE=%%i

REM オプション設定
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "options.delete_source_after_copy"') do set DELETE_SOURCE=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "options.create_backup"') do set CREATE_BACKUP=%%i
for /f "delims=" %%i in ('powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" -ConfigPath "%CONFIG_FILE%" -Key "options.debug_mode"') do set DEBUG_MODE=%%i

REM ログ設定
set LOG_FOLDER=%~dp0..\logs
set LOG_FILE=%LOG_FOLDER%\archive_%date:~0,4%%date:~5,2%%date:~8,2%.log

REM Export settings to parent script
endlocal & (
    set "SERVER_IP=%SERVER_IP%"
    set "SERVER_SHARE=%SERVER_SHARE%"
    set "SERVER_PROTOCOL=%SERVER_PROTOCOL%"
    set "NET_VOLUME=%NET_VOLUME%"
    set "NET_DIVISION=%NET_DIVISION%"
    set "NET_DEPARTMENT=%NET_DEPARTMENT%"
    set "NET_SECTION=%NET_SECTION%"
    set "NET_STORE_PREFIX=%NET_STORE_PREFIX%"
    set "NET_USERNAME=%NET_USERNAME%"
    set "NET_PASSWORD=%NET_PASSWORD%"
    set "USE_CREDENTIALS=%USE_CREDENTIALS%"
    set "SAVE_CREDENTIALS=%SAVE_CREDENTIALS%"
    set "STORE_CODE=%STORE_CODE%"
    set "STORE_NAME=%STORE_NAME%"
    set "STORE_FOLDER=%STORE_FOLDER%"
    set "SOURCE_FOLDER=%SOURCE_FOLDER%"
    set "LOCAL_ARCHIVE=%LOCAL_ARCHIVE%"
    set "USE_STORE_FOLDER=%USE_STORE_FOLDER%"
    set "USE_FISCAL_PERIOD=%USE_FISCAL_PERIOD%"
    set "USE_MONTHLY_FOLDER=%USE_MONTHLY_FOLDER%"
    set "H1_START=%H1_START%"
    set "H1_END=%H1_END%"
    set "H2_START=%H2_START%"
    set "H2_END=%H2_END%"
    set "H1_LABEL=%H1_LABEL%"
    set "H2_LABEL=%H2_LABEL%"
    set "FOLDER_RECEIPT=%FOLDER_RECEIPT%"
    set "FOLDER_CLAIM_STATUS=%FOLDER_CLAIM_STATUS%"
    set "FOLDER_TRANSFER_DETAIL=%FOLDER_TRANSFER_DETAIL%"
    set "FOLDER_ADJUSTMENT_NOTICE=%FOLDER_ADJUSTMENT_NOTICE%"
    set "FOLDER_RETURN_DETAIL=%FOLDER_RETURN_DETAIL%"
    set "FOLDER_MATCHING_CHECK=%FOLDER_MATCHING_CHECK%"
    set "FOLDER_QUALIFICATION_CHECK=%FOLDER_QUALIFICATION_CHECK%"
    set "FOLDER_TRANSFER_NOTICE=%FOLDER_TRANSFER_NOTICE%"
    set "FOLDER_PAYMENT_DECISION=%FOLDER_PAYMENT_DECISION%"
    set "FOLDER_ERROR_ADJUSTMENT=%FOLDER_ERROR_ADJUSTMENT%"
    set "FOLDER_PAYMENT_RECORD=%FOLDER_PAYMENT_RECORD%"
    set "FOLDER_CERTIFICATE_RECEIPT=%FOLDER_CERTIFICATE_RECEIPT%"
    set "FOLDER_ROUSAI=%FOLDER_ROUSAI%"
    set "FOLDER_OTHER=%FOLDER_OTHER%"
    set "BOX_ENABLED=%BOX_ENABLED%"
    set "BOX_METHOD=%BOX_METHOD%"
    set "BOX_FOLDER_ID=%BOX_FOLDER_ID%"
    set "BOX_FILE_REQUEST_URL=%BOX_FILE_REQUEST_URL%"
    set "BOX_UPLOAD_AFTER_ARCHIVE=%BOX_UPLOAD_AFTER_ARCHIVE%"
    set "DELETE_SOURCE=%DELETE_SOURCE%"
    set "CREATE_BACKUP=%CREATE_BACKUP%"
    set "DEBUG_MODE=%DEBUG_MODE%"
    set "LOG_FOLDER=%LOG_FOLDER%"
    set "LOG_FILE=%LOG_FILE%"
)

exit /b 0
