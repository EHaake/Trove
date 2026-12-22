# Trove CSV Reference

## Start here: bringing in a sheet you keep by hand

1. **Import your sheet once.** On the Items screen, tap **⋯ → Import from
   CSV…** and pick the file. It needs a `Name`, a `Purchase Price` and a
   `Purchase Date` column. Any other column Trove knows is used if it is
   there, in any order.
2. **Check the review.** Before it writes anything, Trove opens a screen
   that lists what will change: every item to be added, every item to be
   updated with the old and new value of each field, and every row Trove
   left out. It also counts the cells Trove couldn't read. Nothing is written
   until you tap **Import**.
3. **From then on, work from Trove's export, not your old sheet.** Tap
   **⋯ → Export as CSV → Owned and sold**, edit that file, and import it
   again. Trove updates the items you changed and leaves the rest alone.

Step 3 matters because only Trove's export has the **Trove ID** column.
That is the code Trove uses to recognize an item it already has. Your own
sheet has no Trove IDs, so importing it a second time adds every item a
second time.

The wishlist works the same way from its own screen. Its sheet needs
`Name` and `Estimated Cost`.

If you have no sheet yet, **⋯ → Settings → Templates** gives you an empty
file with the right columns.

## What happens to each row

- **Added** — the row has no Trove ID, or one that nothing in Trove has.
  It becomes a new item, after everything already in your custom order.
  If the row had a Trove ID, the new item keeps it.
- **Updated** — the row's Trove ID belongs to an item you have, and at
  least one cell says something different. Only those cells are written.
- **Unchanged** — the row's Trove ID belongs to an item you have, and
  nothing in the row is different. Nothing is written.
- **Left out** — see "Rows that are left out" below.

Trove matches on the Trove ID and nothing else. Two items with the same
name are never mixed up, and renaming an item in the file is just an
update.

### What an update never does

- **It never clears a field.** A blank cell, `N/A`, a cell Trove can't
  read, or a column missing from the file all leave the item as it is. To
  empty a field, do it in the app.
- **It never deletes.** Items that aren't in the file stay as they are.
- **It never touches** photos, sell plans or your custom order.
- **It never marks an item sold, or unsold.** See "Sold items" below.

**Updates can't be undone.** If you want a way back, first export with
**⋯ → Settings → Export All as CSV…**. Importing those files later puts back
every value they hold, for anything whose sold or bought state hasn't changed
since. It can't empty a field that was blank at the time.

## Columns

Trove finds columns by name, so they can be in any order. Capital letters
don't matter. The column names must be the first row that isn't blank.

- **Columns marked `*` are required.** Trove's exports and templates write
  the star after the name, as in `Purchase Price *`. In your own file the
  star is optional.
- **Every other column is optional.** If one is missing, new items get the
  same result as a blank cell and existing items keep what they have.
- **If the file adds items and has no `Desire to Keep` or `Condition`
  column** (`Desire to Own` or `Added` on the wishlist), the review
  says so in one line, such as "No Condition column — new items will be
  Excellent." It doesn't count every row.
- **Columns Trove doesn't know are ignored** and listed: "Not used: Mount,
  Insured." Only Trove's own names are recognized, so `Price` is not read
  as `Purchase Price`.

A cell is **blank** if it is empty or says `N/A` or `#N/A`. Other words,
such as `none` or `-`, are read as text.

In the tables, † means the review counts the cell. On a new row the
count is "missing or unreadable cells on new rows will use defaults". On a
row for an item you already have, a blank cell is never counted. An
unreadable one is counted and left as it is, except in the sale columns of
an item you still own, which Trove ignores. See "Sold items" below.

### Items: 20 columns

| # | Column | Write it as | New item, if blank | New item, if unreadable | On an update |
|---|--------|-------------|--------------------|-------------------------|--------------|
| 1 | `Name` * | text | **row left out** | — | replaces the name |
| 2 | `Category` | path with slashes, such as `Music/Guitars/Electric` | no category | — | replaces it |
| 3 | `Purchase Price` * | price | `0.00` † | `0.00` † | replaces it |
| 4 | `Currency` | three letters, such as `USD` | `USD` | `USD` † | replaces it |
| 5 | `Purchase Date` * | date | today † | today † | replaces it |
| 6 | `Purchase Location` | text | empty | — | replaces it |
| 7 | `Current Value` | price | not valued yet, which is not the same as zero | not valued yet † | replaces it |
| 8 | `Desire to Keep` | whole number, `1` to `5` | `3` † | `3` † | replaces it |
| 9 | `Condition` | `new`, `excellent`, `very good`, `good`, `fair` or `broken` | `excellent` † | `excellent` † | replaces it |
| 10 | `Condition Notes` | text | empty | — | replaces them |
| 11 | `Serial Number` | text | empty | — | replaces it |
| 12 | `Notes` | text, line breaks allowed | empty | — | replaces them |
| 13 | `Reverb Product ID` | whole number above zero, such as `160322` | no match | no match † | replaces the match and clears the fetched price |
| 14 | `Year` | four digits, `1900` to next year | no year | no year † | replaces it |
| 15 | `Sold Date` | date | still owned | still owned † | only if the item is already sold |
| 16 | `Sale Price` | price | still owned | still owned † | only if the item is already sold |
| 17 | `Sold At` | text | empty | — | only if the item is already sold |
| 18 | `Sale Note` | text | empty | — | only if the item is already sold |
| 19 | `Bought` | `new` or `used` | not recorded | not recorded † | replaces it |
| 20 | `Trove ID` | the code Trove wrote; don't type your own | a new item with a new code | a new item with a new code † | finds the item; never changes |

