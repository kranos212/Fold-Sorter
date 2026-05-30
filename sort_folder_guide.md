# sort_folder.bat — Complete User Guide & Extension Manual

A universal folder sorter for Windows that categorizes files by type and organizes them into folders. Supports undo logging, duplicate detection, date-based organization, and extensible configuration.

---

## Quick Start

```bash
sort_folder.bat                            # Sort current folder
sort_folder.bat "C:\Users\Me\Downloads"    # Sort specific folder
sort_folder.bat --help                     # Show all options
sort_folder.bat --dry-run                  # Preview without moving
sort_folder.bat --undo                     # Restore files to original locations
```

---

## All Options (Reference)

### `--dry-run`
**What:** Preview all file moves without actually moving anything.  
**Usage:** `sort_folder.bat --dry-run`  
**Output:** Lists each file and where it would go.  
**Why use it:** Verify the sorting will do what you expect before committing.

### `--undo`
**What:** Reverse the last sort operation.  
**Usage:** `sort_folder.bat --undo`  
**Requirements:** `.sort_undo.json` must exist in the target folder (created automatically on every sort).  
**Effect:** Restores all files to their original paths and deletes the log.  
**Why use it:** Undo a sort that moved files to the wrong categories.

### `--recursive`
**What:** Also sort files inside all subfolders.  
**Usage:** `sort_folder.bat --recursive`  
**Smart skip:** Files already inside a category folder are not re-sorted.  
**Why use it:** Organize your entire Downloads tree, not just the top level.

### `--by-date`
**What:** Add YYYY-MM subfolders inside each category, sorted by file modification date.  
**Usage:** `sort_folder.bat --by-date`  
**Result:** Documents/ becomes Documents/2024-03/, Documents/2024-02/, etc.  
**Why use it:** Group files by the month they were last modified, for time-based browsing.

### `--dupes`
**What:** Detect exact duplicate files (by MD5 hash) and move extras to `Duplicates/`.  
**Usage:** `sort_folder.bat --dupes`  
**How it works:** First copy keeps its original category. All subsequent identical copies go to `Duplicates/`.  
**Caveat:** MD5 is computed on every sort—slow on large files or many files.  
**Why use it:** Find and isolate duplicate copies of the same file.

### `--watch`
**What:** Monitor the folder for new files and log them as they appear (no auto-sort yet).  
**Usage:** `sort_folder.bat --watch`  
**Behavior:** Prints timestamp and filename when files are created or modified.  
**Stop:** Press Ctrl+C.  
**Why use it:** Observe a folder in real-time during downloads or file transfers.

### `--exclude <pattern>`
**What:** Skip files matching a wildcard pattern (e.g., `*.tmp`, `~*`).  
**Usage:** `sort_folder.bat --exclude "*.tmp"`  
**Pattern syntax:** Windows wildcard rules (`*` matches any, `?` matches one char).  
**Multiple exclusions:** Use `--exclude` multiple times.  
**Why use it:** Keep temporary files out of the sort.

### `--exclude-dir <name>`
**What:** Skip directories (and their contents) matching a name or pattern when using `--recursive`.  
**Usage:** `sort_folder.bat --recursive --exclude-dir "Backups"`  
**Caveat:** Only works with `--recursive`.  
**Why use it:** Don't re-organize old archive or backup folders.

### `--older-than <days>`
**What:** Only sort files older than N days (based on LastWriteTime).  
**Usage:** `sort_folder.bat --older-than 30`  
**Effect:** Files modified in the last 30 days are skipped.  
**Why use it:** Sort only old files, leave recent ones alone.

### `--min-size <bytes>`
**What:** Only sort files larger than N bytes.  
**Usage:** `sort_folder.bat --min-size 1000000`  (1 MB)  
**Effect:** Files under 1 MB are skipped.  
**Why use it:** Ignore small cache/log files and only organize larger documents.

