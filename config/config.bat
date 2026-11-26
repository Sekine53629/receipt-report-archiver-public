@echo off
REM ========================================
REM Receipt Report Archiver - 設定ファイル
REM ========================================

REM ネットワークサーバー設定
set SERVER_IP=xxx.xxx.1.1
set SERVER_SHARE=\\%SERVER_IP%\shared

REM 店舗情報（実行時に要変更）
set STORE_CODE=0001
set STORE_NAME=サンプル店
set STORE_FOLDER=%STORE_CODE%_%STORE_NAME%

REM ソースフォルダ（帳票の元の保存場所）
set SOURCE_FOLDER=C:\ReceiptReports

REM 帳票種別（ファイル名パターンマッチング用）
set PATTERN_RECEIPT=*レセプト*.pdf
set PATTERN_RETURN=*返戻*.pdf
set PATTERN_DETAIL=*調剤報酬*.pdf
set PATTERN_SUMMARY=*集計*.pdf

REM ログ設定
set LOG_FOLDER=%~dp0..\logs
set LOG_FILE=%LOG_FOLDER%\archive_%date:~0,4%%date:~5,2%%date:~8,2%.log

REM デバッグモード（1=有効, 0=無効）
set DEBUG_MODE=1

REM ========================================
REM 以下は変更不要
REM ========================================

REM 半期判定用の月（4月開始の会計年度）
REM 4-9月=上期(H1), 10-3月=下期(H2)

exit /b 0
