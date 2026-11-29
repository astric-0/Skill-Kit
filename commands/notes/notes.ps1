<#
.SYNOPSIS
    Opens project notes, issue notes, or issue logs in VS Code (vs), Explorer (ex), or PowerShell (ps).
.EXAMPLE
    notes
    notes issues ytd-6
    notes issues ytd-6 ex
    notes ytd-6 ps
    notes notes ytd
    notes ytd ex
    notes logs 2026
    notes logs 2026 ps
#>
param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$ArgsList
)

$ErrorActionPreference = "Stop"
$IsInteractive = ($null -eq $ArgsList -or $ArgsList.Count -eq 0)
$HasError = $false

$NotesRoot = "C:\Notes"
$NotesProjectsRoot = "C:\Notes\Projects"
$LogsRoot = "C:\Commands\init-issue\logs"
$ValidOpeners = @("vs", "ex", "ps")

function Get-ProjectCatalog {
    $projects = @()
    if (-not (Test-Path $NotesProjectsRoot)) { return $projects }

    foreach ($dir in (Get-ChildItem -Directory $NotesProjectsRoot)) {
        $metaPath = Join-Path $dir.FullName "meta.md"
        $shortName = $dir.Name
        $name = $dir.Name
        if (Test-Path $metaPath) {
            $raw = Get-Content $metaPath -Raw
            if ($raw -match '(?m)^shortName:\s*(.+)$') { $shortName = $Matches[1].Trim() }
            if ($raw -match '(?m)^name:\s*(.+)$') { $name = $Matches[1].Trim() }
        }
        $projects += [PSCustomObject]@{
            Name      = $name
            ShortName = $shortName.ToUpper()
            Folder    = $dir.FullName
        }
    }
    return $projects
}

function Find-Project {
    param([string]$Short)
    $projects = Get-ProjectCatalog
    $match = $projects | Where-Object { $_.ShortName -eq $Short.ToUpper() } | Select-Object -First 1
    if (-not $match) {
        $avail = ($projects | ForEach-Object { $_.ShortName }) -join ', '
        throw "Project '$Short' not found. Available: $avail"
    }
    return $match
}

