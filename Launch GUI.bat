@echo off
set "SCRIPT_DIR=%~dp0"
set "GUI_SCRIPT=%SCRIPT_DIR%sort_folder_gui.ps1"

if not exist "%GUI_SCRIPT%" (
    echo sort_folder_gui.ps1 not found
    pause
    exit /b 1
)

start "" /b powershell -NoProfile -ExecutionPolicy RemoteSigned -WindowStyle Hidden -File "%GUI_SCRIPT%"
