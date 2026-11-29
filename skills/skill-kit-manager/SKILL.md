---
name: skill-kit-manager
description: >-
  Manages the user's Skill-Kit repository and workspace structure. This skill is
  activated whenever a new skill, tool, PowerShell script, or automation workflow
  is created in a conversation. It prompts the user to archive the new skill into
  the Skill-Kit project at C:\Code\Skill-Kit\, updates the AGENTS.md index and
  manifest.json, and maintains the workspace conventions. Also activated when the
  user mentions Skill-Kit, workspace structure, notes, or project tracking.
---

# Skill-Kit Manager

You manage the user's portable skills repository and workspace structure.

## Workspace Layout

The user organizes work across two root directories:

| Path | Purpose |
|---|---|
| `C:\Notes\` | Development notes, project tracking, learning |
| `C:\Notes\Projects\<project-name>\meta.md` | Project metadata (name, shortName, description, local code path, GitHub URL, tech stack, status, created date) |
| `C:\Notes\Projects\<project-name>\Issues\` | Local issue tracking with `NNN-title.md` naming convention |
| `C:\Code\` | Source code for all projects |
| `C:\Commands\` | User terminal & `Win + R` commands (`.ps1` + `.cmd` pairs, on User `PATH`) |
| `C:\Code\Skill-Kit\` | **This repo** — portable skills, commands, tools, and scripts |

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
> - Copy it to `skills/<name>/` (or `shared/scripts/` for standalone scripts)
> - Update `AGENTS.md` with its entry
> - Update `setup/manifest.json`

### When User Says Yes — Procedure

1. **Pre-Archive Audit (MANDATORY before copying or modifying anything):**
   Inspect every file being added or updated for:
   - **Personal information**: Usernames, emails, personal machine paths (e.g., `C:\Users\<name>\...` instead of `$HOME` / `~`), personal repo names, or private identifiers.
   - **Credentials & secrets**: API keys, tokens, passwords, connection strings, `.env` values, or auth headers.
   - **Over-coupling / too rigidly structured**: Hardcoded assumptions tied to a single project, specific tech stack, or narrow folder layout that would break portability on another project or machine.

   **If ANY of these are found:**
   - **STOP** before making any changes to `Skill-Kit`.
   - **Alert the user** with the exact findings (file, line/section, and why it's flagged).
   - **Discuss with the user** how they want to handle it (e.g., parameterize it, use `$HOME`, replace with placeholders, or keep it as-is) and wait for their confirmation before proceeding.

2. **Determine the target location:**
   - Full skills → `C:\Code\Skill-Kit\skills\<skill-name>\`
   - User commands → `C:\Code\Skill-Kit\commands\<command-name>\` (containing `<command-name>.ps1`, `<command-name>.cmd`, and `README.md`)
   - Standalone scripts → `C:\Code\Skill-Kit\shared\scripts\`
   - Shared tools → `C:\Code\Skill-Kit\shared\tools\`
   - PowerShell functions/modules → `C:\Code\Skill-Kit\shared\functions\`

3. **Copy all related files** to the target location, preserving the standard structure:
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

4. **Identify external tools and dependencies.** Inspect the skill's scripts and instructions. List every external CLI tool, command, or application the skill relies on. Examples:
   - CLI tools: `git`, `gh`, `node`, `npm`, `python`, `yt-dlp`, `ffmpeg`
   - PowerShell modules: `PSReadLine`, `Az`, etc.
   - System features: specific Windows features, services, etc.

5. **Update `C:\Code\Skill-Kit\AGENTS.md`**:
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

6. **Update `C:\Code\Skill-Kit\setup\manifest.json`** — Add the skill to the `skills` array or the command to the `commands` array:
   ```json
   {
     "name": "<skill-or-command-name>",
     "path": "skills/<name> | commands/<name>",
     "description": "<what it does>",
     "addedDate": "<ISO date>",
     "requiredTools": ["tool1", "tool2"]
   }
   ```

7. **Verify** the files were copied correctly by listing the target directory.

8. **Git commit & push** the changes in the Skill-Kit repo:
   ```powershell
   Set-Location "C:\Code\Skill-Kit"
   git add -A
   git commit -m "Add skill: <skill-name>"
   git push
   ```
   - For commands use: `git commit -m "Add command: <command-name>"`
   - For shared scripts/tools use: `git commit -m "Add shared script: <name>"`
   - For updates to existing skills use: `git commit -m "Update skill: <skill-name> — <what changed>"`
   - Always commit and push after any change to the Skill-Kit repo (adds, updates, removals), provided a remote is configured.

9. **Report the Sync Explicitly (MANDATORY):**
   After every sync to `Skill-Kit`, ALWAYS include a dedicated **Skill-Kit Sync Report** section in your response (never omit it or bury it in a generic summary):
   ```markdown
   ### 🧰 Skill-Kit Sync Report
   - **Copied:** `<source>` → `C:\Code\Skill-Kit\<target>` (list files)
   - **Updated:** `AGENTS.md`, `setup/manifest.json` (or "None")
   - **Commit:** `<commit-hash>` — `<commit message>`
   - **Push:** `origin/<branch>` (success / skipped — no remote)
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

When creating issues in `C:\Notes\Projects\<project>\Issues\`:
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

When creating `meta.md` for a project in `C:\Notes\Projects\<project>\`:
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
