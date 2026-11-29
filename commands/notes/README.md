# `notes`

Quick launcher to open issue notes, project notes, or monthly issue logs in VS Code (`vs`, default), Windows Explorer (`ex`), or PowerShell (`ps`).

## Purpose

Eliminates manual folder navigation across `C:\Notes\Projects\` and `C:\Commands\init-issue\logs\` by providing short, memorable `Win + R` and terminal shortcuts.

## Targets & Openers

### Targets
- **Issue notes (`issues <SHORT>-<ID>` or shorthand `<SHORT>-<ID>`):** Opens `C:\Notes\Projects\<SHORT>\Issues\<SHORT>-<ID>\`.
- **Project notes (`notes <SHORT>`, `project <SHORT>`, or shorthand `<SHORT>`):** Opens `C:\Notes\Projects\<SHORT>\`.
- **Issue logs (`logs [<year>]`):** Opens `C:\Commands\init-issue\logs\<year>\` (or `C:\Commands\init-issue\logs\` if year is omitted).
- **Notes root (`root`):** Opens `C:\Notes\`.

### Openers (optional last argument, default: `vs`)
- `vs` — Opens the folder in VS Code (`code`).
- `ex` — Opens the folder in Windows Explorer (`explorer.exe`).
- `ps` — Opens the folder in Windows Terminal (`wt -d`), falling back to a new `powershell.exe` window.

## Launch Modes

- **Interactive (`notes`):** Displays a menu (`issues`, `project`, `logs`, `root`), prompts for target details, and lets you choose `vs` (default), `ex`, or `ps`.
- **Direct CLI:** Pass target and optional opener directly. Errors clearly if the target folder does not exist.

## Usage Examples

```text
notes
notes issues ytd-6
notes issues ytd-6 ex
notes ytd-6 ps
notes notes ytd
notes ytd ex
notes logs 2026
notes logs 2026 ps
```

## Dependencies & Side Effects

- **Required:** PowerShell
- **Optional:** `code` (for `vs`), `wt` (for `ps` via Windows Terminal)
- **Side effects:** Read-only launcher; does not create or modify files.
