# GhostBar

Transparent macOS HUD overlay — like the "Windows aktivieren" watermark, but for system stats and coding agent status. No background, no blur, just floating text over everything.

## Features

- **Zero-background overlay** — pure text/icons, fully click-through
- **System stats** — CPU, RAM, Network, Battery, Disk, Temperature
- **Agent detection** — Monitors running Claude Code sessions (JSONL watcher) + Gemini, Aider, OpenCode (process scan)
- **Configurable opacity** — 10%–100% via slider
- **Widget system** — Enable/disable/reorder widgets
- **Stays on all Spaces** — Works in fullscreen apps
- **Menu bar only** — No dock icon, no window clutter

## Screenshot

```
                    CPU  42%
              RAM  8.2 / 16 GB
          ↓ 12.4  ↑ 1.2 MB/s
        🟢 Claude · ghostbar  coding
```

## Requirements

- macOS 14.0+
- Xcode 16+

## Build

```bash
cd ~/Projects/ghostbar
xcodegen generate
xcodebuild -scheme GhostBar -configuration Release build
```

Or open `GhostBar.xcodeproj` in Xcode and hit ⌘R.

## Architecture

- **Swift + SwiftUI** — 100% native, no dependencies
- **NSPanel** — Borderless, transparent, floating, click-through
- **Native APIs** — Mach kernel, IOKit, BSD sysctl for stats (no shell commands)
- **Widget protocol** — Each stat is a self-contained widget with its own reader and update interval

## Settings

Click the 👁 icon in the menu bar:

- **Opacity** — Slider from 10% to 100%
- **Font size** — Small / Medium / Large
- **Click-through** — Toggle (default: on)
- **Widget toggles** — Enable/disable each widget
- **Launch at Login** — Toggle

## License

MIT
