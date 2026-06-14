# Building & Distributing Folder Sorter

All build outputs go to the `dist\` folder.

> An installer (Inno Setup) is planned but not included yet.

---

## Portable ZIP

No tools required — just PowerShell.

```powershell
powershell -ExecutionPolicy Bypass -File build-zip.ps1
```

Produces `dist\FolderSorter-portable-v<version>.zip` containing only the runtime
files (scripts, `Launch GUI.bat`, `README.md`, `LICENSE`, and `docs\`). Dev files
(`build-zip.ps1`, `profiles.json`, test folders) are excluded.

**User experience:** unzip anywhere, double-click `Launch GUI.bat`. Fully portable —
profiles travel with the folder.

---

## Executable (.exe)

Wraps the GUI into `dist\FolderSorter.exe` (custom `logo.ico`, no console window).

**Prerequisite (one-time):**

```powershell
Install-Module ps2exe -Scope CurrentUser
```

**Build:**

```powershell
powershell -ExecutionPolicy Bypass -File build-exe.ps1
```

If ps2exe isn't installed, the script prints the install command and exits without
building.

> **Important:** the `.exe` is only the GUI launcher — at runtime it still calls
> `sort_folder.ps1`. Ship `FolderSorter.exe` *inside* the portable folder, next to
> `sort_folder.ps1`, `logo.ico`, and `docs\` (the ZIP layout already does this).

### Regenerating the icon

`logo.ico` is produced by `tools\make-logo.ps1` (folder + sort-arrows glyph). Re-run
it to change the design:

```powershell
powershell -ExecutionPolicy Bypass -File tools\make-logo.ps1
```

---

## Versioning

Bump the version in **all** of these when releasing:

- `build-zip.ps1` -> `$version`
- `build-exe.ps1` -> `$version`
- `sort_folder_gui.ps1` -> `$appVersion`
- `docs\CHANGELOG.md` -> new entry
