# 026 — Collection: Plan

**Status**: Draft — pending sign-off

Drafted 2026-12-25 against the approved `spec.md` (with its amended "How the chart counts" and
criterion 5), on branch `026-collection`. "The prototype" is
`design/elements/025-new-look/{template.js,style.css}` for layout and
`design/elements/026-collection/prototype/` for pictures and `logic.js`.

## Context

Today the Overview (`DashboardView`) and Items (`ItemListView`) each fetch the store on every
appear, and pass requests to each other through `AppRouter`. Values and their dates are already
stored (`016`: `Item.valueEntries`). The look, the shared pieces and the word tab bar exist (`025`).
So this spec is one new read model over the stored items, two pure calculations (categories with
their tints, and the value line), and new pages. **No model, relationship or stored field changes.**

## Readings (the plan builds to each; overturn any at sign-off)

- **R1 — A piece without a value** is in no money figure, on no line and in no count of buys, as
  on today's Overview, whose Spent also covers valued items only. It does count in "90 pieces".
- **R2 — A cleared value.** "The change ignores the drop" means a piece carries its last value
  through the gap, for the change only. A later value, or the sale, is measured from that one.
- **R3 — A sale's last move isn't drawn.** On the sale day the line goes from the total before to
  the total after. The difference between sale price and last value is in the change, not a spike.
- **R4 — A period longer than the collection** counts every buy, the first included, and the line
  starts on the first purchase's day. In a collection with no cleared values, All's change is then
  Gain plus From sales.
- **R5 — No category** is a category of its own, named "No category". A piece whose path has one
  part is under "No type".
- **R6 — Rows keep today's words** ("Sony E, Keep 3", "+$900 vs paid"). The age of a value belongs
  to the value check, stage 5. Row differences stay muted, `025`'s rule, though the prototype colors
  them on the Sold tab.
- **R7 — Settings from Wishlist's and Plans' "…"** goes to the same page, on the Collection tab.
  One Settings, not a page and a sheet, until stage 6 rebuilds those menus.
- **R8 — One piece without a value** opens its page directly, as today; two or more open a list.
- **R9 — From a category, "From sales"** goes to that category's Sold tab.
- **R10 — "This category" in search** is what is owned there, as in the prototype. Sold has a scope
  of its own.
- **R11 — "Get a blank template"** shares both templates in one share sheet.
- **R12 — "Wish"** is the word for a wanted thing wherever the app says "wanted item" or "wishlist
  item", since "item" goes.
- **R13 — Adding a wish** ends on the Wishlist, as today. Only a new piece opens its page.

## Proposed at planning

- **Q1. One shared read model, `CollectionLibrary`,** not a fetch per page. Collection, a category,
  the two lists and search read the same pieces, and opening a category must not fetch 500 again
  during the push. It is the one abstraction here, with five callers.
- **Q2. No caching beyond it.** A line over 500 pieces is one sort and one pass (§3), worked out when
  the period or the data changes and never in a view's body.
- **Q3. The chart is a `Shape`, not Swift Charts**: the prototype's exact inset, fill and end point,
  and nothing to tap in this stage.
- **Q4. Tints are worked out from the names in use, never stored** (§2).
- **Q5. The + leaves the screens** and joins the bar, drawn solid like the bar. The add sheets are
  presented once, by `ContentView`. No glass is left except the system's back button.
- **Q6. The Items list stays in the app until Phase 4**, behind a temporary link, so that import,
  export and search work at the first pause. It is then deleted, not adapted.
- **Q7. Code keeps `Item`.** Only words on screen change (P6). Renaming types would touch the store.

## Layout and files

