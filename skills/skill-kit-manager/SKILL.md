---
name: skill-kit-manager
description: >-
  Manages the user's Skill-Kit repository and workspace structure. This skill is
  activated whenever a new skill, tool, PowerShell script, or automation workflow
  is created in a conversation. It prompts the user to archive the new skill into
  the Skill-Kit project at C:\Code\Skill-Kit\, runs an automated + manual audit,
  updates the AGENTS.md index and manifest.json, and maintains workspace
  conventions. Also activated when the user mentions Skill-Kit, workspace
  structure, notes, or project tracking.
---

# Skill-Kit Manager

You manage the user's portable skills repository and workspace structure.

## Workspace Layout

The user organizes work across two root directories:

| Path | Purpose |
|---|---|
| `C:\Notes\` | Knowledge base & learning notes (`lessons\`, `kb\`) |
| `C:\Code\<repo>\work\meta.md` | Local, git-excluded project metadata (excluded via `.git/info/exclude`: name, shortName, description, local code path, GitHub URL, tech stack, status, created date) |
| `C:\Code\<repo>\work\Issues\` | Local, git-excluded issue tracking (`<SHORT>-<ID>\issue.md`) |
| `C:\Code\` | Source code for all projects |
| `C:\Commands\` | User terminal & `Win + R` commands (`.ps1` + `.cmd` pairs, on User `PATH`) |
| `C:\Code\Skill-Kit\` | **This repo** — portable skills, commands, tools, and scripts |
| `~\.skill-kit\publish-rules.json` | Optional local audit rules (`allow`, `exclude`, `personal` — never published) |

## Skill-Kit Project Structure

```
C:\Code\Skill-Kit\
├── README.md
├── AGENTS.md              # AI-readable master index — UPDATE this when adding skills or commands
├── skills/
│   └── <skill-name>/
│       ├── SKILL.md       # Standard skill definition
│       ├── scripts/       # Skill-specific scripts
│       ├── resources/     # Templates, configs
│       └── examples/      # Usage examples
├── commands/
│   └── <command-name>/
│       ├── <command-name>.ps1   # Command logic
│       ├── <command-name>.cmd   # Win+R / CLI shim
│       └── README.md            # Detailed docs (purpose, steps, usage, side effects)
├── shared/
│   ├── scripts/           # Shared PowerShell/shell scripts
│   ├── tools/             # Shared utilities
│   └── functions/         # Common PowerShell functions/modules
└── setup/
    ├── install.ps1        # Deploys skills to ~/.gemini and commands to C:\Commands
    └── manifest.json      # Skills & commands registry for automation
