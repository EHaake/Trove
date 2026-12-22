# Sample CSVs

Hands-on files for trying the import (⋯ → **Import from CSV…** on the
Items or Wishlist screen). Get them onto a device via AirDrop or
iCloud Drive; on a simulator, drop them into Files. Every claim below
is pinned by `TroveTests/DocsSampleTests.swift`, which runs each file
through the production import pipeline — if a sample stops doing what
this table says, the suite goes red.

| File | Import on | What happens |
|---|---|---|
| `items-full.csv` | Items | The happy path, in the layout Trove writes: 20 columns, the required ones starred, a Trove ID on every row. 12 items, every descriptive field filled; the four music rows matched to Reverb products, each with the year it was made. Two of the twelve are sold — the Technics turntable at a gain (paid 450, sold for 700) and the Sennheiser headphones at a loss (paid 329.95, sold for 180) — each with its sale date, price, place and note; the other ten are still owned, so their four sale columns are blank. Every row says whether it was bought new or used — six of each, in the **Bought** column — and the Summicron lens is graded `very good`, the sixth condition, written with its space. The Stratocaster's note has a line break in it. **Into an empty collection:** "12 items will be added.", and the warning that 12 rows have a Trove ID this iPhone doesn't have yet — expected here, so go ahead. **Import it a second time:** "12 rows are unchanged." Nothing is added and there is no warning. |
| `items-edited.csv` | Items, after `items-full.csv` | An edited export, made to show almost everything the review can say. **3 items are updated** (the Summicron's value, the X100V's notes, the Apollo's desire to keep), **2 are added** and **8 are unchanged**. The full review is [below](#what-items-editedcsv-shows). |
| `items-hand-kept.csv` | Items | A sheet someone kept by hand, with ten of Trove's columns: prices like `$2,450.00`, dates like `3/14/2019`, `N/A` serial numbers, blank rows between groups and a totals row at the end. **24 items are added**, nothing is skipped and nothing falls back to a default. The one other line is "Row 32 looks like a totals row and was left out." It has no Trove IDs, so there is no warning about them — and importing it a second time adds all 24 again. |
| `items-partial.csv` | Items | Skip-and-report: **5 import**, rows 5 and 7 are skipped (no name; an extra comma), and **6 fields fall back to defaults** (blank price, an unparseable date, desire `9`, condition `mint`, a truncated row). The review shows all of it before anything is written. It doubles as the backward-compatibility fixture: it is written at the 12-column width of Trove before `002` — the layout the import still accepts — so every row lands with its Reverb match and year blank, silently, without adding to the defaulted count. |
| `items-resaved.csv` | Items | Transport tolerance: the shape a spreadsheet re-save leaves behind — no BOM, LF endings, trailing empty columns past the fourteenth, blank lines between rows. Imports 5 items with no complaints. It is also the **14-column boundary fixture**, the counterpart to `items-partial.csv`'s 12: it stays at the width `002` through `005` shipped — the layout before `006` appended the four sale columns — so every row lands still owned, silently, without adding to the defaulted count. |
| `items-full-resaved-sheets.csv` | Items, after `items-full.csv` | A recording, not to be edited: `items-full.csv` imported into Google Sheets with its default options (separator detected automatically, "Convert text to numbers, dates, and formulas" ticked), then downloaded as CSV with nothing changed by hand. **"12 rows are unchanged."** Every Trove ID came back exactly as it was. Sheets changed three things, and none of them matters to the import: the byte-order mark is gone, the last row has no line ending after it, and whole-number prices lost their `.00` (`2650.00` became `2650`) in Purchase Price, Current Value and Sale Price. The dates, the quoting, the 20 columns, the Windows line endings and the line break inside the Stratocaster's note are as they were. No serial number here starts with a zero, so the file doesn't show what Sheets does to one that does. **The recording is Google Sheets only. That a Trove ID survives Excel or Numbers is untested.** |
| `wishlist.csv` | Wishlist | A valid wishlist file in the layout Trove writes: 11 columns, the required ones starred, a Trove ID on every row. 4 wants, one of them matched to a Reverb product, with their original **Added** dates restored. The **Looking For** column holds all three answers: one want is looked for new (the Deluxe Reverb), two used (the GFX 50R and the Space Echo), and one — the Ortofon — is left blank, so it imports as not recorded, silently. Into an empty wishlist it adds 4 and warns that 4 rows have a Trove ID this iPhone doesn't have yet; a second import says "4 rows are unchanged." Offered to the **Items** screen instead, it demonstrates wrong-list detection: "This looks like a Wishlist export." |
| `bad-headers.csv` | Items | Whole-file failure: the first column is renamed (`Item Name`), so the file has no `Name` column and fails as missing `Name` — nothing is imported. |
| `bad-unclosed-quote.csv` | Items | Whole-file failure: a runaway `"` swallows the rest of the file, so the import refuses rather than guessing. |
| `bad-encoding.csv` | Items | Whole-file failure: the file is Latin-1, not UTF-8 (what Windows Excel's plain "CSV" save produces) — the alert points at Excel's "CSV UTF-8" option. |

Two whole-file failures have no sample: a file with the same Trove column
twice, and the oversized-file guard (~10 MB) — committing a file that size
to demonstrate it would be its own kind of bad row.

## What `items-edited.csv` shows

Import `items-full.csv` first, then this. On an iPhone set to the United
States, the review reads as follows. Each change is on one line here; on
screen the old value sits above the new one.

```
3 items will be updated and 2 added.
8 rows are unchanged.
2 rows will be skipped.
Updates can't be undone.
1 row has a Trove ID this iPhone doesn't have yet. If iCloud is still bringing your collection down, wait — importing now adds it a second time.

Updated
Summicron-M 35mm f/2 v4
Current Value: was $2,900, now $3,050
Fujifilm X100V
Notes: was Silver, now Silver, with the thumb grip
UA Apollo Twin X
Desire to Keep: was 4 of 5, now 2 of 5

Added
Polaroid SX-70
Boss CE-2W Chorus

Skipped
Row 9 — same Trove ID as row 10
Row 10 — same Trove ID as row 9
Clear the Trove ID on the row that's a new item.

Notes
1 missing or unreadable cell on new rows will use defaults.
1 unreadable cell on rows for items you already have will be left as it is.
No Condition column — new items will be Excellent.
Not used: Insured.
Row 17 looks like a totals row and was left out.
1 row has sale details for an item you still own. Mark it sold in the app.
Dates read as month/day/year, from this iPhone's region.
```

Where each line comes from:

- **The Trove ID this iPhone doesn't have** — the Boss CE-2W, a new row, has a
  code that isn't in `items-full.csv`.
- **Rows 9 and 10** — the Shure SM7B was copied to start a row for an
  SM7dB, and the copy kept its Trove ID.
- **The missing cell** — the Polaroid SX-70, a new row, has no purchase price.
- **The unreadable cell** — the Strymon Timeline's value says `about 350`.
  Its value in Trove stays 375.
- **The sale details** — the Blues Junior has a sold date and price, but you
  still own it in Trove. It stays owned.
- **The dates** — only the copied row and the two new rows have dates with
  slashes, and none has a number above 12. On an iPhone whose region puts the
  day first, that line says day/month/year and every count is the same.

Column formats, defaults, and caveats: [`../csv-reference.md`](../csv-reference.md).
