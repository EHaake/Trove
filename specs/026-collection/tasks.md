# 026 — Collection: Tasks

**Status**: Draft — pending sign-off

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

**Open questions** (plan, end). T009, T010, T017 and T023 build the recommended answer unless the person says otherwise first.

---

## Phase 1 — Categories, tints and the value line (**foundational**) · walkthrough: none — calculations and example data; no screen reads them yet

- [ ] **T001 — Which category, and which tint.**
  Per plan §1 and §2. `CategoryPlace`, `CategoryTint`, `CategoryTints(keys:)`; `ThemeColors.tints` beside `tile` and `drawing`,
  which T005 removes. Adjust the starting colors until G3 passes; brass, slate and green stay. Put the final values in plan §2's table and
  `design/tokens.md`.
  Pattern: `Trove/Models/GearDrawing.swift` (pure, table-driven); `ContrastTests.neighbouringSwatchesAreTellableApart`.
  Tests: new `CategoryPlaceTests`: about 40 literal paths (case, spaces, doubled and leading slashes, one and four parts, empty,
  accents composed and decomposed, "No category" typed). New `CategoryTintTests` (G2): the seven names distinct; listed ones
  unchanged by any others; eight distinct at eight; repeats only from nine; the hash of three names as literals. `ContrastTests` (G3).
  Files: `Trove/Models/{CategoryPlace,CategoryTint}.swift` (new), `Theme/ThemeColors.swift`, the tests, `design/tokens.md`.
  **Verify:** `scripts/verify.sh CategoryPlaceTests CategoryTintTests ContrastTests ThemeTests` green.

- [ ] **T002 — The value line. `review: per-task`.**
  Per plan §3 whole. `Day`, `PieceWorth`, `ChartPeriod`, `ValueLine`. No SwiftUI, no store: `PieceWorth` is made from a plain
  `ItemFacts`, with one initializer from `Item`.
  Pattern: `Trove/Models/ValueHistory.swift`; `ValueHistoryTests` for fixed days.
  Tests: new `ValueLineTests` (G4, G5): the worked example's two tables as typed numbers, from a real 100-day span; every tidying rule; the
  sold piece never valued; a sale back-dated to between two values, every earlier point unmoved; the cleared piece valued again (+), and sold while cleared; each period's start, with a leap day and a month
  end; a collection younger than the period; All as Gain plus From sales; bought today; nothing on the line → nil. G5 over 200
  invented collections from a fixed seed. Purchase dates near midnight in Tokyo and Honolulu.
  Files: `Trove/Models/{PieceWorth,ValueLine}.swift` (new), `TroveTests/ValueLineTests.swift` (new).
  **Verify:** `scripts/verify.sh ValueLineTests` green, re-run by the orchestrator.

- [ ] **T003 — The library and the remembered choices.**
  Per plan §4. **First** check that `ModelContext.didSave` arrives for the main context; if not, `markChanged()`, and amend §4. Move
  `areInSoldOrder` to `SaleOrder.newestFirst` in `Models/Sale.swift` and re-point its callers. `CollectionCopy` starts here.
  Pattern: `DashboardViewModel.load` for the figures; `AppearanceStore` for the choices.
  Tests: new `CollectionLibraryTests` (G1, G6, G15): G6 compares with `DashboardViewModel` over the seeds and types the results out;
  order of categories, all sold last; no category; a failed fetch; stale after a save, an import and a new day, and not otherwise. New
  `BrowseChoicesTests` (G7). `SoldSortOrderTests` runs unedited but for the name.
  Files: `Trove/App/{CollectionLibrary,BrowseChoices}.swift`, `Trove/Models/CollectionCopy.swift` (new), `Models/Sale.swift`, callers, tests.
  **Verify:** `scripts/verify.sh CollectionLibraryTests BrowseChoicesTests SoldSortOrderTests SellPlanViewModelTests SettingsViewModelTests` green.

