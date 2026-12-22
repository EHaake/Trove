# 021 — Import Expansion

**Status**: **Complete** (2026-12-22, the close-out) — criteria 1–39 and 41–54
are verified, each with its record under **Acceptance criteria**; criterion 40
(sync to a second device) is unticked, an honest partial, until the two-device
pass in `specs/SYNC-CHECKS.md`. **Approved** (2026-10-07) — written with the
person in this spec session and approved at their reading of the first Draft. The Decisions
record below holds every product decision they made in the conversation;
the **P-items** were Claude Code's proposals and are decisions now, approved
with the Draft, as in earlier specs. **Amended 2026-10-08 during planning**
(Decisions 17–23): six things planning and its sign-off review surfaced,
each put to the person and answered by them; the amended passages are
marked inline. **Amended again 2026-10-09** (Decision 19 reworded, Decision
24 added): the still-syncing warning as first decided could not be built —
the app cannot tell that iCloud has finished — so the person chose a
warning about what the import is about to do instead. **Amended a third time
2026-12-21, after the person tried Phase 3** (Decision 25): the confirmation
becomes a full review screen that shows what each update changes. **And a fourth
time 2026-12-22**, after they tried that screen: rules between items and between
sections (criterion 54).

Authored in a Claude Code spec session of its own, per `CLAUDE.md`'s model
policy (Opus profile, the session raised to high effort for the spec
conversation).

**Depends on**: `001-core-inventory` (`Item`, `WishlistItem`),
`006-mark-as-sold` and `014-sold-side-parity` (the sale columns and what
selling means), `009-sell-plan-list` (why selling stays the app's own
action), `011-data-export` (the CSV layouts and their append-only growth
rule), `012-data-import` (the importer this spec loosens and extends),
`013-settings-menu` (the templates), `020-purchase-provenance` (the
`Bought` and `Looking For` columns, Very Good). It adds no outside service.

## Summary

Today the importer reads one thing: Trove's own template, exactly. A
spreadsheet a person actually keeps — columns in their own order, prices
written `$3,179.95`, dates written `5/1/2025`, `N/A` where there is no
serial number, a totals row at the bottom — is refused at the header before
a single row is read. And import only ever *adds*: there is no way to
change many items at once by editing a sheet.

This spec does two things, on both lists.

**It reads a human-kept sheet as it is.** Columns are found by their names,
in any order; only a few are required, and the template and every export
mark those with a star. Prices may carry a currency symbol and thousands
commas. Dates may be written `5/1/2025`. `N/A` means empty. A totals row is
recognised and left out. A column the app doesn't know is ignored, and the
confirmation says so.

**It makes the sheet a way to edit the collection.** Every export carries
one more column, **Trove ID**, holding each item's own code. Re-import a
file and a row with a code **updates** that item; a row without one is
**added**. Nothing is ever deleted by an import, and an empty cell never
changes anything.

The person's own file, `My-Gear.csv` — 90 items, ten columns, 13 `N/A`
serial numbers, a totals row — imports as it is: 90 items added, nothing
skipped, nothing defaulted.

## What and why

The person keeps their collection in Google Sheets as well as in the app,
and wants the two to work together. In their words (2026-10-06): "I want to
make it so that the file as is would import. That would allow a human
readable csv file to be maintained in something like google sheets and
could be imported into the app seamlessly." And their example for the
second half: to change many items at once, export the full collection,
edit it in Google Sheets, and re-import it — updating the items that
already exist and adding any that are new.

`012` chose a rigid template on purpose and recorded column mapping as the
likely next step "once real-world friction with the rigid template is
observed". This is that friction, observed on the first real sheet. The
answer here is not a mapping screen: it is a reader that accepts Trove's
own column names wherever they appear and the ordinary ways a spreadsheet
writes a price and a date.

**How the two halves fit together for a sheet kept by hand.** A hand-kept
sheet has no Trove IDs, so its first import adds everything — and so would
a second import of the same file, exactly as today. After that first
import the working file is the app's export: it has every column and every
item's ID, so edits made to it in Sheets come back as updates. This is the
one thing a person has to know, and the reference doc says it first.

## Core behavior

### Finding the columns

- The first row is the header. Each column is recognised by its **name**,
  not its position: the names are Trove's own (`Name`, `Category`,
  `Purchase Price`, … — the list in `docs/csv-reference.md`), compared
  ignoring upper and lower case, spaces around the name, and a trailing
  star. `purchase price`, `Purchase Price` and `Purchase Price *` are the
  same column.
- Columns may come in **any order**, and any column that is not required
  may be **left out**. A column that isn't there behaves exactly like a
  column whose every cell is empty — with one difference in how it is
  reported *(amended 2026-10-08, Decision 17)*: where a new item would
  take a counted default (`Desire to Keep`, `Condition`), a wholly missing
  column is said **once**, in a line of its own, and is not added to the
  count of cells using a default. That count stays for cells that were
  actually blank or unreadable.
- **Required columns.** A file for the Items screen must have `Name`,
  `Purchase Price` and `Purchase Date`. A file for the Wishlist must have
  `Name` and `Estimated Cost`. A file missing any of them is refused —
  nothing is imported — and the alert names the missing columns.
- **Columns the app doesn't know** — `Mount`, `Insured`, a misspelled
  `Purchse Price` — are ignored, and the confirmation lists them by name,
  so a misspelling is noticed before anything is written. (A misspelled
  *required* column is caught by the rule above.)
- **The same column twice** refuses the file, naming the column — there is
  no safe guess about which one is meant.
- A wishlist file offered to the Items screen, or the reverse, is still
  recognised and the alert still points to the right screen.
- Every file an earlier Trove exported still imports. Those files have the
  required columns, so they pass the same rules with no special case.

### Prices

A price is read as its number. A leading currency symbol (`$`, `€`, `£`,
`¥`), any spaces after it, and thousands commas are dropped: `$3,179.95`
and `$ 3,179.95` are 3179.95 *(the space: amended 2026-10-08, Decision
22)*, `500` is 500. The symbol **never sets the currency** — the `Currency` column does,
and without one the item is `USD`, as today. A European-style `1.250,00`
is still not read, because it can't be told from `1,250.00` safely; nor is
a negative amount, an amount in brackets, or a number followed by text.
Those are unreadable, and are treated as an unreadable price is today.

### Dates

`2026-03-09` reads as it always has. A date written with slashes and a
four-digit year — `5/1/2025`, `05/01/2025` — is also read, and **the file
decides** whether the month or the day comes first: if any date in the
file has a number above 12 in one position (`12/28/2025`), that settles
the order for every slash date in the file. If no date settles it, the
phone's region setting does, and the confirmation says which order was
used. If the file contradicts itself — one date only works month-first,
another only day-first — the phone's region is used and the dates that
don't fit it are unreadable.

