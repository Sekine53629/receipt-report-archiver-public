@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

REM ========================================
REM Local Test Script v1.0
REM - Extract processing month from filename
REM - Convert Japanese era (GYYMM) to Western
REM - Calculate treatment month (processing - 1)
REM ========================================

echo ========================================
echo Receipt Report Archiver - Local Test
echo ========================================
echo.

REM Test configuration
set "SOURCE_FOLDER=%USERPROFILE%\Documents\receipt_archive_test\input"
set "LOCAL_ARCHIVE=%USERPROFILE%\Documents\receipt_archive_test\output"
set "STORE_FOLDER=00001_TestStore"

echo [CONFIG] Source: %SOURCE_FOLDER%
echo [CONFIG] Output: %LOCAL_ARCHIVE%
echo [CONFIG] Store: %STORE_FOLDER%
echo.

set "BASE_PATH=%LOCAL_ARCHIVE%\%STORE_FOLDER%"

REM ========================================
REM Step 1: Process files
REM ========================================
echo [STEP 1] Processing files...
echo.

set /a TOTAL=0
set /a SUCCESS=0

for %%F in ("%SOURCE_FOLDER%\*.*") do (
    set "FNAME=%%~nF"
    set "FPATH=%%F"
    set "FEXT=%%~xF"
    set "FULLNAME=%%~nxF"

    REM Skip non-target extensions
    set "VALID=0"
    if /i "!FEXT!"==".pdf" set "VALID=1"
    if /i "!FEXT!"==".csv" set "VALID=1"
    if /i "!FEXT!"==".zip" set "VALID=1"

    if "!VALID!"=="1" (
        set /a TOTAL+=1
        set "TYPE=Other"
        set "PROC_YEAR="
        set "PROC_MONTH="

        REM ========================================
        REM Detect file type and extract processing month
        REM ========================================

        REM === FIXF: RTfixf + 11 chars + YYYYMMDD... ===
        echo !FNAME! | findstr /i "^RTfixf" >nul
        if !errorlevel!==0 (
            set "TYPE=ClaimStatus"
            REM Position: RTfixf(6) + a(1) + bb(2) + c(1) + ddddddd(7) = 17, then YYYY(4)MM(2)
            set "PROC_YEAR=!FNAME:~17,4!"
            set "PROC_MONTH=!FNAME:~21,2!"
        )

        REM === FMEI: RTfmei + 11 chars + GYYMM ===
        echo !FNAME! | findstr /i "^RTfmei" >nul
        if !errorlevel!==0 (
            set "TYPE=TransferDetail"
            REM Position: RTfmei(6) + a(1) + bb(2) + c(1) + ddddddd(7) = 17, then GYYMM(5)
            set "WAREKI=!FNAME:~17,5!"
            call :ConvertWareki "!WAREKI!" PROC_YEAR PROC_MONTH
        )

        REM === HENR: RThenr + 11 chars + GYYMM ===
        echo !FNAME! | findstr /i "^RThenr" >nul
        if !errorlevel!==0 (
            set "TYPE=ReturnDetail"
            set "WAREKI=!FNAME:~17,5!"
            call :ConvertWareki "!WAREKI!" PROC_YEAR PROC_MONTH
        )

        REM === ZOGN: RTzogn + 11 chars + GYYMM ===
        echo !FNAME! | findstr /i "^RTzogn" >nul
        if !errorlevel!==0 (
            set "TYPE=AdjustmentNotice"
            set "WAREKI=!FNAME:~17,5!"
            call :ConvertWareki "!WAREKI!" PROC_YEAR PROC_MONTH
        )

        REM === TOGO/SIKK (if exists) ===
        echo !FNAME! | findstr /i "togo" >nul
        if !errorlevel!==0 (
            set "TYPE=MatchingCheck"
        )
        echo !FNAME! | findstr /i "sikk" >nul
        if !errorlevel!==0 (
            set "TYPE=QualificationCheck"
        )

        REM === PDF Prefix Detection ===
        if "!TYPE!"=="Other" (
            set "PFX=!FULLNAME:~0,3!"
            if "!PFX!"=="03_" set "TYPE=TransferNotice"
            if "!PFX!"=="04_" set "TYPE=CertificateReceipt"
            if "!PFX!"=="05_" set "TYPE=PaymentRecord"
        )

        REM === Japanese Keyword Detection ===
        if "!TYPE!"=="Other" (
            echo !FNAME! | findstr "レセプト" >nul && set "TYPE=Receipt"
            echo !FNAME! | findstr "返戻" >nul && set "TYPE=ReturnDetail"
            echo !FNAME! | findstr "振込通知" >nul && set "TYPE=TransferNotice"
            echo !FNAME! | findstr "支払調書" >nul && set "TYPE=PaymentRecord"
            echo !FNAME! | findstr "電子証明書" >nul && set "TYPE=CertificateReceipt"
            echo !FNAME! | findstr "労災" >nul && set "TYPE=Rousai"
        )

        REM ========================================
        REM Calculate treatment month (processing - 1)
        REM ========================================
        set "MONTH_FOLDER="
        if defined PROC_YEAR if defined PROC_MONTH (
            call :CalcPrevMonth !PROC_YEAR! !PROC_MONTH! TREAT_YEAR TREAT_MONTH
            set "MONTH_FOLDER=!TREAT_YEAR!!TREAT_MONTH!"
        )
        REM If no date extracted, use current date (Japanese format: YYYY/MM/DD)
        if "!MONTH_FOLDER!"=="" (
            for /f "tokens=1-3 delims=/" %%a in ('echo %date%') do (
                set "MONTH_FOLDER=%%a%%b"
            )
        )
        REM Fallback if still empty
        if "!MONTH_FOLDER!"=="" set "MONTH_FOLDER=unknown"

        REM ========================================
        REM Create destination folder and copy
        REM ========================================
        set "MONTH_PATH=!BASE_PATH!\!MONTH_FOLDER!"
        if not exist "!MONTH_PATH!" mkdir "!MONTH_PATH!"

        REM Get folder name for type
        call :GetFolderName "!TYPE!" FOLDER_NAME

        set "DEST=!MONTH_PATH!\!FOLDER_NAME!"
        if not exist "!DEST!" mkdir "!DEST!"

        REM Copy file
        copy "!FPATH!" "!DEST!\" >nul 2>&1
        if !errorlevel!==0 (
            echo [OK] !FULLNAME!
            echo      Type: !TYPE!
            if defined PROC_YEAR echo      Proc: !PROC_YEAR!/!PROC_MONTH! -^> Treat: !TREAT_YEAR!/!TREAT_MONTH!
            echo      Dest: !FOLDER_NAME!
            set /a SUCCESS+=1
        ) else (
            echo [ERROR] !FULLNAME!
        )
        echo.
    )
)

