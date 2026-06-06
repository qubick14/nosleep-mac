#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
CONFIGURATION="${1:-debug}"

cd "$ROOT_DIR"

swift build -c "$CONFIGURATION"

BINARY_PATH="$(swift build -c "$CONFIGURATION" --show-bin-path)/NoSleep"
APP_DIR="$ROOT_DIR/build/NoSleep.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"

rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR"

cp "$ROOT_DIR/Resources/Info.plist" "$CONTENTS_DIR/Info.plist"
cp "$BINARY_PATH" "$MACOS_DIR/NoSleep"
chmod +x "$MACOS_DIR/NoSleep"

echo "Created $APP_DIR"
