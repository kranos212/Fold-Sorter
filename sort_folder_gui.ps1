Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# ── THEME PALETTE ────────────────────────────────────────────────────────────

$bgMain    = [System.Drawing.Color]::FromArgb(15, 17, 23)
$bgSurface = [System.Drawing.Color]::FromArgb(22, 27, 34)
$bgInput   = [System.Drawing.Color]::FromArgb(13, 17, 23)
$clrBorder = [System.Drawing.Color]::FromArgb(48, 54, 61)
$txtPri    = [System.Drawing.Color]::FromArgb(230, 237, 243)
$txtSec    = [System.Drawing.Color]::FromArgb(139, 148, 158)
$clrAccent = [System.Drawing.Color]::FromArgb(56, 139, 253)
$clrGreen  = [System.Drawing.Color]::FromArgb(63, 185, 80)
$clrRed    = [System.Drawing.Color]::FromArgb(248, 81, 73)
$clrAmber  = [System.Drawing.Color]::FromArgb(210, 153, 34)

$fntTitle  = New-Object System.Drawing.Font('Segoe UI', 14, [System.Drawing.FontStyle]::Bold)
$fntBold   = New-Object System.Drawing.Font('Segoe UI', 9.5, [System.Drawing.FontStyle]::Bold)
$fntUI     = New-Object System.Drawing.Font('Segoe UI', 9.5)
$fntSmall  = New-Object System.Drawing.Font('Segoe UI', 8)
$fntSect   = New-Object System.Drawing.Font('Segoe UI', 7.5, [System.Drawing.FontStyle]::Bold)
$fntMono   = New-Object System.Drawing.Font('Consolas', 9)

# ── FORM ─────────────────────────────────────────────────────────────────────

$form = New-Object System.Windows.Forms.Form
$form.Text = 'Folder Sorter'
$form.Width = 920
$form.Height = 590
$form.StartPosition = 'CenterScreen'
$form.BackColor = $bgMain
$form.ForeColor = $txtPri
$form.Font = $fntUI

# ── LEFT COLUMN ──────────────────────────────────────────────────────────────

# App title + subtitle
$titleLbl = New-Object System.Windows.Forms.Label
$titleLbl.Location = New-Object System.Drawing.Point(20, 15)
$titleLbl.Size = New-Object System.Drawing.Size(300, 28)
$titleLbl.Text = 'Folder Sorter'
$titleLbl.Font = $fntTitle
$titleLbl.ForeColor = $clrAccent
$titleLbl.BackColor = $bgMain
$form.Controls.Add($titleLbl)

$subLbl = New-Object System.Windows.Forms.Label
$subLbl.Location = New-Object System.Drawing.Point(22, 46)
$subLbl.Size = New-Object System.Drawing.Size(440, 15)
$subLbl.Text = 'Sort  ·  Preview  ·  Undo  —  with full control'
$subLbl.Font = $fntSmall
$subLbl.ForeColor = $txtSec
$subLbl.BackColor = $bgMain
$form.Controls.Add($subLbl)

# Divider under title
$titleLine = New-Object System.Windows.Forms.Panel
$titleLine.Location = New-Object System.Drawing.Point(20, 64)
$titleLine.Size = New-Object System.Drawing.Size(450, 1)
$titleLine.BackColor = $clrBorder
$form.Controls.Add($titleLine)

# ── SECTION: TARGET FOLDER ───────────────────────────────────────────────────

$bar1 = New-Object System.Windows.Forms.Panel
$bar1.Location = New-Object System.Drawing.Point(20, 78)
$bar1.Size = New-Object System.Drawing.Size(3, 13)
$bar1.BackColor = $clrAccent
$form.Controls.Add($bar1)

$folderSectLbl = New-Object System.Windows.Forms.Label
$folderSectLbl.Location = New-Object System.Drawing.Point(28, 78)
$folderSectLbl.Size = New-Object System.Drawing.Size(430, 13)
$folderSectLbl.Text = 'TARGET FOLDER'
$folderSectLbl.Font = $fntSect
$folderSectLbl.ForeColor = $txtSec
$folderSectLbl.BackColor = $bgMain
$form.Controls.Add($folderSectLbl)

$folderPath = New-Object System.Windows.Forms.TextBox
$folderPath.Location = New-Object System.Drawing.Point(20, 95)
$folderPath.Size = New-Object System.Drawing.Size(344, 26)
$folderPath.Text = (Get-Location).Path
$folderPath.BackColor = $bgSurface
$folderPath.ForeColor = $txtPri
$folderPath.BorderStyle = 'FixedSingle'
$form.Controls.Add($folderPath)