function Open-TargetPath {
    param(
        [string]$Path,
        [string]$Opener = "vs"
    )

    if (-not (Test-Path $Path)) {
        throw "Target folder does not exist: $Path"
    }

    switch ($Opener.ToLower()) {
        "vs" {
            if (-not (Get-Command code -ErrorAction SilentlyContinue)) {
                throw "'code' (VS Code) CLI not found on PATH."
            }
            Write-Host "Opening in VS Code: $Path" -ForegroundColor Green
            Start-Process code -ArgumentList "`"$Path`"" -WindowStyle Hidden
        }
        "ex" {
            Write-Host "Opening in Explorer: $Path" -ForegroundColor Green
            Start-Process explorer.exe "`"$Path`""
        }
        "ps" {
            Write-Host "Opening in PowerShell: $Path" -ForegroundColor Green
            if (Get-Command wt -ErrorAction SilentlyContinue) {
                Start-Process wt -ArgumentList "-d", "`"$Path`""
            } else {
                $escaped = $Path -replace "'", "''"
                Start-Process powershell.exe -ArgumentList "-NoExit", "-Command", "Set-Location -LiteralPath '$escaped'"
            }
        }
        default {
            throw "Unknown opener '$Opener'. Use vs, ex, or ps."
        }
    }
}

try {
    $tokens = @()
    if ($ArgsList) {
        $tokens = @($ArgsList | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne '' })
    }

    $opener = "vs"
    if ($tokens.Count -gt 0 -and $ValidOpeners -contains $tokens[-1].ToLower()) {
        $opener = $tokens[-1].ToLower()
        if ($tokens.Count -eq 1) {
            $tokens = @()
        } else {
            $tokens = $tokens[0..($tokens.Count - 2)]
        }
    }

    if ($tokens.Count -eq 0 -and $IsInteractive) {
        Write-Host ""
        Write-Host "=== notes ===" -ForegroundColor Cyan
        Write-Host "  [1] issues   - Open an issue notes folder (e.g. YTD-6)"
        Write-Host "  [2] project  - Open all notes for a project (e.g. YTD)"
        Write-Host "  [3] logs     - Open issue logs (e.g. 2026)"
        Write-Host "  [4] root     - Open C:\Notes"
        Write-Host ""
        $choice = (Read-Host "Select target (1-4 or name)").Trim().ToLower()
        $category = switch ($choice) {
            "1"       { "issues" }
            "issues"  { "issues" }
            "issue"   { "issues" }
            "2"       { "notes" }
            "project" { "notes" }
            "notes"   { "notes" }
            "3"       { "logs" }
            "logs"    { "logs" }
            "log"     { "logs" }
            "4"       { "root" }
            "root"    { "root" }
            default   { throw "Unknown selection '$choice'." }
        }

        switch ($category) {
            "issues" {
                $ref = Read-Host "Enter Issue (e.g. YTD-6)"
                $tokens = @("issues", $ref.Trim())
            }
            "notes" {
                $projects = Get-ProjectCatalog
                Write-Host "Available: $(($projects | ForEach-Object { $_.ShortName }) -join ', ')" -ForegroundColor DarkGray
                $proj = Read-Host "Enter Project short name (e.g. YTD)"
                $tokens = @("notes", $proj.Trim())
            }
            "logs" {
                $yr = Read-Host "Enter year (e.g. 2026, or Enter for logs root)"
                $tokens = if ([string]::IsNullOrWhiteSpace($yr)) { @("logs") } else { @("logs", $yr.Trim()) }
            }
            "root" {
                $tokens = @("root")
            }
        }

        $opInput = (Read-Host "Open with [vs] VS Code (default), [ex] Explorer, [ps] PowerShell").Trim().ToLower()
        if (-not [string]::IsNullOrWhiteSpace($opInput)) {
            if ($ValidOpeners -notcontains $opInput) { throw "Unknown opener '$opInput'. Use vs, ex, or ps." }
            $opener = $opInput
        }
    }

    if ($tokens.Count -eq 0) {
        Open-TargetPath -Path $NotesRoot -Opener $opener
        return
    }

    $first = $tokens[0].ToLower()
    $targetPath = $null

    if ($first -in @("issues", "issue")) {
        if ($tokens.Count -lt 2) { throw "Specify an issue, e.g.: notes issues ytd-6" }
        $ref = $tokens[1]
        if ($ref -notmatch '^([A-Za-z0-9_-]+)-(\d+)$') {
            throw "Invalid issue format '$ref'. Expected <SHORT>-<ID> (e.g. ytd-6)."
        }
        $proj = Find-Project -Short $Matches[1]
        $targetPath = Join-Path (Join-Path $proj.Folder "Issues") "$($proj.ShortName)-$($Matches[2])"
    }
    elseif ($first -in @("notes", "project", "proj")) {
        if ($tokens.Count -lt 2) { throw "Specify a project short name, e.g.: notes notes ytd" }
        $proj = Find-Project -Short $tokens[1]
        $targetPath = $proj.Folder
    }
    elseif ($first -in @("logs", "log")) {
        $targetPath = if ($tokens.Count -ge 2) { Join-Path $LogsRoot $tokens[1] } else { $LogsRoot }
    }
    elseif ($first -eq "root") {
        $targetPath = $NotesRoot
    }
    elseif ($tokens[0] -match '^([A-Za-z0-9_-]+)-(\d+)$') {
        # Shorthand: notes ytd-6 [vs|ex|ps]
        $proj = Find-Project -Short $Matches[1]
        $targetPath = Join-Path (Join-Path $proj.Folder "Issues") "$($proj.ShortName)-$($Matches[2])"
    }
    else {
        # Shorthand: notes ytd [vs|ex|ps]
        $proj = Find-Project -Short $tokens[0]
        $targetPath = $proj.Folder
    }

    Open-TargetPath -Path $targetPath -Opener $opener
}
catch {
    $HasError = $true
    Write-Host ""
    Write-Host "Error: $_" -ForegroundColor Red
}
finally {
    if ($IsInteractive -or $HasError) {
        Write-Host ""
        Read-Host "Press Enter to close" | Out-Null
    }
}