- [ ] **T004 — The example collection.**
  Per plan §12: `-seedCollection` and `-seedCollectionLarge`, each with its own guard.
  Pattern: `UITestSeed.look` and `shouldSeedLook`; `TroveApp.init`.
  Tests: `UITestSeedTests`: both refuse a stored collection with every flag set; 90 owned, 12 sold, 6 without a value, seven categories, 5 wishes,
  2 active plans and 1 completed; no value entry before its purchase; 500 in the large one.
  Files: `Trove/App/UITestSeedCollection.swift` (new), `Trove/App/{UITestSeed,TroveApp}.swift`, `TroveTests/UITestSeedTests.swift`.
  **Verify:** `scripts/verify.sh UITestSeedTests CollectionLibraryTests` green.

  **Phase 1 closes here — review, then run on.**

## Phase 2 — Collection and a category (the first look) · walkthrough: the Collection tab with its chart, any category's Overview, Pieces and Sold, the three-tab bar with + beside it, light and dark

- [ ] **T005 — Drawings on their category's tint.**
  Per plan §2, last part. `\.categoryTints`; `categoryPath:` on `GearDrawingView`, `RowThumbnail`, `PhotoCarousel`, `PhotoPickerField` with no
  default; `RowThumbnail` gains a `width:` (56 by default; 78 and a column's width later), 4:3. `tile` and `drawing` go. Library made in `ContentView`.
  Pattern: `\.storageMode` for an environment value.
  Tests: `GearDrawingAssetTests`, `RowThumbnailTests` (a Music row draws slate; a photo no tint; a wish its line on the page), `ContrastTests`' owners.
  Files: those views and their callers, `Trove/App/ContentView.swift`, tests.
  **Verify:** `scripts/verify.sh GearDrawingAssetTests RowThumbnailTests PhotoCarouselTests PhotoPickerFieldTests ContrastTests ThemeTests` green.

- [ ] **T006 — Three tabs, and + beside the bar.**
  Per plan §5, except + on Plans. New `AppRouter` with a plain `CollectionView` holding only its title. + opens the item form or the wish form from `ContentView`;
  the form's `startingIn:` and `onSaved:`. `AddButton` becomes the solid circle in `WordTabBar`; it leaves both lists. **Temporary**: `.oldItems` pushes `ItemListView`, which
  reads the router's new path and loses its requests; Settings stays the sheet, opened from Collection's header; Wishlist's and Plans' menus still open it as they do.
  Pattern: `WordTabBar`, `ContentView` as they are.
  Tests: `AppRouterTests` rewritten for the new routes: + by tab, pre-filled only with a category on top, `showPiece` leaves the category behind it, tab taps. `WordTabBarTests`: three
  names whole, + 56 round, 10 from the words, both inside the screen at 375 and 390, not in the tab bar's container. `MenuPolicyTests`: no glass at all. `ItemFormViewModelTests`: pre-filled category.
  Files: `Trove/App/{ContentView,WordTabBar}.swift`, `ViewModels/{AppRouter,ItemFormViewModel}.swift`, `Views/Shared/{AddButton,TabList,TabBarFade}.swift`, `Views/Items/{ItemFormView,ItemListView}.swift`,
  `Views/Wishlist/WishlistView.swift`, `Views/Plans/PlansView.swift`, `Views/Collection/CollectionView.swift` (new), tests.
  **Verify:** `scripts/verify.sh AppRouterTests WordTabBarTests MenuPolicyTests ItemFormViewModelTests HeaderBarTests TabBarFadeTests` green.

- [ ] **T007 — + on Plans.**
  Per plan §5 (*+ on Plans*); `PlanStartViewModel`, `PlanStartView`.
  Pattern: `WishlistDetailViewModel`'s create-a-plan intent; `PurchaseFormView` for the sheet and its refused save.
  Tests: new `PlanStartViewModelTests`: only wishes with no plan, not bought, soonest first; a tap stores a plan and names it; a refused save leaves none and shows a sentence; none left. `ScreenFitTests`: both states.
  Files: `Trove/ViewModels/PlanStartViewModel.swift`, `Trove/Views/Plans/PlanStartView.swift` (new), `ContentView.swift`, tests.
  **Verify:** `scripts/verify.sh PlanStartViewModelTests ScreenFitTests` green.

- [ ] **T008 — The chart and the shared drawn pieces.**
  Per plan §6: `ValueChart`, `ValueSection`, `MeterBar`, `MarginNumber` out of `RuledRow`, `SideTabs` with a small size and equal parts, the new type roles. The chart's
  spoken sentence is `CollectionCopy`'s.
  Pattern: `ValueRuler`; `SideTabs`; `RuledRowTests` for rendering.
  Tests: new `ValueChartTests`: rendered at 338 × 124, the line's ends at x 3 and 331, within its box for flat, rising, one-day and $0 lines, a jump vertical; spoken sentence and change line as literals, "No change"
  included. `RuledRowTests` unedited. `TypeGrowthTests`: the new roles.
  Files: `Views/Collection/{ValueChart,ValueSection}.swift`, `Views/Shared/{MeterBar,MarginNumber}.swift` (new), `RuledRow.swift`, `SideTabs.swift`, `Theme/ThemeTypography.swift`, tests.
  **Verify:** `scripts/verify.sh ValueChartTests RuledRowTests TypeGrowthTests ThemeTests` green.

- [ ] **T009 — The Collection page.**
  Per plan §6; §4 for loading. `CollectionViewModel`. Header with Settings; Search joins in T016. At the foot, for now, a text button "All items (temporary)". "Show them" and "From sales" go to T010's lists; until then `.oldItems`.
  Pattern: `DashboardView` for scrolling, title and refresh.
  Tests: new `CollectionViewModelTests` (G7): line, change and counts move together; one un-valued piece names itself; nothing valued; nothing owned but sales. `ScreenFitTests`: over the
  example collection, un-valued only, all sold. A category row's words and its one spoken element.
  Files: `Trove/ViewModels/CollectionViewModel.swift` (new), `Views/Collection/CollectionView.swift`, `CollectionCopy.swift`, tests.
  **Verify:** `scripts/verify.sh CollectionViewModelTests CollectionLibraryTests ScreenFitTests` green.

- [ ] **T010 — Edit, Sell, Delete and Copy, and the two lists. `review: per-task`.**
  Per plan §7 and §6 (*The two lists*). `PieceActionsViewModel` with `saveContext:`; `.pieceActions(_:)`; `PieceListView` for `.unvalued` and `.sales`; rows given plain values and closures. `SoldItemRow` per plan
  §6 (*Sold*). `ItemListView` keeps its own copy until T022.
  Pattern: `ItemListViewModel.delete`, `duplicate`, `markSold`; `OwnedRows`.
  Tests: new `PieceActionsViewModelTests` (G9): each action on a second context; the twin sharing an `id` stays; each refused, the row stays and there is a message; market rows cleared; photos and history gone.
  `SoldItemRowTests`: the new line.
  Files: `Trove/ViewModels/PieceActionsViewModel.swift`, `Views/Collection/PieceListView.swift` (new), `SoldItemRow.swift`, `CollectionView.swift`, tests.
  **Verify:** `scripts/verify.sh PieceActionsViewModelTests SoldItemRowTests ItemDeletionTests ItemDuplicationTests SaleRollbackTests ScreenFitTests` green, re-run by the orchestrator.

- [ ] **T011 — A category's page, and its Overview.**
  Per plan §6. `CategoryViewModel`, `CategoryView` (tabs, bar), `CategoryOverview`.
  Pattern: `ItemDetailView` for a pushed page's bar; `PlansView` for tabs in a `TabList`.
  Tests: new `CategoryViewModelTests`: figures are the library's; types with bars that add up; the soonest wish; the sentence about 1 and 2; up and down, with paid 0, all up, and one piece; each part absent when empty.
  `ScreenFitTests`.
  Files: `Trove/ViewModels/CategoryViewModel.swift`, `Views/Collection/{CategoryView,CategoryOverview}.swift` (new), tests.
  **Verify:** `scripts/verify.sh CategoryViewModelTests ScreenFitTests` green.

- [ ] **T012 — Pieces and Sold.**
  Per plan §6. `PieceSections`, `PieceSquare`; list and squares; the remembered choice; a type tapped on the Overview; both empty texts.
  Pattern: `OwnedRows` for swipes; `PieceListView`.
  Tests: `CategoryViewModelTests` (G8): three orders, sums, numbers running through, un-valued last, "No type" last, closing one section, choices per category over a new store. `ScreenFitTests`: list, squares
  and Sold at three sizes.
  Files: `Views/Collection/{PieceSections,PieceSquare}.swift` (new), `CategoryView.swift`, `CategoryViewModel.swift`, tests.
  **Verify:** `scripts/verify.sh CategoryViewModelTests BrowseChoicesTests ScreenFitTests` green.

- [ ] **T013 — The way through, in the running app.**
  New `CollectionUITests`, over `-seedCollection`, default and largest size on the small phone (G14): the bar on every page; the last content of Collection, a category's three tabs and both lists scrolls clear of bar and +; a period
  tapped changes the chart's spoken words; a type opens in Pieces; Delete by swipe asks, cancels and deletes; + in Photo pre-fills it, saves and opens the piece, and Back is Photo; + on Plans opens a plan; Settings, export, import and
  search are reachable.
  Pattern: `TroveUITests.testEveryScreenEndsAboveTheTabBar`, its helpers copied, not shared.
  Files: `TroveUITests/CollectionUITests.swift` (new).
  **Verify:** `scripts/verify.sh TroveUITests/CollectionUITests` green on the default simulator and "Trove SE".

- [ ] **T014 — Beside the prototype. [general-purpose]**
  One dispatch per page: Collection; category Overview; Pieces as list and squares; Sold. Launch with `-uiTesting -seedCollection`; light and dark at 390 or the nearest width; then the small phone, and the largest text. Sheets with the prototype's
  picture on the left and ours on the right, whole page and first screen, saved to `design/elements/026-collection/checkpoint/`. Report each difference in size, spacing, weight or alignment with its number from `style.css`, apart from
  what later stages add. Then the seven tints together, both modes.
  Routine differences go to the implementer as T014a and the sheets are taken again **before** the pause.
  **Verify:** the sheets exist and open; the list of differences is empty or each has a reason in the Done note.

  **Phase 2 closes here — review, then PAUSE for the person**, with the sheets. The report says: search, export of a part, sorting and import are for now under
  "All items (temporary)" at the foot of Collection; Settings opens from the header; words still say "item" in places; an empty collection still shows a plain page.
  It also tells them how a sale moves the chart (the spec's amendment of 2026-12-25, which they haven't seen), and what selling a never-valued piece does to earlier days (plan §3).

## Phase 3 — Search, Settings and the first launch · walkthrough: search from Collection and from a category; touch and hold; Settings as a page; import a file; Delete everything on example data; an empty app

- [ ] **T015 — Touch and hold.**
  Per plan §7, last sentence, on rows, squares and sales rows (Delete alone there, as their swipe).
  Pattern: `DetailOverflowMenu`'s rows; `DestructiveColourPolicyTests`.
  Tests: `CollectionUITests`: from a square and from a row, the three choices open the right thing. `MenuPolicyTests` still green.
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
  Per plan §9 up to *Import*, R7, R11. Pushed; the two exports, templates in one row, Market, iCloud and About as they are; four sheets and `sheetColorScheme` go. Open question 2 decides whether the PDF has a sold document.
  Pattern: `SettingsView`'s own rows.
  Tests: `SettingsViewModelTests` with every export test **unedited** (G12); both templates in one set. `SettingsWiringTests`: every tab reaches Settings. A live change of appearance recolors the page (hosted). `ScreenFitTests`.
  Files: `Views/Settings/SettingsView.swift`, `ViewModels/SettingsViewModel.swift`, `WishlistView.swift`, `PlansView.swift`, `CollectionView.swift`, `Theme/AppearanceChoice+Theme.swift`, tests.
  **Verify:** `scripts/verify.sh SettingsViewModelTests SettingsWiringTests AppearanceStoreTests AppearanceChoiceTests ExportSchemaTests ScreenFitTests` green.

- [ ] **T018 — One import for both kinds of file. `review: per-task`.**
  Per plan §9 (*Import*). `parse(at:)`, `ImportError.unrecognized`, `ImportViewModel`, `.importsSpreadsheet(_:)`, the Settings row. `-seedImport` feeds it the pieces file.
  Pattern: `ItemListViewModel.importCSV`, `confirmImport`, and `WishlistViewModel`'s twins.
  Tests: `ImportServiceTests`: every shipped layout of each list recognized, with columns moved; the template of each; neither; empty; unclosed quote; Latin-1; off the main thread. New `ImportViewModelTests` (G10): each kind through review to
  the store; cancel; a changed collection; a refused save on a second context. The review UI test, from Settings.
  Files: `Trove/Import/ImportService.swift`, `Trove/ViewModels/ImportViewModel.swift` (new), `SettingsView.swift`, tests.
  **Verify:** `scripts/verify.sh ImportServiceTests ImportViewModelTests ImportColumnsTests ImportSchemaTests ImportWiringTests DocsSampleTests` green, re-run by the orchestrator.

- [ ] **T019 — Delete everything. `review: per-task`.**
  Per plan §9, last part. `DeleteAllCopy` and `DeleteTarget` replaced; `.danger` button.
  Pattern: `SettingsViewModel.confirmDeleteAll`; `SaleRollbackTests` for a refused save.
  Tests: `SettingsViewModelTests` (G11): over `-seedCollection`'s data plus a bought wish with no plan, a photo and a value entry without owners: no row of any model on a second context, market rows cleared; cancelled, and refused by both the seam and a
  store that refuses saves, every row, link and photo as before, and a message. `DeleteAllCopyTests`: all four kinds, one of each, some at zero, with and without iCloud. `DestructiveColourPolicyTests`.
  Files: `Models/DeleteAllCopy.swift`, `SettingsViewModel.swift`, `SettingsView.swift`, `TroveButtonStyle.swift`, tests, `specs/SYNC-CHECKS.md` (two steps: it reaches the other device whole; both devices show the same tints).
  **Verify:** `scripts/verify.sh SettingsViewModelTests DeleteAllCopyTests DestructiveColourPolicyTests` green, re-run by the orchestrator; `grep -c "026" specs/SYNC-CHECKS.md` at least 1.

- [ ] **T020 — First launch, still syncing, and a failed read.**
  Per plan §10.
  Pattern: `EmptyStateView`; `StillSyncingTests`.
  Tests: `CollectionViewModelTests`: which of the four states. `StillSyncingTests`, `EmptyStateTests` re-pointed. `ScreenFitTests`: at 375 × 667 and the largest size. `CollectionUITests`: an empty app, Add a piece, and the page fills.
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

- [ ] **T022 — The Overview and the Items list go.**
  Per plan's file list and §13's first table. Move the listed cases first, then delete views, view models, `.oldItems` and the temporary button. `documentTitle` and its neighbors move beside the export that uses them. Keep `ManualOrderHelper`
  (exports, Wishlist) and `CategoryPathHelper`; delete what no longer has a caller.
  Pattern: `025`'s T019.
  Tests: as §13. The Done note lists each deleted test function and where its claim lives now, or that the behavior is gone and by which P-item.
  Files: `Views/Dashboard/`, `Views/Items/{ItemListView,OwnedRows,SoldRows}.swift`, the two view models, their suites.
  **Verify:** every suite edited, moved into or reading a touched source file, by name, green (T028 runs the whole set once); `grep -rnE "Dashboard|ItemListView|oldItems" Trove` finds nothing.

- [ ] **T023 — The UI suite, part one.**
  Per plan §13. The helper `openPiece(named:)`, the tab names, then the tests up to and including `006`'s. Links there are: Collection → piece, wish → its plan, Collection → wish, plan start → plan (criterion 14, open question 3).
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
| G4, G5 (T002) | the last value slopes to the sale price; values after a back-dated sale dropped instead of cut; a sale at another price not counted; an un-valued buy counted; the drop of a cleared value counted; a sold piece never valued left out; the start day's buy counted; the last point left as swept |
| G6 (T003) | paid summed over un-valued pieces too; sold pieces in the total |
| G15 (T003) | a load that calls `catchUpValueHistory` |
| G9 (T010) | `rollback()` removed from delete, sale and copy; the twin chosen by `id`; the message dropped |
| T007 | `rollback()` removed when a plan is refused |
| G12 (T017) | sold rows left out of the spreadsheet; the order changed |
| G10 (T018) | wishes tried first; the second plan not compared; `rollback()` removed |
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
| Plan and tasks draft (`sdd-planner`) | `opus` | 110,747 (113 tool uses, 10 min) | Draft at the implementation tier, no override (trial continuing). 30 tasks, 5 phases, 15 guards, 4 open questions |
