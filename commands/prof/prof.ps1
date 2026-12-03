<#
.SYNOPSIS
    Launches or focuses the Prof desktop app and opens Prof notes, config, or repo targets.
.EXAMPLE
    prof
    prof options
    prof lessons
    prof lessons ex
    prof index
    prof profs
    prof settings
    prof code vs
    prof build
    prof dry
    prof help
#>
param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$ArgsList
)

$ErrorActionPreference = "Stop"

# --- Paths & Config ---
$ProfExePath      = "C:\Code\prof\build\bin\prof.exe"
$ProfRepoPath     = "C:\Code\prof"
$ProfDataDir      = Join-Path $env:USERPROFILE ".prof-app"
$ProfLogsDir      = Join-Path $env:LOCALAPPDATA "prof\logs"
$ProfsJsonPath    = Join-Path $ProfDataDir "profs.json"
$SettingsJsonPath = Join-Path $ProfDataDir "settings.json"
$DefaultLessons   = "C:\Notes\lessons"
$ValidOpeners     = @("vs", "ex", "ps")

$MenuActions = [ordered]@{
    "launch"   = "Launch Prof desktop app (or focus if already running)"
    "lessons"  = "Open lessons folder (default: VS Code, or vs/ex/ps)"
    "index"    = "Open lessons INDEX.md in VS Code"
    "profs"    = "Edit profs.json personas (Dev, Phil, etc.) in VS Code"
    "settings" = "Edit settings.json (theme, ghost mode, model) in VS Code"
    "logs"     = "Open daily diagnostic logs folder (default: VS Code, or vs/ex/ps)"
    "code"     = "Open C:\Code\prof repository (default: VS Code, or vs/ex/ps)"
    "build"    = "Rebuild frontend + prof.exe (npm run build + wails build)"
    "help"     = "Show command documentation and usage examples"
}

$UsedOptionsMenu = $false
$PauseOnExit = $false
$HasError = $false

function Get-LessonsDir {
    if (Test-Path $SettingsJsonPath) {
        try {
            $cfg = Get-Content $SettingsJsonPath -Raw | ConvertFrom-Json
            if ($cfg -and -not [string]::IsNullOrWhiteSpace($cfg.lessonsDir)) {
                return $cfg.lessonsDir.Trim()
            }
        } catch {
            # fall back to default path
        }
    }
    return $DefaultLessons
}

function Show-Help {
    Write-Host ""
    Write-Host "=== prof - Companion Launcher & CLI ===" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Usage:" -ForegroundColor Yellow
    Write-Host "  prof                  Launch prof.exe (or focus existing window)"
    Write-Host "  prof options          Interactive menu of all actions and usage"
    Write-Host "  prof lessons [op]     Open lessons folder (op: vs [default], ex, ps)"
    Write-Host "  prof index            Open lessons INDEX.md in VS Code"
    Write-Host "  prof profs            Open ~/.prof-app/profs.json in VS Code"
    Write-Host "  prof settings         Open ~/.prof-app/settings.json in VS Code"
    Write-Host "  prof logs [op]        Open %LOCALAPPDATA%\prof\logs (op: vs [default], ex, ps)"
    Write-Host "  prof code [op]        Open C:\Code\prof (op: vs [default], ex, ps)"
    Write-Host "  prof build            Rebuild frontend assets and prof.exe"
    Write-Host "  prof ... dry          Preview target path / action without executing"
    Write-Host "  prof help             Show this help"
    Write-Host ""
    Write-Host "Paths:" -ForegroundColor DarkGray
    Write-Host "  App binary : $ProfExePath" -ForegroundColor DarkGray
    Write-Host "  Lessons    : $(Get-LessonsDir)" -ForegroundColor DarkGray
    Write-Host "  Config     : $ProfDataDir" -ForegroundColor DarkGray
    Write-Host "  Logs       : $ProfLogsDir" -ForegroundColor DarkGray
    Write-Host "  Repo       : $ProfRepoPath" -ForegroundColor DarkGray
    Write-Host ""
}

function Focus-ExistingProfWindow {
    param([bool]$DryRun)
    $proc = Get-Process -Name "prof" -ErrorAction SilentlyContinue |
        Where-Object { $_.MainWindowHandle -ne 0 } |
        Select-Object -First 1
    if (-not $proc) { return $false }

    if ($DryRun) {
        Write-Host "[dry] Existing prof.exe found (PID $($proc.Id)) - would restore and focus window." -ForegroundColor Cyan
        return $true
    }

    if (-not ("ProfWin32" -as [type])) {
        Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public static class ProfWin32 {
    [DllImport("user32.dll")] public static extern bool ShowWindowAsync(IntPtr hWnd, int nCmdShow);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
}
"@
    }
    [void][ProfWin32]::ShowWindowAsync($proc.MainWindowHandle, 9)
    [void][ProfWin32]::SetForegroundWindow($proc.MainWindowHandle)
    Write-Host "Focused running Prof window (PID $($proc.Id))." -ForegroundColor Green
    return $true
}

