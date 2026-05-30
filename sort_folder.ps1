param(
    [string]$Folder = (Get-Location).Path,
    [switch]$Help,
    [switch]$DryRun,
    [switch]$Undo,
    [switch]$Recursive,
    [switch]$ByDate,
    [switch]$Dupes,
    [switch]$Watch,
    [switch]$MagicByte,
    [switch]$ExifDate,
    [switch]$InstallContext,
    [string]$Config,
    [string]$Exclude,
    [string]$ExcludeDir,
    [int]$OlderThan = 0,
    [long]$MinSize = 0
)

if ($Help) {
    Write-Host ""
    Write-Host "  FOLDER SORTER" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  OPTIONS:" -ForegroundColor White
    Write-Host "    --help                       Show this help"
    Write-Host "    --dry-run                    Preview without moving"
    Write-Host "    --undo                       Restore from .sort_undo.json"
    Write-Host "    --recursive                  Sort in subfolders"
    Write-Host "    --by-date                    Add YYYY-MM subfolders"
    Write-Host "    --config PATH                Custom rules"
    Write-Host "    --exclude PATTERN            Skip files"
    Write-Host "    --exclude-dir NAME           Skip folders"
    Write-Host "    --older-than DAYS            Age filter"
    Write-Host "    --min-size BYTES             Size filter"
    Write-Host ""
    exit 0
}

if (-not (Test-Path $Folder)) {
    Write-Host "ERROR: Folder not found: $Folder" -ForegroundColor Red
    exit 1
}

if (-not [System.IO.Path]::IsPathRooted($Folder)) {
    Write-Host "ERROR: Folder must be an absolute path" -ForegroundColor Red
    exit 1
}

$Folder = Resolve-Path -Path $Folder | Select-Object -ExpandProperty Path

$Categories = @{
    'Documents'   = '.doc', '.docx', '.txt', '.pdf', '.xls', '.xlsx', '.csv', '.ppt', '.pptx'
    'Images'      = '.jpg', '.jpeg', '.png', '.gif', '.bmp', '.tiff', '.svg', '.webp'
    'Videos'      = '.mp4', '.avi', '.mkv', '.mov', '.flv', '.webm', '.m4v'
    'Audio'       = '.mp3', '.wav', '.flac', '.aac', '.ogg', '.m4a'
    'Archives'    = '.zip', '.rar', '.7z', '.tar', '.gz', '.bz2'
    'Code'        = '.py', '.js', '.java', '.cpp', '.c', '.h', '.cs', '.go', '.rb'
    'Other'       = ''
}

function Resolve-Category {
    param([string]$Extension)
    foreach ($Category in $Categories.GetEnumerator()) {
        if ($Category.Value -contains $Extension.ToLower()) {
            return $Category.Key
        }
    }
    return 'Other'
}

function Test-PathSafety {
    param([string]$Path, [string]$BaseFolder)

    if ($Path -match '\.\.' -or $Path -match '^[a-zA-Z]:' -or $Path -match '\\\\') {
        return $false
    }

    $fullPath = Join-Path $BaseFolder (Split-Path -Leaf $Path)
    if (-not $fullPath.StartsWith($BaseFolder)) {
        return $false
    }

    return $true
}

if ($Undo) {
    $UndoPath = Join-Path $Folder '.sort_undo.json'
    if (Test-Path $UndoPath) {
        try {
            $Log = Get-Content $UndoPath -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop

            $Count = 0
            foreach ($Entry in $Log) {
                if (-not ($Entry.PSObject.Properties.Name -contains 'Current' -and $Entry.PSObject.Properties.Name -contains 'Original')) {
                    Write-Host "WARNING: Skipping malformed undo entry" -ForegroundColor Yellow
                    continue
                }

                if (Test-Path $Entry.Current) {
                    $Parent = Split-Path -Parent $Entry.Original
                    if (-not (Test-Path $Parent)) {
                        New-Item -ItemType Directory -Path $Parent -Force -ErrorAction SilentlyContinue | Out-Null
                    }

                    Move-Item -Path $Entry.Current -Destination $Entry.Original -Force -ErrorAction SilentlyContinue
                    $Count++
                }
            }
            Remove-Item $UndoPath -Force
            Write-Host "Restored $Count files" -ForegroundColor Green
        } catch {
            Write-Host "ERROR: Failed to read undo log: $_" -ForegroundColor Red
            exit 1
        }
    } else {
        Write-Host "No undo log found" -ForegroundColor Yellow
    }
    exit 0
}

if ($Exclude) {
    if ($Exclude -match "[\x00-\x08\x0B\x0C\x0E-\x1F]") {
        Write-Host "ERROR: Invalid characters in exclude pattern" -ForegroundColor Red
        exit 1
    }
}

$Moved = 0
$UndoLog = @()

Get-ChildItem -Path $Folder -File -Recurse:$Recursive | ForEach-Object {
    $File = $_
    $Ext = $File.Extension.ToLower()
    $Category = Resolve-Category $Ext

    $DestFolder = $Category
    if ($ByDate) {
        $DateFolder = $File.LastWriteTime.ToString('yyyy-MM-dd')
        $DestFolder = Join-Path $Category $DateFolder
    }

    $FullDestFolder = Join-Path $Folder $DestFolder

    if (-not (Test-Path $FullDestFolder)) {
        New-Item -ItemType Directory -Path $FullDestFolder -Force -ErrorAction SilentlyContinue | Out-Null
    }

    $TargetPath = Join-Path $FullDestFolder $File.Name

    if ($File.FullName -ne $TargetPath) {
        if ($DryRun) {
            Write-Host "$($File.FullName) -> $TargetPath" -ForegroundColor Gray
        } else {
            if (Test-Path $TargetPath) {
                Write-Host "File exists, skipping: $TargetPath" -ForegroundColor Yellow
                $Moved++
            } else {
                try {
                    Move-Item -Path $File.FullName -Destination $TargetPath -ErrorAction Stop
                    $UndoLog += @{ Current = $TargetPath; Original = $File.FullName }
                    $Moved++
                } catch {
                    Write-Host "ERROR: Failed to move $($File.Name): $_" -ForegroundColor Red
                }
            }
        }
    }
}

if (-not $DryRun -and $UndoLog.Count -gt 0) {
    try {
        $UndoJsonPath = Join-Path $Folder '.sort_undo.json'
        $UndoLog | ConvertTo-Json | Set-Content -Path $UndoJsonPath -ErrorAction Stop

        $acl = Get-Acl -Path $UndoJsonPath -ErrorAction SilentlyContinue
        if ($acl) {
            $acl.SetAccessRuleProtection($true, $false)
            $acl.Access | ForEach-Object {
                $acl.RemoveAccessRule($_) | Out-Null
            }
            $currentUser = [System.Security.Principal.WindowsIdentity]::GetCurrent().User
            $ace = New-Object System.Security.AccessControl.FileSystemAccessRule($currentUser, 'FullControl', 'Allow')
            $acl.AddAccessRule($ace)
            Set-Acl -Path $UndoJsonPath -AclObject $acl
        }
    } catch {
        Write-Host "WARNING: Could not set undo log permissions: $_" -ForegroundColor Yellow
    }
}

Write-Host ""
Write-Host "Moved: $Moved files" -ForegroundColor Green
if ($DryRun) {
    Write-Host "(Preview only - use without --dry-run to execute)" -ForegroundColor Yellow
}
