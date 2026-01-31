#!/bin/bash
# Build and install ClipClean

set -e

cd "$(dirname "$0")"

echo "Building ClipClean..."
swift build -c release

echo "Creating app bundle..."
rm -rf ClipClean.app
mkdir -p ClipClean.app/Contents/MacOS
mkdir -p ClipClean.app/Contents/Resources
cp .build/release/ClipClean ClipClean.app/Contents/MacOS/
cp Sources/Info.plist ClipClean.app/Contents/

echo "Installing to /Applications..."
rm -rf /Applications/ClipClean.app
cp -r ClipClean.app /Applications/

echo "Setting up LaunchAgent..."
launchctl unload ~/Library/LaunchAgents/com.subexllc.clipclean.plist 2>/dev/null || true
launchctl load ~/Library/LaunchAgents/com.subexllc.clipclean.plist

echo "Starting ClipClean..."
open /Applications/ClipClean.app

echo "Done! ClipClean is now running in your menu bar."
