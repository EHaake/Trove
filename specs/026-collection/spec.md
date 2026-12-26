# 026 — Collection

**Status**: **Approved** (2026-12-25) by the person, with the ten **P-items** as
written; they are now decisions. **Amended** 2026-12-25 by the project's coordinator, not
yet seen by the person, who is to hear of it at the first pause: how a sale moves the
chart ("How the chart counts") and criterion 5, which contradicted each other; Copy
stays; the PDF gains the sales; criterion 14 covers today's links; the asking-price line goes.

**Depends on**: `016-collection-value-history` (the dated values the chart reads),
`025-new-look` (every shared piece), `021-import-expansion` (import and its review).
Adds no outside service and **no new synced data**.

This is stage 3 of the approved
[redesign integration plan](https://claude.ai/artifact/5h7PWziuufQchj15AByx3h).
The screens are those of the approved
[final prototype](https://claude.ai/artifact/FZXUkDKGZuxYERwMVGwA3w): Collection,
category pages, search, Settings and first launch. It absorbs `008-category-colors`,
`022-grouped-browsing` and `024-system-navigation-bars`, and part of
`023-dashboard-charts`.

## Summary

Overview and Items become one tab, **Collection**. It opens on what everything is
worth, with a chart over time, then each category. A category has its own page with
Overview, Pieces and Sold. The tab bar becomes Collection, Wishlist and Plans, with
the + button beside it.

## What and why

A real collection here is about 90 pieces in seven categories. Today that is one flat
list behind a long row of chips, with the figures on a separate tab. The person's
approved design starts from the whole, then a category, then a piece.

## Core behavior

### Tabs and the + button

- Three tabs in words: **Collection, Wishlist, Plans**. The + button sits beside the
  bar, so it no longer covers a price.
- + adds what the tab holds: a piece on Collection, a wish on Wishlist, a plan on
  Plans. From a category's page, the new piece starts in that category.
- **On Plans, + asks which wish to plan for** and opens its sell plan (P1). It lists
  wishes without a plan. With none left, it offers to add a wish. Plans with an amount
  of their own come in stage 6.
- After a piece is added, its page opens, with its category behind it.
- Tapping the current tab goes back to its first screen, as today.

### Collection

From top to bottom:

- **Total value**, with the change over the chosen period: "+$188 in value over the
  past 3 years".
- **The chart**: one clean line, and a period picker of 1M, 6M, 1Y, 3Y and All. Below it,
  one line: "Includes 5 buys and 7 sales".
- **Paid, Gain and From sales** for the whole collection (P2). The prototype shows these
  only on a category's page. "From sales" opens every sale, newest first.
- **Keeping it current**, only when pieces have no value: "3 pieces have no value yet",
  which opens those pieces. Stage 5 adds old values and the value check here.
- **Categories**, highest value first. Each shows its value, its number of pieces, its
  share of the collection, its gain or loss, its four most valuable pieces as pictures,
  and its main types. A category whose pieces are all sold comes last.

The header has Search and Settings. The chart's detail screen comes in stage 7, and
Records and the Log in stage 8. Nothing on screen points to them until then.

### How the chart counts

- Each piece starts at what was paid, on the purchase date. Straight lines join the
  values set since. The latest value holds until today.
- A sold piece keeps its latest value until the day it sold. On that day it moves to its
  sale price and drops out, so selling never changes the line before that day. The one
  exception is a piece with no value by the day it sold: once sold, it counts at what was
  paid from its purchase until then.
- **The change in value leaves out buying and selling**: it is the difference over the
  period, minus what was bought, plus what was sold. A sale above or below the latest value
  counts that difference, on the day of the sale.
- A piece with no value is left out of the line, as it is from the total. If its value
  was cleared, it drops out from that day and the change ignores the drop.
- The line always ends at the total shown above it. A period longer than the collection
  starts at the first purchase.
- The chosen period is shared by every page and remembered. It starts at 3Y.

### A category's page

**The category is the first part of the path, and the type is the second** (P3).
"Photo/Lenses/Sony E" is in Photo, under Lenses, and its row still says "Sony E".

- **Overview**: the category's value and chart; Paid, Gain and From sales; **By type**,
  with a bar for each; the wish marked soonest in this category, with "Pieces here you
  rated 1 or 2 are worth $760"; and the pieces up the most and down the most, by
  percentage of the price paid. A part with nothing to show is left out. Tapping a type
  opens it in Pieces.
- **Pieces**: organized by **Type, Keep or Value**, as a **list or squares**. Sections
  show their count and value, and collapse. Each category remembers its choices on this
  iPhone. It starts as a list by Type. Groups join in stage 4, as the first choice.
- **Sold**: what was made on sales, then each sale, newest first, with its gain or loss.
  Fees join in stage 5.
- A row keeps its swipes for Edit, Sell, Copy and Delete. Touching and holding a row or a
  square offers the same four.

### Category tints

Drawings in a category sit on its own quiet tint, in light and dark (P4). Photo is
brass, Music is slate and Audio is green, as in the prototype. Each of the person's
seven categories gets a different tint. A tint never changes because values or the
order did. Past eight categories, tints repeat. Photos aren't tinted.

### Search

- Search is a button on Collection and on a category's page. It opens a full screen
  with the keyboard up.
- It looks in names, categories and types, and serial numbers, as you type.
- It covers **Everything**, this category, the **Wishlist** or **Sold**. From a category
  it starts in that category. Results say when something is a wish or has been sold.
- With nothing found: "Nothing matches “nikon” here. Try Everything."

### Settings

Opened from Collection, as a page:

- **Appearance**, as today.
- **Your data**: Export a spreadsheet, Export a PDF, Import a spreadsheet, Get a blank
  template. The first two always cover everything (P5); the PDF export gains the sales as
  one more file. Import tells whether a file
  holds pieces or wishes and then shows today's review screen.
- **Market** and **iCloud**, as today. Market leaves with Reverb in stage 5.
- **Delete everything** replaces the three separate deletes. It names what will go
  ("90 pieces, 7 sales, 5 wishes and 2 plans"), suggests exporting first, and asks once.
- **About**, as today.

### First launch and empty pages

- With nothing owned or sold: "Start with one piece", with **Add a piece** and
  **Import a spreadsheet**. Adding several at once comes in stage 8.
- While iCloud may still be bringing a collection in, the page says so, as today.

### Words

**An item is now called a piece** everywhere in the app, and the form says "Add a piece"
(P6). Column names and titles in exported files don't change, so older files still
import.

### What moves and what goes

| Today | After this stage |
| --- | --- |
| Overview's Sold and Sell plans rows | "From sales", and the Plans tab |
| Items' Owned and Sold | Each category's Pieces and Sold; every sale from "From sales" |
| Search field and category chips on Items | The Search button, and category pages |
| Export and import in Items' "…" | Settings |
| One list of every piece | Gone. Search covers all categories (P7) |
| Sorting by purchase date, asking price, lowest value first or your own order | Gone (P8) |
| Sorting sales by price, paid, gain or name | Gone; newest first (P9) |
| Exporting only what a filter shows | Gone; exports cover everything (P5) |
| Ordering categories by count | Gone; highest value first (P10) |
| Overview's Reverb asking-price line | Gone; each piece keeps its own until stage 5 |

Wishlist and Plans keep today's layout, their "…" menus and Wishlist's search field
until stage 6. An order dragged by hand stays stored but no longer shows.

## Acceptance criteria

- [ ] 1. The bar shows Collection, Wishlist and Plans with + beside it, in light and
  dark, on every screen that shows the bar today. + never covers content that can't be
  scrolled clear of it.
- [ ] 2. + adds a piece, a wish or a plan by tab, and a category's page pre-fills that
  category.
- [ ] 3. The total, Paid, Gain and From sales match what the version before shows for the
  same collection.
- [ ] 4. The chart ends at the total, and matches figures worked out by hand for a
  collection with buys, sales, value changes, a cleared value and a piece with no value.
- [ ] 5. Buying, or selling at the current value, never changes "in value", and selling
  a piece that had a value by then never changes the line before the sale.
- [ ] 6. Changing the period redraws the line, the change and the count of buys and sales
  together, and the choice survives a relaunch.
- [ ] 7. Every piece and every sale can be reached from exactly one category, whatever its
  path, letter case or number of parts, including one with no category.
- [ ] 8. Pieces can be organized three ways in both views. Sections add up to the
  category. Each category keeps its own choices after a relaunch.
- [ ] 9. Edit, Sell, Copy and Delete work from a row and from a square, and Delete asks first.
- [ ] 10. Photo, Audio, Displays, Microphones, Instruments, PC Components and Computers
  have seven different tints, in both modes, that stay the same when values change. Text
  and drawings on them keep the contrast `025` set.
- [ ] 11. Search finds a piece, a wish and a sale by each field listed, in the right
  scope, and opening a result leads back to the search.
- [ ] 12. The exports hold the same rows and columns as today's exports of everything,
  plus the PDF of sales. A
  file of pieces and a file of wishes are each recognized, and any other file is refused
  in words.
- [ ] 13. Delete everything removes all pieces, sales, wishes, plans and photos, and
  nothing if it is cancelled or the save fails.
- [ ] 14. Links that exist today still arrive at the right page. A link from a plan to a
  piece and from a bought wish to its piece come in stage 6.
- [ ] 15. With 500 pieces, Collection, a category and search open and scroll without a
  visible stall.
- [ ] 16. Every new screen fits a small iPhone, works at the largest text size, and is
  read sensibly by VoiceOver, the chart included.
- [ ] 17. Updating changes no stored piece, sale, wish or plan.
- [ ] 18. The person has compared the new screens with the prototype and approves them.

## Non-goals

- **Groups, brand and mount.** Stage 4.
- **The value check, eBay links and fees.** Stage 5, when Reverb goes.
- **New Wishlist and Plans layouts.** Stage 6.
- **Chart detail, Value/Gain and markers.** Stage 7. The chart here isn't tappable.
- **Records, Log, trades and adding several at once.** Stage 8.
- **Tab bar icons.** A spec of their own.
- **Choosing a category's tint.** Trove picks it.
- **Renaming a category everywhere at once.** Edit the pieces, or re-import.

## Decisions

1. **Three tabs, in words** (the person, 2026-12-24; the timing left to Claude).
2. **Names, chart behavior, tints for every category, one Delete everything and
   dropping the dragged order** (the person, 2026-11-30 to 2026-12-21, in the
   [decision log](https://claude.ai/artifact/6iGH4cKNuFy41tfxwE9BYg)).
3. **The person sees the Collection page and one category page beside the prototype
   before the rest is built**, as `025` did.

## Open questions

None.
