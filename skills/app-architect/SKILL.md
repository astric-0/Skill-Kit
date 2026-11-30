---
name: app-architect
description: >-
  Guides product design, UX ergonomics, feature interrogation, and system
  architecture before building desktop, web, or CLI apps. Derives design
  language from purpose and screen presence, surfaces complementary features
  and tradeoffs, raises design questions early, and loads stack blueprints
  (including Go + Wails + Win32 patterns from ytd and prof). Use when designing
  or planning a new app, rethinking an app's UI/UX, or building desktop tools.
---

# app-architect

Design the **purpose, presence, and interaction language** of an app before writing code — then back it with clean, testable architecture.

## Inputs

- The user's app idea, problem, or target workflow.
- Optional constraints: platform (Windows desktop, web, CLI), window footprint, tech stack, or AI/CLI integrations.

## Step 1: Purpose & Presence Discovery

Before picking frameworks or drawing boxes, establish how the tool lives with the user:

1. **Footprint & Posture:** Is it an **always-on-top sidekick HUD** (docked left/right vertical strip, like *Prof*), a **focused utility dashboard** (opened intentionally, closed when done, like *YT Downloader*), or a **headless/CLI tool**?
2. **Summon & Dismiss Lifecycle:** How does the user reach and leave it? (`Win + R`, `Alt+Tab` keyboard focus, mouse hover, tray icon, Ghost auto-fade?)
3. **Orientation & Resizing:** Vertical/portrait-first (`360–460px` wide) vs. landscape (`860px+`) vs. both cleanly adaptive?
4. **Emotional / Visual Register:** Quiet study tool, stealth OLED sidekick, or dense power-user cockpit?

## Step 2: Match Design Language to Purpose

Every UI choice must earn its pixels from Step 1:

- **For Sidekick / Companion Apps** *(staying on screen alongside an editor/browser)*:
  - Keep chrome quiet: frameless window with slim drag bar (`--wails-draggable`), custom thin scrollbars, and a **Pure Black (OLED)** theme alongside Light/Dark.
  - **Prevent distraction:** Use **Ghost Mode** (fade to configurable idle opacity when unfocused *and* unhovered), and restore opacity on **both** mouse enter *and* `Alt+Tab` window focus.
  - **Protect tab/content real estate in narrow views:** Never cram 6 utility buttons next to tabs in a 460px bar — give tabs a dedicated full-width row, collapse secondary actions into a `⋮` menu below `720px`, and auto-close the sidebar as an overlay drawer when shrinking from landscape → vertical (preserving manual toggles inside each mode).
- **For Task / Batch Utilities** *(like media/build pipelines)*:
  - Put live **dependency readiness** (missing CLI + exact `winget install` command), **pre-flight conflict/validation** (before overwriting files), per-item progress, and partial-failure clarity (`Success / Skipped / Stopped / Error`) front and center.
- **Immediate Tactile Feedback:**
  - Always apply **optimistic UI** on submit (show the user's message/task immediately + pulsing progress indicator) and always provide a real **Stop/Cancel** button wired to subprocess cancellation — never leave users staring at a frozen input.
  - For live preferences (`opacity`, `reply length`, `theme`), surface a compact quick-control bar that persists debounced changes to disk and takes effect on the very next turn.

## Step 3: Proactive Suggestions & Honest Pushback

Never just transcribe the prompt into code:

1. **Suggest 2–3 high-leverage complementary features** that fit the app's posture (e.g., *Alt+Tab wake for Ghost Mode*, *interactive 1-by-1 Quiz in a narrow chat*, *pre-flight file-conflict prompt*, or *data-driven JSON config* so behavior expands without recompiling).
2. **Push back openly** when a requested control fights the layout or user mental model (e.g., capping a slider arbitrarily, asking LLMs for continuous `"63% length"` instead of 5 crisp stops, or crushing a 460px pane with a docked sidebar).

## Step 4: Design Interrogation Gate (Required Before Coding)

Present a brief summary covering **Presence, Design Language, Suggested Features, and Stack Choice**, then ask crisp clarifying questions on:
- Window behavior (always-on-top, docking edge, ghost opacity defaults, single-instance vs multi-window)
- Persistence & data schemas (warm sessions, settings file, exported notes/artifacts)
- Failure, cancel, and overwrite edge cases
- Right-sized frontend complexity (zero-build vanilla HTML/JS like *ytd* for single-purpose tools vs. React + Vite + Tailwind like *prof* for rich reactive views)

Wait for user confirmation before scaffolding.

## Step 5: Architecture & Implementation Principles

Apply these battle-tested rules across stacks:

1. **Isolate side effects behind clean boundaries:** Keep AI/CLI adapters (`internal/ai`), protocol/output parsers (`internal/protocol`), stores (`internal/store`), and OS window/process helpers (`internal/window` / `proc_windows.go`) separate from the UI bridge (`app.go`).
2. **Testable core without GUI/network:** Inject filesystem, clock, dependency checks, and command runners on the `App` struct so unit tests run fast without launching WebView or external binaries.
3. **Never pass rich user text as shell CLI flags on Windows:** Pipe prompts/payloads over **`stdin`** (avoids quote-splitting and 32KB cmdline limits) and parse structured JSON/markers cleanly.
4. **Kill process trees & hide consoles on Windows:** Spawn background CLIs with `HideWindow: true` + `CREATE_NO_WINDOW` (`0x08000000`) and cancel via `taskkill /T /F /PID` (`cmd.Cancel` + `WaitDelay`).
5. **Stack Blueprint:** When building with **Go + Wails v2 + Windows**, read [references/wails-win32.md](references/wails-win32.md) before coding.

## Rules

- Discuss product design and tradeoffs first; never jump straight into UI edits while requirements or layout ergonomics are ambiguous.
- Never hardcode one AI CLI when a thin adapter + `stdin` JSON contract lets anyone swap providers cleanly.
- Verify the real compiled app (`npm.cmd run build` → `go test -count=1 ./...` → `wails build -s`) before claiming done.
