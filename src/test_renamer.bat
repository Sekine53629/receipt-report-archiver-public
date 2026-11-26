@echo off
REM Test file renamer with sample filenames
powershell -ExecutionPolicy Bypass -File "%~dp0file_renamer3.ps1" -TestMode
pause
