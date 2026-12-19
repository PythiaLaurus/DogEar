# Documentation Specification

## README.md and README.zh-CN.md

- Maintain `README.md` in English and `README.zh-CN.md` in Simplified Chinese.
- Both files begin with a language switch linking to the other language: English links to `README.zh-CN.md`; Simplified Chinese links to `README.md`.
- Both files mirror the same sections and user-facing feature coverage: screenshots, features, permissions, installation, SmartScreen warning, download verification, prerequisites, and build/run commands.
- Screenshot captions and descriptive text are localized in each README; both READMEs use the same curated set of screenshots under `screenshots/` covering the primary user-facing surfaces and workflows rather than every state or conditional branch. Screenshots are refreshed when the visible UI or icons change.
- Build and maintenance commands reference root `Justfile` recipes.
- READMEs contain no changelog entries, release history, internal architecture, library or widget names, or test coverage summaries.

## scripts/Changelog.md and Release Notes

- Entries are user-facing: describe visible behavior changes relative to the previous published release. Do not include internal package or plugin names, widget names, architecture terms, refactors, test coverage, commit links, or planning notes.
- Do not include machine-specific details such as local paths, usernames, hostnames, process IDs, proxy addresses, or credentials.
- `scripts/Gen-Release-Note.ps1` builds the release note from `scripts/Changelog.md` and `scripts/Release-Note-Template.md`, adding the installer SHA-256. The template contains only the version heading, changelog, checksum table, and release date.