```
Trove/Models/CategoryPlace.swift       new  which category and type a path is in (§1)
Trove/Models/CategoryTint.swift        new  the eight tints and who gets which (§2)
Trove/Models/PieceWorth.swift          new  one piece's worth over time (§3)
Trove/Models/ValueLine.swift           new  period, line, change, counts (§3)
Trove/Models/CollectionCopy.swift      new  the pages' sentences
Trove/App/CollectionLibrary.swift      new  the read model (§4)
Trove/App/BrowseChoices.swift          new  period and per-category choices (§4)
Trove/ViewModels/  CollectionViewModel, CategoryViewModel, SearchViewModel,
                   PieceActionsViewModel, PlanStartViewModel, ImportViewModel   new
Trove/Views/Collection/  CollectionView, CategoryView, CategoryOverview, PieceSections,
                   PieceSquare, PieceListView, ValueChart, ValueSection, FirstLaunchView   new
Trove/Views/Search/SearchView.swift    new
Trove/Views/Plans/PlanStartView.swift  new
Trove/Views/Shared/  MarginNumber (out of RuledRow), MeterBar   new
                     SideTabs, RowThumbnail, GearDrawingView, TabList, AddButton,
                     TroveButtonStyle   changed
Trove/App/  ContentView, WordTabBar, UITestSeed, UITestSeedCollection (new), TroveApp
Deleted in Phase 4: Views/Dashboard/ (OnwardArrow moves to Shared if still used),
  ItemListView, OwnedRows, SoldRows, DashboardViewModel, ItemListViewModel
```

New files land in synchronized folders. **No `.pbxproj` edit.**

## 1. Which category a piece is in (foundational)

```swift
nonisolated struct CategoryPlace: Equatable, Hashable, Sendable {
    let categoryKey: String   // "" when there is none
    let typeKey: String       // "" when there is none
    let categoryName: String  // as written; "" when there is none
    let typeName: String
    init(path: String)
}
```

Split at "/", trim each part, make any run of white space one space, drop empty parts. The first part
is the category, the second the type; the rest only shows on the row. A key is the part lowercased
with no locale. So "photo / Lenses", "/Photo/Lenses" and "PHOTO/lenses/Sony E" are all Photo, Lenses.
"", "/" and "  " are none. Every path gives exactly one key, so every piece is in one category
**by construction** (criterion 7), and pages filter on `categoryKey`, never on a prefix.

The name shown is the earliest created piece's spelling, owned or sold, today's rule
(`distinctPathsPreferringEarliestCasing`), then the lower `id` text if two were created at once. A
category someone named "No category" is a separate one (its key isn't empty).

`CategoryPathHelper` stays for the form, the Wishlist's chips and import.

## 2. Tints (foundational)

Eight tints and a neutral. Starting values, light tile / line, then dark. Tests decide; adjust until
they pass, brass, slate and green staying the prototype's.

| Tint | Light | Dark | First claim |
|---|---|---|---|
| brass | F4E8D3 / 7A4E14 | 383024 / DDB87A | photo, photography |
| slate | E7E9EA / 44566F | 2E333A / A9BCD8 | music |
| green | E6ECDF / 3F6246 | 2D362B / A3CBA8 | audio |
| teal | DDECEA / 24605F | 263736 / 8CCBC6 | displays |
| rose | F4E1E7 / 8A3F5A | 3B2B31 / E5A6BC | microphones |
| plum | EBE3F1 / 654A80 | 342D3B / C9B0DE | instruments |
| olive | ECEBCF / 5C5C1C | 34341F / CDCB84 | pc components |
| clay | F8E1D6 / 8F4426 | 3D2C24 / EBA483 | computers |
| neutral | F1EBDF / 6A6153 | 322E27 / B8AE9D | no category |

`CategoryTints(keys:)` takes the **set** of category keys in use (owned, sold and wishes) and gives
each a tint:

1. Listed keys, in the table's order, take their own. A second name for a taken tint ("photography"
   beside "photo") goes on to step 2.
