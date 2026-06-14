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
    [switch]$ListProfiles,
    [string]$Config,
    [string]$ProfileName,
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
    Write-Host "    --by-date                    Add YYYY-MM-DD subfolders"
    Write-Host "    --dupes                      Move duplicate files to Duplicates/"
    Write-Host "    --watch                      Watch folder and auto-sort new files"
    Write-Host "    --magic-byte                 Detect type by file signature"
    Write-Host "    --exif-date                  Use photo EXIF date for --by-date"
    Write-Host "    --config PATH                Load custom rules (JSON)"
    Write-Host "    --profile NAME               Use a saved profile (profiles.json)"
    Write-Host "    --list-profiles              List saved profiles and exit"
    Write-Host "    --exclude PATTERN            Skip files matching wildcard"
    Write-Host "    --exclude-dir NAME           Skip a subfolder (with --recursive)"
    Write-Host "    --older-than DAYS            Only files older than N days"
    Write-Host "    --min-size BYTES             Only files at least N bytes"
    Write-Host ""
    exit 0
}

# ── DEFAULT CATEGORIES ─────────────────────────────────────────────────────────

$Categories = [ordered]@{
    'Documents'   = @('.doc', '.docx', '.txt', '.pdf', '.xls', '.xlsx', '.csv', '.ppt', '.pptx', '.md', '.rtf', '.odt')
    'Images'      = @('.jpg', '.jpeg', '.png', '.gif', '.bmp', '.tiff', '.svg', '.webp', '.heic', '.raw')
    'Videos'      = @('.mp4', '.avi', '.mkv', '.mov', '.flv', '.webm', '.m4v', '.wmv')
    'Audio'       = @('.mp3', '.wav', '.flac', '.aac', '.ogg', '.m4a', '.opus', '.wma')
    'Archives'    = @('.zip', '.rar', '.7z', '.tar', '.gz', '.bz2', '.iso')
    'Code'        = @('.py', '.js', '.java', '.cpp', '.c', '.h', '.cs', '.go', '.rb', '.ts', '.json', '.html', '.css', '.sql')
    'Other'       = @('')
}

# ── PROFILES ───────────────────────────────────────────────────────────────────

$ScriptDir   = if ($PSScriptRoot) { $PSScriptRoot } else { Split-Path -Parent $MyInvocation.MyCommand.Path }
$ProfilesPath = Join-Path $ScriptDir 'profiles.json'

