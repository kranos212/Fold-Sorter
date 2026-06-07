# Folder Sorter

A simple Windows tool that automatically organizes files into category folders by type.

## Quick Start

**Double-click `Launch GUI.bat`** to open the interactive folder sorter, or use the command line:

```batch
sort_folder.bat                  # Sort current folder
sort_folder.bat "C:\Downloads"   # Sort specific folder
sort_folder.bat --help           # Show all options
```

## Common Uses

### Preview Before Sorting
```batch
sort_folder.bat --dry-run
```
See where files will be moved without actually moving them.

### Basic Sorting
```batch
sort_folder.bat
```
Moves files into folders: Documents, Images, Videos, Audio, Archives, Code, Other.

### Sort with Subfolders
```batch
sort_folder.bat --recursive
```
Also sorts files inside subfolders.

### Sort by Date (Monthly)
```batch
sort_folder.bat --by-date
```
Creates YYYY-MM subfolders inside each category (e.g., Documents/2026-05/).

### Undo Last Sort
```batch
sort_folder.bat --undo
```
Restores all files to their original locations (uses .sort_undo.json).

### Combine Options
```batch
sort_folder.bat --recursive --by-date --dry-run
```
Sort subfolders, organize by date, and preview all changes.
Recursive is loop-safe — running it twice never re-sorts already-organized files.

### Profiles (Custom Layouts)
Create your own named sets of folders and extensions — e.g. a "Work" profile that
splits files into Reports/Sheets, or a "Photography" profile for Raw/Edited.

```batch
sort_folder.bat --profile Work      # sort using a saved profile
sort_folder.bat --list-profiles     # see all profiles
```
The easiest way to build profiles is the GUI: open the **PROFILE** section and click
**Manage...**. Profiles are stored in `profiles.json` beside the scripts, so they
travel with the portable folder.

## All Options

| Option | Purpose |
|--------|---------|
| `--dry-run` | Preview changes without moving |
| `--undo` | Restore from last sort |
| `--recursive` | Sort files in subfolders |
| `--by-date` | Add YYYY-MM organization |
| `--dupes` | Find and isolate duplicate files |
| `--watch` | Monitor folder for file changes |
| `--magic-byte` | Detect file types by content signature |
| `--exif-date` | Use EXIF date for image organization |
| `--exclude PATTERN` | Skip matching files |
| `--exclude-dir NAME` | Skip matching folders |
| `--older-than DAYS` | Only sort old files |
| `--min-size BYTES` | Only sort large files |
| `--config FILE` | Use custom extension rules |
| `--profile NAME` | Sort using a saved profile |
| `--list-profiles` | List saved profiles |
| `--help` | Show help |

## File Categories

- **Documents:** .pdf, .doc, .docx, .txt, .xlsx, .csv, .ppt
- **Images:** .jpg, .png, .gif, .bmp, .svg, .webp
- **Videos:** .mp4, .avi, .mkv, .mov, .flv, .webm
- **Audio:** .mp3, .wav, .flac, .aac, .ogg, .m4a
- **Archives:** .zip, .rar, .7z, .tar, .gz
- **Code:** .py, .js, .java, .cpp, .c, .h, .go
- **Other:** All other files

## Need Help?

See **docs/sort_folder_guide.md** for detailed documentation, examples, and advanced features.

## System Requirements

- Windows 7 or later
- PowerShell 3.0 or later (built-in on most systems)

## Files

- `Launch GUI.bat` | **Double-click to start** — Opens interactive folder sorter
- `sort_folder_gui.ps1` | GUI window (for Launch GUI.bat)
- `sort_folder.bat` | Command-line version
- `sort_folder.ps1` | Sorting engine
- `profiles.json` | Saved profiles (created automatically when you add one)
- `README.md` | This file
- `LICENSE` | MIT license
- `docs\` | Full guide, terms of use & privacy, and changelog
