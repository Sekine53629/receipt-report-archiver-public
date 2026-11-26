@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

REM ========================================
REM フォルダ作成・管理モジュール v1.0
REM 14種類の帳票フォルダ対応版
REM ========================================

REM JSON設定ファイル読み込み（親スクリプトから引き継ぎ）
if "%SERVER_SHARE%"=="" (
    echo [ERROR] 設定が読み込まれていません
    exit /b 1
)

REM 現在の年月を取得
set CURRENT_YEAR=%date:~0,4%
set CURRENT_MONTH=%date:~5,2%

REM 半期判定（JSON設定から読み込んだ値を使用）
set FISCAL_YEAR=%CURRENT_YEAR%
set /a MONTH_NUM=%CURRENT_MONTH%

REM H1（上期）の判定
if %MONTH_NUM% GEQ %H1_START% if %MONTH_NUM% LEQ %H1_END% (
    set HALF_PERIOD=H1_%H1_LABEL%
) else if %MONTH_NUM% GEQ %H2_START% (
    REM H2（下期）の判定（10月以降）
    set HALF_PERIOD=H2_%H2_LABEL%
) else (
    REM 1-3月は前年度の下期
    set /a FISCAL_YEAR=%CURRENT_YEAR%-1
    set HALF_PERIOD=H2_%H2_LABEL%
)

set HALF_FOLDER=%FISCAL_YEAR%%HALF_PERIOD%
set MONTH_FOLDER=%CURRENT_YEAR%%CURRENT_MONTH%

echo [INFO] 半期: %HALF_FOLDER%
echo [INFO] 月: %MONTH_FOLDER%

REM フォルダパス構築
set BASE_PATH=%SERVER_SHARE%\%STORE_FOLDER%
set HALF_PATH=%BASE_PATH%\%HALF_FOLDER%
set MONTH_PATH=%HALF_PATH%\%MONTH_FOLDER%

REM フォルダ作成
echo [INFO] フォルダ構成を作成します...

if not exist "%BASE_PATH%" (
    mkdir "%BASE_PATH%"
    echo [INFO] 作成: %BASE_PATH%
)

if not exist "%HALF_PATH%" (
    mkdir "%HALF_PATH%"
    echo [INFO] 作成: %HALF_PATH%
)

if not exist "%MONTH_PATH%" (
    mkdir "%MONTH_PATH%"
    echo [INFO] 作成: %MONTH_PATH%
)

REM ========================================
REM 帳票種別フォルダ作成（14種類）
REM ========================================

REM 基本フォルダ
set FOLDER_01=%MONTH_PATH%\%FOLDER_RECEIPT%
set FOLDER_02=%MONTH_PATH%\%FOLDER_CLAIM_STATUS%
set FOLDER_03=%MONTH_PATH%\%FOLDER_TRANSFER_DETAIL%
set FOLDER_04=%MONTH_PATH%\%FOLDER_ADJUSTMENT_NOTICE%
set FOLDER_05=%MONTH_PATH%\%FOLDER_RETURN_DETAIL%
set FOLDER_06=%MONTH_PATH%\%FOLDER_MATCHING_CHECK%
set FOLDER_07=%MONTH_PATH%\%FOLDER_QUALIFICATION_CHECK%
set FOLDER_08=%MONTH_PATH%\%FOLDER_TRANSFER_NOTICE%
set FOLDER_09=%MONTH_PATH%\%FOLDER_PAYMENT_DECISION%
set FOLDER_10=%MONTH_PATH%\%FOLDER_ERROR_ADJUSTMENT%
set FOLDER_11=%MONTH_PATH%\%FOLDER_PAYMENT_RECORD%
set FOLDER_12=%MONTH_PATH%\%FOLDER_CERTIFICATE_RECEIPT%
set FOLDER_13=%MONTH_PATH%\%FOLDER_ROUSAI%
set FOLDER_99=%MONTH_PATH%\%FOLDER_OTHER%

for %%F in ("%FOLDER_01%" "%FOLDER_02%" "%FOLDER_03%" "%FOLDER_04%" "%FOLDER_05%" "%FOLDER_06%" "%FOLDER_07%" "%FOLDER_08%" "%FOLDER_09%" "%FOLDER_10%" "%FOLDER_11%" "%FOLDER_12%" "%FOLDER_13%" "%FOLDER_99%") do (
    if not exist %%F (
        mkdir %%F
        echo [INFO] 作成: %%F
    )
)

echo [INFO] フォルダ作成完了（14種類）

REM 環境変数をエクスポート（他のスクリプトから参照可能にする）
endlocal & (
    set "MONTH_PATH=%MONTH_PATH%"
    set "DEST_RECEIPT=%FOLDER_01%"
    set "DEST_CLAIM_STATUS=%FOLDER_02%"
    set "DEST_TRANSFER_DETAIL=%FOLDER_03%"
    set "DEST_ADJUSTMENT_NOTICE=%FOLDER_04%"
    set "DEST_RETURN_DETAIL=%FOLDER_05%"
    set "DEST_MATCHING_CHECK=%FOLDER_06%"
    set "DEST_QUALIFICATION_CHECK=%FOLDER_07%"
    set "DEST_TRANSFER_NOTICE=%FOLDER_08%"
    set "DEST_PAYMENT_DECISION=%FOLDER_09%"
    set "DEST_ERROR_ADJUSTMENT=%FOLDER_10%"
    set "DEST_PAYMENT_RECORD=%FOLDER_11%"
    set "DEST_CERTIFICATE_RECEIPT=%FOLDER_12%"
    set "DEST_ROUSAI=%FOLDER_13%"
    set "DEST_OTHER=%FOLDER_99%"
)

exit /b 0