### `--magic-byte`
**What:** Identify file types by content signature (magic bytes) instead of extension.  
**Usage:** `sort_folder.bat --magic-byte`  
**Behavior:** Checks file headers (e.g., ZIP signature, PDF header) to determine type.  
**Fallback:** If magic byte is unknown, falls back to extension matching.  
**Why use it:** Correctly sort files with wrong or missing extensions (e.g., photo.exe that's actually a JPEG).

### `--exif-date`
**What:** Use EXIF "Date Taken" from image files instead of LastWriteTime for `--by-date`.  
**Usage:** `sort_folder.bat --by-date --exif-date`  
**Scope:** Only affects files in the Images category.  
**Fallback:** If no EXIF data, uses LastWriteTime.  
**Why use it:** Group photos by when they were taken, not when they were downloaded.

### `--config <path>`
**What:** Load a JSON file with extra or override file type rules.  
**Usage:** `sort_folder.bat --config "C:\my_rules.json"`  
**Auto-load:** If a `.sort_rules.json` exists in the target folder, it's loaded automatically.  
**Precedence:** Config rules override built-in categories.  
**Format:** `{ "CategoryName": [".ext1", ".ext2"], "Override": [".foo"] }`

### Combining Options
Options stack—use multiple together:
```bash
sort_folder.bat --dry-run --recursive --by-date
sort_folder.bat --exclude "*.tmp" --older-than 30 --min-size 1000000
sort_folder.bat "D:\archive" --recursive --dupes --magic-byte
```

---

## 20 Built-in Categories

| Category | Extensions (sample) | Use case |
|----------|-----------|----------|
| **Documents** | .pdf, .docx, .txt, .md, .xlsx, .ppt | Word, Excel, PDFs, notes |
| **Images** | .jpg, .png, .gif, .webp, .raw, .psd, .svg | Photos, graphics, artwork |
| **Videos** | .mp4, .mkv, .avi, .mov, .webm | Movies, clips, recordings |
| **Audio** | .mp3, .wav, .flac, .aac, .opus | Music, podcasts, sound effects |
| **Code** | .py, .js, .cpp, .go, .rs, .sql, .json, .yaml | Source code, config files |
| **Archives** | .zip, .rar, .7z, .tar.gz, .iso | Compressed files, disk images |
| **Other** | Everything else | Unclassified files |

---

## Security Features

`sort_folder.bat` v2.0+ includes security protections:

- ✅ **Execution Policy** - PowerShell runs with RemoteSigned (blocks remote unsigned scripts)
- ✅ **Path Validation** - Blocks relative paths and directory traversal
- ✅ **File Safety** - No automatic overwrite of existing files
- ✅ **Undo Log Protection** - Restricted to current user only
- ✅ **Input Validation** - Detects and blocks invalid patterns
- ✅ **Error Handling** - Graceful recovery from failures

---

## Config File Format

### Auto-loaded from `.sort_rules.json`
Place a `.sort_rules.json` file in the target folder—it's loaded automatically:

```json
{
  "MyCategory": [".ext1", ".ext2", ".ext3"],
  "Documents": [".myformat"],
  "Audio": [".custom_audio"]
}
```

### Manual config with `--config`
```bash
sort_folder.bat --config "C:\custom_rules.json"
```

---

## Undo Logging

### How it works
Every sort writes `.sort_undo.json` in the target folder:
```json
[
  {
    "Current": "C:\\Downloads\\Documents\\document.pdf",
    "Original": "C:\\Downloads\\document.pdf"
  },
  {
    "Current": "C:\\Downloads\\Images\\photo.jpg",
    "Original": "C:\\Downloads\\photo.jpg"
  }
]
```

### Restoring
```bash
sort_folder.bat --undo
```

---

## Common Use Cases

### Organize a download folder
```bash
sort_folder.bat "C:\Users\Me\Downloads" --dry-run
sort_folder.bat "C:\Users\Me\Downloads"
```

### Sort by month
```bash
sort_folder.bat "C:\Photos" --by-date
```

### Find and isolate duplicates
```bash
sort_folder.bat "C:\Documents" --dupes --dry-run
sort_folder.bat "C:\Documents" --dupes
```

### Archive old files only (30+ days old)
```bash
sort_folder.bat "C:\Archive" --older-than 30
```

### Organize without touching temporary files
```bash
sort_folder.bat "C:\Users\Me\Downloads" --exclude "*.tmp" --exclude "*.crdownload"
```

### Deep organize (all subfolders)
```bash
sort_folder.bat "C:\Data" --recursive --exclude-dir "Archive"
```

---

## Limitations & Known Issues

- **MD5 hashing is slow** — On folders with large files, `--dupes` can take minutes
- **EXIF extraction** — Only works for images; depends on OS metadata
- **Magic bytes** — Only checks first 4 bytes; some file types can't be reliably identified
- **Watch mode** — Doesn't auto-sort; fires on changes but requires manual triggering
- **Batch-level recursion** — `--recursive` still skips files already inside category folders

### Security Improvements in v2.0+
- ✅ ExecutionPolicy set to RemoteSigned
- ✅ Path traversal protection with validation
- ✅ Safe file handling (no auto-overwrite)
- ✅ Undo log privacy with ACL restrictions
- ✅ Input pattern validation

---

**Last updated:** 2026-05-30  
**Version:** 2.0
