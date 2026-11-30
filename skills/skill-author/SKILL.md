---
name: skill-author
description: >-
  Authors or updates reusable Agent Skills from scratch, from the current
  conversation's solved steps, or retrospectively from a past conversation or
  issue session. Checks overlap with existing skills, writes a clean SKILL.md
  in the resolved skills directory, verifies frontmatter, and hands off to
  skill-kit-manager. Use when the user asks to create a skill, update a skill, turn a fix/workflow into a skill, extract a reusable skill from a previous chat or issue, or when a verified multi-step workflow/fix clearly passes all 3 harvest gates mid-session.
---

# skill-author

Turn what worked into a reusable Agent Skill (`SKILL.md` standard) — in the right place, with the right shape, without bloat or overlap.

## Passive-Active Watcher (Cross-Session & Mid-Session)

Actively notice repeatable workflows or skill gaps while working, **without turning noisy**:

1. **Silent Until Signal:** Never interrupt mid-debugging. Only surface a 1–2 line `skill-author:` nudge *after* a non-trivial fix or workflow is verified complete — at most **1 nudge per turn**.
2. **Skill vs. KB (`compass`) Boundary:** Single facts/gotchas (e.g., one CLI flag quirk) go to `compass` (`_inbox`), **not** a new skill. Nudge with `skill-author` only for repeatable multi-step workflows or clear gaps in an existing skill (all 3 harvest gates must pass).
3. **Cross-Session Evidence:** Before suggesting a new skill or update, check existing footprints (`C:\Notes\kb\`, recent `C:\Notes\Projects\*\Issues\*\issue.md` logs, or active CLI session history if available) so suggestions cite real recurrence rather than guessing.

## Modes

### Mode 1: From Current Conversation (Harvest)
1. Scan the session for repeatable techniques and keep only candidates passing **all three gates**:
   - **Repeats:** Will this kind of task happen again (monthly or more)?
   - **Portable:** Does it work regardless of repo/ticket/tenant? (Strip IDs, names, paths.)
   - **Non-obvious:** Did it take correction, a mistake, or a hard-won gotcha to get right?
2. Prefer capturing **the user's corrections and standing rules** from the session — those are the most valuable and most easily lost.
3. Present candidates as a table (`name · when to use · why it's worth a skill`) and let the user pick which ones to create. Separate trial-and-error noise from the final working solution.

### Mode 2: From a Past Conversation or Issue
1. Locate the target conversation using the current tool's capabilities:
   - Check if the active CLI/agent exposes a conversation history tool or local session logs (e.g., Antigravity's `conversations` skill + `transcript.jsonl`, or the active tool's own session storage).
   - Optionally check `issue.md` under `C:\Notes\Projects\<SHORT>\Issues\` for session logs.
   - If past transcripts aren't accessible in the current tool, tell the user and ask them to paste or point to the relevant context.
2. Extract the working procedure, ignoring failed attempts, and generalize it.

### Mode 3: From Scratch
1. Clarify the trigger, inputs, steps, and expected output with the user.
2. Structure it into a repeatable runbook.

## Authoring Standards

1. **Resolve Target Skill Directory Dynamically:**
   - Do **not** hardcode a single tool's path. Check the current agent/CLI setup, docs, or existing skill folders to determine where skills are loaded from (e.g., `~/.gemini/config/skills/`, `~/.copilot/skills/`, `~/.claude/skills/`, `.github/skills/`, or project-local skill dirs).
   - If multiple or unclear, ask the user where to install the skill.
2. **Directory Layout** under `<skills-dir>/<skill-name>/`:
   ```text
   <skill-name>/
   ├── SKILL.md       # Required: YAML frontmatter + concise instructions (under ~200 lines)
   ├── scripts/       # Optional: complex or multi-line commands/scripts
   ├── resources/     # Optional: templates or configs
   └── examples/      # Optional: usage examples
   ```
3. **Frontmatter:**
   - `name`: lowercase-kebab (`<skill-name>`), matching the folder name.
   - `description`: third-person, stating **what** it does, **when** to trigger it (including real user phrases), and when **not** to use it if ambiguous.
4. **Standard `SKILL.md` Shape:**
   - `# <skill-name>` + one-line outcome
   - `## Inputs`
   - `## Step 1..N` (imperative, numbered, with copy-pasteable commands)
   - `## Report` (lead with the answer; tables over prose; `✅` verified / `⚠️` inferred / `❓` unverified certainty)
   - `## Rules` (safety + standing user rules)
5. **Keep `SKILL.md` Lean & Shell-Accurate:**
   - Keep `SKILL.md` under **~200 lines**; put bulky reference material or scripts in subfolders and link relatively.
   - Commands must fit the user's shell (on Windows PowerShell: no `&&`, use here-strings, `git --no-pager`).
   - Bake in standing safety rules: never run destructive/delete commands (give them to the user), read-only by default, don't make product decisions silently, don't edit while the user is only discussing.
6. **Tool- & Model-Agnostic Output (MANDATORY):**
   - Skills you author must work across AI CLIs and models (Antigravity, Copilot CLI, Claude Code, etc.), never tied to the tool that created them.
   - Avoid hardcoding agent-specific paths, env vars, or APIs (e.g., `~/.gemini/`, `ANTIGRAVITY_*`, `~/.copilot/`). If an optional step relies on a host-specific capability (like renaming a session or reading past transcripts), instruct the agent to check the active setup's docs/capabilities and report to the user if unsupported.
7. **Portability:**
   - Avoid personal usernames, credentials, server details, or customer/single-project hardcoding (use `$HOME`, `~`, or generic placeholders like `<server>`, `<TICKET>`).

## Procedure

1. **Check Overlap (Before Writing):**
   Scan existing `SKILL.md` files in `<skills-dir>` (e.g., in PowerShell):
   ```powershell
   Get-ChildItem "<skills-dir>" -Recurse -Filter SKILL.md | ForEach-Object { "{0}: {1}" -f $_.Directory.Name, ((Get-Content $_.FullName -TotalCount 3)[2]) }
   ```
   - If an existing skill covers **≥ 70%**, **extend it** instead of creating a duplicate.
   - If trigger phrases collide, narrow them in one of the descriptions.
   - Cross-reference related skills by name rather than duplicating content.
2. **Draft & Preview:** Present the proposed `<skill-name>`, directory layout, `SKILL.md` contents, any overlap resolution, and scripts to the user for quick review.
3. **Write Files:** Once confirmed (or if the user asked to create directly), create the folder and write the files to `<skills-dir>/<skill-name>/`. When updating an existing skill, show what changes first.
4. **Verify:**
   Confirm `folder name == name:`, line 1 is `---`, and `description:` is present:
   ```powershell
   Get-ChildItem "<skills-dir>" -Recurse -Filter SKILL.md | ForEach-Object { "{0,-22} {1}" -f $_.Directory.Name, (Get-Content $_.FullName -TotalCount 2)[1] }
   ```
5. **Handoff to `skill-kit-manager`:** Trigger `skill-kit-manager` to run the Pre-Archive Audit and ask the user if they want to archive and commit the new or updated skill to `Skill-Kit`.

## Rules

- Never delete or overwrite an existing skill without asking; when updating, show what changes.
- Never include secrets, server credentials, or customer data in a skill.
- Quality over quantity: one sharp skill beats three vague ones.
