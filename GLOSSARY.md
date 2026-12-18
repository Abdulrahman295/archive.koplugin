# Archive Plugin

A KOReader plugin that lets e-reader users search the Internet Archive and download openly available texts to read on-device.

## Language

**Item**:
A single entry in the Internet Archive, identified by an id, that groups metadata and one or more **Files**. Only text **Items** with a downloadable **File** are in scope.
_Avoid_: Book, result, record

**File**:
One downloadable file belonging to an **Item**, in a specific format and size.
_Avoid_: Format, attachment

**Openable format**:
A **File** format KOReader can read (EPUB, PDF, DjVu, MOBI/AZW3, FB2, CBZ, TXT).
_Avoid_: Supported format

**Preferred format**:
The **Openable format** the user wants pre-selected when an **Item** offers several **Files**.
_Avoid_: Default format

**Open Item**:
An **Item** that can be downloaded directly without login or DRM.
_Avoid_: Free book, public domain book

**Lending Item**:
An **Item** that can only be borrowed under DRM with an account. Out of scope.
_Avoid_: Borrowable book

**Download history**:
The record of **Files** the user has downloaded through the plugin.
_Avoid_: Library, downloads list

**Search language**:
The language the user picks from a list before searching; results are restricted to **Items** in that language. Includes an "Any" choice with no restriction.
_Avoid_: Query language, Language filter