### N/A

A cell that says `N/A` — in any casing, or the `#N/A` a spreadsheet shows
for a failed lookup — is an **empty cell**, in any column. So `N/A` in
Serial Number is no serial number, in Current Value is not yet valued, in
Year is no year.

### Totals rows

A row is a **totals row** when it has no name (or its name is `Total`,
`Totals`, `Subtotal` or `Sum`), no Trove ID, and every other filled cell
is an amount in a money column — cells under a column the app doesn't
know are not looked at, here as everywhere *(clarified 2026-10-08,
Decision 23)*. It is left out wherever it sits in the
file, and the confirmation says so in one plain line — it is not listed
among the skipped rows, because nothing is wrong with it. Blank rows
between groups are ignored silently, as they are today.

### Every item has a Trove ID

Each owned item, sold item and wishlist entry has one code of its own. It
is the same on every device, it never changes, and it is never shown in
the app. Its only job is the `Trove ID` column:

- Every CSV export writes it, as the **last** column on both layouts.
- The templates carry the column, empty.
- It is a code, not a number: it must come back from Google Sheets, Excel
  and Numbers exactly as it left.

### Re-importing: added, updated, unchanged

For each row, the app looks at its `Trove ID` cell:

- **Empty** (or no such column): the row is a **new** item. No attempt is
  made to match it by name or anything else — `012`'s "no duplicate
  detection" stands for rows without an ID.
- **A code that belongs to an item in this list**: the row **updates**
  that item. Renaming it in the sheet is just an update to its name.
- **A code that matches nothing** — the item was deleted, or the file is
  being restored onto an empty phone: the row is a **new** item that
  **keeps the code from the file**, so importing the same file again
  updates it rather than adding another copy.
- **A row identical to its item** changes nothing and is counted as
  unchanged.
- **Two or more rows carrying the same code**: **none of them is
  applied.** They are listed with the hint to clear the Trove ID cell on
  the row meant as a new item. An update can't be undone, so the app
  doesn't guess which row is the original.
- **Something in the Trove ID cell that isn't a code**: the row is a new
  item with a fresh ID, and it is counted like any other unreadable cell.
- **A code that belongs to something on the other list** — an Items row
  carrying a wishlist entry's ID, or the reverse, usually a row pasted
  across sheets: the row is **left out and listed** with that reason
  *(amended 2026-10-08, Decision 20)*.
- **A wishlist row whose code belongs to an entry already marked as
  bought**: the row is **left out and listed** as already bought, and the
  bought entry is untouched *(amended 2026-10-08, Decision 21)*.
- **A code that more than one item in the app carries** (see Sync, below):
  the row is **left out and listed** with that reason; the app does not
  guess which copy is meant *(amended 2026-10-08, Decision 18)*.

**Nothing is ever deleted.** An item that is in the app and not in the
file is left exactly as it is. Exports can be partial — owned only, a
filtered list — so a missing row never means "delete this".

### What an update changes

**An empty cell never changes anything.** Only a filled, readable cell in
a column the file has updates the item. So:

- A filled cell that differs from the item replaces that one value: name,
  category (the item moves), prices, currency, dates, place, desire,
  condition, notes, serial number, Reverb product, year, Bought / Looking
  For.
- An empty cell, an `N/A`, or a missing column leaves the item's value as
  it is. A field can't be *cleared* from a sheet; that is done in the app.
- An **unreadable** cell (`abc` for a price) also leaves the value as it
  is, and is counted so the sheet can be fixed.
- A row with a matching ID and an empty Name updates everything else and
  keeps the name.
- **Never touched by any import**: photos, sell plans and what is on them,
  the item's place in your custom order, market figures fetched from
  Reverb, and anything else that isn't a column.
- An updated item stays where it is in custom order. New rows still append
  at the end, in the file's order.

The defaults of `012` are for **new** rows only: a new row with an empty
or unreadable price gets `0.00`, a date gets today, and so on, counted as
today. An update never fills in a default.

### Sold status stays in the app

Selling touches sell plans and their records, so an update can't do it.

- A row that **adds** an item may still arrive already sold, as today.
- A row that updates an item **already sold** may correct its sale date,
  price, place and note.
- A row that updates an item **you still own** and has the sale columns
  filled updates everything else; the sale cells are left unused and the
  confirmation says how many rows that was.
- Emptying the sale cells of a sold item changes nothing — an empty cell
  never does — so a sheet can't un-sell anything either.

### The confirmation

Still one step before anything is written, and Cancel still leaves
everything untouched. It now says:

- how many items will be **added**, how many **updated**, and how many
  rows are **unchanged**;
- the skipped rows, by spreadsheet row number with a reason — the first
  five, then "and N more" — now including rows that share a Trove ID;
- how many cells were unreadable and will use a default (new rows) or be
  left as they are (updates);
- any columns that were not recognised, by name;
- a line for a totals row left out;
- a line for sale cells left unused on items still owned;
- the date order, when the phone's region had to decide it;
- a line for each optional column that is missing and would give new
  items a default *(amended 2026-10-08, Decision 17)*;
- when at least one row would be **added keeping a Trove ID from the
  file** — a code this iPhone doesn't have — a warning saying how many,
  and that if iCloud is still bringing the collection down, importing now
  adds them a second time *(amended 2026-10-09, Decision 19)*. It is shown
  on a genuine restore too, where the person simply goes ahead;
- when any item will be updated, that **an update can't be undone**.

If nothing would be added or updated, it is informational only.

*(Added 2026-10-09, Decision 24.)* If the collection changes between the
confirmation appearing and Import being tapped — iCloud delivering items
meanwhile — so that the numbers shown are no longer true, **nothing is
written**: the confirmation is shown again with the current numbers and a
line saying the collection changed.

### The review screen

