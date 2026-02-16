# EPUB improvements: chunking, library, position, page view + fusion

## Goals

1. **Chunk content** – Don’t hold the whole book in memory; load and process in small pieces.
2. **Save selected EPUBs** – Store books in app data so they can be reopened without picking again.
3. **Save position + choose start** – Remember last position; support “resume”, “start from beginning”, and “start from chapter”.
4. **E-reader flow** – Normal page view first; tap into fusion (one-word) mode from there.

---

## 1. Chunking strategy

### Problem

- `EpubReader.readBook(bytes)` loads the full EPUB (all HTML) into memory.
- Large EPUBs (e.g. Lord of the Rings) can be 5–10MB+ and blow up memory and parsing time.
- We want to only hold a small portion of content in memory and load more as needed.

### Approach: chapter-grained chunking

- **Don’t use `readBook()` for reading.** Use **`openBook(bytes)`** to get **metadata + chapter refs** only (lightweight).
- **Load one chapter at a time** with **`readChapters([refs[i]])`** when the user needs chapter `i`.
- **In memory at once:**
  - **While book is open:** EPUB bytes + `EpubBookRef` (so we can call `readChapters`). Optional: keep bytes only for “current session” and drop when the user leaves the book.
  - **Content:** Only the **current chapter’s words** (and optionally the next chapter’s words for preload). No full-book list of words.

### Flow

1. **Add/open book:** Read EPUB file from disk → `openBook(bytes)` → `EpubBookRef` + `getChapters()` → list of `EpubChapterRef`.
2. **Page view or fusion:** Need content for chapter `c` → `readChapters([refs[c]])` → get HTML → strip HTML → split into words → keep `List<String> words` for that chapter only.
3. **Advance:** When user moves to next chapter (page flip or fusion reaching end of chapter), load chapter `c+1` the same way, drop chapter `c` words (or keep one previous for “back” if desired).
4. **Fusion mode:** Reader gets a “word stream” that is the current chapter’s words; when `wordIndex` reaches end of list, load next chapter, append (or replace) and continue. So the reader only ever has “current segment” (and maybe “next segment”) in memory.

### Optional: chapter cache on disk

- **First time** a book is opened: optionally run `readBook` once, extract words per chapter, write to app cache (e.g. `bookId/chapter_0.txt`, one word per line). Then **never** hold full book in memory again; only read one chapter file at a time.
- Trade-off: one-time full parse + disk space vs. simpler code and “session-only” full bytes. Can add cache in a later phase.

### Summary

- **Chunking unit:** one chapter (or one chapter’s words).
- **Load:** `openBook` once per “open book” session; `readChapters([ref])` per chapter when needed.
- **Memory:** EPUB bytes + refs while book is open; only current (and optionally next) chapter’s words for content.

---

## 2. Save selected EPUBs (library)

### Behavior

- When the user **picks an EPUB** (file picker): copy the file into **app storage** (e.g. `path_provider` application documents or a subdir like `books/`), with a **stable id** (e.g. UUID or sanitized filename + hash).
- **Persist a “library”** list: e.g. in `shared_preferences` or a small JSON file:  
  `[{ "id", "title", "filePath", "addedAt" }]`.
- **Library screen:** List of saved books (title, optional cover/icon). Tap → open that book (by path + id).
- **Remove from library:** Option to delete from list and optionally delete the file from app storage.

### Implementation notes

- Use **path_provider** (e.g. `getApplicationDocumentsDirectory()`) and copy picked file to e.g. `books/<bookId>.epub`.
- `filePath` in the list = path to that copied file so we can read bytes for `openBook` / `readChapters` without asking the user again.

---

## 3. Save position and where to start

### Position model

- **Per book:** `(chapterIndex, wordIndexInChapter)` or a single **global word offset**.
- Prefer **(chapterIndex, wordIndexInChapter)** so we only load that chapter when restoring; no need to scan from start.
- Persist in e.g. `shared_preferences` keyed by book id:  
  `book_position_<id> = { "chapterIndex": 0, "wordIndex": 42 }`.
- **When to save:** On leaving fusion mode, on closing the book, and/or on a short debounced timer while reading.

### “Where to start” UI

- When opening a book (before showing main content), show a small **start** screen:
  - **Resume** – go to saved position (chapter + word).
  - **Start from beginning** – chapter 0, word 0.
  - **Chapters** – list of chapter titles (from `EpubBookRef` / chapter refs); picking one → start at that chapter, word 0.
- After choosing, store that as “current position” and show page view (or fusion if we add “open in fusion” from here later).

---

## 4. E-reader flow: page view + fusion mode

### Page view (normal e-reader)

