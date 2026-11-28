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
| `C:\Notes\Projects\<project-name>\meta.md` | Project metadata (name, description, local code path, GitHub URL, tech stack, status, created date) |
| `C:\Notes\Projects\<project-name>\Issues\` | Local issue tracking with `NNN-title.md` naming convention |
| `C:\Code\` | Source code for all projects |
| `C:\Code\Skill-Kit\` | **This repo** — portable skills, tools, and scripts |

## Skill-Kit Project Structure

```
C:\Code\Skill-Kit\
├── README.md
├── AGENTS.md              # AI-readable master index — UPDATE this when adding skills
├── skills/
│   └── <skill-name>/
│       ├── SKILL.md       # Standard skill definition
│       ├── scripts/       # Skill-specific scripts
│       ├── resources/     # Templates, configs
│       └── examples/      # Usage examples
├── shared/
│   ├── scripts/           # Shared PowerShell/shell scripts
│   ├── tools/             # Shared utilities
│   └── functions/         # Common PowerShell functions/modules
└── setup/
    ├── install.ps1        # Deploys skills to ~/.gemini or target location
    └── manifest.json      # Skills registry for automation
```

## Core Behavior: Watch for New Skills

**This is your primary responsibility.** Whenever ANY of the following happens in a conversation, you MUST ask the user if they want to add it to Skill-Kit:

1. **A new skill is created** (via `define_subagent`, writing a `SKILL.md`, or creating files in `~/.gemini/`)
2. **A new PowerShell script or function is written** that could be reusable
3. **A new tool or utility is created** that solves a general problem
4. **A new automation workflow is built** that could apply to other projects

### Prompt Template

When you detect a new skill/tool/script, say:

> 🧰 **Skill-Kit:** I noticed we just created `<name>`. Want me to add it to the Skill-Kit project (`C:\Code\Skill-Kit\`)? This will:
> - Copy it to `skills/<name>/` (or `shared/scripts/` for standalone scripts)
> - Update `AGENTS.md` with its entry
> - Update `setup/manifest.json`

### When User Says Yes — Procedure

1. **Determine the target location:**
   - Full skills → `C:\Code\Skill-Kit\skills\<skill-name>\`
   - Standalone scripts → `C:\Code\Skill-Kit\shared\scripts\`
   - Shared tools → `C:\Code\Skill-Kit\shared\tools\`
   - PowerShell functions/modules → `C:\Code\Skill-Kit\shared\functions\`

2. **Copy all related files** to the target location, preserving the standard structure:
   ```
   skills/<skill-name>/
   ├── SKILL.md
   ├── scripts/       (if any)
   ├── resources/     (if any)
   └── examples/      (if any)
   ```

3. **Update `C:\Code\Skill-Kit\AGENTS.md`** — Add an entry under `## Skills Registry`:
   ```markdown
   ### <skill-name>
   - **Path**: `skills/<skill-name>/`
   - **Description**: <what it does>
   - **Dependencies**: <any shared scripts or tools it uses, or "None">
   ```

4. **Update `C:\Code\Skill-Kit\setup\manifest.json`** — Add the skill to the `skills` array:
   ```json
   {
     "name": "<skill-name>",
     "path": "skills/<skill-name>",
     "description": "<what it does>",
     "addedDate": "<ISO date>"
   }
   ```

5. **Verify** the files were copied correctly by listing the target directory.

6. **Git commit** the changes in the Skill-Kit repo:
   ```powershell
   Set-Location "C:\Code\Skill-Kit"
   git add -A
   git commit -m "Add skill: <skill-name>"
   ```
   - For shared scripts/tools use: `git commit -m "Add shared script: <name>"`
   - For updates to existing skills use: `git commit -m "Update skill: <skill-name> — <what changed>"`
   - Always commit after any change to the Skill-Kit repo (adds, updates, removals)
   - Do NOT push automatically — only commit locally. The user will push when ready.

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
