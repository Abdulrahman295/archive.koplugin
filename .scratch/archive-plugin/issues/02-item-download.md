# 02: Open an Item and download a File

**What to build:** A reader taps a result, sees the Item's details (title, author, year, language, description) and its downloadable Files with format and size, with the Preferred format first. Tapping a File downloads it into the download folder with a progress bar, and the reader is offered to open it. This is the first real book on the device.

**Blocked by:** 01

**Status:** resolved

Spec: ../spec.md

- [x] Catalog `getItem` returns details plus Files restricted to Openable formats, classified by the metadata format field
- [x] OCR derivatives, torrents, thumbnails and metadata files are excluded; Arabic file names with spaces are URL-encoded in download URLs
- [x] Files are ordered with the default Preferred format first (EPUB > PDF > DjVu)
- [x] An Item with no Openable File shows "no downloadable files"
- [x] busted tests cover the above, using saved real metadata responses including an Arabic Item
- [x] Library `targetPath` returns a "Title - Author.ext" path in the download folder (default: Archive inside the home folder), with unsafe characters removed, a FAT32-safe length and Arabic kept; busted tests cover Latin, Arabic and missing-author cases
- [x] Download runs in a dismissable subprocess to a .part file, with a progress dialog, and is renamed to the target on success
- [x] After download the reader is asked to open the book, which opens it in the reader
- [x] Back from the details screen returns to the same place in the results

## Comments

**2026-12-18 (agent):** Implemented and checked in the emulator runtime (`scripts/ui_smoke.sh`): Arabic details, back to results, an Item with no Openable File, a real download with progress bar, the "Open it now?" prompt, and the book opening in the reader.

- Catalog `getItem` (`archive.koplugin/iarchive/catalog.lua`); Library `targetPath` (`archive.koplugin/iarchive/library.lua`); details screen `iarchive/ui/detailsview.lua`; download controller `iarchive/ui/downloader.lua`.
- Decision: besides the spec's Openable formats, "Additional Text PDF" (the OCR'd, searchable PDF) and "Grayscale PDF" are kept. They are readable books, not byproducts. They're labelled "PDF (scanned, with text)" and "PDF (grayscale)" and ranked after the original PDF. Files marked `private` are dropped.
- An Item with no Openable File still opens its details screen, with a "no downloadable files" line. `getItem` returns `files = {}` for it, and an error only for a missing Item.
- File names are capped at 200 bytes (`Library.MAX_NAME_BYTES`). That stays under ext4's 255-byte limit and FAT32's 255 UTF-16 units, with room for ".part" and ".sdr".
- The downloader drives `ProgressbarDialog` from the polled `.part` size; KOReader's `Trapper:dismissableRunInSubprocess` can't report progress.
