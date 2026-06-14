param(
    [string]$StartFolder
)

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# ── THEME PALETTE ────────────────────────────────────────────────────────────

$bgMain      = [System.Drawing.Color]::FromArgb(15, 17, 23)
$bgSurface   = [System.Drawing.Color]::FromArgb(22, 27, 34)
$bgHover     = [System.Drawing.Color]::FromArgb(33, 38, 45)
$bgInput     = [System.Drawing.Color]::FromArgb(13, 17, 23)
$clrBorder   = [System.Drawing.Color]::FromArgb(48, 54, 61)
$txtPri      = [System.Drawing.Color]::FromArgb(230, 237, 243)
$txtSec      = [System.Drawing.Color]::FromArgb(139, 148, 158)
$clrAccent   = [System.Drawing.Color]::FromArgb(56, 139, 253)
$clrAccentHi = [System.Drawing.Color]::FromArgb(80, 160, 255)
$clrGreen    = [System.Drawing.Color]::FromArgb(63, 185, 80)
$clrRed      = [System.Drawing.Color]::FromArgb(248, 81, 73)
$clrAmber    = [System.Drawing.Color]::FromArgb(210, 153, 34)

$fntTitle  = New-Object System.Drawing.Font('Segoe UI', 14, [System.Drawing.FontStyle]::Bold)
$fntBold   = New-Object System.Drawing.Font('Segoe UI', 9.5, [System.Drawing.FontStyle]::Bold)
$fntUI     = New-Object System.Drawing.Font('Segoe UI', 9.5)
$fntSmall  = New-Object System.Drawing.Font('Segoe UI', 8)
$fntSect   = New-Object System.Drawing.Font('Segoe UI', 7.5, [System.Drawing.FontStyle]::Bold)
$fntMono   = New-Object System.Drawing.Font('Consolas', 9)

