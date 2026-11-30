# Wails v2 + Go + Win32 Implementation Blueprint

Battle-tested patterns distilled from **ytd** (`yt-downloader`) and **prof** for Windows desktop apps.

## 1. Right-Size the Frontend & Embed Strategy

| App complexity | Frontend choice | `main.go` embed | Build command |
|---|---|---|---|
| Focused single-page tool (*ytd*) | Vanilla HTML/CSS/JS (zero build step) | `//go:embed all:frontend` + `fs.Sub(assets, "frontend")` | `wails build -s` |
| Multi-pane reactive UI / Markdown / Mermaid (*prof*) | React + Vite + TypeScript + Tailwind | `//go:embed all:frontend/dist` | `cd frontend; npm.cmd run build` then `wails build -s` |

- **PowerShell `npm.cmd` gotcha:** Always invoke `npm.cmd` (never `npm`, which hits `npm.ps1` execution policy blocks).
- Always run `npm.cmd run build` **before** `wails build -s` whenever frontend files change so embedded `frontend/dist` and regenerated `frontend/wailsjs` bindings stay aligned.

## 2. Clean Go Architecture (`internal/` Boundaries)

- **Bindable `App` struct (`internal/app/app.go` or `app.go`):**
  - Inject dependencies (`checkDeps`, `runWork`, `emitEvent`, `userHomeDir`, `statFile`) so `go test ./...` can test state transitions, validation, and cancellation without a WebView window (*ytd* pattern).
  - Expose DTOs with clear status booleans (`Success`, `Skipped`, `Stopped`, `Error`) and treat `errors.Is(err, context.Canceled)` as `Stopped` — not a crash.
- **Startup Dependency Check (`internal/deps/`):**
  - Probe external CLIs in local `.\bin\` first, then `exec.LookPath`.
  - Parse `--version` silently with `HideWindow` and return `InstallHint: "winget install <ID>"` so the UI can show an actionable banner instead of failing cryptically.
- **Data-Driven Stores (`internal/store/`):**
  - Persist user state under `~/.<app-name>/` (`settings.json`, `sessions.json`, extensible registries like `profs.json`) with mutex locks, safe clamping, and back-filled defaults on load.

## 3. Windows Subprocess & Cancellation Discipline

- **Stdin over `-p` flags:** When invoking AI or scripting CLIs with user text, newlines, or quotes, feed the prompt over **`cmd.Stdin = strings.NewReader(prompt)`** — never `-p <prompt>` arguments, which split on embedded double quotes on Windows.
- **Hide console flash + kill entire process tree (`proc_windows.go` + `proc_other.go` build tags):**
  - Set `SysProcAttr: &syscall.SysProcAttr{HideWindow: true, CreationFlags: 0x08000000}` (`CREATE_NO_WINDOW`).
  - Use Go's `cmd.Cancel` + `cmd.WaitDelay = 2 * time.Second` calling `taskkill /T /F /PID <pid>` (falling back to `cmd.Process.Kill()`), so clicking **Stop** terminates child processes too (*ytd* pattern).
- **Streaming progress (`bufio.Scanner` + Wails events):**
  - Read `StdoutPipe`/`StderrPipe` concurrently via `sync.WaitGroup` using a custom split function handling both `\r` and `\n` (`splitLinesOrCR`), emit progress with `runtime.EventsEmit`, and retain the last few lines for clear error context.

## 4. Frameless Sidekick Chrome & Win32 Ghost Mode

- **Window docking (`startup` + `DockWindow`):** Query `runtime.ScreenGetAll(ctx)` for `IsCurrent || IsPrimary`, clamp height to `sc.Size.Height - 64`, and position `16px` from the left or right screen edge.
- **Frameless drag + resize:** Set `Frameless: true` and `BackgroundColour: &options.RGBA{R: 0, G: 0, B: 0, A: 1}` in `main.go` (prevents white flash on dark/OLED themes). Put `--wails-draggable: drag` on the top bar and `no-drag` on all buttons/tabs.
- **Process-safe Win32 Ghost Opacity (`internal/window/ghost.go`):**
  - Resolve HWND with `EnumWindows` + `GetWindowThreadProcessId` matching `uint32(os.Getpid())` + `IsWindowVisible` (with `FindWindowW` fallback) — never risk fading another app's window that shares a title!
  - Apply `WS_EX_LAYERED` (`0x00080000`) + `LWA_ALPHA` (`0x02`) via `SetLayeredWindowAttributes`; remove `WS_EX_LAYERED` at `alpha >= 0.995` for crisp text/rendering.
- **Hover + `Alt+Tab` Focus Rule:**
  - Track `pointerInsideRef` (`onMouseEnter`/`onMouseLeave`) AND `windowFocusedRef` (`focus`/`blur` listeners) plus `settingsRef` (never stale closures inside window listeners!).
  - Stay at `activeOpacity` whenever `pointerInside || windowFocused || settingsOpen`. Only start the `fadeDelayMs` timer when both blurred and unhovered.

## 5. Responsive Vertical ↔ Landscape Layout

- **Threshold-crossing sidebar (`wasLandscapeRef`):** Track `window.innerWidth >= 860`. Auto-open only on `<860 → >=860` crossing and auto-close only on `>=860 → <860` crossing so manual toggles inside portrait mode aren't overridden during slight resizes.
- **Narrow mode (`< 720px`):** Render sidebar as an overlay drawer (`z-30` + click-away backdrop), give tabs a dedicated 100%-width strip, and collapse secondary header icons into one `⋮` menu.
- **Custom scrollbars & sliders:** Always style `*::-webkit-scrollbar` (`5px` main, `3px` horizontal tab strip) and range inputs using CSS theme variables so Light, Slate Dark, and Pure Black OLED stay cohesive.
