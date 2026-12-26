---
name: close-issue
description: >-
  Closes or wraps up a project issue session: verifies the local issue branch,
  checks repository standards and PR templates, generates pr-description.md in
  the issue folder, and updates the issue.md session log. Supports an `auto`
  parameter (`close-issue auto`) to orchestrate PR creation (`post-pr`),
  confirmed squash-merge, `close-issue 1,2,4 <SHORT>-<ID>`, and optional
  release (`release`). Use when the user asks to close an issue, run
  `close-issue auto`, wrap up an issue session, or prepare a PR description.
---

# close-issue

Wraps up work on a project issue by verifying the local issue branch, inspecting repository conventions and PR templates, generating `pr-description.md` in the issue folder, and updating `issue.md`.

## Modes

- **Standard (`close-issue`):** Generates `pr-description.md`, updates `issue.md`, promotes `compass` KB items, and stops for manual review (does **not** push, open/merge a PR, or release).
- **Auto (`close-issue auto`):** Runs the standard wrap-up, checks PR suitability, invokes `post-pr`, asks before squash-merging via `gh`, runs `close-issue 1,2,4 <SHORT>-<ID> -Status fixed -NonInteractive`, checks existing releases, and asks whether to invoke `release`.

## Standard Procedure

### 1. Resolve Issue & Repository Context

Determine the project short name (`<SHORT>`) and issue ID (`<ID>`) from user input or the current issue workspace path (e.g., `C:\Code\<repo>\work\Issues\<SHORT>-<ID>\`).

Read the project's `<repo>\work\meta.md` (scanning `C:\Code\*\work\meta.md` if needed) to get:
- Local code repository path
- GitHub repository (`owner/repo`)
- Project short name

### 2. Check Local Issue Branch & Git State

In the local code repository:
1. Check whether a local branch exists for the issue (e.g., `<SHORT>-<ID>`, legacy `issue-<ID>`, or the currently checked-out branch):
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
2. **If standard mode:** Report to the user:
   - Local issue branch status (branch name, uncommitted changes, unpushed commits)
   - Repo standards / PR template detected
   - Path to `pr-description.md`
   - Do **not** automatically commit, push, or open a PR unless the user explicitly asks.
3. **If `auto` mode (`close-issue auto`):** Continue to the Auto Pipeline below.

## Auto Pipeline (`close-issue auto`)

### A1. PR Suitability Gate

Before pushing or creating a PR, verify in the local code repository:
1. **Clean & on an issue branch:** Current branch is **not** `main`/`master`, and `git status --short` has no unintended uncommitted/untracked files or leaked secrets/local paths. If dirty, stop and ask how to proceed.
2. **Meaningful diff:** `git log main..HEAD --oneline` is non-empty and matches the issue scope.
3. **Checks pass:** Run the repo's standard build/test command (e.g., `go test ./...`, `npm run build`, `pytest`) if present and confirm it passes.

### A2. Push & Create PR (`post-pr`)

Invoke the `post-pr` skill to push the issue branch, validate against the remote PR template, attach test evidence from `testing/self-testing.md`, and create the PR via `gh pr create` (using `--draft` if local screenshots need manual upload).

### A3. Merge Confirmation Gate (Required)

Present the PR URL, title, check/CI status, and target base branch (`main`), then **ask the user for explicit confirmation** before merging.

Once confirmed, squash-merge on remote without deleting the branch:
```sh
gh pr merge <pr-number> --repo <owner/repo> --squash
```
*(If the PR was created as `--draft` for image drag-and-drop, wait until the user marks it ready or confirms before merging.)*

### A4. Close Issue Tracking (`close-issue` CLI)

Run the PowerShell `close-issue` command non-interactively to update the monthly log (`1`), append the close log to `issue.md` (`2`), and close the GitHub issue (`4`):
```powershell
close-issue 1,2,4 <SHORT>-<ID> -Status fixed -NonInteractive
```

### A5. Sync `main` & Check Releases (`release`)

1. Switch the local repo to `main` (or `master`) and pull the merged commit:
   ```sh
   git checkout main
   git pull origin main
   ```
2. Check whether releases already exist and what changed since the last tag:
   ```powershell
   git fetch --tags
   git tag --sort=-v:refname | Select-Object -First 5
   gh release list --repo <owner/repo> --limit 5
   ```
3. **Always ask the user** whether to cut a release now (showing the latest tag/release if one exists, or noting that none exist yet, plus commits since the last tag) or skip releasing for this PR.
   - If the user says yes, **invoke the `release` skill** to handle all release preparation (pre-flight checks, CI/local build detection, version bump, release notes, confirmation gate, tagging, and GitHub Release creation).

### A6. Final `issue.md` Session Summary

Update the `## Sessions` row in `<issue-folder>/issue.md` so it includes the merged PR number/link and (if created) the published release tag.
