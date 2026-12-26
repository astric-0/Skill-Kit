# Skill-Kit — AI Agent Index

This file is the master index for all skills, tools, and scripts in this repository.
Any AI assistant can read this file to understand what's available and how to use it.

## Overview

This repository (`C:\Code\Skill-Kit`) is a portable collection of custom AI skills,
PowerShell scripts, and automation tools. Each skill follows the standard Antigravity
skill structure (`SKILL.md` with YAML frontmatter).

## Workspace Layout

| Path | Purpose |
|---|---|
| `C:\Notes\` | Core folder for knowledge base and learning notes (`lessons\`, `kb\`) |
| `C:\Code\` | Source code for all projects (local issue tracking under `<repo>\work\`, excluded via `.git/info/exclude`) |
| `C:\Code\Skill-Kit\` | This repo — portable skills and tools |

## Skills Registry

### skill-kit-manager
- **Path**: `skills/skill-kit-manager/`
- **Description**: Watches for new skills, tools, and scripts created in conversations and prompts the user to archive them into the Skill-Kit project. Runs automated + manual audits (`scripts/audit.ps1`), enforces exclusions, updates this index and `manifest.json`, and manages git commit/push gates.
- **Dependencies**: None
- **Required Tools**: `git`, `powershell`
- **Installed at**: `~/.gemini/config/skills/skill-kit-manager/` (global)

### fetch-issue
- **Path**: `skills/fetch-issue/`
- **Description**: Fetches a GitHub issue's details (title, body, labels, comments, attachments) and writes/updates a local issue.md with downloaded attachments. Can be triggered standalone or by init-issue.
- **Dependencies**: None
- **Required Tools**: `gh`, `curl`
- **Installed at**: `~/.gemini/config/skills/fetch-issue/` (global)

### init-issue
- **Path**: `skills/init-issue/`
- **Description**: Initializes a working session for a project issue. Detects project/issue from context, triggers fetch-issue, counts previous sessions, renames the conversation using the naming scheme (<SHORT>-<IssueID> - #<SessionCount>), provides a summary, and handles session wrap-up (`close-issue`).
- **Dependencies**: `fetch-issue`
- **Required Tools**: `gh`, `curl`
- **Installed at**: `~/.gemini/config/skills/init-issue/` (global)

### init-project
- **Path**: `skills/init-project/`
- **Description**: Scaffolds a new project following workspace conventions (`C:\Code\<name>\`, local git-excluded `work\meta.md` and `work\Issues\`) and optionally initializes git and a GitHub repo.
- **Dependencies**: None
- **Required Tools**: `git`, `gh`
- **Installed at**: `~/.gemini/config/skills/init-project/` (global)

### skill-author
- **Path**: `skills/skill-author/`
- **Description**: Authors or updates reusable Antigravity skills with a 3-gate harvest filter and overlap check, from scratch, from the current conversation, or retrospectively from past sessions.
- **Dependencies**: `skill-kit-manager`
- **Required Tools**: None
- **Installed at**: `~/.gemini/config/skills/skill-author/` (global)

### add-issue
- **Path**: `skills/add-issue/`
- **Description**: Collaboratively discusses, scopes, and recommends new GitHub issues (or sequenced issue roadmaps) before drafting them, and never creates issues on GitHub without explicit user confirmation.
- **Dependencies**: None
- **Required Tools**: `gh`
- **Installed at**: `~/.gemini/config/skills/add-issue/` (global)

### command-author
- **Path**: `skills/command-author/`
- **Description**: Authors reusable Windows terminal and `Win + R` commands in `C:\Commands\` as `.ps1` + `.cmd` pairs, reading chat context, asking clarifying questions, and structuring multi-step menu/CLI commands.
- **Dependencies**: None
- **Required Tools**: `powershell`
- **Installed at**: `~/.gemini/config/skills/command-author/` (global)

### release
- **Path**: `skills/release/`
- **Description**: Repo-independent release workflow that auto-detects project tooling or CI release workflows, drafts version bumps and notes, confirms the plan, then tags and creates a draft GitHub Release.
- **Dependencies**: None
- **Required Tools**: `git`, `gh`
- **Installed at**: `~/.gemini/config/skills/release/` (global)

### close-issue
- **Path**: `skills/close-issue/`
- **Description**: Closes or wraps up a project issue session: verifies the local issue branch, checks repository standards and PR templates, promotes reusable KB findings via `compass`, generates `pr-description.md`, and updates `issue.md`. Supports `close-issue auto` to run PR suitability checks, `post-pr`, confirmed `--squash` merge, `close-issue 1,2,4 <SHORT>-<ID>`, and optional `release`.
- **Dependencies**: `compass`, `post-pr`, `release`
- **Required Tools**: `git`, `gh`, `close-issue`
- **Installed at**: `~/.gemini/config/skills/close-issue/` (global)

### post-pr
- **Path**: `skills/post-pr/`
- **Description**: Validates `pr-description.md` against the remote repository's PR template, integrates test evidence from `<issue-dir>/testing/self-testing.md` (opening a draft PR in the browser if local images need upload), and creates the GitHub PR via `gh`.
- **Dependencies**: `close-issue`
- **Required Tools**: `git`, `gh`
- **Installed at**: `~/.gemini/config/skills/post-pr/` (global)

### compass
- **Path**: `skills/compass/`
- **Description**: Consults and grows the investigation knowledge base at `C:\Notes\kb\` (`global/` + `<SHORT>/` per-project folders in one git repo). Orients at issue start, captures reusable findings into `_inbox/<ISSUE>.md`, promotes/curates patterns, and backfills from solved issues.
- **Dependencies**: None
- **Required Tools**: `git`
- **Installed at**: `~/.gemini/config/skills/compass/` (global)

### prof
- **Path**: `skills/prof/`
- **Description**: Teaches software development, philosophy, song lyrics/poetics (Dev, Phil, and Ric personas), and technical concepts with core mental models, diagrams, quick uses, gotchas, a gentle correction corner, Socratic questions, lesson notes (`C:\Notes\lessons\`), interactive quizzes, Thought Experiments, Reflect (Personal Mirror), and hands-on labs. Includes `[prof-app]` companion protocol (`app-protocol.md`).
- **Dependencies**: None
- **Required Tools**: `powershell` (optional, read-only fact verification)
- **Installed at**: `~/.gemini/config/skills/prof/` (global)

### app-architect
- **Path**: `skills/app-architect/`
- **Description**: Purpose-first product design, UX ergonomics, feature interrogation, and system architecture for desktop, web, and CLI apps, with Go + Wails + Win32 blueprints (`references/wails-win32.md`) distilled from `ytd` and `prof`.
- **Dependencies**: None
- **Required Tools**: `go`, `node`, `npm`, `wails` (optional, when using Wails blueprint)
- **Installed at**: `~/.gemini/config/skills/app-architect/` (global)

### repo-publish
- **Path**: `skills/repo-publish/`
- **Description**: Prepares local repos for public GitHub publishing and cross-agent reuse: scans manifests/paths, configures GitHub `noreply` author email, scaffolds `README.md`, `AGENTS.md`, `SPEC.md`, `.gitignore`, and portable skills, then creates and pushes via `gh`.
- **Dependencies**: `release`, `skill-kit-manager` (optional audit)
- **Required Tools**: `git`, `gh`
- **Installed at**: `~/.gemini/config/skills/repo-publish/` (global)

### agents-md-guardian
- **Path**: `skills/agents-md-guardian/`
- **Description**: Passive-active steward for a repository's `AGENTS.md` (or `agent.md`): watches changes, patterns, coding standards, architecture boundaries, UI styling/theme tokens, basic project info, and hard-won gotchas; checks alignment/drift; and asks the user before committing whether to update `AGENTS.md`.
- **Dependencies**: None
- **Required Tools**: `git`
- **Installed at**: `~/.gemini/config/skills/agents-md-guardian/` (global)

## Commands Registry

### init-issue
- **Path**: `commands/init-issue/`
- **Description**: Initializes work on a project issue from terminal or `Win + R` (`.ps1` + `.cmd` pair).
- **Steps**: `edge`, `folder`, `notes`, `git`, `log`
- **Required Tools**: `powershell`, `git`, `gh` (optional, for title lookup), `code` (optional, VS Code)
- **Installed at**: `C:\Commands\`

### close-issue
- **Path**: `commands/close-issue/`
- **Description**: Closes or pauses work on a project issue from terminal or `Win + R` (`.ps1` + `.cmd` pair).
- **Steps**: `log`, `notes`, `git`, `github`
- **Required Tools**: `powershell`, `git`, `gh` (optional, for PR/issue close)
- **Installed at**: `C:\Commands\`

### work
- **Path**: `commands/work/`
- **Description**: Opens a repo's local, git-excluded `work\` folder, an issue folder under `work\Issues\`, or issue logs in VS Code (`vs`, default), Explorer (`ex`), or PowerShell (`ps`).
- **Steps**: Single-step launcher (`issues`, `work`/`project`, `logs`, `root`, plus `<SHORT>-<ID>` / `<SHORT>` shorthand)
- **Required Tools**: `powershell`, `code` (optional, VS Code), `wt` (optional, Windows Terminal)
- **Installed at**: `C:\Commands\`

### notes
- **Path**: `commands/notes/`
- **Description**: Opens issue notes, project notes, or issue logs in VS Code (`vs`, default), Explorer (`ex`), or PowerShell (`ps`).
- **Steps**: Single-step launcher (`issues`, `project`/`notes`, `logs`, `root`, plus `<SHORT>-<ID>` / `<SHORT>` shorthand)
- **Required Tools**: `powershell`, `code` (optional, VS Code), `wt` (optional, Windows Terminal)
- **Installed at**: `C:\Commands\`

### repo
- **Path**: `commands/repo/`
- **Description**: Opens a project repository in VS Code (`vs`, default), Explorer (`ex`), PowerShell (`ps`), Git Bash (`gb`), or GitHub (`gh`, `issues`, `pr`).
- **Steps**: Single-step launcher (resolves `work\meta.md` shortName or `C:\Code\<folder>`)
- **Required Tools**: `powershell`, `git` (optional), `code` (optional, VS Code), `wt` (optional, Windows Terminal), `git-bash.exe` (optional, for `gb`)
- **Installed at**: `C:\Commands\`

### prof
- **Path**: `commands/prof/`
- **Description**: Launches or focuses the Prof desktop AI tutor app and opens its lessons, `INDEX.md`, `profs.json`, `settings.json`, daily logs, or repository, plus an interactive `prof options` menu and `prof build`.
- **Steps**: Single-step launcher + `options` menu (`launch`, `lessons`, `index`, `profs`, `settings`, `logs`, `code`, `build`, `help`)
- **Required Tools**: `powershell`, `code` (optional, VS Code), `wt` (optional, Windows Terminal), `npm` & `wails` (optional, for `prof build`)
- **Installed at**: `C:\Commands\`

## Shared Resources

### Scripts (`shared/scripts/`)
_None yet._

### Tools (`shared/tools/`)
_None yet._

### Functions (`shared/functions/`)
_None yet._

## External Tool Dependencies

All external tools required across all skills. Use this as a sanity check on a new machine.

| Tool | Required By | Install Command | Notes |
|---|---|---|---|
| `git` | skill-kit-manager, init-project, release, close-issue, post-pr, compass, repo-publish, agents-md-guardian | `winget install Git.Git` | Version control — used for local commits, tags, KB repo, and project init |
| `gh` | fetch-issue, init-issue, init-project, add-issue, release, close-issue, post-pr, repo-publish | `winget install GitHub.cli` | GitHub CLI — fetches/creates issues, repos, PRs, and releases |
| `curl` | fetch-issue, init-issue | _Built into Windows 10+_ | Downloads attachments and calls Conversations API |
| `powershell` | command-author, skill-kit-manager, prof, commands | _Built into Windows 10+_ | Runs command scripts, Skill-Kit audit, and read-only checks |
| `go` | app-architect (Wails blueprint) | `winget install GoLang.Go` | Go toolchain (`1.22+`) for Wails desktop apps |
| `node` / `npm` | app-architect (Wails blueprint), prof command (`build`) | `winget install OpenJS.NodeJS.LTS` | Frontend bundling (`npm.cmd run build` on Windows) |
| `wails` | app-architect (Wails blueprint), prof command (`build`) | `go install github.com/wailsapp/wails/v2/cmd/wails@latest` | Wails v2 CLI for desktop binaries |

## Setup

To deploy skills on a new machine:

### 1. Check tool dependencies
Review the table above and ensure all required tools are installed.

### 2. Install skills
```powershell
.\setup\install.ps1 -All
```
