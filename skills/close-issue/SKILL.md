---
name: close-issue
description: >-
  Closes or wraps up a project issue session: verifies the local issue branch,
  checks repository standards and PR templates, generates pr-description.md in
  the issue folder, and updates the issue.md session log. Use when the user asks
  to close an issue, wrap up an issue session, or prepare a PR description.
---

# close-issue

Wraps up work on a project issue by verifying the local issue branch, inspecting repository conventions and PR templates, generating `pr-description.md` in the issue folder, and updating `issue.md`.

## Procedure

### 1. Resolve Issue & Repository Context

Determine the project short name (`<SHORT>`) and issue ID (`<ID>`) from user input or the current issue workspace path (e.g., `Projects/<SHORT>/Issues/<SHORT>-<ID>/`).

Read the project's `meta.md` to get:
- Local code repository path
- GitHub repository (`owner/repo`)
- Project short name

### 2. Check Local Issue Branch & Git State

In the local code repository:
1. Check whether a local branch exists for the issue (e.g., `issue-<ID>`, `<SHORT>-<ID>`, or the currently checked-out branch):
   ```sh
   git branch --list "*<ID>*"
   ```
2. Check working tree status and commits since the base branch (e.g., `main`):
   ```sh
   git status --short
   git log main..HEAD --oneline
   ```
3. If no local issue branch exists, report that to the user and ask whether to continue from the current branch or create an issue branch before proceeding.

### 3. Inspect Repo Standards & PR Template

Check the code repository for:
- **PR templates:** `.github/pull_request_template.md`, `.github/PULL_REQUEST_TEMPLATE.md`, `docs/pull_request_template.md`, or files under `.github/PULL_REQUEST_TEMPLATE/`.
- **Repo standards:** `CONTRIBUTING.md`, `README.md` (contributor/PR sections), and recent commit messages (`git log -n 10 --oneline`) for title, commit, and testing conventions.

### 4. Generate `pr-description.md`

Create `<issue-folder>/pr-description.md` using the repo's PR template (if found) or a default structure (`Purpose`, `Changes Made`, `Testing & Verification`):
- Include a **Suggested PR Title** at the top matching the repo's title convention (or `<type>: <SHORT>-<ID> - <Issue Title>` if no convention is defined).
- Fill in the **Purpose** (referencing `Closes #<ID>`), **Changes Made** (grounded in the actual branch commits/diff), and **Testing & Verification** (only listing checks actually run).

### 5. Update `issue.md` Session Log

If `<issue-folder>/issue.md` contains a `## Sessions` table with an `_In progress_` entry for the current session, replace `_In progress_` with a concise one-line summary of what was accomplished.

### 6. Promote KB Candidates (`compass`, if any)

If `C:\Notes\kb\<SHORT>\_inbox\<SHORT>-<ID>.md` or `C:\Notes\kb\global\_inbox\<SHORT>-<ID>.md` exists with `pending` items, invoke the `compass` skill's **promote** mode to review and promote approved findings.

### 7. Verification & Handoff

1. Verify `<issue-folder>/pr-description.md` exists and is non-empty.
2. Report to the user:
   - Local issue branch status (branch name, uncommitted changes, unpushed commits)
   - Repo standards / PR template detected
   - Path to `pr-description.md`
   - Do **not** automatically commit, push, or open a PR unless the user explicitly asks.
