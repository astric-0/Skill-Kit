# Skill-Kit Installer
# Deploys skills from this repo to the Antigravity global config directory
# Usage: .\install.ps1 [-SkillName <name>] [-All] [-TargetDir <path>]

param(
    [string]$SkillName,
    [switch]$All,
    [string]$TargetDir = "$HOME\.gemini\config\skills"
)

$repoRoot = Split-Path -Parent $PSScriptRoot
$skillsDir = Join-Path $repoRoot "skills"
$manifest = Get-Content (Join-Path $PSScriptRoot "manifest.json") | ConvertFrom-Json

Write-Host "=== Skill-Kit Installer ===" -ForegroundColor Cyan
Write-Host "Source:  $skillsDir"
Write-Host "Target:  $TargetDir"
Write-Host ""

if (-not (Test-Path $TargetDir)) {
    New-Item -ItemType Directory -Force -Path $TargetDir | Out-Null
    Write-Host "Created target directory: $TargetDir" -ForegroundColor Yellow
}

function Install-Skill {
    param([string]$Name)
    
    $src = Join-Path $skillsDir $Name
    $dst = Join-Path $TargetDir $Name
    
    if (-not (Test-Path $src)) {
        Write-Host "  [SKIP] Skill '$Name' not found at $src" -ForegroundColor Red
        return
    }
    
    if (Test-Path $dst) {
        Remove-Item -Recurse -Force $dst
    }
    
    Copy-Item -Recurse -Force $src $dst
    Write-Host "  [OK]   $Name -> $dst" -ForegroundColor Green
}

if ($All) {
    $skills = Get-ChildItem -Directory $skillsDir -ErrorAction SilentlyContinue
    if ($skills.Count -eq 0) {
        Write-Host "No skills found in $skillsDir" -ForegroundColor Yellow
    } else {
        foreach ($skill in $skills) {
            Install-Skill -Name $skill.Name
        }
        Write-Host "`nInstalled $($skills.Count) skill(s)." -ForegroundColor Green
    }
} elseif ($SkillName) {
    Install-Skill -Name $SkillName
    Write-Host "`nDone." -ForegroundColor Green
} else {
    Write-Host "Usage:" -ForegroundColor Yellow
    Write-Host "  .\install.ps1 -All                # Install all skills"
    Write-Host "  .\install.ps1 -SkillName <name>   # Install a specific skill"
    Write-Host ""
    Write-Host "Available skills:"
    $skills = Get-ChildItem -Directory $skillsDir -ErrorAction SilentlyContinue
    foreach ($skill in $skills) {
        Write-Host "  - $($skill.Name)"
    }
}
