@echo off
setlocal EnableDelayedExpansion
title Folder Sorter

set "SCRIPT_DIR=%~dp0"
set "PS_SCRIPT=%SCRIPT_DIR%sort_folder.ps1"
set "PS_ARGS="
set "FOLDER_SET=0"

:parse
if "%~1"=="" goto :run
if /I "%~1"=="--help" set "PS_ARGS=!PS_ARGS! -Help" & shift & goto :parse
if /I "%~1"=="--dry-run" set "PS_ARGS=!PS_ARGS! -DryRun" & shift & goto :parse
if /I "%~1"=="--undo" set "PS_ARGS=!PS_ARGS! -Undo" & shift & goto :parse
if /I "%~1"=="--recursive" set "PS_ARGS=!PS_ARGS! -Recursive" & shift & goto :parse
if /I "%~1"=="--by-date" set "PS_ARGS=!PS_ARGS! -ByDate" & shift & goto :parse
if /I "%~1"=="--dupes" set "PS_ARGS=!PS_ARGS! -Dupes" & shift & goto :parse
if /I "%~1"=="--watch" set "PS_ARGS=!PS_ARGS! -Watch" & shift & goto :parse
if /I "%~1"=="--magic-byte" set "PS_ARGS=!PS_ARGS! -MagicByte" & shift & goto :parse
if /I "%~1"=="--exif-date" set "PS_ARGS=!PS_ARGS! -ExifDate" & shift & goto :parse
if /I "%~1"=="--list-profiles" set "PS_ARGS=!PS_ARGS! -ListProfiles" & shift & goto :parse
if /I "%~1"=="--profile" (
    if "%~2"=="" (
        echo Error: --profile requires a name
        pause
        exit /b 1
    )
    set "PS_ARGS=!PS_ARGS! -ProfileName "%~2""
    shift & shift & goto :parse
)
if /I "%~1"=="--config" (
    if "%~2"=="" (
        echo Error: --config requires a file path
        pause
        exit /b 1
    )
    set "PS_ARGS=!PS_ARGS! -Config "%~2""
    shift & shift & goto :parse
)
if /I "%~1"=="--exclude" (
    if "%~2"=="" (
        echo Error: --exclude requires a pattern
        pause
        exit /b 1
    )
    set "PS_ARGS=!PS_ARGS! -Exclude "%~2""
    shift & shift & goto :parse
)
if /I "%~1"=="--exclude-dir" set "PS_ARGS=!PS_ARGS! -ExcludeDir "%~2"" & shift & shift & goto :parse
if /I "%~1"=="--older-than" set "PS_ARGS=!PS_ARGS! -OlderThan %~2" & shift & shift & goto :parse
if /I "%~1"=="--min-size" set "PS_ARGS=!PS_ARGS! -MinSize %~2" & shift & shift & goto :parse
if exist "%~f1\" (set "PS_ARGS=!PS_ARGS! -Folder "%~f1"" & set "FOLDER_SET=1" & shift & goto :parse)
shift & goto :parse

:run
if %FOLDER_SET%==0 set "PS_ARGS=-Folder "%CD%" !PS_ARGS!"
if exist "%PS_SCRIPT%" (
    powershell -NoProfile -ExecutionPolicy RemoteSigned -File "%PS_SCRIPT%" !PS_ARGS!
) else (
    echo sort_folder.ps1 not found in %SCRIPT_DIR%
)

pause
goto :eof
