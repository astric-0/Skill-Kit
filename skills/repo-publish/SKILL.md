---
name: repo-publish
description: >-
  Prepares a local project repository for clean public GitHub publishing and
  cross-agent reuse: scans manifests and files for personal emails or local
  paths, switches git author identity to GitHub noreply if needed, scaffolds
  README.md, AGENTS.md, SPEC.md, .gitignore, and portable skills, then creates
  and pushes the GitHub repository via gh. Use when publishing a finished app
  to GitHub or making a repo agent-friendly.
---

# repo-publish

Prepare a local project so anyone — human or any AI coding CLI — can clone, understand, adapt, and run it safely without personal leaks.

## Inputs

- Local project folder (e.g., `C:\Code\<project>\`).
- Target GitHub owner/repo name and visibility (`public` or `private`).

## Step 1: Pre-Push Privacy & Leak Audit

Before `git init` or pushing commits:

1. **Scan source & manifests** for personal emails, usernames, local paths, or secrets (excluding `node_modules`, `dist`, `build/bin`, `.git`):
   - Check `wails.json` (`author.email`), `package.json`, `go.mod` (commented `// replace ... => <home>\...`), `.env`, and configs.
   - If `skill-kit-manager`'s `audit.ps1` is available, run it as an extra safety net.
2. **Check Git Commit Identity:**
   - Run `git config user.email` and `gh api user --jq '{login: .login, id: .id}'`.
   - For **public** repos where personal email shouldn't be exposed in commit headers, set the local repo email before committing:
     ```powershell
     git config user.name "<login>"
     git config user.email "<id>+<login>@users.noreply.github.com"
     ```
3. **Verify `.gitignore`:** Ensure build binaries (`build/bin/`, `*.exe`, `dist/`), dependencies (`node_modules/`), OS/IDE noise, and `.env*` are ignored *before* `git add`.

## Step 2: Cross-Agent Documentation & Prompt Blueprint

Ensure anyone (using Codex, Copilot CLI, Claude Code, Cursor, or Antigravity) can work with or recreate the project:

1. **`README.md`:** User-facing overview, complete feature list, quick start, build-from-source commands, architecture tree, and how to swap external adapters (e.g., swapping AI CLIs).
2. **`AGENTS.md`:** Agent-readable repo map, build/test invariants, protocol contracts, and setup steps for alternative AI CLIs.
3. **`SPEC.md`:** Prompt-grade specification (UI rows, state schemas, wire protocols, window/process behavior) detailed enough for an AI agent to regenerate or port the app from scratch.
4. **`.github/copilot-instructions.md`:** Short pointer to `AGENTS.md`, `SPEC.md`, and any bundled skills.
5. **`skills/<name>/` *(if app uses a skill/protocol)*:** Bundle portable, path-neutral copies of any companion skills so users can install them into any agent CLI.

## Step 3: Confirmation Gate (Required)

Confirm with the user before initializing/pushing:
- Repo name & visibility (`public` vs `private`), branch (`main`)
- Privacy findings stripped (e.g., manifest emails / local `go.mod` comments / `noreply` commit email)
- Files staged (`git status --short`)
- Whether to also hand off to **`release`** right after pushing

## Step 4: Initialize, Create, Push & Sync Notes

1. Initialize and commit locally:
   ```powershell
   git init -b main
   git add -A
   git status --short
   git commit -m "feat: initial <project> release"
   ```
2. Create repo and push via `gh`:
   ```powershell
   gh repo create <owner>/<repo> --<public|private> --description "<desc>" --source . --remote origin --push
   ```
3. If `work\meta.md` exists in the repo, update its `GitHub:` field with the new URL (keep `work/` in `.git/info/exclude`).
4. If creating a tagged binary release, hand off to the `release` skill.

## Rules

- Never push `node_modules/`, build outputs (`build/bin/`, `dist/`), or personal credentials.
- Never alter global git config when only a repo-local `user.email` override is needed.
- Always present staged paths and privacy edits before pushing a public repository.
