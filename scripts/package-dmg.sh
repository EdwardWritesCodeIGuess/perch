#!/bin/bash
# Builds Perch and packs it into dist/Perch.dmg with an Applications shortcut.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$HOME/Library/Caches/Perch-build"
"$ROOT/scripts/build-app.sh"
STAGE="$OUT/dmg"
rm -rf "$STAGE"; mkdir -p "$STAGE" "$ROOT/dist"
ditto "$OUT/Perch.app" "$STAGE/Perch.app"
ln -s /Applications "$STAGE/Applications"
hdiutil create -quiet -ov -volname Perch -srcfolder "$STAGE" -format UDZO "$OUT/Perch.dmg"
cp "$OUT/Perch.dmg" "$ROOT/dist/Perch.dmg"
echo "Made $ROOT/dist/Perch.dmg"
