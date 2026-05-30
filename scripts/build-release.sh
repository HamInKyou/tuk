#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

CONFIG=release "$ROOT/scripts/build-app.sh"

APP="$ROOT/build/TUK.app"
STAGE="$ROOT/build/dmg-staging"
DMG="$ROOT/build/TUK.dmg"

rm -rf "$STAGE"
mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"

rm -f "$DMG"
hdiutil create -volname "TUK" -srcfolder "$STAGE" -ov -format UDZO "$DMG" >/dev/null

rm -rf "$STAGE"
SIZE=$(du -h "$DMG" | awk '{print $1}')
echo "✓ Release DMG: $DMG  ($SIZE)"
echo "  Drop on GitHub Releases or share directly."