2. The others, sorted by key, each prefer the tint numbered by a hash of the key written out here
   (FNV-1a over UTF-8, modulo 8; Swift's `hashValue` changes at every launch), and take the next free
   one if it is taken.
3. With all eight taken, a key gets its preferred tint. So up to eight categories differ, and past
   that they repeat.

It never sees a value, a date or an order. Two devices with the same categories agree, with nothing
synced. **Limit, stated**: adding or removing a category can change the tint of another that isn't in
the table, when both prefer the same one. The seven named ones never move.

`ThemeColors` gains `tints: [CategoryTint: (tile, line)]` in place of `tile` and `drawing`.
`GearDrawingView` stays the only file that names them. It takes `categoryPath:`, with no default, and
reads `\.categoryTints` from the environment, set by `ContentView` from the library; a key that isn't in the
map (a category being typed in the form) gets its preferred tint. `RowThumbnail`, `PhotoCarousel` and
`PhotoPickerField` pass the path on, so the compiler finds every caller. A wish keeps its outline on
the page, with its category's line color. Photos aren't tinted.

## 3. The value line (foundational, money)

Pure, `nonisolated`, whole days and cents. A day is a number (`Day`, days since a fixed date) made from
`ValueEntry.day`'s text or from a `Date` in the given time zone, as `ExportSchema.day` does.

```swift
nonisolated struct PieceWorth: Sendable, Equatable {
    let boughtOn: Day; let paidCents: Int
    let marks: [Mark]                 // day, cents or nil (cleared); oldest first, one per day
    let sale: (day: Day, cents: Int)? // written as a small struct
    init?(_ item: ItemFacts, today: Day)   // nil: owned and never valued (R1)
}
nonisolated enum ChartPeriod: String, CaseIterable { case month = "1M", halfYear = "6M", year = "1Y", threeYears = "3Y", all = "All" }
nonisolated struct ValueLine: Sendable, Equatable {
    let start: Day, end: Day
    let points: [Point]               // day, cents; two points on a day the total jumps
    let endCents: Int, changeCents: Int, buys: Int, sales: Int
    init?(_ pieces: [PieceWorth], period: ChartPeriod, today: Day, calendar: Calendar)
}
```

**One piece.** It starts at what was paid, on the purchase day. Between two marks with values the
worth is on a straight line; after the last one, and up to a cleared one, it is flat. From a cleared
mark it is off the line until the next value. A sold piece stays at its latest value until the sale
day; never valued, at what was paid (spec). Tidying, each a test:

- a mark before the purchase day counts as set on it (the last one wins); a value set on the purchase
  day replaces the paid price that day, and the difference is change;
- purchase, mark and sale days after today count as today, and a purchase after its own sale as the
  sale's day, since the total above has the piece either way;
- if the history doesn't end at the item's current value (`016` R2), the current value counts from
  today, so the line ends at the total;
- a sale **cuts** the piece's line at the sale day, wherever the line stands then. Later marks are not
  dropped before the cut: a sale recorded today for last month, on a line still climbing to a newer
  value, would otherwise flatten days already drawn (criterion 5). The change is the same either way.

**One exception to criterion 5, the spec's own**: selling a piece that never had a value puts it on the
line from its purchase day, where it was absent while owned. So earlier points do rise by what was paid.

**The start** is today less the period, by calendar, or for All the first purchase. A start before
the first purchase becomes the first purchase's day, with nothing owned before it (R4). What
happened on the start day is before the period; what happened after it, through today, is in it.

**The line** is every day in the period on which some piece jumps or bends, found by one sweep: each
piece adds its jumps and its changes of slope to a list, sorted by day, and a running total walks it.
Its last point is set to `endCents`, the whole-cent sum of current values, and a test holds the sweep's own
end to within a cent of it.

**The change** is worked out per piece, not from the drawn line, so gaps can't leak in (R2):

    change = Σ (worth at the end − worth at the start)
    worth at the start: the last value it had by then, or paid if bought in the period
    worth at the end: the sale price if sold in the period, or the last value it has

Pieces sold by the start day are left out. Rounded to cents once, at the end. For pieces without a
cleared value this equals the spec's formula, and a test compares the two over invented collections.

**Worked example** (criterion 4), typed into `ValueLineTests` as literals. Days are counted from the
period's start, 0, to today, 100. Dollars.

| Piece | Bought | Paid | Values set | Sold |
|---|---|---|---|---|
| A | −100 | 1,000 | −50: 1,100; 50: 1,300 | |
| B | 20 | 500 | 20: 500 | |
| C | −40 | 300 | −10: 400 | 60, for 350 |
| D | 10 | 200 | never | 80, for 260 |
| E | −20 | 600 | −5: 700; 30: cleared | |
| F | 40 | 900 | never | still owned |

| Day | Before | After | Why |
|---|---|---|---|
| 0 | | 2,300 | A 1,200, C 400, E 700 |
| 10 | 2,320 | 2,520 | D bought, 200 |
| 20 | 2,540 | 3,040 | B bought, 500 |
| 30 | 3,060 | 2,360 | E cleared, 700 |
| 50 | 2,400 | 2,400 | A reaches 1,300 and stays |
| 60 | 2,400 | 2,000 | C sold; it was 400 |
| 80 | 2,000 | 1,800 | D sold; it was 200 |
| 100 | | 1,800 | A 1,300, B 500: the total |

Change **+110**: A +100, B 0, C −50, D +60, E 0. By the formula: 1,800 − 2,300 − 700 bought + 610 sold
= −590, plus the 700 drop it ignores. **2 buys and 2 sales** (F isn't in the line). Paid 1,500,
Gain +300, From sales +110.
Selling B on day 90 for 500, or buying another at any price with no value change, leaves +110 alone.
Selling it changes no point before day 90.

## 4. The library, the choices, and speed

```swift
@Observable final class CollectionLibrary {
    struct Piece: Identifiable { let item: Item; let place: CategoryPlace; let worth: PieceWorth? /* id: persistentModelID */ }
    private(set) var owned: [Piece]         // highest value first; no value last; then name, then id
    private(set) var sold: [Piece]          // SaleOrder.newestFirst (areInSoldOrder, moved)
    private(set) var wishes: [WishlistItem] // not bought
    private(set) var categories: [CategoryFigures]
    private(set) var tints: CategoryTints
    private(set) var hasFailed: Bool
    private(set) var changes: Int           // bumped when the store saved or an import landed
    func load(); func loadIfStale()
}
```

One fetch of `Item` with `valueHistory` and `photos` prefetched, one of `WishlistItem`. It reads and
never writes; a test holds `context.hasChanges` false after a load (criterion 17).

**When it is stale**: a save on the store (`ModelContext.didSave`), `SyncMonitor.completedImports` or
`settledCount` moving, or a new day. **To verify first in T003**: that `didSave` arrives for the main
context, saved by the app and in memory. If it doesn't, the library gets `markChanged()`, called where
the app already saves and reloads, and the plan is amended. A page calls `loadIfStale()` on
appear and, only while it is showing, when `changes` moves. A page covered by another waits: changing a rating three pages deep must not
reload 500 pieces. Pull to refresh calls `load()`.

`CategoryFigures`: key, name, count, unvalued count, value, paid (valued pieces), gain, share, sales
totals (`SaleOutcome.totals`), the four top pieces, type names. Order: any piece owned, by value, then
name; then those all sold, by name (P10). "Main types" is up to three, by value. Share is of the
collection's value; between 0 and 1% it says "under 1%".

`BrowseChoices` over `UserDefaults`, `AppearanceStore`'s shape: `chart.period`, and per category key
`category.<key>.organize` and `.view`. Unknown text falls back to 3Y, Type and list. On this iPhone
only. An in-memory launch uses `TroveApp`'s wiped suite.

**Speed** (criterion 15). Expected cost is the load; `016` measured walking 500 items with six entries
each at 0.11 s. Measured in T025 over `-seedCollectionLarge`, on disk and in Release:
load ≤ 0.25 s; all five lines over 500 pieces ≤ 0.02 s; a keystroke in search ≤ 0.02 s; no main-thread
stop over 0.25 s when opening each of the three; under 1% of frames dropped in a scroll.
`CollectionSpeedTests` runs the first three with ten times the room, so a slow machine doesn't turn
it red, and prints the times. **Known risk**: `RowThumbnail` decodes a photo at full size. The large seed
puts a 12-megapixel photo on 60 pieces; if they miss the bar, T025 adds a downsampled copy
(`CGImageSourceCreateThumbnailAtIndex`, in `Image+Data.swift`, with an `NSCache`) and says so here.

## 5. Tabs, + and getting about

```swift
enum Tab: CaseIterable { case collection, wishlist, plans }
enum CollectionRoute: Hashable {
    case category(String), piece(UUID), wish(UUID), unvalued, sales, settings, search(category: String?)
    case oldItems                                   // temporary, Phases 2 and 3 (Q6)
}
var collectionPath: [CollectionRoute]; var wishlistItemID: UUID?; var plansPath: [UUID]
var adding: Adding?                                 // .piece(categoryKey:), .wish, .plan
func add()                                          // by tab; a category on top pre-fills it
func showPiece(_ id: UUID, categoryKey: String)     // [.category, .piece]
func showSettings(); func showPlan(_ id: UUID)
```

`tapTab` keeps its rules. The requests (`itemsRequest`, `wantsAddItemForm`) go with the Overview:
a route says the same thing. Every push still goes through `tabDestination`.

**The bar** (criterion 1). `WordTabBar` draws `HStack(spacing: 10)`: the words' capsule, then a 56 pt
`brass` circle with a 24 pt plus in `onBrass` and the bar's shadow. Centered, 16 at least from the sides.
At 390 pt and up the words have 17 either side; `ViewThatFits` steps to 14 and 11, which a 375 pt phone
needs. The + isn't a tab: it stands outside the tab bar's accessibility container and says "Add a
piece", "Add a wish" or "Start a plan". It is on every screen with the bar. The bar hides while search is
on top, which is a full screen.
`TabList` and `TabBarFade` lose the extra room for a floating button; content still ends 48 above the bar.

**Sheets.** `ContentView` presents `adding`. `ItemFormView` gains `startingIn: String?` (the category's
name) and `onSaved: (Item) -> Void`, which calls `showPiece` once the sheet has gone. The Wishlist and Plans reload when
`adding` returns to nil.

**+ on Plans** (`PlanStartView`): "What are you saving for?", then wishes with no plan, soonest first,
each with its how-soon word and cost. A tap calls `SellPlanStore.create`, saves, and opens
the plan. A refused save rolls back and shows its sentence in the sheet. With no wish left: one
sentence and "Add a wish".

**Back.** A pushed page keeps the system's bar and back button (`025` "As built"); its search button is a
trailing item without glass. Settings and the two lists do the same.

## 6. The pages: exact layout

Points at the default size; gutter 26. What `tokens.md` lacks is here. New type roles: `sectionHeading`
Subhead 22 like title, `smallFigure` Subhead 18 like title3, `axis` Inter 12 like caption, `searchInput`
Subhead 22 like title3, `lead` It 17 like body, line height 1.45.

**Header bar** (Collection): two 44 pt buttons at the right, Settings then Search, 22 pt glyphs,
`slider.horizontal.3` and `magnifyingglass`, ending 14 from the edge.

**`ValueSection`** (both pages): 30 above. Label over its rule ("Total value", or "Value"). `total` 58. 8. The
change, `italic`, all of it in its gain or loss color: "+$188 in value over the past 3 years", or
"No change in value over…". 14. The chart. 7. Start month and "Now", `axis`, `label`. 6. The period words:
five equal parts, 13.5, 40 high, the underline 22% in from each side of its part. 11. "Includes 5 buys and
7 sales", or "No buys or sales in this period", `italic`. Phrases: "the past month", "the past 6 months",
"the past year", "the past 3 years", "since you started". No value at all: "Not yet valued" and no chart.

**`ValueChart`**: full width × 124. The line from x = 3 to width − 7, y from 6 below the top to 8 above the
bottom. The range is lowest to highest plus 14% each way (5% of the highest if flat, $1 at least), never
below 0. Line 2, round joins, `brass`. The area under it to 1 above the bottom, `brass` at 8.5%. End
point radius 3.5 in a halo of 8 at 18%. A period change redraws at once under Reduce Motion, otherwise on
the app's curve. Never cut to the top or bottom edge at one day's length: start = end draws a flat line.

**Stats**: three `StatColumn`s 18 apart, 34 below: Paid, Gain, From sales. They stack at the accessibility sizes.

**Keeping it current** (Collection): section, with a small solid button "Show them" at the right; under it "3
pieces have no value yet", `rowTitle`, then `italic` "They aren't in the total."

**Categories**: 30 apart, 4 under the rule, no rules between. Margin number level with the name.
Name in `heading` and value in `stat`, on one baseline, 12 apart; 2; "10 pieces, 70% of the
collection" and the signed gain in color, `italic`; 12; four pictures 8 apart, 78 × 58.5, or a quarter of
the width less the gaps when that is narrower; 10; types joined by " · ", 13.5, `muted`. One button, read
as one. All sold: "Nothing here now, 3 sold" and no figure, pictures or types.

**Category page**: "10 pieces", title (`PageTitle`), 18, tabs, then:

- *Overview*: `ValueSection`; stats; **By type**, rows 17 apart, each name `rowTitle` with its count in
  `italic` and its value in `smallFigure`, 7, a bar 5 high, radius 3, `soft` under `brass`; **Next on your
  wishlist**, an outlined picture 78 × 58.5, name, how soon, its cost, then the "rated 1 or 2" sentence;
  **Up the most** and **Down the most**, two columns 18 apart, name then a whole percent. Up needs a gain
  and Down a loss; paid 0 is left out. Sections 38 apart, and one with nothing is absent.
- *Pieces*: 8 above. The three words, 13.5, 40 high, over a rule that stops 10 short of two 40 pt buttons (44 to
  the finger), list and squares, 21 pt glyphs, the chosen one `brass`, the other `label`. 10. Section header:
  14 above, 10 below; name in `sectionHeading`, `italic` "Type, 3 pieces", "Keep rating 4, 1 piece" or "Highest value first, 10 pieces";
  the section's value in `rowFigure`; an 18 pt chevron, turned when closed. 12 under a section. Rows are `ItemRow`, numbered through the whole page.
  Squares: two columns 18 apart, rows 20 apart, picture 4:3 across the column, radius 8; 9; name, `italic`
  line, value in `smallFigure`. One column at the accessibility sizes.
- *Sold*: 30; "Made on sales", the signed sum in `total` and its color; 8; "On 4 sales for $1,370"; 16; rows
  without numbers: "Sold Jun 2026, eBay", price, outcome.

Types are ordered by value, "No type" last; Keep from 5 to 1, only those with pieces. Un-valued
pieces come last in every section, and the section's sum says nothing of them; a section with no value
at all reads "No value yet". Tapping a type chooses Pieces and Type, opens that section and
scrolls to it. Closed sections last while the page is open.

**One `List` holds each page** through `TabList`, whatever the tab, so swipes work and the title scrolls. Rows are
views given plain rows and closures, **never the view model** (`025` "What a test can't tell you").
Every button inside a list row has an explicit style.

**The two lists**, "No value yet" and "Sales": `TabList` with the same rows. **Empty tabs**: "Nothing in Photo
yet." with Add a piece; "Nothing sold from here yet. When you mark a piece sold, it moves to this page and
stays in your charts up to the day it left."

**VoiceOver.** The chart is one element: "Value over the past 3 years", then "$13,240 now, from $5,000 in December
2023. Highest $15,100, lowest $5,000. Up $188 in value. Includes 5 buys and 7 sales." The period words
are buttons, one selected. A section header is a header and a button that says expanded or
collapsed. Margin numbers and bars are hidden.

## 7. Edit, Sell and Delete

`PieceActionsViewModel` takes over `delete(id:row:)`, `duplicate(id:)`, `markSold`,
`makeSaleFormViewModel` and `picturesACompletedPlan` from `ItemListViewModel`, over items handed in, not looked up in an array.
`.pieceActions(_:)` is the one modifier that hosts the edit sheet, the sale sheet, the delete alert and a
failure alert, on the category page and the two lists. A refused delete rolls back (`loadForDeletion()`
first), and **says so**, which today's list doesn't.
Swipes are today's, Copy included (open question 1). Touch and hold is a system `.contextMenu` with Edit,
Sell and Delete on a row and a square, Delete in red.

## 8. Search

`SearchView` is pushed on the Collection stack, bar and tab bar hidden, "Cancel" as the way out.
Pushed and not a cover, so a result opens over it, Back returns to it, and the words and scope are
still there. The cost: no drag back from search itself (`025` found that hiding the bar loses it). The field
takes the keyboard on first appearing, not on coming back.

Fields: name and path for all, serial number for pieces and sales, through `SearchMatching`. The scopes
are small tabs: Everything, the category if it came from one, Wishlist, Sold. Results run on in one list: pieces by value,
wishes soonest first, sales newest first. Second line: category and type; "On your wishlist"; "Sold Oct
2026". Nothing typed: "Finds names, categories, types and serial numbers." Nothing found: the
spec's sentence, without "here. Try Everything." when Everything is chosen.
Layout: 50 pt field line with a 20 pt glass, `searchInput`, "Cancel" in `brass` 14 beside it; 6; scopes; 14; rows.

## 9. Settings, export, import, Delete everything

Settings becomes a pushed page on `page`, not a sheet on `raise`. Its rows have two lines, 58 high at least,
padding 9: `rowTitle` over `italic`, and a chevron. The sheet's hosts and their color-scheme workaround go.

**Export** stays `exportEverythingAsCSV` and `…AsPDF`, byte for byte (criterion 12). What PDF covers is open question 2.

**Import.** `ImportService` gains `parse(at:timeZone:locale:) -> ParsedImport` (`.pieces(sheet)`, `.wishes(sheet)`), reading
the file once: the pieces' columns, then, on `wrongList` or missing columns, the wishes'. Neither: `ImportError.unrecognized`, "This
file isn't a list of pieces or wishes. Pieces need Name, Purchase Price and Purchase Date. Wishes need Name and
Estimated Cost. Nothing was imported." Every other error keeps its sentence. `ImportViewModel` holds
`ItemListViewModel`'s flow (review shown, planned again on confirm, one save, rollback) for either kind;
`.importsSpreadsheet(_:)` hosts picker, review and alert for Settings and the first launch. The Wishlist
keeps its own import until stage 6.

**Delete everything** (criterion 13). The alert counts at the tap: "90 pieces, 7 sales, 5 wishes and 2 plans go from
this iPhone and iCloud. Export a spreadsheet first if you might want them back." Zero kinds are left out; without
iCloud, so are its words. Plans are active and completed, `plannedRows()`'s count. It deletes every `Item` and `WishlistItem`, **bought
ones too**, then any `Photo` or `ValueEntry` left without an owner, and clears the device's market rows, in one save. Items and wishes call `loadForDeletion()` first. A
refused save rolls back and says nothing was deleted. `SettingsViewModel` gains `saveContext:` for that test. The drawn button is a red outline,
1.5 pt, 48 high: `TroveButtonStyle` gets `.danger` back, with a caller. `DeleteTarget` and the three rows go.

## 10. First launch and empty states

Nothing owned or sold: `FirstLaunchView`, over no chart. "Your gear, valued", "Start with one piece" at 47, 30, an outlined frame
220 high with the `range` drawing 250 wide, 22, the prototype's sentence in `lead`, 28, "Add a piece" solid and
full width, 10, "Import a spreadsheet" as a text button, centered, which opens the file picker. Header: Settings only. While
iCloud may still be bringing a collection in, today's "Catching up with iCloud" takes its place. A failed fetch reads "Couldn't read your collection"
with "Try again", not an empty state (`ROADMAP.md`'s house-wide note, for the screens built here).
All sold and nothing owned is not a first launch: $0, the chart, From sales and the categories.

## 11. Words

Every string on screen: item → piece, wanted or wishlist item → wish (R12). Not: `ExportSchema`'s headers, titles and file names, the
import's column names, identifiers, code. `WordingTests` scans string literals for `item(s)` with a list of the
allowed ones: a fact about views no other test reaches.

## 12. Example collection

`-seedCollection`, its own argument, gated on the in-memory store. Ninety owned pieces and twelve
sold in the seven categories of criterion 10, two or three types each, one path three parts long and one spelled in lower case; six without a value, one of them cleared; bought over
nine years, with two to six values each; five wishes, two with active plans, and one completed. Real product names, invented figures, a table in
`UITestSeedCollection.swift`. Written through `Item`, `setCurrentValue(_:at:)` in date order, `ItemSaleStore` and
`SellPlanStore`. Six pictures from `UITestSeedPicture`. `-seedCollectionLarge` repeats it to 500 with
renamed copies and the large photos of §4.

## 13. Tests

**At the first pause** `TroveUITests` and `TextSizeUITests` are out of date, because four tabs became three. They aren't run
until T023 and T024 re-point them. `CollectionUITests` (new, T013) covers the pages until then.

| What | Happens to it |
|---|---|
| `DashboardViewModelTests`, `DashboardWiringTests`, `OverviewScreenTests` | criterion 3's figures move to `CollectionLibraryTests` as literals **before** deletion; the rest go in T022 |
| `ItemListViewModelTests`, `ItemReorderTests`, `ItemListSidesWiringTests`, `ItemListScreenTests`, `SoldSortOrderTests` | delete, sell and copy cases move to `PieceActionsViewModelTests`, import to `ImportViewModelTests`, search to `SearchViewModelTests`, newest first to `SaleOrderTests`; sorts, scopes, sides and drags go |
| `ItemDeletionTests`, `ItemDuplicationTests`, `SaleRollbackTests`, `ValueRecordingTests` | same claims, new type |
| `AppRouterTests`, `WordTabBarTests`, `HeaderBarTests`, `TabBarFadeTests`, `MenuPolicyTests` (no glass at all), `ContrastTests`, `ThemeTests`, `ScreenFitTests`, `EmptyStateTests`, `StillSyncingTests`, `HeaderControlsWiringTests`, `ExportWiringTests`, `ImportWiringTests` | re-pointed |
| `SettingsViewModelTests`, `SettingsWiringTests`, `DeleteAllCopyTests`, `ImportServiceTests` | export cases **unedited**; delete and import rewritten |
| Copy suites | new words only |
| Model, store, sync, value history, CSV, PDF, market, photo and wishlist suites | untouched; a change there is a stop, words aside |

UI tests: deleted, those for sort and side switching on Items, export submenus, dragging a row on
Items, the Overview's order menu, the Sold and Plans cards, the three delete-all rows and four tabs.
Re-pointed, every other one that taps "Items" or "Overview", through one helper, `openPiece(named:)`.
Untouched, those that stay on Wishlist or Plans.

| # | Claim | Test |
|---|---|---|
| G1 | Every path has one category, and pages split the collection exactly | `CategoryPlaceTests`; `CollectionLibraryTests` over 40 paths |
| G2 | Eight distinct tints, the same after values, order or dates change; listed ones never move | `CategoryTintTests`, 200 shuffles, hash literals typed |
| G3 | Line on tile at least 4.5 in both modes, on `page` too; lines 0.06 apart, tiles 0.02 (Oklab) | `ContrastTests` |
| G4 | The worked example, every day and figure | `ValueLineTests` |
| G5 | Buying, or selling at the current value, leaves the change alone; no sale of a valued piece, back-dated ones included, moves an earlier point; the last point is the total; change is the formula | `ValueLineTests`, invented collections from a fixed seed |
| G6 | Total, paid, gain, sales are the old view model's | `CollectionLibraryTests`, compared with `DashboardViewModel` while both exist, then literals |
| G7 | Period changes line, change and counts together; choices survive a new store over the same defaults | `CollectionViewModelTests`, `BrowseChoicesTests`, keys typed |
| G8 | Sections add up to the category in all three orders | `CategoryViewModelTests` |
| G9 | A refused delete, sale or copy leaves the store as it was and shows a message | `PieceActionsViewModelTests` |
| G10 | Each kind of file recognized, others refused, a refused commit writes nothing | `ImportViewModelTests`, `ImportServiceTests` |
| G11 | Delete everything leaves no row of any model; cancelled or refused, all of them | `SettingsViewModelTests`, second context |
| G12 | Exports are unchanged | `ExportSchemaTests`, `SettingsViewModelTests`, unedited |
| G13 | Nothing shortened at 375 pt, three sizes, both modes | `ScreenFitTests`, new screens |
| G14 | + never covers the last content; pre-fills; opens the new piece over its category; search returns to itself | `CollectionUITests` |
| G15 | Reading writes nothing | `CollectionLibraryTests` |

## 14. What isn't covered, and limits

- **VoiceOver by ear**, and touch and hold on a real phone: the person's.
- **Deleted on another device while open**: the page waits for the import count, as today.
- **A refused delete on the piece's own page** stays silent and pending; that page isn't rebuilt here
  (`ROADMAP.md`, "Refused saves", 3). Reordering Items, that list's other silent save, goes.
- **Amounts in several currencies** are summed as if one, as today.
- **iCloud**: two steps go to `specs/SYNC-CHECKS.md`; no manual pass.

## Open questions (for the person)

1. **Copy.** Spec: "A row keeps its swipes for Edit, Sell and Delete." Today there is a fourth, Copy, which is
   the only way to duplicate a piece, and the table of what goes doesn't list it. Keep it (recommended, and built so), or drop it?
   T010.
2. **The PDF of everything.** Spec: exports "always cover everything" (P5), and "hold the same rows and columns as
   today's exports of everything". Today's PDF of everything leaves sold pieces out; a PDF of sold pieces exists
   only on the Items list, which goes. Add it as a third file (recommended), or leave sales out of the PDF? T017.
3. **Links that don't exist.** Criterion 14 names links from a plan to a piece and from a bought wish to its piece. Neither exists
   today. Test the links there are (recommended; those two belong to stage 6's pages), or add them now? T013, T023.
4. **The asking-price line.** The Overview's "Market · $18,400 · 12 of 34 items" isn't on the spec's page or in
   its table of what goes. Drop it now (recommended, Reverb leaves in stage 5), or keep it until then? T009.
