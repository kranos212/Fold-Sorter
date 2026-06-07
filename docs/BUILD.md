# Building & Distributing Folder Sorter

The portable ZIP is the current distribution format. It outputs to the `dist\`
folder.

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

## Versioning

Bump the version in **all** of these when releasing:

- `build-zip.ps1` -> `$version`
- `sort_folder_gui.ps1` -> `$appVersion`
- `docs\CHANGELOG.md` -> new entry