$browseBtn = New-Object System.Windows.Forms.Button
$browseBtn.Location = New-Object System.Drawing.Point(371, 94)
$browseBtn.Size = New-Object System.Drawing.Size(91, 28)
$browseBtn.Text = 'Browse...'
$browseBtn.BackColor = $bgSurface
$browseBtn.ForeColor = $txtPri
$browseBtn.FlatStyle = 'Flat'
$browseBtn.FlatAppearance.BorderColor = $clrBorder
$browseBtn.FlatAppearance.BorderSize = 1
$browseBtn.Font = $fntSmall
$browseBtn.Add_Click({
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    $dialog.SelectedPath = $folderPath.Text
    if ($dialog.ShowDialog() -eq 'OK') { $folderPath.Text = $dialog.SelectedPath }
})
$form.Controls.Add($browseBtn)

# ── SECTION: OPTIONS ─────────────────────────────────────────────────────────

$bar2 = New-Object System.Windows.Forms.Panel
$bar2.Location = New-Object System.Drawing.Point(20, 136)
$bar2.Size = New-Object System.Drawing.Size(3, 13)
$bar2.BackColor = $clrAccent
$form.Controls.Add($bar2)

$optSectLbl = New-Object System.Windows.Forms.Label
$optSectLbl.Location = New-Object System.Drawing.Point(28, 136)
$optSectLbl.Size = New-Object System.Drawing.Size(430, 13)
$optSectLbl.Text = 'OPTIONS'
$optSectLbl.Font = $fntSect
$optSectLbl.ForeColor = $txtSec
$optSectLbl.BackColor = $bgMain
$form.Controls.Add($optSectLbl)

function New-CheckBox {
    param([string]$text, [int]$y)
    $cb = New-Object System.Windows.Forms.CheckBox
    $cb.Location = New-Object System.Drawing.Point(20, $y)
    $cb.Size = New-Object System.Drawing.Size(455, 22)
    $cb.Text = $text
    $cb.ForeColor = $txtPri
    $cb.BackColor = $bgMain
    $form.Controls.Add($cb)
    return $cb
}

$dryRun    = New-CheckBox 'Dry Run       Preview without moving files'        152
$recursive = New-CheckBox 'Recursive     Sort files in subfolders'             176
$byDate    = New-CheckBox 'By Date       Add YYYY-MM-DD subfolders'            200
$undo      = New-CheckBox 'Undo          Restore from last sort'               224
$dupes     = New-CheckBox 'Dupes         Find duplicate files'                 248
$watch     = New-CheckBox 'Watch         Auto-sort  ·  opens separate window'  272
$magicByte = New-CheckBox 'Magic Byte    Detect types by file signature'       296

$undo.Add_CheckedChanged({
    $incompatible = @($dryRun, $recursive, $byDate, $dupes, $watch, $magicByte, $excludeCheckbox, $olderCheckbox, $minSizeCheckbox)
    foreach ($ctrl in $incompatible) {
        $ctrl.Enabled = -not $undo.Checked
        if ($undo.Checked) { $ctrl.Checked = $false }
    }
    $excludeText.Enabled = $false
    $olderText.Enabled   = $false
    $minSizeText.Enabled = $false
})

# ── SECTION: ADVANCED ────────────────────────────────────────────────────────

$bar3 = New-Object System.Windows.Forms.Panel
$bar3.Location = New-Object System.Drawing.Point(20, 330)
$bar3.Size = New-Object System.Drawing.Size(3, 13)
$bar3.BackColor = $clrAccent
$form.Controls.Add($bar3)

$advSectLbl = New-Object System.Windows.Forms.Label
$advSectLbl.Location = New-Object System.Drawing.Point(28, 330)
$advSectLbl.Size = New-Object System.Drawing.Size(430, 13)
$advSectLbl.Text = 'ADVANCED'
$advSectLbl.Font = $fntSect
$advSectLbl.ForeColor = $txtSec
$advSectLbl.BackColor = $bgMain
$form.Controls.Add($advSectLbl)

$excludeCheckbox = New-Object System.Windows.Forms.CheckBox
$excludeCheckbox.Location = New-Object System.Drawing.Point(20, 348)
$excludeCheckbox.Size = New-Object System.Drawing.Size(152, 22)
$excludeCheckbox.Text = 'Exclude pattern:'
$excludeCheckbox.ForeColor = $txtPri
$excludeCheckbox.BackColor = $bgMain
$form.Controls.Add($excludeCheckbox)

