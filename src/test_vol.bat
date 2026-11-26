@echo off
chcp 65001 >nul
echo Testing store folder access...
dir "\\192.168.1.100\vol\20_事業部名\10_部門名\01_課名\0000001_サンプル店" 2>&1
echo.
echo Exit code: %ERRORLEVEL%
pause
