<#
.SYNOPSIS
    Multi-step command template for C:\Commands\.
.EXAMPLE
    <command-name>
    <command-name> 1,2,3
    <command-name> stepone,steptwo
    <command-name> all
#>
param(
    [Parameter(Position = 0)]
    [string]$StepsArg,

    [switch]$DryRun
)

$ErrorActionPreference = "Stop"
$IsInteractive = [string]::IsNullOrWhiteSpace($StepsArg)
$HasError = $false

# Define command steps in execution order
$Steps = @(
    @{ Index = 1; Name = "stepone"; Label = "First step description"; Action = { param($ctx) Write-Host "Running step 1..." } }
    @{ Index = 2; Name = "steptwo"; Label = "Second step description"; Action = { param($ctx) Write-Host "Running step 2..." } }
)

function Show-StepMenu {
    Write-Host ""
    Write-Host "=== <command-name> ===" -ForegroundColor Cyan
    foreach ($s in $Steps) {
        Write-Host ("  [{0}] {1,-10} - {2}" -f $s.Index, $s.Name, $s.Label)
    }
    Write-Host "  [all]          - Run all steps (no prompts)"
    Write-Host "  [Enter]        - Ask [Y/n] before each step"
    Write-Host ""
}

function Resolve-SelectedSteps {
    param([string]$InputCsv)

    if ([string]::IsNullOrWhiteSpace($InputCsv)) {
        return $Steps
    }

    $tokens = $InputCsv -split ',' | ForEach-Object { $_.Trim().ToLower() } | Where-Object { $_ -ne '' }
    if ($tokens -contains 'all') {
        return $Steps
    }

    $selected = @()
    foreach ($t in $tokens) {
        $match = $Steps | Where-Object { ([string]$_.Index -eq $t) -or ($_.Name.ToLower() -eq $t) } | Select-Object -First 1
        if (-not $match) {
            throw "Unknown step: '$t'"
        }
        if ($selected -notcontains $match) {
            $selected += $match
        }
    }
    return $selected
}

try {
    $AskEachStep = $false
    if ($IsInteractive) {
        Show-StepMenu
        $StepsArg = Read-Host "Select steps (e.g. 1,2 | stepone,steptwo | all | Enter for Y/n)"
        if ([string]::IsNullOrWhiteSpace($StepsArg)) {
            $AskEachStep = $true
        }
    }

    $selectedSteps = Resolve-SelectedSteps -InputCsv $StepsArg
    if ($selectedSteps.Count -eq 0) {
        throw "No steps selected."
    }

    # Gather required inputs once upfront (customize per command)
    $context = @{}
    # Example: $context.IssueId = Read-Host "Enter Issue ID"

    foreach ($step in $selectedSteps) {
        if ($AskEachStep) {
            $ans = Read-Host "`nRun [$($step.Index)] $($step.Name) - $($step.Label)? [Y/n]"
            if (-not [string]::IsNullOrWhiteSpace($ans) -and $ans.Trim().ToLower() -notin @('y', 'yes')) {
                Write-Host "  Skipped [$($step.Index)] $($step.Name)." -ForegroundColor DarkGray
                continue
            }
        }
        Write-Host ""
        Write-Host "--> [$($step.Index)] $($step.Name): $($step.Label)" -ForegroundColor Yellow
        if ($DryRun) {
            Write-Host "  [DRY-RUN] Would run '$($step.Name)'" -ForegroundColor DarkGray
        } else {
            & $step.Action $context
        }
    }

    Write-Host ""
    Write-Host "Done." -ForegroundColor Green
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
