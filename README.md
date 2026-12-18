<div align="center">

# 🏛️ Internet Archive for KOReader

**Search millions of openly available books on the [Internet Archive](https://archive.org) and download them straight to your e-reader.**

Built for Arabic and every other language, with no account and no computer needed.

[![CI](https://github.com/Abdulrahman295/archive.koplugin/actions/workflows/ci.yml/badge.svg)](https://github.com/Abdulrahman295/archive.koplugin/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/Abdulrahman295/archive.koplugin?style=flat-square)](https://github.com/Abdulrahman295/archive.koplugin/releases/latest)
[![KOReader](https://img.shields.io/badge/KOReader-plugin-1a1a1a?style=flat-square&logo=bookstack&logoColor=white)](https://koreader.rocks)
[![Tested on](https://img.shields.io/badge/tested%20on-v2026.07.1-2f6f4f?style=flat-square)](https://github.com/koreader/koreader/releases)
[![Lua](https://img.shields.io/badge/Lua-LuaJIT%202.1-000080?style=flat-square&logo=lua&logoColor=white)](https://luajit.org)
[![Devices](https://img.shields.io/badge/devices-Kindle%20%7C%20Kobo%20%7C%20PocketBook%20%7C%20Android-555?style=flat-square)](#-installation)
[![License](https://img.shields.io/badge/license-AGPL--3.0-orange?style=flat-square)](LICENSE)
[![Unit tests](https://img.shields.io/badge/unit%20specs-107%20passing-brightgreen?style=flat-square)](#-development)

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

1. Download `archive.koplugin-<version>.zip` from the [latest release](https://github.com/Abdulrahman295/archive.koplugin/releases/latest), or build it with `make dist`.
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
    ├── domain/        arabic.lua  languages.lua
    ├── application/   catalog.lua  library.lua  preferences.lua
    ├── adapters/      settings.lua  transport.lua
    └── ui/            detailsview.lua  display.lua  downloader.lua  historymenu.lua
                       resultrow.lua  resultsmenu.lua  searchdialog.lua  settingsmenu.lua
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

The modules under `archive.koplugin/iarchive/` follow the clean architecture dependency rule: four layers, and dependencies only point inward, toward the domain. `main.lua` is the composition root. It is the only file that knows the adapters, and it hands them to the application and UI modules. `spec/architecture_spec.lua` fails the build if a module requires a layer it must not know.

```mermaid
flowchart TB
    main["main.lua<br/><i>composition root: menus, screen lifetimes, download flow</i>"]

    subgraph ui["ui/ · presentation"]
        direction LR
        search[searchdialog]
        results["resultsmenu<br/>resultrow"]
        details[detailsview]
        downloader[downloader]
        history[historymenu]
        settingsmenu[settingsmenu]
        display[display]
    end

    subgraph adapters["adapters/ · KOReader infrastructure"]
        direction LR
        transport["transport<br/><i>HTTP</i>"]
        settings["settings<br/><i>LuaSettings file</i>"]
    end

    subgraph application["application/ · use cases"]
        direction LR
        catalog["catalog<br/><i>search · Item details</i>"]
        library["library<br/><i>file paths · history</i>"]
        prefs["preferences<br/><i>choices · defaults</i>"]
    end

    subgraph domain["domain/ · pure rules"]
        direction LR
        arabic["arabic<br/><i>spelling variants</i>"]
        languages["languages<br/><i>Search languages</i>"]
    end

    IA[("archive.org")]
    disk[("settings/archive.lua")]

    main --> ui
    main --> application
    main -->|"creates and injects"| adapters
    ui --> application
    ui --> domain
    application --> domain
    catalog -.->|"transport (injected)"| transport
    library -.->|"store (injected)"| settings
    prefs -.->|"store (injected)"| settings
    downloader -.->|"fetch (injected)"| transport
    transport --> IA
    settings --> disk
```

| Layer | Modules | May require | Responsibility |
|---|---|---|---|
| `domain/` | `arabic`, `languages` | nothing | Arabic spelling variants for search; the Search language table and its Internet Archive tags. |
| `application/` | `catalog`, `library`, `preferences` | `domain` | Build queries and parse Internet Archive responses; name downloaded files and keep the Download history; validate the reader's choices. Storage and HTTP are passed in, so all of it runs in unit tests without KOReader. |
| `adapters/` | `transport`, `settings` | `domain`, `application` | KOReader's HTTP stack (timeouts, redirects, readable errors, streamed downloads) and the plugin's settings file. |
| `ui/` | `searchdialog`, `resultsmenu`, `resultrow`, `detailsview`, `downloader`, `historymenu`, `settingsmenu`, `display` | `domain`, `application` | Screens and widgets. `downloader` runs the transfer in a subprocess so the UI stays responsive. |

Dotted arrows are dependencies passed in at runtime by `main.lua`: the inner module only knows the interface it was given (`transport(request)`, `store:get/set`, `fetch(url, path)`), never the adapter module.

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
│       ├── domain/          pure rules: Arabic spelling, Search languages
│       ├── application/     use cases: catalog, library, preferences
│       ├── adapters/        KOReader HTTP transport and settings file
│       └── ui/              screens and widgets
├── spec/                    unit specs + recorded archive.org responses (fixtures/)
├── scripts/
│   ├── test.sh              spec runner (busted, or the bundled busted_lite)
│   ├── check_syntax.sh
│   ├── release_notes.sh     release notes from CHANGELOG.md (used by the release workflow)
│   ├── lib/                 busted_lite.lua, check_syntax.lua
│   └── e2e/                 live, UI and full-emulator checks; README screenshots
├── docs/
│   ├── screenshots/         README images (make screenshots)
│   └── agents/              notes for coding agents
├── .github/                 CI and release workflows, issue and PR templates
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

## 🚢 Releasing

1. Move the *Unreleased* notes in `CHANGELOG.md` under a new version heading, and set the same `version` in `archive.koplugin/_meta.lua`.
2. Commit, then tag and push: `git tag -a v0.2.0 -m "v0.2.0" && git push origin main v0.2.0`.
3. The [release workflow](.github/workflows/release.yml) checks the tag matches `_meta.lua`, runs `make check`, and publishes the release with the plugin zip, `SHA256SUMS` and the changelog notes.

## 🤝 Contributing

Issues and pull requests are welcome. Before opening a pull request:

1. Run `make check`, and `make ui` if you changed a screen.
2. Add or update a spec in `spec/` for any change under `domain/` or `application/`, and keep to the layer rules in [Architecture](#%EF%B8%8F-architecture).
3. Use the words in [`GLOSSARY.md`](GLOSSARY.md) in code and messages.
4. Add a line under *Unreleased* in [`CHANGELOG.md`](CHANGELOG.md) for user-visible changes.
5. Write commits in the [Conventional Commits](https://www.conventionalcommits.org) style (`feat(ui): …`, `fix(catalog): …`).

## 🙏 Acknowledgements

- [KOReader](https://github.com/koreader/koreader), the document viewer this plugin extends.
- The [Internet Archive](https://archive.org) and its public [search](https://archive.org/advancedsearch.php) and [metadata](https://archive.org/developers/md-read.html) APIs.
- Icons are glyphs from the [Nerd Fonts](https://www.nerdfonts.com) symbols font bundled with KOReader.

## 📄 License

[AGPL-3.0](LICENSE), the same license as KOReader.

<div align="center"><sub>Not affiliated with the Internet Archive or the KOReader project.</sub></div>
