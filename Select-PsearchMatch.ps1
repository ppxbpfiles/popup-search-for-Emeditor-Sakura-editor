#
# License: MIT
#
param(
    [Parameter(Mandatory = $true)]
    [string]$FilePath,

    [Parameter(Mandatory = $true)]
    [string]$Term,

    [switch]$FromSelection,

    [int]$MaxItems = 100
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

function Get-TextLines {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    $bytes = [System.IO.File]::ReadAllBytes($Path)
    if ($bytes.Length -eq 0) {
        return @("")
    }

    $encodings = New-Object System.Collections.Generic.List[System.Text.Encoding]
    $utf8 = New-Object System.Text.UTF8Encoding($false, $true)
    $utf16le = New-Object System.Text.UnicodeEncoding($false, $true, $true)
    $utf16be = New-Object System.Text.UnicodeEncoding($true, $true, $true)
    $utf32le = New-Object System.Text.UTF32Encoding($false, $true, $true)
    $utf32be = New-Object System.Text.UTF32Encoding($true, $true, $true)
    $cp932 = [System.Text.Encoding]::GetEncoding(932)

    if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
        [void]$encodings.Add([System.Text.Encoding]::UTF8)
    }
    elseif ($bytes.Length -ge 2 -and $bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE) {
        [void]$encodings.Add([System.Text.Encoding]::Unicode)
    }
    elseif ($bytes.Length -ge 2 -and $bytes[0] -eq 0xFE -and $bytes[1] -eq 0xFF) {
        [void]$encodings.Add([System.Text.Encoding]::BigEndianUnicode)
    }
    elseif ($bytes.Length -ge 4 -and $bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE -and $bytes[2] -eq 0x00 -and $bytes[3] -eq 0x00) {
        [void]$encodings.Add([System.Text.Encoding]::UTF32)
    }

    [void]$encodings.Add($utf8)
    [void]$encodings.Add($utf16le)
    [void]$encodings.Add($utf16be)
    [void]$encodings.Add($utf32le)
    [void]$encodings.Add($utf32be)
    [void]$encodings.Add($cp932)

    foreach ($encoding in $encodings) {
        try {
            $text = $encoding.GetString($bytes)
            return [regex]::Split($text, "`r`n|`n|`r")
        }
        catch {
        }
    }

    return [System.IO.File]::ReadAllLines($Path)
}

if (-not (Test-Path -LiteralPath $FilePath)) {
    [System.Windows.Forms.MessageBox]::Show(
        "File not found:`r`n$FilePath",
        "psearch"
    ) | Out-Null
    exit 1
}

$lines = Get-TextLines -Path $FilePath
$escaped = [Regex]::Escape($Term)
$regex = if ($FromSelection) {
    [Regex]::new($escaped, [Text.RegularExpressions.RegexOptions]::IgnoreCase)
} else {
    [Regex]::new("(^|[^A-Za-z0-9_])$escaped([^A-Za-z0-9_]|$)",
        [Text.RegularExpressions.RegexOptions]::IgnoreCase)
}
$fallbackRegex = [Regex]::new($escaped, [Text.RegularExpressions.RegexOptions]::IgnoreCase)

$items = New-Object System.Collections.Generic.List[object]
for ($i = 0; $i -lt $lines.Length -and $items.Count -lt $MaxItems; $i++) {
    $line = $lines[$i]
    $matched = $regex.IsMatch($line)
    if (-not $matched -and -not $FromSelection) {
        $matched = $fallbackRegex.IsMatch($line)
    }
    if (-not $matched) {
        continue
    }

    $display = "{0,5}: {1}" -f ($i + 1), ($line.TrimEnd())
    $items.Add([pscustomobject]@{
        Line    = $i + 1
        Text    = $line
        Display = $display
    })
}

if ($items.Count -eq 0) {
    [System.Windows.Forms.MessageBox]::Show(
        "No matches for: $Term",
        "psearch"
    ) | Out-Null
    exit 2
}

$form = New-Object System.Windows.Forms.Form
$form.Text = "psearch"
$form.StartPosition = "CenterScreen"
$form.Size = New-Object System.Drawing.Size(900, 640)
$form.MinimumSize = New-Object System.Drawing.Size(700, 480)
$form.KeyPreview = $true

$label = New-Object System.Windows.Forms.Label
$label.AutoSize = $true
$label.Location = New-Object System.Drawing.Point(12, 12)
$label.Text = "term: $Term    matches: $($items.Count)"
$form.Controls.Add($label)

$listBox = New-Object System.Windows.Forms.ListBox
$listBox.Location = New-Object System.Drawing.Point(12, 36)
$listBox.Size = New-Object System.Drawing.Size(860, 520)
$listBox.Anchor = "Top,Bottom,Left,Right"
$listBox.Font = New-Object System.Drawing.Font("Consolas", 10)
$listBox.HorizontalScrollbar = $true
$listBox.IntegralHeight = $false

foreach ($item in $items) {
    [void]$listBox.Items.Add($item.Display)
}
$listBox.SelectedIndex = 0
$form.Controls.Add($listBox)

$okButton = New-Object System.Windows.Forms.Button
$okButton.Text = "Open"
$okButton.Location = New-Object System.Drawing.Point(716, 566)
$okButton.Size = New-Object System.Drawing.Size(75, 28)
$okButton.Anchor = "Bottom,Right"
$form.Controls.Add($okButton)

$cancelButton = New-Object System.Windows.Forms.Button
$cancelButton.Text = "Cancel"
$cancelButton.Location = New-Object System.Drawing.Point(797, 566)
$cancelButton.Size = New-Object System.Drawing.Size(75, 28)
$cancelButton.Anchor = "Bottom,Right"
$form.Controls.Add($cancelButton)

$selectedLine = $null

$openAction = {
    if ($listBox.SelectedIndex -lt 0) {
        return
    }
    $script:selectedLine = $items[$listBox.SelectedIndex].Line
    $form.DialogResult = [System.Windows.Forms.DialogResult]::OK
    $form.Close()
}

$okButton.Add_Click($openAction)
$cancelButton.Add_Click({
    $form.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
    $form.Close()
})
$listBox.Add_DoubleClick($openAction)
$form.Add_KeyDown({
    param($sender, $e)
    if ($e.KeyCode -eq [System.Windows.Forms.Keys]::Escape) {
        $form.Close()
    }
})

$form.AcceptButton = $okButton
$form.CancelButton = $cancelButton

[void]$form.ShowDialog()

if ($null -ne $selectedLine) {
    Write-Output $selectedLine
    exit 0
}

exit 3
