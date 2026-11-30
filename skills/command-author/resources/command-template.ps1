<#
.SYNOPSIS
    <command-name> - <one-line purpose>
.DESCRIPTION
    Multi-step command template for C:\Commands\.
    Keep this file ASCII-only: Windows PowerShell 5.1 reads BOM-less UTF-8 files as ANSI.
.EXAMPLE
    <command-name> <ID>
    <command-name> <ID> first second
    <command-name> <ID> first,second
    <command-name> options
    <command-name> <ID> dry
    <command-name> help
#>
param(
    [Parameter(Position = 0, ValueFromRemainingArguments = $true)]
    [string[]]$ArgList
)

$ErrorActionPreference = 'Stop'

# --- Config ------------------------------------------------------------------

$CmdName  = '<command-name>'
$NotesDir = 'C:\Notes'
$CodeDir  = 'C:\Code'
# Import-Module (Join-Path $PSScriptRoot '<module>.psm1') -Force

# Blocks, in the fixed order they always run (regardless of user input order)
$Blocks = [ordered]@{
    first  = '<what the first block does>'
    second = '<what the second block does>'
}
$BlockNames = @($Blocks.Keys)
$IdPattern  = '^[A-Za-z]+-\d+$'    # subject the command works on (drop if none)

# --- Helpers -----------------------------------------------------------------

function Test-Yes([string]$answer) { return ([string]::IsNullOrWhiteSpace($answer) -or $answer.Trim().ToLower() -in @('y', 'yes')) }
function Write-Fail([string]$msg) { Write-Host "`n  ERROR: $msg" -ForegroundColor Red }
function Write-Skip([string]$msg) { Write-Host "  $msg" -ForegroundColor DarkGray }

function Show-Help {
    Write-Host ""
    Write-Host "  $CmdName - <purpose>" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  Usage:" -ForegroundColor Yellow
    Write-Host "    $CmdName <ID>                  run every block"
    Write-Host "    $CmdName <ID> <block> ...      run only these blocks (space or comma separated)"
    Write-Host "    $CmdName [<ID>] options        pick blocks from a menu"
    Write-Host "    $CmdName ... dry               show what would happen, change nothing"
    Write-Host "    $CmdName help                  show this help"
    Write-Host ""
    Write-Host "  Blocks (always run in this order):" -ForegroundColor Yellow
    foreach ($name in $BlockNames) { Write-Host ("    {0,-12}{1}" -f $name, $Blocks[$name]) }
    Write-Host ""
}

function Read-BlockSelection {
    while ($true) {
        Write-Host ""
        Write-Host "  $CmdName :: choose blocks" -ForegroundColor Cyan
        for ($i = 0; $i -lt $BlockNames.Count; $i++) {
            Write-Host ("    {0}. {1,-12}{2}" -f ($i + 1), $BlockNames[$i], $Blocks[$BlockNames[$i]])
        }
        Write-Host "  Enter CSV (e.g. 2 or 1-2 or first, second)  [blank / Q = quit]" -ForegroundColor DarkGray
        $raw = Read-Host -Prompt " "
        if ([string]::IsNullOrWhiteSpace($raw) -or $raw.Trim() -ieq 'q') { return }

        $picked = @(); $bad = @()
        foreach ($part in ($raw -split ',')) {
            $p = $part.Trim()
            if (-not $p) { continue }
            if ($p -match '^(\d+)\s*-\s*(\d+)$') {
                $from = [int]$Matches[1]; $to = [int]$Matches[2]
                if ($from -lt 1 -or $to -gt $BlockNames.Count -or $from -gt $to) { $bad += $p; continue }
                foreach ($n in $from..$to) { $picked += $BlockNames[$n - 1] }
            } elseif ($p -match '^\d+$') {
                $n = [int]$p
                if ($n -lt 1 -or $n -gt $BlockNames.Count) { $bad += $p; continue }
                $picked += $BlockNames[$n - 1]
            } elseif ($BlockNames -contains $p) {
                $picked += $p.ToLower()
            } else { $bad += $p }
        }
        if ($bad.Count -gt 0) { Write-Host "  Invalid: $($bad -join ', ') - try again." -ForegroundColor Red; continue }
        if ($picked.Count -eq 0) { return }
        return $picked
    }
}

# Lazy + cached + confirmed value (pattern for anything slow or guessed)
function Resolve-Something($ctx) {
    if ($ctx.Something) { return $ctx.Something }
    $guess = '<detected value>'
    $answer = Read-Host -Prompt "  Something [$guess] (Enter = accept, or type another)"
    $ctx.Something = if ([string]::IsNullOrWhiteSpace($answer)) { $guess } else { $answer.Trim() }
    return $ctx.Something
}

