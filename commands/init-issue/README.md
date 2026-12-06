# `init-issue`

Initializes a working environment for a project issue from `Win + R` or any terminal, automating browser lookup, local notes setup, Git branching, and monthly issue logging.

## Purpose

Starting work on an issue typically involves several repetitive setup tasks across the browser, notes folder, editor, and Git repository. `init-issue` bundles these into a single repeatable command that can run all at once, selectively by step, or interactively with `[Y/n]` confirmation.

## Steps

| # | Name | Description |
|---|---|---|
| 1 | `edge` | Opens `<GitHubUrl>/issues/<ID>` in Microsoft Edge (falls back to default browser if `msedge` isn't found). |
| 2 | `folder` | Creates `C:\Notes\Projects\<SHORT>\Issues\<SHORT>-<ID>\` and seeds `issue.md` with project metadata if missing. |
| 3 | `notes` | Opens the issue notes folder in VS Code (falls back to Explorer if `code` is missing). |
| 4 | `git` | Checks `git status --porcelain` in the project's code repo (`meta.md`). Warns and skips if the working tree is dirty; otherwise checks out `<SHORT>-<ID>` (or legacy `issue-<ID>` if present) or creates `<SHORT>-<ID>`. |
| 5 | `log` | Appends a row to `C:\Commands\init-issue\logs\<year>\<MM - MMMM>.md` (`Project \| Start Date \| Issue ID \| Issue Title \| End Date \| Status`). Fetches the title via `gh` when available and skips with a warning if `<SHORT>-<ID>` is already logged in that file. |

## Inputs & Launch Modes

- **Interactive menu (`init-issue`):** Displays all 5 steps and accepts:
  - CSV numbers (`1,2,3`) or names (`edge,folder,notes`) → prompts once for `Project-Issue` (e.g. `YTD-6`), then runs selected steps without per-step prompts.
  - `all` → prompts once for `Project-Issue`, then runs all 5 steps directly.
  - **Empty (`Enter`)** → prompts once for `Project-Issue`, then asks `[Y/n]` before each step (`Enter`/`y` runs, `n` skips).
- **Direct CLI (`init-issue <steps> [<issue>]` or `init-issue <issue> [<steps>]`):**
  - Supports flexible argument order when `<issue>` matches `<SHORT>-<ID>`.
  - Passing only `<issue>` (e.g. `init-issue ytd-6`) opens the step menu with the issue pre-filled.
- **Window behavior:** Pauses (`Press Enter to close`) when launched interactively or if an error occurs.

## Usage Examples

```text
init-issue
init-issue 1,2,3
init-issue edge,folder,notes
init-issue ytd-6 1,2
init-issue ytd-6 folder,edge
init-issue all YTD-6
```

## Dependencies & Side Effects

- **Required:** PowerShell, `C:\Notes\Projects\<project>\meta.md`
- **Optional:** `git` (branching), `gh` (issue title lookup), `code` (VS Code), `msedge` (Edge)
- **Touches:**
  - `C:\Notes\Projects\<SHORT>\Issues\<SHORT>-<ID>\issue.md`
  - `C:\Commands\init-issue\logs\<year>\<MM - MMMM>.md`
  - Git branch `<SHORT>-<ID>` in the project's code repo
