Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$form = New-Object System.Windows.Forms.Form
$form.Text = 'Folder Sorter'
$form.Width = 900
$form.Height = 580
$form.StartPosition = 'CenterScreen'
$form.BackColor = [System.Drawing.Color]::White

# ── LEFT COLUMN — controls ──────────────────────────────────────────────────

$folderLabel = New-Object System.Windows.Forms.Label
$folderLabel.Location = New-Object System.Drawing.Point(20, 20)
$folderLabel.Size = New-Object System.Drawing.Size(450, 20)
$folderLabel.Text = 'Select Folder:'
$form.Controls.Add($folderLabel)

$folderPath = New-Object System.Windows.Forms.TextBox
$folderPath.Location = New-Object System.Drawing.Point(20, 45)
$folderPath.Size = New-Object System.Drawing.Size(350, 25)
$folderPath.Text = (Get-Location).Path
$form.Controls.Add($folderPath)

$browseBtn = New-Object System.Windows.Forms.Button
$browseBtn.Location = New-Object System.Drawing.Point(380, 43)
$browseBtn.Size = New-Object System.Drawing.Size(90, 27)
$browseBtn.Text = 'Browse'
$browseBtn.Add_Click({
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    $dialog.SelectedPath = $folderPath.Text
    if ($dialog.ShowDialog() -eq 'OK') { $folderPath.Text = $dialog.SelectedPath }
})
$form.Controls.Add($browseBtn)

$optionsLabel = New-Object System.Windows.Forms.Label
$optionsLabel.Location = New-Object System.Drawing.Point(20, 85)
$optionsLabel.Size = New-Object System.Drawing.Size(450, 20)
$optionsLabel.Text = 'Options (combine multiple):'
$optionsLabel.Font = New-Object System.Drawing.Font('Arial', 10, [System.Drawing.FontStyle]::Bold)
$form.Controls.Add($optionsLabel)

$dryRun = New-Object System.Windows.Forms.CheckBox
$dryRun.Location = New-Object System.Drawing.Point(40, 115)
$dryRun.Size = New-Object System.Drawing.Size(430, 20)
$dryRun.Text = '--dry-run (Preview without moving files)'
$form.Controls.Add($dryRun)

$recursive = New-Object System.Windows.Forms.CheckBox
$recursive.Location = New-Object System.Drawing.Point(40, 145)
$recursive.Size = New-Object System.Drawing.Size(430, 20)
$recursive.Text = '--recursive (Sort files in subfolders)'
$form.Controls.Add($recursive)

$byDate = New-Object System.Windows.Forms.CheckBox
$byDate.Location = New-Object System.Drawing.Point(40, 175)
$byDate.Size = New-Object System.Drawing.Size(430, 20)
$byDate.Text = '--by-date (Add YYYY-MM-DD subfolders)'
$form.Controls.Add($byDate)

$undo = New-Object System.Windows.Forms.CheckBox
$undo.Location = New-Object System.Drawing.Point(40, 205)
$undo.Size = New-Object System.Drawing.Size(430, 20)
$undo.Text = '--undo (Restore from last sort)'
$undo.Add_CheckedChanged({
    $incompatible = @($dryRun, $recursive, $byDate, $dupes, $watch, $magicByte, $excludeCheckbox, $olderCheckbox, $minSizeCheckbox)
    foreach ($ctrl in $incompatible) {
        $ctrl.Enabled = -not $undo.Checked
        if ($undo.Checked) { $ctrl.Checked = $false }
    }
    $excludeText.Enabled = $false
    $olderText.Enabled = $false
    $minSizeText.Enabled = $false
})
$form.Controls.Add($undo)

$dupes = New-Object System.Windows.Forms.CheckBox
$dupes.Location = New-Object System.Drawing.Point(40, 235)
$dupes.Size = New-Object System.Drawing.Size(430, 20)
$dupes.Text = '--dupes (Find duplicate files)'
$form.Controls.Add($dupes)

$watch = New-Object System.Windows.Forms.CheckBox
$watch.Location = New-Object System.Drawing.Point(40, 265)
$watch.Size = New-Object System.Drawing.Size(430, 20)
$watch.Text = '--watch (Monitor folder — Auto Sort, opens separate window)'
$form.Controls.Add($watch)

$magicByte = New-Object System.Windows.Forms.CheckBox
$magicByte.Location = New-Object System.Drawing.Point(40, 295)
$magicByte.Size = New-Object System.Drawing.Size(430, 20)
$magicByte.Text = '--magic-byte (Detect file types by signature)'
$form.Controls.Add($magicByte)