echo ========================================
echo Result
echo ========================================
echo Total: %TOTAL%
echo Success: %SUCCESS%
echo Output: %BASE_PATH%
echo.

pause
explorer "%BASE_PATH%"
exit /b 0

REM ========================================
REM Subroutine: Convert Japanese Era (GYYMM) to Western
REM Input: %1=GYYMM (e.g., 50612 = Reiwa 6, Dec)
REM Output: %2=Year, %3=Month
REM ========================================
:ConvertWareki
setlocal
set "W=%~1"
set "ERA=!W:~0,1!"
set "YY=!W:~1,2!"
set "MM=!W:~3,2!"

REM Remove leading zero for calculation
set /a YY_NUM=1!YY! - 100
set /a MM_NUM=1!MM! - 100

REM Convert era to Western year
REM 3=Showa(+1925), 4=Heisei(+1988), 5=Reiwa(+2018)
if "!ERA!"=="3" set /a YEAR=!YY_NUM! + 1925
if "!ERA!"=="4" set /a YEAR=!YY_NUM! + 1988
if "!ERA!"=="5" set /a YEAR=!YY_NUM! + 2018

REM Format month with leading zero
if !MM_NUM! LSS 10 (set "MONTH=0!MM_NUM!") else (set "MONTH=!MM_NUM!")

endlocal & set "%~2=%YEAR%" & set "%~3=%MONTH%"
exit /b 0

REM ========================================
REM Subroutine: Calculate previous month
REM Input: %1=Year, %2=Month
REM Output: %3=PrevYear, %4=PrevMonth
REM ========================================
:CalcPrevMonth
setlocal
set /a Y=%~1
set /a M=1%~2 - 100

set /a M=!M! - 1
if !M!==0 (
    set /a M=12
    set /a Y=!Y! - 1
)

if !M! LSS 10 (set "M=0!M!") else (set "M=!M!")

endlocal & set "%~3=%Y%" & set "%~4=%M%"
exit /b 0

REM ========================================
REM Subroutine: Get folder name for type
REM ========================================
:GetFolderName
setlocal
set "T=%~1"
set "F=99_Other"

if "%T%"=="Receipt" set "F=01_Receipt"
if "%T%"=="ClaimStatus" set "F=02_ClaimStatus"
if "%T%"=="TransferDetail" set "F=03_TransferDetail"
if "%T%"=="AdjustmentNotice" set "F=04_AdjustmentNotice"
if "%T%"=="ReturnDetail" set "F=05_ReturnDetail"
if "%T%"=="MatchingCheck" set "F=06_MatchingCheck"
if "%T%"=="QualificationCheck" set "F=07_QualificationCheck"
if "%T%"=="TransferNotice" set "F=08_TransferNotice"
if "%T%"=="PaymentDecision" set "F=09_PaymentDecision"
if "%T%"=="ErrorAdjustment" set "F=10_ErrorAdjustment"
if "%T%"=="PaymentRecord" set "F=11_PaymentRecord"
if "%T%"=="CertificateReceipt" set "F=12_CertificateReceipt"
if "%T%"=="Rousai" set "F=13_Rousai"

endlocal & set "%~2=%F%"
exit /b 0
