---
name: agents-md-guardian
description: >-
  Passive-active steward for a repository's AGENTS.md (or agent.md): watches
  changes, patterns, coding standards, architecture boundaries, UI styling/theme
  tokens, basic project info, and hard-won gotchas during a session; checks
  whether work aligns with existing AGENTS.md rules; flags drift, conflicts, or
  missing items; and asks the user before committing whether to update AGENTS.md.
  Use when editing a repo that has (or should have) AGENTS.md, right before
  committing or releasing, or when the user says "check agents.md", "audit
  agents.md", "sync agents.md", or "update agents.md". Do not use for authoring
  reusable SKILL.md packs (use skill-author) or cross-project investigation
  notes (use compass).
---

# agents-md-guardian

Keep a repository's `AGENTS.md` accurate, enforced, and drift-free through passive-active observation in chat and a lightweight pre-commit check — always asking before editing.

## Inputs

- Repository root (defaults to the current workspace).
- Instruction file: check `AGENTS.md` first, then `agent.md`, then `.github/copilot-instructions.md` or `CLAUDE.md` if present. If none exists, note it once and offer to scaffold `AGENTS.md` only when asked or before a commit.
- Recent context: current session changes, `git --no-pager status --short`, and `git --no-pager diff --stat` (plus full diff on changed files when auditing).

## Boundary vs. Related Skills

| Destination | What Belongs There |
|---|---|
| **`AGENTS.md` (`agents-md-guardian`)** | Repo-specific architecture, package/folder map, build/test/release commands, coding standards, boundaries/invariants, UI design tokens, theme rules, and project-specific gotchas. |
| **`skill-author`** | Portable, repeatable multi-step workflows (`SKILL.md`) reusable across multiple repos. |
| **`compass`** | Cross-project investigation playbooks and symptom → first-moves KB entries. |

## Passive-Active Watcher (In-Chat)

Stay quiet while the user is exploring, brainstorming, or mid-debugging. Speak up **only** on real signal — at most **1 concise nudge (1–3 lines) per turn**:

1. **Rule Alignment / Drift Check:** When a change violates, weakens, or contradicts an existing rule in `AGENTS.md` (e.g., wrong IPC/data boundary, hardcoded color instead of theme token, missing codegen step, wrong shell syntax), flag it immediately:
   - Quote the rule briefly and explain the mismatch.
   - Ask whether to fix the code to match `AGENTS.md` **or** update `AGENTS.md` to reflect an intentional decision.
2. **Missing Knowledge / New Pattern:** After a non-trivial fix, new package/folder, version bump, dependency/sidecar addition, new UI token/convention, or recurring user correction is **verified complete**, nudge once:
   - Name the exact fact, standard, or gotcha observed.
   - State which `AGENTS.md` section it belongs in.
   - End with a short yes/no prompt (e.g., *"Add this to `AGENTS.md`?"*).
3. **Never Edit Silently:** Do **not** modify `AGENTS.md` during a nudge. Wait for explicit confirmation.

## What to Check (Signal Checklist)

Scan session work and diffs against these categories:

- **Basic project info:** Version number (`AppVersion` / `package.json`), repo layout, new/removed packages, modules, sidecars, or entry points.
- **Commands & tooling:** Build, test, lint, codegen/binding, or release commands; shell quirks (e.g., Windows PowerShell `npm.cmd`, `;` instead of `&&`).
- **Architecture & boundaries:** Process/IPC/network boundaries, proxy rules, local-only vs synced paths, secret locations, updater-managed vs user-owned state.
- **Standards & invariants (Do's & Don'ts):** Safety rules, error handling, atomic writes, subprocess hygiene, DRY reuse rules, validation guards.
- **UI design language & styling:** Theme tokens/CSS variables, typography, scrollbar/chrome rules, layout density, accessibility/keyboard shortcuts, shared UI widgets.
- **Hard-won gotchas:** Root-cause bugs or library quirks likely to bite the next contributor or agent.

## Pre-Commit / Audit Workflow

Run this automatically when the user asks to **commit**, **push**, **release**, or **audit/check `AGENTS.md`**:

### Step 1: Locate & Read
Read the repo's `AGENTS.md` (or alternate instruction file) and inspect uncommitted changes:
```powershell
git --no-pager status --short; git --no-pager diff --stat
```

### Step 2: Compare Changes Against `AGENTS.md`
For each changed area, classify findings into:
- **Conflict / Violation:** Code diverges from an existing `AGENTS.md` rule.
- **Stale Info:** `AGENTS.md` names an outdated version, path, command, or architecture.
- **Missing Entry:** New standard, boundary, module, UI token, basic project info, or gotcha worth recording.

Ignore trivial one-line typos or transient debugging tweaks — keep `AGENTS.md` high-signal and scannable.

### Step 3: Present Report & Ask Before Committing
Lead with a crisp status line (`✅ Aligned` or `⚠️ Updates/checks suggested`), then a short table:

| Type | Section | Finding | Proposed Action |
|---|---|---|---|
| `✅` / `⚠️` / `❓` | `<section>` | Concrete evidence from diff/session | Fix code / Update rule / Add note |

Use certainty markers: `✅` directly verified in files/diff, `⚠️` inferred from pattern, `❓` needs user confirmation.

Then ask clearly **before running `git commit`**:
- *"Do you want me to apply these updates to `AGENTS.md` before committing (or skip and commit as-is)?"*

### Step 4: Apply Only Confirmed Edits
1. After the user approves specific items (or all), edit `AGENTS.md` cleanly in place—preserving existing tone, tables, and section numbering.
2. Never add secrets, tokens, personal absolute paths (unless intentional repo docs), or unverified guesses.
3. Re-read changed sections briefly to confirm accuracy before staging and committing.

## Rules

- **Read-only by default:** Never edit `AGENTS.md` without explicit user approval.
- **No deletions:** Never delete files, branches, or records; hand off any required deletion command to the user.
- **Low noise:** At most one passive-active nudge per turn; zero nudges during routine Q&A or mid-debugging.
- **Evidence over guesses:** Every finding must cite an observed file, diff, command output, or verified fix.
- **Tool-agnostic:** Works with any AI CLI/editor that reads `AGENTS.md` and has git/file access.