- **Content:** One “page” at a time. A page = a chunk of text from the **current chapter** (e.g. fixed word count, e.g. 200–300 words, or by estimated screen height).
- **Navigation:** Prev/next page (and optionally prev/next chapter). Page stays within chapter; at chapter end, “next” can go to first page of next chapter.
- **UI:** Full page of text (scrollable or single screen), toolbar with title, back, and a prominent **“Start fusion”** (or “One-word mode”) button.
- **Position:** Current page = current (chapterIndex, wordIndexInChapter). Saving position uses the start word of the current page (or the last read word in fusion).

### Fusion mode (one word at a time)

- **Entry:** From page view, user taps **“Start fusion”** (or “Fusion” / “One-word mode”). Open the existing **ReaderScreen** (one word, anchor letter, dichoptic colors, WPM slider) starting at the **current position** (e.g. start of current page or saved position).
- **Chunking in fusion:** Reader holds **current chapter’s words**. When the user reaches the end of the list, **load next chapter** (via `readChapters([refs[chapterIndex+1]])`), replace (or append) words, continue. So only one (or two) chapter’s words in memory.
- **Exit:** Back button (or “Done”) returns to **page view** at the **new position** (chapter + word where they left off). Save that position.

### Flow summary

1. **Home** → **Library** → tap book → (optional **Start** screen: Resume / Start / Chapters) → **Page view** at chosen position.
2. **Page view** → read normally; prev/next page; tap **“Start fusion”** → **Fusion (ReaderScreen)** at current position.
3. **Fusion** → one word at a time; when chapter ends, load next chapter; on exit → save position, return to **Page view** at new position.
4. **Position** is always (chapterIndex, wordIndexInChapter); persisted per book id.

---

## 5. Implementation phases

### Phase 1: Chunking + library (no UI change yet)

- Copy picked EPUB to app dir; persist (id, title, filePath) in library.
- Replace “load full book” with: read file from path → `openBook(bytes)` → `getChapters()`; add a **book session** that can `loadChapter(i)` → words for chapter i (using `readChapters`).
- Reader (fusion) still takes a “passage” today; introduce a **streaming word source** (e.g. “current chapter words + load next when at end”) and feed that into the existing ReaderScreen (or a thin wrapper). So fusion mode uses chunked chapter loading.

### Phase 2: Position save/restore + start-from

- Persist (bookId, chapterIndex, wordIndexInChapter) when leaving fusion or closing book.
- On open book: read saved position; show **Start** screen: Resume / Start from beginning / Chapters (list from refs). Then open page view or fusion at chosen position.

### Phase 3: Page view + “click into fusion”

- Add **page view** screen: paginate current chapter (e.g. by word count per page), show one page; prev/next page (and chapter).
- Add **“Start fusion”** button → open ReaderScreen at current (chapter, word), with chunking (load next chapter when needed).
- On exit fusion → save position, pop back to page view at that position.

### Phase 4 (optional): Chapter cache

- On first open of a book, optionally parse full book once, write per-chapter word lists to cache; thereafter use cache for chapter content and avoid holding full EPUB in memory for the session.

---

## 6. Data / types (summary)

| Concept        | Storage / type |
|----------------|----------------|
| Library        | List of `{ id, title, filePath, addedAt }` in prefs or JSON. |
| Book session   | `EpubBookRef` + list of `EpubChapterRef`; method `loadChapter(i) -> List<String> words`. |
| Position       | `{ chapterIndex, wordIndexInChapter }` per book id in prefs. |
| Page           | Derived: from (chapterIndex, wordIndexInChapter) and “words per page” → page index and slice of words. |

---

## 7. Files / modules to add or change

- **Library storage:** e.g. `lib/data/library_storage.dart` – save/load list of books, add/remove by id.
- **Position storage:** e.g. `lib/data/position_storage.dart` – save/load position per book id.
- **Book session / chunking:** e.g. `lib/data/book_session.dart` – holds path, `EpubBookRef`, refs; `loadChapter(i)` returns words for chapter i.
- **Page view screen:** e.g. `lib/screens/page_view_screen.dart` – one page of text, prev/next, “Start fusion” button.
- **Start screen:** e.g. `lib/screens/book_start_screen.dart` – Resume / Start / Chapters; then navigate to page view at chosen position.
- **ReaderScreen (fusion):** Extend to accept a **word source** that can “load more” (next chapter) when at end, and to receive **initial position** (chapter + word). On exit, call back to save position.
- **Home / Library:** Library entry point; open book → (start screen) → page view; from page view, “Start fusion” → ReaderScreen.

This plan addresses chunking, saving EPUBs in app data, saving and selecting position, and the e-reader-style flow with fusion mode.