*(Added 2026-12-21, Decision 25. It replaces the pop-up; everything "The
confirmation" above says is still said, here.)* Trying the pop-up, the
person could not tell what an import was about to add or change, and it was
a dense wall of dim text. A full screen now takes its place, on both lists:

- **Updated**: each item that will change, by the name it has in the app
  now, and under it every field that will change with its **old and new
  value**. A field that was empty says so rather than showing a blank. Text
  such as notes is shown whole, old and new, not cut short.
- **Added**: each new item, by name.
- **Skipped**: every row left out, by spreadsheet row number with its
  reason. All of them: "the first five, then and N more" was the pop-up's
  limit and goes.
- **Notes**: every other line the confirmation carries — unreadable cells,
  missing and unused columns, the totals row, unused sale details, the date
  order.
- **The unknown-Trove-IDs warning sits at the top, with the counts**, not
  under Notes: below the ninety names of a restore it would be missed.
  *(Placed there 2026-12-21 by Claude, not decided by the person; easily moved.
  They are asked to look at it at the Phase 3b pause.)*
- The counts lead, unchanged rows among them; unchanged rows are counted,
  not listed. **"Updates can't be undone."** is shown whenever anything
  will be updated.
- Items appear in the file's order. A part with nothing in it isn't shown.
- **Import** and **Cancel** are both always in reach, however long the list.
  Nothing is written until Import; Cancel writes nothing. With nothing to
  add or update there is no Import, only a way to close.
- If the collection changes while it is open so that **anything shown would
  differ** — an old value included, not only a count — Import writes nothing
  and the screen shows the current state with the "collection changed" line
  (Decision 24, now covering what this screen shows).
- A file that can't be imported at all still gets its alert; there is
  nothing to review.

Nothing marks items in the list after the import: that was the person's
first thought, and they chose this screen instead.

### Export and templates

- The template and every CSV export write a star after each required
  column's name: `Name *`, `Purchase Price *`, `Purchase Date *`; on the
  wishlist `Name *`, `Estimated Cost *`.
- `Trove ID` is appended as the last column of both layouts (items 20
  columns, wishlist 11).
- Nothing else about what export writes changes: plain numbers,
  `yyyy-MM-dd` dates. A file Trove wrote still reads back exactly.
- A copy of the app from before this spec **will not read** a file written
  after it. Files move forward, not back.
- The PDF is unchanged.

### Sync

The Trove ID is the same on every device, including for everything that
existed before this update — two devices must never give one item two
different codes. Importing on a device that hasn't finished syncing can
add an item the other device already has; that is true of import today
and is stated, not solved.

*(Amended 2026-10-08, Decisions 18 and 19.)* Because a row that matches
nothing keeps its code, that old caveat has a new consequence, and it
takes only one device: a freshly installed phone looks empty until iCloud
finishes, and a backup imported then leaves every item present **twice
with the same Trove ID** once sync catches up. Three things follow. The
app must work normally with two items sharing a code — every screen
loads, and deleting one copy removes exactly that one. A later import
never updates a row whose code two items carry; it lists the row and says
why, and deleting one copy in the app clears it. And the confirmation
warns beforehand. The app **cannot know** that iCloud has finished — it
reads as caught up once the first batch lands, however much is still on
its way — so the warning is not about sync state; it is about the import:
it appears whenever rows would be added keeping a code this iPhone
doesn't have *(reworded 2026-10-09, Decision 19)*.

## Copy

Proposed wording; the plan may adjust it for fit, not for meaning.

- Missing required columns: "This file is missing **Purchase Price** and
  **Purchase Date**. Trove needs the columns marked * in the template.
  Nothing was imported."
- Counts: "**90 items** will be added." / "**12 items** will be updated
  and **3** added. 75 rows are unchanged."
- Unknown columns: "Not used: **Mount**, **Insured**."
- Totals row: "Row 108 looks like a totals row and was left out."
- Same ID: "rows 14 and 15 — same Trove ID. Clear the Trove ID on the row
  that's a new item."
- Sold status: "3 rows have sale details for items you still own. Mark
  them sold in the app."
- Date order: "Dates read as month/day/year, from this iPhone's region."
- Updates: "Updates can't be undone."
- Missing column: "No Condition column — new items will be Excellent."
- Unknown codes: "90 rows have a Trove ID this iPhone doesn't have yet.
  If iCloud is still bringing your collection down, wait — importing now
  adds them a second time."
- Changed meanwhile: "Your collection changed while this was open. Check
  the numbers again."
- Other list: "row 9 — its Trove ID belongs to the other list."
- Already bought: "row 9 — already bought."
- Shared code: "row 9 — its Trove ID matches more than one item."

## Design requirements

- The confirmation has more to say than an alert was built for. It stays a
  single confirm-or-cancel step; if an alert can't hold it legibly, it
  becomes a sheet in the app's own style with the same two actions (the
  destructive-colour rule doesn't apply — nothing is deleted).
  *(Superseded 2026-12-21, Decision 25: it is a full screen.)*
- The review screen uses the app's current design system and stays simple;
  a redesign follows and will restyle it. Its text meets the contrast the
  app holds its own text to, in light and dark — the alert's did not.
- No new menu item or setting, and no new screen but the review screen
  *(amended 2026-12-21)*. Import and the templates stay where they are.

## Acceptance criteria

**Reading a sheet as it is**

1. [x] A file shaped like the person's sheet — the ten columns in their
   order, `$` prices with commas, `M/D/YYYY` dates, `N/A` serial numbers,
   blank rows between groups, three blank rows and a totals row at the
   end — imports into the Items screen with every item row added, nothing
   skipped, no defaults counted, and one totals-row line.
   *Verified by*
   `ImportSheetTests.theHandKeptFixtureReadsWholeWithNoSkipsAndNoDefaults` and
   `.theFixturesCellsReadAsTheyShould`, on `docs/samples/items-hand-kept.csv`,
   invented rows in the sheet's shape; and
   `DocsSampleTests.theHandKeptSheetAddsEveryRowEachTimeAndCarriesNoWarning`,
   which adds all 24.
2. [x] The person's own `My-Gear.csv`, imported on a device at the
   walkthrough, adds 90 items; the 13 `N/A` serial numbers arrive empty;
   `0185654` keeps its leading zero; the Alienware monitor's value is 500.
   *Verified by* the person and the device pass, both on a simulator, not a
   phone. The person, 2026-12-21: "Importing My-Gear with nothing imported 90
   items". They didn't mention the other three, so the device pass (2026-12-22)
   imported the file again and compared an export of the result with it by
   script: the 13 `N/A` serial numbers empty, `0185654` with its zero, the
   Alienware monitor at 500, nothing skipped, and row 108 left out as a totals
   row.
3. [x] Columns are found by name in any order: the same rows with the
   columns shuffled import to identical items.
   *Verified by* `ImportSheetTests.shuffledColumnsGiveEqualRows` and
   `ImportColumnsTests.aShuffledHeaderGivesEachNameItsNewPosition`.
4. [x] Header names match regardless of case, surrounding spaces and a
   trailing star.
   *Verified by* `ImportColumnsTests.caseSpacesAndAStarAreOneColumn` and
   `.aStarredRequiredHeaderMatches`. Shown able to fail: with the star kept, it
   went red.
5. [x] An Items file missing `Name`, `Purchase Price` or `Purchase Date`,
   or a Wishlist file missing `Name` or `Estimated Cost`, imports nothing
   and the alert names every missing required column.
   *Verified by*
   `ImportColumnsTests.everyMissingRequiredNameIsReportedInSchemaOrder`;
   `ImportCopyTests.theThreeFailureSentences`; and
   `ImportWholeFileFailureTests`, which finds both lists' stores empty
   afterwards.
6. [x] A file with only the required columns imports; every other field
   takes what a blank cell gives it today.
   *Verified by*
   `ImportSheetTests.aRequiredOnlyFileTakesTheBlankDefaultsAndCountsNoneForMissingColumns`
   and `.aRequiredOnlyWishlistNamesBothMissingColumnsAndCountsNoDefaults`.
7. [x] An unrecognised column is ignored, its cells affect nothing, and
   the confirmation names it. Several are all named.
   *Verified by* `ImportColumnsTests.unknownNamesAreListedOnceInFileOrder`;
   `ImportCopyTests.theFileLevelLinesAndTheirSingulars`; and
   `ImportSheetTests.aSumUnderAnUnknownColumnIsStillATotalsRow`. The review
   screen names them under Notes; the UI test reads "Not used: Shelf." there.
8. [x] A file with the same recognised column twice imports nothing and
   the alert names the column.
   *Verified by* `ImportColumnsTests.aRecognisedNameTwiceIsADuplicate`,
   `ImportCopyTests.theThreeFailureSentences` and `ImportWholeFileFailureTests`.
9. [x] Every layout an earlier Trove exported (items at 12, 14, 18 and 19
   columns; wishlist at 7, 9 and 10) still imports with zero skips and
   zero defaults.
   *Verified by* `ImportLayoutTests`, both its tests: each of the seven layouts
   through the live reader, no skips, no defaults. The 19- and 10-column files
   are byte copies of the samples as `020` left them.
10. [x] A wishlist file offered to the Items screen, and the reverse, is
    recognised as the other list's file in the alert.
    *Verified by*
    `ImportColumnsTests.theOtherListsHeaderIsWrongListAtEveryShippedLayout` and
    `ImportCopyTests.theWrongListMessageNamesTheOtherList`; seen on the
    simulator (T022): the alert, and no review screen.
11. [x] Prices: `$3,179.95`, `€1,250`, `£99.5`, `¥500`, `1,250.00` and
    `500` read to the exact cent; the symbol does not change the item's
    currency; `1.250,00`, `-5`, `(5.00)`, `1,25` and `500 USD` are
    unreadable.
    *Verified by* `ImportGrammarTests.symbolsGroupsAndBareFormsReadToTheCent`
    and `.otherPriceShapesAreUnreadable`;
    `ImportSheetTests.aPriceSymbolNeverSetsTheCurrency`.
12. [x] Dates: `yyyy-MM-dd` reads as before. In a file where any slash
    date has a number above 12 in one position, every slash date is read
    in that order — month-first and day-first files each shown.
    *Verified by* `ImportGrammarTests.isoReadsAsBeforeWithAndWithoutAnOrder`,
    `.aDateAboveTwelveInTheSecondPlaceSettlesMonthFirstForTheWholeFile` and
    `.aDateAboveTwelveInTheFirstPlaceSettlesDayFirstForTheWholeFile`;
    `ImportSheetTests.theSlashOrderComesFromEveryDateNotTheFirst`.
13. [x] Dates: in a file where no date settles the order, the phone's
    region decides and the confirmation states the order used; in a file
    that contradicts itself, the region decides and the dates that don't
    fit are unreadable. A two-digit year is unreadable.
    *Verified by*
    `ImportGrammarTests.aFileThatDoesNotSettleTheOrderTakesTheRegionsAndSaysSo`,
    `.aFileThatContradictsItselfTakesTheRegionsOrder` and
    `.otherSlashShapesAndImpossibleDatesAreUnreadable`;
    `ImportSheetTests.theRegionDecidesOnlyWhenTheFileCannot`; and
    `ImportCopyTests.theFileLevelLinesAndTheirSingulars` for the line that
    states the order.
14. [x] `N/A`, `n/a` and `#N/A` read as an empty cell in every column: no
    serial number, not yet valued, no year; in a required cell of a new
    row, the same default and count as a blank one; in Name, the row is
    skipped as nameless.
    *Verified by* `ImportGrammarTests.notApplicableIsBlank` and
    `.otherPlaceholdersAreNotBlank`;
    `ImportSheetTests.notApplicableReadsAsAnEmptyCellInEveryColumn`.
15. [x] A totals row — no name or a name of `Total`, `Totals`, `Subtotal`
    or `Sum`, no Trove ID, every other filled cell (under a column the
    app knows) an amount in a money column — is left out anywhere in the file, with one line in the
    confirmation and no entry in the skipped list. A nameless row with
    anything else filled is still skipped as nameless.
    *Verified by*
    `ImportSheetTests.totalsRowsAreLeftOutAnywhereLabelledOrNotAndNeverSkipped`,
    `.aSumUnderAnUnknownColumnIsStillATotalsRow`,
    `.aTotalsShapedRowWithAnythingElseFilledIsNotATotalsRow` and
    `.aTotalsShapedRowWithATroveIDIsANamelessRowThatIsKept`.
16. [x] The wishlist reads by all of the rules in 3–15 against its own
    columns.
    *Verified by*
    `ImportSheetTests.aHandWrittenWishlistSheetImportsEveryRowWithNoDefaults`
    (columns out of order, `$` prices, slash dates, `N/A`, an unknown column, a
    totals row), `.wishlistTotalsRowsAreLeftOutAndNamelessRowsSkipped` and
    `.wishAsNewCountsEachRowsDefaultsAsTheLiteralsPin`; the wishlist halves of
    `ImportColumnsTests`, `ImportLayoutTests` and `ImportWholeFileFailureTests`.

**Trove ID and export**

17. [x] Every owned item, sold item and wishlist entry has a Trove ID,
    including everything that existed before the update; it does not
    change across relaunches or edits.
    *Verified by* a simulator upgrade in place (the device pass, 2026-12-22):
    `main`'s build made two items, one sold, and a wanted entry; this build,
    installed over it, exported all three with a well-formed code, all different
    and equal to the `id` `main` had stored; after a relaunch the exports were
    byte-identical. Edits, sales and returns: `anEditLeavesTheTroveIDAsItWas` on
    both forms, `ItemSaleStoreTests.markThenReturnLeavesTheTroveIDUnchanged`,
    and `TroveIDTests.aCodeAssignedBeforeInsertIsWhatASecondContextReadsBack`.
18. [x] Every CSV export — owned, sold, owned and sold, wishlist, Export
    All — writes `Trove ID` as its last column with each row's code, and
    stars the required columns' names. The templates have the same header
    and no rows.
    *Verified by*
    `ExportSchemaTests.headerRowsStarTheRequiredNamesAndEndInTheTroveID` and
    `.aRowEndsInItsTroveIDOrInAnEmptyCell`. The five exports:
    `theThreeScopesPartitionTheRecordFromANarrowedSoldSide` (owned, sold, both),
    the wishlist's `exportedRowsAreTheVisibleItemsInVisibleOrder`, and
    `SettingsViewModelExportTests.theCSVPairIsBothListsWholeInCustomOrderInOneCall`.
    The templates:
    `ImportSchemaTests.theTemplatesEndInTheTroveIDAndImportAsNoRows`.
19. [x] A Copy of an item, and an item made by Mark as bought, has a new
    Trove ID of its own.
    *Verified by* `theCopyHasANewTroveID` in `ItemDuplicationTests` and
    `WishlistDuplicationTests`;
    `WishlistPurchaseStoreTests.theBoughtItemHasATroveIDOfItsOwn`.
20. [x] The code survives a spreadsheet: an export opened and re-saved as
    CSV keeps every Trove ID readable and matching. (The person's
    walkthrough does this in Google Sheets; a recorded re-saved file pins
    it in the tests.)
    *Verified by* `DocsSampleTests.everyTroveIDSurvivesGoogleSheets`,
    `.googleSheetsChangedOnlyWhatTheREADMESays` and
    `.theGoogleSheetsResaveAfterItemsFullChangesNothing`, on the person's own
    re-save of `items-full.csv`, committed as they returned it. **Google Sheets
    only; Excel and Numbers untested.** The recording also has no serial number
    that starts with a zero.
21. [x] The PDF is unchanged.
    *Verified by* `ExportSchemaTests.noPDFFieldCarriesTheTroveID`. The suites
    that test the PDF itself (`PDFComposerTests`, `PDFComposerStockTests`) pass
    unedited.

**Re-importing**

22. [x] **Round trip**: a full export re-imported unchanged adds nothing,
    updates nothing, and reports every row as unchanged.
    *Verified by* `anUntouchedExportReimportsAsUnchanged`, one on each list, a
    sold item included, every stored value compared before and after.
23. [x] A row whose Trove ID belongs to an item updates that item from its
    filled, readable cells: name, category, purchase price, currency,
    purchase date, place, current value, desire, condition, condition
    notes, serial number, notes, Reverb product, year and Bought each
    shown changing. The confirmation counts it as updated.
    *Verified by*
    `ItemListViewModelCommitTests.theFifteenFieldsChangedInAFileLandOnTheItem`,
    read back from the store through a second connection, and
    `ImportUpdateTests.eachItemFieldChangedAloneYieldsExactlyThatField`.
24. [x] An empty cell, an `N/A`, and a column missing from the file each
    leave the item's value as it was — shown for an optional field
    (serial number), for a required one (purchase date) and for Current
    Value.
    *Verified by* `emptyUnreadableAndNACellsLeaveTheStoredValues` and
    `columnsMissingFromTheFileLeaveTheStoredValues`, on both lists' stores;
    `ImportUpdateTests.anEmptyCellYieldsNothingInAnyColumn`.
25. [x] An unreadable cell on an update leaves the value as it was and is
    counted; no default is ever written onto an existing item.
    *Verified by* `ImportUpdateTests.anUnreadableCellYieldsNothingAndCountsOnce`
    and `ItemImportStoreTests.emptyUnreadableAndNACellsLeaveTheStoredValues`.
26. [x] A matching row with an empty Name updates the rest and keeps the
    name.
    *Verified by*
    `ItemImportStoreTests.aMatchedRowWithNoNameUpdatesTheRestAndKeepsTheName`.
27. [x] A row with no Trove ID is added as new even when an item with the
    same name exists; importing an ID-less file twice makes two copies.
    *Verified by*
    `ItemImportStoreTests.aRowWithNoTroveIDIsAddedBesideAnItemOfTheSameName` and
    `ItemListViewModelCommitTests.committingTheSameFileTwiceDuplicatesEveryRow`.
28. [x] A row whose Trove ID matches nothing is added as a new item that
    carries that ID; importing the same file again updates it and adds
    nothing.
    *Verified by*
    `ItemImportStoreTests.anUnmatchedCodeIsKeptAndInheritsNoMarketRows` and
    `ItemListViewModelCommitTests.aRowKeepingItsCodeIsNotAddedASecondTime`.
29. [x] Two or more rows with the same Trove ID: none is applied, each is
    listed with the hint, and the item they name is untouched.
    *Verified by*
    `ItemImportStoreTests.twoRowsSharingAStoredCodeAreBothListedAndTheItemIsUntouched`
    and `.aCodeAlsoOnARowWiderThanTheHeaderIsNotAppliedToTheItem`. **One
    limit**: if a stray comma has pushed one row's code out of the Trove ID
    column, that code can't be seen, so the other row is applied. The CSV
    reference says so, and `.anOverWideRowWhoseCodeHasMovedSharesNothing` pins
    it.
30. [x] Text in the Trove ID cell that isn't a code: the row is added as
    new with a fresh ID, counted.
    *Verified by*
    `ItemImportStoreTests.textThatIsNotACodeAddsTheRowWithAFreshCodeAndIsCounted`.
31. [x] An item in the app and absent from the file is unchanged after
    the import — shown with a file holding one row of a larger collection.
    *Verified by* `ItemImportStoreTests.itemsAbsentFromTheFileAreAsTheyWere`.
32. [x] An update never changes an item's photos, its sell plans, its
    place in custom order or its fetched market figures. New rows append
    at the end of custom order in file order.
    *Verified by*
    `ItemImportStoreTests.anUpdateKeepsPhotosPlansOrderAndMarketRows` and
    `.rowsLandAfterTheExistingCollectionInFileOrder`. **The exception P11
    makes**: an update that changes an item's Reverb product clears that item's
    fetched figures, and only that item's
    (`.aChangedReverbProductClearsThatItemsMarketRowsAndNobodyElses`).
33. [x] Setting `Bought` on many items at once works: an export with the
    Bought column filled in for every row re-imports as updates and each
    item reads new or used accordingly.
    *Verified by*
    `ItemListViewModelCommitTests.fillingInBoughtOnEveryRowOfAnExportSetsEachItem`,
    through the exporter, on four items.
34. [x] Sold status: a row updating an owned item with the sale columns
    filled updates its other fields, leaves it owned, and the confirmation
    counts the row; a row updating a sold item changes its sale date,
    price, place and note; emptying a sold item's sale cells leaves it
    sold; a new row with a readable sale pair still arrives sold.
    *Verified by* `ItemImportStoreTests.theSaleRules`, all four cases in one
    file, and `.anOwnedItemsUnusedSaleCellsAreCountedOnAnUnchangedRow`.
35. [x] The wishlist follows 22–32 with its own columns and its own IDs,
    `Looking For` and `Added` included.
    *Verified by* `WishlistImportStoreTests`, which repeats the items tests
    cited under 24–32, and
    `WishlistViewModelCommitTests.theTenFieldsChangedInAFileLandOnTheEntry` and
    `.anUntouchedExportReimportsAsUnchanged`.

**The confirmation, and the rest**

36. [x] The confirmation precedes any write and states added, updated and
    unchanged counts; skipped rows (first five, then "and N more");
    unreadable cells; unused columns; the totals-row line; unused sale
    cells; the date order when the region decided it; and "can't be
    undone" whenever anything will be updated. Cancel leaves the store
    untouched. With nothing to add or update it offers no import action.
    *Verified by* `theConfirmationIsStagedBeforeAnyWriteAndCancelWritesNothing`
    and `aSummaryThatWritesNothingOffersNoImportAndConfirmReturnsNil`, on both
    lists; `ImportCopyTests.everyLineInOrder`, which pins every sentence. As
    amended by 50: the skipped rows are all listed, not the first five.
37. [x] A failed import — unreadable file, not UTF-8, unclosed quote, too
    large, missing required column, duplicated column — imports nothing,
    never a partial batch.
    *Verified by* `ImportWholeFileFailureTests`: each of the six failures on
    each list, the store read afterwards and empty.
38. [x] The app stays responsive while a 300-row file of mixed adds and
    updates is read and applied.
    *Verified by* tests and the device pass, on a simulator. The file is read
    off the main thread
    (`ImportConcurrencyTests.parsingRunsOffTheMainThreadForBothLists`).
    Matching, applying and saving 450 rows over 300 items took 0.07 s
    (`ItemImportStoreTests.aFourHundredAndFiftyRowFileOverThreeHundredItems`;
    the time is recorded, not asserted). On screen, 300 rows and then 450 (150
    updated, 150 added, 150 unchanged): the review settled about 1.25 s after
    the file picker closed, a fast scroll to its last row showed no blank rows,
    and it closed by itself with the right counts and total. **Not performed: a
    scroll of the list while the file is read.** The read was over too soon to
    try; the busy badge showed for about 0.05 s. Nothing here was timed on a
    phone.
39. [x] `docs/csv-reference.md` describes the rules as they now are, leads
    with the hand-kept-sheet loop (import once, then work from the
    export), and its sample files are updated and still each pinned by a
    test. `011`'s and `012`'s specs carry superseded-by notes where this
    spec changes what they say.
    *Verified by* `docs/csv-reference.md` itself, which opens with the
    hand-kept-sheet loop; `DocsSampleTests`, which runs every sample. The
    superseded-by notes are in `011`'s `plan.md` and `012`'s `spec.md` and
    `plan.md`. `011`'s `spec.md` has none: a search found no sentence in it that
    this spec changes, since its column rules live in its plan.
40. [ ] Sync: an item's Trove ID is the same on a second device, and an
    update applied by import on one device reaches the other. (Joins
    `specs/SYNC-CHECKS.md`; expected to stay unticked until the
    two-device pass, like the sync criteria before it.)
    **Unticked — sync untested.** One honest partial, by the house convention: no
    second device signed into the same iCloud account was to hand, so no code has
    been compared across two devices and no imported update has been seen to
    arrive. `specs/SYNC-CHECKS.md` steps 3.13 and 3.14 carry it.

**Added 2026-10-08 during planning (Decisions 17–23)**

41. [x] A file with no `Desire to Keep` or no `Condition` column adds its
    rows with the usual default, the confirmation says so in one line per
    missing column, and those are not in the count of cells using a
    default. (This is how criterion 6's file is reported.)
    *Verified by*
    `ImportSheetTests.aRequiredOnlyFileTakesTheBlankDefaultsAndCountsNoneForMissingColumns`
    and `.aPresentColumnWithBlankCellsStillCountsItsDefault`;
    `aRequiredColumnsOnlyFileShowsTheTwoMissingColumnLinesAndNoDefaultsLine` on
    both lists; `ImportCopyTests.theMissingColumnLinesOnlyWhenRowsAreAdded`.
42. [x] With two items in the store sharing one Trove ID, every screen
    that lists or summarises items loads — Items, Wishlist, Dashboard,
    Sell Plan, Plans — and deleting one copy removes exactly one. A file
    row carrying that ID is not applied and is listed with the reason;
    neither copy changes.
    *Verified by* the UI test `testTwoRowsSharingOneIDListAndOneDeletes`, which
    opens every one of those screens with such pairs and deletes one copy on
    both lists; `ItemListViewModelSharedIDTests`,
    `WishlistViewModelSharedIDTests`, `DashboardSharedIDTests`,
    `SellPlanSharedIDTests` and
    `PlansViewModelTests.twoEntriesSharingOneIDBothList`;
    `ItemImportStoreTests.aCodeTwoStoredItemsShareTouchesNeither` and
    `WishlistImportStoreTests.aCodeTwoWantedEntriesShareTouchesNeither`. While a
    pair exists, an item's page and Copy may act on either copy, and ticking one
    on a Sell Plan ticks both (`plan.md`, As built).
43. [x] *(Reworded 2026-10-09.)* When at least one row would be added
    keeping a Trove ID from the file, the confirmation carries the
    unknown-codes warning with that count. It is absent when every
    ID-carrying row matches an item, and for a file with no Trove IDs.
    *Verified by* `theUnknownCodesWarningCountsTheRowsAddedKeepingACode` and
    `keptCodeAddsCountsOnlyTheRowsAddedKeepingACode`, on both lists;
    `ImportCopyTests.theUnknownCodesWarningCarriesItsCountAndIsAbsentAtZero`.
44. [x] A row whose Trove ID belongs to something on the other list is
    left out and listed with that reason; nothing on either list changes.
    *Verified by*
    `ItemImportStoreTests.aWishlistEntrysCodeInAnItemsFileIsLeftOut` and
    `WishlistImportStoreTests.anItemsCodeInAWishlistFileIsLeftOut`.
45. [x] A wishlist row whose Trove ID belongs to an entry already marked
    as bought is left out and listed as already bought; the entry is
    unchanged.
    *Verified by*
    `WishlistImportStoreTests.aBoughtEntrysRowIsLeftOutAndTheEntryIsUntouched`
    and `WishlistViewModelCommitTests.aBoughtEntrysRowIsListedAsAlreadyBought`.
46. [x] `$ 3,179.95` and `€ 1,250` read to the exact cent.
    *Verified by* `ImportGrammarTests.aSpaceAfterTheSymbolReads`.
47. [x] *(Added 2026-10-09.)* If the store changes after the confirmation
    is shown so that the added, updated or unchanged counts or the listed
    rows would differ, tapping Import writes nothing and shows the
    confirmation again with the current numbers and the "collection
    changed" line; confirming that one applies it.
    *Verified by* `anItemArrivingUnderAStagedCodeIsAskedAboutAgainNotUpdated`,
    `aRowSkippedForANewReasonIsAskedAboutAgainThoughNoCountMoved` and
    `anUntouchedStoreIsWrittenAtTheFirstConfirm`, with their wishlist twins. On
    screen, with the change forced (the device pass, 2026-12-22), as under 52.

**Added 2026-12-21 after the Phase 3 walkthrough (Decision 25).** Where 36
says "first five, then 'and N more'", 50 replaces it; where 47 says counts
or listed rows, 52 widens it. The rest of both stands.

48. [x] On both lists, a readable file opens a full review screen in place
    of the pop-up. Import and Cancel are visible without scrolling at any
    length. Cancel leaves the store untouched; Import applies exactly what
    was shown.
    *Verified by* the UI test
    `testTheImportReviewShowsWhatWillChangeAndWritesOnlyOnImport`, both lists:
    Import and Cancel in reach as it opens and at the last of forty skipped
    rows, Cancel adding nothing, Import writing.
    `whatTheReviewShowedIsWhatIsStored` on both lists' stores. Seen through the
    system file picker, which the UI test bypasses, on an iPhone 17 (both lists,
    T022) and an iPhone SE (3rd generation; Items), dark and light. The person,
    2026-12-22: "tried the 3 steps in the simulator and it is as you said".
49. [x] The screen lists every item that will be updated, by its current
    name, with each field that will change and its old and new value, and
    no field that won't. An empty old value is named as empty. With
    `items-edited.csv` after `items-full.csv` those are the Summicron's
    current value (2,900 to 3,050), the X100V's notes and the Apollo's
    desire to keep (4 to 2), and nothing else.
    *Verified by*
    `DocsSampleTests.itemsEditedAfterItemsFullReviewsItsThreeEditsAndTwoNewItems`,
    for the three named changes and nothing else; `ImportReviewTests`, one line
    for each field changed alone, and `.anOldTextThatIsMissingOrBlankIsNil`;
    `theReviewListsUpdatesByStoredNameAndAddsInFileOrder` on both lists' stores.
    Seen in T022 and by the person, as under 48.
50. [x] The screen lists every item that will be added, by name, and every
    skipped row with its row number and reason, with no cap.
    *Verified by* `ImportCopyTests.everySkippedRowIsListedHoweverMany`;
    `ImportReviewContentTests.updatesAndAddedNamesKeepTheReviewsOrder` and
    `.everySkippedRowIsListedInOrder`; the UI test, down to the last of forty
    skipped rows.
51. [x] Every line 36, 41 and 43 require is on the screen; unchanged rows
    are a count; "Updates can't be undone." shows exactly when something
    will be updated; with nothing to add or update there is no Import.
    *Verified by* `ImportCopyTests.everyLineInOrder`,
    `ImportReviewContentTests.whatWillBeWrittenAndTheUndoLineOnlyWithUpdates`,
    `.unchangedAndSkippedRowsAreCounted`,
    `.theUnknownCodesWarningIsLastOfTheCountsAndNotANote` and
    `.importIsOfferedOnlyWhenSomethingWouldBeWritten`;
    `DocsSampleTests.itemsEditedAfterItemsFullGivesTheReviewTheREADMEPrints`;
    and the UI test, which finds Close and no Import once nothing is left to
    write.
52. [x] If the store changes while the screen is open so that anything it
    shows would differ, one item's old value included, tapping Import
    writes nothing and shows the current state with the "collection
    changed" line; Import on that applies it.
    *Verified by* `anOldValueChangedUnderTheReviewIsShownAgainNotOverwritten`,
    `aNameChangedUnderTheReviewIsShownAgainBeforeAnythingIsWritten` and
    `aFieldTheStoreAlreadyTookLeavesTheReviewBeforeAnythingIsWritten`, on both
    lists. On screen (the device pass, 2026-12-22, both lists), with a temporary
    edit that changed one old value elsewhere at the first tap: the screen
    stayed up with the line in view and the new old value, and nothing from the
    file was written; Import again applied it. **The change was forced; no real
    iCloud arrival has been seen.**
53. [x] The screen's text is readable in light and dark: it meets the same
    contrast floor the app's own text is tested to.
    *Verified by* `ImportReviewContrastTests.everyInkIsLegibleOnTheBackground`:
    every ink the screen draws with is at least 4.5:1 in both palettes. The
    person, 2026-12-22: "it is easy to read in both light and dark modes". The
    top bar's own glass was judged by eye (T022).
54. [x] *(Added 2026-12-22, at the person's request after trying the
    screen.)* On both lists a thin horizontal rule separates one item from
    the next, and a bolder one separates one section from the next. No rule
    leads the screen or ends it, and both show in light and dark.
    *Verified by* `ImportReviewRowsTests`, which pins where every rule falls.
    Seen in dark and light, on both lists (T022, 1 pt between items and 2 pt
    between sections) and on an iPhone SE (the device pass). The hint under
    Skipped has no rule above it, since it isn't a row (T021c). No test pins a
    rule's colour or thickness; both are fainter in light. The person asked for
    the rules and has not yet said how they look.

## Decisions record

All made by the person, 2026-10-07, in the spec conversation.

1. **Both halves are this spec**: lenient reading and update-on-re-import.
2. **Required columns are marked with a star** in the header of the
   template and of every export.
3. **Required**: `Name`, `Purchase Price`, `Purchase Date`; on the
   wishlist `Name`, `Estimated Cost`. A file missing one is refused, and
   the message names what's missing. Everything else, `Bought` included,
   is optional.
4. **A blank or unreadable cell in a required column** is handled as
   today: no name skips the row; a price becomes `0.00` and a date today,
   counted.
5. **A column the app doesn't know is ignored, and the confirmation says
   so.**
6. **Dates: the file decides** whether month or day comes first; the
   phone's region only when the file can't.
7. **`N/A` is an empty cell, in any column.**
8. **A totals row is left out, with one plain line** — not listed as a
   problem.
9. **A row finds its item by a Trove ID column** that export writes.
   No matching by name.
10. **An empty cell never changes anything on an update.** The cost is
    accepted: a field can't be cleared from a sheet.
11. **An item missing from the file is left alone. Import never deletes.**
12. **Sold status stays in the app.** An update can correct the details
    of a sale, never make or undo one.
13. **Both lists.**
14. **A Trove ID that matches nothing**: added as new, keeping the ID.
15. **The same Trove ID on two rows**: neither is applied.
16. **Prices**: any leading currency symbol and thousands commas are
    dropped; the symbol never sets the currency; `1.250,00` is not read.

Added 2026-10-08, during planning — each surfaced by the planner or the
sign-off review, put to the person, and decided by them:

17. **A wholly missing optional column is reported once**, in its own
    line, not counted per row.
18. **Two items sharing one Trove ID**: a row carrying that ID is refused
    and explained; the app stays fully usable in that state. (Asked
    twice: the first wording said it took two devices. It takes one.)
19. **The confirmation warns about what the import will do**: whenever
    rows would be added keeping a Trove ID this iPhone doesn't have, it
    says how many and that importing during a first sync adds them twice.
    Importing is still allowed. (Reworded 2026-10-09. First decided as a
    warning "when iCloud is still syncing"; planning found the app cannot
    know that — it reads as caught up after the first batch — so that
    warning would have been silent exactly when it mattered.)
20. **A Trove ID belonging to the other list**: the row is left out, with
    the reason.
21. **A wishlist row for an entry already bought**: left out, "already
    bought". The hidden entry is not updated.
22. **A space after the currency symbol reads**: `$ 3,179.95`.
23. **A totals row is judged on the columns the app knows** — a sum under
    an unknown column doesn't stop it being a totals row. (Read from
    criterion 7, "its cells affect nothing"; recorded so it is not
    re-argued.)
24. **If the collection changes while the confirmation is open, it is
    shown again** with the current numbers; nothing is written on numbers
    the person didn't see. (2026-10-09.)

Added 2026-12-21, after trying Phase 3 on the simulator:

25. **A review screen shows exactly what an import will change, before it is
    confirmed.** A full screen replaces the pop-up: updated items with old
    and new values, added items, and skipped rows. Chosen over finishing
    with the pop-up and leaving this to the redesign, knowing the import
    work takes longer. It overturns P9 and the "per-item preview" non-goal.
    No icon marks updated items in the list afterwards.

### The P-items

Claude Code's proposals. Each becomes a decision on approval; say so to
change one.

- **P1. Trove's own column names only.** No synonyms (`Price`, `Cost`,
  `Serial`), and the header must be the first row. Matching ignores case,
  outer spaces and the star. Guessing at other names is the mapping screen
  by another route.
