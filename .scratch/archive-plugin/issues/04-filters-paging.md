# 04: Format filter, sort and endless paging

**What to build:** A reader narrows results by format (any, EPUB, PDF, DjVu) and sorts by relevance, most downloaded or newest. Choices are remembered. Scrolling to the last loaded page of results loads the next batch automatically, and the number of results per page can be set.

**Blocked by:** 01

**Status:** resolved

Spec: ../spec.md

- [x] Format and sort pickers appear in the search dialog, keep the typed text, and persist
- [x] Catalog maps format filters to the right Internet Archive format values, and sort options to the right sort parameters
- [x] Catalog sends page and rows, and computes has_more correctly at the end of results
- [x] busted tests cover format, sort, paging and has_more
- [x] Turning to the last loaded page fetches and appends the next page, with a loading message; a failed fetch leaves the list usable
- [x] Results per page is settable (default 20) and persists

## Comments

**2026-12-18 (agent):** Implemented.

- Catalog: format filter (EPUB → `EPUB`; PDF → `"Text PDF" OR "Image Container PDF"`; DjVu → `DjVu`; any → every Openable format), sort (`downloads desc`, `publicdate desc`, none for relevance), `page`/`rows`. Tests: `spec/catalog_filters_spec.lua`.
- `has_more` is also false when a page comes back empty, whatever `numFound` says, so endless paging can't loop.
- Results menu (`archive.koplugin/iarchive/ui/resultsmenu.lua`): arriving on the last loaded page fetches the next batch, with a "Loading more results…" message. With a small per-page value a batch can fit on the current screen page, so it keeps fetching (at most 5 times) until a next page exists. Menu's wrap from the last page to the first is replaced by loading more. A failed fetch shows the error and keeps the list as it was; turning the page again retries.
- Results per page: plugin menu item with a 5–100 spinner, default 20, saved as `per_page`. Issue 07 may move it into a Settings submenu.
- Emulator check: pickers keep the typed text and persist; a PDF-only search by downloads returns 137 results and pages correctly; a failed fetch leaves the list usable.
