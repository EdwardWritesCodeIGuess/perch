#!/bin/bash
# Builds Perch.app on local disk (not the network share) and ad-hoc signs it.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$HOME/Library/Caches/Perch-build"
swift build -c release --package-path "$ROOT" --scratch-path "$OUT"
APP="$OUT/Perch.app"
rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS"
cp "$OUT/release/Perch" "$APP/Contents/MacOS/"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Perch</string>
<key>CFBundleIdentifier</key><string>dev.edward.perch</string>
<key>CFBundleName</key><string>Perch</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.1</string>
<key>LSUIElement</key><true/>
<key>LSMinimumSystemVersion</key><string>14.0</string>
</dict></plist>
PLIST
codesign --force --sign - "$APP"
echo "Built $APP"
