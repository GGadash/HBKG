@echo off
title Visual Studio 2022 C++ Workload Installer for HBKG
echo ======================================================================
echo  Installing "Desktop development with C++" for Visual Studio 2022
echo  Components: MSVC C++ Compiler, Windows SDK, CMake
echo ======================================================================
echo.
echo Launching Visual Studio Installer with C++ workload...
"C:\Program Files (x86)\Microsoft Visual Studio\Installer\vs_installer.exe" modify --installPath "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools" --add Microsoft.VisualStudio.Workload.NativeDesktop --includeRecommended
if %errorlevel% neq 0 (
    echo.
    echo Opening Visual Studio Installer GUI...
    "C:\Program Files (x86)\Microsoft Visual Studio\Installer\vs_installer.exe"
)
echo.
pause