# Resolve our own folder. Works as a .ps1 (PSScriptRoot) AND as a ps2exe-compiled
# .exe, where PSScriptRoot / MyInvocation are empty — then use the process image path.
$scriptDir = $PSScriptRoot
if (-not $scriptDir -and $MyInvocation.MyCommand.Path) { $scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path }
if (-not $scriptDir) {
    try { $scriptDir = Split-Path -Parent ([System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName) } catch {}
}
if (-not $scriptDir) { $scriptDir = (Get-Location).Path }
$profilesPath = Join-Path $scriptDir 'profiles.json'
$logoPath     = Join-Path $scriptDir 'logo.ico'
$logoPngPath  = Join-Path $scriptDir 'logo.png'

$appVersion   = '2.1.0'
$appDataDir   = Join-Path $env:APPDATA 'FolderSorter'
$acceptMarker = Join-Path $appDataDir '.accepted'

# ── SHARED HELPERS ───────────────────────────────────────────────────────────

function Add-Hover {
    param($btn, $normalColor, $hoverColor)
    $btn.BackColor = $normalColor
    $btn | Add-Member -NotePropertyName NormalColor -NotePropertyValue $normalColor -Force
    $btn | Add-Member -NotePropertyName HoverColor  -NotePropertyValue $hoverColor  -Force
    $btn.Add_MouseEnter({ $this.BackColor = $this.HoverColor })
    $btn.Add_MouseLeave({ $this.BackColor = $this.NormalColor })
}

# Give a control rounded corners (used for filled primary buttons)
function Set-Rounded {
    param($ctrl, [int]$radius = 10)
    $d = $radius * 2
    $w = $ctrl.Width; $h = $ctrl.Height
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $path.AddArc(0, 0, $d, $d, 180, 90)
    $path.AddArc($w - $d, 0, $d, $d, 270, 90)
    $path.AddArc($w - $d, $h - $d, $d, $d, 0, 90)
    $path.AddArc(0, $h - $d, $d, $d, 90, 90)
    $path.CloseFigure()
    $ctrl.Region = New-Object System.Drawing.Region($path)
}

# Theme a checkbox: flat box, accent-filled when checked, hand cursor
function Set-CheckStyle {
    param($cb)
    $cb.FlatStyle = 'Flat'
    $cb.FlatAppearance.BorderColor = $clrBorder
    $cb.FlatAppearance.CheckedBackColor = $clrAccent
    $cb.Cursor = [System.Windows.Forms.Cursors]::Hand
}

# Single shared tooltip for the whole app
$tip = New-Object System.Windows.Forms.ToolTip
$tip.AutoPopDelay = 9000; $tip.InitialDelay = 350; $tip.ReshowDelay = 80
$tip.BackColor = $bgSurface; $tip.ForeColor = $txtPri

function Get-ProfileNames {
    if (Test-Path $profilesPath) {
        try {
            $j = Get-Content $profilesPath -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
            return @($j.PSObject.Properties.Name)
        } catch { return @() }
    }
    return @()
}

# Curated extension catalog (reused by the dropdown pickers — profile + exclude)
$ExtCatalog = [ordered]@{
    'Documents'  = '.doc .docx .txt .pdf .xls .xlsx .csv .ppt .pptx .md .rtf .odt'
    'Images'     = '.jpg .jpeg .png .gif .bmp .tiff .svg .webp .heic .raw'
    'Videos'     = '.mp4 .avi .mkv .mov .flv .webm .m4v .wmv'
    'Audio'      = '.mp3 .wav .flac .aac .ogg .m4a .opus .wma'
    'Archives'   = '.zip .rar .7z .tar .gz .bz2 .iso'
    'Code'       = '.py .js .ts .java .cpp .c .h .cs .go .rb .json .html .css .sql .ps1 .bat .xml .yaml'
    'Temp/Junk'  = '.tmp .log .bak .old .cache .crdownload .part'
}

function Get-ExtList {
    $out = New-Object System.Collections.Generic.List[string]
    foreach ($grp in $ExtCatalog.Values) {
        foreach ($e in ($grp -split '\s+')) {
            if ($e -and -not $out.Contains($e)) { [void]$out.Add($e) }
        }
    }
    return $out
}

# Built-in preset profile(s) embedded in the GUI — a ready-made starting point.
# "Load preset" in Manage Profiles copies one into the builder; Save All writes it
# to profiles.json, after which it works in the combo and from the CLI (--profile).
$PresetProfiles = [ordered]@{
    'Downloads' = [ordered]@{
        'Installers'   = @('.exe', '.msi', '.msix')
        'Documents'    = @('.pdf', '.doc', '.docx', '.txt', '.md', '.rtf', '.odt')
        'Spreadsheets' = @('.xls', '.xlsx', '.csv')
        'Images'       = @('.jpg', '.jpeg', '.png', '.gif', '.webp', '.svg', '.heic')
        'Video'        = @('.mp4', '.mkv', '.avi', '.mov', '.webm')
        'Audio'        = @('.mp3', '.wav', '.flac', '.m4a', '.aac')
        'Archives'     = @('.zip', '.rar', '.7z', '.tar', '.gz')
        'Code'         = @('.py', '.js', '.ts', '.json', '.html', '.css', '.ps1', '.bat')
    }
    'Photography' = [ordered]@{
        'RAW'        = @('.raw', '.cr2', '.cr3', '.nef', '.arw', '.dng', '.orf', '.raf')
        'JPEG'       = @('.jpg', '.jpeg')
        'PNG'        = @('.png')
        'Edits'      = @('.psd', '.xcf', '.tif', '.tiff', '.heic')
        'Exports'    = @('.webp', '.gif')
        'Video'      = @('.mp4', '.mov', '.avi')
    }
    'Office Work' = [ordered]@{
        'Word'         = @('.doc', '.docx', '.odt', '.rtf')
        'Excel'        = @('.xls', '.xlsx', '.csv', '.ods')
        'PowerPoint'   = @('.ppt', '.pptx', '.odp')
        'PDF'          = @('.pdf')
        'Notes'        = @('.txt', '.md', '.one')
        'Email'        = @('.eml', '.msg')
    }
    'Developer' = [ordered]@{
        'Source'   = @('.py', '.js', '.ts', '.java', '.cpp', '.c', '.h', '.cs', '.go', '.rb', '.rs', '.php', '.swift')
        'Web'      = @('.html', '.css', '.scss', '.jsx', '.tsx', '.vue')
        'Config'   = @('.json', '.yaml', '.yml', '.xml', '.toml', '.ini', '.env')
        'Scripts'  = @('.ps1', '.bat', '.sh', '.cmd')
        'Data'     = @('.sql', '.db', '.sqlite', '.csv')
        'Docs'     = @('.md', '.txt', '.pdf')
    }
    'Media Library' = [ordered]@{
        'Movies'      = @('.mp4', '.mkv', '.avi', '.mov', '.m4v', '.wmv')
        'Music'       = @('.mp3', '.flac', '.wav', '.m4a', '.aac', '.ogg', '.opus')
        'Photos'      = @('.jpg', '.jpeg', '.png', '.gif', '.heic', '.webp')
        'Subtitles'   = @('.srt', '.sub', '.ass', '.vtt')
        'Ebooks'      = @('.epub', '.mobi', '.azw3', '.pdf')
    }
}

function Set-DialogIcon {
    param($dlg)
    if (Test-Path $logoPath) { try { $dlg.Icon = New-Object System.Drawing.Icon($logoPath) } catch {} }
}

# ── PROFILE MANAGER DIALOG ───────────────────────────────────────────────────

function Show-ProfileManager {
    $dlg = New-Object System.Windows.Forms.Form
    $dlg.Text = 'Manage Profiles'
    $dlg.Width = 760; $dlg.Height = 560
    Set-DialogIcon $dlg
    $dlg.StartPosition = 'CenterParent'
    $dlg.BackColor = $bgMain; $dlg.ForeColor = $txtPri; $dlg.Font = $fntUI
    $dlg.FormBorderStyle = 'FixedDialog'; $dlg.MaximizeBox = $false; $dlg.MinimizeBox = $false

    $hint = New-Object System.Windows.Forms.Label
    $hint.Location = New-Object System.Drawing.Point(15, 12)
    $hint.Size = New-Object System.Drawing.Size(725, 20)
    $hint.Text = 'Pick or create a profile, add folders by name, then give each folder its extensions.'
    $hint.ForeColor = $txtSec; $hint.Font = $fntSmall
    $dlg.Controls.Add($hint)

    # Column headers
    $mkLbl = {
        param($text, $x, $w)
        $l = New-Object System.Windows.Forms.Label
        $l.Location = New-Object System.Drawing.Point($x, 44); $l.Size = New-Object System.Drawing.Size($w, 15)
        $l.Text = $text; $l.Font = $fntSect; $l.ForeColor = $txtSec
        $dlg.Controls.Add($l)
        return $l
    }
    [void](& $mkLbl 'PROFILES' 15 150)
    [void](& $mkLbl 'FOLDERS'  180 180)
    $extLbl = (& $mkLbl 'EXTENSIONS' 375 360)

    # Profiles list
    $pl = New-Object System.Windows.Forms.ListBox
    $pl.Location = New-Object System.Drawing.Point(15, 62); $pl.Size = New-Object System.Drawing.Size(150, 360)
    $pl.BackColor = $bgInput; $pl.ForeColor = $txtPri; $pl.BorderStyle = 'FixedSingle'
    $dlg.Controls.Add($pl)

    # Folders list
    $fl = New-Object System.Windows.Forms.ListBox
    $fl.Location = New-Object System.Drawing.Point(180, 62); $fl.Size = New-Object System.Drawing.Size(180, 300)
    $fl.BackColor = $bgInput; $fl.ForeColor = $txtPri; $fl.BorderStyle = 'FixedSingle'
    $dlg.Controls.Add($fl)

    # Extension chips panel (one removable chip per extension)
    $chips = New-Object System.Windows.Forms.FlowLayoutPanel
    $chips.Location = New-Object System.Drawing.Point(375, 96); $chips.Size = New-Object System.Drawing.Size(360, 326)
    $chips.BackColor = $bgInput; $chips.BorderStyle = 'FixedSingle'
    $chips.AutoScroll = $true; $chips.WrapContents = $true; $chips.FlowDirection = 'LeftToRight'
    $chips.Padding = New-Object System.Windows.Forms.Padding(6)
    $dlg.Controls.Add($chips)

    # State (hashtable so closures can mutate it). data: profile -> [ordered] folder -> List[string]
    $state = @{ data = [ordered]@{}; curP = $null; curF = $null }

    # Render the chips for the currently selected folder
    $renderChips = {
        $chips.Controls.Clear()
        if ($state.curF) { $extLbl.Text = 'EXTENSIONS - ' + $state.curF } else { $extLbl.Text = 'EXTENSIONS' }
        if (-not ($state.curP -and $state.curF)) { return }
        foreach ($ext in @($state.data[$state.curP][$state.curF])) {
            $chip = New-Object System.Windows.Forms.Button
            $chip.Text = "$ext  " + [char]0x2715
            $chip.AutoSize = $true; $chip.Font = $fntSmall
            $chip.FlatStyle = 'Flat'; $chip.FlatAppearance.BorderColor = $clrBorder
            $chip.BackColor = $bgSurface; $chip.ForeColor = $txtPri
            $chip.Margin = New-Object System.Windows.Forms.Padding(3)
            $chip.Tag = $ext
            $chip.Add_Click($removeExtHandler)
            $chips.Controls.Add($chip)
        }
    }

    # Remove-extension handler — defined at function scope so it sees $state and
    # $renderChips at event time; $this is the clicked chip (its Tag = the ext).
    $removeExtHandler = {
        if ($state.curP -and $state.curF) {
            [void]$state.data[$state.curP][$state.curF].Remove([string]$this.Tag)
            & $renderChips
        }
    }

    # Refresh the folders list for the current profile, optionally selecting one
    $refreshFolders = {
        param($select)
        $fl.Items.Clear()
        if ($state.curP -and $state.data.Contains($state.curP)) {
            foreach ($k in $state.data[$state.curP].Keys) { [void]$fl.Items.Add($k) }
        }
        if ($select -and $fl.Items.Contains($select)) { $fl.SelectedItem = $select }
        elseif ($fl.Items.Count -gt 0) { $fl.SelectedIndex = 0 }
        else { $state.curF = $null; & $renderChips }
    }

    # Load profiles.json into state
    $loadData = {
        $state.data = [ordered]@{}
        if (Test-Path $profilesPath) {
            try {
                $j = Get-Content $profilesPath -Raw | ConvertFrom-Json
                foreach ($p in $j.PSObject.Properties) {
                    $folders = [ordered]@{}
                    foreach ($f in $p.Value.PSObject.Properties) {
                        $lst = New-Object System.Collections.Generic.List[string]
                        foreach ($e in @($f.Value)) { [void]$lst.Add([string]$e) }
                        $folders[$f.Name] = $lst
                    }
                    $state.data[$p.Name] = $folders
                }
            } catch {}
        }
        $pl.Items.Clear()
        foreach ($k in $state.data.Keys) { [void]$pl.Items.Add($k) }
    }

    $pl.Add_SelectedIndexChanged({
        if ($pl.SelectedItem) {
            $state.curP = [string]$pl.SelectedItem
            $state.curF = $null
            & $refreshFolders $null
        }
    })
    $fl.Add_SelectedIndexChanged({
        if ($fl.SelectedItem) { $state.curF = [string]$fl.SelectedItem; & $renderChips }
    })

    # Profile: New / Delete
    $btnNewP = New-Object System.Windows.Forms.Button
    $btnNewP.Location = New-Object System.Drawing.Point(15, 430); $btnNewP.Size = New-Object System.Drawing.Size(72, 30)
    $btnNewP.Text = 'New'; $btnNewP.FlatStyle = 'Flat'; $btnNewP.ForeColor = $txtPri; $btnNewP.Font = $fntSmall
    $btnNewP.FlatAppearance.BorderColor = $clrBorder
    Add-Hover $btnNewP $bgSurface $bgHover
    $btnNewP.Add_Click({
        $name = [Microsoft.VisualBasic.Interaction]::InputBox('Profile name:', 'New Profile', 'MyProfile')
        if (-not $name) { return }
        $name = $name.Trim()
        if ($name -and -not $state.data.Contains($name)) {
            $state.data[$name] = [ordered]@{}
            [void]$pl.Items.Add($name); $pl.SelectedItem = $name
        }
    })
    $dlg.Controls.Add($btnNewP)

    $btnDelP = New-Object System.Windows.Forms.Button
    $btnDelP.Location = New-Object System.Drawing.Point(93, 430); $btnDelP.Size = New-Object System.Drawing.Size(72, 30)
    $btnDelP.Text = 'Delete'; $btnDelP.FlatStyle = 'Flat'; $btnDelP.ForeColor = $txtPri; $btnDelP.Font = $fntSmall
    $btnDelP.FlatAppearance.BorderColor = $clrBorder
    Add-Hover $btnDelP $bgSurface $bgHover
    $btnDelP.Add_Click({
        if ($pl.SelectedItem) {
            $n = [string]$pl.SelectedItem
            $state.data.Remove($n); $state.curP = $null; $state.curF = $null
            $pl.Items.Remove($pl.SelectedItem); $fl.Items.Clear(); & $renderChips
        }
    })
    $dlg.Controls.Add($btnDelP)

    # Folder: add by name / remove
    $folderName = New-Object System.Windows.Forms.TextBox
    $folderName.Location = New-Object System.Drawing.Point(180, 372); $folderName.Size = New-Object System.Drawing.Size(110, 24)
    $folderName.BackColor = $bgInput; $folderName.ForeColor = $txtPri; $folderName.BorderStyle = 'FixedSingle'
    $dlg.Controls.Add($folderName)

    $addFolder = {
        $n = $folderName.Text.Trim()
        if (-not $n) { return }
        if (-not $state.curP) {
            [System.Windows.Forms.MessageBox]::Show('Select or create a profile first.', 'No profile', 'OK', 'Information') | Out-Null
            return
        }
        if (-not $state.data[$state.curP].Contains($n)) {
            $state.data[$state.curP][$n] = New-Object System.Collections.Generic.List[string]
        }
        $folderName.Clear(); & $refreshFolders $n
    }
    $btnAddF = New-Object System.Windows.Forms.Button
    $btnAddF.Location = New-Object System.Drawing.Point(294, 371); $btnAddF.Size = New-Object System.Drawing.Size(66, 26)
    $btnAddF.Text = 'Add'; $btnAddF.FlatStyle = 'Flat'; $btnAddF.ForeColor = $txtPri; $btnAddF.Font = $fntSmall
    $btnAddF.FlatAppearance.BorderColor = $clrBorder
    Add-Hover $btnAddF $bgSurface $bgHover
    $btnAddF.Add_Click($addFolder)
    $dlg.Controls.Add($btnAddF)
    $folderName.Add_KeyDown({ if ($_.KeyCode -eq 'Enter') { $_.SuppressKeyPress = $true; & $addFolder } })

    $btnDelF = New-Object System.Windows.Forms.Button
    $btnDelF.Location = New-Object System.Drawing.Point(180, 404); $btnDelF.Size = New-Object System.Drawing.Size(180, 28)
    $btnDelF.Text = 'Remove folder'; $btnDelF.FlatStyle = 'Flat'; $btnDelF.ForeColor = $txtPri; $btnDelF.Font = $fntSmall
    $btnDelF.FlatAppearance.BorderColor = $clrBorder
    Add-Hover $btnDelF $bgSurface $bgHover
    $btnDelF.Add_Click({
        if ($state.curP -and $state.curF -and $state.data[$state.curP].Contains($state.curF)) {
            $state.data[$state.curP].Remove($state.curF); $state.curF = $null
            & $refreshFolders $null
        }
    })
    $dlg.Controls.Add($btnDelF)

    # Extension: dropdown + Add (chips render below)
    $extCombo = New-Object System.Windows.Forms.ComboBox
    $extCombo.Location = New-Object System.Drawing.Point(375, 64); $extCombo.Size = New-Object System.Drawing.Size(238, 24)
    $extCombo.DropDownStyle = 'DropDown'
    $extCombo.BackColor = $bgSurface; $extCombo.ForeColor = $txtPri; $extCombo.FlatStyle = 'Flat'
    foreach ($x in (Get-ExtList)) { [void]$extCombo.Items.Add($x) }
    $dlg.Controls.Add($extCombo)

    $addExt = {
        $e = $extCombo.Text.Trim()
        if (-not $e) { return }
        if (-not $e.StartsWith('.')) { $e = '.' + $e }
        $e = $e.ToLower()
        if (-not ($state.curP -and $state.curF)) {
            [System.Windows.Forms.MessageBox]::Show('Add or select a folder first.', 'No folder', 'OK', 'Information') | Out-Null
            return
        }
        if (-not $state.data[$state.curP][$state.curF].Contains($e)) {
            [void]$state.data[$state.curP][$state.curF].Add($e)
        }
        $extCombo.Text = ''; & $renderChips
    }
    $btnAddE = New-Object System.Windows.Forms.Button
    $btnAddE.Location = New-Object System.Drawing.Point(620, 63); $btnAddE.Size = New-Object System.Drawing.Size(115, 26)
    $btnAddE.Text = '+ Add'; $btnAddE.FlatStyle = 'Flat'; $btnAddE.ForeColor = $txtPri; $btnAddE.Font = $fntSmall
    $btnAddE.FlatAppearance.BorderColor = $clrBorder
    Add-Hover $btnAddE $bgSurface $bgHover
    $btnAddE.Add_Click($addExt)
    $dlg.Controls.Add($btnAddE)
    $extCombo.Add_KeyDown({ if ($_.KeyCode -eq 'Enter') { $_.SuppressKeyPress = $true; & $addExt } })

    # Embedded preset(s): load a ready-made profile into the builder
    $presetLbl = New-Object System.Windows.Forms.Label
    $presetLbl.Location = New-Object System.Drawing.Point(15, 485); $presetLbl.Size = New-Object System.Drawing.Size(46, 18)
    $presetLbl.Text = 'Preset:'; $presetLbl.ForeColor = $txtSec; $presetLbl.Font = $fntSmall
    $dlg.Controls.Add($presetLbl)

    $presetCombo = New-Object System.Windows.Forms.ComboBox
    $presetCombo.Location = New-Object System.Drawing.Point(62, 481); $presetCombo.Size = New-Object System.Drawing.Size(150, 24)
    $presetCombo.DropDownStyle = 'DropDownList'
    $presetCombo.BackColor = $bgSurface; $presetCombo.ForeColor = $txtPri; $presetCombo.FlatStyle = 'Flat'
    foreach ($pn in $PresetProfiles.Keys) { [void]$presetCombo.Items.Add($pn) }
    if ($presetCombo.Items.Count -gt 0) { $presetCombo.SelectedIndex = 0 }
    $dlg.Controls.Add($presetCombo)

    $btnPreset = New-Object System.Windows.Forms.Button
    $btnPreset.Location = New-Object System.Drawing.Point(220, 480); $btnPreset.Size = New-Object System.Drawing.Size(120, 28)
    $btnPreset.Text = 'Load preset'; $btnPreset.FlatStyle = 'Flat'; $btnPreset.ForeColor = $txtPri; $btnPreset.Font = $fntSmall
    $btnPreset.FlatAppearance.BorderColor = $clrBorder
    Add-Hover $btnPreset $bgSurface $bgHover
    $btnPreset.Add_Click({
        $pn = [string]$presetCombo.SelectedItem
        if (-not $pn) { return }
        if ($state.data.Contains($pn)) {
            $ans = [System.Windows.Forms.MessageBox]::Show("Profile '$pn' already exists. Overwrite it with the preset?", 'Overwrite?', 'YesNo', 'Question')
            if ($ans -ne 'Yes') { return }
        }
        $folders = [ordered]@{}
        foreach ($fk in $PresetProfiles[$pn].Keys) {
            $lst = New-Object System.Collections.Generic.List[string]
            foreach ($e in $PresetProfiles[$pn][$fk]) { [void]$lst.Add([string]$e) }
            $folders[$fk] = $lst
        }
        $state.data[$pn] = $folders
        if (-not $pl.Items.Contains($pn)) { [void]$pl.Items.Add($pn) }
        $pl.SelectedItem = $pn
        $state.curP = $pn; $state.curF = $null
        & $refreshFolders $null
    })
    $dlg.Controls.Add($btnPreset)

    # Save All / Cancel
    $btnSave = New-Object System.Windows.Forms.Button
    $btnSave.Location = New-Object System.Drawing.Point(500, 478); $btnSave.Size = New-Object System.Drawing.Size(120, 36)
    $btnSave.Text = 'Save All'; $btnSave.FlatStyle = 'Flat'; $btnSave.ForeColor = [System.Drawing.Color]::White
    $btnSave.Font = $fntBold; $btnSave.FlatAppearance.BorderSize = 0
    $btnSave.Cursor = [System.Windows.Forms.Cursors]::Hand
    Add-Hover $btnSave $clrAccent $clrAccentHi
    Set-Rounded $btnSave 10
    $btnSave.Add_Click({
        $obj = [ordered]@{}
        foreach ($pname in $state.data.Keys) {
            $folders = [ordered]@{}
            foreach ($fk in $state.data[$pname].Keys) { $folders[$fk] = @($state.data[$pname][$fk]) }
            $obj[$pname] = $folders
        }
        try {
            ($obj | ConvertTo-Json -Depth 6) | Set-Content -Path $profilesPath -Encoding UTF8 -ErrorAction Stop
            [System.Windows.Forms.MessageBox]::Show('Profiles saved.', 'Saved', 'OK', 'Information') | Out-Null
            $dlg.DialogResult = 'OK'; $dlg.Close()
        } catch {
            [System.Windows.Forms.MessageBox]::Show("Save failed: $_", 'Error', 'OK', 'Error') | Out-Null
        }
    })
    $dlg.Controls.Add($btnSave)

    $btnCancel = New-Object System.Windows.Forms.Button
    $btnCancel.Location = New-Object System.Drawing.Point(628, 478); $btnCancel.Size = New-Object System.Drawing.Size(96, 36)
    $btnCancel.Text = 'Cancel'; $btnCancel.FlatStyle = 'Flat'; $btnCancel.ForeColor = $txtSec; $btnCancel.Font = $fntUI
    $btnCancel.FlatAppearance.BorderColor = $clrBorder
    Add-Hover $btnCancel $bgSurface $bgHover
    $btnCancel.Add_Click({ $dlg.DialogResult = 'Cancel'; $dlg.Close() })
    $dlg.Controls.Add($btnCancel)

    Add-Type -AssemblyName Microsoft.VisualBasic
    & $loadData
    if ($pl.Items.Count -gt 0) { $pl.SelectedIndex = 0 }
    return ($dlg.ShowDialog())
}

# ── ABOUT / DISCLAIMER DIALOG ────────────────────────────────────────────────

function Show-Disclaimer {
    param([switch]$FirstRun)

    $dlg = New-Object System.Windows.Forms.Form
    $dlg.Text = if ($FirstRun) { 'Welcome to Folder Sorter' } else { 'About Folder Sorter' }
    $dlg.Width = 540; $dlg.Height = 440
    Set-DialogIcon $dlg
    $dlg.StartPosition = 'CenterScreen'
    $dlg.BackColor = $bgMain; $dlg.ForeColor = $txtPri; $dlg.Font = $fntUI
    $dlg.FormBorderStyle = 'FixedDialog'; $dlg.MaximizeBox = $false; $dlg.MinimizeBox = $false

    $h = New-Object System.Windows.Forms.Label
    $h.Location = New-Object System.Drawing.Point(20, 18); $h.Size = New-Object System.Drawing.Size(480, 28)
    $h.Text = "Folder Sorter  v$appVersion"; $h.Font = $fntTitle; $h.ForeColor = $clrAccent
    $dlg.Controls.Add($h)

    $body = New-Object System.Windows.Forms.TextBox
    $body.Location = New-Object System.Drawing.Point(20, 56); $body.Size = New-Object System.Drawing.Size(485, 290)
    $body.Multiline = $true; $body.ReadOnly = $true; $body.ScrollBars = 'Vertical'
    $body.BackColor = $bgInput; $body.ForeColor = $txtPri; $body.BorderStyle = 'FixedSingle'
    $body.Font = $fntSmall
    $body.Text = @"
A portable tool that organizes files into category folders by type.

TERMS OF USE  (summary)
- Provided "as is", with no warranty of any kind.
- Folder Sorter MOVES files on your computer. Use at your own risk.
- Always run a Dry Run first, and keep backups of important data.
- Undo is best-effort and only reverses the most recent sort.
- The author is not liable for any data loss or damage.

PRIVACY
- 100% local. No internet connection, no telemetry, no data collection.
- File names, sizes, dates and (optionally) headers/EXIF are read only on
  your machine, solely to decide where to move each file.

LICENSE
- MIT License. See LICENSE and docs\TERMS.md for the full text.

Copyright (c) 2026 Yasso (yassounasaidane@gmail.com)
"@
    $dlg.Controls.Add($body)

    if ($FirstRun) {
        $accept = New-Object System.Windows.Forms.Button
        $accept.Location = New-Object System.Drawing.Point(270, 358); $accept.Size = New-Object System.Drawing.Size(140, 40)
        $accept.Text = 'I Agree'; $accept.ForeColor = [System.Drawing.Color]::White
        $accept.FlatStyle = 'Flat'; $accept.FlatAppearance.BorderSize = 0; $accept.Font = $fntBold
        $accept.Cursor = [System.Windows.Forms.Cursors]::Hand
        Add-Hover $accept $clrAccent $clrAccentHi
        Set-Rounded $accept 10
        $accept.Add_Click({ $dlg.DialogResult = 'OK'; $dlg.Close() })
        $dlg.Controls.Add($accept); $dlg.AcceptButton = $accept

        $decline = New-Object System.Windows.Forms.Button
        $decline.Location = New-Object System.Drawing.Point(418, 358); $decline.Size = New-Object System.Drawing.Size(88, 40)
        $decline.Text = 'Decline'; $decline.ForeColor = $txtSec
        $decline.FlatStyle = 'Flat'; $decline.FlatAppearance.BorderColor = $clrBorder; $decline.Font = $fntUI
        Add-Hover $decline $bgSurface $bgHover
        $decline.Add_Click({ $dlg.DialogResult = 'Cancel'; $dlg.Close() })
        $dlg.Controls.Add($decline)
    } else {
        $ok = New-Object System.Windows.Forms.Button
        $ok.Location = New-Object System.Drawing.Point(418, 358); $ok.Size = New-Object System.Drawing.Size(88, 40)
        $ok.Text = 'Close'; $ok.ForeColor = $txtPri
        $ok.FlatStyle = 'Flat'; $ok.FlatAppearance.BorderColor = $clrBorder; $ok.Font = $fntUI
        Add-Hover $ok $bgSurface $bgHover
        $ok.Add_Click({ $dlg.Close() })
        $dlg.Controls.Add($ok); $dlg.AcceptButton = $ok
    }

    return ($dlg.ShowDialog())
}

# First-run gate: must accept terms once (marker stored in %APPDATA%)
if (-not (Test-Path $acceptMarker)) {
    if ((Show-Disclaimer -FirstRun) -ne 'OK') { return }
    try {
        if (-not (Test-Path $appDataDir)) { New-Item -ItemType Directory -Path $appDataDir -Force | Out-Null }
        "Accepted $appVersion on $(Get-Date -Format 'u')" | Set-Content -Path $acceptMarker -Encoding UTF8
    } catch { }
}

# ── MAIN FORM ────────────────────────────────────────────────────────────────

$form = New-Object System.Windows.Forms.Form
$form.Text = 'Folder Sorter'
$form.Width = 940
$form.Height = 660
$form.StartPosition = 'CenterScreen'
$form.BackColor = $bgMain
$form.ForeColor = $txtPri
$form.Font = $fntUI
$form.FormBorderStyle = 'FixedSingle'
$form.MaximizeBox = $false
if (Test-Path $logoPath) { try { $form.Icon = New-Object System.Drawing.Icon($logoPath) } catch {} }

# ── LEFT COLUMN ──────────────────────────────────────────────────────────────

# App logo beside the title
$logoPic = New-Object System.Windows.Forms.PictureBox
$logoPic.Location = New-Object System.Drawing.Point(18, 13)
$logoPic.Size = New-Object System.Drawing.Size(40, 40)
$logoPic.SizeMode = 'Zoom'
$logoPic.BackColor = $bgMain
if (Test-Path $logoPngPath) {
    try { $logoPic.Image = [System.Drawing.Image]::FromFile($logoPngPath) } catch {}
}
$form.Controls.Add($logoPic)

$titleLbl = New-Object System.Windows.Forms.Label
$titleLbl.Location = New-Object System.Drawing.Point(66, 15)
$titleLbl.Size = New-Object System.Drawing.Size(300, 28)
$titleLbl.Text = 'Folder Sorter'
$titleLbl.Font = $fntTitle
$titleLbl.ForeColor = $clrAccent
$form.Controls.Add($titleLbl)

$subLbl = New-Object System.Windows.Forms.Label
$subLbl.Location = New-Object System.Drawing.Point(68, 46)
$subLbl.Size = New-Object System.Drawing.Size(440, 15)
$subLbl.Text = 'Sort  ·  Preview  ·  Undo  ·  Profiles  —  with full control'
$subLbl.Font = $fntSmall
$subLbl.ForeColor = $txtSec
$form.Controls.Add($subLbl)

$titleLine = New-Object System.Windows.Forms.Panel
$titleLine.Location = New-Object System.Drawing.Point(20, 64)
$titleLine.Size = New-Object System.Drawing.Size(450, 1)
$titleLine.BackColor = $clrBorder
$form.Controls.Add($titleLine)

function New-SectionHeader {
    param([string]$text, [int]$y)
    $bar = New-Object System.Windows.Forms.Panel
    $bar.Location = New-Object System.Drawing.Point(20, $y)
    $bar.Size = New-Object System.Drawing.Size(3, 13)
    $bar.BackColor = $clrAccent
    $form.Controls.Add($bar)
    $lbl = New-Object System.Windows.Forms.Label
    $lbl.Location = New-Object System.Drawing.Point(28, $y)
    $lbl.Size = New-Object System.Drawing.Size(430, 13)
    $lbl.Text = $text
    $lbl.Font = $fntSect
    $lbl.ForeColor = $txtSec
    $form.Controls.Add($lbl)
}

# ── SECTION: TARGET FOLDER ───────────────────────────────────────────────────

New-SectionHeader 'TARGET FOLDER' 78

$folderPath = New-Object System.Windows.Forms.TextBox
$folderPath.Location = New-Object System.Drawing.Point(20, 95)
$folderPath.Size = New-Object System.Drawing.Size(344, 26)
$folderPath.Text = if ($StartFolder -and (Test-Path $StartFolder)) { $StartFolder } else { (Get-Location).Path }
$folderPath.BackColor = $bgInput
$folderPath.ForeColor = $txtPri
$folderPath.BorderStyle = 'FixedSingle'
$form.Controls.Add($folderPath)

$browseBtn = New-Object System.Windows.Forms.Button
$browseBtn.Location = New-Object System.Drawing.Point(371, 94)
$browseBtn.Size = New-Object System.Drawing.Size(91, 28)
$browseBtn.Text = 'Browse...'
$browseBtn.ForeColor = $txtPri
$browseBtn.FlatStyle = 'Flat'
$browseBtn.FlatAppearance.BorderColor = $clrBorder
$browseBtn.FlatAppearance.BorderSize = 1
$browseBtn.Font = $fntSmall
Add-Hover $browseBtn $bgSurface $bgHover
$browseBtn.Add_Click({
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    if (Test-Path $folderPath.Text) { $dialog.SelectedPath = $folderPath.Text }
    if ($dialog.ShowDialog() -eq 'OK') { $folderPath.Text = $dialog.SelectedPath }
})
$form.Controls.Add($browseBtn)

# ── SECTION: PROFILE ─────────────────────────────────────────────────────────

New-SectionHeader 'PROFILE' 134

$profileCombo = New-Object System.Windows.Forms.ComboBox
$profileCombo.Location = New-Object System.Drawing.Point(20, 151)
$profileCombo.Size = New-Object System.Drawing.Size(248, 26)
$profileCombo.DropDownStyle = 'DropDownList'
$profileCombo.BackColor = $bgSurface
$profileCombo.ForeColor = $txtPri
$profileCombo.FlatStyle = 'Flat'
$form.Controls.Add($profileCombo)

function Update-ProfileCombo {
    param([string]$select = 'Default (built-in)')
    $profileCombo.Items.Clear()
    [void]$profileCombo.Items.Add('Default (built-in)')
    foreach ($n in (Get-ProfileNames)) { [void]$profileCombo.Items.Add($n) }
    $idx = $profileCombo.Items.IndexOf($select)
    $profileCombo.SelectedIndex = if ($idx -ge 0) { $idx } else { 0 }
}

$manageBtn = New-Object System.Windows.Forms.Button
$manageBtn.Location = New-Object System.Drawing.Point(276, 150)
$manageBtn.Size = New-Object System.Drawing.Size(95, 28)
$manageBtn.Text = 'Manage...'
$manageBtn.ForeColor = $txtPri
$manageBtn.FlatStyle = 'Flat'
$manageBtn.FlatAppearance.BorderColor = $clrBorder
$manageBtn.FlatAppearance.BorderSize = 1
$manageBtn.Font = $fntSmall
Add-Hover $manageBtn $bgSurface $bgHover
$manageBtn.Add_Click({
    Show-ProfileManager | Out-Null
    Update-ProfileCombo $profileCombo.Text
})
$form.Controls.Add($manageBtn)

# ── SECTION: OPTIONS (two columns) ───────────────────────────────────────────

New-SectionHeader 'OPTIONS' 192

function New-CheckBox {
    param([string]$text, [int]$x, [int]$y)
    $cb = New-Object System.Windows.Forms.CheckBox
    $cb.Location = New-Object System.Drawing.Point($x, $y)
    $cb.Size = New-Object System.Drawing.Size(222, 22)
    $cb.Text = $text
    $cb.ForeColor = $txtPri
    Set-CheckStyle $cb
    $form.Controls.Add($cb)
    return $cb
}

$colA = 20; $colB = 245
$dryRun    = New-CheckBox 'Dry Run'    $colA 212
$recursive = New-CheckBox 'Recursive'  $colA 236
$byDate    = New-CheckBox 'By Date'    $colA 260
$undo      = New-CheckBox 'Undo'       $colA 284
$dupes     = New-CheckBox 'Dupes'      $colB 212
$watch     = New-CheckBox 'Watch'      $colB 236
$magicByte = New-CheckBox 'Magic Byte' $colB 260
$exifDate  = New-CheckBox 'Exif Date'  $colB 284

$dryRun.Add_MouseHover({})

# ── SECTION: ADVANCED ────────────────────────────────────────────────────────

New-SectionHeader 'ADVANCED' 320

function New-AdvRow {
    param([string]$label, [string]$default, [int]$y)
    $cb = New-Object System.Windows.Forms.CheckBox
    $cb.Location = New-Object System.Drawing.Point(20, $y)
    $cb.Size = New-Object System.Drawing.Size(150, 22)
    $cb.Text = $label
    $cb.ForeColor = $txtPri
    Set-CheckStyle $cb
    $form.Controls.Add($cb)
    $tb = New-Object System.Windows.Forms.TextBox
    $tb.Location = New-Object System.Drawing.Point(175, $y)
    $tb.Size = New-Object System.Drawing.Size(287, 22)
    $tb.Text = $default
    $tb.Enabled = $false
    $tb.BackColor = $bgSurface
    $tb.ForeColor = $txtPri
    $tb.BorderStyle = 'FixedSingle'
    $form.Controls.Add($tb)
    $cb.Add_CheckedChanged({
        $tb.Enabled = $cb.Checked
        $tb.BackColor = if ($cb.Checked) { $bgInput } else { $bgSurface }
    }.GetNewClosure())
    return @($cb, $tb)
}

$excludeRow    = New-AdvRow 'Exclude pattern:'   '*.tmp'    338
$excludeCheckbox = $excludeRow[0]; $excludeText = $excludeRow[1]

# Exclude extension picker (dropdown) — fills the pattern as *<ext>; manual edits still allowed
$excludeText.Size = New-Object System.Drawing.Size(185, 22)
$excludeCombo = New-Object System.Windows.Forms.ComboBox
$excludeCombo.Location = New-Object System.Drawing.Point(366, 337); $excludeCombo.Size = New-Object System.Drawing.Size(96, 24)
$excludeCombo.DropDownStyle = 'DropDownList'; $excludeCombo.DropDownWidth = 170
$excludeCombo.BackColor = $bgSurface; $excludeCombo.ForeColor = $txtPri; $excludeCombo.FlatStyle = 'Flat'
$excludeCombo.Enabled = $false
[void]$excludeCombo.Items.Add('+ ext')
foreach ($x in (Get-ExtList)) { [void]$excludeCombo.Items.Add($x) }
$excludeCombo.SelectedIndex = 0
$excludeCombo.Add_SelectedIndexChanged({
    if ($excludeCombo.SelectedIndex -gt 0) {
        $excludeText.Text = '*' + $excludeCombo.SelectedItem
        $excludeCombo.SelectedIndex = 0
    }
})
$excludeCheckbox.Add_CheckedChanged({ $excludeCombo.Enabled = $excludeCheckbox.Checked })
$form.Controls.Add($excludeCombo)
$excludeDirRow = New-AdvRow 'Exclude folder:'    'Backups'  366
$excludeDirCheckbox = $excludeDirRow[0]; $excludeDirText = $excludeDirRow[1]
$olderRow      = New-AdvRow 'Older Than (days):' '30'       394
$olderCheckbox = $olderRow[0]; $olderText = $olderRow[1]
$minSizeRow    = New-AdvRow 'Min Size (bytes):'  '1000000'  422
$minSizeCheckbox = $minSizeRow[0]; $minSizeText = $minSizeRow[1]

# Config file row (checkbox + textbox + browse)
$configCheckbox = New-Object System.Windows.Forms.CheckBox
$configCheckbox.Location = New-Object System.Drawing.Point(20, 450)
$configCheckbox.Size = New-Object System.Drawing.Size(150, 22)
$configCheckbox.Text = 'Config file (JSON):'
$configCheckbox.ForeColor = $txtPri
Set-CheckStyle $configCheckbox
$form.Controls.Add($configCheckbox)

$configText = New-Object System.Windows.Forms.TextBox
$configText.Location = New-Object System.Drawing.Point(175, 450)
$configText.Size = New-Object System.Drawing.Size(200, 22)
$configText.Enabled = $false
$configText.BackColor = $bgSurface
$configText.ForeColor = $txtPri
$configText.BorderStyle = 'FixedSingle'
$form.Controls.Add($configText)

$configBrowse = New-Object System.Windows.Forms.Button
$configBrowse.Location = New-Object System.Drawing.Point(382, 449)
$configBrowse.Size = New-Object System.Drawing.Size(80, 24)
$configBrowse.Text = 'Browse...'
$configBrowse.ForeColor = $txtPri
$configBrowse.FlatStyle = 'Flat'
$configBrowse.FlatAppearance.BorderColor = $clrBorder
$configBrowse.Font = $fntSmall
$configBrowse.Enabled = $false
Add-Hover $configBrowse $bgSurface $bgHover
$configBrowse.Add_Click({
    $ofd = New-Object System.Windows.Forms.OpenFileDialog
    $ofd.Filter = 'JSON files (*.json)|*.json|All files (*.*)|*.*'
    if ($ofd.ShowDialog() -eq 'OK') { $configText.Text = $ofd.FileName }
})
$form.Controls.Add($configBrowse)

$configCheckbox.Add_CheckedChanged({
    $configText.Enabled = $configCheckbox.Checked
    $configBrowse.Enabled = $configCheckbox.Checked
    $configText.BackColor = if ($configCheckbox.Checked) { $bgInput } else { $bgSurface }
})

# ── UNDO mutual exclusion ────────────────────────────────────────────────────

$undo.Add_CheckedChanged({
    $others = @($dryRun, $recursive, $byDate, $dupes, $watch, $magicByte, $exifDate,
                $excludeCheckbox, $excludeDirCheckbox, $olderCheckbox, $minSizeCheckbox, $configCheckbox)
    foreach ($ctrl in $others) {
        $ctrl.Enabled = -not $undo.Checked
        if ($undo.Checked) { $ctrl.Checked = $false }
    }
    $profileCombo.Enabled = -not $undo.Checked
})

# ── BUTTONS ───────────────────────────────────────────────────────────────────

$executeBtn = New-Object System.Windows.Forms.Button
$executeBtn.Location = New-Object System.Drawing.Point(20, 492)
$executeBtn.Size = New-Object System.Drawing.Size(200, 46)
$executeBtn.Text = 'Execute Sort'
$executeBtn.ForeColor = [System.Drawing.Color]::White
$executeBtn.FlatStyle = 'Flat'
$executeBtn.FlatAppearance.BorderSize = 0
$executeBtn.Font = $fntBold
$executeBtn.Cursor = [System.Windows.Forms.Cursors]::Hand
Add-Hover $executeBtn $clrAccent $clrAccentHi
Set-Rounded $executeBtn 12
$form.Controls.Add($executeBtn)

$helpBtn = New-Object System.Windows.Forms.Button
$helpBtn.Location = New-Object System.Drawing.Point(228, 492)
$helpBtn.Size = New-Object System.Drawing.Size(110, 46)
$helpBtn.Text = 'Help'
$helpBtn.ForeColor = $txtPri
$helpBtn.FlatStyle = 'Flat'
$helpBtn.FlatAppearance.BorderColor = $clrBorder
$helpBtn.FlatAppearance.BorderSize = 1
$helpBtn.Font = $fntUI
Add-Hover $helpBtn $bgSurface $bgHover
$form.Controls.Add($helpBtn)

$closeBtn = New-Object System.Windows.Forms.Button
$closeBtn.Location = New-Object System.Drawing.Point(346, 492)
$closeBtn.Size = New-Object System.Drawing.Size(116, 46)
$closeBtn.Text = 'Close'
$closeBtn.ForeColor = $txtSec
$closeBtn.FlatStyle = 'Flat'
$closeBtn.FlatAppearance.BorderColor = $clrBorder
$closeBtn.FlatAppearance.BorderSize = 1
$closeBtn.Font = $fntUI
Add-Hover $closeBtn $bgSurface $bgHover
$closeBtn.Add_Click({ $form.Close() })
$form.Controls.Add($closeBtn)

# About / Terms link
$aboutLink = New-Object System.Windows.Forms.LinkLabel
$aboutLink.Location = New-Object System.Drawing.Point(20, 548)
$aboutLink.Size = New-Object System.Drawing.Size(200, 16)
$aboutLink.Text = "About  ·  Terms & Privacy"
$aboutLink.Font = $fntSmall
$aboutLink.LinkColor = $txtSec
$aboutLink.ActiveLinkColor = $clrAccent
$aboutLink.LinkBehavior = 'HoverUnderline'
$aboutLink.Add_LinkClicked({ Show-Disclaimer | Out-Null })
$form.Controls.Add($aboutLink)

# ── SEPARATOR ────────────────────────────────────────────────────────────────

$sep = New-Object System.Windows.Forms.Panel
$sep.Location = New-Object System.Drawing.Point(487, 10)
$sep.Size = New-Object System.Drawing.Size(1, 595)
$sep.BackColor = $clrBorder
$form.Controls.Add($sep)

# ── RIGHT COLUMN — output panel ──────────────────────────────────────────────

$bar4 = New-Object System.Windows.Forms.Panel
$bar4.Location = New-Object System.Drawing.Point(505, 15)
$bar4.Size = New-Object System.Drawing.Size(3, 13)
$bar4.BackColor = $clrAccent
$form.Controls.Add($bar4)

$outputLabel = New-Object System.Windows.Forms.Label
$outputLabel.Location = New-Object System.Drawing.Point(513, 15)
$outputLabel.Size = New-Object System.Drawing.Size(60, 13)
$outputLabel.Text = 'OUTPUT'
$outputLabel.Font = $fntSect
$outputLabel.ForeColor = $txtSec
$form.Controls.Add($outputLabel)

$statusLabel = New-Object System.Windows.Forms.Label
$statusLabel.Location = New-Object System.Drawing.Point(580, 13)
$statusLabel.Size = New-Object System.Drawing.Size(240, 18)
$statusLabel.Text = ''
$statusLabel.Font = $fntSmall
$statusLabel.ForeColor = $txtSec
$form.Controls.Add($statusLabel)

$clearOutputBtn = New-Object System.Windows.Forms.Button
$clearOutputBtn.Location = New-Object System.Drawing.Point(853, 9)
$clearOutputBtn.Size = New-Object System.Drawing.Size(58, 24)
$clearOutputBtn.Text = 'Clear'
$clearOutputBtn.ForeColor = $txtSec
$clearOutputBtn.FlatStyle = 'Flat'
$clearOutputBtn.FlatAppearance.BorderColor = $clrBorder
$clearOutputBtn.Font = $fntSmall
Add-Hover $clearOutputBtn $bgSurface $bgHover
$clearOutputBtn.Add_Click({ $outputBox.Clear(); $statusLabel.Text = '' })
$form.Controls.Add($clearOutputBtn)

# Search box for filtering output lines
$searchBox = New-Object System.Windows.Forms.TextBox
$searchBox.Location = New-Object System.Drawing.Point(505, 38)
$searchBox.Size = New-Object System.Drawing.Size(406, 24)
$searchBox.BackColor = $bgInput
$searchBox.ForeColor = $txtPri
$searchBox.BorderStyle = 'FixedSingle'
$searchBox.Font = $fntUI
$form.Controls.Add($searchBox)

# Placeholder behavior for search box
$searchPlaceholder = 'Filter output...'
$searchBox.Text = $searchPlaceholder
$searchBox.ForeColor = $txtSec
$searchBox.Add_GotFocus({
    if ($searchBox.Text -eq $searchPlaceholder) { $searchBox.Text = ''; $searchBox.ForeColor = $txtPri }
})
$searchBox.Add_LostFocus({
    if ($searchBox.Text -eq '') { $searchBox.Text = $searchPlaceholder; $searchBox.ForeColor = $txtSec }
})

$outputBox = New-Object System.Windows.Forms.RichTextBox
$outputBox.Location = New-Object System.Drawing.Point(505, 70)
$outputBox.Size = New-Object System.Drawing.Size(406, 535)
$outputBox.ReadOnly = $true
$outputBox.BackColor = $bgInput
$outputBox.ForeColor = [System.Drawing.Color]::FromArgb(201, 209, 217)
$outputBox.Font = $fntMono
$outputBox.ScrollBars = 'Vertical'
$outputBox.BorderStyle = 'None'
$outputBox.HideSelection = $false
$form.Controls.Add($outputBox)

# Live highlight of search term
$searchBox.Add_TextChanged({
    if ($searchBox.Text -eq $searchPlaceholder -or $searchBox.Text -eq '') { return }
    $term = $searchBox.Text
    $start = $outputBox.Text.IndexOf($term, [System.StringComparison]::OrdinalIgnoreCase)
    if ($start -ge 0) {
        $outputBox.Select($start, $term.Length)
        $outputBox.ScrollToCaret()
    }
})

# ── OUTPUT COLORS + HELPERS ──────────────────────────────────────────────────

$clrText    = [System.Drawing.Color]::FromArgb(201, 209, 217)
$clrMove    = [System.Drawing.Color]::FromArgb(88, 166, 255)
$clrSuccess = [System.Drawing.Color]::FromArgb(63, 185, 80)
$clrError   = [System.Drawing.Color]::FromArgb(248, 81, 73)
$clrWarn    = [System.Drawing.Color]::FromArgb(210, 153, 34)
$clrHeader  = [System.Drawing.Color]::FromArgb(188, 140, 255)
$clrPreview = [System.Drawing.Color]::FromArgb(255, 166, 87)

function Add-OutputLine {
    param([string]$text, [System.Drawing.Color]$color)
    $outputBox.SelectionStart = $outputBox.TextLength
    $outputBox.SelectionLength = 0
    $outputBox.SelectionColor = $color
    $outputBox.AppendText($text + "`n")
    $outputBox.ScrollToCaret()
}

function Add-Divider {
    Add-OutputLine ('─' * 56) ([System.Drawing.Color]::FromArgb(48, 54, 61))
}

# ── EXECUTE HANDLER ──────────────────────────────────────────────────────────

$executeBtn.Add_Click({
    if (-not (Test-Path $folderPath.Text)) {
        [System.Windows.Forms.MessageBox]::Show('Folder does not exist!', 'Error', 'OK', 'Error')
        return
    }

    $sortScript = Join-Path $scriptDir 'sort_folder.ps1'
    if (-not (Test-Path $sortScript)) {
        [System.Windows.Forms.MessageBox]::Show("Cannot find sort_folder.ps1 at: $sortScript", 'Error', 'OK', 'Error')
        return
    }

    $argList = "-NoProfile -ExecutionPolicy RemoteSigned -File `"$sortScript`" -Folder `"$($folderPath.Text)`""
    if ($dryRun.Checked)          { $argList += ' -DryRun' }
    if ($recursive.Checked)       { $argList += ' -Recursive' }
    if ($byDate.Checked)          { $argList += ' -ByDate' }
    if ($undo.Checked)            { $argList += ' -Undo' }
    if ($dupes.Checked)           { $argList += ' -Dupes' }
    if ($magicByte.Checked)       { $argList += ' -MagicByte' }
    if ($exifDate.Checked)        { $argList += ' -ExifDate' }
    if ($excludeCheckbox.Checked)    { $argList += " -Exclude `"$($excludeText.Text)`"" }
    if ($excludeDirCheckbox.Checked) { $argList += " -ExcludeDir `"$($excludeDirText.Text)`"" }
    if ($olderCheckbox.Checked)   { $argList += " -OlderThan $($olderText.Text)" }
    if ($minSizeCheckbox.Checked) { $argList += " -MinSize $($minSizeText.Text)" }
    if ($configCheckbox.Checked -and $configText.Text) { $argList += " -Config `"$($configText.Text)`"" }
    if ($profileCombo.SelectedIndex -gt 0) { $argList += " -ProfileName `"$($profileCombo.Text)`"" }

    # Watch runs indefinitely; needs its own interactive window
    if ($watch.Checked) {
        $watchArgs = "-NoProfile -ExecutionPolicy RemoteSigned -NoExit " + $argList.Substring($argList.IndexOf('-File'))
        $watchArgs += ' -Watch'
        Start-Process powershell -ArgumentList $watchArgs
        $statusLabel.Text = 'Watch started in separate window'
        $statusLabel.ForeColor = $clrAccent
        return
    }

    $outputBox.Clear()

    $ts   = (Get-Date).ToString('HH:mm:ss')
    $mode = if ($dryRun.Checked) { 'Dry Run' } elseif ($undo.Checked) { 'Undo' } else { 'Sort' }
    if ($profileCombo.SelectedIndex -gt 0) { $mode += " [$($profileCombo.Text)]" }
    $dir  = Split-Path $folderPath.Text -Leaf
    Add-OutputLine "  `u{25B6}  $ts  `u{00B7}  $mode  `u{00B7}  $dir" $clrHeader
    Add-Divider

    $statusLabel.Text = 'Running...'
    $statusLabel.ForeColor = $clrWarn
    $form.Cursor = [System.Windows.Forms.Cursors]::WaitCursor
    $executeBtn.Enabled = $false
    $form.Refresh()

    try {
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = 'powershell.exe'
        $psi.Arguments = $argList
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.UseShellExecute = $false
        $psi.CreateNoWindow = $true
        $psi.WindowStyle = [System.Diagnostics.ProcessWindowStyle]::Hidden

        $proc = [System.Diagnostics.Process]::Start($psi)
        $stdoutTask = $proc.StandardOutput.ReadToEndAsync()
        $stderrTask = $proc.StandardError.ReadToEndAsync()
        $proc.WaitForExit()
        $stdout = $stdoutTask.Result
        $stderr = $stderrTask.Result

        $moveCount = 0; $errCount = 0; $warnCount = 0

        foreach ($line in ($stdout -split "`r?`n")) {
            if ($line -match '^ERROR:') {
                $errCount++
                Add-OutputLine "  `u{2715}  $line" $clrError
            } elseif ($line -match 'WARNING:|No undo log') {
                $warnCount++
                Add-OutputLine "  `u{26A0}  $line" $clrWarn
            } elseif ($line -match ' -> ') {
                $moveCount++
                Add-OutputLine "  `u{2192}  $line" $clrMove
            } elseif ($line -match '^Moved:|^Restored|^Using profile') {
                Add-OutputLine "  `u{2713}  $line" $clrSuccess
            } elseif ($line -match 'Preview only|^Skipped:') {
                Add-OutputLine "  `u{25C8}  $line" $clrPreview
            } elseif ($line.Trim() -ne '') {
                Add-OutputLine "     $line" $clrText
            }
        }

        if ($stderr.Trim()) {
            $errCount++
            Add-OutputLine "  `u{2715}  STDERR: $($stderr.Trim())" $clrError
        }

        Add-Divider
        $noun = if ($dryRun.Checked) { 'previewed' } elseif ($undo.Checked) { 'restored' } else { 'moved' }
        $summary = "  $moveCount file$(if ($moveCount -ne 1){'s'}) $noun"
        if ($warnCount -gt 0) { $summary += "  `u{00B7}  $warnCount warning$(if ($warnCount -ne 1){'s'})" }
        if ($errCount  -gt 0) { $summary += "  `u{00B7}  $errCount error$(if ($errCount -ne 1){'s'})" }
        $sumColor = if ($errCount -gt 0) { $clrError } elseif ($warnCount -gt 0) { $clrWarn } else { $clrSuccess }
        Add-OutputLine $summary $sumColor

        if ($proc.ExitCode -eq 0) {
            $statusLabel.Text = 'Done'
            $statusLabel.ForeColor = $clrSuccess
        } else {
            $statusLabel.Text = "Exit $($proc.ExitCode)"
            $statusLabel.ForeColor = $clrError
        }
    } catch {
        Add-OutputLine "  `u{2715}  ERROR: $_" $clrError
        $statusLabel.Text = 'Error'
        $statusLabel.ForeColor = $clrError
    } finally {
        $form.Cursor = [System.Windows.Forms.Cursors]::Default
        $executeBtn.Enabled = $true
    }
})

# ── HELP HANDLER ─────────────────────────────────────────────────────────────

$helpBtn.Add_Click({
    $outputBox.Clear()
    Add-OutputLine "  Folder Sorter — Quick Help" $clrHeader
    Add-Divider
    Add-OutputLine "  OPTIONS" $clrAccent
    Add-OutputLine "    Dry Run     Preview moves without changing anything" $clrText
    Add-OutputLine "    Recursive   Also pull files out of subfolders" $clrText
    Add-OutputLine "    By Date     Add YYYY-MM-DD subfolders per category" $clrText
    Add-OutputLine "    Undo        Restore the last sort (exclusive)" $clrText
    Add-OutputLine "    Dupes       Move duplicate files to Duplicates/" $clrText
    Add-OutputLine "    Watch       Auto-sort new files (separate window)" $clrText
    Add-OutputLine "    Magic Byte  Detect type by file signature" $clrText
    Add-OutputLine "    Exif Date   Use photo EXIF date for By Date" $clrText
    Add-OutputLine "  ADVANCED" $clrAccent
    Add-OutputLine "    Exclude pattern   Skip files (e.g. *.tmp)" $clrText
    Add-OutputLine "    Exclude folder    Skip a subfolder by name" $clrText
    Add-OutputLine "    Older Than        Only files older than N days" $clrText
    Add-OutputLine "    Min Size          Only files >= N bytes" $clrText
    Add-OutputLine "    Config file       Load custom rules (JSON)" $clrText
    Add-OutputLine "  PROFILES" $clrAccent
    Add-OutputLine "    Pick a saved profile, or click Manage to create" $clrText
    Add-OutputLine "    custom folder + extension sets." $clrText
    Add-Divider
    Add-OutputLine "  Tip: always Dry Run first." $clrPreview
})

# ── TOOLTIPS ─────────────────────────────────────────────────────────────────

$tip.SetToolTip($folderPath,          'The folder whose files will be sorted')
$tip.SetToolTip($browseBtn,           'Pick a folder to sort')
$tip.SetToolTip($profileCombo,        'Use a saved profile (custom folders + extensions) instead of the built-in categories')
$tip.SetToolTip($manageBtn,           'Create, edit, or delete profiles')
$tip.SetToolTip($dryRun,              'Preview every move without changing anything on disk')
$tip.SetToolTip($recursive,           'Also sort files found inside subfolders')
$tip.SetToolTip($byDate,              'Add YYYY-MM-DD date subfolders inside each category')
$tip.SetToolTip($undo,                'Restore the most recent sort (cannot be combined with other options)')
$tip.SetToolTip($dupes,               'Detect duplicate files by content and move extras to Duplicates\')
$tip.SetToolTip($watch,               'Keep watching the folder and auto-sort new files (opens a separate window)')
$tip.SetToolTip($magicByte,           "Detect each file's real type from its signature, not its extension")
$tip.SetToolTip($exifDate,            'For photos, use the EXIF date taken when sorting By Date')
$tip.SetToolTip($excludeCheckbox,     'Skip files matching a wildcard pattern (e.g. *.tmp)')
$tip.SetToolTip($excludeText,         'Wildcard pattern of files to skip')
$tip.SetToolTip($excludeCombo,        'Pick a common extension to skip')
$tip.SetToolTip($excludeDirCheckbox,  'Skip a subfolder by name (used with Recursive)')
$tip.SetToolTip($olderCheckbox,       'Only sort files older than the given number of days')
$tip.SetToolTip($minSizeCheckbox,     'Only sort files at least this many bytes')
$tip.SetToolTip($configCheckbox,      'Load custom category rules from a JSON file')
$tip.SetToolTip($executeBtn,          'Run the sort with the selected options')
$tip.SetToolTip($helpBtn,             'Show a quick reference of all options')
$tip.SetToolTip($closeBtn,            'Close Folder Sorter')
$tip.SetToolTip($searchBox,           'Type to find and highlight text in the output')
$tip.SetToolTip($clearOutputBtn,      'Clear the output panel')

# ── INIT ─────────────────────────────────────────────────────────────────────

Update-ProfileCombo
Add-OutputLine '  Pick a folder, choose options, then Execute Sort.' $txtSec
Add-OutputLine '  Tip: enable Dry Run first to preview without moving files.' $txtSec
$form.ShowDialog() | Out-Null
