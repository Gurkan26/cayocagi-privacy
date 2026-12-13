# Builds index.html from the game's PRIVACY_POLICY.md (the part after the first "---").
# Usage: powershell -File build.ps1 <path to PRIVACY_POLICY.md>
param([string]$Source)
$u8 = New-Object Text.UTF8Encoding($false)
$md = [IO.File]::ReadAllText($Source) -replace "`r", ""
$body = ($md -split "`n---`n", 2)[1]

function Format-Inline([string]$s) {
    $s = [System.Net.WebUtility]::HtmlEncode($s)
    $s = [regex]::Replace($s, '\*\*(.+?)\*\*', '<strong>$1</strong>')
    $s = [regex]::Replace($s, '(?<![\w*])\*(?!\s)(.+?)\*(?!\w)', '<em>$1</em>')
    $s = [regex]::Replace($s, '(https?://[^\s<)]+?)([.,;]?)(?=\s|$|\))', '<a href="$1">$1</a>$2')
    $s
}

$script:html = New-Object Text.StringBuilder
$script:para = @()
$script:list = @()
function Close-Blocks {
    if ($script:para.Count) { [void]$script:html.AppendLine("<p>" + (Format-Inline ($script:para -join ' ')) + "</p>"); $script:para = @() }
    if ($script:list.Count) {
        [void]$script:html.AppendLine("<ul>")
        foreach ($i in $script:list) { [void]$script:html.AppendLine("<li>" + (Format-Inline $i) + "</li>") }
        [void]$script:html.AppendLine("</ul>")
        $script:list = @()
    }
}
foreach ($line in $body -split "`n") {
    if ($line -match '^---\s*$') { Close-Blocks; [void]$script:html.AppendLine('<hr>'); continue }
    if ($line -match '^## (.*)') {
        Close-Blocks
        $id = if ($matches[1] -like 'English*') { 'en' } else { 'tr' }
        [void]$script:html.AppendLine("<h2 id=`"$id`">" + (Format-Inline $matches[1]) + "</h2>"); continue
    }
    if ($line -match '^### (.*)') { Close-Blocks; [void]$script:html.AppendLine("<h3>" + (Format-Inline $matches[1]) + "</h3>"); continue }
    if ($line -match '^- (.*)') {
        if ($script:para.Count) { $l = $script:list; $script:list = @(); Close-Blocks; $script:list = $l }
        $script:list += $matches[1]; continue
    }
    if ($line -match '^\s{2,}(\S.*)' -and $script:list.Count) { $script:list[$script:list.Count - 1] += ' ' + $matches[1]; continue }
    if ($line.Trim() -eq '') { Close-Blocks; continue }
    if ($script:list.Count) { Close-Blocks }
    $script:para += $line.Trim()
}
Close-Blocks

$template = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'template.html'))
[IO.File]::WriteAllText((Join-Path $PSScriptRoot 'index.html'), $template.Replace('{{BODY}}', $script:html.ToString()), $u8)
Write-Output "index.html written"
