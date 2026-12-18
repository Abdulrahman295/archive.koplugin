<div align="center">

# 🏛️ Internet Archive for KOReader

**Search millions of openly available books on the [Internet Archive](https://archive.org) and download them straight to your e-reader.**

Built for Arabic and every other language, with no account and no computer needed.

[![KOReader](https://img.shields.io/badge/KOReader-plugin-1a1a1a?style=flat-square&logo=bookstack&logoColor=white)](https://koreader.rocks)
[![Tested on](https://img.shields.io/badge/tested%20on-v2026.07.1-2f6f4f?style=flat-square)](https://github.com/koreader/koreader/releases)
[![Version](https://img.shields.io/badge/version-0.1.0-blue?style=flat-square)](CHANGELOG.md)
[![Lua](https://img.shields.io/badge/Lua-LuaJIT%202.1-000080?style=flat-square&logo=lua&logoColor=white)](https://luajit.org)
[![Devices](https://img.shields.io/badge/devices-Kindle%20%7C%20Kobo%20%7C%20PocketBook%20%7C%20Android-555?style=flat-square)](#-installation)
[![License](https://img.shields.io/badge/license-AGPL--3.0-orange?style=flat-square)](LICENSE)
[![Unit tests](https://img.shields.io/badge/unit%20specs-104%20passing-brightgreen?style=flat-square)](#-development)

[Features](#-features) •
[Screenshots](#-screenshots) •
[Installation](#-installation) •
[Usage](#-usage) •
[Settings](#%EF%B8%8F-settings) •
[Development](#-development) •
[Troubleshooting](#-troubleshooting) •
[License](#-license)

<br>

<img src="docs/screenshots/results-arabic.png" width="31%" alt="Arabic search results">&nbsp;
<img src="docs/screenshots/details-english.png" width="31%" alt="Book details with download buttons">&nbsp;
<img src="docs/screenshots/reader.png" width="31%" alt="Downloaded book open in KOReader">

</div>

---

## ✨ Features

| | Feature | Details |
|:-:|---|---|
| 🔎 | **Search** | Search by title or author across the Internet Archive's text collection. Results load page after page as you turn. |
| 🌍 | **Search language** | Restrict results to Arabic (the default), English, French, German, Spanish, Persian, Turkish, Urdu, Russian or Italian, or search any language. |
| 🔤 | **Arabic-aware matching** | Diacritics (tashkeel) and tatweel are ignored, and alef (ا أ إ آ) and final yā’ (ي ى) spellings all match, so `الإِمَامُ` also finds `الامام`. |
| 🎚️ | **Filters and sorting** | Narrow results to EPUB, PDF or DjVu; sort by relevance, most downloaded or newest. Your choices are remembered. |
| 📖 | **Book details** | Title, author, year and language, the full scrollable description, and one download button per file with its format and size. |
| ⭐ | **Preferred format** | Put the formats you like first (EPUB > PDF > DjVu by default); the details screen lists them in that order. |
| ⬇️ | **Reliable downloads** | A progress bar you can cancel, Wi-Fi turned on when needed, a retry on failure, a warning before overwriting, and no half-written files left behind. |
| 📚 | **Open right away** | When a download finishes, open the book in KOReader in one tap. |
| 🕘 | **Download history** | Your last 100 downloads: tap to open, re-download a deleted file, hold to remove an entry. |
| ↔️ | **Right-to-left layout** | Arabic titles, labels and metadata read right to left; mixed Arabic and Latin text stays in order. |
| ✋ | **Gesture action** | Bind *Internet Archive search* to any gesture to open the search from anywhere. |

> [!NOTE]
> Only **open** items are offered: books that can be downloaded directly, with no login or DRM. Items the Internet Archive only lends to signed-in users are left out.

## 📸 Screenshots

<table>
  <tr>
    <td align="center" width="33%"><img src="docs/screenshots/search-dialog.png" alt="Search dialog"><br><sub><b>Search</b>: text plus language, format and sort pickers</sub></td>
    <td align="center" width="33%"><img src="docs/screenshots/language-picker.png" alt="Language picker"><br><sub><b>Search language</b>: eleven choices, Arabic first</sub></td>
    <td align="center" width="33%"><img src="docs/screenshots/results-english.png" alt="English results"><br><sub><b>Results</b>: title, publisher/author and downloads</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/results-arabic.png" alt="Arabic results"><br><sub><b>Arabic results</b>: Arabic labels, read right to left</sub></td>
    <td align="center"><img src="docs/screenshots/details-arabic.png" alt="Arabic book details"><br><sub><b>Details</b>: metadata, description, files</sub></td>
    <td align="center"><img src="docs/screenshots/download-progress.png" alt="Download progress"><br><sub><b>Download</b>: progress bar, tap to cancel</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/download-complete.png" alt="Download complete"><br><sub><b>Done</b>: open the book now or later</sub></td>
    <td align="center"><img src="docs/screenshots/download-history.png" alt="Download history"><br><sub><b>Download history</b>: open, re-download, remove</sub></td>
    <td align="center"><img src="docs/screenshots/settings-menu.png" alt="Settings"><br><sub><b>Settings</b>: folder, format order, page size</sub></td>
  </tr>
</table>

## 📦 Installation

1. Download `archive.koplugin-<version>.zip` from the releases page, or build it with `make dist`.
2. Unzip it into KOReader's `plugins` folder on your device, so that you get a folder named `archive.koplugin`:

   | Device | Plugins folder |
   |---|---|
   | Kindle | `/mnt/us/koreader/plugins/` (the `koreader/plugins` folder over USB) |
   | Kobo | `.adds/koreader/plugins/` |
   | PocketBook | `applications/koreader/plugins/` |
   | Android | `koreader/plugins/` in internal storage |

3. Restart KOReader. **Internet Archive** appears in the 🔍 **Search** menu.

<details>
<summary><b>What the folder should look like</b></summary>

```text
koreader/plugins/archive.koplugin/
├── _meta.lua
├── main.lua
└── iarchive/
    ├── arabic.lua  catalog.lua  languages.lua  library.lua
    ├── preferences.lua  settings.lua  transport.lua
    └── ui/
        ├── detailsview.lua  display.lua  downloader.lua  historymenu.lua
        └── resultrow.lua  resultsmenu.lua  searchdialog.lua  settingsmenu.lua
```

</details>

> [!TIP]
> Updating? Replace the whole `archive.koplugin` folder. Your settings and Download history are kept in KOReader's `settings/archive.lua`, outside the plugin folder.

## 🚀 Usage

1. Open the 🔍 **Search** menu ▸ **Internet Archive** ▸ **Search**.
2. Type a title or author. Tap **Language**, **Format** or **Sort by** to change them; the dialog keeps your text.
3. Tap a book in the results for its details, then tap a file button (for example `EPUB · 2.3 MB`) to download it.
4. When it finishes, tap **Open**. The book is saved in your download folder (by default `Archive` in your home folder).

| Where | Action | Result |
|---|---|---|
| Results | Tap 🔍 in the title bar | New search, keeping the last text |
| Results | Turn to the last page | The next page of results loads |
| Progress dialog | Tap outside it | Asks whether to cancel the download |
| Download history | Tap an entry | Opens the book, or offers to download it again if it was deleted |
| Download history | Hold an entry | Remove it from the history |
| Download history | Tap ☰ | Clear the whole history |
| Anywhere | Your gesture | Opens the search (set it in *Gesture manager ▸ General ▸ Internet Archive search*) |

## ⚙️ Settings

**Search** menu ▸ **Internet Archive** ▸ **Settings**:

| Setting | Default | Description |
|---|---|---|
| Download folder | `Archive` in the home folder | Where books are saved; created on first download. Hold to reset. |
| Preferred format | EPUB > PDF > DjVu > MOBI > FB2 > CBZ > TXT | Order of the download buttons on the details screen. |
| Results per page | 20 | How many results each request fetches (5 to 100). |

The search dialog remembers its own choices: **Language** (Arabic), **Format** (Any) and **Sort by** (Relevance).

<details>
<summary><b>Formats KOReader can open</b></summary>

| Family | Internet Archive formats |
|---|---|
| EPUB | EPUB |
| PDF | Text PDF; Image Container PDF (scanned); Additional Text PDF (scanned, with text); Grayscale PDF |
| DjVu | DjVu |
| MOBI | MOBI |
| FB2 | FictionBook |
| CBZ | Comic Book ZIP |
| TXT | Text |

Files in other formats (audio, images, metadata, torrents…) are not shown.

</details>

## 🏗️ Architecture

The plugin is a thin layer of KOReader glue (`main.lua`) over a few deep modules. The modules that hold the logic are plain Lua with injected I/O, so they run in fast unit tests without KOReader.

```mermaid
flowchart LR
    main["main.lua<br/><i>KOReader glue</i>"]
    subgraph ui["iarchive/ui"]
        search[searchdialog]
        results[resultsmenu + resultrow]
        details[detailsview]
        downloader[downloader]
        history[historymenu]
        settingsmenu[settingsmenu]
    end
    subgraph core["iarchive (plain Lua, unit-tested)"]
        catalog["catalog<br/><i>search · item details</i>"]
        arabic[arabic]
        languages[languages]
        library["library<br/><i>file paths · history</i>"]
        prefs["preferences<br/><i>choices + defaults</i>"]
    end
    transport["transport<br/><i>HTTP adapter</i>"]
    settings["settings<br/><i>LuaSettings adapter</i>"]
    IA[("archive.org")]

    main --> ui
    main --> catalog & library & prefs
    catalog --> arabic & languages
    catalog -. injected .-> transport --> IA
    library -. injected .-> settings
    prefs -. injected .-> settings
    downloader --> transport
```

| Module | Responsibility |
|---|---|
| `catalog` | Builds Internet Archive queries (language, format, sort, Arabic spelling variants), parses search results and item metadata, picks the openable files in preferred order. |
| `library` | Safe, unique file names (FAT32- and Arabic-safe, length-capped) and the Download history. |
| `preferences` | Every user choice, validated, with defaults; builds the search query. |
| `transport` | KOReader's HTTP stack: timeouts, redirects, readable error messages, streamed downloads. |
| `ui/*` | Screens. `downloader` runs the transfer in a subprocess so the UI stays responsive. |

The vocabulary (Item, File, Openable format, Preferred format…) is defined in [`GLOSSARY.md`](GLOSSARY.md).

## 🧪 Development

**Requirements:** Linux, `make`, and the [KOReader Flatpak](https://flathub.org/apps/rocks.koreader.KOReader) (`rocks.koreader.KOReader`). Its LuaJIT runs the specs, so no Lua install is needed. `busted` is used instead when installed.

```sh
make check        # syntax check + unit specs (offline, ~1 s)
make e2e          # live archive.org checks inside KOReader (network)
make dist         # dist/archive.koplugin-<version>.zip
```

| Target | What it does |
|---|---|
| `make lint` | Syntax-checks every Lua file. |
| `make test` | Runs the specs in `spec/` against recorded archive.org responses. |
| `make smoke-live` | Real transport and Catalog against archive.org: HTTPS search, a redirected download of an Arabic file name, a readable DNS error. |
| `make ui` | Drives every screen headlessly in KOReader's runtime (34 steps); screenshots in `build/shots/`. |
| `make emulator` | Boots the full KOReader with the plugin installed and checks the menu entry and gesture action. |
| `make screenshots` | Regenerates the images in `docs/screenshots/`. |
| `make clean` | Removes `build/` and `dist/`. |

<details>
<summary><b>Repository layout</b></summary>

```text
.
├── archive.koplugin/        the plugin (this folder is what ships)
│   ├── main.lua             KOReader glue: menus, screens, download flow
│   └── iarchive/            modules (prefixed to avoid clashes on package.path)
│       └── ui/              screens and widgets
├── spec/                    unit specs + recorded archive.org responses (fixtures/)
├── scripts/
│   ├── test.sh              spec runner (busted, or the bundled busted_lite)
│   ├── check_syntax.sh
│   ├── lib/                 busted_lite.lua, check_syntax.lua
│   └── e2e/                 live, UI and full-emulator checks; README screenshots
├── docs/
│   ├── screenshots/         README images (make screenshots)
│   └── agents/              notes for coding agents
├── GLOSSARY.md              domain vocabulary
├── CHANGELOG.md
└── Makefile
```

</details>

## 🔧 Troubleshooting

<details>
<summary><b>"Internet Archive" is not in the Search menu</b></summary>

Check that the folder is named exactly `archive.koplugin` and contains `_meta.lua` and `main.lua` directly (not a nested `archive.koplugin/archive.koplugin`). Restart KOReader after copying.

</details>

<details>
<summary><b>Searches fail with a connection or certificate error</b></summary>

Make sure Wi-Fi is connected and the device's date and time are correct: HTTPS certificates are rejected when the clock is far off, which is common on Kindles after a full battery drain.

</details>

<details>
<summary><b>A download stops with "timed out"</b></summary>

A download only fails when no data arrives for 30 seconds, so large files on slow connections still finish. Tap **Retry**; the partial file is removed, never left behind as a broken book.

</details>

## 🤝 Contributing

Issues and pull requests are welcome. Before opening a pull request:

1. Run `make check`, and `make ui` if you changed a screen.
2. Add or update a spec in `spec/` for any change to `catalog`, `library` or `preferences`.
3. Use the words in [`GLOSSARY.md`](GLOSSARY.md) in code and messages.
4. Write commits in the [Conventional Commits](https://www.conventionalcommits.org) style (`feat(ui): …`, `fix(catalog): …`).

## 🙏 Acknowledgements

- [KOReader](https://github.com/koreader/koreader), the document viewer this plugin extends.
- The [Internet Archive](https://archive.org) and its public [search](https://archive.org/advancedsearch.php) and [metadata](https://archive.org/developers/md-read.html) APIs.
- Icons are glyphs from the [Nerd Fonts](https://www.nerdfonts.com) symbols font bundled with KOReader.

## 📄 License

[AGPL-3.0](LICENSE), the same license as KOReader.

<div align="center"><sub>Not affiliated with the Internet Archive or the KOReader project.</sub></div>
