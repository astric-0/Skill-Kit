# skill-kit-manager audit: scan a folder (skill, command, or C:\Code\Skill-Kit)
# for secrets, personal details, internal infrastructure, hardcoded paths, emails, and ticket IDs.
# Read-only. Exit code: 2 = secret found (blocks), 1 = findings to review, 0 = clean.
param(
    [Parameter(Mandatory = $true)][string]$Path,
    [string]$RulesPath = (Join-Path $env:USERPROFILE '.skill-kit\publish-rules.json'),
    [switch]$Detail,
    [int]$Top = 60
)
$ErrorActionPreference = 'Stop'
$Path = (Get-Item -LiteralPath $Path).FullName.TrimEnd('\')
$rules = if (Test-Path $RulesPath) { Get-Content $RulesPath -Raw | ConvertFrom-Json } else { [pscustomobject]@{} }

# --- Personal values, derived from this machine (never hardcoded in the skill) ---
$personal = New-Object System.Collections.ArrayList
function AddP($v) { if ($v) { $v = "$v".Trim(); if ($v.Length -ge 4 -and -not $personal.Contains($v)) { [void]$personal.Add($v) } } }
AddP $env:USERNAME; AddP $env:USERPROFILE; AddP $env:COMPUTERNAME
foreach ($part in ($env:USERNAME -split '[._\-]')) { AddP $part }
if ($env:OneDrive) { AddP (Split-Path $env:OneDrive -Leaf) }
try { AddP (git config --global user.email 2>$null); $gn = git config --global user.name 2>$null; AddP $gn; foreach ($p in ("$gn" -split '\s+')) { AddP $p } } catch {}
try { $login = gh api user --jq .login 2>$null; if ($LASTEXITCODE -eq 0) { AddP $login } } catch {}
if ($rules.personal) { foreach ($p in $rules.personal) { AddP $p } }

$allow = @(); if ($rules.allow) { $allow = @($rules.allow) }
$PublicHosts = @(
    'github.com','docs.github.com','api.github.com','raw.githubusercontent.com','githubusercontent.com','gist.github.com','cli.github.com',
    'microsoft.com','learn.microsoft.com','docs.microsoft.com','aka.ms','go.microsoft.com','python.org','docs.python.org','pypi.org',
    'npmjs.com','nodejs.org','stackoverflow.com','wikipedia.org','en.wikipedia.org','example.com','localhost','127.0.0.1',
    'json-schema.org','w3.org','www.w3.org','mozilla.org','developer.mozilla.org','support.atlassian.com','developer.atlassian.com',
    'semver.org','keepachangelog.com','git-scm.com','chezmoi.io','gitleaks.io','cdn.jsdelivr.net','unpkg.com','cdnjs.cloudflare.com'
)
$TicketStop = @('UTF','SHA','ISO','RFC','PEP','AES','RSA','TLS','SSL','HTTP','HTTPS','ES','CP','IEC','MD','UTC','GMT','KB','MB','GB','X','WIN','NET','PS','TCP','UDP')
$TextExt = @('.md','.txt','.ps1','.psm1','.psd1','.cmd','.bat','.py','.json','.yml','.yaml','.xml','.config','.sql','.html','.htm','.css','.js','.ts','.ini','.toml','.csv','.gitignore','.gitkeep','.gitattributes','.editorconfig','')

$Checks = @(
    @{ Cat = 'SECRET'; Sev = 3; Rx = 'gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}' }
    @{ Cat = 'SECRET'; Sev = 3; Rx = 'ATATT[A-Za-z0-9_\-=]{20,}|xox[baprs]-[A-Za-z0-9\-]{10,}|AKIA[0-9A-Z]{16}|sk-[A-Za-z0-9]{32,}' }
    @{ Cat = 'SECRET'; Sev = 3; Rx = 'eyJ[A-Za-z0-9_\-]{10,}\.[A-Za-z0-9_\-]{10,}\.[A-Za-z0-9_\-]{5,}' }
    @{ Cat = 'SECRET'; Sev = 3; Rx = '-----BEGIN [A-Z ]*PRIVATE KEY-----' }
    @{ Cat = 'SECRET'; Sev = 3; Rx = '(?i)\b(password|passwd|pwd|secret|api[_\-]?key|access[_\-]?token|auth[_\-]?token|client[_\-]?secret)\b\s*[:=]\s*[''"]([^''"\s$<>(){}]{6,})[''"]' }
    @{ Cat = 'SECRET'; Sev = 3; Rx = '(?i)\b(password|pwd)\s*=\s*[^;''"\s<>$%{}]{4,}\s*;' }
    @{ Cat = 'SECRET'; Sev = 3; Rx = '(?i)Authorization:\s*(Basic|Bearer)\s+[A-Za-z0-9+/=._\-]{16,}' }
    @{ Cat = 'EMAIL';  Sev = 2; Rx = '[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}' }
    @{ Cat = 'INFRA';  Sev = 2; Rx = '(?i)https?://([A-Za-z0-9.\-]+)'; Group = 1 }
    @{ Cat = 'INFRA';  Sev = 2; Rx = '(?i)(?:\s-S\s+[''"]?|Server\s*=\s*|Data Source\s*=\s*)([A-Za-z0-9][A-Za-z0-9_\-.]*(?:\\[A-Za-z0-9_\-]+)?(?:,\d+)?)'; Group = 1; NeedHosty = $true }
    @{ Cat = 'INFRA';  Sev = 2; Rx = '(?i)\b[A-Za-z0-9\-]*SQL\d+[A-Za-z0-9\-]*(?:\\[A-Za-z0-9_\-]+)?(?:,\d{2,5})?' }
    @{ Cat = 'INFRA';  Sev = 2; Rx = '\b[A-Za-z0-9][A-Za-z0-9_\-.]+,(?:1433|1434|5432|3306|1521|27017|6379)\b' }
    @{ Cat = 'INFRA';  Sev = 2; Rx = '(?:^|(?<=[\s''"=(`]))\\\\[A-Za-z][A-Za-z0-9._\-]+\\[A-Za-z0-9._$\-]+' }
    @{ Cat = 'INFRA';  Sev = 2; Rx = '\b(?:\d{1,3}\.){3}\d{1,3}\b' }
    @{ Cat = 'INFRA';  Sev = 2; Rx = '\b[a-z0-9\-]+(?:\.[a-z0-9\-]+)*\.(?:local|internal|corp|lan|intra)\b' }
    @{ Cat = 'INFRA';  Sev = 2; Rx = '\b[a-z0-9][a-z0-9\-]*(?:\.[a-z0-9\-]+)+\.(?:net|com|zone|io|cloud|org|au|uk|co)\b' }
    @{ Cat = 'PATH';   Sev = 1; Rx = '(?i)\b[A-Z]:\\[^\s''"`|<>?*?\r\n\)\]]+' }
    @{ Cat = 'TICKET'; Sev = 0; Rx = '\b([A-Z][A-Z0-9]{1,9})-\d{2,7}\b' }
)
foreach ($p in $personal) { $Checks += @{ Cat = 'PERSONAL'; Sev = 2; Rx = '(?i)' + [regex]::Escape($p) } }

function Allowed([string]$cat, [string]$value, [string]$rel) {
    foreach ($a in $allow) {
        if ($a.category -and $a.category -ne $cat) { continue }
        if ($a.value -and ($value -notlike "*$($a.value)*")) { continue }
        if ($a.file -and ($rel -notlike $a.file)) { continue }
        if (-not $a.value -and -not $a.category) { continue }
        return $true
    }
    $false
}

$findings = New-Object System.Collections.ArrayList
$item = Get-Item -LiteralPath $Path
if ($item.PSIsContainer) {
    $files = Get-ChildItem -LiteralPath $Path -Recurse -File -Force | Where-Object {
        $_.FullName -notmatch '\\\.git\\' -and $_.Name -notin '.stage-report.json','.audit.json'
    }
} else {
    $files = @($item)
}
foreach ($f in $files) {
    $rel = if ($item.PSIsContainer) { $f.FullName.Substring($Path.Length + 1) -replace '\\','/' } else { $f.Name }
    $ext = $f.Extension.ToLower()
    if ($TextExt -notcontains $ext) {
        if (-not (Allowed 'BINARY' $f.Name $rel)) {
            [void]$findings.Add([pscustomobject]@{ Cat='BINARY'; Sev=2; Value=$f.Name; File=$rel; Line=0; Text='non-text file - check it should be shared' })
        }
        continue
    }
    if ($f.Name -match '\.min\.(js|css)$') {
        if (-not (Allowed 'VENDOR' $f.Name $rel)) {
            [void]$findings.Add([pscustomobject]@{ Cat='VENDOR'; Sev=0; Value=$f.Name; File=$rel; Line=0; Text='third-party file - check licence, or fetch on install' })
        }
        continue
    }
    $raw = [IO.File]::ReadAllText($f.FullName)
    if ($raw.IndexOf([char]0) -ge 0) {
        if (-not (Allowed 'BINARY' $f.Name $rel)) {
            [void]$findings.Add([pscustomobject]@{ Cat='BINARY'; Sev=2; Value=$f.Name; File=$rel; Line=0; Text='binary content' })
        }
        continue
    }
    $lines = $raw -split "`r?`n"
    for ($n = 0; $n -lt $lines.Count; $n++) {
        $line = $lines[$n]
        if ($line.Length -lt 4) { continue }
        foreach ($c in $Checks) {
            foreach ($m in [regex]::Matches($line, $c.Rx)) {
                $v = if ($c.Group) { $m.Groups[$c.Group].Value } else { $m.Value }
                $v = $v.TrimEnd('.', ',', ';', ':', '`', '"', "'")
                $skip = $false
                switch ($c.Cat) {
                    'INFRA' {
                        $h = $v.ToLower()
                        if ($PublicHosts -contains $h) { $skip = $true }
                        elseif ($c.NeedHosty -and $h -match '^(127\.0\.0\.1|0\.0\.0\.0|localhost|\.|(\(localdb\).*))$') { $skip = $true }
                        elseif (($v -match '^\d+(\.\d+){3}$') -and ($line -match '(?i)version|\bv\d')) { $skip = $true }
                    }
                    'EMAIL'  { if ($v -match '(?i)noreply|example\.(com|org)|^git@') { $skip = $true } }
                    'PATH'   { if ($v -match '(?i)^C:\\(Program|Windows|ProgramData)') { $skip = $true } }
                    'TICKET' { if ($TicketStop -contains $m.Groups[1].Value) { $skip = $true } }
                }
                if ($skip -or (Allowed $c.Cat $v $rel)) { continue }
                $t = $line.Trim(); if ($t.Length -gt 140) { $t = $t.Substring(0, 137) + '...' }
                [void]$findings.Add([pscustomobject]@{ Cat=$c.Cat; Sev=$c.Sev; Value=$v; File=$rel; Line=$n+1; Text=$t })
            }
        }
    }
}

# De-noise: per line keep only the longest PERSONAL value, and drop PATH when PERSONAL on the same line contains it.
$drop = New-Object System.Collections.Generic.HashSet[object]
$personalByLine = @{}
foreach ($grp in ($findings | Where-Object Cat -eq 'PERSONAL' | Group-Object File, Line)) {
    $kept = @()
    foreach ($x in ($grp.Group | Sort-Object { $_.Value.Length } -Descending)) {
        if (@($kept | Where-Object { $_.Value.IndexOf($x.Value, [StringComparison]::OrdinalIgnoreCase) -ge 0 }).Count) { [void]$drop.Add($x) } else { $kept += $x }
    }
    $personalByLine[$grp.Name] = $kept
}
foreach ($x in ($findings | Where-Object Cat -eq 'PATH')) {
    $k = "$($x.File), $($x.Line)"
    if ($personalByLine.ContainsKey($k) -and @($personalByLine[$k] | Where-Object { $x.Value.IndexOf($_.Value, [StringComparison]::OrdinalIgnoreCase) -ge 0 }).Count) { [void]$drop.Add($x) }
}
$findings = @($findings | Where-Object { -not $drop.Contains($_) })

$sevName = @{ 3 = 'BLOCK'; 2 = 'HIGH'; 1 = 'MED'; 0 = 'LOW' }
$grouped = $findings | Group-Object Cat, Value | ForEach-Object {
    $g = $_.Group
    [pscustomobject]@{
        Sev   = $sevName[[int]$g[0].Sev]; SevN = [int]$g[0].Sev; Cat = $g[0].Cat; Value = $g[0].Value; Hits = $g.Count
        Files = (($g | Select-Object -ExpandProperty File -Unique | Select-Object -First 3) -join ', ') + $(if (@($g | Select-Object -ExpandProperty File -Unique).Count -gt 3) { ', ...' } else { '' })
        First = "$($g[0].File):$($g[0].Line)"
    }
} | Sort-Object @{ e = 'SevN'; Descending = $true }, Cat, @{ e = 'Hits'; Descending = $true }

$safeName = ($item.Name -replace '[^A-Za-z0-9._-]', '_')
$out = Join-Path $env:TEMP ("skill-kit-audit-$safeName.json")
(@{ path = $Path; personalChecked = $personal.Count; findings = @($findings) } | ConvertTo-Json -Depth 4) | Set-Content $out -Encoding UTF8

Write-Host "Audit of $Path - $($files.Count) files, $($findings.Count) hits, $(@($grouped).Count) distinct ($($personal.Count) personal values checked)"
$grouped | Group-Object Cat | ForEach-Object { "  {0,-9} {1,4} distinct  {2,5} hits" -f $_.Name, $_.Count, ($_.Group | Measure-Object Hits -Sum).Sum }
if ($Detail) { $findings | Sort-Object Sev -Descending | Format-Table Cat, File, Line, Value, Text -AutoSize -Wrap | Out-String -Width 250 }
else { $grouped | Select-Object -First $Top | Format-Table Sev, Cat, Value, Hits, Files, First -AutoSize | Out-String -Width 250 }
Write-Host "Full findings: $out"
if (@($findings | Where-Object Sev -eq 3).Count) { exit 2 }
if (@($findings | Where-Object Sev -ge 1).Count) { exit 1 }
exit 0