### Wishlist: 11 columns

| # | Column | Write it as | New entry, if blank | New entry, if unreadable | On an update |
|---|--------|-------------|---------------------|--------------------------|--------------|
| 1 | `Name` * | text | **row left out** | — | replaces the name |
| 2 | `Category` | path with slashes | no category | — | replaces it |
| 3 | `Estimated Cost` * | price | `0.00` † | `0.00` † | replaces it |
| 4 | `Currency` | three letters | `USD` | `USD` † | replaces it |
| 5 | `Desire to Own` | whole number, `1` to `3` | `2` † | `2` † | replaces it |
| 6 | `Added` | date you added it | today † | today † | replaces it |
| 7 | `Notes` | text, line breaks allowed | empty | — | replaces them |
| 8 | `Reverb Product ID` | whole number above zero | no match | no match † | replaces the match and clears the fetched price |
| 9 | `Year` | four digits, `1900` to next year | no year | no year † | replaces it |
| 10 | `Looking For` | `new` or `used` | not recorded | not recorded † | replaces it |
| 11 | `Trove ID` | the code Trove wrote; don't type your own | a new entry with a new code | a new entry with a new code † | finds the entry; never changes |

## How cells are read

**Prices.** `1250`, `1250.5`, `1250.00`, `1,250.00` and `$1,250.00` all
read. The symbol can be `$`, `€`, `£` or `¥`. It is ignored: the currency
comes only from the `Currency` column. These don't read: negative amounts,
amounts in brackets, more than two decimal places, words after the number,
and a comma used as the decimal point (`1.250,00`).

**Dates.** `2026-03-09` reads, and so does `3/9/2026`. The year needs four
digits, so `3/9/26` doesn't read.

With slashes, Trove works out whether the month or the day comes first, once
for the whole file:

- If any date has a number above 12, that settles it. `12/28/2025` can only
  be month first.
- If no date settles it, or two dates disagree, Trove uses your iPhone's
  region and says so: "Dates read as month/day/year, from this iPhone's
  region." A date that doesn't work in that order is unreadable.

Dates are compared in your iPhone's current time zone. If that has changed
since the export, some dates can come out a day apart, and those rows count
as updated.

**Choices.** `Condition`, `Bought` and `Looking For` read in any mix of
capitals. `very good` needs its space.

**Categories.** If you already use the same category with different
capitals, Trove uses the capitals you already have.

**Reverb Product ID.** Digits only, no link. Changing it matches the item
to a different product, so Trove clears the price it had fetched for that
item. The new one appears after the next refresh. Fetched prices are never
in an export.

**Year.** The year the piece was made, not the year of the design. A 2023
reissue of a 1961 guitar is `2023`.

**Blank rows and totals rows.** Blank rows are ignored. A totals row is
left out with its own line in the review. Trove takes a row to be a
totals row when its name is blank or is `Total`, `Totals`, `Subtotal` or
`Sum`, it has no Trove ID, and it has prices in the price columns and nothing
in the other columns Trove knows.

## Sold items

**A new row** arrives as sold when both `Sold Date` and `Sale Price` can be
read. `Sale Price` can be `0`. If all four sale columns are blank, it arrives
as an item you still own. If some are filled in but the date or the price is
missing or can't be read, it also arrives as an item you still own. All four
are then dropped, and the review counts that once.

**A row for an item you already sold** can correct any of the four sale
columns.

**A row for an item you still own** can't mark it sold. Trove ignores the
sale columns, uses the rest of the row, and says so: "1 row has sale details
for an item you still own. Mark it sold in the app."

A blank sale never turns a sold item back into an owned one. An imported
sale isn't linked to a sell plan.

## Rows that are left out

The review lists every one of them, with its row number and the reason. Row 1
is the column names.

| The review says | Why | What to do |
|---|---|---|
| no name | A new row needs a name. A row for an item you already have doesn't, and its other cells still update. | Add a name. |
| more columns than the header | There is something to the right of the last named column. Often a stray comma moved the whole row along, so Trove doesn't guess. | Fix the row, or name the column. |
| same Trove ID as row 15 | Two or more rows have one Trove ID. This happens when you copy a row to start a new one. Trove can't tell which is the original, so it leaves them all out. If a stray comma has moved the code in one of the rows, Trove can't see that they share it, and the other row is imported. | Clear the Trove ID on the row that's a new item. |
| its Trove ID matches more than one item | Trove has two copies of that item. Neither is changed. | See "Two copies of everything" below. |
| its Trove ID belongs to the other list | The row's code belongs to something on your wishlist, or the other way round. | Import it from the other screen, or clear the Trove ID to add it as new. |
| already bought | A wishlist row for something you have marked as bought. Trove leaves that record alone. | Nothing, or clear the Trove ID to want it again. |