- **P2. The star is written `Name *`** — a space, then the star.
- **P3. The same column twice refuses the file.**
- **P4. Slash dates need a four-digit year.** `3/9/26` stays unreadable:
  reading it means guessing the century. One order is settled for the
  whole file, not per column.
- **P5. A totals row may also be labelled** — `Total`, `Totals`,
  `Subtotal` or `Sum` in the Name cell — and may sit anywhere, so
  per-group subtotals are left out too. Your answer covered the unnamed
  row in your sheet; a labelled one would otherwise import as an item
  called "Total".
- **P6. `#N/A` counts as `N/A`; `NA`, `none` and `-` do not.**
- **P7. Something that isn't a code in the Trove ID cell** makes the row
  a new item, counted — not a skipped row.
- **P8. A matching row with an empty Name** updates the rest and keeps
  the name, rather than being skipped as nameless.
- **P9. The confirmation gives counts, not a list of what will change in
  each item**, and adds "Updates can't be undone." It may become a sheet
  instead of an alert if an alert can't hold it. *(Overturned 2026-12-21,
  Decision 25.)*
- **P10. Export keeps writing plain numbers and `yyyy-MM-dd`.** It does
  not start writing `$3,179.95` or `5/1/2025` to look like your sheet;
  Sheets can format the columns, and the importer reads either.
