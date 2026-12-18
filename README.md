# DogEar

[![Flutter](https://img.shields.io/badge/Flutter-Windows-blue.svg)](https://flutter.dev)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

DogEar is a Windows desktop utility that keeps selected application windows on top. Press a global hotkey to pin or unpin the window under the mouse cursor. Pinned windows are marked with a small corner indicator that follows the window and does not take focus or block input.

## Screenshots

<p>
  <img src="./screenshots/function_001.png" width="127" alt="DogEar marker pinned to a VS Code window">
  <br>
  <sub>A pinned window with the corner marker.</sub>
</p>

<p>
  <img src="./screenshots/app_001.png" height="360" alt="DogEar settings window">
  <br>
  <sub>Settings window.</sub>
</p>

<p>
  <img src="./screenshots/app_002.png" height="360" alt="DogEar color picker">
  <br>
  <sub>Indicator color customization.</sub>
</p>

## Features

- Pin or unpin the window under the cursor with a configurable global hotkey.
- Native overlay indicator for each pinned window, implemented with Win32 APIs via `dart:ffi`.
- Configurable indicator color.
- System tray integration, optional close-to-tray, autostart on sign-in, and light/dark theme settings.
- Single-instance application behavior.

## Permissions

Windows UIPI prevents a normal-privilege process from changing topmost state on windows owned by elevated processes. To pin windows running as Administrator (for example Task Manager or an elevated terminal), start DogEar itself as Administrator.

## Installation

Download the latest Windows x64 installer from the [Releases](https://github.com/PythiaLaurus/DogEar/releases) page.

### SmartScreen warning

The installer is not code-signed, so Windows SmartScreen may show a "Windows protected your PC" warning. Choose **More info** and then **Run anyway** to continue.

You can also build the application from source using the steps below.

### Verify downloads

Each release includes the installer's SHA-256 checksum. Verify a downloaded installer in PowerShell with:

```powershell
Get-FileHash <path_to_installer> -Algorithm SHA256
```

## Getting Started

### Prerequisites

- Windows 10 or 11
- Flutter SDK (Stable channel, Dart 3.11+)
- Visual Studio 2022 with the "Desktop development with C++" workload
- `just` (and Inno Setup for packaging)

### Build & Run

Project commands live in the root `Justfile` (run `just --list` to see all recipes):

- `just build` - clean, build the Windows release app, and bundle MSVC runtime DLLs
- `just package` - build the installer and release note from an existing build
- `just build-package` - build and package in one step
- `just publish` - push the tag and publish the GitHub release (requires `git` and `gh`)
- `just echo-version` - print the version from `apps/dogear/pubspec.yaml`
- `just update-icons` - render `visuals/app_icon.svg` and `visuals/tray_icon.svg` to multi-size Windows ICO files and sync app icons (requires VectorCraft CLI and Pillow; see `scripts/generate_icons.py`)

For day-to-day development inside `apps/dogear`:

```bash
flutter pub get
dart run build_runner build
flutter run -d windows
```

See `specs/architecture.md` for the architecture and platform contracts.