## Files that won't import at all

Nothing is imported from these, and the alert says why:

- A required column is missing. The alert names it.
- The same Trove column appears twice. The alert names it.
- The file is for the other list. The alert says which screen to use.
- The file isn't UTF-8 text. See "Spreadsheet apps" below.
- A quotation mark is never closed, so the rows can't be told apart.
- The file can't be opened, or is larger than 10 MB.

## "A Trove ID this iPhone doesn't have yet"

When a file would add rows that already have a Trove ID, the review
says:

> 90 rows have a Trove ID this iPhone doesn't have yet. If iCloud is still
> bringing your collection down, wait — importing now adds them a second
> time.

It means those codes match nothing on this iPhone at the moment. There are
two ordinary reasons:

- **You are restoring a backup** onto an empty Trove, or bringing back items
  you deleted. This is what you want. Go ahead.
- **This iPhone is still filling up from iCloud**, usually because it is new
  or Trove was just reinstalled. The items are on their way. Wait until they
  have arrived, then import.

Trove can't tell you which one it is, and **it can't tell you when iCloud
has finished**. Settings can say "This device has your collection" after the
first batch, with more still to come. If you use Trove on another device, compare the
number of items on each before you import.

If your collection changes on this iPhone while the review is open, and
anything the review shows is no longer right, tapping Import writes nothing.
That covers the old values as well as the counts: a price that changed since
the review opened is enough. The review stays open with the new values, and
says "Your collection changed while this was open. Check the numbers again."

### Two copies of everything

If you import a backup while iCloud is still filling the phone, each item
ends up in Trove twice, and both copies have the same Trove ID. This takes
only one device.

Trove keeps working. But a later import leaves those rows out, because it
can't tell which copy you mean.

To clear it, **delete one copy of each from the list**. Keep the one with
your photos: a copy made by an import has no photos and no sell plan. Delete
from the list by swiping, not from the item's own page, because while there
are two copies the page can open the other one. The deletion reaches your
other devices through iCloud. After that, imports update the item again.

## Spreadsheet apps

- **Leading zeros get dropped.** Many spreadsheets turn a serial number like
  `0451288` into `451288`. To Trove that is a different serial number, so
  importing the file changes it. Set the `Serial Number` column to plain text
  before you type or paste into it.
- **Long numbers get rewritten.** Excel can show a long serial number as
  `1.23E+15` and save it that way. Open the file with **Data → From
  Text/CSV** and set the column to text.
- **Save as UTF-8.** In Excel, choose **CSV UTF-8 (Comma delimited)**. The
  plain CSV choice on Windows breaks accented letters, and Trove refuses the
  file.
- **Trove IDs survive Google Sheets.** An export imported into Google Sheets
  and downloaded as CSV again
  ([recorded here](samples/items-full-resaved-sheets.csv)) kept every one. The
  recording is Google Sheets only. That a Trove ID survives Excel or Numbers
  is untested.
- **Reformatted prices and dates are usually fine**, as long as the year
  still has four digits.
- **Extra blank rows and blank columns at the end are fine.**

## Files from older and newer versions of Trove

- **Every file an older Trove exported still imports.** Files from before
  this version have no `Trove ID` column, so their rows are always added,
  never matched. Export again to get a file that updates.
- **An older Trove can't read a file exported by this version.** Update
  Trove on that device first.

## The files Trove writes

| | Items | Wishlist |
|---|---|---|
| Export | `Trove-Items-YYYY-MM-DD.csv` | `Trove-Wishlist-YYYY-MM-DD.csv` |
| Sold items only | `Trove-Sold-Items-YYYY-MM-DD.csv` | — |
| Template | `Trove-Items-Template.csv` | `Trove-Wishlist-Template.csv` |
| Columns | 20 | 11 |

The Items screen exports owned items, sold items, or both. All three have the
same columns. An export from a list screen holds what that screen is showing,
so a search or a filter narrows it. **Settings → Export All as CSV…** writes
everything on both lists.

Trove always writes prices as `1250.00` and dates as `2026-03-09`. The files
are UTF-8 with a byte-order mark and Windows line endings, which Excel
expects. Neither is needed in a file you import.

A CSV has no photos, no sell plans and no fetched prices.

## Try it

[`samples/`](samples/README.md) has a ready-made file for each case here,
including a hand-kept sheet and an edited export. Each one is tested against
what its description says.

The full design is in `specs/021-import-expansion/`. The import and export it
builds on are in `specs/012-data-import/` and `specs/011-data-export/`.
