---
name: fetch-issue
description: >-
  Fetches a GitHub issue's details (title, body, labels, comments, attachments)
  and writes or updates a local issue.md file with all content and downloaded
  attachments. Use this skill when the user asks to fetch, refresh, or sync a
  GitHub issue locally, or when init-issue triggers it during session setup.
---

# fetch-issue

Fetches a GitHub issue from a project's GitHub repo and creates/updates a local
`issue.md` with all content, plus downloads all attachments.

## Prerequisites

- `gh` CLI authenticated
- Project must have a `meta.md` in `C:\Code\<repo>\work\` (excluded via `.git/info/exclude`) with the GitHub repo URL (or a git `origin` remote)

## Procedure

### 1. Resolve the project and issue

Determine the project and issue number from one of these sources (in priority order):
1. **Explicit arguments** — user says "fetch issue 3 for YTD"
2. **Current folder context** — if inside `C:\Code\<repo>\work\Issues\<SHORT>-<ID>\` (or `NNN-*`), parse the short name and issue number
3. **Ask the user** — if neither is available

Read the project's `C:\Code\<repo>\work\meta.md` (or run `git remote get-url origin`) to get the GitHub repo URL. Extract the owner/repo
(e.g., `<owner>/<repo>`).

### 2. Fetch the issue from GitHub

```powershell
gh issue view <number> --repo <owner/repo> --json number,title,body,state,labels,assignees,comments,createdAt,updatedAt
```

If the issue does NOT exist on GitHub:
- Check if a local `NNN-title.md` file exists in the Issues folder
- If yes, use that as the source
- If no, create a blank scaffold `issue.md` with just the issue number and a TODO body
- Inform the user that this issue is local-only

### 3. Ensure the issue folder exists

The issue folder path is: `C:\Code\<repo>\work\Issues\<SHORT>-<ID>\` (legacy `NNN-<slugified-title>\` folders are also accepted if present).

- `NNN` = zero-padded issue number (e.g., `001`, `012`)
- Slugified title = lowercase, spaces to hyphens, remove special chars, max 50 chars

If the folder already exists (user may have created it for exploration), use it as-is.
Create it only if it doesn't exist.

Also create the `attachments\` subfolder.

### 4. Download attachments

Parse the issue body AND all comments for attachment URLs. GitHub attachments match these patterns:
- `https://github.com/<owner>/<repo>/assets/...`
- `https://github.com/user-attachments/assets/...`
- `https://private-user-images.githubusercontent.com/...`

For each attachment:
1. Determine the filename from the URL (last path segment, or Content-Disposition header)
2. Download to `<issue-folder>\attachments\<filename>`
3. Use `curl` or `Invoke-WebRequest` for downloading

### 5. Write issue.md

Create or overwrite `<issue-folder>\issue.md` with this structure:

```markdown
---
number: <issue number>
title: "<title>"
state: <open|closed>
labels: [<label1>, <label2>]
assignees: [<user1>]
created: <ISO date>
updated: <ISO date>
source: github | local
---
# #<number> — <title>

<issue body with rewritten attachment URLs>

## Labels
<comma-separated labels or "None">

## Comments

### @<author> — <date>
<comment body with rewritten attachment URLs>

---

### @<author2> — <date>
<comment body>

## Sessions
| # | Date | Summary |
|---|---|---|
```

### 6. Rewrite attachment references

In the issue body and comments, replace all GitHub attachment URLs with relative local paths:
- **Images**: `![alt](attachments/<filename>)` — renders inline
- **Other files**: `📎 [<filename>](attachments/<filename>)` — clickable link
- **Videos**: `🎥 [<filename>](attachments/<filename>)` — linked

### 7. Report

Tell the user what was fetched:
- Issue title and state
- Number of comments synced
- Number of attachments downloaded
- Path to `issue.md`