# --- Blocks ------------------------------------------------------------------

function Invoke-First($ctx) {
    if (-not $ctx.Explicit) {
        if (-not (Test-Yes (Read-Host -Prompt "  Run first? (Y/n)"))) { Write-Skip "Skipped."; return }
    }
    if ($ctx.Dry) { Write-Host "  [dry] would do <first>" -ForegroundColor DarkCyan; return }
    # Local gatekeeper & external call example:
    # git -C $Repo ... ; if ($LASTEXITCODE -ne 0) { Write-Fail "..."; throw "first failed" }
    Write-Host "  Done." -ForegroundColor Green
}

function Invoke-Second($ctx) {
    if ($ctx.Dry) { Write-Host "  [dry] would do <second>" -ForegroundColor DarkCyan; return }
    Write-Host "  Done." -ForegroundColor Green
}

# --- Parse arguments & Run ---------------------------------------------------

$IsInteractive = ($ArgList.Count -eq 0)
$HasError = $false
$ExitCode = 0

try {
    $tokens = @($ArgList | Where-Object { $_ } | ForEach-Object { $_ -split '[\s,]+' } | Where-Object { $_ })
    if ($tokens.Count -eq 0) { Show-Help; return }

    $Id = $null; $selected = @(); $optionsMode = $false; $dry = $false; $unknown = @()
    foreach ($t in $tokens) {
        if ($t -match $IdPattern) {
            if ($Id -and $Id -ne $t.ToUpper()) { Write-Fail "More than one ID given ($Id, $($t.ToUpper()))."; $HasError = $true; $ExitCode = 1; return }
            $Id = $t.ToUpper()
        } elseif ($t -ieq 'help') { Show-Help; return }
          elseif ($t -ieq 'options') { $optionsMode = $true; $IsInteractive = $true }
          elseif ($t -ieq 'dry' -or $t -ieq '--dry') { $dry = $true }
          elseif ($BlockNames -contains $t) { if ($selected -notcontains $t.ToLower()) { $selected += $t.ToLower() } }
          else { $unknown += $t }
    }

    if ($unknown.Count -gt 0) {
        Write-Fail "Unknown word(s): $($unknown -join ', ')"
        Write-Host "  Valid: $($BlockNames -join ', '), options, dry, help" -ForegroundColor DarkGray
        $HasError = $true; $ExitCode = 1; return
    }
    if ($optionsMode -and $selected.Count -gt 0) {
        Write-Fail "'options' cannot be combined with block names."
        $HasError = $true; $ExitCode = 1; return
    }

    if ($optionsMode) {
        $selected = @(Read-BlockSelection)
        if ($selected.Count -eq 0) { Write-Skip "`n  Nothing selected - bye."; return }
    }
    while (-not $Id) {
        $IsInteractive = $true
        $entered = Read-Host -Prompt "  ID (blank = quit)"
        if ([string]::IsNullOrWhiteSpace($entered)) { Write-Skip "`n  No ID - bye."; return }
        if ($entered.Trim() -match $IdPattern) { $Id = $entered.Trim().ToUpper() }
        else { Write-Host "  Invalid format. Expected: PROJECT-123" -ForegroundColor Red }
    }

    $explicit = $selected.Count -gt 0
    $run = if ($explicit) { @($BlockNames | Where-Object { $selected -contains $_ }) } else { $BlockNames }
    $ctx = @{ Id = $Id; Explicit = $explicit; Dry = $dry; Something = $null }

    Write-Host ""
    Write-Host "  ================================================" -ForegroundColor Cyan
    Write-Host "    $CmdName :: $Id$(if ($dry) { '  [DRY RUN]' })" -ForegroundColor Cyan
    Write-Host "  ================================================" -ForegroundColor Cyan
    if ($explicit) { Write-Host "  -> Running: $($run -join ', ')" -ForegroundColor DarkCyan }

    $step = 1
    foreach ($name in $run) {
        Write-Host "`n  [$step/$($run.Count)] $name - $($Blocks[$name])" -ForegroundColor Yellow
        switch ($name) {
            'first'  { Invoke-First $ctx }
            'second' { Invoke-Second $ctx }
        }
        $step++
    }
    Write-Host "`n  Done." -ForegroundColor Green
}
catch {
    $HasError = $true
    $ExitCode = 1
    Write-Fail "$_"
}
finally {
    if ($IsInteractive -or $HasError) {
        Write-Host ""
        Read-Host "Press Enter to close" | Out-Null
    }
}
exit $ExitCode
