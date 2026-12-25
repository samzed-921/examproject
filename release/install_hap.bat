@echo off
chcp 65001 >nul
set "HDC=E:\DevEco Studio\sdk\default\openharmony\toolchains\hdc.exe"
if not exist "%HDC%" (
  echo [ERROR] hdc.exe not found: %HDC%
  echo Please run this script on the machine with DevEco Studio installed, or edit HDC path manually.
  pause
  exit /b 1
)
echo Installing MistyFiles-20230313122-v1.0.0.hap ...
"%HDC%" install -r "%~dp0MistyFiles-20230313122-v1.0.0.hap"
if errorlevel 1 (
  echo [ERROR] Install failed. Please make sure the HarmonyOS emulator or device is connected and unlocked.
  pause
  exit /b 1
)
echo Starting com.example.examproject / EntryAbility ...
"%HDC%" shell aa start -a EntryAbility -b com.example.examproject
echo Done.
pause
