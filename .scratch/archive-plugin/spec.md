# Spec: Internet Archive plugin for KOReader

Status: ready-for-agent

Terms in **bold** are defined in the repo's GLOSSARY.

## Problem Statement

A Kindle reader running KOReader who wants free books, especially Arabic ones, has no way to get them from the Internet Archive on the device. Today they have to search archive.org on a computer, work out which of an Item's many files is actually a readable book, download it, and copy it to the Kindle over USB. The Z-Library plugin gives a smooth on-device search-and-download flow, but nothing like it exists for the Internet Archive's millions of openly downloadable texts. Arabic search on archive.org is also hard: language tags are inconsistent, spelling variants (hamza, alef, ya forms, diacritics) cause misses, and borrow-only titles that can't be read clutter the results.

## Solution

A KOReader plugin, "Internet Archive", that appears in the Search menu. The user picks a **Search language**, types a query (in Arabic or any other language), and gets a paged list of **Open Items** whose title or author matches. Results include only Items with at least one **File** in an **Openable format**. Tapping an Item shows its details and the Files that can be downloaded. The user's **Preferred format** is pre-selected. One tap downloads the File into a download folder on the device, with a cancellable progress bar, and offers to open it. Past downloads are listed in a **Download history** from which a book can be reopened, or downloaded again if the file is gone. There is no login, no DRM and no lending. The interface is in English.

## User Stories

### Finding the plugin
1. As a KOReader user, I want an "Internet Archive" entry in the Search menu, so that I can find the plugin where other search tools live.
2. As a KOReader user, I want to bind "Internet Archive search" to a gesture, so that I can start a search without opening menus.
3. As a KOReader user, I want the plugin to work without an account, so that I can start downloading immediately.

### Searching
4. As a reader, I want to type a search query in a text box, so that I can look for a book by title or author.
5. As an Arabic reader, I want to type my query in Arabic with the on-screen keyboard, so that I can search in my own language.
6. As a reader, I want to pick a **Search language** from a list before searching, so that results are limited to books in that language.
7. As a reader, I want the language list to show each name in its own language (e.g. "العربية", "English", "Français"), so that I can recognise my language.
8. As a reader, I want an "Any" choice in the language list, so that I can search across all languages when I need to.
9. As an Arabic reader, I want Arabic to be the Search language on first use, so that I don't have to set it up.
10. As a reader, I want my last chosen Search language remembered, so that I don't re-pick it every time.
11. As a reader, I want the search box to show the currently selected Search language, so that I know what my search is limited to.
12. As a reader, I want to change the Search language without losing what I already typed, so that I don't have to retype the query.
13. As an Arabic reader, I want my query to match books whatever their hamza, alef or ya spelling, so that "الإمام" also finds "الامام".
14. As an Arabic reader, I want diacritics and tatweel in my query ignored, so that a vowelled query still finds unvowelled titles.
15. As a reader, I want my query matched against title and author only, so that results aren't flooded with irrelevant full-text OCR hits.
16. As a reader, I want to filter results by format (any, EPUB, PDF, DjVu), so that I only see books in the format I prefer to read.
17. As a reader, I want to sort results by relevance, most downloaded or newest, so that I can find popular or recent books.
18. As a reader, I want my format and sort choices kept when I change the query, so that I don't reset them on every search.
19. As a reader, I want a clear message when I submit an empty query, so that I know why nothing happened.

### Results
20. As a reader, I want results shown as a list with title, author, year and download count, so that I can judge which entry is the right book.
21. As a reader, I want results to load page by page, and the next batch to load when I reach the last page, so that I can browse a long result set without waiting for all of it.
22. As a reader, I want to set how many results appear per page, so that the list fits my screen and font size.
23. As a reader, I want borrow-only books excluded from results, so that I never pick a book I can't download.
24. As a reader, I want results that have no readable file excluded where possible, so that I don't waste taps on audio-only or image-only entries.
25. As a reader, I want a clear "no results" message, so that I know to change my query or language.
26. As an Arabic reader, I want Arabic titles and authors to display correctly right-to-left, so that I can read them.

### Item details
27. As a reader, I want to tap a result to see the Item's details (title, author, year, language, description), so that I can confirm it's the book I want.
28. As a reader, I want to see the list of downloadable Files with their format and size, so that I can choose a version that fits my device.
29. As a reader, I want only Files in formats KOReader can open listed, so that I don't download something I can't read.
30. As a reader, I want OCR byproducts (raw OCR text, hOCR, page indexes) hidden, so that the File list is short and meaningful.
31. As a reader, I want my **Preferred format** highlighted first, so that the usual choice is one tap away.
32. As a reader, I want a clear "no downloadable files" message when an Item has none, so that I understand why I can't download it.
33. As a reader, I want to go back from the details screen to the same place in my results, so that I can keep browsing.

