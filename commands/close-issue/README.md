# `close-issue`

Wraps up or pauses work on a project issue from `Win + R` or any terminal — updating the monthly issue log, appending a close note to local `issue.md`, switching Git back to `main`/`master`, and optionally closing the issue on GitHub.

## Purpose

Complements `init-issue` by keeping your monthly work log, local issue notes, Git branch state, and GitHub issue status in sync when finishing or pausing an issue.

## Steps

| # | Name | Description |
|---|---|---|
| 1 | `log` | Searches `C:\Commands\init-issue\logs\` (newest first) for `<SHORT>-<ID>`, updates `Status` (`fixed`, `non-issue`, `paused`, or any custom status such as `done`), and sets `End Date` to `YYYY-MM-DD` (or keeps `-` when `paused`). |
| 2 | `notes` | Appends a `## Close Log (<date>)` entry with status and optional closing note to `C:\Notes\Projects\<SHORT>\Issues\<SHORT>-<ID>\issue.md`. |
| 3 | `git` | Checks `git status --porcelain` in the project's code repo; warns and skips if dirty, otherwise checks out `main` (or `master`). |
| 4 | `github` | Leaves the GitHub issue open if `paused`. For `fixed` or any custom completion status (e.g., `done`), checks `gh pr list` for an open unmerged PR on `<SHORT>-<ID>` (or legacy `issue-<ID>`) and warns/skips if one is still open. Otherwise closes the issue via `gh issue close` (`not planned` for `non-issue`, `completed` for all other non-paused statuses, adding the closing note as a comment if provided). |

## Inputs & Launch Modes

- **Upfront inputs:** Issue reference (`<SHORT>-<ID>`), close status (`[1] fixed` default, `[2] non-issue`, `[3] paused`, or any custom status string such as `done`), and an optional one-line closing note (`Enter` to skip).
- **Interactive menu (`close-issue`):** Accepts CSV numbers (`1,2,3`), names (`log,notes`), `all`, or **empty (`Enter`)** for `[Y/n]` step-by-step confirmation.
- **Direct CLI (`close-issue <steps> [<issue>]` or `close-issue <issue> [<steps>]`):** Supports flexible argument order when `<issue>` matches `<SHORT>-<ID>`.
- **Non-interactive flags (`-Status`, `-Note`, `-NonInteractive`):** Bypasses `Read-Host` prompts (defaulting status to `fixed` and skipping the `Press Enter to close` pause on error/completion) for script/agent automation.
- **Window behavior:** Pauses (`Press Enter to close`) when launched interactively or if an error occurs (unless `-NonInteractive` is set).

## Usage Examples

```text
close-issue
close-issue 1,2,3
close-issue log,notes
close-issue ytd-6 1,2
close-issue all ytd-6
close-issue 1,2,4 ytd-6 -Status fixed -NonInteractive
```

## Dependencies & Side Effects

- **Required:** PowerShell, `C:\Notes\Projects\<project>\meta.md`
- **Optional:** `git` (branch switch), `gh` (PR merge check & closing GitHub issue)
- **Touches:**
  - `C:\Commands\init-issue\logs\<year>\<MM - MMMM>.md`
  - `C:\Notes\Projects\<SHORT>\Issues\<SHORT>-<ID>\issue.md`
  - Git checkout to `main`/`master`
  - GitHub issue state (when `github` step runs for `fixed`/`non-issue`)
