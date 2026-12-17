@echo off
rem Double-click to set up the database and start the web app on Windows.
rem Run "start.bat -NoRebuild" to keep the current database.
setlocal
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\setup_windows.ps1" %*
if errorlevel 1 (
    echo.
    echo Setup stopped. Read the message above.
    pause
    exit /b 1
)
endlocal
