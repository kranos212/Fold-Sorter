# build-zip.ps1 - Package Folder Sorter as a portable ZIP for distribution.
# Usage:  powershell -ExecutionPolicy Bypass -File build-zip.ps1

$ErrorActionPreference = 'Stop'
$root    = $PSScriptRoot
$version = '2.1.0'
$name    = "FolderSorter-portable-v$version"

$distDir  = Join-Path $root 'dist'
$stageDir = Join-Path $distDir $name
$zipPath  = Join-Path $distDir "$name.zip"

# Files/folders that ship to end users (everything else is dev-only)
$include = @(
    'Launch GUI.bat',
    'sort_folder.bat',
    'sort_folder.ps1',
    'sort_folder_gui.ps1',
    'README.md',
    'LICENSE',
    'docs'
)

Write-Host "Building $name ..." -ForegroundColor Cyan

# Fresh staging dir
if (Test-Path $stageDir) { Remove-Item $stageDir -Recurse -Force }
if (Test-Path $zipPath)  { Remove-Item $zipPath -Force }
New-Item -ItemType Directory -Path $stageDir -Force | Out-Null

foreach ($item in $include) {
    $src = Join-Path $root $item
    if (-not (Test-Path $src)) {
        Write-Host "  WARNING: missing $item (skipped)" -ForegroundColor Yellow
        continue
    }
    Copy-Item -Path $src -Destination $stageDir -Recurse -Force
    Write-Host "  + $item"
}

# Zip it
Compress-Archive -Path (Join-Path $stageDir '*') -DestinationPath $zipPath -Force
Remove-Item $stageDir -Recurse -Force

$size = [math]::Round((Get-Item $zipPath).Length / 1KB, 1)
Write-Host ""
Write-Host "Done: $zipPath ($size KB)" -ForegroundColor Green
