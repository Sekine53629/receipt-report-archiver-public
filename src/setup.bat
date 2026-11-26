@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

REM ========================================
REM Receipt Report Archiver - 初期設定CLI
REM ========================================

echo ========================================
echo Receipt Report Archiver
echo 初期設定ウィザード
echo ========================================
echo.

set CONFIG_FILE=%~dp0..\config\config.json
set TEMPLATE_FILE=%~dp0..\config\config.json.template

REM 既存設定の確認
if exist "%CONFIG_FILE%" (
    echo [INFO] 既存の設定ファイルが見つかりました。
    echo.
    choice /C YN /M "既存の設定を上書きしますか？ (Y/N)"
    if errorlevel 2 (
        echo [INFO] セットアップをキャンセルしました。
        pause
        exit /b 0
    )
    echo.
)

REM テンプレートから新規作成
if not exist "%TEMPLATE_FILE%" (
    echo [ERROR] テンプレートファイルが見つかりません: %TEMPLATE_FILE%
    pause
    exit /b 1
)

echo [INFO] 設定項目を入力してください。
echo [INFO] Enterキーで既定値を使用します。
echo.

REM ========================================
REM ネットワーク設定
REM ========================================
echo ========================================
echo ネットワーク設定
echo ========================================
echo.

set /p SERVER_IP="サーバーIPアドレス (デフォルト: 192.168.1.100): "
if "%SERVER_IP%"=="" set SERVER_IP=192.168.1.100

echo.
echo パス構造の確認
echo ----------------------------------------
echo デフォルト値を使用します。変更が必要な場合は値を入力してください。
echo.

REM デフォルト値の設定
set "NET_VOLUME=vol"
set "NET_DIVISION=20_事業部名"
set "NET_DEPARTMENT=10_部門名"
set "NET_SECTION=01_課名"

echo 現在の設定:
echo   ボリューム名: %NET_VOLUME%
echo   事業部名: %NET_DIVISION%
echo   部門名: %NET_DEPARTMENT%
echo   課名: %NET_SECTION%
echo.

choice /C YN /M "この設定でよろしいですか？ (Y/N)"
if errorlevel 2 (
    echo.
    echo カスタム設定を入力してください:
    echo.
    set /p NET_VOLUME="ボリューム名 (現在: %NET_VOLUME%): "
    if "%NET_VOLUME%"=="" set "NET_VOLUME=vol"

    set /p NET_DIVISION="事業部名 (現在: %NET_DIVISION%): "
    if "%NET_DIVISION%"=="" set "NET_DIVISION=20_事業部名"

    set /p NET_DEPARTMENT="部門名 (現在: %NET_DEPARTMENT%): "
    if "%NET_DEPARTMENT%"=="" set "NET_DEPARTMENT=10_部門名"

    set /p NET_SECTION="課名 (現在: %NET_SECTION%): "
    if "%NET_SECTION%"=="" set "NET_SECTION=01_課名"

    echo.
    echo [INFO] カスタム設定を適用しました。
)
echo.

REM ========================================
REM 店舗情報設定（先に入力）
REM ========================================
echo.
echo ========================================
echo 店舗情報設定
echo ========================================
echo.

set /p STORE_CODE="店舗コード (4桁、例: 0001): "
if "%STORE_CODE%"=="" set "STORE_CODE=0001"

REM 店舗コードの桁数チェック
set STORE_CODE_LEN=0
set STORE_CODE_TEMP=%STORE_CODE%
:count_loop
if defined STORE_CODE_TEMP (
    set /a STORE_CODE_LEN+=1
    set STORE_CODE_TEMP=%STORE_CODE_TEMP:~1%
    goto count_loop
)

if %STORE_CODE_LEN% NEQ 4 (
    echo [ERROR] 店舗コードは4桁で入力してください。
    pause
    exit /b 1
)

