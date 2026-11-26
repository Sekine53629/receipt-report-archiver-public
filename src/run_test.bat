@echo off
REM Run PowerShell test script
powershell -ExecutionPolicy Bypass -File "%~dp0test_all.ps1"
