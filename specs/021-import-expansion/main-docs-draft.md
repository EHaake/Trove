# `021` — text for `main` after the merge

Drafted at T015's close-out (2026-12-22). Apply to `main` once the branch has
merged: `specs/ROADMAP.md`, `DECISIONS.md` and `README.md` are prose and may be
committed straight to `main` (the constitution's documentation exception).
Nothing here is live until then.

**Blanks to fill**, each in angle brackets: `<MERGE DATE>`, and the counts from
the close-out's own `scripts/verify.sh all` run, `<UNIT TESTS>`, `<SUITES>` and
`<UI TESTS>`. This was drafted before that run and before the pre-merge sweep,
so confirm or reword the two clauses that call them done.

Section 3 (two `README.md` lines) wasn't asked of the close-out. It is here
because both lines need the merge date or the word "Shipped", as `020`'s did.

---

## `specs/ROADMAP.md`

### 1. The status table — a new last row, after `020-purchase-provenance`

| `021-import-expansion` | **Shipped** — merged to `main` <MERGE DATE> via [PR #34](https://github.com/EHaake/Trove/pull/34); every task through T015's close-out and the pre-merge sweep done; twenty-two tasks (T001–T022) with thirteen sub-lettered additions, **<UNIT TESTS> unit tests in <SUITES> suites** and **<UI TESTS> UI tests** green at the close-out (the counts are in `tasks.md`). Fifty-three of fifty-four criteria verified with per-criterion records in `spec.md`; **one honest partial named**: criterion 40 (the same Trove ID on a second device, and an imported update reaching it) stays unticked until `specs/SYNC-CHECKS.md` steps 3.13 and 3.14 are run. **The importer reads a sheet as a person keeps it**: columns by name in any order, `$` prices with commas, slash dates, `N/A` as empty, a totals row left out. The person's own 90-item file imports as it is. **And a sheet can now edit the collection**: every export ends in a **Trove ID**, and a re-imported row with one updates its item, on both lists. An empty cell changes nothing, nothing is ever deleted, and a sale is made or undone only in the app. After trying the pop-up, the person asked to see what would change, so a **full review screen** now shows every update with its old and new values, every addition and every skipped row before anything is written. Trove IDs survive Google Sheets, from the person's own re-save; Excel and Numbers are untested. |

### 2. The `021` backlog entry, rewritten as shipped (replaces the whole entry)

- **`021-import-expansion`** (**Shipped <MERGE DATE>** via
  [PR #34](https://github.com/EHaake/Trove/pull/34) — see
  `specs/021-import-expansion/` for the full record) — **the person's
  requirement**: they keep their collection in **Google Sheets as well as in
  the app** and wanted the two to work together. "I want to make it so that
  the file as is would import. That would allow a human readable csv file to
  be maintained in something like google sheets and could be imported into the
  app seamlessly." **What shipped**, on both lists. *Lenient reading*: columns
  found by name in any order, a few of them required and starred in every
  template and export; a leading `$`, `€`, `£` or `¥` and thousands commas;
  slash dates, with the file itself settling month or day first; `N/A` as an
  empty cell; a totals row left out; an unknown column ignored and named. *A
  round trip*: every CSV export ends in a **Trove ID** column. A row whose
  code is known updates that item, a row without one is added, and a code
  nothing here has is added and kept. An empty or unreadable cell never
  changes an existing item, an item missing from the file is left alone, and
  a sale is corrected from a sheet but never made or undone by one. This is
  also how Bought (`020`) is set on a whole collection at once. *A review
  screen*: importing opens a full screen in place of the pop-up, showing each
  updated item's old and new values, each addition and every skipped row,
  with Import and Cancel always in reach; if the collection changes while it
  is open, nothing is written and it shows the new state. **For the specs that
  follow**: `id` is the Trove ID and is not guaranteed unique, so two items can
  share one, and anything that lists or acts on items must cope with that
  (`DECISIONS.md`). A redesign is planned. **Left open**: criterion 40 waits on
  the two-device pass (`specs/SYNC-CHECKS.md` 3.13 and 3.14); Excel and Numbers
  are untested; and a field can be emptied only in the app, since an empty cell
  in a sheet changes nothing, by decision.

---

## `README.md`

### 3. The Status paragraph and the project tree

In **Status**: "Fifteen specs shipped" becomes "Sixteen specs shipped", the
"and" before `020-purchase-provenance` goes, and after that entry's closing
parenthesis, before the full stop:

    , and `021-import-expansion` (merged <MERGE DATE> — your own spreadsheet
    imports as it is, an edited export updates the items it came from, and a
    full screen shows every change before it is written)

In **Project structure**, after the `020-purchase-provenance/` line:

      021-import-expansion/  Shipped — lenient CSV import, updates by re-import, the review screen

---

## `DECISIONS.md` — a new section, after `020`'s

## A sheet you keep by hand, and updating from it (`021`, complete 2026-12-22)

The product decisions are numbered 1–25 (plus the P-items, now decisions) in
`specs/021-import-expansion/spec.md`. This records what reaches beyond that
spec.

- **The Trove ID is `id`, the identifier every row has had since `001`**
  (spec Decision 9; plan §1). Matching a row to an item needed a code that
  survives a spreadsheet. The other shape was a new stored code; `id` was
  chosen as the simpler one, since every row on every device already had it.
  It is written as a UUID, a shape with no number or date in it for a
  spreadsheet to convert.
  So there is no schema change and no migration. What it rests on is
  tested: an edit, a sale and a return never change it, and on an upgrade in
  place the exported codes equalled the ones the old build had stored.
  Matching by name was turned down by the person.
- **Two rows can share one code, and the app has to cope** (spec Decision 18;
  plan R2). CloudKit allows no unique constraint. Importing a backup before
  iCloud has finished downloading is enough to make a pair, on one device.
  Planning found that such a pair would have crashed the app, in the
  dictionary that gathers market figures. That is fixed, and the lists went
  further than the plan expected: SwiftUI drew both rows with the first one's
  content, so rows are now keyed by the store row and a delete removes exactly
  the copy tapped. An import refuses such a code and says why. **The limits
  left**: nothing repairs a pair; an item's page and Copy act on whichever the
  app finds first; and ticking one on a Sell Plan ticks both. **The rule for
  later work**: never build a dictionary that traps on a repeated `id`, and
  never key a list of items by `id` alone.
- **Dates are compared by day** (plan §7). A date typed in the form carries a
  time of day and a date from a sheet is midnight. Compared by instant, every
  row of an untouched export would have read as changed. Text is compared the
  same forgiving way, trimmed and with line endings ignored, so a spreadsheet's
  re-save changes nothing.
- **The import is worked out twice, and what is shown is what is compared**
  (spec Decisions 24 and 25; plan R9 and §14). The file is matched against the
  collection when it is opened and again when Import is tapped. If the two
  differ, nothing is written and the person sees the current state. The first
  version compared counts. The sign-off review of the new screen asked what
  happens when a value changes elsewhere, and a temporary test answered: "1
  updated" was still true, so an older value from the sheet would have
  overwritten a newer one. Now the comparison is over the finished lines on the
  screen, old values included, and those come from the same change set that is
  written. **Its limits**: a change iCloud hasn't delivered can't be seen, and
  no real arrival has been tried, only a forced one.
- **The pop-up became a full screen** (spec Decision 25). Counts were the
  approved design (P9), and a per-item preview was a stated non-goal. Then the
  person tried it: "I can't tell from the UI what was added/modified, etc."
  They were asked, and chose the review screen over leaving it to the redesign,
  knowing it would take longer. It names every item to be updated with its old
  and new values, every addition and every skipped row, with no cap. A failed
  save is said on the same screen, because an alert raised while a full screen
  closes can be lost. After trying that, they asked for rules between items and
  between sections.
- **The boundary widths are retired** (spec Decision 3 and P1; criterion 9).
  From `002` to `020`, older files imported because each shipped column count
  was recorded and accepted. Finding columns by name makes that unnecessary, so
  the arrays and the header gate are gone. The evidence is a test per layout:
  12, 14, 18 and 19 columns for items, 7, 9 and 10 for the wishlist, each with
  no skips and no defaults. New columns still append at the end, by habit now
  and not because the reader needs it.
- **The warning reads the file, not the sync status** (spec Decision 19; plan
  R10). The person first chose a warning "when iCloud is still syncing".
  Planning found the app can't tell: `SyncMonitor` reads as caught up after the
  first batch arrives, so the warning would have been silent exactly when it
  mattered. The person reworded it. It now says how many rows have a Trove ID
  this iPhone doesn't have, and that importing during a first sync adds them
  twice. The accepted cost is that it also shows on a genuine restore.
- **An empty cell never changes anything, and nothing is ever deleted** (spec
  Decisions 10–12). The cost was accepted: a field can't be cleared from a
  sheet. A sale can be corrected from one but not made or undone.
- **What a spreadsheet does to the file was recorded, not assumed** (criterion
  20). The person ran an export through Google Sheets and handed it back.
  Every code survived; Sheets dropped the byte-order mark, the last line ending
  and the `.00` on whole prices. The file is committed untouched and pinned.
  Their own collection file is not in the repository, since it holds serial
  numbers and the repository is public; a sample with invented rows copies its
  shape.
- **What is untested, and waiting.** Two devices (criterion 40, an honest
  partial by the house convention; `specs/SYNC-CHECKS.md` 3.13 and 3.14); a real
  iCloud change landing during a review; the message after a failed save, which
  has never run because a failing save can't be forced; how the screen sounds in
  VoiceOver, or looks with larger text; Excel and Numbers. A scroll while the
  file is read could not be tried, because the read was over too soon. Every
  on-screen check was on a simulator.
