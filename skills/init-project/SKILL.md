---
name: init-project
description: >-
  Scaffolds a new project following the workspace conventions: creates the code
  directory under C:\Code\<code-folder-name>\, creates local work\meta.md and
  work\Issues\ (excluded via .git/info/exclude), and optionally initializes git
  and a GitHub repo. Use when starting a brand new project.
---

# init-project

Initializes a new project in the Code workspace with a local, git-excluded
`work\` directory (`meta.md` + `Issues\`) for issue tracking.

## Prerequisites

- `git` (if initializing a local repository)
- `gh` CLI authenticated (if creating a GitHub repository)

## Procedure

### 1. Gather Project Details

Collect (or confirm) with the user before creating anything:
- **Project Name**: Human-readable name (e.g., `YT Downloader`)
- **Short Name**: 3–4 letter uppercase code (e.g., `YTD`) — used for `<SHORT>-<IssueID>` folders and session naming
- **Code Folder Name**: Directory name under `C:\Code\` (e.g., `yt-downloader`)
- **Description**: One-line summary
- **Tech Stack**: Languages/frameworks (or `TBD`)
- **GitHub Repo**: Whether to create a new public/private repo via `gh`, link an existing one, or skip for now

Verify the short name isn't already used in any `C:\Code\*\work\meta.md`.

### 2. Create Workspace Folders

Create:
- `C:\Code\<code-folder-name>\`
- `C:\Code\<code-folder-name>\work\Issues\`

### 3. Create `work\meta.md`

Write `C:\Code\<code-folder-name>\work\meta.md`:

```markdown
---
name: <Project Name>
shortName: <SHORT>
description: <One-line description>
status: active
created: <YYYY-MM-DD>
---
# <Project Name>

## Paths
- **Code**: `C:\Code\<code-folder-name>\`
- **GitHub**: <repo URL or "_not yet created_">

## Tech Stack
- <technologies or "_To be decided_">

## Notes
<any initial context>
```

### 4. Initialize Git / GitHub (if requested)

- If creating a **public** GitHub repo:
  - Check `git config user.email` — if personal and unwanted publicly, set local repo `user.email` to the account's `<id>+<login>@users.noreply.github.com` before the first commit.
  - Seed `.gitignore`, `README.md`, and `AGENTS.md` (with build/test commands) before the initial push.
- If creating a GitHub repo:
  ```powershell
  gh repo create <repo-name> --<public|private> --description "<description>" --clone=false
  ```
- Initialize local git in `C:\Code\<code-folder-name>\` if requested (`git init -b main` and add remote).
- Add `/work/` (anchored to repo root so nested folders named `work` stay trackable) to `.git/info/exclude` (never commit `work/` to the repo's `.gitignore`):
  ```powershell
  Add-Content -Path "C:\Code\<code-folder-name>\.git\info\exclude" -Value "`n# Local issue/work tracking`n/work/"
  ```

### 5. Report

Summarize the created paths, `work\meta.md` location, `.git/info/exclude` entry, and GitHub repo URL (if created).
