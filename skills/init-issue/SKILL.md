---
name: init-issue
description: >-
  Initializes a working session for a specific project issue. Detects the project
  and issue from context or user input, triggers fetch-issue to sync the latest
  data, counts previous sessions, renames the current conversation using the
  naming scheme (<SHORT>-<IssueID> - #<SessionCount>), and provides a summary
  to get started. Use when the user wants to start working on a project issue,
  or says something like "let's work on YTD-3".
---

# init-issue

Sets up a working session for a specific project issue. Orchestrates the full
initialization flow including data fetch, session naming, and context summary.

## Prerequisites

- `gh` CLI authenticated
- `fetch-issue` skill available
- Project must have a `meta.md` in `C:\Code\<repo>\work\` (excluded via `.git/info/exclude`)
- *(Optional)* Active CLI/agent supports programmatic session renaming (e.g., Antigravity Conversations API via `$env:ANTIGRAVITY_LS_ADDRESS`, or the current tool's rename mechanism)

## Procedure

### 1. Identify the project and issue

Parse from one of these sources (in priority order):
1. **User input** — e.g., "let's work on YTD-3" → project short name `YTD`, issue `3`
2. **Current folder context** — if workspace is inside `C:\Code\<repo>\work\Issues\<SHORT>-<ID>\` (or `NNN-*`), extract from path
3. **Ask the user** — if neither is clear

### 2. Load project metadata

Read `C:\Code\<repo>\work\meta.md` to get:
- Full project name
- GitHub repo URL (owner/repo)
- Local code path
- Short name (for session naming)

If the short name isn't matched yet, scan `C:\Code\*\work\meta.md` files to find the matching
short name (falling back to `git -C <repo> remote get-url origin` for GitHub repo URL).

### 3. Trigger fetch-issue

Activate the `fetch-issue` skill to:
- Fetch/refresh the issue from GitHub (or use local data if not on GitHub)
- Download attachments
- Create/update `issue.md`

This handles all states:
- Folder doesn't exist → creates it
- Folder exists but empty (user was exploring) → fills it
- Folder exists with issue.md → updates with latest from GitHub
- Issue not on GitHub → works with local info

### 4. Determine session count

Look at the `## Sessions` table in `issue.md`. Count existing session entries.
The new session number = count + 1.

If there's no Sessions section yet, this is session #1.

### 5. Rename the conversation

Check the current agent/CLI environment and docs to see if the session can be renamed programmatically:

- **If in Antigravity (`$env:ANTIGRAVITY_LS_ADDRESS` is set):**
  ```powershell
  curl -sS -X POST "http://$env:ANTIGRAVITY_LS_ADDRESS/product.v1.ConversationService/UpdateConversation" `
    -H "Content-Type: application/json" `
    -H "Connect-Protocol-Version: 1" `
    -H "x-antigravity-csrf-token: $env:ANTIGRAVITY_CSRF_TOKEN" `
    -d "{`"conversationId`": `"$env:ANTIGRAVITY_CONVERSATION_ID`", `"annotations`": {`"title`": `"<SHORT>-<IssueID> - #<SessionCount>`"}}"
  ```
- **If in another CLI/tool (e.g., Copilot CLI, Claude Code):** Use that tool's documented session-rename command/API if one exists.
- **If session renaming is NOT supported or fails:** Do **not** fail silently — explicitly report to the user that automatic session renaming isn't available in the current setup, share the target name (`<SHORT>-<IssueID> - #<SessionCount>`), and let the user decide how to handle it (e.g., rename manually or skip).

Session naming format: `<SHORT>-<IssueID> - #<SessionCount>`
Examples:
- `YTD-1 - #1` (first session on issue 1 of YT Downloader)
- `YTD-3 - #2` (second session on issue 3)
- `SKT-5 - #1` (first session on issue 5 of Skill-Kit)

### 6. Add session entry to issue.md

Append a new row to the `## Sessions` table in `issue.md`:

```markdown
| <N> | <today's date YYYY-MM-DD> | _In progress_ |
```

The summary will be updated when the session ends or at natural checkpoints.

### 7. Orient with KB (`compass`, if present)

If `C:\Notes\kb\global\` or `C:\Notes\kb\<SHORT>\` exists, run `compass` Mode 1 (`orient`): briefly scan `INDEX.md`, `gates.md`, and `traps.md` for matches relevant to the issue, and include any matching playbooks, gates, or traps (≤ 5 lines) in the session summary below.

### 8. Present the session summary

Display to the user:

```
📋 Session initialized: <SHORT>-<IssueID> - #<SessionCount>

**Issue:** #<number> — <title>
**State:** <open/closed>
**Labels:** <labels>

**Summary:**
<first ~200 chars of issue body>

**Previous sessions:**
<list from Sessions table, or "None — this is the first session">

**Working directory:** <code path from meta.md>
```

This gives the user full context to start working immediately.

## Closing / Wrapping Up a Session (`close-issue`)

When the user finishes working on an issue for the session (e.g., says "wrap up", "close session", "we're done for today", or "close-issue"):

1. **Update `issue.md` Session Log:**
   - Replace `_In progress_` in the current session's row in `## Sessions` with a concise 1-line summary of what was accomplished.
2. **Check Git Status:**
   - If the project has a code repo (from `meta.md`), check `git status` and report any uncommitted changes or unpushed commits (do not commit/push automatically unless asked).
3. **Summarize & Hand Off:**
   - Briefly list what was completed in this session and what remains for the next session (`#<N+1>`).

## Notes

- If the user says "refresh the issue" mid-session, trigger `fetch-issue` again
  but do NOT re-rename the session or add another session entry
- If the conversation already has a session name (e.g., re-running init-issue),
  detect that and ask if they want to continue the existing session or start a new one
- The session summary in issue.md should be updated at the end of meaningful work
  with a brief description of what was accomplished
