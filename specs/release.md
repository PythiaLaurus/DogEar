# Release Specification

## Privileges and Autostart

- The Windows runner requires administrator privileges (`requireAdministrator`).
- Autostart uses the per-user Task Scheduler logon task `DogEarAutostartTask` created with `schtasks /create ... /sc onlogon /rl highest /f`, running `"<installed executable>" --silent`, so DogEar starts at sign-in without a UAC prompt.
- Do not use `HKCU\Software\Microsoft\Windows\CurrentVersion\Run` for autostart. Applying or reconciling autostart removes any legacy `HKCU\Software\Microsoft\Windows\CurrentVersion\Run\DogEar` value and creates or removes `DogEarAutostartTask` from the saved `autostart` setting.

## Release Tooling Contract

- `scripts/Get-Version.ps1` reads the version from `apps/dogear/pubspec.yaml`.
- `scripts/Changelog.md` is updated together with the version bump in `apps/dogear/pubspec.yaml`.
- `just build-package` builds the Windows release, bundles runtime DLLs, creates `dist/DogEar_<version>_Windows_x64_Setup.exe` with Inno Setup, and generates `dist/DogEar_<version>_Release_Note.md` with its SHA-256.
- `just publish` pushes `main`, creates and pushes tag `v<version>`, and creates the GitHub release with the installer and release note.
