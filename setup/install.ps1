# Skill-Kit Installer
# Deploys skills to Antigravity global config and commands to C:\Commands
# Usage: .\install.ps1 [-SkillName <name>] [-CommandName <name>] [-All] [-TargetDir <path>] [-CommandsDir <path>]

param(
    [string]$SkillName,
    [string]$CommandName,
    [switch]$All,
    [string]$TargetDir = "$HOME\.gemini\config\skills",
    [string]$CommandsDir = "C:\Commands"
)

$repoRoot = Split-Path -Parent $PSScriptRoot
$skillsDir = Join-Path $repoRoot "skills"
$commandsSrcDir = Join-Path $repoRoot "commands"

Write-Host "=== Skill-Kit Installer ===" -ForegroundColor Cyan
Write-Host "Skills Target:   $TargetDir"
Write-Host "Commands Target: $CommandsDir"
Write-Host ""

function Ensure-Dir {
    param([string]$Path)
    if (-not (Test-Path $Path)) {
        New-Item -ItemType Directory -Force -Path $Path | Out-Null
        Write-Host "Created directory: $Path" -ForegroundColor Yellow
    }
}

function Ensure-CommandsOnPath {
    param([string]$Dir)
    $userPath = [Environment]::GetEnvironmentVariable("Path", "User")
    $parts = ($userPath -split ';') | Where-Object { $_ -ne '' }
    if ($parts -notcontains $Dir) {
        [Environment]::SetEnvironmentVariable("Path", (($parts + $Dir) -join ';'), "User")
        Write-Host "  [PATH] Added $Dir to User PATH" -ForegroundColor Yellow
    }
}

function Install-Skill {
    param([string]$Name)
    Ensure-Dir -Path $TargetDir
    $src = Join-Path $skillsDir $Name
    $dst = Join-Path $TargetDir $Name
    if (-not (Test-Path $src)) {
        Write-Host "  [SKIP] Skill '$Name' not found at $src" -ForegroundColor Red
        return
    }
    if (Test-Path $dst) { Remove-Item -Recurse -Force $dst }
    Copy-Item -Recurse -Force $src $dst
    Write-Host "  [OK]   Skill: $Name -> $dst" -ForegroundColor Green
}

function Install-UserCommand {
    param([string]$Name)
    Ensure-Dir -Path $CommandsDir
    Ensure-CommandsOnPath -Dir $CommandsDir
    $src = Join-Path $commandsSrcDir $Name
    if (-not (Test-Path $src)) {
        Write-Host "  [SKIP] Command '$Name' not found at $src" -ForegroundColor Red
        return
    }
    Copy-Item -Force (Join-Path $src "*.ps1") $CommandsDir -ErrorAction SilentlyContinue
    Copy-Item -Force (Join-Path $src "*.cmd") $CommandsDir -ErrorAction SilentlyContinue
    Write-Host "  [OK]   Command: $Name -> $CommandsDir" -ForegroundColor Green
}

if ($All) {
    $skills = Get-ChildItem -Directory $skillsDir -ErrorAction SilentlyContinue
    foreach ($skill in $skills) { Install-Skill -Name $skill.Name }

    $cmds = Get-ChildItem -Directory $commandsSrcDir -ErrorAction SilentlyContinue
    foreach ($cmd in $cmds) { Install-UserCommand -Name $cmd.Name }

    $globalRulesSrc = Join-Path $PSScriptRoot "AGENTS.md"
    if (Test-Path $globalRulesSrc) {
        $rulesTarget = Join-Path (Split-Path -Parent $TargetDir) "AGENTS.md"
        Ensure-Dir -Path (Split-Path -Parent $rulesTarget)
        Copy-Item -Force $globalRulesSrc $rulesTarget
        Write-Host "  [OK]   Global Rules -> $rulesTarget" -ForegroundColor Green
    }

    Write-Host "`nInstalled $($skills.Count) skill(s) and $($cmds.Count) command(s)." -ForegroundColor Green
} elseif ($SkillName -or $CommandName) {
    if ($SkillName) { Install-Skill -Name $SkillName }
    if ($CommandName) { Install-UserCommand -Name $CommandName }
    Write-Host "`nDone." -ForegroundColor Green
} else {
    Write-Host "Usage:" -ForegroundColor Yellow
    Write-Host "  .\install.ps1 -All                  # Install all skills and commands"
    Write-Host "  .\install.ps1 -SkillName <name>     # Install a specific skill"
    Write-Host "  .\install.ps1 -CommandName <name>   # Install a specific command"
    Write-Host ""
    Write-Host "Available skills:"
    Get-ChildItem -Directory $skillsDir -ErrorAction SilentlyContinue | ForEach-Object { Write-Host "  - $($_.Name)" }
    Write-Host ""
    Write-Host "Available commands:"
    Get-ChildItem -Directory $commandsSrcDir -ErrorAction SilentlyContinue | ForEach-Object { Write-Host "  - $($_.Name)" }
}