- **P11. Changing an item's Reverb product or year from a sheet** is an
  ordinary update: the item is re-matched and its figure is fetched fresh
  at the next refresh. *(As built, noted 2026-12-22 by the pre-merge sweep: a
  changed **product** clears the old figure at once. A changed **year** alone
  follows the app's one-hour rule, as it does in the edit form, so a figure
  fetched within the hour stays until a later refresh. Put to the person at the
  merge report.)*
- **P12. Your real sheet is not committed.** The repository is public and
  the file holds serial numbers, so the test file copies its shape with
  invented rows, and your own file is tried by you at the walkthrough
  (criterion 2).
- **P13. No protection against a spreadsheet stripping leading zeros.**
  Open an export in Sheets and `0185654` may become `185654`; re-import
  and the item's serial number is updated to match, because the cell is
  filled and different. The reference doc warns to format that column as
  plain text. (The alternative — treating a serial number that differs
  only by lost leading zeros as unchanged — is a guess about your data,
  and is left out unless you want it.)

## Non-goals (explicit)

- **A column-mapping screen**, and synonyms for column names.
- **Matching by name**, or any duplicate detection for rows without a
  Trove ID.
- **Deleting by omission**, and any other delete through import.
- **Clearing a field from a sheet.**
- **Marking sold or un-selling from a sheet**; sell plans in a file.
- **Undo** of an import. *(Until 2026-12-21 this line also ruled out a
  per-item preview of changes; Decision 25 brings it in.)*
- **Marking updated items in the lists after an import**, and choosing row
  by row what to import on the review screen: it is still one confirm or
  cancel for the whole file.
- **European number formats, two-digit years, title rows above the
  header.**
- **`.xlsx`, Numbers files, or a live Google Sheets connection** — CSV
  files, moved by hand.
- **Photos in a file.**
- **Showing the Trove ID in the app.**

## Inherited caveats

- **A spreadsheet can damage a file before Trove sees it**, and now that
  a re-import updates, the damage is written onto real items rather than
  onto new copies: leading zeros stripped from serial numbers, long digit
  strings turned into scientific notation. See P13.
- **Dates are calendar days in the phone's time zone** (`011`).
- **The append-only growth rule** (`011`) is kept — `Trove ID` is appended
  last — but its reason changes: position no longer matters to the reader,
  only to files being read by eye.
- **Importing before sync has finished** can add what another device
  already has.