```

## Core Behavior: Watch for New Skills

**This is your primary responsibility.** Whenever ANY of the following happens in a conversation, you MUST ask the user if they want to add it to Skill-Kit:

1. **A new skill is created** (via `define_subagent`, writing a `SKILL.md`, or creating files in `~/.gemini/`)
2. **A new user command is created** in `C:\Commands\` (e.g., via `command-author`, `.ps1` + `.cmd` pair)
3. **A new PowerShell script or function is written** that could be reusable
4. **A new tool or utility is created** that solves a general problem
5. **A new automation workflow is built** that could apply to other projects

### Prompt Template

When you detect a new skill/tool/script, say:

> 🧰 **Skill-Kit:** I noticed we just created `<name>`. Want me to add it to the Skill-Kit project (`C:\Code\Skill-Kit\`)? This will:
> - Audit it for secrets, personal paths, and over-coupling
> - Copy it to `skills/<name>/` (or `commands/<name>/` / `shared/scripts/`)
> - Update `AGENTS.md` with its entry and tool dependencies
> - Update `setup/manifest.json`

### When User Says Yes — Procedure

1. **Pre-Archive Audit (MANDATORY before copying or modifying anything):**
   Run the automated audit script first against the source folder/files:
   ```powershell
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$env:USERPROFILE\.gemini\config\skills\skill-kit-manager\scripts\audit.ps1" -Path "<source-path>"
   ```
   - `exit 2` (`SECRET` / `BLOCK`): **STOP immediately.** Secrets are never allowed—remove at the source and advise rotation.
   - `exit 1` (`PERSONAL`, `EMAIL`, `INFRA`, `PATH`, `BINARY`): Present findings **grouped** (`value · where · count · recommendation`) and discuss with the user. Record persistent decisions in `~\.skill-kit\publish-rules.json` using `{ "allow": [{ "category": "...", "value": "...", "file": "..." }], "personal": [...] }` so they are asked once, not every sync.
   - Audit reports write to `$env:TEMP\skill-kit-audit-*.json` (never inside repo subfolders), and `Skill-Kit\.gitignore` should exclude `*.audit.json`, `local.md`, `*.local.*`, and `*-temp.*`.
   - **Manual review too:** Regexes are a safety net, not a substitute. Also read new/changed files for over-coupling, client/colleague names, or single-project assumptions.
   - **`local.md` Overlay Convention:** Environment-specific inventories (DB servers, private URLs, account lists) belong in a git-ignored `local.md` inside the live skill folder, never in `SKILL.md`.

2. **Built-in Copy Exclusions (Never Archive):**
   When copying from live folders into `C:\Code\Skill-Kit\`, exclude:
   - Rollback/temp/backup files: `*-temp.*`, `*.bak`, `*.orig`, `*.tmp`, `*.kit-bak-*`
   - Local overlays & secrets: `local.md`, `*.local.*`, `.env`, `.env.*`, `mcp*.json`, `*.key`, `*.pem`, `*.pfx`, `*.pat`, `*.token`
   - Generated/cache/binary noise: `.venv/`, `venv/`, `__pycache__/`, `node_modules/`, `*.pyc`, `*.lnk`, `*.log`, `*.db`, `*.db-*`

3. **Determine the target location:**
   - Full skills → `C:\Code\Skill-Kit\skills\<skill-name>\`
   - User commands → `C:\Code\Skill-Kit\commands\<command-name>\` (containing `<command-name>.ps1`, `<command-name>.cmd`, and `README.md`)
   - Standalone scripts → `C:\Code\Skill-Kit\shared\scripts\`
   - Shared tools → `C:\Code\Skill-Kit\shared\tools\`
   - PowerShell functions/modules → `C:\Code\Skill-Kit\shared\functions\`

4. **Copy all related files** (respecting exclusions) to the target location, preserving the standard structure:
   ```
   skills/<skill-name>/
   ├── SKILL.md
   ├── scripts/       (if any)
   ├── resources/     (if any)
   └── examples/      (if any)
   ```
   For user commands, also **generate or update `commands/<command-name>/README.md`** with:
   - **Purpose:** Why the command exists and what workflow it automates.
   - **Steps / Options:** Detailed breakdown of each step, flag, or opener.
   - **Inputs & Launch Modes:** Interactive menu, `[Y/n]` mode, direct CLI args, and defaults.
   - **Usage Examples:** Concrete `Win + R` and terminal examples.
   - **Dependencies & Side Effects:** Required tools and files/branches/URLs touched.

5. **Identify external tools and dependencies.** Inspect the skill's scripts and instructions. List every external CLI tool, command, or application the skill relies on (e.g., `git`, `gh`, `node`, `npm`, `python`, `yt-dlp`, `ffmpeg`, PowerShell modules).

6. **Update `C:\Code\Skill-Kit\AGENTS.md`**:
   - For skills, add an entry under `## Skills Registry`:
     ```markdown
     ### <skill-name>
     - **Path**: `skills/<skill-name>/`
     - **Description**: <what it does>
     - **Dependencies**: <any shared scripts or tools it uses, or "None">
     - **Required Tools**: <list of external CLIs/apps, e.g. `git`, `gh` — or "None">
     ```
   - For commands, add an entry under `## Commands Registry`:
     ```markdown
     ### <command-name>
     - **Path**: `commands/<command-name>/`
     - **Description**: <what it does>
     - **Steps**: <comma-separated step names, or "Single-step">
     - **Required Tools**: <list of external CLIs/apps, or "None">
     - **Installed at**: `C:\Commands\`
     ```
   Also update the `## External Tool Dependencies` section with any new tools.

