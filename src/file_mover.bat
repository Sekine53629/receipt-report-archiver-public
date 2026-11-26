@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

REM ========================================
REM ファイル移動処理モジュール v1.0
REM PDF/CSV/ZIP対応・14種別版
REM ========================================

REM JSON設定ファイル読み込み（親スクリプトから引き継ぎ）
REM フォルダパス取得（folder_manager.bat から引き継ぎ）
if "%MONTH_PATH%"=="" (
    echo [ERROR] フォルダパスが設定されていません
    echo [INFO] folder_manager.bat を先に実行してください
    exit /b 1
)

echo [INFO] ファイル移動を開始します...

REM 一時ファイルリスト読み込み
set TEMP_LIST=%TEMP%\receipt_file_list.txt
if not exist "%TEMP_LIST%" (
    echo [ERROR] ファイルリストが見つかりません
    exit /b 1
)

set MOVE_COUNT=0
set ERROR_COUNT=0

REM ファイル移動処理
for /f "usebackq tokens=1,2 delims=|" %%A in ("%TEMP_LIST%") do (
    set SOURCE_PATH=%%A
    set FILE_TYPE=%%B

    REM 移動先フォルダ決定
    call :GetDestinationFolder "!FILE_TYPE!" DEST_FOLDER

    if "!DEST_FOLDER!"=="Unknown" (
        echo [WARN] 種別不明のため移動をスキップ: %%~nxA
        echo [WARN] 種別不明: %%~nxA >> "%LOG_FILE%"
        set /a ERROR_COUNT+=1
    ) else (
        REM ファイル移動
        echo [INFO] 移動中: %%~nxA → !DEST_FOLDER!

        copy "!SOURCE_PATH!" "!DEST_FOLDER!\" >nul 2>&1
        if !errorlevel!==0 (
            echo [OK] 移動完了: %%~nxA >> "%LOG_FILE%"
            set /a MOVE_COUNT+=1

            REM 元ファイル削除（JSON設定に応じて）
            if "%DELETE_SOURCE%"=="true" (
                del "!SOURCE_PATH!"
                echo [INFO] 元ファイルを削除しました: %%~nxA
            )
        ) else (
            echo [ERROR] 移動失敗: %%~nxA
            echo [ERROR] 移動失敗: %%~nxA >> "%LOG_FILE%"
            set /a ERROR_COUNT+=1
        )
    )
)

echo.
echo [INFO] 移動完了: %MOVE_COUNT% 件
echo [INFO] エラー: %ERROR_COUNT% 件

REM 一時ファイル削除
del "%TEMP_LIST%"

exit /b 0

REM ========================================
REM サブルーチン: 移動先フォルダ取得
REM 14種別対応版
REM ========================================
:GetDestinationFolder
setlocal
set TYPE=%~1
set RESULT=Unknown

REM === 1. レセプト ===
if "%TYPE%"=="Receipt" set RESULT=%DEST_RECEIPT%

REM === 2. 請求確定状況（CSV: fixf） ===
if "%TYPE%"=="ClaimStatus" set RESULT=%DEST_CLAIM_STATUS%

REM === 3. 振込額明細（CSV: fmei） ===
if "%TYPE%"=="TransferDetail" set RESULT=%DEST_TRANSFER_DETAIL%

REM === 4. 増減点連絡書（CSV: zogn） ===
if "%TYPE%"=="AdjustmentNotice" set RESULT=%DEST_ADJUSTMENT_NOTICE%

REM === 5. 返戻内訳書（CSV: henr） ===
if "%TYPE%"=="ReturnDetail" set RESULT=%DEST_RETURN_DETAIL%

REM === 6. 突合点検結果（CSV: togo） ===
if "%TYPE%"=="MatchingCheck" set RESULT=%DEST_MATCHING_CHECK%

REM === 7. 資格確認結果（CSV: sikk） ===
if "%TYPE%"=="QualificationCheck" set RESULT=%DEST_QUALIFICATION_CHECK%

REM === 8. 振込通知書（PDF: 03_） ===
if "%TYPE%"=="TransferNotice" set RESULT=%DEST_TRANSFER_NOTICE%

REM === 9. 支払額決定通知書（国保） ===
if "%TYPE%"=="PaymentDecision" set RESULT=%DEST_PAYMENT_DECISION%

REM === 10. 過誤再審査 ===
if "%TYPE%"=="ErrorAdjustment" set RESULT=%DEST_ERROR_ADJUSTMENT%

REM === 11. 支払調書（PDF: 05_） ===
if "%TYPE%"=="PaymentRecord" set RESULT=%DEST_PAYMENT_RECORD%

REM === 12. 電子証明書領収書（PDF: 04_） ===
if "%TYPE%"=="CertificateReceipt" set RESULT=%DEST_CERTIFICATE_RECEIPT%

REM === 13. 労災関連 ===
if "%TYPE%"=="Rousai" set RESULT=%DEST_ROUSAI%

REM === 99. その他（分類不能） ===
if "%TYPE%"=="Other" set RESULT=%DEST_OTHER%

endlocal & set "%~2=%RESULT%"
exit /b 0
