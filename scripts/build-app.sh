#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

CONFIG="${CONFIG:-debug}"
APP="$ROOT/build/TUK.app"

echo "→ swift build (-c $CONFIG)"
swift build -c "$CONFIG"

BIN_DIR=".build/$CONFIG"
BIN="$ROOT/$BIN_DIR/TUK"
if [[ ! -x "$BIN" ]]; then
    echo "✗ Built binary not found at $BIN" >&2
    exit 1
fi

echo "→ Packaging $APP"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/TUK"
cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"

# Ad-hoc codesign so macOS treats it as a stable identity for permission grants.
codesign --force --sign - "$APP" >/dev/null 2>&1 || true

echo "✓ Built $APP"
echo "  Launch:  open '$APP'"
