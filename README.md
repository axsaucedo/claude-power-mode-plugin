# 🔥 Claude Power Mode

GPU-accelerated particle explosions, combo counter, screen shake, and fire effects for Claude Code — powered by Swift/Core Animation.

![macOS](https://img.shields.io/badge/platform-macOS%2013%2B-blue)
![Swift](https://img.shields.io/badge/Swift-5.9%2B-orange)
![License](https://img.shields.io/badge/license-MIT-green)

## What Is This?

A Claude Code plugin that renders real-time visual effects as a transparent overlay on your screen while Claude edits your code:

- **🎆 Particle Explosions** — 8 GPU-accelerated presets (rightburst, stars, explosion, fountain, shockwave, emoji, disintegrate, fire) with bloom, additive blending, and physics fields
- **🔢 Combo Counter** — Cinematic HUD tracking consecutive edits with 5 escalating levels, glow aura, scale-pop animations, and exclamation fly-ins. Auto-hides after inactivity.
- **📳 Screen Shake** — Camera-based shake with damped spring return, CIMotionBlur, and bloom flash on impact
- **🔥 Fire Wall** — Multi-layer emitter fire (ember + flame + smoke) rising from the screen bottom at high combo levels

Every edit Claude makes triggers particle bursts. Chain edits fast enough and the combo escalates — bigger effects, screen shake, and eventually a wall of fire 🔥

## How It Works

```
Claude Code Hook Events → Shell Script → Unix Socket → Swift/Core Animation Overlay
```

1. Claude Code fires lifecycle hooks (`PostToolUse`, `UserPromptSubmit`, `Stop`)
2. Hook scripts transform events and send JSON over a Unix domain socket
3. A native macOS Swift app renders GPU-accelerated effects in a transparent, click-through overlay window
4. Effects scale with combo level — the faster Claude codes, the more spectacular it gets

## Prerequisites

- **macOS 13+** (Ventura or later)
- **Swift 5.9+** (included with Xcode 15+ or Xcode Command Line Tools)
- **Claude Code** (with plugin support)

## Installation

### Quick Install

```bash
git clone https://github.com/your-org/claude-plugin-power-mode.git
cd claude-plugin-power-mode
./scripts/install.sh
```

### Manual Install

```bash
# 1. Build the native overlay
cd native/macos && swift build -c release && cd ../..

# 2. Install as a Claude Code plugin
claude --plugin-dir /path/to/claude-plugin-power-mode
```

### Verify Installation

```bash
# Start the overlay manually
./scripts/start.sh

# Send a test event
echo '{"event":"edit","tool":"Edit","file_path":"test.swift","timestamp":0}' | nc -U /tmp/claude-power-mode.sock

# Stop the overlay
./scripts/stop.sh
```

## Usage

Once installed as a Claude Code plugin, Power Mode activates automatically. The overlay starts when you begin a Claude session and effects trigger on every file edit.

### Slash Commands

| Command | Description |
|---------|-------------|
| `/power-mode:powermode` | Toggle power mode on/off |
| `/power-mode:powermode on` | Enable power mode |
| `/power-mode:powermode off` | Disable power mode |
| `/power-mode:powermode status` | Show current status |
| `/power-mode:effects <preset>` | Switch particle preset |

### Particle Presets

| Preset | Description |
|--------|-------------|
| `rightburst` | Arrow burst to the right with motion-blur trails (default) |
| `stars` | Twinkling stars with CIBloom glow halos |
| `explosion` | Radial burst with physics field and secondary debris |
| `fountain` | Parabolic arc with gravity simulation |
| `shockwave` | Expanding ring with animated radius |
| `emoji` | Full-color emoji with rotation and scale bounce |
| `disintegrate` | Scatter fragmentation effect |
| `fire` | Volumetric fire with layered emitters |

### Combo Levels

| Level | Threshold | Color | Effects |
|-------|-----------|-------|---------|
| 1 | 10 edits | 🟢 Green | Particles |
| 2 | 25 edits | 🔵 Cyan | Particles + Screen Shake |
| 3 | 50 edits | 🩷 Pink | Particles + Shake + Fire Wall |
| 4 | 100 edits | 🟣 Purple | All effects intensified |
| 5 | 200 edits | 🔴 Red | Maximum intensity |

The combo resets after 3 seconds of inactivity. The combo HUD then lingers for a configurable duration (default: 2 seconds) before fading out completely, and reappears when a new combo starts.

## Configuration

Edit `config/defaults.json` to customize effects:

```json
{
  "engine": { "fps": 60 },
  "particles": {
    "preset": "rightburst",
    "count": [8, 15],
    "lifetime": [0.3, 0.8],
    "speed": [100, 300],
    "gravity": -200,
    "glow": true,
    "bloom_radius": 8.0,
    "bloom_intensity": 0.6,
    "additive_blend": true
  },
  "combo": {
    "enabled": true,
    "timeout": 3.0,
    "combo_box_disappear_seconds": 2.0,
    "thresholds": [10, 25, 50, 100, 200]
  },
  "shake": {
    "enabled": true,
    "min_combo_level": 2,
    "base_magnitude": 3.0,
    "motion_blur": true,
    "bloom_flash": true
  },
  "fire_wall": {
    "enabled": true,
    "min_combo_level": 3,
    "max_height_fraction": 0.25,
    "layers": ["ember", "flame", "smoke"],
    "bloom_enabled": true
  }
}
```

### Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `POWER_MODE_SOCKET` | `/tmp/claude-power-mode.sock` | Unix socket path |
| `POWER_MODE_CONFIG` | `config/defaults.json` | Config file path |

## Architecture

```
claude-plugin-power-mode/
├── .claude-plugin/
│   └── plugin.json              # Plugin manifest
├── skills/
│   ├── powermode/SKILL.md       # Toggle slash command
│   └── effects/SKILL.md         # Preset switching
├── hooks/
│   └── hooks.json               # Event → script mappings
├── scripts/
│   ├── trigger.sh               # Event bridge (hook → socket)
│   ├── start.sh                 # Build + launch overlay
│   ├── stop.sh                  # Kill overlay
│   └── install.sh               # Build + setup
├── native/macos/
│   ├── Sources/
│   │   ├── PowerModeApp.swift       # Main entry + AppDelegate
│   │   ├── OverlayWindow.swift      # Transparent click-through NSWindow
│   │   ├── PowerModeScene.swift     # Core Animation scene orchestrator
│   │   ├── ParticleEngine.swift     # CAEmitterLayer management (8 presets)
│   │   ├── ComboTracker.swift       # Combo state machine
│   │   ├── ComboHUD.swift           # Animated combo counter display
│   │   ├── ScreenShake.swift        # Camera shake + CIFilter effects
│   │   ├── FireWallRenderer.swift   # Multi-layer fire emitters
│   │   ├── IPCServer.swift          # Unix socket server
│   │   └── Config.swift             # JSON configuration
│   ├── Tests/
│   │   └── UnitTests/              # 27 tests (combo, config, IPC)
│   └── Package.swift
└── config/
    └── defaults.json               # Default settings
```

### Event Flow

```
Claude Code                Hook Script              Swift Overlay
─────────                  ───────────              ─────────────
PostToolUse(Edit) ──────► trigger.sh edit ────────► ParticleEngine.burst()
                                                    ComboTracker.increment()
PostToolUse(Bash) ──────► trigger.sh bash ────────► ParticleEngine.shockwave()
UserPromptSubmit ───────► trigger.sh prompt ──────► Subtle particle burst
Stop ───────────────────► trigger.sh stop ────────► ComboTracker.reset()
```

## Development

### Build

```bash
cd native/macos
swift build          # Debug build
swift build -c release  # Release build
```

### Test

```bash
cd native/macos
swift test           # Run all 27 unit tests
```

### Manual Testing

```bash
# Terminal 1: Start overlay
./scripts/start.sh

# Terminal 2: Send events
for i in $(seq 1 30); do
  echo '{"event":"edit","tool":"Edit","file_path":"test.swift"}' | nc -U /tmp/claude-power-mode.sock
  sleep 0.1
done
```

### Integration Test Harness (tmux)

A tmux-based integration test verifies the combo box appear/disappear lifecycle. Create the test scripts locally under `./tmp/` (gitignored):

```bash
# tmp/send-events.py — Python script to send IPC events over Unix socket
# tmp/test-combo-disappear.sh — Full lifecycle test:
#   1. Builds the binary
#   2. Starts the overlay with a test socket
#   3. Sends 10 edit events (combo appears)
#   4. Waits for combo timeout (3s) + disappear delay (2s) + fade (0.5s)
#   5. Greps NSLog debug traces to verify:
#      - CHECK 1: reset() was called (combo timed out)
#      - CHECK 2: disappear timer fired (DispatchWorkItem executed)
#      - CHECK 3: HUD animated to opacity 0 (disappeared)

./tmp/test-combo-disappear.sh
```

The test relies on `NSLog` debug traces in `ComboHUD.swift`. Key log messages:
- `ComboHUD: updateStreak(N)` — streak updated
- `ComboHUD: reset() called, will hide after Ns` — combo expired
- `ComboHUD: disappear timer fired after Ns, fading out` — linger period elapsed
- `ComboHUD: animateContainerOpacity(to: 0.0, ...)` — fade-out started

## Inspired By

- [neovim-power-mode](neovim-power-mode/) — The original Neovim power mode plugin in this repo (character-based floating windows)
- [dvd-claude-hook](https://github.com/emorendorff/dvd-claude-hook) — Bouncing DVD screensaver overlay for Claude Code (proved the Swift + hooks pattern)
- [VS Code Power Mode](https://github.com/hoovercj/vscode-power-mode) — Particles and screen shake in VS Code

## Why Native macOS?

The neovim-power-mode uses 60 pooled 1×1 floating windows with ASCII characters and `winblend` transparency. We chose Core Animation because:

| Feature | Neovim (Character-based) | This Plugin (Core Animation/GPU) |
|---------|--------------------------|------------------------------|
| Particles | ASCII chars in floating windows | CAEmitterLayer with 100s of GPU particles |
| Colors | Flat highlight colors | Per-particle color ramps with HDR glow |
| Physics | Simple linear velocity | CAEmitterCell with turbulence |
| Effects | None | CIBloom, CIMotionBlur, chromatic aberration |
| FPS | 25 (timer-based) | 60+ (display-linked) |
| Fire | ASCII heat-buffer (█▓▒░·) | Multi-layer emitters with turbulence fields |

## License

MIT
