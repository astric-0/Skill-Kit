---
name: skill-author
description: >-
  Authors new Agent Skills from scratch, from the current conversation's solved
  steps, or retrospectively from a past conversation or issue session. Use when
  the user asks to create a skill, turn a fix/workflow into a skill, or extract
  a reusable skill from a previous chat or issue.
---

# skill-author

Creates clean, reusable Agent Skills (`SKILL.md` standard) — either from a new idea or by distilling a problem you already solved in this or a previous conversation.

## Modes

### Mode 1: From Current Conversation
1. Review the steps taken in the current chat.
2. Separate **trial-and-error / debugging noise** from the **final working solution**.
3. Generalize one-off values (specific repo names, file paths, IDs) into placeholders or parameters.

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
2. **Directory layout** under `<skills-dir>/<skill-name>/`:
   ```text
   <skill-name>/
   ├── SKILL.md       # Required: YAML frontmatter + concise instructions
   ├── scripts/       # Optional: complex or multi-line commands/scripts
   ├── resources/     # Optional: templates or configs
   └── examples/      # Optional: usage examples
   ```
2. **Frontmatter**:
   - `name`: lowercase, hyphenated (`<skill-name>`).
   - `description`: third-person, clearly stating **what** it does and **when** to trigger it (used for progressive disclosure).
3. **Keep `SKILL.md` lean**:
   - Avoid explaining general concepts the agent already knows.
   - Put bulky scripts in `scripts/` and reference them with relative links.
   - Include a **Verification** step so the agent can confirm success.
4. **Tool- & Model-Agnostic Output (MANDATORY):**
   - Skills you author must work across AI CLIs and models (Antigravity, Copilot CLI, Claude Code, etc.), never tied to the tool that created them.
   - Avoid hardcoding agent-specific paths, env vars, or APIs (e.g., `~/.gemini/`, `ANTIGRAVITY_*`, `~/.copilot/`). If an optional step relies on a host-specific capability (like renaming a session or reading past transcripts), instruct the agent to check the active setup's docs/capabilities and report to the user if unsupported.
5. **Portability**:
   - Avoid personal usernames, credentials, or single-project hardcoding (use `$HOME`, `~`, or placeholders).

## Procedure

1. **Draft & Preview:** Present the proposed `<skill-name>`, directory layout, `SKILL.md` contents, and any scripts to the user for quick review.
2. **Write Files:** Once confirmed (or if the user asked to create directly), write the files to `<skills-dir>/<skill-name>/`.
3. **Handoff to `skill-kit-manager`:** Trigger `skill-kit-manager` to run the Pre-Archive Audit and ask the user if they want to archive and commit the new skill to `Skill-Kit`.
