---
name: release
description: >-
  Prepares and creates software releases across any repository without
  hardcoding language or build tooling. Use when the user asks to cut a
  release, tag a version, build release artifacts, or publish a GitHub Release.
---

# Release

Repo-independent release workflow: auto-detects project tooling and CI release workflows, drafts version bumps and notes, confirms the plan, then tags and creates a draft GitHub Release.

## 1. Pre-Flight Checks

1. Verify `git` and `gh` (`gh auth status`) are installed and authenticated.
2. Check git state:
   - If the folder is **not yet a git repository** (initial release, e.g. `v0.1.0`), scan for leaked emails/local paths in manifests (`wails.json`, `go.mod`, `package.json`) and verify git `user.email` (prefer GitHub noreply for public repos) before initializing/pushing.
   - Otherwise, working tree must be clean (`git status --porcelain`). If dirty, stop and ask how to proceed.
   - Fetch remote (`git fetch --tags`) and verify the current branch is up to date with its upstream.
3. Run the repo's test suite if a standard test command is detected (e.g., `go test ./...`, `npm test`, `pytest`, `cargo test`), or ask if tests should be skipped.

## 2. Detect Repo Release Profile

Check for an optional `.release.json` in the repo root (supports `mode`, `buildCommand`, `artifacts`, `tagPrefix`, `draft`). When absent, auto-detect:

1. **Tag convention:** Run `git tag --sort=-v:refname` to detect prefix (`v0.1.0` vs `0.1.0`; default to `v` prefix if no tags exist).
2. **Release mode:**
   - **CI-managed:** Check `.github/workflows/` for a workflow triggered on version tags (e.g., `tags: ['v*']`). If found, default to tagging and pushing so CI builds and uploads artifacts.
   - **Local build + upload:** Otherwise, detect build tooling from repo root:
     - `wails.json` → `npm.cmd run build` (in `frontend/`) then `wails build -s` (artifacts under `build/bin/`)
     - `go.mod` → `go build`
     - `package.json` → `pnpm build` / `npm run build`
     - `pyproject.toml` → `python -m build` (artifacts under `dist/`)
     - `Cargo.toml` → `cargo build --release`
     - `Makefile` / `Taskfile.yml` → check for a `release` or `build` target
   - If multiple or unclear, ask the user for the build command and artifact path(s).

## 3. Version Bump, Notes & Docs

1. Collect commits since the latest tag (`git log <last-tag>..HEAD --oneline`, or all commits for an initial release).
2. Propose a semver bump (`patch`, `minor`, `major`) based on commit scope (`feat`, `fix`, breaking changes).
3. Draft concise GitHub Release notes grouped by change type (Features, Fixes, Maintenance).
4. **Repo docs:** Update `CHANGELOG.md` or `README.md` **only** if the file already contains a version/release section. Otherwise, leave repo docs untouched.

## 4. Confirmation Gate (Required)

Present the release plan before making any changes:
- **Repository & branch**
- **Mode:** `CI-managed` or `Local build + upload`
- **Version & tag:** e.g., `v0.1.0` → `v0.2.0`
- **Build command & artifacts** (if local)
- **Doc updates** (if any) and **drafted release notes**

Wait for explicit user confirmation before proceeding.

## 5. Execute Release

1. If `CHANGELOG.md` or `README.md` was updated, commit (`chore(release): prepare <tag>`) and push to the release branch.
2. **If local build mode:**
   - Run the confirmed build command and verify all expected artifact files exist.
3. **Tag & push:**
   - Create an annotated tag: `git tag -a <tag> -m "Release <tag>"`
   - Push the tag: `git push origin <tag>`
4. **Create release:**
   - **CI-managed:** Report the triggered workflow (`gh run list --limit 1`) and stop.
   - **Local build mode:** Create a **draft** GitHub Release by default (unless the user requested immediate publish):
     ```text
     gh release create <tag> <artifact-paths...> --draft --title "<tag>" --notes-file <notes-file>
     ```

## 6. Verification

1. Confirm the tag exists on remote (`git ls-remote --tags origin <tag>`).
2. Confirm the release exists (`gh release view <tag>`) and return the release URL to the user for final review and publishing.
