#!/bin/bash
# Downloads the latest Perch release, puts it in /Applications and opens it.
set -euo pipefail

main() {
    [ "$(uname -m)" = "arm64" ] || { echo "Perch needs an Apple silicon Mac." >&2; exit 1; }
    [ "$(sw_vers -productVersion | cut -d. -f1)" -ge 14 ] || { echo "Perch needs macOS 14 or newer." >&2; exit 1; }

    tmp="$(mktemp -d)"
    trap 'hdiutil detach -quiet "$tmp/mount" 2>/dev/null || true; rm -rf "$tmp"' EXIT

    echo "Downloading Perch..."
    curl -fsSL -o "$tmp/Perch.dmg" https://github.com/EdwardWritesCodeIGuess/perch/releases/latest/download/Perch.dmg
    hdiutil attach -quiet -nobrowse -readonly -mountpoint "$tmp/mount" "$tmp/Perch.dmg"
    codesign --verify --deep --strict "$tmp/mount/Perch.app"

    pkill -x Perch 2>/dev/null || true
    rm -rf /Applications/Perch.app
    ditto "$tmp/mount/Perch.app" /Applications/Perch.app
    open /Applications/Perch.app
    echo "Installed. Perch is in your menu bar."
}

main
