# Terms of Use & Privacy

**Folder Sorter** — Last updated: 2026-06-06

By using Folder Sorter ("the Software") you agree to the following terms.

---

## 1. Disclaimer of Warranty

The Software is provided **"as is"**, without warranty of any kind, express or
implied. The author makes no guarantee that it is free of defects or that it
will meet your requirements.

## 2. Use at Your Own Risk

Folder Sorter **moves files on your computer**. While it is designed to be safe
(it never overwrites existing files and records every move in an undo log), file
operations are inherently risky.

- **Always run a Dry Run first** to preview what will happen.
- **Keep backups** of important data before sorting it.
- The author is **not liable** for any data loss, corruption, or other damage
  arising from use of the Software.

## 3. Undo Is Best-Effort

The `Undo` feature relies on `.sort_undo.json`, written in the sorted folder.
If that file is deleted, edited, or the files are moved/renamed afterward, a full
restore cannot be guaranteed. Undo only reverses the **most recent** sort.

## 4. Acceptable Use

You may use, copy, and modify the Software under the terms of the accompanying
[MIT License](LICENSE). Do not use it to organize files you are not authorized
to access.

---

## Privacy

Folder Sorter is **100% local**.

- It does **not** connect to the internet.
- It does **not** collect, transmit, or share any data or telemetry.
- It reads file names, sizes, dates, and (optionally, for `--magic-byte` /
  `--exif-date`) the first bytes / EXIF metadata of files **only on your machine**,
  solely to decide where to move them.
- Your profiles (`profiles.json`) and undo logs stay on your computer.

No account, registration, or network access is required.

---

*Using the Software constitutes acceptance of these terms. If you do not agree,
do not use the Software.*
