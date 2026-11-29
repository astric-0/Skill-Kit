# `repo`

Quick launcher to open a project's local code repository or GitHub pages in VS Code (`vs`, default), Explorer (`ex`), PowerShell (`ps`), Git Bash (`gb`), or your browser (`gh`, `issues`, `pr`).

## Purpose

Gives you one-line `Win + R` and terminal access to any project repository using its short name (from `meta.md`) or its folder name under `C:\Code\`.

## Targets & Openers

### Project Resolution
1. Matches `shortName` or `name` in `C:\Notes\Projects\*\meta.md`.
2. Falls back to matching folder names directly under `C:\Code\<folder>\`.
3. For browser targets (`gh`, `issues`, `pr`), reads `**GitHub**` from `meta.md` first, falling back to `git remote get-url origin`.

### Openers (optional 2nd argument, default: `vs`)
- `vs` — Opens the repo folder in VS Code (`code`).
- `ex` — Opens the repo folder in Windows Explorer (`explorer.exe`).
- `ps` — Opens the repo folder in Windows Terminal (`wt -d`) or `powershell.exe`.
- `gb` — Opens the repo folder in Git Bash (`git-bash.exe --cd=...`).
- `gh` — Opens the GitHub repository page in your browser.
- `issues` — Opens the GitHub `/issues` page in your browser.
- `pr` — Opens the GitHub `/pulls` page in your browser.

## Launch Modes

- **Interactive (`repo`):** Lists all discovered repositories, lets you pick by number, short name, or folder name, and asks which opener to use (`vs` default).
- **Direct CLI (`repo <project> [<opener>]`):** Opens immediately.

## Usage Examples

```text
repo
repo ytd
repo ytd vs
repo ytd ex
repo ytd ps
repo ytd gb
repo ytd gh
repo ytd issues
repo ytd pr
```

## Dependencies & Side Effects

- **Required:** PowerShell
- **Optional:** `code` (`vs`), `wt` (`ps`), `git-bash.exe` (`gb`), `git` (remote fallback for `gh`/`issues`/`pr`)
- **Side effects:** Read-only launcher; does not create or modify files.
