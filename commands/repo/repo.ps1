<#
.SYNOPSIS
    Opens a project repository in VS Code (vs), Explorer (ex), PowerShell (ps), Git Bash (gb), or GitHub (gh/issues/pr).
.EXAMPLE
    repo
    repo ytd
    repo ytd vs
    repo ytd gb
    repo ytd ps
    repo ytd ex
    repo ytd gh
    repo ytd issues
    repo ytd pr
#>
param(
    [Parameter(Position = 0)]
    [string]$ProjectArg,

    [Parameter(Position = 1)]
    [string]$OpenerArg = "vs"
)

$ErrorActionPreference = "Stop"
$IsInteractive = [string]::IsNullOrWhiteSpace($ProjectArg)
$HasError = $false

$NotesProjectsRoot = "C:\Notes\Projects"
$CodeRoot = "C:\Code"
$ValidOpeners = @("vs", "ex", "ps", "gb", "gh", "issues", "pr")

function Get-RepoCatalog {
    $repos = @()
    $seenPaths = @{}

    if (Test-Path $NotesProjectsRoot) {
        foreach ($dir in (Get-ChildItem -Directory $NotesProjectsRoot)) {
            $metaPath = Join-Path $dir.FullName "meta.md"
            if (-not (Test-Path $metaPath)) { continue }

            $raw = Get-Content $metaPath -Raw
            $shortName = $dir.Name
            if ($raw -match '(?m)^shortName:\s*(.+)$') { $shortName = $Matches[1].Trim() }

            $name = $dir.Name
            if ($raw -match '(?m)^name:\s*(.+)$') { $name = $Matches[1].Trim() }

            $codePath = $null
            if ($raw -match '(?m)\*\*Code\*\*:\s*`([^`]+)`') { $codePath = $Matches[1].Trim().TrimEnd('\') }

            $githubUrl = $null
            if ($raw -match '(?m)\*\*GitHub\*\*:\s*`?(https://github\.com/[^\s`]+)`?') {
                $githubUrl = $Matches[1].Trim().TrimEnd('/')
            }

            if ($codePath) { $seenPaths[$codePath.ToLower()] = $true }
            $repos += [PSCustomObject]@{
                Name      = $name
                ShortName = $shortName.ToUpper()
                CodePath  = $codePath
                GitHubUrl = $githubUrl
            }
        }
    }

    if (Test-Path $CodeRoot) {
        foreach ($dir in (Get-ChildItem -Directory $CodeRoot)) {
            if ($seenPaths.ContainsKey($dir.FullName.ToLower())) { continue }
            $repos += [PSCustomObject]@{
                Name      = $dir.Name
                ShortName = $dir.Name.ToUpper()
                CodePath  = $dir.FullName
                GitHubUrl = $null
            }
        }
    }

    return $repos
}

function Resolve-GitHubUrl {
    param($Repo)
    if ($Repo.GitHubUrl) { return $Repo.GitHubUrl }
    if ($Repo.CodePath -and (Test-Path $Repo.CodePath) -and (Get-Command git -ErrorAction SilentlyContinue)) {
        $remote = git -C $Repo.CodePath remote get-url origin 2>$null
        if ($LASTEXITCODE -eq 0 -and -not [string]::IsNullOrWhiteSpace($remote)) {
            $url = $remote.Trim()
            if ($url -match '^git@github\.com:(.+?)(?:\.git)?$') {
                return "https://github.com/$($Matches[1])"
            }
            return ($url -replace '\.git$', '').TrimEnd('/')
        }
    }
    return $null
}

function Find-Repo {
    param([string]$Query)
    $repos = Get-RepoCatalog
    if ($repos.Count -eq 0) {
        throw "No repositories found in $NotesProjectsRoot or $CodeRoot."
    }

    $q = $Query.Trim()
    $match = $repos | Where-Object {
        ($_.ShortName -eq $q.ToUpper()) -or
        ($_.Name -ieq $q) -or
        ($_.CodePath -and (Split-Path $_.CodePath -Leaf) -ieq $q)
    } | Select-Object -First 1

    if (-not $match) {
        $avail = ($repos | ForEach-Object { $_.ShortName }) -join ', '
        throw "Repository '$Query' not found. Available: $avail"
    }
    return $match
}

function Open-Repo {
    param(
        $Repo,
        [string]$Opener
    )

    $op = $Opener.Trim().ToLower()
    if ($ValidOpeners -notcontains $op) {
        throw "Unknown option '$Opener'. Use: $($ValidOpeners -join ', ')"
    }

    if ($op -in @("gh", "issues", "pr")) {
        $url = Resolve-GitHubUrl -Repo $Repo
        if (-not $url) {
            throw "No GitHub URL found in meta.md or git origin remote for $($Repo.Name)."
        }
        $targetUrl = switch ($op) {
            "gh"     { $url }
            "issues" { "$url/issues" }
            "pr"     { "$url/pulls" }
        }
        Write-Host "Opening in browser: $targetUrl" -ForegroundColor Green
        Start-Process $targetUrl
        return
    }

    $path = $Repo.CodePath
    if (-not $path -or -not (Test-Path $path)) {
        throw "Local code folder not found: $path"
    }

    switch ($op) {
        "vs" {
            if (-not (Get-Command code -ErrorAction SilentlyContinue)) {
                throw "'code' (VS Code) CLI not found on PATH."
            }
            Write-Host "Opening in VS Code: $path" -ForegroundColor Green
            Start-Process code -ArgumentList "`"$path`"" -WindowStyle Hidden
        }
        "ex" {
            Write-Host "Opening in Explorer: $path" -ForegroundColor Green
            Start-Process explorer.exe "`"$path`""
        }
        "ps" {
            Write-Host "Opening in PowerShell: $path" -ForegroundColor Green
            if (Get-Command wt -ErrorAction SilentlyContinue) {
                Start-Process wt -ArgumentList "-d", "`"$path`""
            } else {
                $escaped = $path -replace "'", "''"
                Start-Process powershell.exe -ArgumentList "-NoExit", "-Command", "Set-Location -LiteralPath '$escaped'"
            }
        }
        "gb" {
            $gitBash = $null
            foreach ($candidate in @(
                (Get-Command git-bash.exe -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source -ErrorAction SilentlyContinue),
                "C:\Program Files\Git\git-bash.exe",
                "C:\Program Files (x86)\Git\git-bash.exe"
            )) {
                if ($candidate -and (Test-Path $candidate)) { $gitBash = $candidate; break }
            }
            if (-not $gitBash) {
                throw "git-bash.exe not found in PATH or standard Git install directories."
            }
            Write-Host "Opening in Git Bash: $path" -ForegroundColor Green
            Start-Process $gitBash -ArgumentList "--cd=`"$path`""
        }
    }
}

try {
    $repos = Get-RepoCatalog

    if ($IsInteractive) {
        Write-Host ""
        Write-Host "=== repo ===" -ForegroundColor Cyan
        for ($i = 0; $i -lt $repos.Count; $i++) {
            Write-Host ("  [{0}] {1,-12} - {2}" -f ($i + 1), $repos[$i].ShortName, $repos[$i].Name)
        }
        Write-Host ""
        $pick = Read-Host "Select repo (number, short name, or folder)"
        if ($pick -match '^\d+$' -and [int]$pick -ge 1 -and [int]$pick -le $repos.Count) {
            $selectedRepo = $repos[[int]$pick - 1]
        } else {
            $selectedRepo = Find-Repo -Query $pick
        }

        $opInput = (Read-Host "Open with [vs] VS Code (default), [ex] Explorer, [ps] PowerShell, [gb] Git Bash, [gh] GitHub, [issues], [pr]").Trim().ToLower()
        if (-not [string]::IsNullOrWhiteSpace($opInput)) {
            $OpenerArg = $opInput
        }
    }
    else {
        $selectedRepo = Find-Repo -Query $ProjectArg
    }

    Open-Repo -Repo $selectedRepo -Opener $OpenerArg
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