set /p STORE_NAME="店舗名 (例: サンプル店): "
if "%STORE_NAME%"=="" set "STORE_NAME=サンプル店"

REM 店舗情報から自動生成
set STORE_CODE_5DIGIT=0%STORE_CODE%
set STORE_FOLDER=%STORE_CODE_5DIGIT%_%STORE_NAME%
set NET_STORE_PREFIX=000%STORE_CODE%_%STORE_NAME%

echo [INFO] 店舗コード（5桁）: %STORE_CODE_5DIGIT%
echo [INFO] 店舗フォルダ名: %STORE_FOLDER%
echo [INFO] ネットワークストレージフォルダ名: %NET_STORE_PREFIX%
echo.

REM SERVER_SHAREの構築
set SERVER_SHARE=\\%SERVER_IP%\%NET_VOLUME%\%NET_DIVISION%\%NET_DEPARTMENT%\%NET_SECTION%\%NET_STORE_PREFIX%
echo [INFO] 共有パス: %SERVER_SHARE%
echo.

echo.
echo ネットワーク認証設定
echo ----------------------------------------
choice /C YN /M "ネットワーク共有に認証が必要ですか？ (Y/N)"
if errorlevel 2 (
    set USE_CREDENTIALS=false
    set SAVE_CREDENTIALS=false
    set NET_USERNAME=
    set NET_PASSWORD=
) else (
    set USE_CREDENTIALS=true
    REM 認証用usernameを自動生成
    set NET_USERNAME=EXAMPLE-DOMAIN\0%STORE_CODE%-user
    echo [INFO] 認証ユーザー名（自動生成）: %NET_USERNAME%
    echo.
    set /p NET_PASSWORD="パスワード: "

    choice /C YN /M "認証情報を保存しますか？ (Y/N)"
    if errorlevel 2 (
        set SAVE_CREDENTIALS=false
    ) else (
        set SAVE_CREDENTIALS=true
    )
)
echo.

REM ========================================
REM パス設定
REM ========================================
echo ========================================
echo パス設定
echo ========================================
echo.

set /p SOURCE_FOLDER="レセプト帳票の保存フォルダ (例: C:\ReceiptReports): "
if "%SOURCE_FOLDER%"=="" set "SOURCE_FOLDER=C:\ReceiptReports"

set /p LOCAL_ARCHIVE="ローカルアーカイブパス (例: C:\Users\%USERNAME%\Documents\ReceiptArchive): "
if "%LOCAL_ARCHIVE%"=="" set "LOCAL_ARCHIVE=C:\Users\%USERNAME%\Documents\ReceiptArchive"

echo [INFO] ソースフォルダ: %SOURCE_FOLDER%
echo [INFO] ローカルアーカイブ: %LOCAL_ARCHIVE%
echo.

REM ========================================
REM 半期決算設定
REM ========================================
echo ========================================
echo 半期決算設定
echo ========================================
echo.
echo 現在の設定: 上期(2-7月) / 下期(8-1月)
echo.

choice /C YN /M "この設定でよろしいですか？ (Y/N)"
if errorlevel 2 (
    set /p H1_START="上期開始月 (1-12): "
    set /p H1_END="上期終了月 (1-12): "
    set /p H2_START="下期開始月 (1-12): "
    set /p H2_END="下期終了月 (1-12): "
) else (
    set "H1_START=2"
    set "H1_END=7"
    set "H2_START=8"
    set "H2_END=1"
)
echo.

REM ========================================
REM Box アップロード設定 (削除)
REM ========================================
REM ファイル種別により必要性が異なるため、設定から削除
REM 必要に応じてconfig.jsonを手動編集してください
echo.

REM ========================================
REM オプション設定
REM ========================================
echo ========================================
echo オプション設定
echo ========================================
echo.

choice /C YN /M "コピー後、元ファイルを削除しますか？ (Y/N)"
if errorlevel 2 (
    set DELETE_SOURCE=false
) else (
    set DELETE_SOURCE=true
)

