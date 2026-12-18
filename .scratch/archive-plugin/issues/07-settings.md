# 07: Settings: download folder and Preferred format

**What to build:** A reader opens the plugin's settings to choose the download folder (default: Archive in the home folder) and to set the Preferred format order. Both persist, and the details screen and downloads respect them.

**Blocked by:** 02

**Status:** resolved

Spec: ../spec.md

- [x] The download folder is chosen with KOReader's folder picker; the default is an Archive folder in the home folder, created when needed
- [x] The Preferred format order is configurable (default EPUB > PDF > DjVu) and drives File ordering on the details screen
- [x] Settings persist across restarts in the plugin's own settings file

## Comments

**2026-12-18 (agent):** Implemented.

- Internet Archive > Settings now holds: Download folder (KOReader's folder picker via `DownloadMgr:chooseDir`; hold to reset to the default), Preferred format (KOReader's `SortWidget` to reorder), and Results per page (moved here from issue 04).
- The default folder is `<home folder>/Archive`. It's created by the downloader (`util.makePath`) the first time a book is saved, not when settings open.
- The Preferred format order covers every Openable family (EPUB > PDF > DjVu > MOBI > FB2 > CBZ > TXT by default). A stored order is cleaned on read: unknown names are dropped and missing families appended, so adding a format later won't break old settings.
- Keys in `settings/archive.lua`: `download_folder`, `preferred_formats`, `per_page`, `search_language`, `search_format`, `search_sort`, `history`.
- Emulator check (`scripts/ui_smoke.sh`): defaults shown; a PDF-first order puts PDF first on the details screen; a chosen folder is created and used; values are read back from the settings file.