$excludeText = New-Object System.Windows.Forms.TextBox
$excludeText.Location = New-Object System.Drawing.Point(177, 348)
$excludeText.Size = New-Object System.Drawing.Size(285, 22)
$excludeText.Text = '*.tmp'
$excludeText.Enabled = $false
$excludeText.BackColor = $bgSurface
$excludeText.ForeColor = $txtPri
$excludeText.BorderStyle = 'FixedSingle'
$form.Controls.Add($excludeText)
$excludeCheckbox.Add_CheckedChanged({
    $excludeText.Enabled  = $excludeCheckbox.Checked
    $excludeText.BackColor = if ($excludeCheckbox.Checked) { $bgInput } else { $bgSurface }
})

$olderCheckbox = New-Object System.Windows.Forms.CheckBox
$olderCheckbox.Location = New-Object System.Drawing.Point(20, 376)
$olderCheckbox.Size = New-Object System.Drawing.Size(152, 22)
$olderCheckbox.Text = 'Older Than (days):'
$olderCheckbox.ForeColor = $txtPri
$olderCheckbox.BackColor = $bgMain
$form.Controls.Add($olderCheckbox)

$olderText = New-Object System.Windows.Forms.TextBox
$olderText.Location = New-Object System.Drawing.Point(177, 376)
$olderText.Size = New-Object System.Drawing.Size(285, 22)
$olderText.Text = '30'
$olderText.Enabled = $false
$olderText.BackColor = $bgSurface
$olderText.ForeColor = $txtPri
$olderText.BorderStyle = 'FixedSingle'
$form.Controls.Add($olderText)
$olderCheckbox.Add_CheckedChanged({
    $olderText.Enabled  = $olderCheckbox.Checked
    $olderText.BackColor = if ($olderCheckbox.Checked) { $bgInput } else { $bgSurface }
})

$minSizeCheckbox = New-Object System.Windows.Forms.CheckBox
$minSizeCheckbox.Location = New-Object System.Drawing.Point(20, 404)
$minSizeCheckbox.Size = New-Object System.Drawing.Size(152, 22)
$minSizeCheckbox.Text = 'Min Size (bytes):'
$minSizeCheckbox.ForeColor = $txtPri
$minSizeCheckbox.BackColor = $bgMain
$form.Controls.Add($minSizeCheckbox)

$minSizeText = New-Object System.Windows.Forms.TextBox
$minSizeText.Location = New-Object System.Drawing.Point(177, 404)
$minSizeText.Size = New-Object System.Drawing.Size(285, 22)
$minSizeText.Text = '1000000'
$minSizeText.Enabled = $false
$minSizeText.BackColor = $bgSurface
$minSizeText.ForeColor = $txtPri
$minSizeText.BorderStyle = 'FixedSingle'
$form.Controls.Add($minSizeText)
$minSizeCheckbox.Add_CheckedChanged({
    $minSizeText.Enabled  = $minSizeCheckbox.Checked
    $minSizeText.BackColor = if ($minSizeCheckbox.Checked) { $bgInput } else { $bgSurface }
})

# ── BUTTONS ───────────────────────────────────────────────────────────────────

$executeBtn = New-Object System.Windows.Forms.Button
$executeBtn.Location = New-Object System.Drawing.Point(20, 445)
$executeBtn.Size = New-Object System.Drawing.Size(158, 42)
$executeBtn.Text = 'Execute Sort'
$executeBtn.BackColor = $clrAccent
$executeBtn.ForeColor = [System.Drawing.Color]::White
$executeBtn.FlatStyle = 'Flat'
$executeBtn.FlatAppearance.BorderSize = 0
$executeBtn.Font = $fntBold
$form.Controls.Add($executeBtn)

$closeBtn = New-Object System.Windows.Forms.Button
$closeBtn.Location = New-Object System.Drawing.Point(185, 445)
$closeBtn.Size = New-Object System.Drawing.Size(80, 42)
$closeBtn.Text = 'Close'
$closeBtn.BackColor = $bgSurface
$closeBtn.ForeColor = $txtSec
$closeBtn.FlatStyle = 'Flat'
$closeBtn.FlatAppearance.BorderColor = $clrBorder
$closeBtn.FlatAppearance.BorderSize = 1
$closeBtn.Font = $fntUI
$closeBtn.Add_Click({ $form.Close() })
$form.Controls.Add($closeBtn)

# ── SEPARATOR ────────────────────────────────────────────────────────────────

$sep = New-Object System.Windows.Forms.Panel
$sep.Location = New-Object System.Drawing.Point(487, 10)
$sep.Size = New-Object System.Drawing.Size(1, 525)
$sep.BackColor = $clrBorder
$form.Controls.Add($sep)

# ── RIGHT COLUMN — output panel ──────────────────────────────────────────────

