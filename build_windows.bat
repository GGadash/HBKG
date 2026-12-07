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
    echo  Syncing portable distribution package...
    echo ======================================================================
    if not exist dist\HBKG_Studio_v2.0.0_Windows_x64_Portable mkdir dist\HBKG_Studio_v2.0.0_Windows_x64_Portable
    xcopy /Y /E /I build\windows\x64\runner\Release\* dist\HBKG_Studio_v2.0.0_Windows_x64_Portable\
    if exist "%USERPROFILE%\dBMacros\ffmpeg.exe" (
        if not exist build\windows\x64\runner\Release\ffmpeg.exe copy /Y "%USERPROFILE%\dBMacros\ffmpeg.exe" build\windows\x64\runner\Release\ffmpeg.exe
        if not exist dist\HBKG_Studio_v2.0.0_Windows_x64_Portable\ffmpeg.exe copy /Y "%USERPROFILE%\dBMacros\ffmpeg.exe" dist\HBKG_Studio_v2.0.0_Windows_x64_Portable\ffmpeg.exe
    )
    if not exist dist\HBKG_Studio_v2.0.0_Windows_x64_Portable\audio mkdir dist\HBKG_Studio_v2.0.0_Windows_x64_Portable\audio
    xcopy /Y /E /I audio\* dist\HBKG_Studio_v2.0.0_Windows_x64_Portable\audio\
    powershell -Command "Compress-Archive -Path dist\HBKG_Studio_v2.0.0_Windows_x64_Portable\* -DestinationPath dist\HBKG_Studio_v2.0.0_Windows_x64_Portable.zip -Force"
    echo  [SUCCESS] Portable release package updated at:
    echo  dist\HBKG_Studio_v2.0.0_Windows_x64_Portable.zip
)
echo.
pause
