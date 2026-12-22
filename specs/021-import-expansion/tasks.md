# 021 — Import Expansion: Tasks

**Status**: **Final** (2026-10-09) — signed off by the `skeptical-reviewer` after fixes (three blocking findings, B1–B3, fixed and re-reviewed); the re-review's two further findings (N1, N2) were fixed by the orchestrator directly under `CLAUDE.md`'s review-loop cap and are logged in `tasks.md`'s tier log, not re-reviewed

**Amended 2026-12-21**: Phase 3b (T016–T022, plan §14, spec Decision 25) and the
matching edits to T014 and T015 are **signed off 2026-12-21**.

Drafted against the approved `spec.md` and the draft `plan.md` in this
directory, for branch `021-import-expansion` off `main` (`028747f`). **Revised
2026-10-08** after the sign-off review and the spec's amendment of the same day
(commit `38883a8`, Decisions 17–23, criteria 41–46), and **again 2026-10-09**
for the person's two answers (Decision 19 reworded, Decision 24; criteria 43
and 47). Task IDs are unchanged, with **T001a** and **T001b** added; criteria
43 and 47 are folded into the tasks that already build what they need — the
words in T006, the count and the re-confirm in T010, mirrored in T011 — rather
than given a task of their own. No new technical decisions are made here —
every call traces to a plan section, and where a task says "per plan", that
section is the authority. Line numbers in `plan.md` are as read at `028747f`;
every implementer re-reads the file it edits.

**Foundational phase**: **Phase 1** (T001–T003) — the claims the Trove ID rests
on, the app made safe for two rows sharing one, the reader's grammar for a
price, a date, an empty cell and a code, and the column matcher. Every later
task reads through these, and T001 is where the plan's choice of identifier is
shown to hold or stops the spec.
**Tasks marked `review: per-task`**: **T004** — the row types and the row
pipeline (what is a row, a totals row, a skip, a default) are what T005–T012 and
every fixture inherit; **T009** — the update rule, whose plausible-looking
simpler version (reuse the new-row path) writes defaults over existing values;
and **T010** — the function that actually overwrites real items, where an
unconditional or crossed assignment passes every pure test and cannot be undone
by the person it happens to. Every other task gets the default one review per
phase. An orchestrator left to guess guesses "all of them"; these three are the
ones marked. *(Added 2026-12-21:* **T016** *as well — the old and new values the
person decides on, which every later Phase 3b task repeats and none re-derives.
Its verification is re-run by the orchestrator like theirs.)*

Ordering note: the identifier's claims first, since nothing else is worth
building if one fails; then the trap that two rows with one code would spring,
fixed **before** any task can create that state; then the pure grammar and the
column matcher. Phase 2 builds the new reader **beside** the old one
(T004–T006 are additive) and switches over in one task (T007), so the tree is
green at every commit. Phase 3 writes the Trove ID out before anything reads it
back, proves the update rule as a pure function before a store calls it, and
leaves the docs for last so they describe what was built. The recorded
spreadsheet re-save needs a file only the person can make, so it follows the
Phase 3 pause.

House rules carried over: one commit per completed task, referencing its ID;
every guard is **mutation-verified** (break the rule, confirm red) before it
lands, and the Done note records what was broken and what went red; a task is
done when `scripts/verify.sh` is green and its actual output is reported
(suite-level selection, count checked — per-function Swift Testing selectors run
zero tests); **persisted-state assertions refetch on a second `ModelContext`**;
**no new source scan in this spec** — every rule here is reachable by a
pure-function, store, view-model or UI test (`CLAUDE.md`, 2026-09-19), and an
existing scan that goes red is re-read before it is touched; **a fixture's value
must differ from what a broken path produces** — for an update that means
different from the field's default *and* from the item's current value. A test
that pins a rule this spec changes is **rewritten to the new rule and named in
the Done note**, never deleted or loosened to get to green. New files land in
synchronized folders — **no `.pbxproj` edit**; if the build cannot see one, stop
and flag. No test opens a network connection. The person's real spreadsheet is
never committed (spec P12): every row in every fixture is invented.

