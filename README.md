# ScreenSweep

Find, review, and clean up macOS screenshots in bulk.

![ScreenSweep](screenshot.png)

## Why

Screenshots accumulate across Desktop, Downloads, and other folders. macOS has no built-in way to see them all at once and triage in bulk. ScreenSweep uses Spotlight metadata (`kMDItemIsScreenCapture`) to find every screenshot on your system, displays them in a thumbnail grid, and lets you move them to a staging folder or trash them en masse.

## Install

### Homebrew (recommended)

```bash
brew install --cask scasella/tap/screensweep
```

Requires macOS 15 (Sequoia) or later.

### Build from source

Requires Swift 6.0+ toolchain.

```bash
git clone https://github.com/scasella/ScreenSweep.git
cd ScreenSweep
./build.sh
open ScreenSweep.app
```

Or run directly in debug mode:

```bash
swift run
```

## Quickstart

1. Launch the app — it auto-scans for all screenshots on your system
2. Browse the thumbnail grid (scroll, search by filename, sort by date/size/name)
3. Click to select, Cmd+Click for multi-select, Cmd+A for select all
4. Press **Cmd+T** to move selected screenshots to `~/Desktop/Screenshot Triage/`
5. Switch to **Triage** in the sidebar to review staged screenshots
6. Press **Cmd+Delete** to trash (recoverable from macOS Trash)

## Keyboard Shortcuts

| Shortcut | Action |
|----------|--------|
| Cmd+R | Rescan for screenshots |
| Cmd+A | Select all visible |
| Escape | Deselect all |
| Cmd+T | Move selection to triage |
| Cmd+Delete | Trash selection (with confirmation) |
| Cmd+1 | Switch to All Screenshots |
| Cmd+2 | Switch to Triage |

## How It Works

- **Discovery**: Runs `mdfind "kMDItemIsScreenCapture == 1"` to find every screenshot regardless of filename or location
- **Metadata**: Uses `MDItemCreateWithURL` for dimensions, capture type (display/window/selection), file size
- **Thumbnails**: `QLThumbnailGenerator` (200x200 @2x) with `NSImage` downsizing fallback, lazy-loaded, cached (300 max)
- **Triage folder**: `~/Desktop/Screenshot Triage/` — auto-created on first move
- **Trash**: Uses `FileManager.trashItem` — fully recoverable via macOS Trash

## Architecture

- **SwiftPM** single executable target, no external dependencies
- **`@MainActor @Observable` Store** — all UI state in `ScreenshotStore`
- **`actor` Worker** — all I/O (mdfind, MDItem, thumbnails, file ops) in `ScreenshotWorker`
- **Enum-driven state** — `ScanState`, `OperationState`, `ViewSection`
- **`NavigationSplitView`** — sidebar + grid detail, `.inspector()` for full preview

## Known Limitations

- Triage folder fixed at `~/Desktop/Screenshot Triage/` (not configurable in v1)
- No drag-and-drop support
- Full Disk Access may be needed to discover screenshots outside standard folders
- Thumbnail cache is in-memory only (reloads on relaunch)

## License

MIT
