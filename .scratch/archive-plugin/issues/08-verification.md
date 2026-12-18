# 08: Kindle and emulator verification pass

**What to build:** The whole plugin works on a real jailbroken Kindle and on the KOReader emulator, following the spec's manual checklist. Anything found is fixed or filed.

**Blocked by:** 03, 04, 05, 06, 07

**Status:** ready-for-human

Spec: ../spec.md

- [ ] Arabic search, RTL display of titles and the Arabic keyboard work on the Kindle
- [ ] An https search and a cross-host redirected download succeed on the Kindle (if not, switch to building the direct storage-host URL from metadata)
- [ ] A large Arabic scan PDF (8 MB or more) downloads on slow Wi-Fi without timing out
- [ ] Cancel, offline start, retry and open-after-download all behave
- [ ] History reopen and re-download, and settings persistence, work across a KOReader restart
- [x] All busted tests pass

## Comments

**2026-12-18 (agent): emulator half done; the Kindle half needs a person.**

What passed on this machine (KOReader v2026.07.1 Flatpak, headless):

- `scripts/test.sh`: 84 busted specs (Catalog search, language, filters, getItem; Library paths and history).
- `scripts/emulator_check.sh`: boots the **full** KOReader with the plugin in a throwaway home. PluginLoader loads it, "Internet Archive" is in the Search menu, and the `ArchiveSearch` gesture event opens the dialog (Arabic / Any / Relevance by default).
- `scripts/smoke_live.sh`: real KOReader HTTP stack against archive.org. https search OK; a **cross-host redirected download of an Arabic file name with spaces** arrives byte-exact (4,457,199 bytes); a DNS failure gives a readable message.
- `scripts/ui_smoke.sh`: 34 UI steps covering issues 01–07 with live data (search, Arabic RTL rows, details, download with progress, open in reader, language/format/sort pickers, paging, cancel, retry, overwrite, history, settings, persistence). Screenshots are in `.smoke-shots/`.

Not checkable here (no device, and the emulator has no Wi-Fi toggle). Please run on the Kindle and tick:

1. Install: copy `archive.koplugin` to `/mnt/us/koreader/plugins/`, restart KOReader.
2. Search > Internet Archive > Search: type an Arabic query with the **Arabic on-screen keyboard** (e.g. "الإمام الطبري"); results appear, and Arabic titles read right-to-left.
3. Open a result, download a small EPUB/PDF: the progress bar moves, then "Open" opens it. *(If the download fails with a TLS/redirect error, switch download URLs to the direct storage host from the metadata's `server` + `dir`, as the spec says.)*
4. Large scan on slow Wi-Fi: download a PDF of 8 MB or more, e.g. "PDF (scanned, with text) · 29.8 MB" on Item `bensaoud_gmail_20180817_1654` (search "شروح رسائل الإمام المجدد"). It must finish, not time out.
5. Cancel: start a large download, tap the dialog, choose Cancel. No `.part` is left in `/mnt/us/Archive` (or your home folder's `Archive`).
6. Offline start: turn Wi-Fi off, start a search and a download. KOReader asks to turn Wi-Fi on and the action continues once connected.
7. Retry: download with Wi-Fi dropping mid-way (or airplane mode). You should get a readable error with **Retry**, and Retry works once back online.
8. Restart KOReader: Download history still lists the books, tapping opens them; delete one file in the file manager, and its entry offers re-download. Settings (language, format, sort, folder, Preferred format, results per page) are kept.

Issue 01's "https search on a real Kindle" box and issue 05's Wi-Fi and slow-download boxes are covered by steps 2, 4 and 6 above.
