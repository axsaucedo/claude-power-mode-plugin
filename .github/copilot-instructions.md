# Copilot Instructions — Claude Plugin Power Mode

## Project Overview

A Claude Code plugin that renders GPU-accelerated visual effects (particle explosions, combo counter, screen shake, fire wall) as a transparent overlay while Claude Code edits files. Inspired by the neovim-power-mode in this repo.

## Architecture

### Data Flow

```
Claude Code hooks → scripts/trigger.sh → Unix socket IPC → native macOS overlay → Core Animation effects
```

1. **Event Ingestion**: Claude Code hook fires → `trigger.sh` transforms JSON → sends via Python socket to `/tmp/claude-power-mode.sock`
2. **State Update**: `IPCServer` receives → `PowerModeScene.handleEvent()` routes → `ComboTracker` updates state → callbacks fire
3. **Rendering**: `ComboHUD`, `ParticleEngine`, `ScreenShake`, `FireWallRenderer` apply Core Animation effects
4. **Cleanup**: `CVDisplayLink` 60fps loop calls `update()` which checks combo timeout

### Core Layering

| Layer | Components | Responsibility |
|-------|------------|----------------|
| **OS** | AppKit, QuartzCore | Window management, Core Animation, Metal GPU |
| **IPC** | `IPCServer`, `IPCEvent`, `trigger.sh` | Receive & parse Claude Code hook events |
| **State** | `ComboTracker`, `PowerModeConfig` | Combo state machine (streak, level, timeout) |
| **Render** | `ComboHUD`, `ParticleEngine`, `ScreenShake`, `FireWallRenderer` | Visual effects via CALayers + CAEmitterLayers |
| **Orchestrator** | `PowerModeScene` | Route events, manage display link, wire callbacks |
| **Bootstrap** | `PowerModeApp` (`AppDelegate`) | Create overlay windows, initialize subsystems |

### Key Files

- `native/macos/Sources/PowerModeApp.swift` — Entry point. Creates one `OverlayWindow` per `NSScreen`, initializes `PowerModeScene` and `IPCServer`.
- `native/macos/Sources/PowerModeScene.swift` — Central orchestrator. Routes IPC events to effects subsystems. Owns `CVDisplayLink` for 60fps updates. Wires `ComboTracker` callbacks to `ComboHUD` and `FireWallRenderer`.
- `native/macos/Sources/ComboTracker.swift` — Pure logic combo state machine. Tracks streak, level, timeout. Uses `onLevelChange`, `onStreakChange`, `onReset` callbacks (no UI dependency).
- `native/macos/Sources/ComboHUD.swift` — Renders combo counter with `CATextLayer` and `CAShapeLayer`. Handles fade in/out, scale pop animations, exclamation floaters, progress bar. Auto-hides after `comboBoxDisappearSeconds` (default 2s) when combo expires via `DispatchWorkItem`-based delayed fade-out.
- `native/macos/Sources/ParticleEngine.swift` — `CAEmitterLayer`-based particle system with 8 presets. Max 40 active emitters. Uses 64px radial gradient texture with `.unordered` render mode.
- `native/macos/Sources/OverlayWindow.swift` — Transparent, borderless, click-through, always-on-top `NSWindow`. One per screen.
- `native/macos/Sources/ScreenShake.swift` — Window frame manipulation for shake effect.
- `native/macos/Sources/FireWallRenderer.swift` — `CAEmitterLayer` fire along screen edge at high combo levels.
- `native/macos/Sources/IPCServer.swift` — Unix domain socket server (`SOCK_STREAM`). Parses JSON events on background queue, dispatches to main thread.
- `native/macos/Sources/Config.swift` — `Codable` config structs with `CodingKeys` for snake_case JSON ↔ camelCase Swift. Loads from `POWER_MODE_CONFIG` env var.
- `scripts/trigger.sh` — Event bridge. Reads hook stdin, transforms via Python, sends to socket. Auto-starts overlay if needed.
- `config/defaults.json` — Default effect parameters (particle sizes, combo thresholds, colors, etc.)

### Key Technical Decisions

- **Core Animation over SpriteKit**: `SKView` cannot acquire Metal drawables in transparent overlay windows. `CAEmitterLayer` works.
- **`.unordered` render mode**: `.additive` blend is invisible over fully transparent backgrounds.
- **Python socket over `nc`**: More reliable for Unix domain socket delivery in `trigger.sh`.
- **Multi-monitor**: One `OverlayWindow` per `NSScreen`; effects route to keyboard-focused screen via `NSScreen.main` index.
- **No external Swift dependencies**: Only system frameworks (AppKit, QuartzCore).

## Development

### Build & Test

```bash
cd native/macos
swift build -c release        # Build overlay binary
swift test                     # Run 27 unit tests
```

### Integration Testing (tmux harness)

A tmux-based integration test lives in `./tmp/` (gitignored). It verifies the combo HUD appear/disappear lifecycle end-to-end:

```bash
# Create test scripts locally:
# - tmp/send-events.py: Sends IPC events over Unix socket
# - tmp/test-combo-disappear.sh: Full lifecycle test
./tmp/test-combo-disappear.sh
```

**What it tests:**
1. Starts overlay with a dedicated test socket
2. Sends burst of edit events (combo appears)
3. Waits for combo timeout + disappear delay
4. Greps `NSLog` debug traces to verify:
   - `reset()` was called (combo timed out)
   - Disappear timer fired (`DispatchWorkItem` executed after `comboBoxDisappearSeconds`)
   - HUD animated to opacity 0 (fully hidden)

**Key NSLog messages** (in `ComboHUD.swift`):
- `ComboHUD: updateStreak(N)` — streak updated with count
- `ComboHUD: reset() called, will hide after Ns` — combo expired, scheduling hide
- `ComboHUD: disappear timer fired after Ns, fading out` — linger period elapsed
- `ComboHUD: animateContainerOpacity(to: X, duration: Y)` — opacity transition started

### Manual Testing

```bash
# Start overlay
export POWER_MODE_SOCKET="/tmp/claude-power-mode.sock"
export POWER_MODE_CONFIG="$PWD/config/defaults.json"
./native/macos/.build/release/PowerMode &

# Send test events
python3 -c "
import socket, json, time
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.connect('/tmp/claude-power-mode.sock')
s.sendall(json.dumps({'event':'edit','tool':'Edit','file_path':'t.swift','timestamp':time.time()}).encode())
s.close()
"
```

### Debug Logs

- Hook events: `/tmp/claude-power-mode-debug.log`
- Overlay NSLog: `log show --predicate 'process == "PowerMode"' --last 60s`

## Conventions

- **Swift style**: No external linters; follow existing code patterns (CATransaction blocks for batch layer updates, `DispatchQueue.main.async` for UI from background threads).
- **Config**: All user-facing JSON keys use `snake_case`; Swift properties use `camelCase` with `CodingKeys` mappings.
- **Callbacks over delegates**: `ComboTracker` uses closure callbacks (`onLevelChange`, `onStreakChange`, `onReset`) wired by `PowerModeScene`.
- **Tests**: Unit tests only cover pure logic modules (`ComboTracker`, `Config`, `IPCEvent`). Rendering is tested via screenshot diffing manually.
- **Commits**: Use conventional commits (`feat:`, `fix:`, `test:`, `docs:`, `chore:`). Include `Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>` trailer.
