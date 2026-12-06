# CaffeineBar

A tiny macOS menu bar app that keeps your Mac awake. It runs `caffeinate -di` (prevents idle sleep and display sleep), optionally for a set time.

![CaffeineBar menu](screenshot.png)

## Features

- Lives in the menu bar (no Dock icon)
- Presets: indefinitely, 15 min, 30 min, 1 h, 2 h, 4 h
- Custom duration in minutes
- Remaining time shown next to the icon
- Stop at any time, or quit the app to release the lock
- Ends automatically if the app is force-quit (`caffeinate -w <pid>`)

## Requirements

- macOS 11 (Big Sur) or later
- Xcode Command Line Tools, only if you build from source (`xcode-select --install`)

## Install

1. Open `CaffeineBar-1.0.dmg` (built locally; not attached to the repo).
2. Open the DMG and drag **CaffeineBar** onto **Applications**.
3. Launch it. The app is not notarized, so on first launch right-click it and choose **Open**.

## Build from source

```bash
cd CaffeineBar
mkdir -p CaffeineBar.app/Contents/MacOS
cp Info.plist CaffeineBar.app/Contents/Info.plist
swiftc -O -swift-version 5 main.swift -o CaffeineBar.app/Contents/MacOS/CaffeineBar
codesign --force --sign - CaffeineBar.app
```

## How it works

The app starts `/usr/bin/caffeinate -di -w <app pid> [-t <seconds>]` as a child process. Choosing a preset or a custom duration restarts that process. Stop or Quit terminates it, and the sleep lock is released.

## License

Personal project, no license specified.