Cadence (per `CLAUDE.md`'s model policy): each dispatch gets a task bundle
assembled with shell — task line, plan section, acceptance criteria, files,
pattern file — and the implementer does not read `plan.md`/`spec.md`/`tasks.md`
in full; verification is `scripts/verify.sh` and nothing more verbose, re-run by
the orchestrator for T004, T009 and T010 and taken from the implementer's
verbatim output otherwise; the `skeptical-reviewer` reviews per phase and T004,
T009 and T010, one review and at most one re-review each, on a bundle cut after
`git add -A`; one implementation session for the whole spec; the device pass
runs in `general-purpose` agents, one per section. Everything the person reads
is plain language.

---

## Phase 1 — Foundations: the code, the grammar, the columns (**foundational**) · walkthrough: none — tests over fields that already exist, a crash removed from a state no phone is in yet (two items with one identifier — only this spec's later phases can make one), a seed only the UI tests launch with, and pure functions nothing calls yet. One reading does move: a price written `$1,250.00` in a file that already matches the template now reads instead of falling back to a default; nobody would go looking for it, and Phase 2's pause covers it

- [x] **T001 — The Trove ID is `id`: every claim it rests on, tested.**
  Per plan §1, R1 and Q1. No behaviour changes. `Item.id` and `WishlistItem.id`
  gain doc comments saying `021` exports them as the Trove ID and what that
  relies on (stored, never reassigned by an edit, new on a Copy and on a
  purchase, assignable before insert for a kept code, **not guaranteed unique**).
  Pattern: `020` T001's persisted legs in `TroveTests/ModelTests.swift`;
  `ItemDuplicationTests.theCopyCarriesBought`;
  `ItemSaleStoreTests.markThenReturnLeavesBoughtUnchanged`.
  Tests (**G1**): new `TroveTests/TroveIDTests.swift` — an `Item` and a
  `WishlistItem` each given a known `UUID` **before insert**, saved, and read
  back on a second context with that `id` (mutation: the `save()` dropped → the
  second context finds nothing → red); two rows inserted with the **same** `id`
  both persist (the store does not refuse it — the fact plan R2 and T001a are
  built on; if this leg fails, say so: the store is stricter than the plan
  assumes). `ItemFormViewModelTests` / `WishlistFormViewModelTests`: an edit
  saved through the form leaves `id` as it was, on a second context (mutation:
  `item.id = UUID()` in the form's save → red). `ItemSaleStoreTests`: `markSold`
  then `returnToCollection` leave `id` as it was. `ItemDuplicationTests` /
  `WishlistDuplicationTests`: the copy's `id` differs from the original's
  (criterion 19) (mutation: `copy.id = original.id` → red, on each list).
  `WishlistPurchaseStoreTests`: the bought item's `id` differs from the entry's
  (mutation: `item.id = wanted.id` → red).
  **If any leg fails as written — not through a mistake in the test — stop and
  report**: the plan has no second design for the code.
  Files: `Trove/Models/Item.swift`, `Trove/Models/WishlistItem.swift` (comments),
  `TroveTests/TroveIDTests.swift` (new), `TroveTests/ItemFormViewModelTests.swift`,
  `TroveTests/WishlistFormViewModelTests.swift`, `TroveTests/ItemSaleStoreTests.swift`,
  `TroveTests/ItemDuplicationTests.swift`, `TroveTests/WishlistDuplicationTests.swift`,
  `TroveTests/WishlistPurchaseStoreTests.swift`.
  **Verify:** `scripts/verify.sh` green, the new suite in the count; each
  mutation recorded verbatim.
  **Done (2026-10-18):** every G1 leg passed as written — the store keeps two rows with one `id` (R2 holds). New `TroveIDTests` (kept code read on a second context; two rows sharing a code both persist); legs added to `ItemFormViewModelEditTests`, `WishlistFormSaveTests`, `ItemSaleStoreTests`, `ItemDuplicationTests`, `WishlistDuplicationTests`, `WishlistPurchaseStoreTests`. Mutations, each red: `save()` dropped → both read-back expectations; `@Attribute(.unique)` on `Item.id` (extra) → the shared-id leg; `item.id = UUID()` in each form's save → that leg; `item.id = UUID()` in `markSold` (extra) → both sale legs; `copy.id = original.id` in each `duplicate` → the new leg plus four existing duplication tests; `item.id = wanted.id` in `markBought` → the bought leg. Unit suite 1,813 tests in 237 suites, green.

- [x] **T001a — Two rows sharing one `id` no longer trap; every list loads and the copy acted on deletes.**
  *(Added 2026-10-08 — sign-off B1, spec Decision 18, criterion 42.)* Per plan
  §1's audit and R2. `MarketSummary.summaries(forSubjects:in:now:)` in
  `Trove/Market/MarketIndex.swift` builds its dictionary with
  `Dictionary(_:uniquingKeysWith:)`, keeping the first, with a comment naming
  the rule `PlansViewModel` already records. **Before editing, repeat the
  audit**: grep production for `uniqueKeysWithValues`, for dictionaries built
  from `\.id`, and for `first(where:` / `firstIndex(where:` on `id`, and record
  in the Done note any site plan §1 does not list — a new trapping site is
  fixed here; anything else is reported, not changed.
  Pattern: `PlansViewModel.swift:224`–`226` (the rule and its comment); the
  figure-row helpers in `ItemListViewModelTests` (`record(` beside
  `theMarketSortLeadsWithTheDearestCurrentMedianAndSinksTheRest`).
  Tests (**G20**): `MarketIndexTests` — `summaries` handed the same id twice,
  with one figure row filed under it, returns that one entry. With two stored
  `Item`s sharing an `id` and one figure row under it: `ItemListViewModel.load()`
  returns and `items` holds both; `DashboardViewModel.load()` returns with both
  in its count; `SellPlanViewModel`'s load returns with both among its
  candidates. **Delete removes the copy acted on** *(re-review N1,
  2026-10-09, plan §1 "Deletes the wrong copy — fixed")*:
  `ItemListViewModel.delete` and `WishlistViewModel.delete` gain
  `row: PersistentIdentifier? = nil` and resolve by `persistentModelID` when it
  is given; `ItemListView.swift:252` and `WishlistView.swift:194` pass
  `item.persistentModelID`. The twins have different names; deleting the twin
  loaded **second** leaves, on a second context, one row with that `id` and it
  is the first twin's name; deleting the first leaves the second's. With two
  `WishlistItem`s sharing an `id`, one figure row and a sell plan on each:
  `WishlistViewModel.load()` and `PlansViewModel`'s load return and list both;
  the same two delete legs (mutations: `uniqueKeysWithValues` restored → the
  run **crashes**; record the crash output as the red, then restore; `delete`
  resolving by `id` as today → the delete-the-second leg red; `delete`
  deleting every row with the id → both delete legs red). `DeletionGuardTests`
  is re-read before it is touched if it goes red.
  Files: `Trove/Market/MarketIndex.swift`,
  `Trove/ViewModels/ItemListViewModel.swift`,
  `Trove/ViewModels/WishlistViewModel.swift` (`delete` only),
  `Trove/Views/Items/ItemListView.swift`, `Trove/Views/Wishlist/WishlistView.swift`
  (the one delete call each), `TroveTests/MarketIndexTests.swift`,
  `TroveTests/ItemListViewModelTests.swift`, `TroveTests/WishlistViewModelTests.swift`,
  `TroveTests/DashboardViewModelTests.swift`, `TroveTests/SellPlanViewModelTests.swift`,
  `TroveTests/PlansViewModelTests.swift`.
  **Verify:** `scripts/verify.sh` green; the crash and the second mutation
  recorded; the audit's grep output summarised in the Done note.
  **Done (2026-10-18):** `MarketSummary.summaries` keeps the first via `uniquingKeysWith`; both list deletes take `row: PersistentIdentifier? = nil` and resolve by it, and both views pass `item.persistentModelID`. G20 legs in `MarketIndexTests`, `ItemListViewModelSharedIDTests`, `WishlistViewModelSharedIDTests`, `DashboardSharedIDTests`, `SellPlanSharedIDTests`, `PlansViewModelTests.twoEntriesSharingOneIDBothList`. Mutations: `uniqueKeysWithValues` restored → the run crashed (`Fatal error: Duplicate values for key`, raw log only; the summary shows a relaunch count and exit 65); delete by `id` → the delete-the-second leg red on both lists; delete every twin → both delete legs red on both lists. **Audit**: no trapping site beyond `MarketIndex.swift:92`. Not in plan §1, reported not changed: `SellPlanViewModel` toggle (`:418`) and `selectedIDs` work by `id`, so selecting or deselecting one twin moves both — a further "works, with a stated limit" for the Phase 3 pause; `risesForRisingCandidates` subscript-assigns (last wins, same value); `PlansView.swift:235` rows repeat ids (T001b's case). **Rewritten to the new rule**: `ItemListViewModelRefusalTests.aRefusedSaveReportsItselfAfterTheReload`, a source scan pinning the old `delete` signature — its two signature strings updated, its rule unchanged. Unit suite 1,823 tests in 241 suites, green.

- [x] **T001b — The screens with twins present: a seed and a UI test.**
  *(Added 2026-10-08 — sign-off B1.3.)* Per plan §1 (the `ForEach` sites) and
  §11. `UITestSeed` gains `sharedIDArgument = "-seedSharedID"`,
  `shouldSeedSharedID(mode:arguments:)` and `sharedID(into:now:)`: two owned
  items with different names and one `id`, one figure row filed under it; two
  wanted entries with different names sharing another `id`, one of them with a
  sell plan holding both owned twins. `TroveApp` reads the argument exactly as
  it reads `-seedSold`. New UI test `testTwoRowsSharingOneIDListAndOneDeletes`,
  launching with `-uiTesting -seedSharedID`: the Items tab shows both owned
  names; the Dashboard opens; the Wishlist shows both wanted names; the Plans
  tab opens and lists the plan; the sell plan lists both twins; back on Items,
  deleting the twin listed second removes that name and leaves the first
  twin's on screen.
  **If both twins do not draw, or a screen misbehaves**, the routine fix — no
  new decision — is `id: \.persistentModelID` at the `ForEach` sites plan §1
  names (`ItemListView.swift:336`, `:470`, `WishlistView.swift:336`,
  `SellPlanView.swift:450`, `:520`, and `PlansView`'s rows if they repeat);
  apply it only where the test shows the need and say which in the Done note.
  Pattern: `UITestSeed.sold(into:now:)`, `shouldSeedSold`, and its
  `UITestSeedTests`; the `-seedSold` UI tests for the launch and the delete
  swipe.
  Tests (**G20**): `UITestSeedTests` — with every flag set, the seed refuses a
  store that is not the in-memory one; `-uiTesting` alone seeds nothing; the
  seeded twins share an `id` and the wanted twins share another (mutation: the
  mode gate removed → red). The UI test above (mutation: one twin dropped from
  the seed → the both-names legs red).
  Files: `Trove/App/UITestSeed.swift`, `Trove/App/TroveApp.swift`,
  `TroveTests/UITestSeedTests.swift`, `TroveUITests/TroveUITests.swift`, and —
  only under the routine fix — `Trove/Views/Items/ItemListView.swift`,
  `Trove/Views/Wishlist/WishlistView.swift`, `Trove/Views/Wishlist/SellPlanView.swift`,
  `Trove/Views/Plans/PlansView.swift`.
  **Verify:** `scripts/verify.sh` green; `scripts/verify.sh ui` green **twice
  back to back**, both counts recorded (a new seed must not leak into any other
  test's starting state); mutations recorded; the Done note says what SwiftUI
  did with the repeated ids and whether the fix was needed.
  **Done (2026-10-18):** `-seedSharedID` seed (owned twins "Rickenbacker 330" / "Rick 330 Jetglo" with one figure row; wanted twins "Mamiya 7 II" / "Mamiya Seven", only the first planned, its plan holding both owned twins), gated like `-seedSold`; `UITestSeedTests` legs (refuses CloudKit and local-only stores with every flag set; `-uiTesting` alone seeds nothing; the twins share their ids, read on a second context); `testTwoRowsSharingOneIDListAndOneDeletes`. **What SwiftUI did with repeated ids**: no crash, the right number of rows, but every row sharing an id drew the first twin's content, so the other name never appeared. **Routine fix applied** at `ItemListView.swift:336`, `WishlistView.swift:336`, `SellPlanView.swift:450` (each shown failing first). Not exercised by the seed (no sold twins): `ItemListView:470`, `SellPlanView:520`. `PlansView.swift:235` shows the same bug when both wanted twins have plans (seen on a variant seed), but `PlanRow` carries no `persistentModelID`, so the routine fix cannot be written there — sent to a decision review (below). Mutations: mode gate removed → the two refuse-a-persistent-store expectations red; one twin dropped from the seed → the both-names legs red (4 failures); delete by `id` again (extra) → the deleted/kept legs red. Unit 1,825 tests in 241 suites green; `scripts/verify.sh ui` twice back to back, 43 tests each, 0 failures.

- [x] **T001c — Plans rows and the Sold lists with twins: each draws its own row and acts on it.**
  *(Added 2026-10-18 — decision review after T001b.)* Per plan §1 "Plans rows —
  fixed". `PlansViewModel.PlanRow` gains `rowID: PersistentIdentifier` (from
  `wanted.persistentModelID`), `PlanRow.id` unchanged; `PlansView` keys its
  `ForEach` on `\.rowID`; `entries` keyed by `PersistentIdentifier`, the
  `uniquingKeysWith` and its comment removed; `makePurchaseFormViewModel(for:)`
  and `markBought(_:purchase:)` look up by `rowID`; `deletePlan` takes the row
  or its `rowID`. `ItemListView.swift:470` and `SellPlanView.swift:520` take
  `id: \.persistentModelID`, each shown failing first.
  Seed: the second wanted twin gets a plan of its own (with its own candidate,
  so the existing sell-plan leg keeps its two-twin assertion); a sold twin pair
  in the Items Sold list; a sold twin pair in one plan's Sold section (the
  second wanted twin's plan can carry it). `UITestSeedTests` updated to match.
  Tests (**G20**): `PlansViewModelTests`, two wanted twins sharing an `id`, both
  planned — `rows` lists both names with different `rowID`s; `deletePlan` on the
  second row leaves, on a second context, the first twin's plan and not the
  second's, and the reverse; `markBought` on the second row marks the second
  twin and leaves the first unchanged (mutation: `entries` keyed by `id` again →
  the delete and mark-bought legs red). UI: `testTwoRowsSharingOneIDListAndOneDeletes`
  (or a sibling) — the Plans tab shows both wanted names; the Items Sold list
  shows both sold names; the plan's Sold section shows both (mutation per site:
  back to `\.id` → that site's both-names leg red, and each shown red before
  its fix). `WishlistDetailViewModelTests.swift:1943` gains the new argument.
  Files: `Trove/ViewModels/PlansViewModel.swift`, `Trove/Views/Plans/PlansView.swift`,
  `Trove/Views/Items/ItemListView.swift`, `Trove/Views/Wishlist/SellPlanView.swift`,
  `Trove/App/UITestSeed.swift`, `TroveTests/PlansViewModelTests.swift`,
  `TroveTests/UITestSeedTests.swift`, `TroveTests/WishlistDetailViewModelTests.swift`,
  `TroveUITests/TroveUITests.swift`.
  **Verify:** `scripts/verify.sh` green; `scripts/verify.sh ui` green twice back
  to back, both counts recorded; mutations recorded.
  **Done (2026-10-18):** `PlanRow.rowID` (the store row) keys `PlansView`'s `ForEach`, `entries`, both purchase intents and `deletePlan(rowID:)`; the Items Sold and Sell Plan Sold `ForEach`s key on `persistentModelID`. Seed: the second wanted twin planned (Hasselblad candidate); **two** sold twin pairs, one toward each plan — deviation from "a sold twin pair": the plan page opens whichever twin a `fetchLimit = 1` fetch returns, and that order is not stable across fresh containers, so one pair per plan keeps the Sold-section leg deterministic. The UI test was red at all three sites before the fix (4 failures); each site put back to `\.id` in turn → only its own leg red (`:3322`; `:3303`/`:3305`; `:3342`); `entries` resolving by `id` → the new delete and mark-bought legs red (12 issues); a sold twin with a fresh id → the seed test red. Sold rows share the Owned side's delete alert, which already passes `persistentModelID`. **Rewritten to the new rule**: `anOrphanIsOnCompletedAndDeletingItsPlanTakesItOff` and `deletingAnActivePlanLeavesTheEntryAndItsSales` (now `deletePlan(rowID:)`; "an id with no row deletes nothing" became "a row with no plan left deletes nothing"); `theSharedIDSeedWritesTwoPairsOfTwins` (both wanted twins planned); the UI test's Dashboard line ("2 active sell plans"). Unit 1,827 tests in 241 suites green; UI 43 tests, 0 failures, twice back to back.

- [x] **T002 — The reader's grammar: prices, slash dates, `N/A`, the code.**
  Per plan §2, Q7, Q8, P4, P6, spec Decision 22. New
  `Trove/Import/ImportRows.swift` opening with `Cell<Value>` and
  `SlashDateOrder` (with `regional(for:)`). In `ImportSchema`: `isBlank(_:)`;
  `cents(from:)` **widened in place** to the grammar plan §2 gives — spaces
  after a currency symbol are skipped; `day(from:timeZone:order:)` with
  `order: SlashDateOrder? = nil` (nil keeps today's ISO-only behaviour for
  every existing caller); `slashDateOrder(in:region:)` returning the order and
  whether the region decided it; `troveID(from:) -> Cell<UUID>`. Doc comments
  on `cents` and `day` say what `021` widened and point at spec Decisions 6, 16
  and 22.
  Pattern: `ImportSchema.cents(from:)` and `day(from:)`, and their tests in
  `TroveTests/ImportSchemaTests.swift` (`canonicalMoneyFormsParseCentExact`,
  `impossibleDatesAreRejected`).
  Tests: new `TroveTests/ImportGrammarTests.swift`. **G2** — `$3,179.95`,
  `€1,250`, `£99.5`, `¥500`, `1,250.00`, `500`, `$0.00`, **`$ 3,179.95`,
  `€ 1,250`, `$  5`** to the exact cent (criteria 11, 46); `1.250,00`, `-5`,
  `(5.00)`, `1,25`, `500 USD`, `12,34,567`, `$`, `5$`, `5 $`, `1 250` nil;
  `ExportSchema.money` output still reads back (mutations: grouping as
  `d{1,3}(,d+)*` → `1,25` reads → red; commas stripped before parsing →
  `12,34,567` reads → red; the space-skip removed → criterion 46's two red;
  spaces skipped with no symbol before them → `1 250` reads → red). **G3** — ISO
  reads as before with and without an order; `12/28/2025` beside `5/1/2025`
  settles month-first for both; `28/12/2025` beside `1/5/2025` settles
  day-first; a file with only `5/1/2025` takes the region's order and reports
  that the region decided, under `en_US` and `en_GB`; a file holding
  `12/28/2025` and `28/12/2025` takes the region's order and the one that does
  not fit is nil; `3/9/26` nil; `2/30/2025` nil; a file of ISO dates reports no
  region decision; `regional(for:)` for `en_US`, `en_GB`, `de_DE`, `ja_JP`
  (mutations: order decided per cell → the settles-both legs red; the region
  reported for an ISO-only file → red). **G4** — `N/A`, `n/a`, ` #N/A ` blank;
  `NA`, `none`, `-` not; an upper-case, a lower-case and a space-padded code
  read to the same `UUID`; `abc` and a 35-character code are `unreadable`;
  blank is `empty` (mutation: `NA` accepted → red).
  **Rewritten, not loosened**: `ImportSchemaTests.nonCanonicalMoneyIsRejected`
  lists `"$5"` and `"1,250.00"` as rejected — those two move to an accepted
  test, the other eleven arguments stay rejected. That the symbol never sets
  the currency is a fact about the row reader, not this function — T004's leg.
  Files: `Trove/Import/ImportRows.swift` (new), `Trove/Import/ImportSchema.swift`,
  `TroveTests/ImportGrammarTests.swift` (new), `TroveTests/ImportSchemaTests.swift`.
  **Verify:** `scripts/verify.sh` green, the new suite in the count; mutations
  recorded; the Done note names every existing test that changed.
  **Done (2026-10-18):** `Cell`, `SlashDateOrder` (`regional(for:)` from the locale's `yMd` pattern) open `ImportRows.swift`; `ImportSchema` gains `isBlank`, widened `cents`, `day(…order:)` (nil keeps ISO-only for every existing caller), `slashDateOrder(in:region:)`, `troveID(from:)`. `ImportGrammarTests`, 17 functions over G2–G4. Mutations, each red: grouping loosened (`1,25`, `12,34,567`, `1,2345` read); commas stripped first (5 shapes read); the space-skip removed (criterion 46's two and `$  5`); spaces skipped with no symbol (`1 250`; extra: leading space skip → `" 5.00"` in `ImportSchemaTests`); order decided per cell (8 issues); region reported for an ISO-only file; `NA` blank. **Existing test changed**: `ImportSchemaTests.nonCanonicalMoneyIsRejected` — `"$5"` and `"1,250.00"` moved to the new `aLeadingSymbolAndThousandsGroupsNowRead`, the other 11 still rejected. Noted: only U+0020 is skipped after a symbol (no NBSP); the widened `cents` already reaches today's preview (Phase 1's stated movement). Unit 1,845 tests in 242 suites green.

- [x] **T003 — Finding columns by name.**
  Per plan §3, P1–P3. `ImportColumns` (in `ImportRows.swift`) with
  `match(header:known:required:otherRequired:)`, `position(of:)`, `width`,
  `unused`, and `HeaderError` (`wrongList`, `missing`, `duplicate`).
  `ExportSchema` gains `itemRequiredHeaders`, `wishlistRequiredHeaders` and
  `troveIDHeader = "Trove ID"`. Nothing calls the matcher yet.
  Pattern: `ImportSchema.requireHeader` (what it replaces) and the header-gate
  tests in `TroveTests/ImportSchemaTests.swift` (`exactHeadersPassBothGates`
  onward).
  Tests (**G5**): new `TroveTests/ImportColumnsTests.swift` — `purchase price`,
  ` Purchase Price `, `Purchase Price *`, `PURCHASE PRICE*` are one column
  (criterion 4); the items header shuffled gives each name its new position
  (3); a header missing `Purchase Price` and `Purchase Date` reports **both**,
  in schema order (5); `Name` twice → `.duplicate("Name")` (8); `Mount`,
  `Insured`, `Purchse Price` land in `unused` in file order, a blank header cell
  and a repeated unknown name do not appear twice (7); a wishlist header given
  to the items matcher is `.wrongList`, and the reverse, at the 7-, 9- and
  10-column and the 12-, 14-, 18- and 19-column layouts (10); an empty header is
  `.missing` all required names (mutations: only the first missing name
  reported → red; the star not dropped → red; an unknown column throwing → red;
  wrong-list decided by cell count → red).
  Files: `Trove/Import/ImportRows.swift`, `Trove/Export/ExportSchema.swift`,
  `TroveTests/ImportColumnsTests.swift` (new).
  **Verify:** `scripts/verify.sh` green, the new suite in the count; mutations
  recorded.
  **Done (2026-10-18):** `ImportColumns` (`match`, `position(of:)` with a precondition on an unknown name, `width`, `unused`, `HeaderError`) and `ExportSchema`'s `itemRequiredHeaders`, `wishlistRequiredHeaders`, `troveIDHeader` (plan §6's seam until T008). `ImportColumnsTests`, 9 tests, headers built from `ExportSchema`'s arrays; one added beyond the list, `aHeaderAtTheOtherListsWidthIsNotWrongListByCount`, which is what makes the count mutation red. Mutations, each red: only the first missing name (4 issues); the star not dropped (4); an unknown column refusing (9); wrong list by cell count (2). Defaults chosen: `unused` keeps the first spelling, de-duplicated by canonical form; `.duplicate` carries the schema's spelling; `otherRequired` is checked against every header cell. Unit 1,854 tests in 243 suites green (re-run by the orchestrator after the reverts).

- [x] **T003a — Phase 1 review notes: the Wishlist delete on screen, and two stale pointers.**
  *(Added 2026-10-18 — Phase 1 review, second-look notes 1 and 3.)* Per plan §1.
  (1) `WishlistView.swift:194`'s `row: item.persistentModelID` has no test: the
  view-model legs pass `row` themselves and the UI test deletes only on Items.
  `testTwoRowsSharingOneIDListAndOneDeletes` gains a Wishlist leg — swipe the
  lower of "Mamiya 7 II" / "Mamiya Seven", confirm, and only that name goes
  (mutation: `WishlistView:194` back to `delete(id: item.id)` → red). Both list
  view models' `delete` doc comments say every UI path must pass `row`.
  (2) `MarketIndex.swift:93`–`95`'s comment points at a `PlansViewModel` comment
  T001c removed — make it stand on its own; `PlansViewModel.swift:232`'s
  `uniqueKeysWithValues` gains a one-line reason it cannot trap (keys are store
  rows from one fetch).
  Files: `TroveUITests/TroveUITests.swift`, `Trove/ViewModels/ItemListViewModel.swift`,
  `Trove/ViewModels/WishlistViewModel.swift` (doc comments), `Trove/Market/MarketIndex.swift`,
  `Trove/ViewModels/PlansViewModel.swift` (comments).
  **Verify:** `scripts/verify.sh` green; the UI test alone green and red under
  the mutation; `scripts/verify.sh ui` green.
  **Done (2026-10-18):** the UI test gains a Wishlist leg (swipe the lower wanted twin, confirm, only it goes); mutation `WishlistView:194` → `delete(id: item.id)` → both legs red (`:3380`, `:3381`: the swiped twin stayed, the other went). Both `delete` doc comments say every UI path must pass `row`; `MarketIndex`'s comment stands alone; `PlansViewModel`'s `uniqueKeysWithValues` says why it cannot trap. Unit 1,854 / 243 green; UI 43 green. **Phase 1 closed** — review signed off; phase-end UI run at `d50507b` 43/43 green.

  **Phase 1 closes here — `walkthrough: none`; after its review, run on.**

## Phase 2 — Reading a sheet as it is · walkthrough: yes — Items › ⋯ › Import from CSV: your own `My-Gear.csv` imports as it is — the confirmation says 90 items will be added and that row 108 looks like a totals row and was left out, with nothing skipped and no defaults; after Import the 13 items whose serial number said N/A have none, the one written 0185654 keeps its zero, and the Alienware monitor is worth $500 (do this on a simulator, or anywhere you are happy to add 90 items — Settings › Delete All clears them); `docs/samples/items-hand-kept.csv` does the same with invented rows; move the columns around in a sheet, or add a column of your own, and it still imports, with the confirmation naming the column it did not use; delete the Condition column and it still imports, the confirmation saying once that new items will be Excellent rather than counting every row; delete the Purchase Date column and the file is refused, the alert naming what is missing; a price written `$ 3,179.95`, with a space, reads; a file an older Trove exported still imports; the Wishlist does all of this with its own columns. Not yet, by design: exports are unchanged and importing a file twice still adds copies — that is Phase 3

- [x] **T004 — The items rows and the items sheet. `review: per-task`.**
  Per plan §4, Q2, P5, P7, P8, R8, spec Decisions 17 and 23. In
  `ImportRows.swift`: `ItemImportRow`, `ImportSheet<Row>` (with
  `missingDefaultColumns`), and `ItemImportRow.asNew(now:missingColumns:)`
  returning `ValidatedRow<ItemExportRecord>?` with **exactly today's field
  policy and counts** (copy the policy from `ImportSchema.itemsPreview`, do not
  re-derive it), plus one count for an unreadable Trove ID, **minus** the count
  for a default taken because its column is in `missingColumns` (the default is
  still taken). In `ImportSchema`: `itemsSheet(from:timeZone:locale:)` — shape,
  match columns, record which of `Desire to Keep` and `Condition` are absent,
  settle the slash order over `Purchase Date` and `Sold Date`, then the five
  row steps of plan §4 **in that order, looking only at recognised columns**.
  The known names are `ExportSchema.itemHeaders + [ExportSchema.troveIDHeader]`
  for now — a stated, temporary seam that T008 removes when the array itself
  gains the name. **Additive**: `itemsPreview` and the header gate stay,
  untouched, until T007.
  New `docs/samples/items-hand-kept.csv` exactly as plan §4 specifies. Its
  header row is, literally:
  `Name,Category,Purchase Price,Currency,Purchase Date,Purchase Location,Current Value,Desire to Keep,Condition,Serial Number`
  — then 24 invented rows in four groups, the separator rows, three blank rows,
  and a totals row whose two amounts are the true sums. Every feature in plan
  §4's list present; LF endings, no BOM, no trailing newline.
  Pattern: `ImportSchema.itemsPreview` (the field policy, the padding, the row
  numbering) and `ImportSchemaTests.aFullyValidRowValidatesWithNoDefaults`
  onward.
  Tests (**G6**, **G21**): new `TroveTests/ImportSheetTests.swift` — the
  hand-kept fixture (criterion 1): its first line equals the literal above; 24
  rows, no skips, `asNew` over every row totals zero defaults,
  `totalsRowNumbers` is the one literal row number, `regionDateOrder == nil`,
  `missingDefaultColumns` empty; from it by name: a `$0.00` price is 0 and
  uncounted, the bare `500` is 50 000, the leading-zero serial is kept as text,
  an `N/A` serial is `empty`, the trailing-space name is trimmed, the
  doubled-quote name reads, a date with a day above 12 lands on that day. The
  fixture's columns shuffled, in memory, give `rows` equal to the original's
  (3). A file of only `Name`, `Purchase Price`, `Purchase Date`: every other
  field takes what a blank cell gives today, `missingDefaultColumns ==
  ["Desire to Keep", "Condition"]`, and its rows count **zero** defaults; the
  same file with a `Condition` column whose cells are blank names only `Desire
  to Keep` and counts one default per row (6, 41). A `€1,250` price beside a
  blank `Currency` gives `USD`, and beside `GBP` gives `GBP` (criterion 11's
  "the symbol does not change the item's currency"). `N/A` in each of Serial
  Number, Current Value, Year, Purchase Price and Name: empty, empty, empty, the
  counted default, the row skipped as nameless (14). A totals row unlabelled
  and labelled `Total`, `totals`, `Subtotal`, `SUM`, in the middle and at the
  end, is left out and not skipped; **a totals row with a sum under an unknown
  column is still a totals row** (Decision 23); a nameless row with a date is
  skipped "no name"; a row named `Total` with a date is an item; a
  totals-shaped row with a Trove ID is not a totals row; a row of `N/A`s, and a
  row filled only under an unknown column, are dropped silently (15). A
  nameless row with a readable code is kept. A row with more cells than **the
  header** is skipped "more columns than the header"; a short row pads
  (mutations: `N/A` blanked only for Serial Number → the other four legs red; a
  totals row with a filled Category left out → red; an unknown column's cell
  stopping a totals row → red; a totals row appended to `skipped` → red; the
  slash order taken from the first date → red; a missing column's default
  counted per row → the criterion-41 leg red; a blank cell in a *present*
  column going uncounted → red; the currency taken from the symbol → red).
  Files: `Trove/Import/ImportRows.swift`, `Trove/Import/ImportSchema.swift`,
  `docs/samples/items-hand-kept.csv` (new), `TroveTests/ImportSheetTests.swift`
  (new).
  **Verify:** `scripts/verify.sh` green (orchestrator re-runs); every mutation
  recorded verbatim; the fixture's row count, totals row number and the two
  sums stated in the Done note.
  **Done (2026-10-18):** `ItemImportRow`, `ImportSheet` (with `missingDefaultColumns`) and `asNew` in `ImportRows.swift`; `ImportSchema.itemsSheet(from:timeZone:locale:)` beside the untouched `itemsPreview`. `ImportSheetTests`, 17 tests (G6, G21), including `asNewCountsAndDefaultsExactlyAsTodaysPreview` — six rows through both paths, counts and every exported cell equal. Fixture `items-hand-kept.csv`: 24 rows (2–7, 9–14, 16–21, 23–28), separators 8/15/22, blanks 29–31, **totals row 32**, sums **$27,088.86** purchase and **$26,605.00** current value, checked in the test; read under `en_GB` so the file's own dates must decide. Mutations M1–M8 (the task's eight), each red. New `SkipReason.extraHeaderColumns` (R7's wording; the old `extraColumns` goes at T007). `troveID` not on the record until T008, as T008's line says. An `N/A` sale cell is now empty and no longer counts a dropped sale (criterion 14). Unit 1,871 / 244 green, re-run by the orchestrator. Per-task review: signed off, no blocking; four notes → T004a.

- [x] **T004a — T004 review notes: two unpinned counts, file-byte assertions, the date vote, a doc sentence.**
  *(Added 2026-10-18 — T004's per-task review, second-look notes 1, 2, 4, 5.)*
  (1) No test sends an **unreadable** Purchase Price or Purchase Date through
  `asNew` — add one (`abc`, `someday`): price 0, date `now`, two defaults, and
  equal to `itemsPreview`'s count for the same row (counts only); mutation:
  `.unreadable` defaulted silently → red. (2) The no-BOM / LF / no-trailing-newline
  assertions read through `String(contentsOf:)`, which may strip a BOM — assert
  on the file's `Data` instead and plant a BOM once to see it red. (4) Rows
  skipped for extra cells no longer vote on the slash order (filter to
  `cells.count <= columns.width` first), with a leg. (5) `asNew`'s doc comment:
  "only `Desire to Keep` and `Condition` can appear in `missingColumns`".
  Files: `Trove/Import/ImportRows.swift`, `Trove/Import/ImportSchema.swift`,
  `TroveTests/ImportSheetTests.swift`.
  **Verify:** `scripts/verify.sh` green; mutations recorded.
  **Done (2026-10-18):** `anUnreadablePriceAndDateDefaultAndCountAsToday` (0, `now`, two defaults, equal to `itemsPreview`'s count); the fixture's BOM / CR / trailing-newline checks read the file's `Data`; over-wide skipped rows no longer vote on the slash order (`anOverWideRowsDateDoesNotVoteOnTheOrder`); the doc sentence fixed. Mutations, each red: unreadable price uncounted; unreadable date uncounted; a BOM planted in the check's input; the over-wide filter removed. Unit 1,873 / 244 green.

- [x] **T005 — The wishlist rows and the wishlist sheet.**
  Per plan §4, Q4. `WishlistImportRow`, its `asNew(now:missingColumns:)`
  (today's wishlist policy: cost and desire and `Added` default and count;
  currency, product, year and `Looking For` count only when unreadable; a
  missing column's default uncounted), and
  `ImportSchema.wishlistSheet(from:timeZone:locale:)` — the money column for the
  totals rule is `Estimated Cost`, the date column for the order scan is
  `Added`, and `missingDefaultColumns` reports `Desire to Own` and `Added`.
  Same temporary known-names seam as T004. Additive.
  Pattern: T004's `itemsSheet`, and `ImportSchema.wishlistPreview` for the
  policy.
  Tests (**G7**, **G21**, `ImportSheetTests`): criterion 16 — a hand-written
  wishlist sheet with columns out of order, `$` costs with commas, slash `Added`
  dates that settle their order, an `N/A`, an unknown column, a blank row and a
  totals row imports with every row kept and no defaults; required-only (`Name`,
  `Estimated Cost`) names both missing columns and counts zero defaults; the
  same totals and nameless legs as T004, once each (mutations: `Estimated Cost`
  missing from the totals rule → red; `Added` not offered to the order scan →
  red; a missing `Added` counted per row → red).
  Files: `Trove/Import/ImportRows.swift`, `Trove/Import/ImportSchema.swift`,
  `TroveTests/ImportSheetTests.swift`.
  **Verify:** `scripts/verify.sh` green; mutations recorded.
  **Done (2026-10-18):** `WishlistImportRow`, its `asNew` (copied from `wishlistPreview`), and `wishlistSheet` beside the untouched preview. Seven tests in `ImportSheetTests` (26 there): criterion 16's hand-written sheet; required-only; a present column's blank still counted; totals and nameless legs; a nameless wish with a code kept; preview equivalence cell for cell (ISO dates and no `N/A`, where the sheet differs on purpose); unreadable/blank `Added`. Mutations, each red: `Estimated Cost` out of the totals rule; `Added` not offered to the order scan; a missing `Added` counted per row; (extra) a blank `Desire to Own` uncounted. Unit 1,880 / 244 green.

- [x] **T006 — The summary, the words, and the two stores' add path.**
  Per plan §5, §8, Q11, R7. New `Trove/Import/ImportStore.swift`:
  `ImportSummary` (every field plan §5 lists, `missingDefaultColumns` and
  `keptCodeAdds` included — the latter stays 0 until T010 and T011 count it),
  and `ItemImportStore` / `WishlistImportStore` with
  `plan(for:in:timeZone:now:)` and `apply(_:in:now:)` — **adds only in this
  task**: every row goes through `asNew` with the sheet's
  `missingDefaultColumns`, the Trove ID cell is ignored, and `Plan` has no
  `updates` yet (T010 and T011 add them). `apply` is today's commit loop
  **moved, not rewritten**, from `ItemListViewModel.confirmImport` and
  `WishlistViewModel.confirmImport`: placement after every stored position
  computed here, category casing resolved in file order, a readable sale pair
  arriving sold, `Added` restoring `createdAt`. `ImportError` gains `wrongList`,
  `missingColumns`, `duplicateColumn` (the old case stays until T007).
  `ImportCopy` gains `confirmationTitle(summary:)`,
  `confirmationLines(summary:target:recounted:)` and the three failure
  sentences, every string as plan §5 gives it; `ImportSchema.SkipReason` gains
  the reasons plan §5 lists, `alreadyBought` among them. The lines include the
  unknown-codes warning (plan R10, spec Decision 19) — worded here, and placed
  second to last, just above "Updates can't be undone." The view models are
  **not** touched. Additive.
  Pattern: `ItemSaleStore` / `WishlistPurchaseStore` (one writer, callers
  save); `ImportCopy.confirmationMessage(preview:)` and `ImportCopyTests`.
  Tests: **G8** (`ImportCopyTests`) — the title both ways; each line by literal
  with its singular; the order of lines for a summary with everything set; the
  shared-code hint only when a skip carries that reason, including when that
  skip falls past the first five; the four missing-column sentences, shown only
  when `added > 0` (**G21**); the recounted line only when `recounted`, and
  first when it is; the unknown-codes warning by literal for `keptCodeAdds` of
  90 and of 1 — "90 rows have a Trove ID this iPhone doesn't have yet. If
  iCloud is still bringing your collection down, wait — importing now adds them
  a second time." / "1 row has … adds it a second time." — and absent at 0
  (**G22**'s words); "Updates can't be undone." only when `updated > 0`; "No
  problems found." only when nothing else is said; the three failure sentences
  for one, two and three names; every skip reason's string (mutations: the undo
  line shown for adds → red; the hint shown always → red; a missing-column line
  shown for a summary that only updates → red; the unknown-codes line shown at
  0 → red). **G9** — new `TroveTests/ItemImportStoreTests.swift`
  and `WishlistImportStoreTests.swift`, every assertion on a second context
  after the caller's `save()`: rows land after an existing collection in file
  order; a sale pair arrives sold with all four fields and no plan; a casing
  variant takes the existing path's casing; `Added` is the row's date; the
  summary's `added`, `skipped`, `defaultedOnNew`, `unusedColumns`, `totalsRows`,
  `regionDateOrder` and `missingDefaultColumns` equal the sheet's (mutations:
  placement from `0` → red; `createdAt` left at now → red).
  Files: `Trove/Import/ImportStore.swift` (new), `Trove/Import/ImportService.swift`,
  `Trove/Import/ImportSchema.swift`, `TroveTests/ItemImportStoreTests.swift`
  (new), `TroveTests/WishlistImportStoreTests.swift` (new),
  `TroveTests/ImportServiceTests.swift`.
  **Verify:** `scripts/verify.sh` green, both new suites in the count; mutations
  recorded.
  **Done (2026-10-18):** `ImportStore.swift` — `ImportSummary`, the `ItemsImportSheet` / `WishlistImportSheet` typealiases, both stores (adds only; `apply` is the two commit loops moved verbatim; the view models keep their copies until T007). `ImportError` gains the three cases; `ImportCopy` gains the title, the lines and the three failure sentences; `SkipReason` gains plan §5's reasons. `ImportCopyTests` +14 (G8, G21's and G22's wording); `ItemImportStoreTests`, `WishlistImportStoreTests` (G9, second context). Mutations, each red: the undo line for adds; the hint always; a missing-column line for an update-only summary; the unknown-codes line at 0; placement from 0 on each list; `createdAt` left at now. Singulars chosen where the plan gave none (e.g. "1 row has sale details for an item you still own. Mark it sold in the app."; "Dates read as day/month/year, from this iPhone's region."). `skipped` merges the sheet's and the store's, sorted by row. No existing test rewritten; the "ends with Nothing was imported." test now loops the new cases. Noted for the sweep: the shipped `.wrongList` sentence reads "a Items export" (`ImportService.swift:98`, since `012`), now pinned by `theThreeFailureSentences`. Unit 1,903 / 246 green, re-run by the orchestrator after the mutations.

- [x] **T007 — The switch: the service, the view models, and the old gate retired.**
  Per plan §3, §5, §8, Q3, Q6. `ImportService`'s two requirements take
  `locale:` and return sheets (`@concurrent` kept on requirement and
  implementation); `FileImportService` maps `ImportColumns.HeaderError` onto
  the three new `ImportError` cases; `ImportPresentation<Row>` carries `sheet`,
  `summary` and `recounted` (always false until T010). Both view models:
  `importCSV(from:)` parses with `timeZone: .current, locale: .current`, then
  stages `plan(…).summary`; the three alert accessors read the summary through
  `ImportCopy`; `confirmImport()` **keeps its synchronous capture** (read the
  doc comment — the `012` T017 finding), returns early unless
  `summary.writesAnything`, and in its task calls `plan` again, `apply`,
  `save()`, with `rollback()` and the save-failure copy on any throw. Deleted,
  with nothing left to call them: `itemsPreview`, `wishlistPreview`,
  `requireItemsHeader`, `requireWishlistHeader`, `requireHeader`, the old
  `ImportSchema.HeaderError`, `ImportPreview` and its two typealiases,
  `ImportError.headerMismatch`, `ImportCopy.confirmationTitle(importCount:target:)`
  and `confirmationMessage(preview:)`, `ExportSchema.itemSchemaBoundaries` and
  `wishlistSchemaBoundaries`. **Comments count**: `ExportSchema.swift:50`–`53`
  names `ImportSchema.itemsPreview` and is corrected. Neither list view
  changes; if `ImportWiringTests` goes red, re-read it before touching it.
  Before anything else, **byte-copy** today's `docs/samples/items-full.csv` and
  `docs/samples/wishlist.csv` to `TroveTests/Fixtures/Import/items-020-layout.csv`
  and `wishlist-020-layout.csv` (`cp`, checked with `cmp`), with a short
  `README.md` saying they are the layout `020` shipped and must never be edited.
  Pattern: the existing import sections of the two view models; `TestSupport`'s
  `ImportServiceSpy` and `GatedImportServiceSpy`.
  Tests (**G10**, **G16**). **Re-pointed, assertions unedited**: `TestSupport`
  gains one helper, `asAllNew` on each sheet type, returning `validated`,
  `skipped` and `defaultedFieldCount` built from the production `asNew` — every
  existing field-policy test in `ImportSchemaTests`, `DocsSampleTests` and the
  two view-model import suites calls the sheet function and that helper, and
  its expectations stay as they are; those tests staying green **is** the
  evidence that a new row is read as it was. **Rewritten to the new rule, each
  named in the Done note**: `missingExtraRenamedAndReorderedColumnsAllMismatch`
  (missing required → refused and named; extra → imported and listed; renamed
  optional → unused; reordered → identical rows);
  `theTwoLegacyItemWidthsPassAndTheWidthsBetweenThemDoNot` (the widths between
  now import — renamed for what it pins); `anEmptyFileFailsTheGateNotTheRowPolicy`
  (an empty file is missing every required column);
  `extraContentCellsSkipTheRow` and `aLegacyFilesOverlongRowIsStillExtraColumns`
  (the new reason, judged against the header's width); the boundary literals in
  `ExportSchemaTests` (replaced by the layout fixtures below); `ImportCopyTests`'
  pins of the retired title, message and header-mismatch sentence; the spies.
  **New**: every shipped layout imports with zero skips and zero defaults
  through the live `FileImportService` — items at 12 (`items-partial.csv`'s
  header over clean rows), 14 (`items-resaved.csv`), 18 (the inline file
  `anEighteenColumnItemsFileImportsWithNothingRecorded` already builds) and 19
  (`items-020-layout.csv`); wishlist at 7, 9 and 10 (`wishlist-020-layout.csv`)
  (criterion 9); each whole-file failure — unreadable, not UTF-8, unclosed
  quote, too large, missing column, duplicated column — leaves a second
  context's fetch empty (37); `ImportConcurrencyTests`' probe still reports off
  the main thread; `locale` reaches the schema (an ambiguous slash file through
  the service under `en_GB` reads day-first); view models — the confirmation is
  staged with nothing written, Cancel leaves the store untouched, a summary
  that writes nothing offers no import action and `confirmImport()` returns nil
  (36); a required-columns-only file staged through the view model shows the
  two missing-column lines and no defaults line (41) (mutations: one layout's
  column lookup misspelled → that layout shows a default → red; `locale`
  dropped in `FileImportService` → red; `importOffersConfirmation` on
  `!rows.isEmpty` → red for a sheet whose only row is nameless).
  `docs/samples/README.md`: the `bad-headers.csv` row says it now fails as
  missing `Name`; `items-partial.csv`'s row keeps its numbers (5 import, rows 5
  and 7 skipped, 6 defaults — confirm, do not assume).
  Files: `Trove/Import/ImportService.swift`, `Trove/Import/ImportSchema.swift`,
  `Trove/Import/ImportRows.swift`, `Trove/Export/ExportSchema.swift`,
  `Trove/ViewModels/ItemListViewModel.swift`, `Trove/ViewModels/WishlistViewModel.swift`,
  `TroveTests/TestSupport.swift`, `TroveTests/ImportSchemaTests.swift`,
  `TroveTests/ImportServiceTests.swift`, `TroveTests/ItemListViewModelTests.swift`,
  `TroveTests/WishlistViewModelTests.swift`, `TroveTests/ExportSchemaTests.swift`,
  `TroveTests/DocsSampleTests.swift`, `TroveTests/Fixtures/Import/` (new: two
  CSVs and a README), `docs/samples/README.md`.
  **Verify:** `scripts/verify.sh` green; mutations recorded; the Done note lists
  the tests re-pointed (by suite) and the tests rewritten (by name), and
  confirms by a grep **that includes comments** that no deleted symbol is still
  named anywhere under `Trove/` or `TroveTests/`. Then `scripts/verify.sh ui`
  once at the phase end, count recorded. **For the phase review, the
  orchestrator's bundle shows each rewritten shipped test before and after**
  (`git show main:<file>` for the old body beside the diff), so the reviewer
  judges a rule being re-pinned, not a test disappearing.
  **Done (2026-10-18):** the service returns sheets and takes `locale:`; both view models stage `plan(…).summary` and commit through the stores, `confirmImport()` keeping its synchronous capture; list views unchanged. Deleted: the header gate, both previews, `ImportPreview`, `headerMismatch`, the old title and message, `extraColumns`, both boundary arrays — grep including comments over `Trove/` and `TroveTests/` finds none. Fixtures byte-copied (`cmp`); the note is `import-fixtures.md`, not `README.md` (a second `README.md` collides in the flat test bundle with `Fixtures/Reverb/README.md`). **Re-pointed, assertions unedited**: the field-policy, wrong-list and header tests in `ImportSchemaTests`; three `DocsSampleTests`; `ImportServiceTests`' canonical and mapping tests; `ImportConcurrencyTests`; the four view-model import/commit suites (through `asAllNew` / staged-sheet helpers). **Rewritten to the new rule**: `missingExtraRenamedAndReorderedColumnsFollowTheNameRule` (was `…AllMismatch`); `everyItemsWidthFromTwelveToNineteenImports` (was `theTwoLegacyItemWidthsPass…`); `anEmptyFileFailsTheGateNotTheRowPolicy`; `extraContentCellsSkipTheRow`; `aLegacyFilesOverlongRowIsStillExtraColumns`; `theLegacyLayoutStillPasses`; `anEighteenColumnItemsFileImportsWithNothingRecorded`; `aNineColumnWishlistFileImportsWithNothingRecorded`; `wishlistRowFatalsMatchTheItemsRules`; `requiredBlanksAndUnparseablesDefaultAndCount` (`n/a` → `abc`, still 6); `theSalePairRuleCountsOneDefaultPerDroppedSale` (`07/04/2026` → `someday`); `ExportSchemaTests.theLegacyLayoutsArePinnedByLiteralName`; `ImportCopyTests.theSkipListingCapsAtFive`, and five retired with the functions they pinned, each superseded by a `021` test; `theOtherListsFileMapsToTheFlaggedMismatch`; both alert-accessor tests; two `DocsSampleTests`; the four preview-equivalence tests in `ImportSheetTests` (comparison against the deleted preview removed, literal pins kept); `ImportColumnsTests`' widths as literals; the spies. **New**: `ImportLayoutTests` (items 12/14/18/19, wishlist 7/9/10, through the live service, zero skips and defaults); `ImportWholeFileFailureTests` (six failures × both lists, second context empty); `theLocaleReachesTheSchema`; per view model — staged before any write and Cancel writes nothing, a summary writing nothing offers no import and confirm returns nil, required-only shows the two missing-column lines. `items-partial.csv` confirmed: 5 import, rows 5 and 7 skipped, 6 defaults. Mutations, each red: a layout's lookup pointed at the wrong column (a literal typo traps at `position(of:)` instead); `locale` dropped; `importOffersConfirmation` on rows, each list; `@concurrent` dropped. `ImportWiringTests` never went red. Unit 1,909 / 248 green.

- [x] **T007a — Phase 2 review notes: one list of default columns, honest names, a width check, literal expectations, the article.**
  *(Added 2026-10-19 — Phase 2 review, second-look notes 1–6.)* (1) The
  default-column names (`Desire to Keep`, `Condition`; `Desire to Own`, `Added`)
  are typed in the sheet readers, both `asNew` and `ImportCopy.missingColumnLine`
  — declare them once on `ExportSchema` beside the required lists, read them in
  all three, and make `missingColumnLine` exhaustive over them instead of
  `default: nil`. (2) Rename the two preview-equivalence tests in
  `ImportSheetTests` for what they now pin, and the stale names and comment the
  review lists (`theOtherListsFileMapsToTheFlaggedMismatch`,
  `aWishlistFileFailsTheItemsPreviewAsWrongList`,
  `anItemsFileFailsTheWishlistPreviewAsWrongList`, "The previews take no
  instant"). (3) `ImportLayoutTests`' 14-column leg requires its shaped header to
  be 14 cells. (4) `ImportWholeFileFailureTests`' doc comment says its
  store-empty half holds by construction and the failing half is the
  failure-not-confirmation check. (5) The empty-file expectations in
  `ImportSchemaTests` and `ImportColumnsTests` use literal names, not
  `ExportSchema.itemRequiredHeaders`. (6) The `.wrongList` sentence reads "an
  Items export" (the article only — plan R7, fit not meaning), its pin updated.
  Files: `Trove/Export/ExportSchema.swift`, `Trove/Import/ImportSchema.swift`,
  `Trove/Import/ImportRows.swift`, `Trove/Import/ImportService.swift`,
  `TroveTests/ImportSheetTests.swift`, `TroveTests/ImportServiceTests.swift`,
  `TroveTests/ImportSchemaTests.swift`, `TroveTests/ImportColumnsTests.swift`.
  **Verify:** `scripts/verify.sh` green; one mutation — a misspelled name in the
  shared list → red.
  **Done (2026-10-19):** `ExportSchema.DefaultedColumn` (raw-valued, so `missingColumnLine`'s switch is exhaustive) with `itemDefaultedColumns` / `wishlistDefaultedColumns`, read by both sheet readers, both `asNew` and the copy. Renamed: `headerErrorsMapToWrongListMissingColumnsAndDuplicateColumn`, `aWishlistFileFailsTheItemsSheetAsWrongList`, `anItemsFileFailsTheWishlistSheetAsWrongList`, `asNewCountsEachRowsDefaultsAsTheLiteralsPin`, `wishAsNewCountsEachRowsDefaultsAsTheLiteralsPin`; the stale comment fixed. The 14-column leg requires 14 cells; the whole-file-failure doc comment is honest; empty-file expectations are literals. `.wrongList` reads "an Items export", its pin rewritten. Mutations: a misspelled name → red by `position(of:)`'s trap; (extra) a real but wrong name → four `ImportSheetTests` expectations red. Left for the sweep: `.tooLarge` has the same article slip ("a Items export"). Unit 1,909 / 248 green. **Phase 2 closed** — review signed off; phase-end UI run at `16c7b77` 43/43 green.

  **Phase 2 closes here — pause for the person** (walkthrough above; the phase
  review first). The report says, as a statement the person can overturn: the
  alert's wording was fitted to an alert, which draws no bold, and three
  missing-column sentences were worded after theirs (plan R7). It also records
  what the person saw for criterion 2 — their own file — in their words, for
  the close-out.

## Phase 3 — The Trove ID, and updating by re-import · walkthrough: yes — Settings › Templates and every CSV export: the header reads `Name *`, `Purchase Price *`, `Purchase Date *` (on the wishlist `Name *`, `Estimated Cost *`) and the last column is `Trove ID`, with a code on every row and none in the templates; export the collection, open it in Google Sheets, change a price and a category, fill in Bought down the column, add one row of your own with no Trove ID, download it as CSV and import it: the confirmation counts what will be updated, added and left unchanged and says updates can't be undone, and after Import exactly those items changed — photos, sell plans and your custom order as they were, the new row at the end; import an untouched export and it says nothing to import, every row unchanged; empty a cell in the sheet and import: that value stays; fill the sale columns for something you still own: it stays owned and the confirmation says so; a sold item's sale price can be corrected from the sheet; paste a wishlist row, Trove ID and all, into the items sheet: that row is left out and the confirmation says its Trove ID belongs to the other list; export the wishlist, mark one entry bought, import the old file: that row is left out as already bought; import `docs/samples/items-full.csv`: the confirmation warns "12 rows have a Trove ID this iPhone doesn't have yet. If iCloud is still bringing your collection down, wait — importing now adds them a second time." (go ahead — they are the sample's rows), and importing it a second time carries no such warning, nor does your own untouched export; then `docs/samples/items-edited.csv` shows every line the confirmation can carry at once, the warning now counting 1 row — is that readable as an alert?; the PDF is as it was; the Wishlist does the same with its own columns; and `docs/csv-reference.md` now opens with this loop. **One thing only you can do**: open `docs/samples/items-full.csv` in Google Sheets, change nothing, File › Download › Comma-separated values, and hand that file back — it becomes the recorded proof that the codes survive a spreadsheet

- [x] **T008 — Export writes the star and the Trove ID; the templates follow.**
  Per plan §6, Q10, P2, P10. `ExportSchema.itemHeaders` and `wishlistHeaders`
  gain `troveIDHeader` as their last element; `headerRow(_:required:)`,
  `itemHeaderRow`, `wishlistHeaderRow`; `itemsTable` / `wishlistTable` write the
  header row; both records gain `var troveID: UUID? = nil`, filled from
  `item.id` in each `init(item:)`; both row functions append the code. The doc
  comment on `itemHeaders` records why append-only is still the rule.
  `SettingsViewModel`'s two templates pass the header rows. In
  `ImportRows.swift`: both `asNew` functions carry `troveID` when the cell held
  a code, and **T004's temporary known-names seam is removed** — the reader's
  known names are the two arrays again. The stores still ignore the code until
  T010.
  Pattern: `020` T011's `Bought` column through `ExportSchema` and its tests.
  Tests (**G11**): `ExportSchemaTests` — both header rows by literal, 20 and 11
  cells, stars on exactly the required names, `Trove ID` last; a record's row
  ends in its `uuidString`, and in an empty cell when nil; the existing row
  literals updated for the trailing cell and otherwise untouched (P10: money
  and dates as they were). `ItemListViewModelTests` (owned, sold, both),
  `WishlistViewModelTests`, `SettingsViewModelTests` (Export All's two files):
  the staged table's header is the starred row and every row's last cell is
  that item's `id` — non-empty, all different (criterion 18).
  `SettingsViewModelTests`: both templates are the header row and no rows — the
  pins at the two places that assert `ExportSchema.itemHeaders` /
  `wishlistHeaders` are **rewritten** to the header rows.
  `ImportSchemaTests.theTemplatesEndInBoughtAndLookingFor` **rewritten and
  renamed**: each template ends in `Trove ID` and imports as zero rows with no
  failure. The two export round-trip tests still pass with the new header.
  `PDFComposerTests` and `PDFComposerStockTests` green **unedited**, plus one
  assertion that no `PDFField` label or value of an entry built from a record
  with a code contains it (criterion 21) (mutations: `init(item:)` dropping
  `troveID` → red in all five export paths; `itemsTable` on `itemHeaders` → the
  star legs red; a template on the unstarred names → red; a `Trove ID`
  `PDFField` added → red).
  Files: `Trove/Export/ExportSchema.swift`, `Trove/Import/ImportRows.swift`,
  `Trove/Import/ImportSchema.swift`, `Trove/ViewModels/SettingsViewModel.swift`,
  `TroveTests/ExportSchemaTests.swift`, `TroveTests/ImportSchemaTests.swift`,
  `TroveTests/ItemListViewModelTests.swift`, `TroveTests/WishlistViewModelTests.swift`,
  `TroveTests/SettingsViewModelTests.swift`, `TroveTests/DocsSampleTests.swift`
  (only if a sample test pins a header width).
  **Verify:** `scripts/verify.sh` green; mutations recorded; the rewritten pins
  named.
  **Done (2026-12-21):** as written; T004's seam was in `ImportSchema.swift`, not `ImportRows.swift`, and is gone. Four test files outside the list needed mechanical edits: `ImportSheetTests`, `ItemImportStoreTests`, `WishlistImportStoreTests` (row builders need a `Trove ID` cell) and `ImportColumnsTests` (its own copy of the seam). New: `headerRowsStarTheRequiredNamesAndEndInTheTroveID`, `aRowEndsInItsTroveIDOrInAnEmptyCell`, `noPDFFieldCarriesTheTroveID`. Criterion 18's five paths: `theThreeScopesPartitionTheRecordFromANarrowedSoldSide`, the wishlist's `exportedRowsAreTheVisibleItemsInVisibleOrder`, `theCSVPairIsBothListsWholeInCustomOrderInOneCall`. Rewritten and renamed pins: `theTemplatesEndInTheTroveIDAndImportAsNoRows`, `everyItemsWidthFromTwelveToTwentyImports`, `theBoughtCellIsBeforeTheTroveIDAndCarriesNewUsedOrNothing`, `theLookingForCellIsBeforeTheTroveIDAndCarriesNewUsedOrNothing`, `tablesPairThePinnedHeaderRowsWithSerializedRows`; header and width literals updated in the export, import, columns, sheet and Settings tests. The PDF composer suites are unedited. Mutations, all red: `init(item:)` dropping the code (all five paths), tables on bare names, templates on bare names, a `Trove ID` PDF field, `asNew` dropping the code, a required name dropped, the row functions without the last cell. Unit 1,912 / 248 green.

- [x] **T009 — The update rule and the matching rule, as pure functions. `review: per-task`.**
  Per plan §7, P8, R2 and spec Decisions 10, 12, 14, 15, 18, 20, 21. In
  `ImportRows.swift`: `ItemChanges` and `WishlistChanges` (a field is non-nil
  only when it is to be written — the type cannot express a clear);
  `ItemImportRow.changes(against:category:timeZone:)` and the wishlist twin,
  exactly by plan §7's per-cell rule — **never calling `asNew`**, dates compared
  by calendar day through `ExportSchema.day`, text against trimmed text with
  CRLF and CR read as LF, the sale's two cases; and
  `ImportMatching.outcomes(ids:storedCounts:refused:)` with the precedence plan
  §7 gives. No store, no view model, nothing calls them yet.
  Pattern: `Item.storage(for:)` / `condition(raw:refinement:)` (a pure rule
  with its tests beside it, `020` T001); `ImportSchemaTests`' record-building
  helpers for the fixtures.
  Tests (**G12**, **G13**): new `TroveTests/ImportUpdateTests.swift`, no
  container. Against a record whose every value differs from its field's
  default: each of name, category, purchase price, currency, purchase date,
  place, current value, desire, condition, condition notes, serial number,
  notes, Reverb product, year and Bought, changed alone, yields exactly that one
  field (criterion 23); an empty cell and an `N/A` yield nothing, for serial
  number, purchase date and current value (24 — **at this level a missing
  column is the same `empty` cell, and the store-level missing-column legs are
  T010's; "missing column × purchase date" does not exist, because criterion 5
  refuses that file — do not write a test that claims it**); `abc` for a price,
  `9` for desire, `someday` for a date yield nothing and count one each (25);
  an empty name yields no name change and still carries the row's other changes
  (26); a cell equal to the item yields nothing — including a date on the same
  calendar day as a stored mid-afternoon instant, text equal after trimming,
  and a multi-line note that differs only in `\r\n` for `\n`; the sale: a sold
  record takes a corrected date, price, place and note, each alone; emptied
  sale cells on a sold record yield nothing; filled sale cells on an owned
  record set `hasUnusedSaleCells`, write nothing and count nothing, while the
  row's other changes stand (34). The wishlist twin over its ten fields,
  `Added` by day. `ImportMatching`: empty → `new(keeping: nil)`; unreadable →
  the same; one stored match → `update`; none → `new(keeping:)` that code; the
  same code on two and on three rows → `sharedInFile` for each, naming the
  others, even when it matches a stored row; two stored rows with the code →
  `ambiguousInStore` (42); a code in `refused` → `refused` with **its own**
  reason, for both an other-list code (44) and an already-bought one (45), and
  never `update` or `new` (mutations: `changes` built from `asNew`'s record →
  the unreadable and empty legs red — **this is the mutation that matters, run
  it first**; dates compared by instant → the same-day leg red; line endings
  compared raw → the multi-line leg red; sale cells written onto an owned
  record → red; an empty cell writing nil → red at the type or the test, say
  which; the first of two sharing rows returned as `update` → red; an unmatched
  code returned as `new(keeping: nil)` → red; `refused` consulted after the
  store match → the already-bought leg red).
  Files: `Trove/Import/ImportRows.swift`, `TroveTests/ImportUpdateTests.swift`
  (new).
  **Verify:** `scripts/verify.sh` green (orchestrator re-runs); every mutation
  recorded verbatim; the new suite in the count.
  **Done (2026-12-21):** as written. `ItemChanges` / `WishlistChanges`, `changes(against:category:timeZone:)` on both rows, the shared private `CellComparison`, and `ImportMatching.outcomes(ids:storedCounts:refused:)` over `(rowNumber, Cell<UUID>)`, `sharedInFile(with:)` carrying the other rows' numbers. `ImportUpdateTests`: 24 tests, no container, fixtures in Asia/Tokyo. Mutations, all red: `changes` built from `asNew` (first, alone: 90 issues); dates by instant; line endings raw; sale cells onto an owned item; an empty cell clearing (nil is ruled out by the type; an empty text cell writing `""` is red at the test); first sharing row as `update`; unmatched code dropped; `refused` after the store match; and six extra (time zone ignored, text untrimmed, unreadable uncounted, store before file-sharing, one reason for all refusals, two stored rows as `update`). Unit 1,936 / 249 green, re-run by the orchestrator. Per-task review signed off; its notes → T009a and the T010 dispatch.

- [x] **T009a — T009 review notes: the text rule on every text field, the wishlist category argument, a sharing test that needs no unique row numbers.**
  *(Added 2026-12-21 — T009's per-task review, notes 1, 2 and 4.)* (1) The
  trimmed-text and line-ending tests cover every text field of both lists, on a
  sold record with multi-line stored values — condition notes and sale note
  above all. (2) The wishlist twin of
  `theCategoryComparedAndWrittenIsTheOneTheStoreHandsOver`. (3) `outcomes`
  decides sharing by how many rows carry the code, not by whether another row
  number is left after filtering.
  Files: `Trove/Import/ImportRows.swift`, `TroveTests/ImportUpdateTests.swift`.
  **Verify:** `scripts/verify.sh` green; mutations: `comparison.text` replaced by
  raw equality on each newly covered field → red; the wishlist reading its own
  category cell → red; two entries with one row number and one code → shared.
  **Done (2026-12-21):** `textEqualAfterTrimmingIsNoChange` covers all eight item text fields and the wishlist's three; `aNoteThatDiffersOnlyInItsLineEndingsIsNoChange` covers Condition Notes, Notes, Sale Note and the wishlist's Notes, CRLF and CR, both directions. New: `theWishCategoryComparedAndWrittenIsTheOneTheStoreHandsOver`, `twoEntriesWithTheSameRowNumberAndCodeAreStillShared`. Mutations: raw equality on all eleven text comparisons → every field red on its own; the wishlist reading its own cell → red; the filter-based sharing → the new leg red. Unit 1,938 / 249 green.

- [x] **T010 — Items: matching and updates through the store and the view model. `review: per-task`.**
  *(Marked per-task 2026-10-08 — sign-off B2.)* **Owns criteria 43 and 47 for
  the collection** (T011 mirrors both for the wishlist). Per plan §8, Q3, Q5,
  P11, R2, R9, R10, spec Decisions 18, 19, 20 and 24.
  `ItemExportRecord.init(item:includingPhoto:)`
  gains its defaulted parameter (`true`; `false` reads no photo).
  `ItemImportStore.plan` fetches every `Item` and every `WishlistItem.id`
  (`refused`, "its Trove ID belongs to the other list"), runs `ImportMatching`,
  and per outcome builds an add (`asNew`; nil → skipped "no name"), an update
  (canonicalised category, the photo-less snapshot, `changes`), an unchanged
  count, or a skip with its reason; `Plan` gains `updates`; the summary gains
  `updated`, `unchanged`, `unreadableOnUpdates` (matched rows, updated **or**
  unchanged), `unusedSaleRows`, the new skips, kept in row order, and
  **`keptCodeAdds`** — one for each add built from a `new(keeping:)` outcome
  whose code is non-nil, so never a matched row, a row with no code, or a
  kept-code row that was skipped (Decision 19; T006's line then shows itself).
  `apply`:
  for a kept code, `MarketLocalStore.clear(subjectID:)` for that code and then
  `item.id` set **before** insert; each change written **inside its own
  `if let`** (condition through `item.condition`, the sale through
  `item.sale`); the item's market rows cleared first when its Reverb product
  changes; `updatedAt` stamped on updated items only; nothing touched on an
  unchanged row. `ItemListViewModel.confirmImport()`: after the second `plan`,
  **if its summary differs from the staged one — compared whole, `==` on
  `ImportSummary`, not on its counts — write nothing and present the
  confirmation again over the new summary with `recounted: true`** (Decision
  24); otherwise apply and save. Confirming the re-presented one runs the same
  method, so it applies if nothing moved again.
  Pattern: T006's add path; `ItemDetailViewModel.setMatch` for the market
  clear; `ItemListViewModelCommitTests.commitRestoresBoughtAndVeryGoodThroughTheCSV`
  for an export → CSV → parse → commit → second-context test.
  Tests (**G14**; `ItemImportStoreTests` and `ItemListViewModelCommitTests`,
  every persisted assertion on a second context). **The four store-level
  guards, first**: (i) an item with **every optional field filled** and a row
  changing only its notes — every other stored field is what it was, asserted
  field by field, a text, a money and a date field among them; (ii) a matched
  row with an empty price, `abc` for the date and `N/A` for the serial — the
  three stored values unchanged and `unreadableOnUpdates == 1` (25); (iii) a
  file with no `Serial Number` and no `Current Value` column — both stored
  values unchanged (24); (iv) a matched row with an empty Name — updated, the
  name kept, the row not skipped (26). The round trip (criterion 22): a
  collection of awkward values — a mid-afternoon purchase date, a sold item
  with a note, Very Good, a nil current value, notes with padding, **a note
  with line breaks**, a name that needs quoting — exported as owned-and-sold,
  written by `CSVWriter`, parsed, planned: zero added, zero updated, every row
  unchanged, and after `confirmImport()` (which must return nil) every item's
  `updatedAt` and stored dates are what they were. Updates: the fifteen fields
  changed through a file land on a second context, Very Good as the stored pair
  `("good", "very good")`, the confirmation counting the row (23); an ID-less
  file twice makes two copies (27 — `committingTheSameFileTwiceDuplicatesEveryRow`,
  kept); a row whose code matches nothing arrives carrying it, **market rows
  left under that code by a deleted item are gone**, and the same file again
  updates nothing and adds nothing (28); two rows sharing a stored item's code
  leave it untouched and are both listed with the hint (29); `abc` in the code
  cell adds a row with a fresh code, counted (30); two stored items sharing a
  code are both untouched and the row is listed with its reason (42); a
  wishlist entry's code in an items file is listed, nothing is added and the
  entry is unchanged (44); a five-item collection and a one-row file leave the
  other four as they were (31); an updated item keeps its photos, its
  `plannedForWishlistItems`, its `sortOrder` and its market figure row, new
  rows append after everything in file order, and a changed Reverb product
  clears that item's market rows and nobody else's (32); Bought filled on every
  row of an export sets each item (33); the sold rules end to end, including a
  new row with a readable pair arriving sold (34). **G22 (criterion 43)**: a
  five-row file over a two-item store — two rows whose codes match, two whose
  codes match nothing, one with no code — stages a summary with `added == 3`
  and `keptCodeAdds == 2`, and the staged confirmation's lines include the
  warning's literal for 2; the same file with every code matching gives 0 and
  no such line; an ID-less file gives 0 and no such line though every row is
  added; a nameless row with an unknown code is skipped and not counted.
  **G23 (criterion 47)**: a one-row file whose code matches nothing is staged
  (`added == 1`); an item carrying that code is then inserted and saved through
  a second context, as iCloud would deliver it; `confirmImport()` returns
  without writing — a third context shows one item with that code, its fields
  as the insert left them — and the presentation is a confirmation again with
  `recounted` true, "Your collection changed while this was open. Check the
  numbers again." as its first line, `updated == 1` and `added == 0`; a second
  `confirmImport()` applies that update, the re-presented confirmation having
  offered Import (`importOffersConfirmation` true); and with the store
  untouched between stage and confirm, the first confirm applies. One more leg
  for the whole-summary comparison, a change that moves no count: a two-row
  file — one row with no code, one whose code a wishlist entry holds (skipped,
  "its Trove ID belongs to the other list") — is staged; the entry is then
  deleted and two items sharing that code inserted, so the same row is skipped
  for Decision 18's reason instead and every count holds; `confirmImport()`
  still writes nothing and re-presents. And
  `rollbackClearsUnsavedInsertsFromTheContext`'s
  shape extended to updates — changes written by `apply` and then rolled back
  leave the stored values on a second context and on a refetch of the same one
  (a failing `save()` cannot be forced in memory, so *that* `confirmImport`
  calls `rollback()` stays with `ImportWiringTests`' existing scan and is
  listed as untested in plan §9 — say so in the Done note) (mutations: **one
  optional assigned unconditionally in `apply` — `item.serialNumber =
  changes.serialNumber` → guard (i) red; run this one first**; two assignments
  crossed (`purchaseLocation` ↔ `saleLocation`) → red; `updatedAt` stamped on
  unchanged rows → the round trip red; `id` assigned after insert, or not at
  all → 28 red; the kept-code clear skipped → red; **G22**: `keptCodeAdds`
  counting every code-carrying row → 4, red; counting every add → 3, and the
  ID-less leg red; counting a skipped kept-code row → red; **G23**: the
  summaries not compared at confirm → the write happens, red; `recounted` left
  false → the first-line assertion red; the re-presented confirmation built
  over the staged summary rather than the new one → `updated == 1` red; the
  re-presented confirmation not offering Import → red; the comparison on counts
  alone → the no-count-moves leg red; the product clear run on every update →
  32 red, and skipped → red;
  `sortOrder` rewritten on update → red).
  Files: `Trove/Import/ImportStore.swift`, `Trove/Export/ExportSchema.swift`
  (`includingPhoto:`), `Trove/ViewModels/ItemListViewModel.swift`,
  `TroveTests/ItemImportStoreTests.swift`, `TroveTests/ItemListViewModelTests.swift`.
  **Verify:** `scripts/verify.sh` green (orchestrator re-runs); every mutation
  recorded verbatim; the Done note gives the criterion each new test carries,
  **43 and 47 by test name**.
  **Done (2026-12-21):** as written; 28 new tests, no shipped test changed. **Criterion 43**: `keptCodeAddsCountsOnlyTheRowsAddedKeepingACode`, `theUnknownCodesWarningCountsTheRowsAddedKeepingACode`. **Criterion 47**: `anItemArrivingUnderAStagedCodeIsAskedAboutAgainNotUpdated`, `anUntouchedStoreIsWrittenAtTheFirstConfirm`, `aRowSkippedForANewReasonIsAskedAboutAgainThoughNoCountMoved`. Others — 22: `anUntouchedExportReimportsAsUnchanged`, `anUnchangedRowWritesNothingAtAll`, `twoStoredCasingsOfOneCategoryAreBothUnchanged`; 23: `aRowChangingOnlyTheNotesLeavesEveryOtherStoredFieldAsItWas` (guard i), `theFifteenFieldsChangedInAFileLandOnTheItem`, `anUpdatesCategoryTakesTheCasingAlreadyInUse`; 24/25: `emptyUnreadableAndNACellsLeaveTheStoredValues` (ii), `columnsMissingFromTheFileLeaveTheStoredValues` (iii); 26: `aMatchedRowWithNoNameUpdatesTheRestAndKeepsTheName` (iv); 27: `aRowWithNoTroveIDIsAddedBesideAnItemOfTheSameName`, `committingTheSameFileTwiceDuplicatesEveryRow`; 28: `anUnmatchedCodeIsKeptAndInheritsNoMarketRows`, `aRowKeepingItsCodeIsNotAddedASecondTime`; 29: `twoRowsSharingAStoredCodeAreBothListedAndTheItemIsUntouched`; 30: `textThatIsNotACodeAddsTheRowWithAFreshCodeAndIsCounted`; 31: `itemsAbsentFromTheFileAreAsTheyWere`; 32: `anUpdateKeepsPhotosPlansOrderAndMarketRows`, `aChangedReverbProductClearsThatItemsMarketRowsAndNobodyElses`; 33: `fillingInBoughtOnEveryRowOfAnExportSetsEachItem`; 34: `theSaleRules`; 42: `aCodeTwoStoredItemsShareTouchesNeither`; 44: `aWishlistEntrysCodeInAnItemsFileIsLeftOut`. Q5: `theComparisonSnapshotReadsNoPhoto` pins the initializer, not `plan`'s call site. `rollbackRestoresTheItemsAnUpdateWroteOnto`; that `confirmImport`'s catch calls `rollback()` stays with the `ImportWiringTests` scan and is otherwise untested. Mutations: 26 run (the unconditional serial number first), all red but one — **`id` assigned after insert stays green**, since the same `id` is persisted by the one save; the half that matters, `id` never assigned, is red. `updatedAt` stamped on unchanged rows is red in `anUnchangedRowWritesNothingAtAll`, not in the round trip, which returns before `apply`. Categories of adds and updates resolve together in file order, so one file cannot store two casings of a new category. Unit 1,966 / 249 green, re-run by the orchestrator. Per-task review signed off; notes → T010a.

- [x] **T010a — T010 review notes: sale cells on an unchanged row, the market clear under rollback, the sale's plan link, one resolved category.**
  *(Added 2026-12-21 — T010's per-task review, notes 1, 2, 4, 5, 9.)* (1) An
  owned item whose row fills only the sale cells: `unchanged == 1`,
  `unusedSaleRows == 1`, `updated == 0`. (2) The rollback test also changes a
  Reverb product and asserts the market rows come back. (3) `StoredItem` gains
  `boughtFromWishlistItem`, and the corrected sold item carries a
  `soldTowardWishlistItem`, so keeping the link is not nil == nil. (4) `Plan`
  carries each add's resolved category and `apply` uses it, instead of
  resolving twice from two lists — settled here because T011 copies it. (5) The
  missing blank `///` in `confirmImport`'s doc comment.
  Files: `Trove/Import/ImportStore.swift`, `Trove/ViewModels/ItemListViewModel.swift`,
  `TroveTests/ItemImportStoreTests.swift`.
  **Verify:** `scripts/verify.sh` green; mutations: the unused-sale count moved
  into the updates branch → red; the plan link dropped on a sale correction →
  red; `apply` ignoring the resolved path → red.
  **Done (2026-12-21):** `Plan.adds` is `[(row:, categoryPath:)]`, resolved once in `plan`; `apply` resolves nothing. New: `anOwnedItemsUnusedSaleCellsAreCountedOnAnUnchangedRow` (34). `rollbackRestoresTheItemsAnUpdateWroteOnto` (in `ItemListViewModelTests.swift`, so that file was touched too) now changes the Reverb product and sees the market rows return; `StoredItem` gains `boughtFrom`; the corrected item in `theSaleRules` has a real plan link. Mutations, all red: the unused-sale count moved into the updates branch; the plan link dropped on a correction; `apply` ignoring the resolved path. Unit 1,967 / 249 green.

- [x] **T011 — Wishlist: matching and updates through the store and the view model.**
  Per plan §8, spec Decisions 20 and 21 (R4 as first drafted is overturned).
  `WishlistExportRecord.init(item:includingPhoto:)`. `WishlistImportStore.plan`
  and `apply`, T010's shape over `WishlistImportRow` / `WishlistChanges`: the
  matchable set is the entries **still wanted**; `refused` holds every
  `Item.id` ("its Trove ID belongs to the other list") and every **bought**
  entry's `id` ("already bought"); `Added` written to `createdAt`; the kept-code
  market clear; the market clear on a changed Reverb product; no sale rules;
  `keptCodeAdds` counted as T010 counts it (criterion 43).
  `WishlistViewModel.confirmImport()` takes T010's compare-and-re-present
  (Decision 24, criterion 47).
  Pattern: T010; `WishlistViewModelCommitTests.commitRestoresLookingForThroughTheCSV`.
  Tests (**G15**; `WishlistImportStoreTests`, `WishlistViewModelCommitTests`,
  second context). **T010's four store-level guards, mirrored**: one field
  changed on an entry with every optional field filled leaves every other
  stored field; an empty cost, `abc` for `Added` and `N/A` for the notes leave
  all three and count one; a file with no `Notes` or `Year` column leaves both;
  a matched row with an empty Name updates and keeps the name. Criterion 35 —
  the round trip over entries whose `createdAt` is a mid-afternoon instant
  reports every row unchanged and leaves `createdAt` untouched; each of name,
  category, estimated cost, currency, desire, `Added`, notes, Reverb product,
  year and `Looking For` updated; an unmatched code is kept and the second
  import updates; shared codes are not applied; an absent entry is untouched;
  photos, the sell plan's selection and `sortOrder` survive; an item's code in
  a wishlist file is listed and nothing on either list changes (44); **a row
  whose code belongs to a bought entry is listed "already bought", no entry is
  added, and the bought entry's every field — a changed cost in the row
  included — is what it was** (45); **G22 mirrored (43)** — a file with one
  matching code, one unknown code and one row with no code stages
  `keptCodeAdds == 1` with the warning's singular literal among the lines, and
  a row whose code belongs to a bought entry is **not** counted (it is skipped,
  not added); **G23 mirrored (47)** — an entry carrying a staged row's code
  inserted and saved through a second context after staging: `confirmImport()`
  writes nothing, the confirmation is presented again with `recounted` true and
  `updated == 1`, and a second confirm applies it (mutations: **one optional
  assigned unconditionally in `apply` → the one-field leg red**; `createdAt`
  compared by instant → the round trip red; bought ids left out of `refused` →
  the row is added as a second entry with that code → the 45 leg red; a bought
  entry matched and updated → red; `keptCodeAdds` counting skipped rows → the
  bought-entry leg red; the summaries not compared at confirm → the write
  happens, red).
  Files: `Trove/Import/ImportStore.swift`, `Trove/Export/ExportSchema.swift`
  (`includingPhoto:`), `Trove/ViewModels/WishlistViewModel.swift`,
  `TroveTests/WishlistImportStoreTests.swift`, `TroveTests/WishlistViewModelTests.swift`.
  **Verify:** `scripts/verify.sh` green; mutations recorded; the Done note
  names the wishlist tests carrying 43 and 47.
  **Done (2026-12-21):** T010's final shape over the entries still wanted; the category helpers moved to a file-private `ImportCategory` both stores use. 27 new tests; one shipped test's key path followed the new `Plan.adds` shape. **Criterion 43**: `WishlistImportStoreTests.keptCodeAddsCountsOnlyTheRowsAddedKeepingACode`, `WishlistViewModelCommitTests.theUnknownCodesWarningCountsTheRowsAddedKeepingACode`. **Criterion 47**: `anEntryArrivingUnderAStagedCodeIsAskedAboutAgainNotUpdated`, `anUntouchedStoreIsWrittenAtTheFirstConfirm`, `aRowSkippedForANewReasonIsAskedAboutAgainThoughNoCountMoved`. 45: `aBoughtEntrysRowIsLeftOutAndTheEntryIsUntouched`, `aBoughtEntrysRowIsListedAsAlreadyBought`; 44: `anItemsCodeInAWishlistFileIsLeftOut`; 42: `aCodeTwoWantedEntriesShareTouchesNeither`; 35: `anUntouchedExportReimportsAsUnchanged`, `theTenFieldsChangedInAFileLandOnTheEntry`, `aRowChangingOnlyTheNameLeavesEveryOtherStoredFieldAsItWas`, `emptyUnreadableAndNACellsLeaveTheStoredValues`, `columnsMissingFromTheFileLeaveTheStoredValues`, `aMatchedRowWithNoNameUpdatesTheRestAndKeepsTheName` and the twins of T010's others. `WishlistItem` has no `updatedAt`, so none is stamped. A wanted and a bought entry sharing one code read "already bought" (`refused` first; plan §7). Mutations: the unconditional `notes` first, then every listed one and nine more, all red; two runs overlapped once and left mutations in the source, so the file was rebuilt, the affected runs redone one at a time, and the production diff read by the orchestrator before the commit. Unit 1,994 / 249 green.

- [x] **T012 — The CSV reference, the samples, and their tests.**
  Per plan §10, P13, R2. `docs/csv-reference.md` rewritten as plan §10 lays it
  out, **opening with the hand-kept-sheet loop**, and carrying the rows that
  are left out and why, the missing-column line, and the one-device caveat (a
  backup imported onto a phone still filling from iCloud) **with the
  confirmation's unknown-codes warning explained beside it**: what "a Trove ID
  this iPhone doesn't have yet" means, that it also appears on an ordinary
  restore where you simply go ahead, and that the app cannot tell you when
  iCloud has finished (plan R10). `docs/samples/items-full.csv` and
  `wishlist.csv` rewritten in the layout the app now writes — the starred header row, 20 and 11 columns, BOM,
  CRLF, a fixed invented Trove ID on every row, every other value as it is
  today, at least one note with a line break kept. New
  `docs/samples/items-edited.csv` exactly as plan §10 specifies — **one new row
  carrying an invented code `items-full.csv` does not have among them**, so the
  warning has a sample that counts 1 — to be imported after `items-full.csv`.
  `docs/samples/README.md`: a row for each new file,
  the two rewritten rows, and "import it twice" replaced by what now happens.
  `items-partial.csv`, `items-resaved.csv` and the three `bad-*` files are
  **not** edited.
  Pattern: `020` T013's additions to the same files and to
  `DocsSampleTests.itemsFullImportsCleanly`.
  Tests (**G17**, **G19**; `DocsSampleTests`): `items-full.csv`'s header is
  `ExportSchema.itemHeaderRow` and `wishlist.csv`'s the wishlist row; each
  imported into an empty store adds every row carrying its code **with the
  unknown-codes warning counting every row (12 for `items-full.csv`)**, and
  imported **again** reports every row unchanged **with no warning** (G22's
  sample leg); `items-full.csv` then `items-edited.csv` gives a summary **equal
  to a literal** — its updated, added and unchanged counts, each skip with its
  reason, both unreadable counts, the unused column, the totals row, the
  unused-sale count, the missing `Condition` column, the region's date order
  and `keptCodeAdds == 1` for its one row with an unknown code;
  `items-hand-kept.csv` as the README says **and with no warning — it has no
  codes**; every existing sample claim still green. Criterion 38: the
  existing off-main probe, and one test that plans and applies a generated
  450-row file over a 300-item in-memory collection — 150 rows editing an item,
  150 identical to one, 150 new — **asserting 150 updated, 150 unchanged and
  150 added**, and recording the elapsed time in the Done note without
  asserting on it (mutations: one cell of `items-edited.csv` changed → the
  literal red; a Trove ID blanked in `items-full.csv` → the second-import leg
  and the count of 12 red; the generator's edit dropped → the 150-updated count
  red).
  Files: `docs/csv-reference.md`, `docs/samples/README.md`,
  `docs/samples/items-full.csv`, `docs/samples/wishlist.csv`,
  `docs/samples/items-edited.csv` (new), `TroveTests/DocsSampleTests.swift`,
  `TroveTests/ItemImportStoreTests.swift` (the 300-item test).
  **Verify:** `scripts/verify.sh` green; mutations recorded; the elapsed time
  stated; `cmp` shows the five untouched samples byte-identical to `main`. Then
  `scripts/verify.sh ui` once at the phase end, count recorded.
  **Done (2026-12-21):** the reference rewritten, opening with the hand-kept-sheet loop; `items-full.csv` and `wishlist.csv` script-written with starred headers and invented codes, every other cell as before; `items-edited.csv` new (16 data rows), its whole confirmation printed in the samples README and pinned. New tests: `itemsFullAddsEveryRowWithItsCodeAndASecondImportChangesNothing`, `itemsEditedAfterItemsFullGivesTheConfirmationTheREADMEPrints`, the wishlist and hand-kept twins, `aFourHundredAndFiftyRowFileOverThreeHundredItems` (150 / 150 / 150; matched, applied and saved in **0.0716 s** on the simulator, not asserted). Existing sample tests unedited. `items-edited.csv` cannot show four lines — the collection changed, "…and N more rows", "No problems found." and the missing Desire to Keep line — so "every line" in plan §10 is "almost every". Mutations, all red: one cell of `items-edited.csv`; a code blanked in `items-full.csv`; the generator's edit dropped. `cmp`: the five untouched samples are byte-identical to `main`. For the close-out: the root `README.md`'s Import bullet still says nothing modifies existing items. Unit 1,999 / 249 green.

- [x] **T012a — Phase 3 review: a code on an over-wide row still counts as shared, and the reference's overstatements.**
  *(Added 2026-12-21 — Phase 3 review, B1 and notes 1, 3, 4, 5, 6.)* **B1,
  criterion 29**: a row with more cells than the header is skipped before its
  Trove ID is read, so a copy of it carrying the same code is applied over the
  item. The two sheets carry each over-wide row's number and readable code, read
  at the Trove ID column's position; both stores append them **after**
  `sheet.rows` in `outcomes`' `ids`. The over-wide row keeps its own skip reason;
  the other reads "same Trove ID as row N", with the hint. A row whose code is
  not at that position contributes nothing. (1) The README's printed
  confirmation is pinned: `text("README.md")` contains the summary's lines
  joined. (2) `docs/csv-reference.md`: an unreadable sale cell on an item still
  owned is the exception to "counted and left as it is"; "puts back every value"
  names Settings › Export All and is limited to items whose sold or bought state
  has not changed; one caveat that dates are compared in the phone's current
  time zone. (3) A re-presented confirmation with nothing left to write offers
  no Import.
  Files: `Trove/Import/ImportSchema.swift`, `Trove/Import/ImportStore.swift`,
  `TroveTests/ItemImportStoreTests.swift`, `TroveTests/WishlistImportStoreTests.swift`,
  `TroveTests/DocsSampleTests.swift`, `TroveTests/ItemListViewModelTests.swift`,
  `docs/csv-reference.md`.
  Tests, one per list, on a second context: a stored row, a normal-width row
  with its code and a changed cell, and an over-wide row with the same code →
  `updated == 0`, both listed, the stored row unchanged.
  **Verify:** `scripts/verify.sh` green; mutations: the extra entries not passed
  → red on both lists; a line of the README's block changed → red.
  **Done (2026-12-21):** `ImportSheet.overWideCodes` (in `ImportRows.swift`, beyond the file list; defaulted, as Q10) carries each over-wide row's number and code; both stores pass them after the readable rows. Red before the fix on both lists, five expectations each — the bug was real. New: `aCodeAlsoOnARowWiderThanTheHeaderIsNotAppliedToTheItem` / `…ToTheEntry`, `overWideRowsLeaveTheRowsAroundThemAlone` (both lists), `anOverWideRowWhoseCodeHasMovedSharesNothing`, `aRecountWithNothingLeftToWriteOffersNoImport` (items only). The README's printed confirmation is pinned as one block; the reference's three corrections made. Mutations, all red: the codes not passed (both lists); passed ahead of the rows; taken from any cell; a README line changed; Import offered on every recount. **Remaining limit, pinned**: when a stray comma shifts a row's code out of its column, the copy contributes nothing and the other row is applied. Unit 2,005 / 249 green.

- [x] **T012b — Re-review notes: say plainly when a shifted row's code can't be seen, and the wishlist twin.**
  *(Added 2026-12-21 — Phase 3 re-review, notes 1 and 2.)* The `overWideCodes`
  doc comment says a copied row counts as sharing only while its code is still in
  its own column; `docs/csv-reference.md`'s "leaves them all out" gains one
  clause: if a stray comma has moved the code in one of the rows, Trove can't see
  that they share it, and the other row is imported. The wishlist twin of
  `anOverWideRowWhoseCodeHasMovedSharesNothing`.
  Files: `Trove/Import/ImportRows.swift` (comment only), `docs/csv-reference.md`,
  `TroveTests/WishlistImportStoreTests.swift`.
  **Verify:** `scripts/verify.sh` green; mutation: the wishlist reader taking the
  code from any cell → red.
  **Done (2026-12-21):** the comment, the reference clause and plan §4 / §7 say when a shifted code can't be seen; `WishlistImportStoreTests.anOverWideRowWhoseCodeHasMovedSharesNothing` added. Mutation: the wishlist reader taking the code from any cell → that test alone red. Unit 2,006 / 249 green.

  **Phase 3 closes here — pause for the person** (walkthrough above; the phase
  review first). The report says, as a statement the person can overturn, in
  plain words: the confirmation is still an alert — and asks whether the
  everything-at-once one was readable (R6). It restates, as already decided by
  them and now built: two items sharing one code both show and neither is
  updated by an import (Decision 18); the warning about Trove IDs this iPhone
  doesn't have appears whenever such rows would be added, a restore included
  (Decision 19); and if the collection changes while the confirmation is open,
  nothing is written and it comes back with new numbers (Decision 24) — which
  cannot be tried by hand, since it needs iCloud to deliver something in those
  seconds, so the report says it is tested, and the device pass will force it
  once to see it on screen. It also says plainly, as overturnable, plan §1's
  remaining limits while two items share a code (the page and Copy act on
  whichever copy the app finds first).
  **It asks for the re-saved file.** If the person would rather not record one,
  that is a question about criterion 20 for them to answer, not a task to skip.
  **Phase 3 built and reviewed 2026-12-21; paused here for the person.** T013
  waits for their re-saved file. No record in this file of what they said at the
  Phase 2 pause, criterion 2 (their own `My-Gear.csv`) included: asked again here.
  **The person's walkthrough, 2026-12-21, iPhone 17 simulator (their words,
  with three screenshots of the confirmation):** "Importing My-Gear with nothing
  imported 90 items"; "Importing items-full.csv added 12 items, 10 owned, 2
  sold"; "Importing items-edited from scratch (deleting all items in between)
  imported 10 owned items, 3 sold" (13, as the confirmation said and as the file
  holds); and after `items-full.csv` the everything-at-once confirmation read
  line for line as `docs/samples/README.md` gives it. **Not stated**, so still
  open for criterion 2: the 13 empty serial numbers, `0185654`'s leading zero and
  the Alienware monitor's 500 — to be read in T014.
  **Raised by them**: "I can't tell from the UI what was added/modified, etc.
  Maybe something to think about (adding some icon to indicate items updated)".
  A per-item preview of changes is an explicit non-goal of this spec, so this
  went back to them as a product question, together with alert or sheet, which
  they have not answered. Measured on their screenshot: the alert's body text is
  about 3.3:1 against its background.

## Phase 3b — The review screen · walkthrough: yes — on both lists, importing a file opens a full screen in place of the pop-up: what will be updated with old and new values, what will be added, every skipped row, the notes, and Import and Cancel always in reach

*(Added 2026-12-21, spec Decision 25, criteria 48–53, plan §14. **Signed off
2026-12-21.** Built after T013; T014 and T015 wait until the person has
tried this screen.)*

- [x] **T016 — What an import changes, as old and new values. `review: per-task`.**
  Per plan §14, "What is shown is computed with what is written"; criteria 49,
  50. New `Trove/Import/ImportReview.swift`: `ImportReview` with `Field` and
  `Update`, and `reviewFields(replacing:timeZone:locale:)` on `ItemChanges` and
  `WishlistChanges`, one line per field in column order, formatted by §14's
  table. New `Int.formattedAsExactCurrency(currencyCode:)`. Both stores' `Plan`
  holds `review` in place of `summary`, with `summary` read through it; `plan`
  builds each `Update` from the `changes` it hands to `apply`. Nothing on screen
  changes.
  Pattern: `ItemImportRow.changes(against:category:timeZone:)` and its tests.
  Tests (**G24**, **G25**; new `ImportReviewTests`, locale `en_US` passed): each
  of the nineteen and the ten fields alone, by literal; all of them at once,
  labels equal to the schema's headers less `Trove ID`; nil, `""` and blank old
  values nil; `$500` to `$500.25`; two yen amounts 25 hundredths apart read
  differently; price and currency changed together, each amount in its own
  currency; a two-line note whole. In the two store suites: a renamed item
  listed by its stored name; file order; an unchanged row listed nowhere; **a
  sold item changed in every field, applied, read on a second context and
  planned back → the second review's old values are the first's new ones**, and
  the wishlist twin. In `DocsSampleTests`: `items-edited.csv` after
  `items-full.csv` gives exactly the Summicron's Current Value `$2,900` to
  `$3,050`, the X100V's Notes `Silver` to `Silver, with the thumb grip` and the
  Apollo's Desire to Keep `4 of 5` to `2 of 5`, and adds `Polaroid SX-70` and
  `Boss CE-2W Chorus` (mutations: one field's line removed → red; old and new
  swapped → red; two labels crossed → red; the whole-dollar format used → red;
  the old amount in the new currency → red; the file's name shown for a renamed
  item → red).
  Files: `Trove/Import/ImportReview.swift` (new), `Trove/Import/ImportStore.swift`,
  `Trove/Extensions/Int+Currency.swift`, `TroveTests/ImportReviewTests.swift`
  (new), `TroveTests/ItemImportStoreTests.swift`,
  `TroveTests/WishlistImportStoreTests.swift`, `TroveTests/DocsSampleTests.swift`.
  **Verify:** `scripts/verify.sh` green with every existing test unedited;
  mutations recorded.
  **Done 2026-12-21.** Labels are literals held equal to the schema's headers by
  the tests; amounts format in `en_US` like the app's other currency text, and
  the locale reaches dates only. No existing test body edited (`DocsSampleTests`'
  helper gained a `planItems` step). Seven mutation batches, all red: a line
  removed; labels crossed; two decimals not asked for; old and new swapped; old
  amount in the new currency; a blank old value shown; the file's name for a
  renamed item; updates and added names sorted; fields computed after `apply`;
  whole-dollar format; assignments crossed in `apply`; a schema column without a
  line; an unchanged item listed; dates in the device's zone. A change of
  currency alone shows one line (`GBP` to `EUR`): the reviewer reads criterion 49
  that way, since no amount is written. `scripts/verify.sh`, re-run by the
  orchestrator: 2026 tests in 250 suites passed. Review notes 1 and 2 (two store
  tests) went into T017's dispatch.

- [x] **T017 — The review's words.**
  Per plan §14, "The words"; criteria 50, 51. `ImportNotice` and
  `ImportReviewContent` with its one initialiser, in `ImportReview.swift`;
  `ImportCopy.countLines`, `skippedLines`, `noteLines`, the headings, the button
  words, "Was …" / "Was empty" / "Now …", and `Field.spoken`. `noteLines` is
  lifted out of `confirmationLines`, which now calls it (and adds the
  unknown-codes line after it itself, so the pop-up's text doesn't move) and is
  otherwise left alone until T021. Nothing on screen changes.
  Pattern: `ImportCopy.confirmationLines` and `ImportCopyTests`.
  Tests (**G26**; `ImportReviewContentTests` in `ImportReviewTests.swift`):
  every part by literal, singulars included; forty skipped rows all listed in
  order; the hint only after a shared code; "Updates can't be undone." for
  updates, absent for adds only and for unchanged only; both notices and none;
  the unknown-codes warning last in the counts block and absent from the notes; title and `offersImport` with
  and without something to write; "No problems found." only when nothing else is
  said; the wishlist's nouns; `spoken` with a value and with an empty old one
  (mutations: a cap of five → red; the undo line for adds → red; one line
  dropped from `noteLines` → red here **and** in `ImportCopyTests`;
  `offersImport` always true → red).
  Files: `Trove/Import/ImportReview.swift`, `Trove/Import/ImportService.swift`
  (`ImportCopy`), `TroveTests/ImportReviewTests.swift`.
  **Verify:** `scripts/verify.sh` green, `ImportCopyTests` unedited; mutations
  recorded.
  **Done 2026-12-21.** `ImportCopyTests` unedited: the pop-up's text is what it
  was, and its sentences are repeated in the new functions until T021 deletes
  `confirmationLines`. `ImportReviewContent.id` is its `ImportTarget`; the view
  picks Cancel or Close from `offersImport`. Eleven mutations on the words, all
  red, the task's four among them (the dropped note line red here and in
  `ImportCopyTests`). Two items-store tests left from T016's review added and
  proved red: the review's dates in the import's time zone, and an owned item's
  sale cells not listed. The wishlist store's time zone is unpinned.
  `scripts/verify.sh` (implementer's output): 2044 tests in 251 suites passed.

- [x] **T018 — The screen itself, and its contrast.**
  Per plan §14, "The screen"; criteria 48, 53. New `ImportReviewView`: the bar,
  the pinned notice, one flat `LazyVStack`, stacked Was and Now lines with no
  line limit, header traits, `spoken` as each field's label, the announcement of
  the notice **whenever an import ends with one set, a repeat of the same one
  included** (watching the value alone would stay silent), and every text colour
  through `ink(_:in:)`: no `theme.colors` text role and no bare `.monoLabel()` in
  the view, which the phase review checks. Existing tokens only. No
  list presents it yet; a `#Preview` in each palette shows it with a long note.
  Pattern: `Trove/Views/Items/SaleFormView.swift` for the shell,
  `DesireDial.numeralColor(for:in:)` for the inks.
  Tests (**G27**; `ImportReviewContrastTests` in `ImportReviewTests.swift`): a
  shared `Contrast.ratio` in `TestSupport` that composites alpha over the ground
  **on the encoded `red`/`green`/`blue`, then linearises** (compositing in linear
  light reads light `textBody` as about 3.3:1 instead of about 6.3:1), checked
  against known pairs including 50 % black on white, about 3.98:1; every ink on
  `background` at least 4.5:1 in both palettes. `LightPaletteContrastTests` calls
  the shared helper, **its assertions unedited** (mutations: the heading ink set
  to `textLabel` → red in light; the helper ignoring alpha → its known pair red).
  If an existing assertion goes red once alpha counts, stop and report the
  figure: that is a finding about the palette, not a threshold to move.
  Files: `Trove/Views/Shared/ImportReviewView.swift` (new),
  `TroveTests/ImportReviewTests.swift`, `TroveTests/TestSupport.swift`,
  `TroveTests/DesireDialTests.swift` (the helper only).
  **Verify:** `scripts/verify.sh` green; mutations and the measured ratios
  recorded.
  **Done 2026-12-21.** Measured on `background` (floor 4.5:1), dark / light:
  primary 15.24 / 13.16, body and headings 8.96 / 6.33, Import 6.92 / 5.88. No
  existing assertion went red once alpha counted. Mutations: heading ink on
  `textLabel` → red in light (4.02:1); the helper ignoring alpha → its known pair
  red; light `textBody` at 55 % → `LightPaletteContrastTests` red. **Found by
  looking, not by a test**: in a `LazyVStack`, ids must be unique across every
  `ForEach` in it, or rows silently vanish; the first version drew no updated
  item and no added name (*T020 could not reproduce this; cause unconfirmed*). The screen now draws one row array, and T020 checks a
  row of every section on screen. Seen in a scratch copy only (light top, dark
  end); not seen: the spinner, "Close", narrow phones, the lists presenting it.
  `scripts/verify.sh` (implementer's output): 2046 tests in 252 suites passed.

- [x] **T019 — The switch: the review replaces the pop-up on both lists.**
  Per plan §14, "The view models" and "The screen"; criteria 48, 51, 52.
  `.confirmation(sheet:, review:, notice:)`; `importReview` and
  `importFailureMessage` replace the three alert accessors in both view models;
  `confirmImport()` leaves the screen up, compares `plan.review` whole, replaces
  the review in place on a difference, closes after the save, and shows the
  save-failure notice after a rollback; `cancelImport()` ignored while the import
  runs. Both list views: the full-screen cover with the reset in its setter, and
  the alert for failures only. Comments that describe the alert's dismissal are
  rewritten to what is now true.
  Pattern: the shipped import section of `ItemListViewModel`; both lists change
  together.
  Tests (**G28**, **G29**; both view-model suites, second context for what is
  stored): **an update staged, then the item's old value changed and saved with
  no count moving → nothing written, the new old value on the review,
  `.collectionChanged`; the second confirm writes it**; the same for a changed
  name, and for one of two changed fields already taken; mid-import
  `importReview` is still there and `isImportingFile` true, and nil after the
  save; Cancel mid-import leaves the import to finish; a whole-file failure
  leaves `importReview` nil and a review leaves `importFailureMessage` nil. The
  existing tests §14 names are re-pointed, each keeping its assertion;
  `aDismissalWriteRacingTheConfirmCannotLoseTheCommit` is not edited; the one
  scan in `ImportWiringTests` is re-pointed and none is added (mutations:
  **summaries compared instead of reviews → the old-value leg red**; the
  presentation cleared first → red; `cancelImport()`'s guard dropped → red; the
  re-shown review built from the staged one → red).
  The old-value leg runs **twice per list**: changed through the view model's own
  context, and changed and saved through a second `ModelContext(container)` on an
  item the view model's context already holds (after `load()`), the closest
  stand-in for how iCloud's change arrives. Measured 2026-12-21: `plan`'s plain fetch returns the
  other context's value, so both should pass. **If the second-context leg is red,
  stop and report; it is a finding about criterion 52, not a leg to drop.** `plan`
  keeps its plain `fetch`: `fetch(_:batchSize:)` was measured returning the old
  value. Both list views read the failure alert's title from one place.
  Files: `Trove/Import/ImportService.swift`, `Trove/ViewModels/ItemListViewModel.swift`,
  `Trove/ViewModels/WishlistViewModel.swift`, `Trove/Views/Items/ItemListView.swift`,
  `Trove/Views/Wishlist/WishlistView.swift`, `TroveTests/ItemListViewModelTests.swift`,
  `TroveTests/WishlistViewModelTests.swift`, `TroveTests/ImportWiringTests.swift`;
  comments only in `Trove/Import/ImportStore.swift`,
  `Trove/Import/ImportSchema.swift` and `Trove/ViewModels/SettingsViewModel.swift`
  (which names `importAlertTitle` as its precedent).
  **Verify:** `scripts/verify.sh` green; mutations recorded; the Done note lists
  every existing test edited, old assertion beside new.
  **Done 2026-12-21.** Both lists open the review screen; the alert is for
  failures only. **The second-context old-value leg is green on both lists**: a
  value saved elsewhere (2,900 to 2,995) while the review is open is shown again,
  nothing written, the counts unchanged; the second Import writes 3,050. With
  summaries compared, the rule shipped in T010/T011, it was overwritten at the
  first Import. Eleven mutations, all red. **Existing tests edited**, each
  re-pointed from the alert's accessors to the review's parts with its assertion
  kept (whole arrays where a whole message was compared); one rewritten to §14's
  new rule: `aZeroImportableConfirmationClearsWithoutWrites` (confirm clears the
  presentation, store empty) → `aZeroImportableReviewStaysUntilClosedAndWritesNothing`
  (confirm returns nil and the review stays; cancel clears it; store empty). The
  one scan in `ImportWiringTests` is re-pointed, none added, and
  `aDismissalWriteRacingTheConfirmCannotLoseTheCommit` is unedited. Unread by any
  test: that each list passes `ImportCopy.failureTitle`; the save-failure notice,
  which has never run. `scripts/verify.sh` (implementer's output): 2056 tests in
  252 suites passed.

- [x] **T020 — The screen on both lists, in a UI test.**
  Per plan §14, "Reaching the screen in a UI test"; criterion 48. `-seedImport`
  with `UITestSeed.shouldSeedImport(mode:arguments:)` and
  `importFiles(into:now:)`; an environment value, empty by default, that only
  `TroveApp`'s gated branch fills; the two Import rows use its file if there is
  one and raise the picker if not. Each file: one row updating the seeded row's
  value (its estimated cost on the wishlist) and notes, one new row **with a
  Trove ID of its own**, so a repeat import finds nothing to do, and forty
  nameless rows with no Trove ID, written through
  `ExportSchema`'s own rows and `CSVWriter`.
  Pattern: `-seedSharedID` in `UITestSeed`, `TroveApp` and `UITestSeedTests`; the
  `storageFallbackReason` environment entry.
  Tests (**G30**): `UITestSeedTests` — refused by both on-disk modes with every
  argument set, not triggered by `-uiTesting` or another seed's argument, and
  triggers none of them; one wiring scan that `TroveApp` calls `importFiles(` once,
  inside its own guard (the pattern is `theAppCallsTheSoldSeedOnceUnderItsOwnGuard`); the two files plan to one update, one add and forty
  skips. `testTheImportReviewShowsWhatWillChangeAndWritesOnlyOnImport`, on Items
  then the Wishlist: the updated name with its spoken old and new value, **the
  added name, a skipped row and a note, each on screen, not only their headings**
  (T018's vanishing rows; mutation: rows dropped with their headings kept → red); Import
  and Cancel hittable at once and again after scrolling to the last skipped row;
  Cancel closes it with no new row on the list; reopened, Import closes it and
  the new row is there; a third time there is Close and no Import (mutations:
  the Import closure emptied → red; the buttons moved into the scrolled content
  → red; the seed ungated → red).
  Files: `Trove/App/UITestSeed.swift`, `Trove/App/TroveApp.swift`,
  `Trove/Views/Shared/StorageEnvironment.swift`,
  `Trove/Views/Items/ItemListView.swift`, `Trove/Views/Wishlist/WishlistView.swift`,
  `TroveTests/UITestSeedTests.swift`, `TroveUITests/TroveUITests.swift`.
  **Verify:** `scripts/verify.sh` green with `ExportWiringTests` unedited;
  `scripts/verify.sh ui` green, count recorded; mutations recorded.
  **Done 2026-12-21.** `testTheImportReviewShowsWhatWillChangeAndWritesOnlyOnImport`
  passes on both lists (dark, iPhone 18 Pro). Each seeded file carries an unknown
  last column so that a note shows. Rows are checked with `isHittable`, since the
  list behind the cover stays in the accessibility tree. Mutations red: each
  list's Import closure emptied; the buttons in the scrolled content; skips
  capped at five; the update's name dropped; rows dropped with headings kept; the
  gate removed; the `TroveApp` call outside its guard, and its guard loosened;
  each file's Trove ID dropped. **One stayed green: one `ForEach` per section.**
  Three versions of it drew every row here, so T018's vanishing rows did not
  reproduce on the presented screen and their cause is unconfirmed; the test does
  go red when rows are really missing. `ExportWiringTests` unedited.
  `scripts/verify.sh` (implementer's output): 2059 tests in 252 suites passed;
  the UI test alone, 1 test, 0 failures. The full UI suite runs at the phase's
  last code commit.

- [x] **T021 — The docs say what the screen says, and the pop-up's words go.**
  Per plan §14, "Tests that quote the pop-up"; criterion 39.
  `docs/samples/README.md`: `items-edited.csv`'s printed confirmation becomes its
  printed review — counts, then each part under its heading, fields as `spoken` —
  and the wording around it and in the table follows. `docs/csv-reference.md`:
  "Check the confirmation" says the screen lists what will change with old and
  new values; "lists the first five … how many more" becomes every row; the
  paragraph on items arriving while it is open covers any difference in what is
  shown, an old value included. `confirmationLines` and `maxListedSkips` deleted.
  Pattern: `DocsSampleTests.itemsEditedAfterItemsFullGivesTheConfirmationTheREADMEPrints`.
  Tests (**G31**): one `reviewText(_:)` in `TestSupport` lays a content out as
  the README prints it, and the README must hold it as one block. `ImportCopyTests`,
  `DocsSampleTests` and the store suites' `confirmationLines` calls move to
  `ImportReviewContent`, **every pinned sentence still pinned by literal**; the
  two cap tests become "every row is listed" (mutation: one line of the README's
  block changed → red).
  Files: `docs/samples/README.md`, `docs/csv-reference.md`,
  `Trove/Import/ImportService.swift`, `TroveTests/TestSupport.swift`,
  `TroveTests/ImportServiceTests.swift`, `TroveTests/DocsSampleTests.swift`,
  `TroveTests/ItemImportStoreTests.swift`, `TroveTests/WishlistImportStoreTests.swift`.
  **Verify:** `scripts/verify.sh` green; `grep -rn "confirmationLines\|maxListedSkips"
  Trove TroveTests` finds nothing; no `.csv` changed; the Done note lists each
  sentence that moved test.
  **Done 2026-12-21.** The README prints `items-edited.csv`'s review as one block,
  compared whole. Moved: every sentence `confirmationLines` pinned is pinned by
  literal through `ImportReviewContent`; "Skipping N rows:" became "N rows will be
  skipped."; "…and N more" is gone and the two cap tests pin the whole list (5, 6
  and 90 rows); the undo line and the unknown-codes warning now close the counts.
  Mutations red: one README line changed; the cap put back; the shared-code hint
  blanked. The `grep` finds nothing; no `.csv` changed. `TestSupport` also gained
  a summary-only initialiser. `ImportReviewView`'s comment on vanishing rows now
  says what is known. `scripts/verify.sh` (implementer's output): 2059 tests in
  252 suites passed.

- [x] **T021a — The phase review's notes.**
  `ImportReviewView` takes `liveNotice` for the VoiceOver announcement, so a
  successful import can't announce the notice of the one before it; what is drawn
  is unchanged. `docs/csv-reference.md` step 2 says cells are counted, not listed.
  Four stale "confirmation" comments reworded.
  **Done 2026-12-21.** New `theReviewIsSettledWhenTheImportFlagFalls` on both
  lists, red when the flag falls before the review is cleared. Untested: that
  VoiceOver speaks, and that each list passes the live notice; the wrong
  announcement was reasoned, never reproduced. Same stale wording left in
  `ExportSchema.swift:427` and `:430`, for the sweep. `scripts/verify.sh`
  (implementer's output): 2061 tests in 252 suites passed; the review UI test, 1
  test, 0 failures.

- [x] **T021b — Rules between items and between sections.**
  *(Added 2026-12-22 from the person's Phase 3b words, below.)* Per plan §14
  "Rules", criterion 54, G32. `ImportReviewView`'s `rows` becomes a static pure
  function of `ImportReviewContent` returning an `Equatable` row enum, with two
  new cases for the two rules; the view draws them full width inside the gutter,
  `accessibilityHidden`. Spacing stays on existing metrics, and each rule sits
  evenly between what it separates.
  Files: `Trove/Views/Shared/ImportReviewView.swift`,
  `TroveTests/ImportReviewTests.swift`.
  **Verify:** G32's mutations red; `scripts/verify.sh` green.
  **Done 2026-12-22.** `ImportReviewView.rows(for:)` is static and pure, `Row` is `Equatable` with `.itemRule` and `.sectionRule`; 13 pt (`rowPadding`) either side of an item rule, 24 pt (`sectionGap`) either side of a section rule, `updateRow`'s and the heading's own padding gone so both sit evenly. New `ImportReviewRowsTests`, 4 tests. Mutations, each red: item rule after every entry → 3 tests; section rule dropped → 2; a rule before the first row → 1. `theCountsAloneHaveNoRules` was reddened by none of them. Rendered once in each palette by the implementer: even, and both visible. The closing hint under Skipped counts as an entry, so it has a rule above it; no test pins colour, thickness or VoiceOver hiding. `scripts/verify.sh` (implementer's output): 2065 tests in 253 suites passed.

- [x] **T021c — No item rule above the shared-code hint.**
  *(Added 2026-12-22: both T021b's implementer and T022's look saw it.)* The
  hint closing Skipped ("Clear the Trove ID on the row that's a new item.") is
  advice about the rows above it, not a row; with a rule over it, it reads as a
  third skipped row. `ImportReviewContent` keeps it apart from the rows and
  `rows(for:)` puts it straight after the last one, no rule between. Words and
  order unchanged. Criteria 50 and 54.
  Files: `Trove/Import/ImportReview.swift`, `Trove/Import/ImportService.swift`
  (`skippedLines`), `Trove/Views/Shared/ImportReviewView.swift`,
  `TroveTests/ImportReviewTests.swift`, and any test reading `skipped`.
  **Verify:** a sequence test with the hint, red when a rule precedes it;
  `scripts/verify.sh` green.
  **Done 2026-12-22.** `ImportCopy.skippedHint(summary:)` and `ImportReviewContent.skippedHint` hold the hint, same words and condition; `rows(for:)` appends it after the last skipped row with no rule. New sequence test `theSharedCodeHintClosesSkippedWithNoRuleAboveIt`; the hint test in `ImportReviewContentTests` rewritten to the split and renamed; a test-only `skippedLines` in `TestSupport` keeps the other suites reading rows and hint together; `docs/samples/README.md` untouched and still matching. Mutations: a rule before the hint → red; the hint dropped → red; rules among the count lines → `theCountsAloneHaveNoRules` red, the one T021b left unproven. `scripts/verify.sh` (implementer's output): 2066 tests in 253 suites passed.

- [x] **T022 — A look at the finished screen. [a `general-purpose` agent with simulator tools]**
  Per plan §14; criteria 48, 49, 53. One dispatch, a temporary iPhone 17 simulator of
  its own (the person is using theirs), starting
  from an empty collection, **through the system file picker** — the one step
  T020 can't take. In dark, then again in light:
  Items: `docs/samples/items-full.csv`, Import, then `docs/samples/items-edited.csv`.
  Wishlist: `docs/samples/wishlist.csv`, Import, then a scratch copy (kept out of
  the repo) with one cost changed, the Ortofon's empty note filled in and one row
  added; and `items-full.csv` there, for the wrong-list alert.
  Report pass or fail, with a screenshot of each review: the screen appears once
  the picker closes, every time; the three updates and two additions as T016
  lists them; the Ortofon's note reads "Was empty"; nothing cut short; text
  readable in both appearances, the bar's buttons included; Import and Cancel in
  reach at the top and the end; Cancel changes nothing; the wrong-list file shows
  an alert and no screen. The agent fixes nothing: a failure is a diagnosis
  bundle and a sub-lettered task. If it can't drive the picker it returns "could
  not perform", and the person's walkthrough is where this is first seen, said so
  in the pause report.
  **Verify:** the pass/fail list and screenshot verdicts in the Done note. Then
  the orchestrator, once the simulator is free, runs `scripts/verify.sh ui` at
  the phase's final commit and records the count.
  **Done 2026-12-22**, on a build at T021b's commit, temporary iPhone 17 simulator, through the system file picker, after the person's own try-out. Dark and light, both lists: every check passed. The screen came up each time the picker closed; the three updates, two additions, two skipped rows and seven notes as T016 lists them; the Ortofon "Was empty"; nothing cut short; Cancel and Import reachable at the top and the end; the wrong-list file gave the alert and no screen. Cancel changed nothing (for the dark Wishlist pass the list was not seen again before the second import). Item rule 1 pt, section rule 2 pt, both visible in both palettes, fainter in light (about 1.3:1 against 1.6:1). Finding: the shared-code hint read as a third skipped row → T021c. Not confirmed: an accessibility lookup over a scrolled-under row returned the row and not Cancel; touches worked; VoiceOver untested. UI run: see T014's two.

  **Phase 3b closes here — pause for the person**, the phase review first. The
  report says what to try (`items-full.csv`, then `items-edited.csv`, on Items;
  the wishlist sample; their own file) and states as overturnable: a failed save
  is now said on this screen instead of in an alert; the screen follows the app's
  fixed text sizes; a Reverb match shows as its number, and changing it also clears that item's
  fetched market figures, which the screen doesn't say; and the "Trove ID this
  iPhone doesn't have yet" warning sits at the top beside the counts — Claude's
  call, not theirs, so it is on the list of things to look at. T014 and T015
  follow their answer.

  **The person's words, 2026-12-22**, after trying it on the iPhone 17
  simulator: "Ok tried the 3 steps in the simulator and it is as you said, and it
  is easy to read in both light and dark modes. I might add a slight horizontal
  rule between items and bolder one between sections to more easily differentiate
  logical sections. But otherwise works well and easy to read." The rules are
  T021b. They raised nothing about the choices listed as overturnable.

## Phase 4 — Verification and close-out · walkthrough: none — a recorded file pinned by a test, the device pass and the documents; nothing new is built. The two-device steps wait in `specs/SYNC-CHECKS.md`

- [x] **T013 — The spreadsheet re-save, pinned. [needs the person's file from the Phase 3 pause]**
  Per plan Q1, G18, criterion 20. The orchestrator commits the file the person
  handed back as `docs/samples/items-full-resaved-sheets.csv`, **byte for byte
  as received** — it is a recording, and an edited recording is a guess. The
  implementer then reads it and writes down what Google Sheets actually changed
  (line endings, the BOM, quoting, trailing columns, number and date formats,
  leading zeros, **the line breaks inside the multi-line note**) in a new
  `docs/samples/README.md` row, and pins it. **The recording is Google Sheets
  only. That a Trove ID survives Excel or Numbers is untested**, and the README
  row, the reference doc's caveat and the close-out's record for criterion 20
  each say so in those words.
  Pattern: `DocsSampleTests`' `items-resaved.csv` test.
  Tests (**G18**, `DocsSampleTests`): every Trove ID cell in the recorded file
  parses, and row for row equals `items-full.csv`'s; imported over a store built
  from `items-full.csv`, the summary is a literal that matches the README's
  account — unchanged for every row Sheets left alone, updated for exactly the
  rows it altered, with the altered field named (mutation: one code in a
  scratch copy of the recording altered by a character → red; restore).
  **If a code does not survive, or the file does not import: stop.** That is
  Q1 failing on a fact about Google Sheets, and it goes to a decision review
  with the recorded bytes — it is not patched in the test.
  Files: `docs/samples/items-full-resaved-sheets.csv` (new, the recording),
  `docs/samples/README.md`, `TroveTests/DocsSampleTests.swift`.
  **Verify:** `scripts/verify.sh` green; the Done note lists what Sheets
  changed; `git log` shows the recording committed unmodified before the test.
  **Done 2026-12-21.** The person's file committed unmodified first (`ba1a014`,
  sha1 `216df08f…`). Google Sheets, default import options with text conversion
  on, changed three things: the BOM is gone; the last row has no line ending;
  whole-number prices lost their `.00` (23 cells: 9 Purchase Price, 12 Current
  Value, 2 Sale Price). Trove IDs, dates, quoting, the 20 columns, CRLF and the
  bare LF inside the Stratocaster's note are unchanged. Imported over
  `items-full.csv`: "12 rows are unchanged." and nothing else. **Google Sheets
  only; Excel and Numbers untested.** Not shown by the recording either: a
  serial number starting with a zero, a price with one trailing zero. Three
  tests in `DocsSampleTests`; mutations on scratch copies: one code character →
  all three red; one price → the byte and summary tests red. Footprint one file
  wider: the caveat went into `docs/csv-reference.md`, which had none.
  `scripts/verify.sh` (implementer's output): 2009 tests in 249 suites passed.

- [x] **T014 — Device pass. [general-purpose agents with simulator tools, one per section]**
  *(Amended 2026-12-21 for the review screen, plan §14: sections (b), (c) and
  (e). Runs after the person has tried Phase 3b.)*
  Per plan §11 and §14, criteria 2, 17, 36, 38, 47, 48, 52. Dispatched as **five separate
  `general-purpose` sections, each given only its own section below** (never
  the whole task line), each returning a short **pass/fail list**. **Any
  failure goes to the `sdd-implementer` as a diagnosis bundle** (the finding,
  the criterion, the plan section, the files) and is logged as a sub-lettered
  task; no section fixes anything itself. Files reach the simulator's Files app
  by being placed in its local file-provider storage; **a section that cannot
  drive the system file picker returns "could not perform" for the checks that
  need it**, and those fall to the person and are named in the close-out — they
  are never reported as passed.
  **(a) The code on a store the shipped build wrote** (persistent store, no
  launch arguments). **`main` is built in a separate git worktree** (`git
  worktree add`), never by switching this checkout, and the section's report
  says which commit it built. Install it, add two items and a wanted entry,
  mark one item sold; install this branch over it; export owned-and-sold as CSV
  and the wishlist as CSV and read the staged files from the app's container —
  every row has a well-formed code and all are different; terminate, relaunch,
  export again — each row has the code it had before (criterion 17). **What
  this can and cannot show**: there is no schema change in this spec, so it is
  not a migration check; it shows that rows the shipped build wrote export a
  code under this one and that the code is read from disk unchanged. It shows
  nothing about a second device (criterion 40).
  **(b) The review screen on the narrowest phone, and the person's own file** —
  iPhone SE (3rd generation), light and dark: import
  `docs/samples/items-full.csv`, then `docs/samples/items-edited.csv`. The title
  and both buttons whole; nothing truncated; Import and Cancel in reach at the
  top and the end; and the failure alert for `docs/samples/bad-headers.csv`.
  Layout and legibility only — what it says is `ImportReviewContentTests`', and
  the pinned phone was T022's.
  Then **criterion 2's three open readings**, on the pinned phone, into an empty
  collection: import the person's `My-Gear.csv`, handed to the section by path
  and **never copied into the repo or quoted in the report**. 90 items added;
  the 13 items whose serial number is `N/A` in the file show none; the serial
  `0185654` keeps its leading zero; the Alienware monitor's value is 500. Read
  them from the item pages, or from an export of the collection.
  **(c) 300 rows** — generate a 300-row items file with a script, import it;
  export the collection, edit one cell in every other row, append 150 rows with
  no Trove ID, import that: the busy badge draws and the list answers a scroll
  while the file is read; the review reads 150 updated, 150 added, 150
  unchanged, opens without a stall and scrolls smoothly to its last row
  (plan §14's laziness claim, which no test measures); after Import it closes by
  itself with the counts applied (criterion 38).
  **(d) Relaunch** — terminate and relaunch: what (b) and (c) wrote is still
  there.
  **(e) The screen changing in place (criteria 47 and 52, on screen)** *(re-review
  N2, 2026-10-09; amended 2026-12-21)* — in the separate worktree, at this
  branch's head, with an **uncommitted** edit in `confirmImport()` that, on the
  first confirm only, adds $100 to one matched item's current value **through a
  second `ModelContext(modelContext.container)`** and saves it before the second
  plan. Import `docs/samples/items-full.csv`, then
  `docs/samples/items-edited.csv`; **scroll to the end** and tap Import, with the
  Summicron as the changed item. The screen stays up; "Your collection changed
  while this was open. Check the numbers again." is in view without scrolling;
  the Summicron's old value now reads `$3,000`; nothing is written. Import again
  writes the changes and closes. Repeat, and Cancel after the notice writes
  nothing of the file's. Once on Items, once on the Wishlist with one matched
  entry's estimated cost. The report shows the worktree's `git status` before and
  after; nothing is committed. If the screen closes, or keeps the old figures,
  that is a failure: diagnosis bundle, sub-lettered task. If the section cannot
  drive the file picker, it returns "could not perform".
  The sections run **one after another** on the simulator, never
  together, and the orchestrator passes (a)–(c)'s returned lists into (d)'s
  bundle. **Then the orchestrator — not a section — runs `scripts/verify.sh
  all` twice back to back**, after (e) has returned and released the simulator.
  Not in this pass, because they are deterministic and automated: the screens
  with two items sharing a code (T001b's UI test).
  **[person]** the two new `SYNC-CHECKS.md` steps if two devices are to hand —
  otherwise they wait in that file (criterion 40).
  **Verify:** each section's pass/fail list recorded in the Done note — the
  commit built for (a), the codes before and after, the screenshots' verdicts,
  the 300-row counts — every failure a sub-lettered task, every "could not
  perform" named, and the orchestrator's two `scripts/verify.sh all` runs
  green, both count lines recorded.
  **Done 2026-12-22**, except the two `verify.sh all` runs, recorded below. Every section passed, on temporary simulators of this session's own, all through the system file picker.
  (a) `main` built at `028747f` in a separate worktree: two items (one sold) and a wanted entry; the branch installed over it. All three records exported with a well-formed Trove ID, all different, equal to the `id` `main` had stored; after a relaunch the exports were byte-identical.
  (b) iPhone SE (3rd generation), dark and light, at T021c: title and buttons whole, nothing cut short, Import and Cancel in reach at the top and the end, both rules drawn and told apart, the hint under Row 10 with no rule, the `bad-headers.csv` alert whole. **Criterion 2's readings**, from an export of the person's file compared by script: 90 items added, row 108 left out as a totals row, nothing skipped; the 13 `N/A` serials empty; `0185654` keeps its zero; the Alienware monitor at 500; every other column equal, but for the case of the condition word.
  (c) 300 rows added, then 150 updated, 150 added, 150 unchanged: about 1.25 s from the picker closing to the review settled, no blank or late rows in about 30 sampled frames of a fast scroll to the last row, the screen closed by itself, 450 items and the exact expected total. The badge drew for about 0.05 s. **Could not perform**: a scroll while the file is read, which was over too soon.
  (d) Folded into (c): terminated and relaunched, 450 items with the same values.
  (e) In a worktree at `db03096` (T021b; T021c touched only the hint), with an uncommitted edit adding $100 through a second context on the first confirm. Items: tapped from the end of the scroll, the screen stayed up with the notice in view, the Summicron read "Was $3,000", the database held only the outside change; Import again applied and closed; Cancel after the notice wrote nothing of the file's. Wishlist: the same with the GFX 50R, Import only. Worktree `git status` before and after: the two view models, nothing else; removed.
  **Two `scripts/verify.sh all` runs back to back, unsplit, at `66df3aa`'s source**
  (documents alone were committed while they ran): each 2066 tests in 253 suites
  and 44 UI tests, 0 failures. The two UI tests that failed in Phase 3b's split
  run passed in both, with the machine's load low.

- [x] **T015 — Close-out.**
  Dispatched to the implementer the model policy's close-out row names, on a
  **close-out bundle** the orchestrator assembles with shell: each acceptance
  criterion with the test names or Done notes that satisfied it, the
  walkthrough list below and what the person said at each pause, the tier log,
  the spec's summary and its decided lines, the `ROADMAP.md` entries this spec
  touches, `020`'s `DECISIONS.md` section as the shape to copy, plan §11's two
  drafted `SYNC-CHECKS.md` steps, and the exact lines to be pointed at (below),
  cut with `sed`. **The dispatch forbids full reads of `spec.md`, `plan.md` and
  `tasks.md`.** The close-out: ticks criteria 1–39 and 41–53 in
  `spec.md` with per-criterion citations — **2 from the person's words of
  2026-12-21 (90 items) and T014(b)'s three readings, unticked if those were
  not read; 36 as amended by 50, and 47 as widened by 52; 48–51 and 53 on
  T016–T022 and the person's words at the Phase 3b pause; 20 only on T013's Done note, with "Google Sheets only — Excel
  and Numbers untested" in its record; 40 an honest partial and unticked** until
  the two-device pass; **43 on T010's and T011's Done notes; 47 and 52 are ticked only if T014(e) passed —
  otherwise they are honest partials and unticked, like 40** — and says plainly what is untested (plan §9's and §14's lists; anything T014 returned as
  "could not perform"); appends a "Superseded in part by `021`" pointer
  **beside**, never in place of, `specs/011-data-export/plan.md:113`
  (byte-for-byte header), `:132` (no `id` column) and `:150` (boundaries);
  `specs/012-data-import/spec.md:45` (never modifies), `:60` (exact columns)
  and `:94` (rigid template), and its money and date rules under "Parsing
  tolerance"; `specs/012-data-import/plan.md`'s "Row pipeline" and "Money and
  date parsing" sections; `specs/002-live-market-value/plan.md` where it
  introduces the boundary widths (its §7 and Amendment A) and
  `specs/006-mark-as-sold/plan.md` where it grows them (its §7);
  `specs/020-purchase-provenance/plan.md`'s Q7; and
  `specs/011-data-export/spec.md` wherever it states the header match or the
  reason for append-only (the bundle carries a `grep` of it — none was found at
  planning, so "none" is an acceptable answer if the grep says so); adds steps
  3.13 and 3.14 to `specs/SYNC-CHECKS.md` (Part 3 and "Steps per spec");
  updates `README.md`'s import and export bullets; drafts the `ROADMAP.md`
  entry and status row and the `DECISIONS.md` section (the Trove ID is `id`,
  and why; two rows with one code — the trap fixed, the limits left, R2; dates
  compared by day; resolve at stage and again at confirm, and re-confirm on a
  difference, R9 and Decision 24; the boundaries retired; the pop-up replaced by
  the review screen, Decision 25 and plan §14, what is shown being what is
  compared; R10 — why the unknown-codes warning reads the
  import and not `SyncMonitor`) into a file on the branch, to be
  applied to `main` after the merge; and runs `scripts/verify.sh all`.
  `plan.md` gains **As built** from the same bundle. Only then the pre-merge
  `skeptical-reviewer` sweep over `git diff main...HEAD` (bundle cut after
  `git add -A`), and the PR marked ready.
  Files: `specs/021-import-expansion/spec.md`, `specs/021-import-expansion/plan.md`,
  `specs/011-data-export/plan.md`, `specs/011-data-export/spec.md` (only if the
  grep finds a sentence), `specs/012-data-import/spec.md`,
  `specs/012-data-import/plan.md`, `specs/002-live-market-value/plan.md`,
  `specs/006-mark-as-sold/plan.md`, `specs/020-purchase-provenance/plan.md`
  (pointers), `specs/SYNC-CHECKS.md`, `README.md`, the drafted
  `ROADMAP.md`/`DECISIONS.md` text file.
  **Verify:** `grep -c "Superseded in part by \`021\`"` returns at least 3 for
  `specs/011-data-export/plan.md`, at least 4 for `specs/012-data-import/spec.md`,
  at least 2 for `specs/012-data-import/plan.md`, and at least 1 each for
  `specs/002-live-market-value/plan.md`, `specs/006-mark-as-sold/plan.md` and
  `specs/020-purchase-provenance/plan.md`, and in each of those files the diff
  against `main` adds text only — every shipped sentence still reads as it
  did; `scripts/verify.sh all` green with both count lines recorded here; the
  sweep signed off or its findings resolved.
  **Done 2026-12-22**, except marking the PR ready, which waits for the
  person's yes to the merge. Fifty-three of fifty-four criteria ticked with
  records; 40 open until two devices are to hand. Pointer counts: 3, 8, 4, 2, 1
  and 1, additions only. Sweep signed off. **`scripts/verify.sh all` at
  `bfe4820`: 2066 tests in 253 suites, 44 UI tests, 0 failures.**

- [x] **T015a — "too large to be a Items export", and two comments.**
  *(Added 2026-12-22 from the close-out's reading.)* The article follows the
  list, as T007a made the wrong-list sentence do; `ExportSchema`'s two comments
  name the import review, not the confirmation.
  Files: `Trove/Import/ImportService.swift`, `Trove/Export/ExportSchema.swift`,
  `TroveTests/ImportServiceTests.swift`.
  **Verify:** the Items sentence red with the old article; `scripts/verify.sh`
  green, then `all` at the final commit.
  **Done 2026-12-22.** `ImportTarget.nounWithArticle`, read by both sentences; two literals in `theThreeFailureSentences`. With the old article the Items one alone went red. `scripts/verify.sh` (implementer's output): 2066 tests in 253 suites passed.

---

## Walkthrough list (for the close-out)

| Phase | Paused? | What to try |
|---|---|---|
| Phase 1 | no — `walkthrough: none` | nothing observable; tests over the existing identifier, a crash removed from a state no phone is in yet, and pure functions nothing calls yet |
| Phase 2 | yes | the person's own sheet imports as it is (criterion 2); columns in any order, an extra column named, a missing optional column said once, a missing required column refused; older exports still import; both lists |
| Phase 3 | yes | the starred header and the Trove ID in every export and template; export → edit in Google Sheets → import updates, adds and leaves unchanged; an empty cell changes nothing; sold status stays in the app; other-list and already-bought rows left out; the warning that 12 rows have a Trove ID this iPhone doesn't have yet on `items-full.csv`'s first import, and none on its second; the everything-at-once confirmation as an alert; the reference doc; **the person records the re-saved file** |
| Phase 3b | yes | importing `items-full.csv`, then `items-edited.csv`, opens a full screen: three items with old and new values, two additions, two skipped rows, the notes; Import and Cancel always in reach, Cancel changes nothing; the same on the Wishlist; a file that can't be read still gives an alert; where the unknown Trove ID warning should sit |
| Phase 4 | no — `walkthrough: none` | the recorded file's test, the device pass, the documents; the two-device steps wait in `SYNC-CHECKS.md` |

## Handoff note

Involvement level: **product owner** (`CLAUDE.md`). Model policy: as
`CLAUDE.md`'s role table resolves it — no dispatch carries a model override, the
session runs at the session tier at medium effort; the plan-and-tasks draft ran
at the implementation tier under the trial continuing from `018`. Foundational
phase: **Phase 1**; `review: per-task`: **T004**, **T009** and **T010**. Pause
cadence: after each phase marked `walkthrough: yes` (Phases 2 and 3) once its
review is signed off; Phases 1 and 4 run on after their review, their reasons
added to the walkthrough list. Pause also whenever something unexpected bears on
spec adherence — and **T001 and T013 each name a stop of their own**: a failed
claim about the identifier, and a code that does not survive the spreadsheet.
No product question is open: criteria 43 and 47 are owned by T006 (the words),
T010 and T011.

*(Amended 2026-12-21.)* **Phase 3b** (T016–T022, plan §14) runs next, once its
plan is signed off, with **T016** marked `review: per-task`; pause after it. T014
and T015 follow the person's words there. The unknown-codes
warning's place at the top of the screen is Claude's call, put to them then.

> Read `CLAUDE.md` and `specs/021-import-expansion/{spec,plan,tasks}.md`.
> Confirm the branch is `021-import-expansion` and run `scripts/verify.sh`.
> Begin at the first unchecked task. Involvement is product owner. Dispatch each
> task to the implementer the role table names, on a task bundle; verify with
> `scripts/verify.sh`, then commit. One review and at most one re-review per
> invocation. The `skeptical-reviewer` reviews after each phase with a phase
> bundle, and T004, T009 and T010 get their own reviews as well. Pause for me
> after Phases 2 and 3; run straight on after Phases 1 and 4's reviews. At the
> Phase 3 pause, ask me for the re-saved sample file — T013 cannot start without
> it.

Every pause report is plain language, in this order: why this pause; what can
now be tried; where execution deviated from the spec and why; what needs a
decision (product questions only). A phase pause never ends with a continuation
prompt. What the person reports from a walkthrough is a finding against a
criterion — restated, diagnosed by the implementer, and logged as a sub-lettered
task under the task it corrects.

## Tier log

`CLAUDE.md`'s model policy: every role at the tier its role-table row names, no
override; the session at the session tier, medium effort. Each row's Tier is
the resolved model name. Token usage from each subagent return is filled in as
the spec runs, with escape-hatch misses recorded here too.

| Task / invocation | Tier | Tokens | Outcome / miss reason |
|---|---|---|---|
| Plan and tasks draft (`sdd-planner`) | `opus` | 335,316 (64 tool uses, 20.9 min) | Plan-and-tasks draft at the implementation tier, no override (trial continuing from `018`). 15 tasks, 4 phases, 19 guards |
| Sign-off (`skeptical-reviewer`) | `opus` | 196,844 (43 tool uses, 9.1 min) | Sign off after fixes: 3 blocking (B1 two items sharing an `id` trap `MarketSummary.summaries`; B2 the store-level update writer under-guarded; B3 the criterion-1 fixture header specified nowhere), 16 second-look notes, 7 product questions |
| Sign-off fixes (`sdd-planner`, resumed) | `opus` | 439,317 as returned (26 tool uses, 10.8 min) | All three blocking and the second-look notes applied; the person's answers transcribed by the orchestrator into `spec.md` (Decisions 17–23). **Stopped on a product question**: Decision 19 as first worded cannot be built — `SyncMonitor` reads caught-up after the first import pass |
| Sign-off fixes, second pass (`sdd-planner`, resumed) | `opus` | 65,322 as returned (68 tool uses, 5.8 min) | Decision 19 reworded by the person (warn on kept-code adds; R10, G22) and Decision 24 (re-confirm; R9, G23) applied. 17 tasks, 4 phases, 23 guards |
| Sign-off re-review (`skeptical-reviewer`) | `opus` | 167,777 (19 tool uses, 6.2 min) | B1–B3 fixed; criteria 41–47 all owned. **2 new blocking, both from the fix round**: N1 delete removed "the first" twin, not the one acted on (contradicts spec, Sync); N2 criterion 47's on-screen half declared untriggerable and then ticked. Review-loop cap reached |
| N1 and N2 (orchestrator, direct) | session | — | Fixed by the orchestrator in `plan.md` and `tasks.md` per the cap, with the reviewer's literal edits: delete resolves the row acted on (T001a, T001b, G20, plan §1); T014 gains section (e) forcing the re-present path once on the device, and 47 is ticked only if it passes (plan §9, §11, T015). Not re-reviewed — for T001a's phase review and the sweep |
| T001 (`sdd-implementer`) | `opus` | 86,026 (32 tool uses, 33.8 min) | Done first pass; all G1 legs held; two extra mutations added |
| T001a (`sdd-implementer`) | `opus` | 86,739 (26 tool uses, 42.0 min) | Done first pass; one existing scan re-pointed to the new signature; one non-trapping limit found (Sell Plan toggle moves both twins) |
| T001b (`sdd-implementer`) | `opus` | 124,722 (48 tool uses, 66.5 min) | Done; routine `ForEach` fix needed at three sites; Plans rows question returned for a decision review |
| Decision review after T001b (`skeptical-reviewer`) | `opus` | ~39,951 (3 tool uses, 1.2 min) | Plans rows: fix drawing **and** the entry lookup (else a wrong-target delete/purchase) — plan change, T001c; sold-row sites: routine fix with a UI leg each; no product question |
| T001c (`sdd-implementer`) | `opus` | 122,667 (54 tool uses, 88.1 min) | Done first pass; two sold pairs instead of one (fetch order between twins unstable) |
| T002 (`sdd-implementer`) | `opus` | 78,673 (25 tool uses, 62.3 min) | Done first pass |
| T003 (`sdd-implementer`) | `opus` | 69,462 (18 tool uses, 36.9 min) | Done first pass; one test added so the count mutation can fail |
| Phase 1 review (`skeptical-reviewer`) | `opus` | 114,725 (14 tool uses, 3.2 min) | Signed off, no blocking; N1 fix confirmed both directions on both lists and through Plans. Second look: (1) Wishlist delete wiring untested on screen → T003a; (2) `delete`'s id-only fallback has no production caller (doc comment, T003a); (3) stale pointers → T003a, plan §1 sentence fixed by the orchestrator; (4) the widened `cents` also turns a `$1,250` Sale Price from dropped into sold in the shipped importer — named at the Phase 2 pause; (5) a source scan re-spelled (disclosed, for a future sweep); (6) `deletePlan`'s unknown-key leg now a planless row |
| Phase 1 UI run at `d50507b` (orchestrator) | — | — | 43 tests, 0 failures — the review's condition met |
| T003a (`sdd-implementer`) | `opus` | 51,481 (21 tool uses, 25.9 min) | Done first pass |
| T004 (`sdd-implementer`) | `opus` | 126,632 (36 tool uses, 51.9 min) | Done first pass; a mutation revert slipped (a reverse edit matched 11 sites), caught by its count check and restored by hand, `cmp`-verified |
| T004 per-task review (`skeptical-reviewer`) | `opus` | 76,254 (9 tool uses, 2.8 min) | Signed off, no blocking. Notes 1, 2, 4, 5 → T004a; note 3 (the two optional names spelled in two places) left — the criterion-41 leg guards it |
| T004a (`sdd-implementer`, resumed) | `opus` | 142,096 cumulative with T004 (13 tool uses, 36.4 min) | Done first pass |
| T005 (`sdd-implementer`) | `opus` | 87,629 (27 tool uses, 39.8 min) | Done first pass; one scripted revert failed on a repeated line and was redone by hand before the last mutation |
| T006 (`sdd-implementer`) | `opus` | 133,510 (35 tool uses, 52.4 min) | Done first pass |
| T007 (`sdd-implementer`) | `opus` | 250,241 (73 tool uses, 43.4 min) | Done first pass; fixture note renamed to avoid a bundle-resource collision |
| Phase 2 review (`skeptical-reviewer`) | `opus` | 198,926 (30 tool uses, 4.0 min) | Signed off, no blocking; every rewritten shipped test re-pins a changed rule; `confirmImport()` keeps its capture. Notes 1–6 → T007a; note 7 (a blank date now defaults at the tap, not at staging) recorded, no change |
| Phase 2 UI run at `16c7b77` (orchestrator) | — | — | 43 tests, 0 failures — the review's condition met |
| T007a (`sdd-implementer`) | `opus` | 84,059 (23 tool uses, 17.7 min) | Done first pass |
| T008 (`sdd-implementer`) | `opus` | 182,791 (28 tool uses, 14.3 min) | Done first pass; four test files beyond the list, mechanical. First run after the Xcode 27.3 update: the baseline failed once while first-launch components were installing, green on retry (1,909 / 248) |
| T009 (`sdd-implementer`) | `opus` | 128,751 (15 tool uses, 10.7 min) | Done first pass |
| T009 per-task review (`skeptical-reviewer`) | `opus` | 77,769 (2 tool uses, 0.9 min) | Signed off, no blocking. Notes 1, 2, 4 → T009a; note 3 (a store already holding two casings of one category would break criterion 22) → plan §8 and T010; notes 5, 6 recorded for T010 |
| T009a (`sdd-implementer`, resumed) | `opus` | 138,218 as returned (2 tool uses, 4.7 min) | Done first pass |
| T010 (`sdd-implementer`) | `opus` | 233,237 (51 tool uses, 54.0 min) | Done first pass; one listed mutation cannot go red (recorded) |
| T010 per-task review (`skeptical-reviewer`) | `opus` | 127,459 (5 tool uses, 1.8 min) | Signed off, no blocking. Notes 1, 2, 4, 5, 9 → T010a; 6 → plan §9; 7 → plan §13; 3 in the Done note; 8 stays with T014(e) |
| T010a (`sdd-implementer`, resumed) | `opus` | 244,363 as returned (3 tool uses, 6.4 min) | Done first pass |
| T011 (`sdd-implementer`) | `opus` | 195,455 (33 tool uses, 23.6 min) | Done first pass; two mutation runs overlapped, source rebuilt and the runs redone |
| T012 (`sdd-implementer`) | `opus` | 185,461 (27 tool uses, 9.4 min) | Done first pass |
| Phase 3 review (`skeptical-reviewer`) | `opus` | 223,704 (5 tool uses, 2.2 min) | **Fix and re-review.** B1 (criterion 29): an over-wide row was skipped before its Trove ID was read, so a second row carrying the same code was applied as an update → T012a. Second look: notes 1, 3, 4, 5, 6 → T012a; 2 (plan behind the code) fixed by the orchestrator; 7 already recorded |
| T012a (`sdd-implementer`) | `opus` | 151,867 (27 tool uses, 24.0 min) | Done first pass; footprint one file wider, required |
| Phase 3 re-review (`skeptical-reviewer`) | `opus` | 57,499 (6 tool uses, 0.8 min) | **Signed off.** B1 fixed on both lists. The moved-code limit is not a breach of 29 but is the common shape of an over-wide row, since Trove ID is the last column: wording and a wishlist twin → T012b; named to the person at the pause |
| T012b (`sdd-implementer`, resumed) | `opus` | 157,932 as returned (3 tool uses, 2.6 min) | Done first pass |
| Phase 3 UI run at `cb13640` (orchestrator) | — | — | 43 tests, 0 failures, split over four temporary simulator clones (an earlier single run at `e05c632`, before T012a: also 43 / 0) |
| T013 (`sdd-implementer`) | `opus` | 76,911 (10 tool uses, 7.1 min) | Done first pass; one mutation run loaded no tests (simulator bundle error) and was re-run |
| Phase 3b plan draft (`sdd-planner`) | `opus` | 444,627 (117 tool uses, 8.3 min) | plan §14, G24–G31, T016–T022; one product question, placed at the top by Claude's call |
| Phase 3b sign-off (`skeptical-reviewer`) | `opus` | 266,834 (50 tool uses, 3.9 min) | **Fix and re-review.** B1: no check covered a store change made outside the view model's context. Six second-look notes, all applied by the orchestrator |
| Stale-value probe for B1 (`sdd-implementer`) | `opus` | 95,485 (13 tool uses, 6.4 min) | Temporary test, deleted. A plain fetch sees the other context's value; comparing counts does not catch it |
| Phase 3b re-review (`skeptical-reviewer`, resumed) | `opus` | 273,669 as returned (1 tool use, 0.2 min) | **Signed off** |
| T016 (`sdd-implementer`) | `opus` | 174,227 (27 tool uses, 15.1 min) | Done first pass; per-task review (`skeptical-reviewer`): **signed off**, three second-look notes |
| T017 (`sdd-implementer`) | `opus` | 116,418 (14 tool uses, 9.1 min) | Done first pass |
| T018 (`sdd-implementer`) | `opus` | 128,198 (26 tool uses, 13.7 min) | Done first pass; one drawing bug found by its own scratch-copy look |
| T019 (`sdd-implementer`) | `opus` | 159,830 (19 tool uses, 11.1 min) | Done first pass |
| T020 (`sdd-implementer`) | `opus` | 198,147 (37 tool uses, 29.1 min) | Done first pass; one named mutation cannot go red (recorded) |
| T021 (`sdd-implementer`) | `opus` | 136,758 (20 tool uses, 7.3 min) | Done first pass |
| Phase 3b review (`skeptical-reviewer`) | `opus` | 173,458 (10 tool uses, 1.9 min) | **Signed off**, no blocking. Notes 1, 4, 5 → T021a; 2 (double tap on a re-shown review) recorded in plan §14; 3 (two sources of the alert title) for the sweep |
| T022, first try (two `general-purpose`) | `opus` | 71,759 + 72,436 | Could not perform: the simulator tool had no access to the temporary simulators, and the permission card went unanswered |
| T021a (`sdd-implementer`) | `opus` | 81,010 (11 tool uses, 6.6 min) | Done first pass |
| Phase 3b UI run at `8dbc631` (orchestrator) | — | — | 44 tests over four temporary simulator clones: 42 passed, 2 failed (`testTappingAnEmptyPartOfTheUnvaluedCalloutFollowsIt`, `testTheSortMenuOffersMarketRows`), each because an add form was still up 5 s after Save, with the machine's load average in the hundreds. Both then passed 3 of 3 on one simulator. Read as load, not proven; neither touches import. T014's two back-to-back `verify.sh all` runs are the unsplit check |
| T021b (`sdd-implementer`) | `opus` | 89,636 (14 tool uses, 9.8 min) | Done; two runs started over each other were discarded and repeated |
| T022, second try (`general-purpose`) | `opus` | 200,289 (161 tool uses, 7.0 min) | Passed, both palettes; one finding → T021c |
| T014 (a) (`general-purpose`) | `opus` | 120,428 (84 tool uses, 5.1 min) | Passed |
| T014 (b), the person's file (`general-purpose`) | `opus` | 101,428 (38 tool uses, 2.3 min) | Passed |
| T014 (c) and (d) (`general-purpose`) | `opus` | 142,791 (72 tool uses, 4.2 min) | Passed; scrolling during the read could not be performed |
| T021c (`sdd-implementer`) | `opus` | 71,169 (9 tool uses, 5.0 min) | Done first pass |
| T014 (e) (`general-purpose`) | `opus` | 159,742 (105 tool uses, 4.9 min) | Passed on both lists |
| T014 (b), iPhone SE (`general-purpose`) | `opus` | 144,640 (99 tool uses, 4.5 min) | Passed, both palettes |
| T015 close-out documents (`sdd-implementer`) | `opus` | 269,666 (32 tool uses, 5.7 min) | Done but for two comment lines held back while the test runs used the source |
| Pre-merge sweep (`skeptical-reviewer`) | `opus` | 67,009 (38 tool uses, 2.9 min) | **Signed off**, no blocking, on condition both `all` runs are green. Notes: a year-only change follows the one-hour rule (recorded at P11, put to the person); three plan lines corrected; the alert title's two sources, the UI test's half-checked Cancel and one assertion that can't fail alone left as they are |
| T015a (`sdd-implementer`) | `opus` | 49,297 (4 tool uses, 2.7 min) | Done first pass |

**Open after the re-review — non-blocking, for the phase reviews and the
pre-merge sweep** (the reviewer's notes, not applied at sign-off):

- T010 guards (ii) and (iii) may never reach `apply`: a matched row with only
  an empty price, an unreadable date and an `N/A` serial is "unchanged". Give
  each row one real change (notes) and assert `updated == 1`; same in T011.
  **The T010 dispatch carries this.**
- T011 has no leg for two wanted entries sharing a code (criterion 42's import
  half is tested for items only). **The T011 dispatch carries this.**
- G22's last "Red when" entry ("read from `SyncMonitor`") is not a mutation;
  it is prose.
- R6's worst-case alert has grown: the unknown-codes warning alone is three
  lines, and `items-edited.csv` cannot produce the recounted line, so T014(b)
  shows one line short of the worst case; (e) shows the other.
- The three wishlist missing-column sentences say "new items" — check the
  wording at the Phase 2 pause.
- `includingPhoto: false` "reads no photo" is untested; one leg pins it.
- G23's no-count-moves leg leans on a cross-context delete; if flaky,
  restructure the leg, don't weaken it.
- T001b runs the UI suite mid-phase: nothing else may hold the simulator.
- `ImportMatching` precedence: with `refused` before `ambiguousInStore`, a
  wanted-plus-bought twin pair reads "already bought" — worth one sentence in
  plan §7.
