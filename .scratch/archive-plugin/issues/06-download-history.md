# 06: Download history

**What to build:** A reader opens a Download history list (newest first, showing title, author, format and date). Tapping an entry opens the book, or offers to download it again if the file is gone. Entries can be removed one at a time or cleared, and history keeps only the latest 100.

**Blocked by:** 02

**Status:** resolved

Spec: ../spec.md

- [x] Library `record`, `list` (with an exists flag), `remove` and `clear` work behind an injected key/value store
- [x] History is capped at 100, newest first
- [x] busted tests with an in-memory store and a temp folder cover order, cap, removal, clearing and exists
- [x] Every successful download is recorded
- [x] The history screen is reachable from the plugin menu; tapping opens the book or offers re-download when the file is missing
- [x] History persists across restarts in the plugin's own settings file

## Comments

**2026-12-18 (agent):** Implemented.

- Library (`archive.koplugin/iarchive/library.lua`): `record`, `list` (copies with an `exists` flag that is never stored), `remove`, `clear`, capped at 100 entries, newest first. Tests: `spec/library_history_spec.lua` (in-memory store plus a temp folder).
- Decision: an entry is identified by its **file path**, so `remove(path)` rather than `remove(id)`. Downloading the same File to the same place again moves its entry to the top instead of adding a duplicate.
- Each entry stores what re-download needs: Item id, title, author, format/label, file name, extension, size, URL and path. Re-download goes back to the same path.
- History screen: `iarchive/ui/historymenu.lua`, reached from Internet Archive > Download history. Entries read "Title — Author · EPUB · 2026-12-18" (plus "file missing" when gone). Tap opens the book or offers re-download; hold offers "Remove from history" (the file is kept); the title-bar menu clears everything after a confirm.
- Persistence: stored under `history` in the plugin's own `settings/archive.lua`.
- Emulator check (`scripts/ui_smoke.sh`): recording on success, order, re-download of a deleted file, opening, persistence in the settings file, removal and clearing all pass.
