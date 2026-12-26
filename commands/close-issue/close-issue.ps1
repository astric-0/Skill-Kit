<#
.SYNOPSIS
    Closes or pauses work on a project issue (Monthly Log, local issue.md, Git branch, GitHub PR/issue).
.EXAMPLE
    close-issue
    close-issue 1,2,3
    close-issue log,notes
    close-issue ytd-6 1,2
    close-issue all YTD-6
    close-issue 1,2,4 YTD-6 -Status fixed -NonInteractive
#>
param(
    [Parameter(Position = 0)]
    [string]$Arg1,

    [Parameter(Position = 1)]
    [string]$Arg2,

    [string]$Status,

    [string]$Note,

    [switch]$NonInteractive
)

$ErrorActionPreference = "Stop"
$StepsArg = $null
$IssueRefArg = $null

if (-not [string]::IsNullOrWhiteSpace($Arg1)) {
    if ($Arg1.Trim() -match '^[A-Za-z0-9_-]+-\d+$') {
        $IssueRefArg = $Arg1.Trim()
        $StepsArg = $Arg2
    } else {
        $StepsArg = $Arg1.Trim()
        $IssueRefArg = $Arg2
    }
}

$IsInteractive = [string]::IsNullOrWhiteSpace($StepsArg)
$HasError = $false

$CodeRoot = "C:\Code"
$LogsRoot = "C:\Commands\init-issue\logs"

