# Documentation Specification

## README.md

- `README.md` references `screenshots/function_001.png`, `screenshots/app_001.png`, and `screenshots/app_002.png`; those screenshots must be refreshed when the visible UI or icons change.
- Build and maintenance commands in `README.md` reference root `Justfile` recipes.
- `README.md` contains no changelog entries, release history, internal architecture, library or widget names, or test coverage summaries.

## scripts/Changelog.md and Release Notes

- Entries are user-facing: describe visible behavior changes relative to the previous published release. Do not include internal package or plugin names, widget names, architecture terms, refactors, test coverage, commit links, or planning notes.
- Do not include machine-specific details such as local paths, usernames, hostnames, process IDs, proxy addresses, or credentials.
- `scripts/Gen-Release-Note.ps1` builds the release note from `scripts/Changelog.md` and `scripts/Release-Note-Template.md`, adding the installer SHA-256. The template contains only the version heading, changelog, checksum table, and release date.
