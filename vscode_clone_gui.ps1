<#
====================================================================
 VS Code Clone Tool (GUI) – v8
 Author : Bhargav Vadaliya
 Purpose: Backup and restore complete VS Code environment
          (settings, profiles, state, extensions)

 This tool creates a portable backup of VS Code and restores it
 on another system to make VS Code feel identical.

 Icon credit:
 vscode icon by Manojkumar Muthukumar - iconscout.com

 Built as EXE using PS2EXE
====================================================================
#>

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# -----------------------------
# Helpers
# -----------------------------
function Find-CodeCLI {
    $paths = @(
        "$env:LOCALAPPDATA\Programs\Microsoft VS Code\bin\code.cmd",
        "$env:ProgramFiles\Microsoft VS Code\bin\code.cmd",
        "$env:ProgramFiles(x86)\Microsoft VS Code\bin\code.cmd"
    )
    foreach ($p in $paths) { if (Test-Path $p) { return $p } }
    return $null
}

function Log($msg) {
    $logBox.AppendText("$(Get-Date -Format HH:mm:ss) - $msg`r`n")
}

function Stop-VSCode {
    Get-Process "Code" -ErrorAction SilentlyContinue | Stop-Process -Force
}

function New-CheckBoxWithLabel($text, $x, $y) {
    $cb = New-Object System.Windows.Forms.CheckBox
    $cb.Location = New-Object System.Drawing.Point($x, $y)
    $cb.Size = New-Object System.Drawing.Size(20,20)

    $lbl = New-Object System.Windows.Forms.Label
    $lbl.Text = $text
    $lbl.Font = New-Object System.Drawing.Font("Segoe UI", 11)
    $lbl.Location = New-Object System.Drawing.Point(($x + 30), ($y))
    $lbl.Size = New-Object System.Drawing.Size(600,20)
    $lbl.AutoSize = $false

    $form.Controls.Add($cb)
    $form.Controls.Add($lbl)

    return $cb
}

# -----------------------------
# Form
# -----------------------------
$form = New-Object System.Windows.Forms.Form
$form.Text = "VS Code Clone Tool"
$form.Size = New-Object System.Drawing.Size(720,750)
$form.StartPosition = "CenterScreen"

# -----------------------------
# Header description
# -----------------------------
$lblTitle = New-Object System.Windows.Forms.Label
$lblTitle.Text = "VS Code Clone Tool – Backup && Restore Wizard"
$lblTitle.Font = New-Object System.Drawing.Font("Segoe UI", 14, [System.Drawing.FontStyle]::Bold)
$lblTitle.Location = New-Object System.Drawing.Point(20, 10)
$lblTitle.Size = New-Object System.Drawing.Size(660, 30)

$lblDesc = New-Object System.Windows.Forms.Label
$lblDesc.Text = "This tool backs up and restores your complete VS Code environment. " +
                "The backup created here can be restored on Windows or Linux. " +
                "Select what you want to include in the backup below."
$lblDesc.Font = New-Object System.Drawing.Font("Segoe UI", 10)
$lblDesc.Location = New-Object System.Drawing.Point(20, 45)
$lblDesc.Size = New-Object System.Drawing.Size(660, 40)

$form.Controls.Add($lblTitle)
$form.Controls.Add($lblDesc)