function Start-ProfApp {
    param([bool]$DryRun)
    if (Focus-ExistingProfWindow -DryRun $DryRun) { return }

    if (-not (Test-Path $ProfExePath)) {
        throw "Prof binary not found at '$ProfExePath'. Run 'prof build' first."
    }
    if ($DryRun) {
        Write-Host "[dry] Would launch: $ProfExePath" -ForegroundColor Cyan
        return
    }
    Write-Host "Launching Prof: $ProfExePath" -ForegroundColor Green
    Start-Process -FilePath $ProfExePath -WorkingDirectory (Split-Path $ProfExePath -Parent)
}

function Open-TargetPath {
    param(
        [string]$Path,
        [string]$Opener = "vs",
        [bool]$IsFile = $false,
        [bool]$DryRun = $false
    )

    if (-not (Test-Path $Path)) {
        throw "Target path does not exist: $Path"
    }

    if ($DryRun) {
        Write-Host "[dry] Would open ($Opener): $Path" -ForegroundColor Cyan
        return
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
            $dir = if ($IsFile) { Split-Path $Path -Parent } else { $Path }
            Write-Host "Opening in Explorer: $dir" -ForegroundColor Green
            if ($IsFile) {
                Start-Process explorer.exe "/select,`"$Path`""
            } else {
                Start-Process explorer.exe "`"$dir`""
            }
        }
        "ps" {
            $dir = if ($IsFile) { Split-Path $Path -Parent } else { $Path }
            Write-Host "Opening in PowerShell: $dir" -ForegroundColor Green
            if (Get-Command wt -ErrorAction SilentlyContinue) {
                Start-Process wt -ArgumentList "-d", "`"$dir`""
            } else {
                $escaped = $dir -replace "'", "''"
                Start-Process powershell.exe -ArgumentList "-NoExit", "-Command", "Set-Location -LiteralPath '$escaped'"
            }
        }
        default {
            throw "Unknown opener '$Opener'. Use vs, ex, or ps."
        }
    }
}

function Invoke-ProfBuild {
    param([bool]$DryRun)
    $frontendDir = Join-Path $ProfRepoPath "frontend"
    if (-not (Test-Path $ProfRepoPath)) {
        throw "Repository folder not found: $ProfRepoPath"
    }
    if ($DryRun) {
        Write-Host "[dry] Would run 'npm.cmd run build' in $frontendDir" -ForegroundColor Cyan
        Write-Host "[dry] Would run 'wails build -s' in $ProfRepoPath" -ForegroundColor Cyan
        return
    }

    if (-not (Get-Command wails -ErrorAction SilentlyContinue)) {
        throw "'wails' CLI not found on PATH."
    }

    Push-Location $frontendDir
    try {
        Write-Host "[1/2] Building frontend (npm run build)..." -ForegroundColor Cyan
        & npm.cmd run build
        if ($LASTEXITCODE -ne 0) { throw "Frontend build failed (exit $LASTEXITCODE)." }
    } finally {
        Pop-Location
    }

    Push-Location $ProfRepoPath
    try {
        Write-Host "[2/2] Building desktop binary (wails build -s)..." -ForegroundColor Cyan
        & wails build -s
        if ($LASTEXITCODE -ne 0) { throw "Wails build failed (exit $LASTEXITCODE)." }
    } finally {
        Pop-Location
    }

    Write-Host "Built: $ProfExePath" -ForegroundColor Green
}

function Invoke-OptionsMenu {
    $script:UsedOptionsMenu = $true
    $keys = @($MenuActions.Keys)

    Write-Host ""
    Write-Host "=== prof options ===" -ForegroundColor Cyan
    for ($i = 0; $i -lt $keys.Count; $i++) {
        $k = $keys[$i]
        Write-Host ("  [{0}] {1,-9} - {2}" -f ($i + 1), $k, $MenuActions[$k])
    }
    Write-Host "  [Q] Quit" -ForegroundColor DarkGray
    Write-Host ""

    while ($true) {
        $raw = (Read-Host "Choose an option (1-$($keys.Count) or name, optional 'dry')").Trim()
        if ([string]::IsNullOrWhiteSpace($raw) -or $raw.ToLower() -eq "q" -or $raw.ToLower() -eq "quit") {
            Write-Host "Cancelled." -ForegroundColor DarkGray
            return
        }

        $parts = @($raw -split '[\s,]+' | Where-Object { $_ -ne '' })
        $pick = $parts[0].ToLower()
        $resolved = $null

        if ($pick -match '^\d+$') {
            $idx = [int]$pick
            if ($idx -ge 1 -and $idx -le $keys.Count) {
                $resolved = $keys[$idx - 1]
            }
        } elseif ($MenuActions.Contains($pick)) {
            $resolved = $pick
        }

        if (-not $resolved) {
            Write-Host "Invalid selection '$raw'. Enter 1-$($keys.Count), a valid action name, or Q to quit." -ForegroundColor Red
            continue
        }

        $out = @($resolved)
        if ($parts.Count -gt 1) {
            $out += $parts[1..($parts.Count - 1)]
        }

        if ($resolved -in @("lessons", "logs", "code") -and -not ($out | Where-Object { $ValidOpeners -contains $_.ToLower() })) {
            $op = (Read-Host "Opener for '$resolved': [vs] VS Code (default), [ex] Explorer, [ps] PowerShell").Trim().ToLower()
            if (-not [string]::IsNullOrWhiteSpace($op)) {
                if ($ValidOpeners -notcontains $op) {
                    Write-Host "Invalid opener '$op'. Use vs, ex, or ps." -ForegroundColor Red
                    continue
                }
                $out += $op
            }
        }
        return $out
    }
}

try {
    $rawTokens = @()
    if ($ArgsList) {
        $rawTokens = @($ArgsList | ForEach-Object { $_ -split '[\s,]+' } | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne '' })
    }

    if ($rawTokens.Count -eq 1 -and $rawTokens[0].ToLower() -eq "options") {
        $rawTokens = @(Invoke-OptionsMenu)
        if ($rawTokens.Count -eq 0) { return }
    } elseif ($rawTokens -contains "options" -and $rawTokens.Count -gt 1) {
        throw "'options' cannot be combined with other arguments. Run 'prof options' by itself."
    }

    $dryRun = $false
    $opener = "vs"
    $hasOpener = $false
    $actionTokens = @()

    foreach ($tok in $rawTokens) {
        $low = $tok.ToLower()
        if ($low -in @("dry", "--dry")) {
            $dryRun = $true
        } elseif ($ValidOpeners -contains $low) {
            if ($hasOpener) { throw "Multiple openers specified." }
            $opener = $low
            $hasOpener = $true
        } elseif ($low -in @("help", "-h", "--help", "/?")) {
            $actionTokens += "help"
        } else {
            $actionTokens += $low
        }
    }

    if ($actionTokens.Count -gt 1) {
        throw "Unexpected extra arguments: $($actionTokens -join ' '). Run 'prof help' or 'prof options'."
    }

    $action = if ($actionTokens.Count -eq 0) { "launch" } else { $actionTokens[0] }

    switch ($action) {
        "help" {
            Show-Help
            if ($UsedOptionsMenu) { $PauseOnExit = $true }
        }
        "launch" {
            Start-ProfApp -DryRun $dryRun
            if ($UsedOptionsMenu -and $dryRun) { $PauseOnExit = $true }
        }
        "lessons" {
            $dir = Get-LessonsDir
            Open-TargetPath -Path $dir -Opener $opener -IsFile $false -DryRun $dryRun
            if ($UsedOptionsMenu -and $dryRun) { $PauseOnExit = $true }
        }
        "index" {
            $dir = Get-LessonsDir
            $idxPath = Join-Path $dir "INDEX.md"
            Open-TargetPath -Path $idxPath -Opener $opener -IsFile $true -DryRun $dryRun
            if ($UsedOptionsMenu -and $dryRun) { $PauseOnExit = $true }
        }
        "profs" {
            Open-TargetPath -Path $ProfsJsonPath -Opener $opener -IsFile $true -DryRun $dryRun
            if ($UsedOptionsMenu -and $dryRun) { $PauseOnExit = $true }
        }
        "settings" {
            Open-TargetPath -Path $SettingsJsonPath -Opener $opener -IsFile $true -DryRun $dryRun
            if ($UsedOptionsMenu -and $dryRun) { $PauseOnExit = $true }
        }
        "logs" {
            Open-TargetPath -Path $ProfLogsDir -Opener $opener -IsFile $false -DryRun $dryRun
            if ($UsedOptionsMenu -and $dryRun) { $PauseOnExit = $true }
        }
        "code" {
            Open-TargetPath -Path $ProfRepoPath -Opener $opener -IsFile $false -DryRun $dryRun
            if ($UsedOptionsMenu -and $dryRun) { $PauseOnExit = $true }
        }
        "build" {
            Invoke-ProfBuild -DryRun $dryRun
            if ($UsedOptionsMenu) { $PauseOnExit = $true }
        }
        default {
            $validList = ($MenuActions.Keys -join ', ') + ", dry"
            throw "Unknown command '$action'. Valid commands: $validList. Run 'prof options' or 'prof help'."
        }
    }
}
catch {
    $HasError = $true
    Write-Host ""
    Write-Host "Error: $_" -ForegroundColor Red
}
finally {
    if ($PauseOnExit -or $HasError) {
        Write-Host ""
        Read-Host "Press Enter to close" | Out-Null
    }
}
