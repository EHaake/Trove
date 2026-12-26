# 026 — Collection: Tasks

**Status**: Signed off by the `skeptical-reviewer` 2026-12-25, after one re-review and a last fix to T006 by the orchestrator

Drafted against `spec.md` and `plan.md` in this directory, for branch `026-collection`. "Per plan §n" makes that section
the authority. G-numbers are plan §13's.

**Foundational phase**: **Phase 1** (T001–T004) — categories, tints, the value line, the library.
**Tasks marked `review: per-task`**: **T002** (money), **T010** (deletion), **T018** (import), **T019** (Delete
everything). Every other task gets the one review per phase.

House rules: one commit per task, with its ID. Per task, run only the suites it names, `scripts/verify.sh SuiteA
SuiteB`, and read the count. The full suites and the deliberate breaks run once, in T028. A test on saved data reads back
through a second `ModelContext`. Dates and time zones in tests are fixed. New source scans only where a task names one. No
`.pbxproj` edit, no dependency, no model change; if one seems needed, stop. After every run, account for each
new `Trove*.ips` in `~/Library/Logs/DiagnosticReports`. Implementers have no simulator: tasks marked
**[general-purpose]** go to that agent, on the simulators already allowed (Trove Look, Look 2, SE).

**Questions settled** at the end of `plan.md`; T009, T010, T015, T017 and T023 build to them.

---

## Phase 1 — Categories, tints and the value line (**foundational**) · walkthrough: none — calculations and example data; no screen reads them yet

- [x] **T001 — Which category, and which tint.**
  Per plan §1 and §2. `CategoryPlace`, `CategoryTint`, `CategoryTints(keys:)`; `ThemeColors.tints` beside `tile` and `drawing`,
  which T005 removes. Adjust the starting colors until G3 passes; brass, slate and green stay. Put the final values in plan §2's table and
  `design/tokens.md`.
  Pattern: `Trove/Models/GearDrawing.swift` (pure, table-driven); `ContrastTests.neighbouringSwatchesAreTellableApart`.
  Tests: new `CategoryPlaceTests`: about 40 literal paths (case, spaces, doubled and leading slashes, one and four parts, empty,
  "No category" typed); "Café" composed and decomposed: one key by its UTF-8 bytes, and one tint. New `CategoryTintTests` (G2): the seven names distinct; first names
  unchanged by any others, "Photo" by "Photography" included; Photography brass alone and moved only by Photo; eight distinct at eight; repeats only from nine; the hash of three names as literals. `ContrastTests` (G3).
  Files: `Trove/Models/{CategoryPlace,CategoryTint}.swift` (new), `Theme/ThemeColors.swift`, the tests, `design/tokens.md`.
  **Verify:** `scripts/verify.sh CategoryPlaceTests CategoryTintTests ContrastTests ThemeTests` green.

- [x] **T002 — The value line. `review: per-task`.**
  Per plan §3 whole. `Day`, `PieceWorth`, `ChartPeriod`, `ValueLine`. No SwiftUI, no store: `PieceWorth` is made from a plain
  `ItemFacts`, with one initializer from `Item`.
  Pattern: `Trove/Models/ValueHistory.swift`; `ValueHistoryTests` for fixed days.
  Tests: new `ValueLineTests` (G4, G5): the worked example's two tables as typed numbers, from a real 100-day span; every tidying rule; the
  sold piece never valued; a sale back-dated to between two values, every earlier point unmoved; plan §3's second example (bought in the period and since cleared: 1 buy, +50);
  the start day on a slope and inside a cleared gap; the cleared piece valued again (+), and sold while cleared; each period's start, with a leap day and a month
  end; a collection younger than the period; All as Gain plus From sales; bought today; nothing on the line → nil. G5 over 200
  invented collections from a fixed seed. Purchase dates near midnight in Tokyo and Honolulu.
  Files: `Trove/Models/{PieceWorth,ValueLine}.swift` (new), `TroveTests/ValueLineTests.swift` (new).
  **Verify:** `scripts/verify.sh ValueLineTests` green, re-run by the orchestrator.