$exePath = [System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName
$form.Icon = [System.Drawing.Icon]::ExtractAssociatedIcon($exePath)

# -----------------------------
# Checkboxes (fixed wrapping)
# -----------------------------
$chkSettings = New-CheckBoxWithLabel `
"Backup Settings, Keybindings and Snippets (User configuration files)" 20 110
$chkSettings.Checked = $true

$chkState = New-CheckBoxWithLabel `
"Backup Profiles, Global Storage, Workspace State" 20 140
$chkState.Checked = $true

$chkExt = New-CheckBoxWithLabel `
"Backup Extensions List (for reinstalling extensions on restore)" 20 170
$chkExt.Checked = $true

$form.Controls.AddRange(@($chkSettings,$chkState,$chkExt))

# -----------------------------
# Buttons
# -----------------------------
$btnBackup = New-Object System.Windows.Forms.Button
$btnBackup.Text = "Backup VS Code"
$btnBackup.Font = New-Object System.Drawing.Font("Segoe UI", 12)
$btnBackup.Location = "20,220"
$btnBackup.Size = "180,40"

$btnRestore = New-Object System.Windows.Forms.Button
$btnRestore.Text = "Restore VS Code"
$btnRestore.Font = New-Object System.Drawing.Font("Segoe UI", 12)
$btnRestore.Location = "220,220"
$btnRestore.Size = "180,40"

$form.Controls.AddRange(@($btnBackup,$btnRestore))

$btnAbout = New-Object System.Windows.Forms.Button
$btnAbout.Text = "About"
$btnAbout.Font = New-Object System.Drawing.Font("Segoe UI", 12)
$btnAbout.Location = "420,220"
$btnAbout.Size = "100,40"

$form.Controls.Add($btnAbout)

# -----------------------------
# Progress Bar
# -----------------------------
$progressBar = New-Object System.Windows.Forms.ProgressBar
$progressBar.Location = New-Object System.Drawing.Point(20, 270)
$progressBar.Size = New-Object System.Drawing.Size(660, 20)
$progressBar.Minimum = 0
$progressBar.Value = 0

$form.Controls.Add($progressBar)


# -----------------------------
# Log box
# -----------------------------
$logBox = New-Object System.Windows.Forms.TextBox
$logBox.Multiline = $true
$logBox.ScrollBars = "Vertical"
$logBox.Location = "20,310"
$logBox.Size = "660,340"

$form.Controls.Add($logBox)

# -----------------------------
# Backup logic
# -----------------------------
$btnBackup.Add_Click({

    $doc = [Environment]::GetFolderPath("MyDocuments")
    $root = Join-Path $doc "VSCode_Backups"
    New-Item -ItemType Directory -Force -Path $root | Out-Null

    $time = Get-Date -Format "dd-MM-yyyy_HH-mm-ss"
    $backup = Join-Path $root "VSCode_Backup_$time"
    New-Item -ItemType Directory -Force -Path $backup | Out-Null

    Log "Backup started at $backup"

    $vsUser = "$env:APPDATA\Code\User"

    if ($chkSettings.Checked) {
        Copy-Item "$vsUser\settings.json" $backup -Force -ErrorAction SilentlyContinue
        Copy-Item "$vsUser\keybindings.json" $backup -Force -ErrorAction SilentlyContinue
        Copy-Item "$vsUser\snippets" $backup -Recurse -Force -ErrorAction SilentlyContinue
        Log "Settings, keybindings, snippets backed up"
    }

    if ($chkState.Checked) {
        $deep = "$backup\deep_state"
        New-Item $deep -ItemType Directory | Out-Null

        Copy-Item "$vsUser\globalStorage" $deep -Recurse -Force -ErrorAction SilentlyContinue
        Copy-Item "$vsUser\profiles" $deep -Recurse -Force -ErrorAction SilentlyContinue
        # Copy-Item "$vsUser\workspaceStorage" $deep -Recurse -Force -ErrorAction SilentlyContinue
        # Copy-Item "$env:USERPROFILE\.vscode\extensions" $deep -Recurse -Force -ErrorAction SilentlyContinue

        Log "Profiles and internal state backed up"
    }

    if ($chkExt.Checked) {
        $code = Find-CodeCLI
        if ($code) {
                & $code --list-extensions --show-versions > "$backup\extensions.txt"
                Log "Extensions list saved"
            }
    }

    Compress-Archive $backup "$backup.zip" -Force
    Log "Backup zip created successfully"
})

# -----------------------------
# Restore logic
# -----------------------------
$btnRestore.Add_Click({

    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Filter = "Zip files (*.zip)|*.zip"

    if ($dlg.ShowDialog() -eq "OK") {

        Run-Async {

            $zip = $dlg.FileName
            $temp = "$env:TEMP\vscode_restore"

            if (Test-Path $temp) { Remove-Item $temp -Recurse -Force }
            Expand-Archive $zip $temp -Force
            $root = Get-ChildItem $temp | Select-Object -First 1

            Log "Restore started"

            $code = Find-CodeCLI
            if (-not $code) {
                Log "VS Code not found. Install it first."
                return
            }

            Get-Process "Code" -ErrorAction SilentlyContinue | Stop-Process -Force
            Log "VS Code closed"

            $vsUser = "$env:APPDATA\Code\User"

            Copy-Item "$($root.FullName)\settings.json" $vsUser -Force -ErrorAction SilentlyContinue
            Copy-Item "$($root.FullName)\keybindings.json" $vsUser -Force -ErrorAction SilentlyContinue
            Copy-Item "$($root.FullName)\snippets" $vsUser -Recurse -Force -ErrorAction SilentlyContinue
            Copy-Item "$($root.FullName)\deep_state\*" $vsUser -Recurse -Force -ErrorAction SilentlyContinue

            Log "Settings and state restored"

            $extFile = "$($root.FullName)\extensions.txt"
            if (Test-Path $extFile) {
                $exts = Get-Content $extFile
                $total = $exts.Count
                $i = 1

                $progressBar.Maximum = $total
                $progressBar.Value = 0

                foreach ($e in $exts) {
                    Log "Installing extension $i / $total : $e"
                    & $code --install-extension $e | Out-Null

                    $progressBar.Value = $i
                    $form.Refresh()

                    $i++
                }
            }

            Log "Restore completed successfully"
        }
    }
})

# ----- Proper close confirmation handler -----
$form.Add_FormClosing({
    param($sender, $e)

    if ($e.CloseReason -eq [System.Windows.Forms.CloseReason]::UserClosing) {

        $e.Cancel = $true

        $result = [System.Windows.Forms.MessageBox]::Show(
            "Are you sure you want to exit the VS Code Clone Tool?",
            "Exit Confirmation",
            [System.Windows.Forms.MessageBoxButtons]::YesNo,
            [System.Windows.Forms.MessageBoxIcon]::Question
        )

        if ($result -eq [System.Windows.Forms.DialogResult]::Yes) {
            [System.Windows.Forms.Application]::Exit()
        }
    }
})

# -----------------------------
# Version Label
# -----------------------------
$lblVersion = New-Object System.Windows.Forms.Label
$lblVersion.Text = "Version: v8"
$lblVersion.Font = New-Object System.Drawing.Font("Segoe UI", 8)
$lblVersion.AutoSize = $true
$lblVersion.Location = New-Object System.Drawing.Point(610, 670)

$form.Controls.Add($lblVersion)

# -----------------------------
# About 
# -----------------------------
$btnAbout.Add_Click({
    [System.Windows.Forms.MessageBox]::Show(
@"
VS Code Clone Tool - v8

Author: Bhargav Vadaliya

This tool backs up and restores your complete VS Code
environment across Windows and Linux.

It preserves:
• Settings, keybindings, snippets
• Profiles and extension state
• Extensions list (clean reinstall)

Built using PowerShell + WinForms + PS2EXE
"@,
    "About VS Code Clone Tool",
    [System.Windows.Forms.MessageBoxButtons]::OK,
    [System.Windows.Forms.MessageBoxIcon]::Information
)
})

$form.ShowDialog()
