# work

Opens a repository's local, git-excluded `work\` folder, an issue folder under `work\Issues\`, or issue logs in VS Code (`vs`), Explorer (`ex`), or PowerShell (`ps`).

## Purpose

Replaces the legacy `C:\Notes\Projects\` lookup for project issue tracking with the per-repo `C:\Code\<repo>\work\` convention (excluded via `.git/info/exclude`), while keeping `notes` reserved for `C:\Notes\`.

## Options & Openers

| Opener | Action |
|---|---|
| `vs` *(default)* | Open in VS Code (`code`) |
| `ex` | Open in File Explorer |
| `ps` | Open in Windows Terminal / PowerShell |

## Usage Examples

```powershell
work                  # Interactive menu
work ytd              # Open C:\Code\yt-downloader\work\ in VS Code
work ytd ex           # Open C:\Code\yt-downloader\work\ in Explorer
work ytd-6            # Open C:\Code\yt-downloader\work\Issues\YTD-6\ in VS Code
work issues ytd-6 ps  # Open issue folder in PowerShell
work logs 2026        # Open C:\Commands\init-issue\logs\2026\ in VS Code
```

## Dependencies & Side Effects

- **Required tools:** `code` (for `vs` opener), `wt` (optional for `ps` opener)
- **Side effects:** Read-only launcher; modifies no files. Scans `C:\Code\*\work\meta.md`.