$bar4 = New-Object System.Windows.Forms.Panel
$bar4.Location = New-Object System.Drawing.Point(500, 15)
$bar4.Size = New-Object System.Drawing.Size(3, 13)
$bar4.BackColor = $clrAccent
$form.Controls.Add($bar4)

$outputLabel = New-Object System.Windows.Forms.Label
$outputLabel.Location = New-Object System.Drawing.Point(508, 15)
$outputLabel.Size = New-Object System.Drawing.Size(60, 13)
$outputLabel.Text = 'OUTPUT'
$outputLabel.Font = $fntSect
$outputLabel.ForeColor = $txtSec
$outputLabel.BackColor = $bgMain
$form.Controls.Add($outputLabel)

$statusLabel = New-Object System.Windows.Forms.Label
$statusLabel.Location = New-Object System.Drawing.Point(572, 13)
$statusLabel.Size = New-Object System.Drawing.Size(220, 18)
$statusLabel.Text = ''
$statusLabel.Font = $fntSmall
$statusLabel.ForeColor = $txtSec
$statusLabel.BackColor = $bgMain
$form.Controls.Add($statusLabel)

$clearOutputBtn = New-Object System.Windows.Forms.Button
$clearOutputBtn.Location = New-Object System.Drawing.Point(811, 9)
$clearOutputBtn.Size = New-Object System.Drawing.Size(58, 24)
$clearOutputBtn.Text = 'Clear'
$clearOutputBtn.BackColor = $bgSurface
$clearOutputBtn.ForeColor = $txtSec
$clearOutputBtn.FlatStyle = 'Flat'
$clearOutputBtn.FlatAppearance.BorderColor = $clrBorder
$clearOutputBtn.FlatAppearance.BorderSize = 1
$clearOutputBtn.Font = $fntSmall
$clearOutputBtn.Add_Click({ $outputBox.Clear(); $statusLabel.Text = '' })
$form.Controls.Add($clearOutputBtn)

$outputBox = New-Object System.Windows.Forms.RichTextBox
$outputBox.Location = New-Object System.Drawing.Point(500, 37)
$outputBox.Size = New-Object System.Drawing.Size(372, 496)
$outputBox.ReadOnly = $true
$outputBox.BackColor = $bgInput
$outputBox.ForeColor = [System.Drawing.Color]::FromArgb(201, 209, 217)
$outputBox.Font = $fntMono
$outputBox.ScrollBars = 'Vertical'
$outputBox.BorderStyle = 'None'
$form.Controls.Add($outputBox)

# ── HELPERS ──────────────────────────────────────────────────────────────────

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
    Add-OutputLine ('─' * 52) ([System.Drawing.Color]::FromArgb(48, 54, 61))
}

# ── EXECUTE HANDLER ──────────────────────────────────────────────────────────

$executeBtn.Add_Click({
    if (-not (Test-Path $folderPath.Text)) {
        [System.Windows.Forms.MessageBox]::Show('Folder does not exist!', 'Error', 'OK', 'Error')
        return
    }

    $scriptPath = if ($PSScriptRoot) { $PSScriptRoot } else { Split-Path -Parent $MyInvocation.MyCommand.Path }
    if (-not $scriptPath) { $scriptPath = (Get-Location).Path }
    $sortScript = Join-Path $scriptPath 'sort_folder.ps1'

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
    if ($excludeCheckbox.Checked) { $argList += " -Exclude `"$($excludeText.Text)`"" }
    if ($olderCheckbox.Checked)   { $argList += " -OlderThan $($olderText.Text)" }
    if ($minSizeCheckbox.Checked) { $argList += " -MinSize $($minSizeText.Text)" }

    # --watch runs indefinitely; needs its own interactive window
    if ($watch.Checked) {
        $watchArgs = "-NoProfile -ExecutionPolicy RemoteSigned -NoExit " + $argList.Substring($argList.IndexOf('-File'))
        $watchArgs += ' -Watch'
        Start-Process powershell -ArgumentList $watchArgs
        $statusLabel.Text = 'Watch started in separate window'
        $statusLabel.ForeColor = [System.Drawing.Color]::DodgerBlue
        return
    }

    $outputBox.Clear()

    $ts   = (Get-Date).ToString('HH:mm:ss')
    $mode = if ($dryRun.Checked) { 'Dry Run' } elseif ($undo.Checked) { 'Undo' } else { 'Sort' }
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
            } elseif ($line -match '^Moved:|^Restored') {
                Add-OutputLine "  `u{2713}  $line" $clrSuccess
            } elseif ($line -match 'Preview only') {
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

$form.ShowDialog() | Out-Null
