---
name: command-author
description: >-
  Authors reusable Windows terminal and Win+R commands in C:\Commands\ as
  .ps1 + .cmd pairs. Reads conversation context, suggests complementary
  features, asks clarifying questions instead of assuming, and structures
  commands using a multi-step menu/CLI pattern when appropriate.
---

# command-author

Creates user-facing terminal and `Win + R` commands in `C:\Commands\`.

## Core Principles

1. **Read Context First:** Inspect the current conversation for context about the command being built (paths, tools, workflows, project conventions).
2. **Collaborate & Suggest:** Understand the goal, suggest complementary features that naturally go alongside it, and **ask simple clarifying questions** whenever requirements or inputs are ambiguous instead of guessing.
3. **Pattern Fit Check (Guide, Not Dogma):** Use the multi-step command pattern below as the default structure, **not** a rigid rule. **Always actively evaluate** whether the command's requirements actually fit a multi-step workflow (vs. a single-step target/opener launcher like `notes`/`repo`, a one-shot utility, or another shape). If it does **not** fit—or forcing it into steps would hurt UX—**proactively object, explain your concern and tradeoff, and reason with the user** on a better design before writing code.
4. **Tool- & Model-Agnostic Output (MANDATORY):** Commands you create in `C:\Commands\` must be standalone Windows utilities (`.ps1` + `.cmd`) that are completely independent of whichever AI CLI, agent, or model authored them—never depend on AI-harness environment variables, internal APIs, or tool-specific paths.

## Packaging & Location

Commands live in `C:\Commands\` (which is on User `PATH`) as a **two-file pair**:
- `C:\Commands\<command-name>.ps1` — PowerShell logic (Windows PowerShell 5.1+ compatible).
- `C:\Commands\<command-name>.cmd` — Thin launcher shim so `Win + R`, `cmd`, and PowerShell can invoke `<command-name>` directly with arguments:
  ```bat
  @echo off
  powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0<command-name>.ps1" %*
  ```

## Generic Multi-Step Command Pattern

For multi-step workflow commands (e.g., `init-issue`), structure the `.ps1` using [resources/command-template.ps1](resources/command-template.ps1):

1. **Cohesive Steps:** Each step has a number, a short slug name, and a clear label, executing a logical group of actions (e.g., `1: edge`, `2: folder`, `3: notes`, `4: git`).
2. **Two Launch Modes:**
   - **Interactive menu mode** (no step argument, e.g., `Win + R` → `<command-name>`):
     1. Display the numbered list of steps as a menu.
     2. Accept a CSV of step numbers or names (e.g., `1,2,3`, `edge,folder,notes`), `all`, or **empty (`Enter`)**:
        - `1,2,3` / `all` → prompt once upfront for required inputs, then execute all selected steps directly **without** asking `y/n` before each step.
        - **Empty (`Enter`)** → prompt once upfront for required inputs, then ask `[Y/n]` before each step (pressing `Enter` runs the step, `n` skips it).
   - **Direct CLI mode** (e.g., `<command-name> 1,2,3` or `<command-name> ytd-6 1,2`):
     1. Parse the step selection directly from CLI arguments.
     2. **Flexible argument order:** When a command takes a primary identifier (e.g., `<SHORT>-<ID>`), detect it in either position so both `<cmd> <id> <steps>` and `<cmd> <steps> <id>` work, and `<cmd> <id>` alone opens the step menu with `<id>` pre-filled.
     3. Prompt only for any missing required inputs.
     4. Execute the selected steps directly without per-step `y/n`.
3. **Window Behavior:** Pause at the end (`Read-Host "Press Enter to close"`) when launched interactively or if any step errors, so `Win + R` output stays visible.

## Procedure

1. **Gather Context, Check Pattern Fit & Clarify:**
   - Review the chat and workspace context.
   - **Check pattern fit:** Decide if the multi-step pattern fits cleanly; if not, raise your concern and propose an alternative shape first.
   - Propose the command name, steps/options, required inputs, and any helpful complementary features.
   - Ask simple questions for any unclear details (inputs, defaults, edge cases).
2. **Draft & Preview:** Show the proposed step list, inputs, and behavior to the user for quick confirmation.
3. **Write Files:**
   - Create `C:\Commands\<command-name>.ps1` and `C:\Commands\<command-name>.cmd` using the templates in `resources/`.
   - Ensure `C:\Commands` exists and is in User `PATH`.
4. **Verify (End-to-End Sandbox Test — MANDATORY):**
   Never stop at a syntax check alone. For every command created or modified:
   - **Syntax check:** Run `[System.Management.Automation.Language.Parser]::ParseFile(...)` and confirm 0 parse errors.
   - **Isolated E2E test:** Create a temporary sandbox folder in `$env:TEMP\cmd-test-<name>` (never touching real `C:\Notes`, `C:\Code`, `C:\Commands\init-issue\logs`, or launching real browsers/GUIs) and execute the command end-to-end via `powershell.exe -NoProfile -ExecutionPolicy Bypass -File ...` (and via `.cmd` shim) to verify:
     1. Interactive menu + CSV step selection (`1,2` / step names)
     2. `all` mode
     3. Empty-input `[Y/n]` mode (both `y`/`Enter` and `n` skip)
     4. Direct CLI mode (including flexible argument order if supported)
     5. Error handling on invalid input / missing target
     6. Expected sandbox file/log side effects
   - **Cleanup:** Remove `$env:TEMP\cmd-test-<name>` after tests pass.
5. **Handoff to `skill-kit-manager`:** Trigger `skill-kit-manager` to run the Pre-Archive Audit, generate `commands/<command-name>/README.md`, and sync to `C:\Code\Skill-Kit\`.
