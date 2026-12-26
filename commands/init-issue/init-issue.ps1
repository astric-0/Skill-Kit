<#
.SYNOPSIS
    Initializes work on a project issue (Edge, Notes folder, VS Code, Git branch, Monthly Log).
.EXAMPLE
    init-issue
    init-issue 1,2,3
    init-issue edge,folder,notes
    init-issue ytd-6 1,2
    init-issue ytd-6 folder,edge
    init-issue all YTD-6
#>
param(
    [Parameter(Position = 0)]
    [string]$Arg1,

    [Parameter(Position = 1)]
    [string]$Arg2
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

function Resolve-IssueContext {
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

    $issueFolder = Join-Path (Join-Path $project.Folder "Issues") "$short-$issueId"
    $issueTitle = $null
    if ($project.GitHubUrl) {
        if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
            Write-Host ""
            Write-Host "[WARN] 'gh' CLI not found; cannot verify if issue #$issueId exists on GitHub ($($project.GitHubUrl))." -ForegroundColor Yellow
            $proceed = Read-Host "Proceed with setup anyway? [y/N]"
            if ($proceed.Trim().ToLower() -notin @('y', 'yes')) {
                return $null
            }
        } else {
            $ghOutput = $null
            $ghExit = 1
            $prevEap = $ErrorActionPreference
            $ErrorActionPreference = "Continue"
            try {
                $ghOutput = gh issue view $issueId --repo $project.GitHubUrl --json title -q .title 2>&1
                $ghExit = $LASTEXITCODE
            } catch {
                $ghOutput = $_.Exception.Message
                $ghExit = 1
            } finally {
                $ErrorActionPreference = $prevEap
            }

            $ghText = ($ghOutput | Out-String).Trim()
            if ($ghExit -eq 0 -and -not [string]::IsNullOrWhiteSpace($ghText)) {
                $issueTitle = $ghText
            } else {
                Write-Host ""
                if ($ghText -match 'Could not resolve to an Issue|not found|404') {
                    Write-Host "[WARN] Issue #$issueId was not found on GitHub ($($project.GitHubUrl))." -ForegroundColor Yellow
                } else {
                    Write-Host "[WARN] Could not verify issue #$issueId on GitHub ($($project.GitHubUrl))." -ForegroundColor Yellow
                    if ($ghText) {
                        Write-Host "       $ghText" -ForegroundColor DarkYellow
                    }
                }
                $proceed = Read-Host "Proceed with setup anyway? [y/N]"
                if ($proceed.Trim().ToLower() -notin @('y', 'yes')) {
                    return $null
                }
            }
        }
    }

    return [PSCustomObject]@{
        Project     = $project
        ShortName   = $short
        IssueId     = $issueId
        IssueKey    = "$short-$issueId"
        IssueFolder = $issueFolder
        IssueTitle  = $issueTitle
    }
}

