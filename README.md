# Perch

A small macOS menu bar app that shows when Claude Code or Codex needs you, and lists live sessions
with a preview of the latest messages. Early build: it only watches, and changes no settings.

## Build and run

Needs macOS 14+ and Xcode.

    ./scripts/build-app.sh
    open ~/Library/Caches/Perch-build/Perch.app

Tests: `swift test --scratch-path ~/Library/Caches/Perch-build`

## How it works

It reads files under `~/.claude` and `~/.codex` (read-only) every 1.5 seconds. Nothing is sent
over the network. These files are undocumented, so an update to either tool could break it.

## Current limits

- Claude Code alerts work for permission prompts and questions in Terminal. The desktop app is untested.
- Codex sessions are listed, but permission alerts do not work yet, and question alerts are unverified.
- "Open" brings Terminal or the app forward, not the exact window.

Not affiliated with Anthropic or OpenAI. Icons are read from the apps installed on your Mac and are
not included here.