$advLabel = New-Object System.Windows.Forms.Label
$advLabel.Location = New-Object System.Drawing.Point(20, 330)
$advLabel.Size = New-Object System.Drawing.Size(450, 20)
$advLabel.Text = 'Advanced Options:'
$advLabel.Font = New-Object System.Drawing.Font('Arial', 10, [System.Drawing.FontStyle]::Bold)
$form.Controls.Add($advLabel)

$excludeCheckbox = New-Object System.Windows.Forms.CheckBox
$excludeCheckbox.Location = New-Object System.Drawing.Point(40, 358)
$excludeCheckbox.Size = New-Object System.Drawing.Size(150, 20)
$excludeCheckbox.Text = '--exclude pattern:'
$form.Controls.Add($excludeCheckbox)

$excludeText = New-Object System.Windows.Forms.TextBox
$excludeText.Location = New-Object System.Drawing.Point(195, 358)
$excludeText.Size = New-Object System.Drawing.Size(275, 20)
$excludeText.Text = '*.tmp'
$excludeText.Enabled = $false
$excludeCheckbox.Add_CheckedChanged({ $excludeText.Enabled = $excludeCheckbox.Checked })
$form.Controls.Add($excludeText)

$olderCheckbox = New-Object System.Windows.Forms.CheckBox
$olderCheckbox.Location = New-Object System.Drawing.Point(40, 388)
$olderCheckbox.Size = New-Object System.Drawing.Size(150, 20)
$olderCheckbox.Text = '--older-than (days):'
$form.Controls.Add($olderCheckbox)

$olderText = New-Object System.Windows.Forms.TextBox
$olderText.Location = New-Object System.Drawing.Point(195, 388)
$olderText.Size = New-Object System.Drawing.Size(275, 20)
$olderText.Text = '30'
$olderText.Enabled = $false
$olderCheckbox.Add_CheckedChanged({ $olderText.Enabled = $olderCheckbox.Checked })
$form.Controls.Add($olderText)

$minSizeCheckbox = New-Object System.Windows.Forms.CheckBox
$minSizeCheckbox.Location = New-Object System.Drawing.Point(40, 418)
$minSizeCheckbox.Size = New-Object System.Drawing.Size(150, 20)
$minSizeCheckbox.Text = '--min-size (bytes):'
$form.Controls.Add($minSizeCheckbox)

$minSizeText = New-Object System.Windows.Forms.TextBox
$minSizeText.Location = New-Object System.Drawing.Point(195, 418)
$minSizeText.Size = New-Object System.Drawing.Size(275, 20)
$minSizeText.Text = '1000000'
$minSizeText.Enabled = $false
$minSizeCheckbox.Add_CheckedChanged({ $minSizeText.Enabled = $minSizeCheckbox.Checked })
$form.Controls.Add($minSizeText)

$executeBtn = New-Object System.Windows.Forms.Button
$executeBtn.Location = New-Object System.Drawing.Point(20, 460)
$executeBtn.Size = New-Object System.Drawing.Size(140, 38)
$executeBtn.Text = 'Execute Sort'
$executeBtn.BackColor = [System.Drawing.Color]::LimeGreen
$executeBtn.ForeColor = [System.Drawing.Color]::White
$executeBtn.Font = New-Object System.Drawing.Font('Arial', 11, [System.Drawing.FontStyle]::Bold)
$form.Controls.Add($executeBtn)

$closeBtn = New-Object System.Windows.Forms.Button
$closeBtn.Location = New-Object System.Drawing.Point(170, 460)
$closeBtn.Size = New-Object System.Drawing.Size(80, 38)
$closeBtn.Text = 'Close'
$closeBtn.Add_Click({ $form.Close() })
$form.Controls.Add($closeBtn)

# ── SEPARATOR ───────────────────────────────────────────────────────────────

$sep = New-Object System.Windows.Forms.Panel
$sep.Location = New-Object System.Drawing.Point(486, 10)
$sep.Size = New-Object System.Drawing.Size(2, 520)
$sep.BackColor = [System.Drawing.Color]::LightGray
$form.Controls.Add($sep)

# ── RIGHT COLUMN — output panel ─────────────────────────────────────────────

$outputLabel = New-Object System.Windows.Forms.Label
$outputLabel.Location = New-Object System.Drawing.Point(500, 15)
$outputLabel.Size = New-Object System.Drawing.Size(60, 20)
$outputLabel.Text = 'Output:'
$outputLabel.Font = New-Object System.Drawing.Font('Arial', 10, [System.Drawing.FontStyle]::Bold)
$form.Controls.Add($outputLabel)

