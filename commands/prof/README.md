# `prof`

Quick launcher and companion CLI for the **Prof** desktop AI tutor app, its lessons, configuration files, and repository.

## Purpose

Lets you launch or focus `prof.exe` instantly from `Win + R`, inspect all subcommands interactively with `prof options`, or jump straight into lessons, personas (`profs.json`), settings (`settings.json`), or a fresh build without navigating directories.

## Actions & Openers

### Actions
- **`launch` *(default — no arguments)*:** Restores and focuses an already-running `prof.exe` window, or launches `C:\Code\prof\build\bin\prof.exe` detached.
- **`options`:** Opens a numbered interactive menu listing all actions, prompts for opener (`vs`, `ex`, `ps`) when relevant, and supports appending `dry`.
- **`lessons [op]`:** Opens the lessons folder resolved from `~/.prof-app/settings.json` (`lessonsDir`, defaulting to `C:\Notes\lessons`).
- **`index`:** Opens `INDEX.md` inside the lessons folder.
- **`profs`:** Opens `~/.prof-app/profs.json` (customize `Dev`, `Phil`, or add personas).
- **`settings`:** Opens `~/.prof-app/settings.json` (theme, Ghost Mode, model, reply length).
- **`logs [op]`:** Opens `%LOCALAPPDATA%\prof\logs` (daily diagnostic logs).
- **`code [op]`:** Opens `C:\Code\prof\`.
- **`build`:** Runs `npm run build` in `frontend/` followed by `wails build -s` to rebuild `prof.exe`.
- **`help`:** Displays full usage, actions, and resolved paths.

### Openers (`lessons`, `logs`, `code`, `index`, `profs`, `settings`; default: `vs`)
- `vs` - Opens target in VS Code (`code`).
- `ex` - Opens target in Windows Explorer (`explorer.exe`).
- `ps` - Opens target directory in Windows Terminal (`wt -d`), falling back to `powershell.exe`.

### Preview
- Add `dry` (or `--dry`) to any invocation (e.g. `prof dry`, `prof lessons ex dry`, `prof build dry`) to preview what will run without side effects.

## Launch Modes

- **Quick Launch (`prof`):** Immediately focuses or starts `prof.exe` and closes silently.
- **Interactive Menu (`prof options`):** Displays `[1]–[9]` plus `[Q] Quit`, re-prompts on invalid choices, and pauses before exit when inspecting `help`/`dry`/`build` from `Win + R`.
- **Direct CLI:** Pass an action, optional opener, and optional `dry` in any order.

## Usage Examples

```text
prof
prof options
prof lessons
prof lessons ex
prof index
prof profs
prof settings
prof logs
prof code ps
prof build
prof dry
prof help
```

## Dependencies & Side Effects

- **Required:** PowerShell 5.1+
- **Optional:** `code` (for `vs`), `wt` (for `ps` via Windows Terminal), `npm` + `wails` (for `prof build`)
- **Side effects:** `prof build` updates `frontend/dist/` and `build/bin/prof.exe`. All other actions are read-only launchers/focusers.
