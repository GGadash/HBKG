@echo off
title Compiling HBKG Native Windows Desktop App
echo ======================================================================
echo  Compiling HBKG Release Executable (hbkg.exe)...
echo ======================================================================
echo.
C:\flutter\bin\flutter.bat build windows --release
if %errorlevel% neq 0 (
    echo.
    echo [BUILD ERROR] If symlink error occurs, please toggle Developer Mode ON in Windows Settings.
) else (
    echo.
    echo ======================================================================
    echo  [SUCCESS] Native Windows executable compiled successfully!
    echo  Binary location: build\windows\x64\runner\Release\hbkg.exe
    echo ======================================================================
)
echo.
pause