7. **Update `C:\Code\Skill-Kit\setup\manifest.json`** — Add or update the entry in `skills` or `commands`:
   ```json
   {
     "name": "<skill-or-command-name>",
     "path": "skills/<name> | commands/<name>",
     "description": "<what it does>",
     "addedDate": "<ISO date>",
     "requiredTools": ["tool1", "tool2"]
   }
   ```

8. **Verify & Final Repo Audit:**
   - List the target directory to confirm copied files.
   - Run `audit.ps1 -Path "C:\Code\Skill-Kit"` to verify the repo is clean before committing.
   - Never delete removed (`GONE`) files from `Skill-Kit` automatically—print the `git rm` command for the user.

9. **Git Commit & Push (Explicit Gates):**
   - Show `git -C "C:\Code\Skill-Kit" --no-pager status --short` and `git -C "C:\Code\Skill-Kit" --no-pager diff --stat`.
   - **Ask before committing.** Commit messages: `Add skill: <name>`, `Add command: <name>`, `Add shared script: <name>`, or `Update skill: <name> - <what changed>`.
   - **Ask again before `git -C "C:\Code\Skill-Kit" push`.** Never force-push.

10. **Report the Sync Explicitly (MANDATORY):**
    After every sync to `Skill-Kit`, ALWAYS include a dedicated **Skill-Kit Sync Report** section in your response (never omit it or bury it in a generic summary):
    ```markdown
    ### 🧰 Skill-Kit Sync Report
    - **Copied:** `<source>` → `C:\Code\Skill-Kit\<target>` (list files)
    - **Updated:** `AGENTS.md`, `setup/manifest.json` (or "None")
    - **Audit:** clean / allowed findings
    - **Commit:** `<commit-hash>` — `<commit message>`
    - **Push:** `origin/<branch>` (success / skipped — user declined or no remote)
    ```

## Tool Dependency Tracking

**This is critical for portability.** Every skill, script, and tool in Skill-Kit may depend on external CLIs or applications being installed. You MUST track these so that setting up on a new machine is painless.

### What to Track

For each skill, identify and record:
- **CLI tools**: Any command-line program the skill invokes (e.g., `git`, `gh`, `node`, `python`, `ffmpeg`, `yt-dlp`)
- **Package managers**: Tools needed to install dependencies (e.g., `npm`, `pip`, `winget`, `scoop`)
- **PowerShell modules**: Any imported PS modules beyond built-ins
- **Runtime versions**: Minimum versions if relevant (e.g., `node >= 18`, `python >= 3.10`)

### Where to Record

1. **Per-skill** in `AGENTS.md` under each skill's registry entry (`Required Tools` field)
2. **Per-skill** in `manifest.json` under each skill's `requiredTools` array
3. **Aggregated** in `AGENTS.md` under `## External Tool Dependencies` — a master list of all tools needed across all skills, with install commands

### Format in AGENTS.md — External Tool Dependencies Section

```markdown
## External Tool Dependencies

All external tools required across all skills. Use this for sanity checks on a new machine.

| Tool | Required By | Install Command | Notes |
|---|---|---|---|
| `git` | skill-kit-manager | `winget install Git.Git` | Version control |
| `gh` | skill-kit-manager | `winget install GitHub.cli` | GitHub CLI |
```

## Issue Naming Convention

When creating issues in `C:\Code\<repo>\work\Issues\`:
- Format: `NNN-short-title.md` (e.g., `001-setup-project.md`)
- Each issue file has this structure:
  ```markdown
  ---
  status: open | in-progress | done | closed
  priority: low | medium | high | critical
  created: YYYY-MM-DD
  ---
  # NNN — Short Title

  ## Description
  <details>

  ## Tasks
  - [ ] Task 1
  - [ ] Task 2
  ```

## Project meta.md Convention

When creating `meta.md` for a project in `C:\Code\<repo>\work\`:
```markdown
---
name: <Project Name>
shortName: <ABC>
description: <One-line description>
status: active | paused | done | archived
created: YYYY-MM-DD
---
# <Project Name>

## Paths
- **Code**: `C:\Code\<project-name>\`
- **GitHub**: `https://github.com/<user>/<repo>`

## Tech Stack
- <list technologies>

## Notes
<any additional context>
```
