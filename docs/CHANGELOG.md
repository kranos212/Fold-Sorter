# Changelog

All notable changes to Folder Sorter are documented here.
This project adheres to [Semantic Versioning](https://semver.org/).

## [2.1.0] - 2026-06-06

### Fixed
- **Recursive infinite-loop / re-sorting bug.** The engine now captures the full
  file list before moving anything and never re-scans files already inside a
  managed category folder. Running `--recursive` twice is now idempotent.

### Added
- **Profiles** — saved, named sets of folders and their extensions
  (`profiles.json`). New `--profile NAME` and `--list-profiles` options, plus a
  full **Manage Profiles** editor in the GUI.
- Implemented features that were previously declared but inactive:
  `--exclude`, `--exclude-dir`, `--older-than`, `--min-size`, `--dupes`,
  `--magic-byte`, `--exif-date`, and `--config` / auto-loaded `.sort_rules.json`.
- `--watch` now performs an initial sort and **auto-sorts new files** as they
  appear (FileSystemWatcher), instead of only logging changes.
- GUI: two-column options, PROFILE section, config-file picker, output
  filter/search box, Help panel, button hover effects, and an
  **About / first-run disclaimer** dialog.
- Legal/standard package: `LICENSE` (MIT), `TERMS.md`, this `CHANGELOG.md`.
- Distribution: portable ZIP build script.

## [2.0.0] - 2026-05-30

### Added
- Modern dark-themed Windows Forms GUI.
- Security hardening: RemoteSigned execution, path-traversal protection,
  no-overwrite file handling, ACL-restricted undo log, input validation.

## [1.0.0]

### Added
- Initial release: category sorting, dry-run, undo, recursive, by-date.
