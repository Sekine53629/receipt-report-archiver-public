@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

REM ========================================
REM ファイル種別判定モジュール v1.0
REM PDF/CSV/ZIP対応版
REM ========================================

REM JSON設定ファイル読み込み（親スクリプトから引き継ぎ）
if "%SOURCE_FOLDER%"=="" (
    echo [ERROR] 設定が読み込まれていません
    exit /b 1
)

echo [INFO] ファイル検出を開始します...
echo [INFO] 検索フォルダ: %SOURCE_FOLDER%

REM ソースフォルダの存在確認
if not exist "%SOURCE_FOLDER%" (
    echo [ERROR] ソースフォルダが見つかりません: %SOURCE_FOLDER%
    exit /b 1
)

REM 一時ファイルリスト作成
set TEMP_LIST=%TEMP%\receipt_file_list.txt
if exist "%TEMP_LIST%" del "%TEMP_LIST%"

REM ファイル検出（PDF, CSV, ZIPファイル）
echo [INFO] 対象ファイルを検索中...

set FILE_COUNT=0

REM PDFファイル検出
for %%F in ("%SOURCE_FOLDER%\*.pdf" "%SOURCE_FOLDER%\*.PDF") do (
    if exist "%%F" (
        set FILE_NAME=%%~nxF
        set FILE_PATH=%%F

        REM ファイル種別判定
        call :DetectFileType "!FILE_NAME!" FILE_TYPE

        echo !FILE_PATH!^|!FILE_TYPE! >> "%TEMP_LIST%"
        set /a FILE_COUNT+=1

        if "%DEBUG_MODE%"=="true" (
            echo [DEBUG] PDF: !FILE_NAME! → 種別: !FILE_TYPE!
        )
    )
)

REM CSVファイル検出
for %%F in ("%SOURCE_FOLDER%\*.csv" "%SOURCE_FOLDER%\*.CSV") do (
    if exist "%%F" (
        set FILE_NAME=%%~nxF
        set FILE_PATH=%%F

        REM ファイル種別判定
        call :DetectFileType "!FILE_NAME!" FILE_TYPE

        echo !FILE_PATH!^|!FILE_TYPE! >> "%TEMP_LIST%"
        set /a FILE_COUNT+=1

        if "%DEBUG_MODE%"=="true" (
            echo [DEBUG] CSV: !FILE_NAME! → 種別: !FILE_TYPE!
        )
    )
)

REM ZIPファイル検出
for %%F in ("%SOURCE_FOLDER%\*.zip" "%SOURCE_FOLDER%\*.ZIP") do (
    if exist "%%F" (
        set FILE_NAME=%%~nxF
        set FILE_PATH=%%F

        REM ファイル種別判定
        call :DetectFileType "!FILE_NAME!" FILE_TYPE

        echo !FILE_PATH!^|!FILE_TYPE! >> "%TEMP_LIST%"
        set /a FILE_COUNT+=1

        if "%DEBUG_MODE%"=="true" (
            echo [DEBUG] ZIP: !FILE_NAME! → 種別: !FILE_TYPE!
        )
    )
)

echo [INFO] ファイル検出完了: %FILE_COUNT% 件
exit /b 0

REM ========================================
REM サブルーチン: ファイル種別判定
REM ========================================
:DetectFileType
setlocal
set INPUT_NAME=%~1

REM デフォルトは「その他」
set RESULT=Other

REM ファイル名を小文字化して判定用に準備
set LOWER_NAME=%INPUT_NAME%

REM === 1. CSVファイルID判定（優先度最高・23種類対応） ===

REM fixf: 請求確定状況
echo %LOWER_NAME% | findstr /i "fixf" >nul
if %errorlevel%==0 (
    set RESULT=fixf
    goto :DetectEnd
)

REM pjry: 送信データ集計表
echo %LOWER_NAME% | findstr /i "pjry" >nul
if %errorlevel%==0 (
    set RESULT=pjry
    goto :DetectEnd
)

REM fmei: 振込額明細
echo %LOWER_NAME% | findstr /i "fmei" >nul
if %errorlevel%==0 (
    set RESULT=fmei
    goto :DetectEnd
)

REM fggk: 振込額合計
echo %LOWER_NAME% | findstr /i "fggk" >nul
if %errorlevel%==0 (
    set RESULT=fggk
    goto :DetectEnd
)

REM zogn: 増減点連絡書
echo %LOWER_NAME% | findstr /i "zogn" >nul
if %errorlevel%==0 (
    set RESULT=zogn
    goto :DetectEnd
)

REM henr: 返戻内訳書
echo %LOWER_NAME% | findstr /i "henr" >nul
if %errorlevel%==0 (
    set RESULT=henr
    goto :DetectEnd
)