function Get-ProjectCatalog {
    $projects = @()
    if (-not (Test-Path $CodeRoot)) { return $projects }

    foreach ($repoDir in (Get-ChildItem -Directory $CodeRoot)) {
        $workDir = Join-Path $repoDir.FullName "work"
        $metaPath = Join-Path $workDir "meta.md"
        if (-not (Test-Path $metaPath)) { continue }

        $raw = Get-Content $metaPath -Raw
        $shortName = $repoDir.Name
        if ($raw -match '(?m)^shortName:\s*(.+)$') { $shortName = $Matches[1].Trim() }

        $name = $repoDir.Name
        if ($raw -match '(?m)^name:\s*(.+)$') { $name = $Matches[1].Trim() }

        $codePath = $repoDir.FullName
        if ($raw -match '(?m)\*\*Code\*\*:\s*`([^`]+)`') { $codePath = $Matches[1].Trim().TrimEnd('\') }

        $githubUrl = $null
        if ($raw -match '(?m)\*\*GitHub\*\*:\s*`?(https://github\.com/[^\s`]+)`?') {
            $githubUrl = $Matches[1].Trim().TrimEnd('/')
        }

        $projects += [PSCustomObject]@{
            Name      = $name
            ShortName = $shortName.ToUpper()
            Folder    = $workDir
            CodePath  = $codePath
            GitHubUrl = $githubUrl
        }
    }
    return $projects
}

function Resolve-CloseContext {
    param([string]$RefInput)

    $projects = Get-ProjectCatalog
    if ($projects.Count -eq 0) {
        throw "No projects with work\meta.md found under $CodeRoot."
    }

    if ([string]::IsNullOrWhiteSpace($RefInput)) {
        Write-Host ""
        Write-Host "Available projects: $(($projects | ForEach-Object { $_.ShortName }) -join ', ')" -ForegroundColor DarkGray
        $RefInput = Read-Host "Enter Issue (e.g. YTD-6)"
    }

    $RefInput = $RefInput.Trim()
    if ($RefInput -match '^([A-Za-z0-9_-]+)-(\d+)$') {
        $short = $Matches[1].ToUpper()
        $issueId = $Matches[2]
    }
    elseif ($RefInput -match '^\d+$') {
        $issueId = $RefInput
        Write-Host ""
        for ($i = 0; $i -lt $projects.Count; $i++) {
            Write-Host ("  [{0}] {1} ({2})" -f ($i + 1), $projects[$i].ShortName, $projects[$i].Name)
        }
        $pick = Read-Host "Select project number or short name"
        if ($pick -match '^\d+$' -and [int]$pick -ge 1 -and [int]$pick -le $projects.Count) {
            $short = $projects[[int]$pick - 1].ShortName
        } else {
            $short = $pick.Trim().ToUpper()
        }
    }
    else {
        throw "Invalid issue format '$RefInput'. Expected <SHORT>-<ID> (e.g. YTD-6)."
    }

    $project = $projects | Where-Object { $_.ShortName -eq $short } | Select-Object -First 1
    if (-not $project) {
        throw "Project '$short' not found in $CodeRoot (expected <repo>\work\meta.md)."
    }

    if (-not [string]::IsNullOrWhiteSpace($Status)) {
        $statusInput = $Status
    } elseif ($NonInteractive) {
        $statusInput = "fixed"
    } else {
        Write-Host ""
        Write-Host "Close status:" -ForegroundColor DarkGray
        Write-Host "  [1] fixed"
        Write-Host "  [2] non-issue"
        Write-Host "  [3] paused"
        $statusInput = Read-Host "Select status (1-3 or custom, default: fixed)"
    }
    $resolvedStatus = switch ($statusInput.Trim().ToLower()) {
        ""          { "fixed" }
        "1"         { "fixed" }
        "fixed"     { "fixed" }
        "2"         { "non-issue" }
        "non-issue" { "non-issue" }
        "3"         { "paused" }
        "paused"    { "paused" }
        default     { $statusInput.Trim().ToLower() }
    }

    if ($PSBoundParameters.ContainsKey('Note') -or $NonInteractive) {
        $resolvedNote = if ($null -eq $Note) { "" } else { $Note.Trim() }
    } else {
        $resolvedNote = (Read-Host "Closing note (optional, Enter to skip)").Trim()
    }

    return [PSCustomObject]@{
        Project     = $project
        ShortName   = $short
        IssueId     = $issueId
        IssueKey    = "$short-$issueId"
        IssueFolder = Join-Path (Join-Path $project.Folder "Issues") "$short-$issueId"
        Status      = $resolvedStatus
        Note        = $resolvedNote
    }
}

$Steps = @(
    @{
        Index  = 1
        Name   = "log"
        Label  = "Update End Date & Status in monthly log"
        Action = {
            param($ctx)
            if (-not (Test-Path $LogsRoot)) {
                Write-Host "  [WARN] Logs directory not found ($LogsRoot). Skipping." -ForegroundColor Yellow
                return
            }

            $logFiles = Get-ChildItem -Path $LogsRoot -Recurse -Filter "*.md" | Sort-Object FullName -Descending
            $rowPattern = "^\|\s*$([regex]::Escape($ctx.ShortName))\s*\|\s*([^|]+)\|\s*$([regex]::Escape($ctx.IssueId))\s*\|\s*([^|]+)\|\s*([^|]+)\|\s*([^|]+)\|"
            $endDate = if ($ctx.Status -eq "paused") { "-" } else { Get-Date -Format "yyyy-MM-dd" }

            foreach ($file in $logFiles) {
                $lines = @(Get-Content -Path $file.FullName)
                $updated = $false
                for ($i = 0; $i -lt $lines.Count; $i++) {
                    if ($lines[$i] -match $rowPattern) {
                        $startDate = $Matches[1].Trim()
                        $title = $Matches[2].Trim()
                        $lines[$i] = "| $($ctx.ShortName) | $startDate | $($ctx.IssueId) | $title | $endDate | $($ctx.Status) |"
                        $updated = $true
                        break
                    }
                }
                if ($updated) {
                    Set-Content -Path $file.FullName -Value $lines -Encoding UTF8
                    Write-Host "  Updated $($ctx.IssueKey) -> Status: $($ctx.Status), End Date: $endDate in $($file.FullName)" -ForegroundColor Green
                    return
                }
            }

            Write-Host "  [WARN] No existing log entry found for $($ctx.IssueKey) in $LogsRoot." -ForegroundColor Yellow
        }
    }
    @{
        Index  = 2
        Name   = "notes"
        Label  = "Log close status & note into local issue.md"
        Action = {
            param($ctx)
            if (-not (Test-Path $ctx.IssueFolder)) {
                New-Item -ItemType Directory -Force -Path $ctx.IssueFolder | Out-Null
            }

            $issueMd = Join-Path $ctx.IssueFolder "issue.md"
            $today = Get-Date -Format "yyyy-MM-dd"
            if (-not (Test-Path $issueMd)) {
                Set-Content -Path $issueMd -Value "# $($ctx.IssueKey)`r`n" -Encoding UTF8
            }

            $entry = @("", "## Close Log ($today)", "- **Status:** $($ctx.Status)")
            if (-not [string]::IsNullOrWhiteSpace($ctx.Note)) {
                $entry += "- **Note:** $($ctx.Note)"
            }
            Add-Content -Path $issueMd -Value ($entry -join "`r`n") -Encoding UTF8
            Write-Host "  Logged to $issueMd" -ForegroundColor Green
        }
    }
    @{
        Index  = 3
        Name   = "git"
        Label  = "Check working tree & switch to main/master"
        Action = {
            param($ctx)
            $repoPath = $ctx.Project.CodePath
            if (-not $repoPath -or -not (Test-Path $repoPath)) {
                Write-Host "  [WARN] Code path not found ($repoPath). Skipping." -ForegroundColor Yellow
                return
            }

            Push-Location $repoPath
            try {
                $status = git status --porcelain 2>$null
                if ($LASTEXITCODE -ne 0) {
                    Write-Host "  [WARN] $repoPath is not a git repository. Skipping." -ForegroundColor Yellow
                    return
                }
                if (-not [string]::IsNullOrWhiteSpace(($status -join "`n"))) {
                    Write-Host "  [WARN] Working tree is dirty in $repoPath. Skipping branch switch." -ForegroundColor Yellow
                    $status | ForEach-Object { Write-Host "    $_" -ForegroundColor DarkYellow }
                    return
                }

                $targetBranch = $null
                foreach ($candidate in @("main", "master")) {
                    if (git branch --list $candidate) { $targetBranch = $candidate; break }
                }
                if (-not $targetBranch) {
                    Write-Host "  [WARN] Neither 'main' nor 'master' branch found. Skipping." -ForegroundColor Yellow
                    return
                }

                git checkout $targetBranch
            }
            finally {
                Pop-Location
            }
        }
    }
    @{
        Index  = 4
        Name   = "github"
        Label  = "Check PR merge & close issue on GitHub"
        Action = {
            param($ctx)
            if ($ctx.Status -eq "paused") {
                Write-Host "  Status is 'paused' — leaving GitHub issue open." -ForegroundColor DarkGray
                return
            }
            if (-not $ctx.Project.GitHubUrl) {
                Write-Host "  [WARN] No GitHub URL configured in $($ctx.Project.ShortName) meta.md. Skipping." -ForegroundColor Yellow
                return
            }
            if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
                Write-Host "  [WARN] 'gh' CLI not found. Skipping." -ForegroundColor Yellow
                return
            }

            $repo = $ctx.Project.GitHubUrl
            if ($ctx.Status -ne "non-issue") {
                $prs = @()
                foreach ($candidateBranch in @($ctx.IssueKey, "issue-$($ctx.IssueId)")) {
                    $prsJson = gh pr list --repo $repo --head $candidateBranch --state all --json number,state,mergedAt,url 2>$null
                    if ($LASTEXITCODE -eq 0 -and -not [string]::IsNullOrWhiteSpace($prsJson)) {
                        $parsed = @($prsJson | ConvertFrom-Json)
                        if ($parsed.Count -gt 0) {
                            $prs = $parsed
                            break
                        }
                    }
                }
                if ($prs.Count -gt 0) {
                    $openPr = $prs | Where-Object { $_.state -eq "OPEN" } | Select-Object -First 1
                    if ($openPr) {
                        Write-Host "  [WARN] PR #$($openPr.number) ($($openPr.url)) is still OPEN (not merged). Merge the PR before closing the issue on GitHub." -ForegroundColor Yellow
                        return
                    }
                    $mergedPr = $prs | Where-Object { $_.state -eq "MERGED" } | Select-Object -First 1
                    if ($mergedPr) {
                        Write-Host "  Verified PR #$($mergedPr.number) is merged." -ForegroundColor DarkGray
                    }
                }
            }

            $reason = if ($ctx.Status -eq "non-issue") { "not planned" } else { "completed" }
            $closeArgs = @("issue", "close", $ctx.IssueId, "--repo", $repo, "--reason", $reason)
            if (-not [string]::IsNullOrWhiteSpace($ctx.Note)) {
                $closeArgs += @("--comment", $ctx.Note)
            }
            & gh @closeArgs
        }
    }
)

function Show-StepMenu {
    Write-Host ""
    Write-Host "=== close-issue ===" -ForegroundColor Cyan
    foreach ($s in $Steps) {
        Write-Host ("  [{0}] {1,-8} - {2}" -f $s.Index, $s.Name, $s.Label)
    }
    Write-Host "  [all]        - Run all steps (no prompts)"
    Write-Host "  [Enter]      - Ask [Y/n] before each step"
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
    if ($IsInteractive -and -not $NonInteractive) {
        Show-StepMenu
        $StepsArg = Read-Host "Select steps (e.g. 1,2,3 | log,notes | all | Enter for Y/n)"
        if ([string]::IsNullOrWhiteSpace($StepsArg)) {
            $AskEachStep = $true
        }
    }

    $selectedSteps = Resolve-SelectedSteps -InputCsv $StepsArg
    if ($selectedSteps.Count -eq 0) {
        throw "No steps selected."
    }

    $ctx = Resolve-CloseContext -RefInput $IssueRefArg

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
        & $step.Action $ctx
    }

    Write-Host ""
    Write-Host "Done ($($ctx.IssueKey) -> $($ctx.Status))." -ForegroundColor Green
}
catch {
    $HasError = $true
    Write-Host ""
    Write-Host "Error: $_" -ForegroundColor Red
}
finally {
    if (($IsInteractive -or $HasError) -and -not $NonInteractive) {
        Write-Host ""
        Read-Host "Press Enter to close" | Out-Null
    }
}