### Downloading
34. As a reader, I want to download a File with one tap, so that getting a book is fast.
35. As a reader, I want a progress bar while a File downloads, so that I know how long a large scan will take.
36. As a reader, I want to cancel a download in progress, so that I can stop a wrong or very large download.
37. As a reader, I want a cancelled or failed download to leave no half-written file behind, so that my library isn't cluttered with broken books.
38. As a reader on slow Wi-Fi, I want a large download to keep going as long as data is arriving, so that big Arabic scan PDFs aren't cut off by a fixed time limit.
39. As a reader, I want downloads saved to an "Archive" folder in my home folder by default, so that my downloaded books are in one predictable place.
40. As a reader, I want to choose a different download folder, so that books land where I keep my library.
41. As a reader, I want downloaded files named "Title - Author" with the right extension, so that they are easy to recognise in the file browser.
42. As an Arabic reader, I want Arabic titles to stay Arabic in file names, but shortened and with unsafe characters removed, so that files save correctly on the Kindle's storage.
43. As a reader, I want to be asked whether to open the book right after it downloads, so that I can start reading immediately.
44. As a reader, I want to be told if a file with the same name already exists, so that I don't overwrite a book by accident.
45. As a reader with Wi-Fi off, I want the plugin to prompt me to turn Wi-Fi on and then carry on with my search or download, so that I don't have to restart the action.
46. As a reader, I want understandable error messages for timeouts, network failures and server errors, so that I know whether to retry.
47. As a reader, I want to retry a failed download from the error message, so that a flaky connection doesn't force me to navigate back.

### Download history
48. As a reader, I want a list of books I've downloaded through the plugin, newest first, so that I can find them again.
49. As a reader, I want each history entry to show title, author, format and date, so that I can tell entries apart.
50. As a reader, I want to open a book directly from history, so that I don't need to hunt for it in the file browser.
51. As a reader, I want to re-download a history entry whose file was deleted or moved, so that I can recover a book easily.
52. As a reader, I want history limited to the most recent 100 entries, so that it stays fast and relevant.
53. As a reader, I want to remove an entry from history or clear the whole history, so that I can keep it tidy.

### Settings
54. As a reader, I want a settings menu for download folder, results per page and Preferred format, so that I can adapt the plugin to my habits.
55. As a reader, I want the Preferred format to default to EPUB, then PDF, then DjVu, so that reflowable books are favoured on e-ink.
56. As a reader, I want settings to persist across restarts, so that I set them once.

### Platform
57. As a Kindle user, I want the plugin to run on jailbroken Kindles with KOReader, so that I can use it on my device.
58. As a user of other e-readers (Kobo, PocketBook, Android), I want the plugin to work on any KOReader platform, so that it isn't Kindle-only.

## Implementation Decisions

- **Shape**: a standard KOReader plugin named `archive.koplugin`, in plain Lua, using only libraries KOReader ships with. No external dependencies. AGPL-3.0, matching KOReader.
- **Modules**:
  - **Catalog** (deep module, test seam 1): everything about talking to the Internet Archive. It builds the search query, calls the search and metadata endpoints through an injected transport, and parses responses into Items and Files. Interface:
    - `search{ text, language, format, sort, page, per_page }` returns `{ items = { {id, title, creator, year, downloads} ... }, total, has_more }` or an error.
    - `getItem(id)` returns `{ id, title, creator, year, language, description, files = { {name, format, size, url} ... } }` with Files restricted to Openable formats, ordered with the Preferred format first. Otherwise it returns an error.
    - The transport is a function from a request (URL, timeouts) to a status and body. Production code passes the KOReader HTTP transport and tests pass a fake.
  - **Library** (deep module, test seam 2): everything on the device after a File is chosen. Interface:
    - `targetPath(item, file, folder)` returns a safe path named "Title - Author.ext", trimmed for FAT32 and keeping Arabic.
    - `record(entry)` adds an entry to Download history, capped at 100 entries, newest first.
    - `list()` returns history entries, each with an `exists` flag for its file.
    - `remove(id)` and `clear()`.
    - Storage is injected: a key/value store backed by the plugin's own settings file in production, and a plain table in tests.
  - **Search language table**: one data table listing each language's display name (in its own script) and its Internet Archive tag variants (e.g. Arabic: `ara`, `Arabic`, `ar`; English: `eng`, `English`, `en`). Initial list: Any, Arabic, English, French, German, Spanish, Persian, Turkish, Urdu, Russian, Italian. Adding a language is a one-entry change.
  - **Arabic normalizer**: part of the Catalog's query building. It runs only when the Search language is Arabic. It strips tashkeel and tatweel, and expands each term into an OR of the alef/hamza (ا أ إ آ) and ya/alef-maqsura (ي ى) variants. There is no ta marbuta (ة/ه) expansion.
  - **Transport**: a thin wrapper over KOReader's HTTP stack and timeout helper. API calls use KOReader's "large content" timeouts. Book downloads use only a block (stall) timeout, never a total timeout.
  - **UI**: thin glue, not unit-tested: a search dialog, a results menu, a details screen, a download controller, a history list and a settings menu.
- **Search query contract** (built by the Catalog):
  - Always: `mediatype:texts`, excluding `collection:inlibrary` and `access-restricted-item:true`.
  - Formats: `format:(EPUB OR "Text PDF" OR "Image Container PDF" OR DjVu ...)` covering all Openable formats, or a single format family when the user filters.
  - Language: `language:(<variants>)` unless "Any".
  - Text: `(title:(<terms>) OR creator:(<terms>))`, with Arabic variant expansion when relevant.
  - Sort: relevance (no sort param), `downloads desc`, or `publicdate desc`.
  - Fields: identifier, title, creator, year/date, downloads. JSON output, paged by page number and rows.