REM tttr: 突合点検調整額連絡票
echo %LOWER_NAME% | findstr /i "tttr" >nul
if %errorlevel%==0 (
    set RESULT=tttr
    goto :DetectEnd
)

REM shst: 突合点検調整額通知票
echo %LOWER_NAME% | findstr /i "shst" >nul
if %errorlevel%==0 (
    set RESULT=shst
    goto :DetectEnd
)

REM skkg: 資格確認結果連絡書（原審査）
echo %LOWER_NAME% | findstr /i "skkg" >nul
if %errorlevel%==0 (
    set RESULT=skkg
    goto :DetectEnd
)

REM skks: 資格確認結果連絡書（再審査）
echo %LOWER_NAME% | findstr /i "skks" >nul
if %errorlevel%==0 (
    set RESULT=skks
    goto :DetectEnd
)

REM edbn: 枝番特定結果
echo %LOWER_NAME% | findstr /i "edbn" >nul
if %errorlevel%==0 (
    set RESULT=edbn
    goto :DetectEnd
)

REM tgft: 当座口振込通知書
echo %LOWER_NAME% | findstr /i "tgft" >nul
if %errorlevel%==0 (
    set RESULT=tgft
    goto :DetectEnd
)

REM hasp: 受付・事務点検ASP結果リスト
echo %LOWER_NAME% | findstr /i "hasp" >nul
if %errorlevel%==0 (
    set RESULT=hasp
    goto :DetectEnd
)

REM uasp: 受付処理結果リスト
echo %LOWER_NAME% | findstr /i "uasp" >nul
if %errorlevel%==0 (
    set RESULT=uasp
    goto :DetectEnd
)

REM hjry: オンライン受領書
echo %LOWER_NAME% | findstr /i "hjry" >nul
if %errorlevel%==0 (
    set RESULT=hjry
    goto :DetectEnd
)

REM kasp: オンライン確認試験結果リスト
echo %LOWER_NAME% | findstr /i "kasp" >nul
if %errorlevel%==0 (
    set RESULT=kasp
    goto :DetectEnd
)

REM sakr: 再審査結果連絡書
echo %LOWER_NAME% | findstr /i "sakr" >nul
if %errorlevel%==0 (
    set RESULT=sakr
    goto :DetectEnd
)

REM sast: 再審査等支払調整額通知票
echo %LOWER_NAME% | findstr /i "sast" >nul
if %errorlevel%==0 (
    set RESULT=sast
    goto :DetectEnd
)

REM hsst: 支払調書
echo %LOWER_NAME% | findstr /i "hsst" >nul
if %errorlevel%==0 (
    set RESULT=hsst
    goto :DetectEnd
)

REM dskr: 電子証明書領収書
echo %LOWER_NAME% | findstr /i "dskr" >nul
if %errorlevel%==0 (
    set RESULT=dskr
    goto :DetectEnd
)

REM chng: レセプト訂正内容確認
echo %LOWER_NAME% | findstr /i "chng" >nul
if %errorlevel%==0 (
    set RESULT=chng
    goto :DetectEnd
)

REM uket: 受付エラー連絡票
echo %LOWER_NAME% | findstr /i "uket" >nul
if %errorlevel%==0 (
    set RESULT=uket
    goto :DetectEnd
)

REM rrbs: 連絡文書
echo %LOWER_NAME% | findstr /i "rrbs" >nul
if %errorlevel%==0 (
    set RESULT=rrbs
    goto :DetectEnd
)

REM === 2. PDFプレフィックス判定 ===

REM 03_: 振込通知書
echo %INPUT_NAME% | findstr /b "03_" >nul
if %errorlevel%==0 (
    set RESULT=tgft
    goto :DetectEnd
)

REM 04_: 電子証明書領収書
echo %INPUT_NAME% | findstr /b "04_" >nul
if %errorlevel%==0 (
    set RESULT=dskr
    goto :DetectEnd
)

REM 05_: 支払調書
echo %INPUT_NAME% | findstr /b "05_" >nul
if %errorlevel%==0 (
    set RESULT=hsst
    goto :DetectEnd
)

REM === 3. キーワードマッチング（日本語） ===

REM 労災関連（優先度高）
echo %INPUT_NAME% | findstr /i "労災 労働者災害 アフターケア" >nul
if %errorlevel%==0 (
    set RESULT=rousai
    goto :DetectEnd
)

REM 送信データ集計
echo %INPUT_NAME% | findstr /i "送信データ集計" >nul
if %errorlevel%==0 (
    set RESULT=pjry
    goto :DetectEnd
)

REM ASP結果
echo %INPUT_NAME% | findstr /i "ASP結果 事務点検" >nul
if %errorlevel%==0 (
    set RESULT=hasp
    goto :DetectEnd
)

REM 受付処理結果
echo %INPUT_NAME% | findstr /i "受付処理結果" >nul
if %errorlevel%==0 (
    set RESULT=uasp
    goto :DetectEnd
)