$statusLabel = New-Object System.Windows.Forms.Label
$statusLabel.Location = New-Object System.Drawing.Point(565, 17)
$statusLabel.Size = New-Object System.Drawing.Size(220, 18)
$statusLabel.Text = ''
$statusLabel.Font = New-Object System.Drawing.Font('Arial', 9, [System.Drawing.FontStyle]::Italic)
$statusLabel.ForeColor = [System.Drawing.Color]::DimGray
$form.Controls.Add($statusLabel)

$clearOutputBtn = New-Object System.Windows.Forms.Button
$clearOutputBtn.Location = New-Object System.Drawing.Point(800, 10)
$clearOutputBtn.Size = New-Object System.Drawing.Size(65, 26)
$clearOutputBtn.Text = 'Clear'
$clearOutputBtn.Add_Click({ $outputBox.Clear(); $statusLabel.Text = '' })
$form.Controls.Add($clearOutputBtn)

$outputBox = New-Object System.Windows.Forms.RichTextBox
$outputBox.Location = New-Object System.Drawing.Point(500, 44)
$outputBox.Size = New-Object System.Drawing.Size(365, 488)
$outputBox.ReadOnly = $true
$outputBox.BackColor = [System.Drawing.Color]::FromArgb(18, 18, 18)
$outputBox.ForeColor = [System.Drawing.Color]::LightGray
$outputBox.Font = New-Object System.Drawing.Font('Consolas', 9)
$outputBox.ScrollBars = 'Vertical'
$outputBox.BorderStyle = 'Fixed3D'
$form.Controls.Add($outputBox)

# ── HELPERS ─────────────────────────────────────────────────────────────────

function Add-OutputLine {
    param([string]$text, [System.Drawing.Color]$color)
    $outputBox.SelectionStart = $outputBox.TextLength
    $outputBox.SelectionLength = 0
    $outputBox.SelectionColor = $color
    $outputBox.AppendText($text + "`n")
    $outputBox.ScrollToCaret()
}

# ── EXECUTE HANDLER ─────────────────────────────────────────────────────────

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
    $statusLabel.Text = 'Working...'
    $statusLabel.ForeColor = [System.Drawing.Color]::Orange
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

        if ($dryRun.Checked) {
            Add-OutputLine '=== DRY RUN PREVIEW ===' ([System.Drawing.Color]::Cyan)
            Add-OutputLine '' ([System.Drawing.Color]::Gray)
        }

        foreach ($line in ($stdout -split "`r?`n")) {
            if ($line -match '^ERROR:') {
                Add-OutputLine $line ([System.Drawing.Color]::Tomato)
            } elseif ($line -match 'WARNING:') {
                Add-OutputLine $line ([System.Drawing.Color]::Yellow)
            } elseif ($line -match ' -> ') {
                Add-OutputLine $line ([System.Drawing.Color]::Silver)
            } elseif ($line -match '^Moved:' -or $line -match '^Restored') {
                Add-OutputLine $line ([System.Drawing.Color]::LimeGreen)
            } elseif ($line -match 'Preview only') {
                Add-OutputLine $line ([System.Drawing.Color]::Orange)
            } elseif ($line -match 'No undo log') {
                Add-OutputLine $line ([System.Drawing.Color]::Yellow)
            } elseif ($line.Trim() -ne '') {
                Add-OutputLine $line ([System.Drawing.Color]::LightGray)
            }
        }

        if ($stderr.Trim()) {
            Add-OutputLine '' ([System.Drawing.Color]::Gray)
            Add-OutputLine ('STDERR: ' + $stderr.Trim()) ([System.Drawing.Color]::Tomato)
        }

        if ($proc.ExitCode -eq 0) {
            $statusLabel.Text = 'Done'
            $statusLabel.ForeColor = [System.Drawing.Color]::LimeGreen
        } else {
            $statusLabel.Text = "Exit code: $($proc.ExitCode)"
            $statusLabel.ForeColor = [System.Drawing.Color]::Tomato
        }
    } catch {
        Add-OutputLine "ERROR: $_" ([System.Drawing.Color]::Tomato)
        $statusLabel.Text = 'Error'
        $statusLabel.ForeColor = [System.Drawing.Color]::Tomato
    } finally {
        $form.Cursor = [System.Windows.Forms.Cursors]::Default
        $executeBtn.Enabled = $true
    }
})

$form.ShowDialog() | Out-Null
