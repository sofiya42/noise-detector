@echo off
cd /d "%~dp0"
echo Starting server... (log: serve-log.txt)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0serve.ps1"
echo.
echo Server stopped. Exit code: %errorlevel%
echo Send the text above (or serve-log.txt) to Claude.
pause