REM オンライン受領
echo %INPUT_NAME% | findstr /i "オンライン受領" >nul
if %errorlevel%==0 (
    set RESULT=hjry
    goto :DetectEnd
)

REM オンライン確認試験
echo %INPUT_NAME% | findstr /i "オンライン確認試験" >nul
if %errorlevel%==0 (
    set RESULT=kasp
    goto :DetectEnd
)

REM 振込額合計
echo %INPUT_NAME% | findstr /i "振込額合計" >nul
if %errorlevel%==0 (
    set RESULT=fggk
    goto :DetectEnd
)

REM 振込額明細
echo %INPUT_NAME% | findstr /i "振込額明細" >nul
if %errorlevel%==0 (
    set RESULT=fmei
    goto :DetectEnd
)

REM 当座口振込
echo %INPUT_NAME% | findstr /i "振込通知 当座口振込" >nul
if %errorlevel%==0 (
    set RESULT=tgft
    goto :DetectEnd
)

REM 増減点
echo %INPUT_NAME% | findstr /i "増減点" >nul
if %errorlevel%==0 (
    set RESULT=zogn
    goto :DetectEnd
)

REM 返戻内訳
echo %INPUT_NAME% | findstr /i "返戻内訳" >nul
if %errorlevel%==0 (
    set RESULT=henr
    goto :DetectEnd
)

REM 突合点検調整額連絡
echo %INPUT_NAME% | findstr /i "突合点検調整額連絡" >nul
if %errorlevel%==0 (
    set RESULT=tttr
    goto :DetectEnd
)

REM 突合点検調整額通知
echo %INPUT_NAME% | findstr /i "突合点検調整額通知" >nul
if %errorlevel%==0 (
    set RESULT=shst
    goto :DetectEnd
)

REM 突合点検（その他）
echo %INPUT_NAME% | findstr /i "突合点検 突合" >nul
if %errorlevel%==0 (
    set RESULT=tttr
    goto :DetectEnd
)

REM 資格確認結果連絡書
echo %INPUT_NAME% | findstr /i "資格確認結果連絡書" >nul
if %errorlevel%==0 (
    set RESULT=skkg
    goto :DetectEnd
)

REM 資格確認結果再審
echo %INPUT_NAME% | findstr /i "資格確認結果再審" >nul
if %errorlevel%==0 (
    set RESULT=skks
    goto :DetectEnd
)

REM 枝番特定
echo %INPUT_NAME% | findstr /i "枝番特定" >nul
if %errorlevel%==0 (
    set RESULT=edbn
    goto :DetectEnd
)

REM 資格確認（その他）
echo %INPUT_NAME% | findstr /i "資格確認" >nul
if %errorlevel%==0 (
    set RESULT=skkg
    goto :DetectEnd
)

REM 訂正内容確認
echo %INPUT_NAME% | findstr /i "訂正内容確認" >nul
if %errorlevel%==0 (
    set RESULT=chng
    goto :DetectEnd
)

REM 再審査結果原審
echo %INPUT_NAME% | findstr /i "再審査結果原審" >nul
if %errorlevel%==0 (
    set RESULT=sakr
    goto :DetectEnd
)

REM 再審査等支払調整
echo %INPUT_NAME% | findstr /i "再審査等支払調整" >nul
if %errorlevel%==0 (
    set RESULT=sast
    goto :DetectEnd
)

REM 過誤・再審査関連
echo %INPUT_NAME% | findstr /i "過誤 再審査 支払調整" >nul
if %errorlevel%==0 (
    set RESULT=sakr
    goto :DetectEnd
)

REM 支払調書
echo %INPUT_NAME% | findstr /i "支払調書" >nul
if %errorlevel%==0 (
    set RESULT=hsst
    goto :DetectEnd
)

REM 電子証明書
echo %INPUT_NAME% | findstr /i "電子証明書" >nul
if %errorlevel%==0 (
    set RESULT=dskr
    goto :DetectEnd
)

REM 受付エラー
echo %INPUT_NAME% | findstr /i "受付エラー" >nul
if %errorlevel%==0 (
    set RESULT=uket
    goto :DetectEnd
)

REM 連絡文書
echo %INPUT_NAME% | findstr /i "連絡文書" >nul
if %errorlevel%==0 (
    set RESULT=rrbs
    goto :DetectEnd
)

REM 請求確定
echo %INPUT_NAME% | findstr /i "請求確定" >nul
if %errorlevel%==0 (
    set RESULT=fixf
    goto :DetectEnd
)

REM レセプト（最後に判定：他の種別に該当しない場合）
echo %INPUT_NAME% | findstr /i "レセプト" >nul
if %errorlevel%==0 (
    set RESULT=receipt
    goto :DetectEnd
)

:DetectEnd
endlocal & set "%~2=%RESULT%"
exit /b 0
