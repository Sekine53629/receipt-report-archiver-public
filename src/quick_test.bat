@echo off
setlocal enabledelayedexpansion

REM ========================================
REM Quick Connection Test v1.0
REM Network Storage Connection Test
REM ========================================

echo.
echo ========================================
echo   Network Storage Connection Test
echo ========================================
echo.

REM Settings (from config.json)
set SERVER_IP=192.168.1.100
set SERVER_VOLUME=vol
set "SERVER_SHARE=\\%SERVER_IP%\%SERVER_VOLUME%"

echo [Settings]
echo   Server IP: %SERVER_IP%
echo   Volume:    %SERVER_VOLUME%
echo   Share:     %SERVER_SHARE%
echo.

REM ========================================
REM Test 1: Ping Test
REM ========================================
echo ----------------------------------------
echo Test 1: Ping Connection Test
echo ----------------------------------------

echo Running ping %SERVER_IP%...
ping -n 4 %SERVER_IP%
echo.

if errorlevel 1 (
    echo [Result] FAIL - Cannot reach server
    echo.
    echo Possible causes:
    echo   - VPN not connected
    echo   - Network not connected
    echo   - Server is down
    set PING_RESULT=FAIL
) else (
    echo [Result] PASS - Server is reachable
    set PING_RESULT=PASS
)
echo.

REM ========================================
REM Test 2: SMB Connection Test
REM ========================================
echo ----------------------------------------
echo Test 2: SMB Share Connection Test
echo ----------------------------------------

if "%PING_RESULT%"=="FAIL" (
    echo [SKIP] Ping failed, skipping SMB test
    set SMB_RESULT=SKIP
    goto :SUMMARY
)

echo Running net use %SERVER_SHARE%...
echo.

REM Disconnect existing connection
net use "%SERVER_SHARE%" /delete /yes >nul 2>&1

REM Connection test
net use "%SERVER_SHARE%" 2>&1

if errorlevel 1 (
    echo.
    echo [Result] FAIL - Cannot connect to share
    echo.
    echo Possible causes:
    echo   - Credentials required
    echo   - No access permission
    echo   - Wrong share path
    set SMB_RESULT=FAIL
) else (
    echo.
    echo [Result] PASS - Connected to share
    set SMB_RESULT=PASS

    REM Show folder contents
    echo.
    echo ----------------------------------------
    echo Folder Contents
    echo ----------------------------------------
    dir "%SERVER_SHARE%" 2>&1
)
echo.

:SUMMARY
REM ========================================
REM Summary
REM ========================================
echo ========================================
echo   Test Results Summary
echo ========================================
echo.
echo   1. Ping:     %PING_RESULT%
echo   2. SMB:      %SMB_RESULT%
echo.

if "%PING_RESULT%"=="PASS" (
    if "%SMB_RESULT%"=="PASS" (
        echo [SUCCESS] All tests passed
    ) else (
        echo [PARTIAL] Ping OK, SMB needs check
    )
) else (
    echo [FAIL] Cannot reach server - Check VPN connection
)
echo.
echo ========================================

pause
exit /b 0
