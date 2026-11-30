---
name: command-author
description: >-
  Authors reusable Windows terminal and Win+R commands in C:\Commands\ as
  .ps1 + .cmd pairs. Reads conversation context, suggests complementary
  features, asks clarifying questions instead of assuming, and structures
  commands using a multi-step menu/CLI pattern when appropriate.
---

# command-author

Creates or updates user-facing terminal and `Win + R` commands in `C:\Commands\`.

## Core Principles

1. **Read Context First:** Inspect the current conversation for context about the command being built (paths, tools, workflows, project conventions).
2. **Collaborate & Suggest:** Understand the goal, suggest complementary features that naturally go alongside it, and **ask simple clarifying questions** whenever requirements or inputs are ambiguous instead of guessing.
3. **Pattern Fit Check (Guide, Not Dogma):** Use the multi-step command contract below as the default structure, **not** a rigid rule. **Always actively evaluate** whether the command's requirements actually fit a multi-step workflow (vs. a single-step target/opener launcher like `notes`/`repo`, a one-shot utility, or another shape). If it does **not** fit—or forcing it into steps would hurt UX—**proactively object, explain your concern and tradeoff, and reason with the user** on a better design before writing code.
4. **Tool- & Model-Agnostic Output (MANDATORY):** Commands you create in `C:\Commands\` must be standalone Windows utilities (`.ps1` + `.cmd`) that are completely independent of whichever AI CLI, agent, or model authored them—never depend on AI-harness environment variables, internal APIs, or tool-specific paths.

## Packaging & Location

Commands live in `C:\Commands\` (which is on User `PATH`) as a **two-file pair** (plus optional shared `.psm1` modules and `-temp.ps1` rollback copies):
- `C:\Commands\<command-name>.ps1` — PowerShell logic (Windows PowerShell 5.1+ compatible).
- `C:\Commands\<command-name>.cmd` — Thin launcher shim ([resources/shim-template.cmd](resources/shim-template.cmd)) so `Win + R`, `cmd`, and PowerShell can invoke `<command-name>` directly with arguments:
  ```bat
  @echo off
  powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0<command-name>.ps1" %*
  ```
  *(Note: If a `.cmd` uses `pause`, it hides the PowerShell exit code unless you capture `set RC=%errorlevel%` before `pause` and finish with `exit /b %RC%`.)*
- `C:\Commands\*.psm1` — Shared modules when two commands touch the same data/rules (`Import-Module (Join-Path $PSScriptRoot "<module>.psm1") -Force`).
- `C:\Commands\<command-name>-temp.ps1` — Rollback copy of the previous version when updating an existing command (kept until the user retires it).

## House Contract (Multi-Step Commands)

For multi-step workflow commands (e.g., `init-issue`), structure the `.ps1` using [resources/command-template.ps1](resources/command-template.ps1):

| # | Rule | Detail |
|---|---|---|
| 1 | **Fixed-order blocks** | Define steps in an `[ordered]` `$Blocks` table with a one-line description. Selected steps always run in **fixed declared order**, regardless of the order the user typed them. |
| 2 | **Usage forms** | `<cmd> <ID>` (all blocks) · `<cmd> <ID> a b` or `a,b` (only those) · `<cmd> [<ID>] options` (menu) · `<cmd> ... dry` (preview) · `<cmd> help` · no args (help or interactive menu). |
| 3 | **Plain words** | Prefer plain words (`dry`, `options`, `help`) over `--flags` (optionally accept `--dry` as an alias). |
| 4 | **Strict parsing** | Split tokens on `[\s,]+`. Detect IDs by regex (in any position). Reject unknown words (listing valid ones), conflicting IDs, and `options` combined with block names. |
| 5 | **Options menu** | Numbered list accepting CSV (`3,5`, `1-3,5`, `first,second`). Blank or `Q` quits cleanly. Re-prompt on invalid entries instead of crashing. Ask for missing IDs after the menu. |
| 6 | **Gates** | In a full run, each gated block asks `(Y/n)`. Blocks named explicitly by the user skip their own gate. |
| 7 | **Local gatekeepers** | Safety checks (dirty git tree, existing branch/folder) live inside the block that needs them, not at the top of the script. |
| 8 | **Lazy & confirmed** | Resolve expensive or guessed values only when a block needs them, cache in `$ctx`, and show guesses for confirmation (`Enter = accept, or type another`). |
| 9 | **Idempotent writes** | Re-running a block must not duplicate data (e.g., log or markdown table rows). |
| 10 | **Never destructive** | Never delete, force-push, or `reset --hard`. Print destructive/cleanup commands for the user to run themselves. |
| 11 | **Readable run** | Print a banner, `[i/n] block - description` per step, colored status (`Green` ok, `DarkGray` skip, `Red` error), and pause only on interactive menus/errors so silent `Win + R` no-arg launches close cleanly while interactive output stays visible. |

## PowerShell 5.1 Gotchas

- **ASCII-only `.ps1` / `.psm1`:** Windows PowerShell 5.1 reads BOM-less UTF-8 files as ANSI, so `—` becomes `â€”` in generated files. Use `-` in scripts.
- **`@($null).Count` & nested arrays:** Use a bare `return` for "nothing", return flat arrays (`return $out`, never `return ,$out`) when callers wrap with `@(Func)`, and always wrap callers as `@(Func)`.
- **`-File` vs `-Command`:** `-Command` splits `a,b` into an array, while `-File` passes it raw. The `.cmd` shim uses `-File`, so always test with `-File`.
- **Match whole cells:** In markdown tables, split rows on `|` and compare cells (`-match $Id` false-matches `NOW-99` inside `NOW-9979`).
- **Preserve file encoding/newlines:** When editing existing files, preserve their BOM/encoding and newline style, and trim trailing blank lines before appending table rows.
- **Validate before casting:** Check `$LASTEXITCODE` after external commands (`git`, `gh`), and validate numeric input with `-match '^\d+$'` before `[int]` casts.

## Procedure

1. **Gather Context, Check Pattern Fit & Clarify:**
   - Review the chat and workspace context.
   - **Check pattern fit:** Decide if the multi-step contract fits cleanly; if not, raise your concern and propose an alternative shape first.
   - Propose the block table (`name · what · gate · writes`), usage forms, inputs, and edge cases.
   - Ask simple questions for any unclear details (run order, what `dry` covers, default `Y/n` answers).
2. **Draft & Confirm:** Present the design and confirm before writing or editing files.
3. **Rollback Copy (Existing Commands Only):**
   - Before replacing an existing command, rename it: `Rename-Item C:\Commands\<command-name>.ps1 <command-name>-temp.ps1`. Never delete or overwrite the old copy silently.
4. **Write Files:**
   - Create `C:\Commands\<command-name>.ps1` and `C:\Commands\<command-name>.cmd` using the templates in `resources/`.
   - Ensure `C:\Commands` exists and is in User `PATH`.
5. **Verify (End-to-End Sandbox Test — MANDATORY):**
   Never stop at a syntax check alone. For every command created or modified:
   - **Syntax check:** Run `[System.Management.Automation.Language.Parser]::ParseFile(...)` and confirm 0 parse errors.
   - **Isolated E2E test:** Create a temporary sandbox folder in `$env:TEMP\cmd-test-<name>` (replacing real `C:\Notes`, `C:\Code`, and log paths in the test copy, and using `dry` wherever browsers/GUIs/remotes would be invoked) and run via `powershell.exe -NoProfile -ExecutionPolicy Bypass -File ...`:
     1. No args / `help`
     2. Unknown word + conflicting IDs + `options` combined with block names (all rejected cleanly)
     3. `options` menu: numbers, ranges (`1-2`), block names, blank/`Q` quit, invalid re-prompt, missing ID prompt
     4. Direct CLI mode: individual blocks, flexible argument order, full run, re-run (idempotency), gate `n` skip
     5. Verify real `C:\Notes` / `C:\Code` files' `LastWriteTime` were untouched
   - **No-deletion cleanup:** Do **not** delete `$env:TEMP\cmd-test-<name>` yourself. Give the user `Remove-Item "$env:TEMP\cmd-test-<name>" -Recurse` (and rollback instructions if updating an existing command).
6. **Handoff to `skill-kit-manager`:** Trigger `skill-kit-manager` to run the Pre-Archive Audit, generate `commands/<command-name>/README.md`, and sync to `C:\Code\Skill-Kit\`.
