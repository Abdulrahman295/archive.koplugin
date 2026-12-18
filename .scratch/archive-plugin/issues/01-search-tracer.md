# 01: Tracer: search Archive and see results

**What to build:** A reader opens Search > Internet Archive (or a bound gesture), types a query, and sees a list of matching Open Items (title, author, year, downloads) from the live Internet Archive. This proves the whole path: plugin skeleton, menu entry, HTTP transport, Catalog search, results menu. Search language is fixed to "Any" for now, and only the first page is shown.

**Blocked by:** None (can start immediately)

**Status:** ready-for-human

Spec: ../spec.md

- [x] Plugin loads in the KOReader emulator with an "Internet Archive" entry in the Search menu and a gesture-bindable search action
- [x] Search dialog accepts a query; an empty query shows a clear message
- [x] Catalog `search` builds a query that includes texts-only, the lending exclusions and the Openable-format clause, with title/creator matching
- [x] Catalog takes an injected transport; busted tests with a fake transport check the outgoing query and the parsing of a saved real response into Items
- [x] Transport errors and malformed JSON surface as an error message, not a crash
- [x] Results menu shows the first page; a no-results message appears when empty
- [x] API calls use KOReader's timeout helper with the large-content timeouts
- [ ] Early check on a real Kindle that a search over https succeeds; result noted in this ticket

## Comments

**2026-12-18 (agent):** Implemented. Everything except the real-Kindle check is done, so this is now `ready-for-human`.

- Plugin: `archive.koplugin/` (`main.lua`, `iarchive/catalog.lua`, `iarchive/transport.lua`, `iarchive/ui/searchdialog.lua`, `iarchive/ui/resultsmenu.lua`). Module folder is `iarchive/` so names can't clash with other plugins on `package.path`.
- Tests: `scripts/test.sh` (busted if installed, else `scripts/busted_lite.lua` on KOReader's LuaJIT). Fixtures in `spec/fixtures/` are saved real responses (18 Dec 2026).
- Live checks: `scripts/smoke_live.sh` runs the real Transport + Catalog inside KOReader's runtime (https search OK on desktop). `scripts/ui_smoke.sh` drives the UI on the dummy video driver and saves screenshots to `.smoke-shots/`.
- Findings from the live API: the `format` field is tokenized (bare `PDF`/`Text` would match every derivative), so the clause lists exact quoted values; the MOBI format value is `MOBI`; terms combine with AND by default.
- Menu flattens newlines, so a result is one paragraph "Title — Author · Year · N downloads", with bidi isolates so Arabic rows keep numbers in order.
- **Still open:** the early https check on a real Kindle. Run a search on the device and note the result here.