- **File selection**: Files are classified by the metadata `format` field, not the file extension. Openable maps include `EPUB`, `Text PDF`, `Image Container PDF`, `DjVu`, MOBI, FB2, CBZ and plain text. Derivatives such as `DjVuTXT`, `hOCR`, `chOCR`, OCR page indexes, torrents, thumbnails and metadata files are excluded. Download URLs are built from the Item id and the URL-encoded file name, which is often Arabic with spaces.
- **Redirects**: Internet Archive download links redirect to another https host, and KOReader's HTTP stack follows this automatically. No manual redirect handling. If a device fails this, the fallback is to build the direct storage-host URL from the metadata's server and directory fields.
- **Download flow**: confirm the File, check Wi-Fi via KOReader's network manager (deferring until online), then download in a dismissable subprocess to a temporary `.part` file. The parent polls the partial size to drive a progress dialog. On success it renames to the target path, records the entry in the Library and offers to open it in the reader. On failure or cancel it deletes the partial file and offers retry.
- **Settings stored**: download folder (default: an "Archive" folder inside KOReader's home folder), results per page (default 20), Preferred format order (default EPUB > PDF > DjVu), last Search language (default Arabic), last format filter and last sort.
- **UI patterns** (taken from zlibrary.koplugin):
  - Search is an input dialog with button rows (Search, "Language: X ▼", "Format: X ▼", "Sort by: X ▼"). Pickers reopen the dialog, keeping the typed text.
  - Results are a menu subclass that fetches and appends the next Catalog page when the user turns to the last loaded page.
  - Details are a simple text view with one button per File, with no cover in v1.
- **Language of UI**: English strings only, wrapped in gettext so they can be translated later.

## Testing Decisions

- **Good tests** use only the public interfaces of the **Catalog** and the **Library** and check observable behaviour: the request the Catalog sends, and the data it returns; the paths and history the Library produces. They don't touch internals, helper functions or private state. Refactoring internals should never break a test.
- **Catalog tests** (busted, outside KOReader), each with a fake transport that records requests and replays saved real Internet Archive responses:
  - The query includes the right language variants for each Search language. "Any" adds no language clause.
  - Arabic queries are normalized and expanded. Non-Arabic Search languages are left untouched, even for Arabic text.
  - Exclusions, format filters, sort options and paging parameters appear correctly.
  - Search responses parse into Items, with `has_more` computed correctly at the end of the results.
  - Metadata parsing keeps only Openable Files, drops OCR derivatives, orders by Preferred format, URL-encodes Arabic file names, and reports "no downloadable files".
  - Transport errors and malformed JSON become errors, not crashes.
  - Fixtures come from real responses, including an Arabic Item whose PDF has an Arabic name with spaces.
- **Library tests** (busted, outside KOReader), with an in-memory store and a temporary folder:
  - Target paths for Latin and Arabic titles: unsafe characters removed, length trimmed for FAT32, extension correct, missing author handled.
  - History is newest first, capped at 100, and supports removal and clearing.
  - `exists` reflects whether the file is on disk.
- **Not unit-tested**: UI widgets, the download subprocess, Wi-Fi handling and real network calls. These are covered by a manual checklist on the KOReader emulator and on a Kindle. The checklist covers Arabic RTL rendering, https and redirects, large downloads on slow Wi-Fi, cancel, offline handling, and opening after download.
- **Prior art**: there are no tests in this repo yet. zlibrary.koplugin has a test folder for its logic, and KOReader itself uses busted. We follow the same busted style but run without KOReader's runtime.

## Out of Scope

- Login, accounts, borrowing and lending, and DRM-protected Items.
- Media types other than texts (audio, video, software, web archives).
- Automatic query-language detection.
- Covers and thumbnails in results or details.
- Browsing collections, subjects, or "popular" and "recommended" feeds.
- Year, collection or subject filters.
- Full-text and description search.
- Ta marbuta (ة/ه) query expansion.
- Non-English UI translations.
- Mirrors, cookies, plugin self-update, and filing downloads into author or category subfolders.
- End-to-end automated tests inside KOReader.

## Further Notes

- The design follows a grilling session and an investigation of zlibrary.koplugin and KOReader's source (12/18/2026). That investigation found the following:
  - KOReader's HTTP stack handles https directly and follows the Internet Archive's cross-host https redirect.
  - KOReader's preset file-download timeout includes a 60-second total limit, which must not be used for books.
  - File types must be read from metadata `format` values.
- A live query for Arabic texts with the lending exclusions and the Openable-format restriction returned about 694,000 Items. This confirms the exclusions don't over-filter.
- Kindle behaviour (TLS and redirects) still needs a real-device check early on, in the scaffold issue.
- The implementation issues in this folder should be read against this spec. Issue 02 is the Catalog, and history and settings sit on top of the Library seam.
