# 03: Search in a chosen language, with Arabic matching

**What to build:** A reader picks a Search language from a list in the search dialog (names in their own script, "Any" included) and gets results only in that language. Arabic is the first-run default and the last choice is remembered. With Arabic selected, a query matches regardless of hamza/alef/ya spelling, diacritics or tatweel, so "الامام" finds "الإمام".

**Blocked by:** 01

**Status:** resolved

Spec: ../spec.md

- [x] One Search language table holds display names and Internet Archive tag variants (Any, Arabic, English, French, German, Spanish, Persian, Turkish, Urdu, Russian, Italian)
- [x] The search dialog shows "Language: X ▼"; picking a language reopens the dialog and keeps the typed text
- [x] The last Search language persists across restarts; the first-run default is Arabic
- [x] Catalog adds the language clause with all variants; "Any" adds none
- [x] Arabic normalization runs only for the Arabic Search language: strip tashkeel and tatweel, expand alef/hamza and ya/alef-maqsura variants, no ta marbuta expansion
- [x] busted tests cover the language clauses, the normalization and expansion, and that non-Arabic languages leave Arabic text unchanged
- [x] Arabic titles and authors display correctly in results (checked on the emulator)

## Comments

**2026-12-18 (agent):** Implemented.

- Language table: `archive.koplugin/iarchive/languages.lua`. Every tag variant was checked against the live index (all occur; matching is case-insensitive). The details screen now shows readable names ("ara" → "العربية").
- Normalizer: `archive.koplugin/iarchive/arabic.lua`, used only by the Catalog when the Search language is Arabic. Choices the spec left open:
  - The alef of the definite article (ال, وال, بال, فال, كال) is never varied.
  - Ya/alef-maqsura is varied only at the end of a word, the only place ى occurs.
  - A term is capped at 16 spellings. The word-initial alef is varied first, then a final ya, then the other alefs.
- Tests: `spec/catalog_language_spec.lua` (through `Catalog:search` only).
- Emulator check (`scripts/ui_smoke.sh`): Arabic is the first-run default; the picker reopens the dialog with the typed text; the choice is written to `settings/archive.lua`; "الإِمَامُ الطبري" returns 54 results including plain "الامام" spellings, and Arabic rows render right-to-left.