choice /C YN /M "バックアップを作成しますか？ (Y/N)"
if errorlevel 2 (
    set CREATE_BACKUP=false
) else (
    set CREATE_BACKUP=true
)

choice /C YN /M "デバッグモードを有効にしますか？ (Y/N)"
if errorlevel 2 (
    set DEBUG_MODE=false
) else (
    set DEBUG_MODE=true
)
echo.

REM ========================================
REM JSON設定ファイル生成
REM ========================================
echo ========================================
echo 設定ファイル生成中...
echo ========================================
echo.

REM パスのエスケープ処理（JSON用に \ を \\ に変換）
set SERVER_SHARE_ESC=%SERVER_SHARE:\=\\%
set SOURCE_FOLDER_ESC=%SOURCE_FOLDER:\=\\%
set LOCAL_ARCHIVE_ESC=%LOCAL_ARCHIVE:\=\\%
set NET_USERNAME_ESC=%NET_USERNAME:\=\\%

REM JSON生成
(
echo {
echo   "version": "1.0.0",
echo   "network": {
echo     "server_ip": "%SERVER_IP%",
echo     "server_protocol": "smb",
echo     "connection_timeout": 30,
echo     "path_structure": {
echo       "volume": "%NET_VOLUME%",
echo       "division": "%NET_DIVISION%",
echo       "department": "%NET_DEPARTMENT%",
echo       "section": "%NET_SECTION%",
echo       "store_prefix": "%NET_STORE_PREFIX%"
echo     },
echo     "path_template": "\\{server_ip}\\{volume}\\{division}\\{department}\\{section}\\{store_prefix}",
echo     "server_share": "%SERVER_SHARE_ESC%",
echo     "credentials": {
echo       "username": "%NET_USERNAME_ESC%",
echo       "password_encrypted": "%NET_PASSWORD%",
echo       "use_credentials": %USE_CREDENTIALS%,
echo       "save_credentials": %SAVE_CREDENTIALS%
echo     },
echo     "fallback_servers": []
echo   },
echo   "store": {
echo     "store_code": "%STORE_CODE_5DIGIT%",
echo     "store_name": "%STORE_NAME%",
echo     "store_folder": "%STORE_FOLDER%"
echo   },
echo   "paths": {
echo     "source_folder": "%SOURCE_FOLDER_ESC%",
echo     "local_archive": "%LOCAL_ARCHIVE_ESC%",
echo     "template_folder": "template",
echo     "output_folder": "output",
echo     "output_structure": {
echo       "use_store_folder": true,
echo       "use_fiscal_period": true,
echo       "use_monthly_folder": true,
echo       "category_folder_format": "{number}_{name}"
echo     },
echo     "output_destinations": [
echo       {
echo         "type": "network",
echo         "enabled": true,
echo         "path_template": "{server_share}\\{store_folder}\\{fiscal_year}H{semester}_{semester_label}\\{year_month}\\{category_folder}"
echo       },
echo       {
echo         "type": "local_backup",
echo         "enabled": false,
echo         "path_template": "{local_archive}\\{fiscal_year}H{semester}_{semester_label}\\{year_month}\\{category_folder}"
echo       }
echo     ]
echo   },
echo   "fiscal": {
echo     "h1_start_month": %H1_START%,
echo     "h1_end_month": %H1_END%,
echo     "h2_start_month": %H2_START%,
echo     "h2_end_month": %H2_END%,
echo     "h1_label": "上期",
echo     "h2_label": "下期"
echo   },
echo   "target_extensions": [".pdf", ".PDF", ".csv", ".CSV", ".zip", ".ZIP"],
echo   "file_patterns": {
echo     "receipt": {
echo       "csv_ids": [],
echo       "pdf_prefixes": [],
echo       "keywords": ["レセプト"]
echo     },
echo     "claim_status": {
echo       "csv_ids": ["fixf"],
echo       "pdf_prefixes": [],
echo       "keywords": ["請求確定"]
echo     },
echo     "transfer_detail": {
echo       "csv_ids": ["fmei"],
echo       "pdf_prefixes": [],
echo       "keywords": ["振込額明細"]
echo     },
echo     "adjustment_notice": {
echo       "csv_ids": ["zogn"],
echo       "pdf_prefixes": [],
echo       "keywords": ["増減点"]
echo     },
echo     "return_detail": {
echo       "csv_ids": ["henr"],
echo       "pdf_prefixes": [],
echo       "keywords": ["返戻内訳"]
echo     },
echo     "matching_check": {
echo       "csv_ids": ["togo"],
echo       "pdf_prefixes": [],
echo       "keywords": ["突合点検", "突合"]
echo     },
echo     "qualification_check": {
echo       "csv_ids": ["sikk"],
echo       "pdf_prefixes": [],
echo       "keywords": ["資格確認", "枝番特定"]
echo     },
echo     "transfer_notice": {
echo       "csv_ids": [],
echo       "pdf_prefixes": ["03_"],
echo       "keywords": ["振込通知", "当座口振込"]
echo     },
echo     "payment_decision": {
echo       "csv_ids": [],
echo       "pdf_prefixes": [],
echo       "keywords": ["支払額決定", "決定通知書"]
echo     },
echo     "error_adjustment": {
echo       "csv_ids": [],
echo       "pdf_prefixes": [],
echo       "keywords": ["過誤", "再審査", "支払調整"]
echo     },
echo     "payment_record": {
echo       "csv_ids": [],
echo       "pdf_prefixes": ["05_"],
echo       "keywords": ["支払調書"]
echo     },
echo     "certificate_receipt": {
echo       "csv_ids": [],
echo       "pdf_prefixes": ["04_"],
echo       "keywords": ["電子証明書"]
echo     },
echo     "rousai": {
echo       "csv_ids": [],
echo       "pdf_prefixes": [],
echo       "keywords": ["労災", "労働者災害", "アフターケア"]
echo     }
echo   },
echo   "folders": {
echo     "receipt": "01_レセプト",
echo     "claim_status": "02_請求確定状況",
echo     "transfer_detail": "03_振込額明細",
echo     "adjustment_notice": "04_増減点連絡書",
echo     "return_detail": "05_返戻内訳書",
echo     "matching_check": "06_突合点検結果",
echo     "qualification_check": "07_資格確認結果",
echo     "transfer_notice": "08_振込通知書",
echo     "payment_decision": "09_支払額決定通知書",
echo     "error_adjustment": "10_過誤再審査",
echo     "payment_record": "11_支払調書",
echo     "certificate_receipt": "12_電子証明書領収書",
echo     "rousai": "13_労災関連",
echo     "other": "99_その他"
echo   },
echo   "options": {
echo     "delete_source_after_copy": %DELETE_SOURCE%,
echo     "create_backup": %CREATE_BACKUP%,
echo     "log_level": "INFO",
echo     "debug_mode": %DEBUG_MODE%
echo   }
echo }
) > "%CONFIG_FILE%"

if exist "%CONFIG_FILE%" (
    echo [SUCCESS] 設定ファイルを作成しました: %CONFIG_FILE%
    echo.
    echo [INFO] 設定内容:
    echo   - サーバー: %SERVER_SHARE%
    echo   - 店舗: %STORE_FOLDER%
    echo   - ソース: %SOURCE_FOLDER%
    echo   - 半期: %H1_START%-%H1_END%月 / %H2_START%-%H2_END%月
    echo.
) else (
    echo [ERROR] 設定ファイルの作成に失敗しました。
    pause
    exit /b 1
)

echo ========================================
echo セットアップ完了
echo ========================================
echo.
echo main.bat を実行して処理を開始できます。
echo.

pause
exit /b 0