- [x] **T002a — A value set after the sale, and three missing tests** (T002's review). A sold piece whose first value was set
  after the day it sold counts as never valued: at what was paid until then. An import dates its value the day of the import, so an old
  sale would otherwise slope towards it. Tests: that; the same day's sale and purchase, equal and unequal amounts; New York's purchase just after midnight in
  winter and summer; a piece bought for $0. `ChartPeriod.start` gets a Gregorian calendar whatever the phone's.
  **Verify:** `scripts/verify.sh ValueLineTests CollectionLibraryTests` green.

- [x] **T003 — The library and the remembered choices.**
  Per plan §4. **First** check that `ModelContext.didSave` arrives for the main context, on the default simulator and on the oldest iOS among the allowed ones (`xcrun simctl list` for its version,
  `TROVE_DESTINATION` to run there); if not, `markChanged()`, and amend §4. Move
  `areInSoldOrder` to `SaleOrder.newestFirst` in `Models/Sale.swift` and re-point its callers. `CollectionCopy` starts here.
  Pattern: `DashboardViewModel.load` for the figures; `AppearanceStore` for the choices.
  Tests: new `CollectionLibraryTests` (G1, G6, G15): G6 compares with `DashboardViewModel` over the seeds and types the results out;
  order of categories, all sold last; no category; a failed fetch; stale after a save, an import and a new day, and not otherwise; (G16) after a delete is saved and before any load, the row's copies are gone from every list and `item(_:)`, `wish(_:)` give nil. New
  `BrowseChoicesTests` (G7). `SoldSortOrderTests` runs unedited but for the name.
  Files: `Trove/App/{CollectionLibrary,BrowseChoices}.swift`, `Trove/Models/CollectionCopy.swift` (new), `Models/Sale.swift`, callers, tests.
  **Verify:** `scripts/verify.sh CollectionLibraryTests BrowseChoicesTests SoldSortOrderTests SellPlanViewModelTests SettingsViewModelTests` green, and `CollectionLibraryTests` green on the oldest iOS; both versions in the Done note.

- [x] **T004 — The example collection.**
  Per plan §12: `-seedCollection` and `-seedCollectionLarge`, each with its own guard.
  Pattern: `UITestSeed.look` and `shouldSeedLook`; `TroveApp.init`.
  Tests: `UITestSeedTests`: both refuse a stored collection with every flag set; 90 owned, 12 sold, 6 without a value, seven categories, 5 wishes,
  2 active plans and 1 completed; no value entry before its purchase; 500 in the large one.
  Files: `Trove/App/UITestSeedCollection.swift` (new), `Trove/App/{UITestSeed,TroveApp}.swift`, `TroveTests/UITestSeedTests.swift`.
  **Verify:** `scripts/verify.sh UITestSeedTests CollectionLibraryTests` green.

  **Phase 1 closes here — review, then run on.**

## Phase 2 — Collection and a category (the first look) · walkthrough: the Collection tab with its chart, any category's Overview, Pieces and Sold, the three-tab bar with + beside it, light and dark

- [x] **T005 — Drawings on their category's tint.**
  Per plan §2, last part. `\.categoryTints`; `categoryPath:` on `GearDrawingView`, `RowThumbnail`, `PhotoCarousel`, `PhotoPickerField` with no
  default; `RowThumbnail` gains a `width:` (56 by default; 78 and a column's width later), 4:3. `tile` and `drawing` go. Library made in `ContentView`.
  Pattern: `\.storageMode` for an environment value.
  Tests: `GearDrawingAssetTests`, `RowThumbnailTests` (a Music row draws slate; a photo no tint; a wish its line on the page), `ContrastTests`' owners.
  Files: those views and their callers, `Trove/App/ContentView.swift`, tests.
  **Verify:** `scripts/verify.sh GearDrawingAssetTests RowThumbnailTests PhotoCarouselTests PhotoPickerFieldTests ContrastTests ThemeTests` green.

- [x] **T006 — Three tabs; the Overview goes.**
  Per plan §5: the new `Tab`, `CollectionRoute`, `collectionPath`, `showPiece`, `showPlan`; the old paths, requests and `DashboardScope` go. A plain `CollectionView`: header, title, pull to refresh, the sheet of
  Settings, and the text button "All items (temporary)". **Deleted**: `DashboardView`, `SoldCard`, `PlansCard`, `OnwardArrow`. `DashboardViewModel` and its suite stay (T022), `ValueRuler` too (T008). **Temporary**: `.oldItems` pushes
  `ItemListView`, which opens pieces through `collectionPath`, loses its requests, and gets a text "Back" in its header, since it hides the system's bar. The two lists keep their floating + until T006a. `PlansView` loses `wantsActivePlans`.
  Pattern: `ContentView`, `WordTabBar` as they are.
  From Phase 1's review: the library stays stale while `modelContext.hasChanges` is true after a load, since a refused delete left pending can be rolled back later without a save; and
  `anImportTakesTheCopiesOfWhatItDeleted` runs over the store on disk too. `CollectionLibraryTests` joins the Verify line.
  Tests, per plan §13's second and third rows: `AppRouterTests` rewritten: routes, `showPiece` leaves the category behind it, tab taps. `WordTabBarTests`: three names. `DashboardWiringTests` deleted; `OverviewScreenTests` cut to the bar's case; `DashboardMarketWiringTests` out of `MarketWiringTests`;
  the overview cases out of `ScreenFitTests` (four), `GainOrLossTests` (two), `PageTitleTests` (two), `HeaderControlsWiringTests`, `MenuPolicyTests`' table, `ContrastTests` only if a path moved; `SettingsWiringTests`, `PullToRefreshTests`, `StillSyncingTests`' two handoffs, `TabBarFadeTests`, `ItemListSidesWiringTests` name the
  new screen or path; `SoldStateWiringTests`' list loses the card; `PlansAndSellPlanScreenTests` loses its `showActivePlans()` step. The Items cases that only a request could open — sold, one category and un-valued in
  `ScreenFitTests`, `.soldTotals` in `GainOrLossTests` — are deleted with the requests: that screen is temporary, and T010's and T012's cases replace them. The Done note lists each deleted case as gone or as T009's.
  Files: `Trove/App/{ContentView,WordTabBar}.swift`, `ViewModels/AppRouter.swift`, `Views/Dashboard/*` but `ValueRuler.swift`, `Views/Items/ItemListView.swift`, `Views/Plans/PlansView.swift`, `Views/Collection/CollectionView.swift` (new), and those suites.
  **Verify:** `grep -rnE "DashboardView\b|DashboardScope\b|SoldCard\(|PlansCard\(|OnwardArrow|itemsRequest|wantsAddItemForm|wantsActivePlans|overviewPath|itemsPath|showActivePlans|showSoldItems|showUnvaluedItems|showItems\(|showItem\(|startAddingItem" Trove TroveTests --include=*.swift` finds comments at most; `scripts/verify.sh AppRouterTests
  WordTabBarTests OverviewScreenTests MarketWiringTests ScreenFitTests GainOrLossTests PageTitleTests HeaderControlsWiringTests MenuPolicyTests ContrastTests SettingsWiringTests PullToRefreshTests StillSyncingTests TabBarFadeTests ItemListSidesWiringTests SoldStateWiringTests PlansAndSellPlanScreenTests DashboardViewModelTests` green.
  **Done, and what later tasks owe.** T009 writes again: what stays true of `DashboardWiringTests`; `OverviewScreenTests`' page as the prototype's, the scrolled title bar, a long figure on one line, the largest size, each part spoken as
  one, no value claims none; `ScreenFitTests.overview`; `GainOrLossTests.overviewGain` and `overviewSoldCard`; `PageTitleTests`' root page. T010 and T012: `itemsSold`, `itemsNoneInCategory`, `itemsAllValued`, `itemsNoneSold`, `soldTotals`. T011:
  `overviewOfACategory` (two suites). T020: `anEmptyCollectionShowsOnlyThatItIsEmpty`, `overviewEmpty`. Gone: `theArrowStandsOnTheRule`, `aRequestFromAnotherTabShowsTheTopOfTheList`, the Overview's menu tests, the request tests on Items' sides.
  `CollectionRoute` has `category`, `piece` and `oldItems`; T010, T011, T016 and T017 each add their own in `AppRouter.swift`. `.category` shows the old list until T011. T022 also deletes `SaleCopy.cardHeader`, `SellPlanCopy.cardHeader` and `cardHint`,
  `ValueCopy.leftOut`, `categorySwatches` and the `TabDashboard` image.

- [x] **T006a — + beside the bar.**
  Per plan §5 (*The bar*, *Sheets*). `AddButton` becomes the solid circle in `WordTabBar` and leaves both lists, `hasAddButton` with it; `adding`, `add()` and the forms' sheets in `ContentView`; the form's `startingIn:` and `onSaved:`; `loadIfStale()` and the lists' reload when `adding`
  returns to nil. On Plans + opens the wish form until T007.
  Pattern: `WordTabBar`; `ItemListView`'s and `WishlistView`'s own add sheets.
  Tests: `AppRouterTests`: + by tab, pre-filled only with a category on top. `WordTabBarTests`: + 56 round, 10 from the words, both inside the screen at 375 and 390, not in the tab bar's container. `MenuPolicyTests`: no glass at all; `HeaderControlsWiringTests`' glass test for the + goes. `ItemFormViewModelTests`: pre-filled category.
  Files: `Trove/App/{ContentView,WordTabBar}.swift`, `ViewModels/{AppRouter,ItemFormViewModel}.swift`, `Views/Shared/{AddButton,TabList,TabBarFade}.swift`, `Views/Items/{ItemFormView,ItemListView}.swift`, `Views/Wishlist/{WishlistView,WishlistFormView}.swift`, `Views/Plans/PlansView.swift`, tests.
  **Verify:** `scripts/verify.sh AppRouterTests WordTabBarTests MenuPolicyTests HeaderControlsWiringTests ItemFormViewModelTests HeaderBarTests TabBarFadeTests ItemListScreenTests WishlistScreenTests PlansAndSellPlanScreenTests` green.

- [x] **T007 — + on Plans.**
  Per plan §5 (*+ on Plans*); `PlanStartViewModel`, `PlanStartView`.
  Pattern: `WishlistDetailViewModel`'s create-a-plan intent; `PurchaseFormView` for the sheet and its refused save.
  Tests: new `PlanStartViewModelTests`: only wishes with no plan, not bought, soonest first; a tap stores a plan and names it; a refused save leaves none and shows a sentence; none left. `ScreenFitTests`: both states.
  Files: `Trove/ViewModels/PlanStartViewModel.swift`, `Trove/Views/Plans/PlanStartView.swift` (new), `ContentView.swift`, tests.
  **Verify:** `scripts/verify.sh PlanStartViewModelTests ScreenFitTests` green.

- [x] **T008 — The chart and the shared drawn pieces.**
  `BrowseChoices` is made in `TroveApp`, over the wiped suite on an in-memory launch. Per plan §6: `ValueChart`, `ValueSection`, `MeterBar`, `MarginNumber` out of `RuledRow`, `SideTabs` with a small size and equal parts, the new type roles. The chart's
  spoken sentence is `CollectionCopy`'s.
  Pattern: `ValueRuler`; `SideTabs`; `RuledRowTests` for rendering.
  Tests: new `ValueChartTests`: rendered at 338 × 124, the line's ends at x 3 and 331, within its box for flat, rising, one-day and $0 lines, a jump vertical; spoken sentence and change line as literals, "No change"
  included; the bar's case from `OverviewScreenTests`, for `MeterBar`. Then `ValueRuler` and `OverviewScreenTests` go, and `ContrastTests`' owner is `MeterBar`. `RuledRowTests` unedited. `TypeGrowthTests`: the new roles.
  Files: `Views/Collection/{ValueChart,ValueSection}.swift`, `Views/Shared/{MeterBar,MarginNumber}.swift` (new), `Views/Dashboard/ValueRuler.swift` (deleted), `RuledRow.swift`, `SideTabs.swift`, `Theme/ThemeTypography.swift`, tests.
  **Verify:** `scripts/verify.sh ValueChartTests RuledRowTests TypeGrowthTests ThemeTests ContrastTests` green; `Trove/Views/Dashboard` is gone.

- [x] **T009 — The Collection page.**
  Per plan §6; §4 for loading. `CollectionViewModel`. The eyebrow "90 pieces in 7 categories". Header with Settings; Search joins in T016. The temporary button of T006 moves to the foot. "Show them" and "From sales" go to T010's lists; until then `.oldItems`.
  While showing, the page loads again when `library.changes` moves.
  Pattern: the plain `CollectionView` on `TabList` from T006; `git show main:Trove/Views/Dashboard/DashboardView.swift` for the deleted tests' subject.
  Tests: new `CollectionViewModelTests` (G7): line, change and counts move together; one un-valued piece names itself; nothing valued; nothing owned but sales. `ScreenFitTests`: over the
  example collection, un-valued only, all sold. A category row's words and its one spoken element. The cases T006 listed as this task's, in `ScreenFitTests`, `GainOrLossTests` and `PageTitleTests`. The eyebrow for 0, 1 and many.
  Files: `Trove/ViewModels/CollectionViewModel.swift` (new), `Views/Collection/CollectionView.swift`, `CollectionCopy.swift`, tests.
  **Verify:** `scripts/verify.sh CollectionViewModelTests CollectionLibraryTests ScreenFitTests GainOrLossTests PageTitleTests` green; each of T006's listed cases has a name here.

- [x] **T010 — Edit, Sell, Delete and Copy, and the two lists. `review: per-task`.**
  Per plan §7 and §6 (*The two lists*). `PieceActionsViewModel` with `saveContext:`; `.pieceActions(_:)`; `PieceListView` for `.unvalued` and `.sales`; rows given plain values and closures. `SoldItemRow` per plan
  §6 (*Sold*). `ItemListView` keeps its own copy until T022.
  Pattern: `ItemListViewModel.delete`, `duplicate`, `markSold`; `OwnedRows`.
  Tests: new `PieceActionsViewModelTests` (G9): each action on a second context; the twin sharing an `id` stays; each refused, the row stays and there is a message; market rows cleared; photos and history gone.
  `SoldItemRowTests`: the new line.
  Files: `Trove/ViewModels/PieceActionsViewModel.swift`, `Views/Collection/PieceListView.swift` (new), `SoldItemRow.swift`, `CollectionView.swift`, tests.
  **Verify:** `scripts/verify.sh PieceActionsViewModelTests SoldItemRowTests ItemDeletionTests ItemDuplicationTests SaleRollbackTests ScreenFitTests` green, re-run by the orchestrator.

- [x] **T010a — A copy keeps its photo's credit, and a stale test** (found in T010). A copied piece's stock photo keeps its author, license and source, through one way
  to copy a `Photo` that can't leave them out; the Wishlist's copy stays on `ROADMAP.md`. It keeps `year` and `reverbProductID` too (T010's review; `002` Q4), and no market rows. `ItemListSidesWiringTests` still looks for `isAddingItem = true`, which T006a moved.
  **Verify:** `scripts/verify.sh PieceActionsViewModelTests ItemListSidesWiringTests` green.

- [x] **T010b — What T010's review found around it.**
  (1) A refused delete on a piece's or a wish's own page is undone and says so (`ROADMAP.md` "Refused saves", 3): left pending, a Copy or Sell in the new lists would carry it out. (2) `.piece` in
  `CollectionRoute` opens the row that was tapped, not the first with its `id`, so of two pieces sharing one the right one is opened and deleted. (3) An edit or sale sheet closes when its row is gone.
  (4) Tests: the new delete's path in `ValueRecordingTests.RefusedPath`; after a refused delete the live object keeps its links.
  Files: `ItemDetailViewModel.swift`, `WishlistDetailViewModel.swift`, `AppRouter.swift`, `PieceListView.swift` and callers, tests.
  **Verify:** `scripts/verify.sh PieceActionsViewModelTests ItemDetailViewModelTests WishlistDetailViewModelTests ValueRecordingTests ItemDeletionTests AppRouterTests CollectionScreenTests` green, re-run by the orchestrator.

- [x] **T011 — A category's page, and its Overview.**
  Per plan §6. `CategoryViewModel`, `CategoryView` (tabs, bar), `CategoryOverview`.
  Pattern: `ItemDetailView` for a pushed page's bar; `PlansView` for tabs in a `TabList`.
  Tests: new `CategoryViewModelTests`: figures are the library's; types with bars that add up; the soonest wish; the sentence about 1 and 2; up and down, with paid 0, all up, and one piece; each part absent when empty.
  `ScreenFitTests`.
  Files: `Trove/ViewModels/CategoryViewModel.swift`, `Views/Collection/{CategoryView,CategoryOverview}.swift` (new), tests.
  **Verify:** `scripts/verify.sh CategoryViewModelTests ScreenFitTests` green.

- [x] **T012 — Pieces and Sold.**
  Per plan §6. `PieceSections`, `PieceSquare`; list and squares; the remembered choice; a type tapped on the Overview; both empty texts.
  Pattern: `OwnedRows` for swipes; `PieceListView`.
  Tests: `CategoryViewModelTests` (G8): three orders, sums, numbers running through, un-valued last, "No type" last, closing one section, choices per category over a new store. `ScreenFitTests`: list, squares
  and Sold at three sizes.
  Files: `Views/Collection/{PieceSections,PieceSquare}.swift` (new), `CategoryView.swift`, `CategoryViewModel.swift`, tests.
  **Verify:** `scripts/verify.sh CategoryViewModelTests BrowseChoicesTests ScreenFitTests` green.

- [x] **T012a — What the pictures showed** (compared 2026-12-25, before T014).
  (1) A medium set of drawings for a square, whose lines come out 1.5 pt at 160 wide as the prototype's do: large gives 1.05 and small 1.9. From `scripts/gear-drawings.sh`. (2) Sale rows, in Sold and in "Sales": the outcome signed and in color,
  short, spoken in words; pictures not faded. The old list and search keep theirs. (3) The Settings glyph is the prototype's two sliders. (4) `design/tokens.md` has the new type roles, small and even tabs, and the glyphs.
  **Verify:** `scripts/verify.sh GearDrawingAssetTests SoldItemRowTests PieceListScreenTests CategoryScreenTests GainOrLossTests HeaderControlsWiringTests CollectionScreenTests ContrastTests` green.

- [x] **T012b — + from an open page shows the new one** (Phase 2 review). `showPiece` and `showPlan` can swap one value for another of the same case at the same depth; the old page may stay, and Edit or Delete there act on
  the old piece. Prove it first: + from an open piece; + in Photo saved as Music, then Back; + from an open plan. The fix is `.id(value)` in `tabDestination(for:)`.
  Also: the period words are spoken as "1 month" to "3 years", and rows are announced as buttons, as squares are.
  **Verify:** `scripts/verify.sh CollectionScreenTests PlansAndSellPlanScreenTests WordTabBarTests AppRouterTests` green, with the three cases in them.

- [x] **T013 — The way through, in the running app.**
  New `CollectionUITests`, over `-seedCollection`, default and largest size on the small phone (G14): the bar on every page; the last content of Collection, a category's three tabs and both lists scrolls clear of bar and +; a period
  tapped changes the chart's spoken words; a type opens in Pieces; Delete by swipe asks, after "Keep" the row is still there (a swipe with a destructive role takes it away; no unit test sees that), and deletes; a row opens its piece; + in Photo pre-fills it, saves and opens the piece, and Back is Photo; + on Plans opens a plan; Settings, export, import and
  search are reachable. G16: delete a piece from its own page, and its category is there without it; delete the wish a category shows, on the Wishlist, and return to that category.
  Pattern: `TroveUITests.testEveryScreenEndsAboveTheTabBar`, its helpers copied, not shared.
  Files: `TroveUITests/CollectionUITests.swift` (new).
  **Verify:** `scripts/verify.sh TroveUITests/CollectionUITests` green on the default simulator and "Trove SE".

- [x] **T014 — Beside the prototype. [general-purpose]**
  One dispatch per page: Collection; category Overview; Pieces as list and squares; Sold. Launch with `-uiTesting -seedCollection`; light and dark at 390 or the nearest width; then the small phone, and the largest text. Sheets with the prototype's
  picture on the left and ours on the right, whole page and first screen, saved to `design/elements/026-collection/checkpoint/`. Report each difference in size, spacing, weight or alignment with its number from `style.css`, apart from
  what later stages add. Then the seven tints together, both modes.
  Routine differences go to the implementer as T014a and the sheets are taken again **before** the pause.
  **Verify:** the sheets exist and open; the list of differences is empty or each has a reason in the Done note.

- [x] **T014a — What the sheets showed.** (1) At the accessibility sizes the scrolled title in Collection's bar grows, though a category's stays small: hold it as the system does. (2) There, "Keeping it current" sits on "Show them": the button goes
  under the rule, with room. (3) At 375 pt and the largest ordinary size a row's margin number touches its picture. (4) Sheet 8 and a 375 pt sheet 9, from hosted renders at 375: Collection top and end, a category's Overview, Pieces, squares and Sold.
  (5) "From sales" on a category's Overview switches to Sold but leaves the page scrolled; at the largest size the three words are off screen. It goes to the page's top, as a type goes to its section. Tapping a tab by hand keeps its place.
  Done: (3) was the test host's fault, not the app's: its text recorder draws shrunk text unshrunk after a live size change. The app is unchanged there; a test over four screens guards it, drawn without the recorder.
  **Verify:** `scripts/verify.sh HeaderBarTests CollectionScreenTests CategoryScreenTests RuledRowTests ScreenFitTests` green; the sheets exist.

- [x] **T014b — The old list's menu on the small phone.** `CollectionUITests` on "Trove SE", largest size: 19 of 20. The test closed the "..." menu by tapping a fixed point that lies on "Import from CSV" there. The test now taps under the menu's last row; the app is unchanged.
  The same fixed point is in `TextSizeUITests.swift:89` and `TroveUITests.swift:1310` (`tapOutsideMenu`): change both in T028 before the full UI run, if they still exist.

- [x] **T014c — Softer tints, and a graphics card** (the coordinator's, 2026-12-26). (1) Teal, rose, plum, olive and clay come down to the strength of the prototype's three: no tile or line has more chroma (Oklab) than brass's in the same mode, and the
  floors in `CategoryTintTests` stay as they are. (2) `graphicscard.svg`, small and large, joins the drawings: PC components, graphics cards and GPUs; keyboards keep theirs.
  Files: `ThemeColors`, `GearDrawing`, `Assets.xcassets/Gear` (by `scripts/gear-drawings.sh`), their tests, `design/tokens.md`.
  **Verify:** `scripts/verify.sh CategoryTintTests ContrastTests ThemeTests GearDrawingTests GearDrawingAssetTests` green.
  Done: rose is the coordinator's value; the others moved the least that passes. Teal and plum stay near what they were: the floors hold them away from slate, green and rose. A computer's keyboard keeps the computer drawing (025), the only keyboard drawn being a piano's.
  Left: under PC Components a type called Cases gives the suitcase (T014d).

- [x] **T014d — A computer keyboard and a PC tower** (the coordinator's, 2026-12-26). `computerkeyboard.svg` for keyboards under PC Components or Computers; a music keyboard keeps the piano's. `pctower.svg` for PC cases, desktops and any PC component with no better match, in place of the suitcase and of T014c's graphics card, which stays for graphics cards and GPUs.
  Files and pattern: as T014c. **Verify:** `scripts/verify.sh GearDrawingTests GearDrawingAssetTests` green, and any suite that pins a drawing.
  Done: filed as plain Computers, the name picks only a tower or a keyboard, and the laptop stays if it names anything else. A keyboard with no context still gets the piano's. `design/tokens.md` has the rule; 025's plan is history.

  **Phase 2 closes here — review, then PAUSE for the person**, with the sheets. The report says: search, export of a part, sorting and import are for now under
  "All items (temporary)" at the foot of Collection; Settings opens from the header; words still say "item" in places; an empty collection still shows a plain page.
  It also tells them how a sale moves the chart (the spec's amendment of 2026-12-25, which they haven't seen), and what selling a never-valued piece does to earlier days (plan §3), and the five questions settled at the end of `plan.md`.

## Phase 3 — Search, Settings and the first launch · walkthrough: search from Collection and from a category; touch and hold; Settings as a page; import a file; Delete everything on example data; an empty app

- [ ] **T015 — Touch and hold.**
  Per plan §7, last sentence, on rows, squares and sales rows (Delete alone there, as their swipe).
  Pattern: `DetailOverflowMenu`'s rows; `DestructiveColourPolicyTests`.
  Tests: `CollectionUITests`: from a square and from a row, the four choices (Edit, Sell, Copy, Delete) do the right thing. `MenuPolicyTests` still green.
  Files: `PieceSections.swift`, `PieceSquare.swift`, `PieceListView.swift`, tests.
  **Verify:** `scripts/verify.sh MenuPolicyTests DestructiveColourPolicyTests TroveUITests/CollectionUITests` green.

- [ ] **T016 — Search.**
  Per plan §8. `SearchViewModel`, `SearchView`, the button on both pages, the bar hidden.
  Pattern: `SearchMatching`; `SearchSheet` for a field that takes the keyboard.
  Tests: new `SearchViewModelTests`: a piece, a wish and a sale by each field; each scope; a bought wish never; order; both "nothing" sentences. `CollectionUITests`: keyboard up, open a result of each kind, Back returns to the same words and
  scope, Cancel. `ScreenFitTests`.
  Files: `Trove/ViewModels/SearchViewModel.swift`, `Trove/Views/Search/SearchView.swift` (new), `CollectionView.swift`, `CategoryView.swift`, `WordTabBar.swift`, `AppRouter.swift`, tests.
  **Verify:** `scripts/verify.sh SearchViewModelTests AppRouterTests ScreenFitTests TroveUITests/CollectionUITests` green.

- [ ] **T017 — Settings as a page.**
  Per plan §9 up to *Import*, R7, R11. Pushed on the stack of the tab it was opened from: `WishlistRoute` in place of `wishlistItemID`, `PlansRoute` in `plansPath`; the two exports, templates in one row, Market, iCloud and About as they are; four sheets (the old Items list's too, whose row now calls `showSettings()`) and `sheetColorScheme` go. The PDF export gains a document of sold pieces.
  Pattern: `SettingsView`'s own rows.
  Tests: `SettingsViewModelTests` with every export test **unedited** (G12); both templates in one set. `SettingsWiringTests`: every tab reaches Settings. `AppRouterTests`: `showSettings()` keeps the tab, and a tap on it goes back to its first screen. `CollectionUITests`: Settings from Wishlist and from Plans, and Back is that list. A live change of appearance recolors the page (hosted). `ScreenFitTests`.
  Files: `Views/Settings/SettingsView.swift`, `ViewModels/{SettingsViewModel,AppRouter}.swift`, `ContentView.swift`, `ItemListView.swift`, `WishlistView.swift`, `PlansView.swift`, `CollectionView.swift`, `Theme/AppearanceChoice+Theme.swift`, tests.
  **Verify:** `scripts/verify.sh SettingsViewModelTests SettingsWiringTests AppRouterTests WordTabBarTests ExportWiringTests AppearanceStoreTests AppearanceChoiceTests ExportSchemaTests ScreenFitTests TroveUITests/CollectionUITests` green.

- [ ] **T018 — One import for both kinds of file. `review: per-task`.**
  Per plan §9 (*Import*, *One at a time*). `parse(at:)`, `ImportError.unrecognized`, `ImportViewModel`, `.importsSpreadsheet(_:)`, the Settings row, `isBusy` over both, the two new sentences in `ImportCopy`. `-seedImport` feeds it the pieces file.
  Pattern: `ItemListViewModel.importCSV`, `confirmImport`, and `WishlistViewModel`'s twins.
  Tests: `ImportServiceTests`: every shipped layout of each list recognized, with columns moved; the template of each; neither; empty; unclosed quote; Latin-1; off the main thread. New `ImportViewModelTests` (G10): each kind through review to
  the store; cancel; a changed collection; a refused save on a second context. `ImportCopyTests`' cases: both sentences, typed. `SettingsViewModelTests` (G17): with an import held open no export starts, and with an export held open no import does. The review UI test, from Settings.
  Files: `Trove/Import/ImportService.swift`, `Trove/ViewModels/ImportViewModel.swift` (new), `SettingsViewModel.swift`, `SettingsView.swift`, `TestSupport.swift`, tests.
  **Verify:** `scripts/verify.sh ImportServiceTests ImportViewModelTests SettingsViewModelTests WishlistViewModelTests ItemListViewModelTests ImportColumnsTests ImportSchemaTests ImportWiringTests DocsSampleTests` green, re-run by the orchestrator.

- [ ] **T019 — Delete everything. `review: per-task`.**
  Per plan §9, last part. `DeleteAllCopy` and `DeleteTarget` replaced; `.danger` button.
  Pattern: `SettingsViewModel.confirmDeleteAll`; `SaleRollbackTests` for a refused save.
  Tests: `SettingsViewModelTests` (G11): over `-seedCollection`'s data plus a bought wish with no plan, a photo and a value entry without owners: no row of any model on a second context, market rows cleared; cancelled, and refused by both the seam and a
  store that refuses saves, every row, link and photo as before, and a message; (G17) refused while an export or an import is held open, and they while it is; only bought wishes left: enabled, and they go. `DeleteAllCopyTests`: all four kinds, one of each, some at zero, only bought wishes, with and without iCloud. `DestructiveColourPolicyTests`.
  Files: `Models/DeleteAllCopy.swift`, `SettingsViewModel.swift`, `SettingsView.swift`, `TroveButtonStyle.swift`, tests, `specs/SYNC-CHECKS.md` (two steps: it reaches the other device whole; both devices show the same tints).
  **Verify:** `scripts/verify.sh SettingsViewModelTests DeleteAllCopyTests DestructiveColourPolicyTests` green, re-run by the orchestrator; `grep -c "026" specs/SYNC-CHECKS.md` at least 1.

- [ ] **T020 — First launch, still syncing, and a failed read.**
  Per plan §10.
  Pattern: `EmptyStateView`; `StillSyncingTests`.
  Tests: `CollectionViewModelTests`: which of the four states; `Page` gains `hasFailed`, since a failed read now looks like an empty collection. `StillSyncingTests`, `EmptyStateTests` re-pointed. `ScreenFitTests`: at 375 × 667 and the largest size. `CollectionUITests`: an empty app, Add a piece, and the page fills; (G16) Delete everything over the example collection, then Back, and it is the first launch, from Wishlist's Settings too.
  Files: `Views/Collection/FirstLaunchView.swift` (new), `CollectionView.swift`, `CollectionViewModel.swift`, tests.
  **Verify:** `scripts/verify.sh CollectionViewModelTests StillSyncingTests EmptyStateTests ScreenFitTests TroveUITests/CollectionUITests` green.

- [ ] **T020a — Beside the prototype. [general-purpose]**
  As T014, for search (empty, results, nothing found), Settings and the first launch.
  **Verify:** as T014.

  **Phase 3 closes here — review, then PAUSE for the person.**

## Phase 4 — Words, and what goes · walkthrough: the finished app beside the prototype (criterion 18), with "piece" everywhere and no temporary link

- [ ] **T021 — Piece and wish.**
  Per plan §11, R12. About 125 strings in 37 files, spoken labels included. Record each allowed "item" with its reason.
  Pattern: `MarketVocabularyTests`.
  Tests: new `WordingTests`; the copy suites' expected words. **No export suite changes**: a diff there is a stop.
  Files: what `grep` finds under `Trove/`; the copy suites; `design/tokens.md`.
  **Verify:** `scripts/verify.sh WordingTests ExportSchemaTests PDFComposerTests ImportServiceTests ItemDeleteCopyTests SaleCopyTests SellPlanCopyTests MarketCopyTests SettingsViewModelTests` green.

- [ ] **T022 — The Items list and the old view models go.**
  Per plan's file list and §13's first table. Move the listed cases first, then delete the views, `ItemListViewModel`, `DashboardViewModel` (its view went in T006), `.oldItems` and the temporary button. `documentTitle` and its neighbors move beside the export that uses them. `ImportService.parseItems` goes, the
  protocol's and both spies'; `parseWishlist` stays, the Wishlist calls it. Keep `ManualOrderHelper` (exports, Wishlist) and `CategoryPathHelper`; delete what no longer has a caller.
  Pattern: `025`'s T019.
  Tests: as §13; `ImportServiceTests`, `DocsSampleTests` and `UITestSeedTests` read pieces through `parse(at:)`, expecting what they did. The Done note lists each deleted test function and where its claim lives now, or that the behavior is gone and by which P-item.
  Files: `Views/Items/{ItemListView,OwnedRows,SoldRows}.swift`, the two view models, `ImportService.swift`, `AppRouter.swift`, `CollectionView.swift`, their suites, `TestSupport.swift`.
  **Verify:** every suite edited, moved into or reading a touched source file, by name, green (T028 runs the whole set once); `grep -rnE "Dashboard|ItemListView|oldItems|parseItems" Trove --include=*.swift` finds nothing.

- [ ] **T023 — The UI suite, part one.**
  Per plan §13. The helper `openPiece(named:)`, the tab names, then the tests up to and including `006`'s. Links there are: Collection → piece, wish → its plan, Collection → wish, plan start → plan (criterion 14).
  Files: `TroveUITests/TroveUITests.swift`.
  **Verify:** each touched test run by name with `scripts/verify.sh TroveUITests/TroveUITests/<name> …`, count checked; deleted ones listed with their P-item.

- [ ] **T024 — The UI suite, part two, and the largest text.**
  The rest of `TroveUITests`; `TextSizeUITests`: the new pages at the largest size and in dark, with the audit; the four-tab tests become three.
  Files: `TroveUITests/{TroveUITests,TextSizeUITests}.swift`.
  **Verify:** the touched tests by name, and `scripts/verify.sh TroveUITests/TextSizeUITests` on "Trove SE" (about half an hour).

- [ ] **T025 — Five hundred pieces.**
  Per plan §4 (*Speed*). The implementer writes `CollectionSpeedTests` and reports the times. Then a **[general-purpose]** pass in Release over `-seedCollectionLarge`: opening Collection, a category and search, and scrolling each,
  measured with `scripts/motion-probe`. If a bar is missed, the thumbnail fix of §4 and a second measurement; if it is still missed, a decision review.
  Files: `TroveTests/CollectionSpeedTests.swift` (new); if needed `Extensions/Image+Data.swift`, `RowThumbnail.swift`.
  **Verify:** `scripts/verify.sh CollectionSpeedTests` green with times printed; the pass's numbers in the Done note, each under its bar.

- [ ] **T026 — Every screen, once more. [general-purpose]**
  One dispatch per section: the new pages after T021 to T025; the Wishlist, Plans, Sell Plan and piece pages with tints and the new bar; small phone; largest text; turning dark while open. Sheets as in T014.
  **Verify:** sheets open; every difference fixed or explained.

  **Phase 4 closes here — review, then PAUSE for the person** (criterion 18).

## Phase 5 — Close-out · walkthrough: none — documents and the last run; nothing new is built

- [ ] **T027 — Close-out.**
  On a close-out bundle, no full reads of `spec.md`, `plan.md` or `tasks.md`. Records for criteria 1 to 18, sync ones left unticked; **As built** in `plan.md`; `specs/SYNC-CHECKS.md`'s "Steps per spec"; `main-docs-draft.md` with the
  `ROADMAP.md` changes (stage 3 done; `008`, `022`, `024` absorbed, `023` in part; "Refused saves" and "one Settings sheet modifier" updated), the `DECISIONS.md` section and the README's words and pictures; `PRIVACY.md` if it says "item".
  Files: those.
  **Verify:** `git status` shows documents alone; every criterion has a record.

- [ ] **T028 — The end-of-spec run.**
  `scripts/verify.sh all`, then `ui` on "Trove SE", then the list below, one break at a time or batched where none can hide another, only the guarding suite for each, with a time limit. Every break is undone; `git diff` is empty after.
  Crash reports accounted for.
  **Verify:** both count lines, 0 failures; each break with what went red, or a fixed test.

- [ ] **T029 — Pre-merge sweep** (`skeptical-reviewer`), on the documents and `git diff main...HEAD`.
  **Verify:** signed off, or its findings resolved. **The merge waits for the person.**

---

## To break at the end

Money, saved data, import and export, sync only. A task that writes such a guard adds its line here.

| Guard | Break |
|---|---|
| G4, G5 (T002) | the last value slopes to the sale price; values after a back-dated sale dropped instead of cut; a sale at another price not counted; an un-valued buy counted; the drop of a cleared value counted; a sold piece never valued left out; the start day's buy counted |
| G6 (T003) | paid summed over un-valued pieces too; sold pieces in the total |
| G15 (T003) | a load that calls `catchUpValueHistory` |
| G9 (T010) | `rollback()` removed from delete, sale and copy; the twin chosen by `id`; the message dropped |
| T007 | `rollback()` removed when a plan is refused |
| G12 (T017) | sold rows left out of the spreadsheet; the order changed |
| G10 (T018) | wishes tried first; the second plan not compared; `rollback()` removed |
| G17 (T018, T019) | `isBusy` without the import's half; `mayStart` always true |
| G11 (T019) | bought wishes left; photos without an owner left; a save per kind; `rollback()` removed |

## Walkthrough list (for the close-out)

| Phase | Paused? | What to try |
|---|---|---|
| 1 | no — `walkthrough: none` | nothing to see |
| 2 | **yes** | Collection, a category's three tabs, the periods, + on each tab, light and dark, beside the prototype |
| 3 | **yes** | search, touch and hold, Settings, an import, Delete everything on example data, an empty app |
| 4 | **yes** | the whole app with its new words, for criterion 18 |
| 5 | no — `walkthrough: none` | the merge question |

## Handoff note

Involvement level: **product owner**. Model policy: every role as `CLAUDE.md`'s role table has it, no override. Foundational: **Phase 1**. `review: per-task`: **T002, T010, T018, T019**. **Pauses: after Phases 2, 3 and 4.**
Phases 1 and 5 run on. Pause earlier only for something that bears on the spec.

> Read `CLAUDE.md` and `specs/026-collection/{spec,plan,tasks}.md`. Confirm the branch is `026-collection`. Begin at the first unchecked task. Involvement is product owner. Dispatch each task to the agent the role table names, on a
> bundle; verify with the suites the task names, then commit. The `skeptical-reviewer` reviews each phase, and T002, T010, T018 and T019 on their own: one review and at most one re-review each. Compare with the prototype before each
> pause (T014, T020a, T026). Pause after Phases 2, 3 and 4, and before the merge.

Reports to the person are in plain words: what can be tried, what differs from the spec and why, what needs a decision.

## Tier log

| Task / invocation | Tier | Tokens | Outcome / miss reason |
|---|---|---|---|
| Plan and tasks draft (`sdd-planner`) | `opus` | 110,747 (113 tool uses, 10 min) | Draft at the implementation tier, no override (trial continuing). 30 tasks, 5 phases, 15 guards, 4 open questions. After the sign-off's findings: 31 tasks (T006 split), 17 guards; second run 225,142 (83 tool uses) |
| Sign-off (`skeptical-reviewer`) | `opus` | 210,352, then 268,268 | 3 blocking: T006 couldn't build, the change's sentence against its example, criterion 5. Re-review: two resolved, T006's tests still short of three suites; fixed by the orchestrator under the cap |
| T001 (`sdd-implementer`) | `opus` | 101,289 | Stopped on one value: the prototype's slate and green tiles are 0.0192 apart, under the plan's 0.02. The orchestrator kept the approved colors and set the floor at 0.019 |
| T002 (`sdd-implementer`) | `opus` | 120,380 | Done. "The last point left as swept" left the break list: rounding already gives the total, so nothing could go red |
| T002 review (`skeptical-reviewer`) | `opus` | 94,424 | Signed off; three missing tests and an imported sale's value, now T002a |
| T003 (`sdd-implementer`) | `opus` | 220,425 | Done. `didSave` arrives, on iOS 27.0 alone. After an import the library asks for the remaining identifiers, since a row deleted by another context still says it is alive |
| T002a and T004 (`sdd-implementer`) | `opus` | 186,641 | Done. One run hung on a loop in the large seed, fixed. Criterion 5 names a piece with no value *by the day it sold* |
| Phase 1 review (`skeptical-reviewer`) | `opus` | (T001, T002a, T003, T004) | Signed off. Two small fixes go into T006. Open for the sweep: `didSave` is unchecked on iOS 26. For T025: every save, a market refresh included, makes the library read again |
| T005 (`sdd-implementer`) | `opus` | (in the session's log) | Done. Three crash reports at launch came from swapping the change out in an incremental build, not from any version of the code |
| T006 (`sdd-implementer`) | `opus` | 338,886 | Done |
| T006a and T007 (`sdd-implementer`) | `opus` | (in the session's log) | Done. One crash report, from a test that let its in-memory store go; fixed. T011 owes the first tap-through test of a pre-filled category |
| T008 and T009 (`sdd-implementer`) | `opus` | 375,990 | Done, compared with the prototype at 390 pt while building: positions within about 1 pt |
| T010 (`sdd-implementer`) | `opus` | 414,385 | Done. Found in the running app: a destructive swipe hides the row even when nothing is deleted |
| T010 review (`skeptical-reviewer`) | `opus` | (in the session's log) | One blocking: the copy lost its year and Reverb match, now in T010a. The rest is T010b |
| T010a, T011 and T012 (`sdd-implementer`) | `opus` | 449,373 | Done, compared with the prototype while building; three differences became T012a. `.wish` is already in `CollectionRoute` for T016 |
| T010b and T012a (`sdd-implementer`) | `opus` | (in the session's log) | Done. `.wish` still carries only an id; T016 gives it the row as `.piece` has. `DECISIONS.md` (016) still calls the page's refused delete open: close-out |
| Phase 2 review, logic (`skeptical-reviewer`) | `opus` | (in the session's log) | One blocking, T012b |
| Phase 2 review, views (`skeptical-reviewer`) | `opus` | (in the session's log) | Signed off; spoken words, rows as buttons and two taps join T012b and T013 |
| T014 (`general-purpose`) | `opus` | 184,918 | Ten sheets. The simulator tool refused it "Trove SE", so the small phone is drawn by hosted renders in T014a |
| T012b and T013 (`sdd-implementer`) | `opus` | 264,152 | Done. The suspicion was a real fault: three cases red without `.id(value)`, green with it. The new UI suite is 20 tests, 21 minutes. At the largest size "From sales" switches to Sold but leaves the page scrolled: T014a |
| T012b re-review (`skeptical-reviewer`) | `opus` | 302,579 | Resolved, signed off. Voice Control's words went into T014a |
| T014a (`sdd-implementer`) | `opus` | (in the session's log) | Done, 72 tests in 10 suites. One of the five points was a fault of the test host |
| T014b (`sdd-implementer`) | `opus` | (in the session's log) | A test's fault: its closing tap landed on a menu row. Both sizes pass on the small phone |
| T014c (`sdd-implementer`) | `opus` | (in the session's log) | Done, 85 tests in 11 suites. The colors searched for numerically |
| T014d (`sdd-implementer`) | `opus` | (in the session's log) | Done, 45 tests in 5 suites |