$Steps = @(
    @{
        Index  = 1
        Name   = "edge"
        Label  = "Open GitHub issue in Edge"
        Action = {
            param($ctx)
            if (-not $ctx.Project.GitHubUrl) {
                Write-Host "  [WARN] No GitHub URL configured in $($ctx.Project.ShortName) meta.md. Skipping." -ForegroundColor Yellow
                return
            }
            $url = "$($ctx.Project.GitHubUrl)/issues/$($ctx.IssueId)"
            Write-Host "  Opening $url"
            if (Get-Command msedge -ErrorAction SilentlyContinue) {
                Start-Process msedge $url
            } elseif (Test-Path "C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe") {
                Start-Process "C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" $url
            } else {
                Start-Process $url
            }
        }
    }
    @{
        Index  = 2
        Name   = "folder"
        Label  = "Create issue notes folder"
        Action = {
            param($ctx)
            if (-not (Test-Path $ctx.IssueFolder)) {
                New-Item -ItemType Directory -Force -Path $ctx.IssueFolder | Out-Null
                Write-Host "  Created: $($ctx.IssueFolder)" -ForegroundColor Green
            } else {
                Write-Host "  Exists:  $($ctx.IssueFolder)" -ForegroundColor DarkGray
            }

            $issueMd = Join-Path $ctx.IssueFolder "issue.md"
            if (-not (Test-Path $issueMd)) {
                $titleText = if ($ctx.IssueTitle) { $ctx.IssueTitle } else { "Issue $($ctx.IssueId)" }
                $today = Get-Date -Format "yyyy-MM-dd"
                $stub = @(
                    "# $($ctx.IssueKey): $titleText"
                    ""
                    "- **Project:** $($ctx.Project.Name) ($($ctx.ShortName))"
                    "- **Issue:** #$($ctx.IssueId)"
                    "- **Started:** $today"
                    ""
                    "## Notes"
                    ""
                ) -join "`r`n"
                Set-Content -Path $issueMd -Value $stub -Encoding UTF8
                Write-Host "  Created: $issueMd" -ForegroundColor Green
            }
        }
    }
    @{
        Index  = 3
        Name   = "notes"
        Label  = "Open notes in VS Code"
        Action = {
            param($ctx)
            if (-not (Test-Path $ctx.IssueFolder)) {
                Write-Host "  [WARN] Notes folder does not exist yet: $($ctx.IssueFolder). Skipping." -ForegroundColor Yellow
                return
            }
            if (-not (Get-Command code -ErrorAction SilentlyContinue)) {
                Write-Host "  [WARN] 'code' CLI not found on PATH. Opening folder in Explorer instead." -ForegroundColor Yellow
                Start-Process explorer.exe $ctx.IssueFolder
                return
            }
            Write-Host "  Opening VS Code at $($ctx.IssueFolder)"
            Start-Process code -ArgumentList "`"$($ctx.IssueFolder)`"" -WindowStyle Hidden
        }
    }
    @{
        Index  = 4
        Name   = "git"
        Label  = "Check working tree & create/switch branch"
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
                    Write-Host "  [WARN] Working tree is dirty in $repoPath. Skipping branch creation." -ForegroundColor Yellow
                    $status | ForEach-Object { Write-Host "    $_" -ForegroundColor DarkYellow }
                    return
                }

                $branch = $ctx.IssueKey
                $legacyBranch = "issue-$($ctx.IssueId)"
                if (git branch --list $branch) {
                    git checkout $branch
                } elseif (git branch --list $legacyBranch) {
                    git checkout $legacyBranch
                } else {
                    git checkout -b $branch
                }
            }
            finally {
                Pop-Location
            }
        }
    }
    @{
        Index  = 5
        Name   = "log"
        Label  = "Log issue start in monthly markdown table"
        Action = {
            param($ctx)
            $now = Get-Date
            $culture = [System.Globalization.CultureInfo]::InvariantCulture
            $yearDir = Join-Path $LogsRoot $now.ToString("yyyy", $culture)
            $monthFile = "{0} - {1}.md" -f $now.ToString("MM", $culture), $now.ToString("MMMM", $culture)
            $logPath = Join-Path $yearDir $monthFile

            if (-not (Test-Path $yearDir)) {
                New-Item -ItemType Directory -Force -Path $yearDir | Out-Null
            }

            if (-not (Test-Path $logPath)) {
                $header = @(
                    "# Issue Log - $($now.ToString('MMMM yyyy', $culture))"
                    ""
                    "| Project | Start Date | Issue ID | Issue Title | End Date | Status |"
                    "|---|---|---|---|---|---|"
                ) -join "`r`n"
                Set-Content -Path $logPath -Value $header -Encoding UTF8
            }

            $lines = Get-Content -Path $logPath
            $dupPattern = "^\|\s*$([regex]::Escape($ctx.ShortName))\s*\|\s*[^|]+\|\s*$([regex]::Escape($ctx.IssueId))\s*\|"
            if ($lines | Where-Object { $_ -match $dupPattern }) {
                Write-Host "  [WARN] Issue log already exists for $($ctx.IssueKey) in $logPath. Skipping duplicate row." -ForegroundColor Yellow
                return
            }

            $title = $ctx.IssueTitle
            if ([string]::IsNullOrWhiteSpace($title)) {
                $title = Read-Host "  Issue title not fetched from GitHub; enter Issue Title (or leave blank)"
                if ([string]::IsNullOrWhiteSpace($title)) { $title = "_Untitled_" }
            }
            $safeTitle = $title -replace '\|', '\|'
            $startDate = $now.ToString("yyyy-MM-dd", $culture)
            $row = "| $($ctx.ShortName) | $startDate | $($ctx.IssueId) | $safeTitle | - | in progress |"
            Add-Content -Path $logPath -Value $row -Encoding UTF8
            Write-Host "  Logged $($ctx.IssueKey) -> $logPath" -ForegroundColor Green
        }
    }
)

function Show-StepMenu {
    Write-Host ""
    Write-Host "=== init-issue ===" -ForegroundColor Cyan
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
    if ($IsInteractive) {
        Show-StepMenu
        $StepsArg = Read-Host "Select steps (e.g. 1,2,3 | edge,folder,notes | all | Enter for Y/n)"
        if ([string]::IsNullOrWhiteSpace($StepsArg)) {
            $AskEachStep = $true
        }
    }

    $selectedSteps = Resolve-SelectedSteps -InputCsv $StepsArg
    if ($selectedSteps.Count -eq 0) {
        throw "No steps selected."
    }

    $ctx = Resolve-IssueContext -RefInput $IssueRefArg
    if (-not $ctx) {
        Write-Host ""
        Write-Host "Setup cancelled." -ForegroundColor DarkGray
    } else {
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
        Write-Host "Done ($($ctx.IssueKey))." -ForegroundColor Green
    }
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