# ── SELF-PROTECTION ────────────────────────────────────────────────────────────
# The app must never sort/move its own components or folders, even when the user
# points the sorter at the application directory itself. This exception is global
# (always on) and applies to both the CLI and the GUI.
$AppDir = if ($ScriptDir) { $ScriptDir.TrimEnd('\', '/') } else { '' }
$ProtectedNames = @(
    'sort_folder.ps1', 'sort_folder_gui.ps1', 'sort_folder.bat', 'launch gui.bat',
    'foldersorter.exe', 'logo.ico', 'logo.png', 'profiles.json',
    'readme.md', 'license', 'build-exe.ps1', 'build-zip.ps1', 'make-logo.ps1',
    '.sort_undo.json', '.sort_rules.json', '.accepted'
)
$ProtectedSubdirs = @('docs', 'tools', 'dist', '.claude', '.git')

function Test-ProtectedComponent {
    param([System.IO.FileInfo]$File)
    if (-not $AppDir) { return $false }
    $dir = $File.DirectoryName.TrimEnd('\', '/')
    # A component file sitting directly in the app folder
    if ($dir -eq $AppDir -and ($ProtectedNames -contains $File.Name.ToLower())) { return $true }
    # Anything inside one of the app's own subfolders
    foreach ($sd in $ProtectedSubdirs) {
        $pdir = (Join-Path $AppDir $sd).TrimEnd('\', '/')
        if ($dir -eq $pdir -or $dir.StartsWith($pdir + '\', [System.StringComparison]::OrdinalIgnoreCase)) { return $true }
    }
    return $false
}

function Get-Profiles {
    if (Test-Path $ProfilesPath) {
        try {
            return (Get-Content $ProfilesPath -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop)
        } catch {
            Write-Host "WARNING: Could not read profiles.json: $_" -ForegroundColor Yellow
        }
    }
    return $null
}

if ($ListProfiles) {
    $profiles = Get-Profiles
    if ($profiles -and $profiles.PSObject.Properties.Count -gt 0) {
        Write-Host "Profiles:" -ForegroundColor Cyan
        foreach ($p in $profiles.PSObject.Properties) {
            $folders = @($p.Value.PSObject.Properties.Name) -join ', '
            Write-Host "  $($p.Name): $folders"
        }
    } else {
        Write-Host "No profiles found" -ForegroundColor Yellow
    }
    exit 0
}

# Apply a profile or a config file to override/define categories
function Merge-Rules {
    param($Rules)
    if (-not $Rules) { return }
    foreach ($prop in $Rules.PSObject.Properties) {
        $exts = @($prop.Value | ForEach-Object { $_.ToString().ToLower() })
        $Categories[$prop.Name] = $exts
    }
}

if ($ProfileName) {
    $profiles = Get-Profiles
    if ($profiles -and ($profiles.PSObject.Properties.Name -contains $ProfileName)) {
        # A profile fully defines the category set (plus Other fallback)
        $Categories = [ordered]@{}
        Merge-Rules $profiles.$ProfileName
        if (-not $Categories.Contains('Other')) { $Categories['Other'] = @('') }
        Write-Host "Using profile: $ProfileName" -ForegroundColor Cyan
    } else {
        Write-Host "ERROR: Profile not found: $ProfileName" -ForegroundColor Red
        exit 1
    }
}

# ── VALIDATION ─────────────────────────────────────────────────────────────────

if (-not (Test-Path $Folder)) {
    Write-Host "ERROR: Folder not found: $Folder" -ForegroundColor Red
    exit 1
}

if (-not [System.IO.Path]::IsPathRooted($Folder)) {
    Write-Host "ERROR: Folder must be an absolute path" -ForegroundColor Red
    exit 1
}

$Folder = Resolve-Path -Path $Folder | Select-Object -ExpandProperty Path

# Auto-load .sort_rules.json from the target folder, then explicit --config (overrides)
$autoRules = Join-Path $Folder '.sort_rules.json'
if ((Test-Path $autoRules) -and -not $ProfileName) {
    try { Merge-Rules (Get-Content $autoRules -Raw | ConvertFrom-Json) } catch {
        Write-Host "WARNING: Could not read .sort_rules.json: $_" -ForegroundColor Yellow
    }
}
if ($Config) {
    if (-not (Test-Path $Config)) {
        Write-Host "ERROR: Config not found: $Config" -ForegroundColor Red
        exit 1
    }
    try { Merge-Rules (Get-Content $Config -Raw | ConvertFrom-Json) } catch {
        Write-Host "ERROR: Could not read config: $_" -ForegroundColor Red
        exit 1
    }
}

if ($Exclude -and ($Exclude -match "[\x00-\x08\x0B\x0C\x0E-\x1F]")) {
    Write-Host "ERROR: Invalid characters in exclude pattern" -ForegroundColor Red
    exit 1
}

# Names of folders the sorter manages — never descend into or re-sort these
$ManagedDirs = @($Categories.Keys) + @('Duplicates')

function Resolve-Category {
    param([string]$Extension)
    foreach ($Category in $Categories.GetEnumerator()) {
        if ($Category.Value -contains $Extension.ToLower()) {
            return $Category.Key
        }
    }
    return 'Other'
}

# ── MAGIC BYTE DETECTION ───────────────────────────────────────────────────────

function Resolve-MagicCategory {
    param([string]$Path)
    try {
        $bytes = [byte[]](Get-Content -Path $Path -Encoding Byte -TotalCount 12 -ErrorAction Stop)
    } catch { return $null }
    if ($bytes.Count -lt 4) { return $null }
    $hex = ($bytes | ForEach-Object { $_.ToString('X2') }) -join ''

    if ($hex.StartsWith('FFD8FF'))                 { return 'Images' }   # JPEG
    if ($hex.StartsWith('89504E47'))               { return 'Images' }   # PNG
    if ($hex.StartsWith('47494638'))               { return 'Images' }   # GIF
    if ($hex.StartsWith('424D'))                   { return 'Images' }   # BMP
    if ($hex.StartsWith('25504446'))               { return 'Documents' } # PDF
    if ($hex.StartsWith('504B0304') -or $hex.StartsWith('504B0506')) { return 'Archives' } # ZIP
    if ($hex.StartsWith('52617221'))               { return 'Archives' } # RAR
    if ($hex.StartsWith('377ABCAF'))               { return 'Archives' } # 7z
    if ($hex.StartsWith('1F8B'))                   { return 'Archives' } # GZIP
    if ($hex.StartsWith('494433'))                 { return 'Audio' }    # MP3 (ID3)
    if ($hex.StartsWith('664C6143'))               { return 'Audio' }    # FLAC
    if ($bytes.Count -ge 8 -and $hex.Substring(8,8) -eq '66747970') { return 'Videos' } # MP4 ftyp
    return $null
}

# ── EXIF DATE ──────────────────────────────────────────────────────────────────

function Get-ExifDate {
    param([string]$Path)
    try {
        Add-Type -AssemblyName System.Drawing -ErrorAction Stop
        $img = New-Object System.Drawing.Bitmap($Path)
        try {
            # 0x9003 = DateTimeOriginal
            $prop = $img.GetPropertyItem(0x9003)
            $str  = [System.Text.Encoding]::ASCII.GetString($prop.Value).Trim([char]0).Trim()
            # Format: "YYYY:MM:DD HH:MM:SS"
            return [datetime]::ParseExact($str, 'yyyy:MM:dd HH:mm:ss', $null)
        } finally { $img.Dispose() }
    } catch { return $null }
}

# ── UNDO ───────────────────────────────────────────────────────────────────────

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

# ── CORE: sort a single file ───────────────────────────────────────────────────

$script:Moved   = 0
$script:Skipped = 0
$script:UndoLog = @()
$script:SeenHashes = @{}

function Get-TargetFor {
    param([System.IO.FileInfo]$File)

    $Ext = $File.Extension.ToLower()

    # Duplicate detection takes priority
    if ($Dupes) {
        try {
            $hash = (Get-FileHash -Path $File.FullName -Algorithm MD5 -ErrorAction Stop).Hash
            if ($script:SeenHashes.ContainsKey($hash)) {
                return (Join-Path (Join-Path $Folder 'Duplicates') $File.Name)
            } else {
                $script:SeenHashes[$hash] = $File.FullName
            }
        } catch {
            Write-Host "WARNING: Could not hash $($File.Name): $_" -ForegroundColor Yellow
        }
    }

    $Category = $null
    if ($MagicByte) { $Category = Resolve-MagicCategory $File.FullName }
    if (-not $Category) { $Category = Resolve-Category $Ext }

    $DestFolder = $Category
    if ($ByDate) {
        $date = $null
        if ($ExifDate -and $Category -eq 'Images') { $date = Get-ExifDate $File.FullName }
        if (-not $date) { $date = $File.LastWriteTime }
        $DestFolder = Join-Path $Category $date.ToString('yyyy-MM-dd')
    }

    return (Join-Path (Join-Path $Folder $DestFolder) $File.Name)
}

function Invoke-SortFile {
    param([System.IO.FileInfo]$File)

    # Apply filters
    if ($Exclude  -and ($File.Name -like $Exclude))                                    { $script:Skipped++; return }
    if ($OlderThan -gt 0 -and ($File.LastWriteTime -gt (Get-Date).AddDays(-$OlderThan))) { $script:Skipped++; return }
    if ($MinSize   -gt 0 -and ($File.Length -lt $MinSize))                             { $script:Skipped++; return }
    if ($File.Name -eq '.sort_undo.json' -or $File.Name -eq '.sort_rules.json')        { return }

    $TargetPath = Get-TargetFor $File
    if ($File.FullName -eq $TargetPath) { return }

    # Preview only — never touch the filesystem (no empty folders created)
    if ($DryRun) {
        Write-Host "$($File.FullName) -> $TargetPath" -ForegroundColor Gray
        $script:Moved++
        return
    }

    $TargetDir = Split-Path -Parent $TargetPath
    if (-not (Test-Path $TargetDir)) {
        New-Item -ItemType Directory -Path $TargetDir -Force -ErrorAction SilentlyContinue | Out-Null
    }

    if (Test-Path $TargetPath) {
        Write-Host "File exists, skipping: $TargetPath" -ForegroundColor Yellow
        $script:Skipped++
        return
    }

    try {
        Move-Item -Path $File.FullName -Destination $TargetPath -ErrorAction Stop
        $script:UndoLog += @{ Current = $TargetPath; Original = $File.FullName }
        $script:Moved++
    } catch {
        Write-Host "ERROR: Failed to move $($File.Name): $_" -ForegroundColor Red
    }
}

# Decide whether a file should be processed (skip already-managed folders)
function Test-Sortable {
    param([System.IO.FileInfo]$File)

    # Never touch the app's own components or folders (global self-protection)
    if (Test-ProtectedComponent $File) { return $false }

    $rel = $File.FullName.Substring($Folder.Length).TrimStart('\', '/')
    $segments = $rel -split '[\\/]'

    # Skip files that already live inside a managed category folder
    if ($segments.Count -gt 1 -and ($ManagedDirs -contains $segments[0])) { return $false }

    # Honor --exclude-dir anywhere in the path
    if ($ExcludeDir) {
        foreach ($seg in $segments[0..($segments.Count - 2)]) {
            if ($seg -like $ExcludeDir) { return $false }
        }
    }
    return $true
}

# ── WATCH MODE ─────────────────────────────────────────────────────────────────

if ($Watch) {
    Write-Host "Watching: $Folder" -ForegroundColor Cyan
    Write-Host "Press Ctrl+C to stop." -ForegroundColor Yellow
    Write-Host ""

    # Initial pass
    $files = @(Get-ChildItem -Path $Folder -File -Recurse:$Recursive -ErrorAction SilentlyContinue) | Where-Object { Test-Sortable $_ }
    foreach ($f in $files) { Invoke-SortFile $f }
    Write-Host "Initial sort: $($script:Moved) moved" -ForegroundColor Green

    $fsw = New-Object System.IO.FileSystemWatcher
    $fsw.Path = $Folder
    $fsw.IncludeSubdirectories = [bool]$Recursive
    $fsw.EnableRaisingEvents = $true

    try {
        while ($true) {
            $change = $fsw.WaitForChanged([System.IO.WatcherChangeTypes]::Created, 1000)
            if ($change.TimedOut) { continue }
            Start-Sleep -Milliseconds 400  # let the file finish writing
            $full = Join-Path $Folder $change.Name
            if (Test-Path $full -PathType Leaf) {
                $fi = Get-Item $full
                if (Test-Sortable $fi) {
                    Invoke-SortFile $fi
                    Write-Host "$(Get-Date -Format 'HH:mm:ss')  sorted: $($fi.Name)" -ForegroundColor Green
                }
            }
        }
    } finally {
        $fsw.Dispose()
    }
    exit 0
}

# ── MAIN PASS ──────────────────────────────────────────────────────────────────

# Materialize the full list BEFORE moving anything — prevents the recursive
# pipeline from re-enumerating files we just created (the infinite-loop bug).
$allFiles = @(Get-ChildItem -Path $Folder -File -Recurse:$Recursive -ErrorAction SilentlyContinue)
$toSort   = @($allFiles | Where-Object { Test-Sortable $_ })

foreach ($file in $toSort) {
    Invoke-SortFile $file
}

if (-not $DryRun -and $script:UndoLog.Count -gt 0) {
    try {
        $UndoJsonPath = Join-Path $Folder '.sort_undo.json'
        $script:UndoLog | ConvertTo-Json | Set-Content -Path $UndoJsonPath -ErrorAction Stop

        $acl = Get-Acl -Path $UndoJsonPath -ErrorAction SilentlyContinue
        if ($acl) {
            $acl.SetAccessRuleProtection($true, $false)
            $acl.Access | ForEach-Object { $acl.RemoveAccessRule($_) | Out-Null }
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
Write-Host "Moved: $($script:Moved) files" -ForegroundColor Green
if ($script:Skipped -gt 0) {
    Write-Host "Skipped: $($script:Skipped) files" -ForegroundColor Yellow
}
if ($DryRun) {
    Write-Host "(Preview only - use without --dry-run to execute)" -ForegroundColor Yellow
}
