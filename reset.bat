@echo off
rem Double-click to reset the database to the sample data on Windows.
rem It drops se2230_course_management and runs sql\01 to sql\07 again;
rem everything added in the app is lost. It does not start the app
rem (use start.bat for that).
setlocal
cd /d "%~dp0"
echo This drops the database se2230_course_management and rebuilds it
echo from sql\01 to sql\07 with the sample data. Data added in the app is lost.
echo.
choice /C YN /M "Reset the database"
if errorlevel 2 (
    echo Cancelled. Nothing was changed.
    pause
    exit /b 0
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\setup_windows.ps1" -ResetOnly
if errorlevel 1 (
    echo.
    echo Reset stopped. Read the message above.
    pause
    exit /b 1
)
echo.
echo Done. Start the app with start.bat -NoRebuild, or double-click start.bat.
pause
endlocal
