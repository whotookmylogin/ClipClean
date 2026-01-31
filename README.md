# ClipClean

A lightweight macOS menu bar app that cleans up clipboard text for easier pasting.

## Features

- **Newline removal** - Flattens multi-line text into a single line
- **Backslash continuations** - Respects `\` line continuations in shell commands
- **Prompt stripping** - Removes `$ ` and `# ` shell prompts (preserves Markdown headings)
- **Box drawing removal** - Strips terminal box characters (`│`, `┃`, `├`, etc.)
- **Safety valve** - Skips cleaning for text >10 lines to avoid mangling large pastes
- **Paste Original** - Keep access to the uncleaned original text

## Installation

### From Source

```bash
git clone https://github.com/joethomas/ClipClean.git
cd ClipClean
./install.sh
```

### Manual Build

```bash
swift build -c release
mkdir -p ClipClean.app/Contents/MacOS
cp .build/release/ClipClean ClipClean.app/Contents/MacOS/
cp Sources/Info.plist ClipClean.app/Contents/
cp -r ClipClean.app /Applications/
```

## Usage

ClipClean lives in your menu bar with a scissors icon.

| Action | Shortcut | Description |
|--------|----------|-------------|
| Clean Clipboard | ⌘⇧C | Clean the current clipboard text |
| Paste Cleaned Text | ⌘⇧V | Clean and immediately paste |
| Paste Original | ⌘⇧O | Paste the original uncleaned text |

## Examples

| Before | After |
|--------|-------|
| `$ brew install foo` | `brew install foo` |
| `# apt-get update` | `apt-get update` |
| `# Release Notes` | `# Release Notes` (preserved - Markdown heading) |
| `ls -la \`<br>`  \| grep foo` | `ls -la \| grep foo` |
| `│ text │` | `text` |

## Auto-Start

The install script sets up a LaunchAgent so ClipClean starts automatically on login.

To manually configure:
```bash
# Start on login
launchctl load ~/Library/LaunchAgents/com.subexllc.clipclean.plist

# Stop auto-start
launchctl unload ~/Library/LaunchAgents/com.subexllc.clipclean.plist
```

## Requirements

- macOS 13+
- Swift 5.9+

## Inspired By

[Trimmy](https://github.com/steipete/Trimmy) by Peter Steinberger

## License

MIT
