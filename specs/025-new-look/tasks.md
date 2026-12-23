# 025 — New Look: Tasks

**Status**: Draft — pending sign-off

Drafted against the approved `spec.md` (2026-12-22) and `plan.md` in this directory,
for branch `025-new-look` off `main` (`3cf2fbb`). Every call traces to a plan section;
where a task says "per plan", that section is the authority.

**Foundational phases**: **Phase 1** (T001–T006) and **Phase 2** (T007–T010) — the rules,
the colors and type, the way screens are measured, and the shared pieces. Every later
task uses them.
**Tasks marked `review: per-task`**: **T004** (every screen inherits the colors, the type
and how text grows) and **T007** (every list inherits the row). Every other task gets the
default one review per phase.

Ordering note: T001 and T002 change the project's written rules and must be committed
before any code. T019 records the PDF with the old typefaces before removing them, so the
old font files stay until then.

House rules carried over: one commit per completed task, referencing its ID; every guard
is **mutation-verified** before it lands, and the Done note records what was broken and
what went red; a task is done when `scripts/verify.sh` is green and its actual output is
reported (select suites, never single functions, and read the count); run one mutation at
a time; a source scan only where the plan names one. **A suite the plan's §12 lists as
untouched stays unedited**; if one fails, stop and report. New files land in synchronized
folders — **no `.pbxproj` edit**; if the build can't see one, stop and flag. No third-party
package. Invented data only; screenshots go to the scratchpad, never the repository.

**Standing crash check**: after every test run, simulator pass and phase end, list the
`Trove*.ips` files under `~/Library/Logs/DiagnosticReports` newer than the last check, and
explain each one before moving on. A run that leaves an unexplained crash report hasn't
passed, even if the tests are green. Runs that crash on purpose are kept to the few
needed. The ready-to-merge report says what was found.

Cadence (per `CLAUDE.md`'s model policy): each dispatch gets a bundle assembled with shell
— task line, plan section, criteria, files, pattern file, and for a screen its markup
from `design/elements/025-new-look/` — and the implementer does not read `spec.md`,
`plan.md` or `tasks.md` in full. The orchestrator re-runs `scripts/verify.sh` for T004 and
T007 and takes the implementer's verbatim output otherwise. One review and at most one
re-review each, on a bundle cut after `git add -A`. The UI suite runs at the end of
Phases 2, 4 and 5 and in T010, T013 and T020, never while an agent holds the simulator.

**One pause for the person**, after T013: the Items list and an item's page in light and
dark. No other. The merge is theirs.

**Simulators** (device passes, always a `general-purpose` agent): "Trove Look (temporary)"
`6C78C0D2-280E-4A45-A08D-279C717D3770`, "Trove Look 2 (temporary)"
`67D95CE8-E2A9-4A2C-89DE-8A3EE8561DB1` and "Trove SE (temporary)"
`02CE4239-EC7D-48C8-8455-437A741B4A01` (375 pt). Pass the id on every call. Never the
person's iPhone 17, never a new one. If one is no longer allowed, stop and say so.
No iCloud or two-device test: nothing here changes sync.

---

## Phase 1 — Rules, colors, type and measuring (**foundational**) · walkthrough: none — the app is half converted; the first screens worth looking at come in Phase 3

- [ ] **T001 — `CLAUDE.md`: destructive actions take the redesign's red.**
  Its own commit, before any code. The rule under "What this project is" becomes: a
  destructive action is always drawn in the redesign's red, colored on the control itself
  wherever the app draws it, and asks in words before anything is deleted, so color is
  never the only signal. Dated, and attributed to `025`'s approved spec. The dial, given
  as an example in "Testing", is noted as retired by `025`; the lesson stays.
  Files: `CLAUDE.md`.
  **Verify:** `git show --stat` lists only `CLAUDE.md`; `grep -n "always drawn in rust"
  CLAUDE.md` finds nothing.

- [ ] **T002 — `design/brief.md` and `design/tokens.md`: the new look.**
  Per plan §1–§5. Its own commit, before any code. `brief.md`: palette, typography, and
  "Signature element: the desire dial" and "Companion element: the desire gauge" replaced
  by the numerals and the wishlist's words; "System controls, Trove content" keeps its
  rule with the new colors. `tokens.md`: the color table with both modes and what each is
  for, the contrast rules, the type table, metrics, rows and margin numbers, buttons,
  chips, fields, ratings, destructive actions, the PDF's faces. Sections about pieces that
  leave are deleted, not kept beside the new ones. Values come from the plan's tables.
  Pattern: `tokens.md`'s own section form.
  Files: `design/brief.md`, `design/tokens.md`.
  **Verify:** `git show --stat` lists only the two; every hex and size in plan §1 and §2
  appears in `tokens.md`; `grep -nE "Archivo|Plex|dial|gauge|extruded" design/*.md` finds
  only lines saying they were replaced.

- [ ] **T003 — The seven typefaces come in.**
  Per plan §2, Q1. Bring the seven files and both licenses from commit `58b003b` with
  `git show <commit>:<path>`, unmodified, renaming only the license files. List the seven
  in `UIAppFonts` beside the old six. Nothing uses them yet.
  **Check first and record**: each file's PostScript name; that its default digits are
  lining; that the digits are one width with `.monospacedDigit()`; each file's size and
  the total. A name or digit result different from plan §2 is reported before T004.
  Pattern: `FontRegistrationTests`; the plist's own comment.
  Tests (`FontRegistrationTests`): **G5**'s registration half.
  Files: `Trove/Fonts/` (nine new), `Config/Info.plist`,
  `TroveTests/FontRegistrationTests.swift`.
  **Verify:** for each file, `git hash-object` equals `git rev-parse 58b003b:<path>`;
  `ls` of the built app shows all nine; `scripts/verify.sh` green; the names, digits and
  sizes in the Done note.

- [ ] **T004 — Colors, type and growth. `review: per-task`.**
  Per plan §1, §2, §7, Q2, Q4; criteria 2, 3, 10. `ThemeColors`, `ThemeTypography` and
  `ThemeMetrics` rewritten to the plan's tables, with the interim aliases. The rust names
  are renamed at every use, to `red`, or `redFill` in a swipe. `extrudedPlate` draws
  `raise` with a thin rule. Animations and the color swatches per plan.
  Pattern: `ThemeColors` and `ThemeTests` as they are; `Contrast` and `Perceptual` in
  `TestSupport.swift`.
  Tests: `ThemeTests` pins (**G1**); new `ContrastTests` (**G2**, **G3**, **G4**); new
  `TypeGrowthTests` (**G6**); `DestructiveColourPolicyTests` re-pointed (**G13**). The
  dial's and gauge's color suites are deleted here; their touch suites stay until the
  controls go. Other suites in plan §12's "re-pointed" list change only a token's name or
  a measured size.
  **Record**: every measured ratio, lowest first. A pair under 4.5 is reported, not tuned.
  Files: `Trove/Views/Shared/Theme/*`, `Trove/Views/Shared/ExtrudedPlate.swift`, the views
  the rename touches, `TroveTests/{ThemeTests,DestructiveColourPolicyTests,ThemeWiringTests,DesireDialTests,DesireGaugeTests}.swift`,
  `TroveTests/{ContrastTests,TypeGrowthTests}.swift` (new), and the suites the build names.
  **Verify:** `scripts/verify.sh` green (orchestrator re-runs), new suites in the count;
  G1–G4, G6 and G13's mutations recorded; `grep -rn "accentRust" Trove TroveTests` empty.

- [ ] **T005 — Measuring whole screens, and example data.**
  Per plan §6 (hosted screens), §10. `ScreenHost` in `TroveTests`; `-seedLook`; the
  `TROVE_DESTINATION` override.
  **Check first**: put `lineLimit(1)` on a long name inside a hosted `List` and see it
  reported as shortened; the same inside a sheet's content. If the recorder can't see
  into one, use the plan's fallback, amend §6 and §11, and say so. No hosted screen may
  open a network connection: matched items use the existing fakes, or aren't in the data.
  Pattern: `ItemListHeaderLayoutTests`' `TitleLineRecorder`; `UITestSeed.sold` and its
  `shouldSeedSold`; `UITestSeedTests`.
  Tests: `ScreenHost` on one screen, showing it detects a shortened line and a size change
  on the mounted window (**G7**); `UITestSeedTests` (**G18**, and the seed's rows). New
  `ScreenFitTests` lists every screen from plan §6, each marked as a known issue until
  its task converts it; T020 leaves none.
  Files: `TroveTests/{ScreenHost,ScreenFitTests}.swift` (new), `Trove/App/UITestSeed.swift`,
  `Trove/App/TroveApp.swift`, `TroveTests/UITestSeedTests.swift`, `scripts/verify.sh`.
  **Verify:** `scripts/verify.sh` green; G7's and G18's mutations recorded; a run with
  `TROVE_DESTINATION` unset uses the same simulator as before; the list of screens hosted.

- [ ] **T006 — Automatic, and the launch color.**
  Per plan §8; criterion 11. The name, the fallback, the comments that say runs start from
  Dark, and `UILaunchScreen` with `LaunchBackground`. If the built app's plist doesn't
  carry that entry, drop the launch part and amend §8. The picker itself changes in T018,
  so the UI test looks for "Automatic" and expects it selected.
  Pattern: `AppearanceStore` and its tests; an existing color set in the asset catalog.
  Tests (`AppearanceStoreTests`, `AppearanceChoiceTests`): **G14**, including each saved
  choice surviving. UI: `testAppearanceControlDefaultsToDarkAndOffersThreeChoices`, renamed
  for the new default.
  Files: `Trove/Models/AppearanceChoice.swift`, `Trove/App/{AppearanceStore,TroveApp}.swift`,
  `Config/Info.plist`, `Trove/Assets.xcassets/LaunchBackground.colorset` (new),
  `TroveTests/{AppearanceStoreTests,AppearanceChoiceTests}.swift`,
  `TroveUITests/TroveUITests.swift`.
  **Verify:** `scripts/verify.sh` green; mutations recorded; `plutil -p` on the built
  app's `Info.plist` shows the launch color.

  **Phase 1 closes here — review, then run on.**

## Phase 2 — The shared pieces (**foundational**) · walkthrough: none — pieces used on screens still in their old arrangement; Phase 3 shows them finished

- [ ] **T007 — Rows, rules, margin numbers, sections and photo frames. `review: per-task`.**
  Per plan §3; criterion 5. `RuledRow`, `StackingRow` and `WrapLayout`; `DetailSection`,
  `DetailRow` and `DetailProse` in the new form, `isMono` gone; `RowThumbnail`,
  `PhotoCarousel` and `StockPhotoBadge` with the new sizes, the badge in `ink`.
  Pattern: `DetailSection.swift`; `TitleRowLayout` for a custom `Layout`;
  `TrendArrowRenderTests` for measuring a render.
  Tests: new `RuledRowTests` (**G9**, both modes, with one-, two- and four-digit numbers,
  and at the largest size the number on its own line); `WrapLayout` in 323 pt with one, two
  and three children that don't fit. `StockPhotoBadgeTests`, `RowThumbnailTests` and
  `PhotoCarouselTests` re-pointed.
  Files: `Trove/Views/Shared/{RuledRow,WrapLayout}.swift` (new),
  `Trove/Views/Shared/{DetailSection,RowThumbnail,PhotoCarousel,StockPhotoBadge}.swift`,
  their callers, `TroveTests/RuledRowTests.swift` (new), the three suites.
  **Verify:** `scripts/verify.sh` green (orchestrator re-runs); G9's mutations recorded.

- [ ] **T008 — Buttons, chips, fields, search, empty states and the glass controls.**
  Per plan §4, Q10; criteria 2 and 14. `TroveButtonStyle` and `FieldStyle` replace every
  spelled-out capsule, filled and outlined treatment; `MarketButtons.swift` is deleted.
  `ChoiceChip`, `SearchField`, `EmptyStateView`, `SaveCaption`, `TrendArrow`,
  `CategoryPickerField`, `PhotoPickerField` and the `SOLD` tag take the new look.
  `AddButton`, `SideToggle`, `SortMenu` and `OverflowMenu` take the new label type, `ink`
  and `onBrass`; their sizes and places stay.
  Pattern: `MarketButtons.swift` for one treatment with many callers; `ChoiceChip`.
  Tests: new `ControlSizeTests` (**G16**'s measured half); `NoHardcodedColorsTests` loses
  its exemptions; `ItemListHeaderLayoutTests`, `HeaderControlsWiringTests` and
  `SaveCaptionTests` re-pointed. UI: a tap at the edge of a chip and of an outline button
  (**G16**).
  Files: `Trove/Views/Shared/{TroveButtonStyle,FieldStyle}.swift` (new), the shared views
  named, `Trove/Views/Market/MarketButtons.swift` (deleted), their callers,
  `Trove/Views/Items/SoldMark.swift`, `TroveTests/ControlSizeTests.swift` (new), the
  suites named, `TroveUITests/TroveUITests.swift`.
  **Verify:** `scripts/verify.sh` green; G16's mutations recorded; `grep -rn
  "marketFilledChrome\|marketOutlinedChrome" Trove` empty.

- [ ] **T009 — The keep numerals; the dial goes.**
  Per plan §5; criteria 6, 7. `RatingField`; `DesireLevel.summary`'s five phrases; the
  item page (settable, and fixed on a sold page), the item form, and "Keep 4" in the item
  row and the Sell Plan's row. `DesireDial.swift` and its tests are deleted.
  Pattern: `DesireDial`'s binding and adjustable action; the item page's `desireBinding`,
  which stays.
  Tests: new `RatingFieldTests` (**G11**); `DesireLevelTests` (**G10**'s keep half); the
  wiring suites that name the dial. UI: tap 2 on an item's page, the words change, leave
  and return, still 2; a sold page's numerals don't change on a tap.
  Files: `Trove/Views/Shared/RatingField.swift` (new), `DesireDial.swift` (deleted),
  `Trove/Models/DesireLevel.swift`,
  `Trove/Views/Items/{ItemDetailView,ItemFormView,ItemRow}.swift`,
  `Trove/Views/Wishlist/SellPlanView.swift`,
  `TroveTests/{RatingFieldTests,DesireLevelTests}.swift`, `DesireDialTests.swift`
  (deleted), the wiring suites, `TroveUITests/TroveUITests.swift`.
  **Verify:** `scripts/verify.sh` green; mutations recorded; `grep -rn DesireDial Trove
  TroveTests` empty.

- [ ] **T010 — The condition numerals and the wishlist's words; the gauge goes.**
  Per plan §5, R8; criteria 6, 7. `Condition.grade`, `init?(grade:)` and `title`;
  `RatingField` in the item form and the purchase sheet in place of the chip row, whose
  Very Good refinement still saves; three chips on the wishlist page and form, and the word
  in its row. `ConditionField`, `DesireGauge.swift` and both layouts' tests are deleted.
  Pattern: T009; `NewOrUsedField` for chips with identifiers.
  Tests: new `ConditionGradeTests` (**G10**'s condition half, **G12**); a form saving each
  of the six grades, read back on a second context. UI: the two scrolling-row tests
  deleted with their helpers; the purchase and Looking-for tests tap a numeral; a new test
  sets Broken and New from the form.
  Files: `Trove/Models/Condition.swift`, `Trove/Views/Shared/ChoiceChips.swift`,
  `DesireGauge.swift` (deleted), `Trove/Views/Items/ItemFormView.swift`,
  `Trove/Views/Wishlist/{PurchaseFormView,WishlistView,WishlistDetailView,WishlistFormView}.swift`,
  `TroveTests/ConditionGradeTests.swift` (new), `ItemFormViewModelTests` only if a new test
  is added there, `{ConditionFieldLayoutTests,DesireGaugeTests}.swift` (deleted), the
  wiring suites, `TroveUITests/TroveUITests.swift`.
  **Verify:** `scripts/verify.sh` green; mutations recorded; then `scripts/verify.sh ui`.

  **Phase 2 closes here — review, then run on.**

## Phase 3 — The Items list and the item page · walkthrough: the Items list, Owned and Sold, and an item's page, finished in light and dark — the one pause

- [ ] **T011 — The Items list, both sides.**
  Per plan §3, §6, Q3, Q6, Q8; criteria 1, 4, 5, 8, 9, 12. `ItemRow`, `SoldItemRow`, the
  header and its restacking, the header inside the list at the accessibility sizes, the
  category chips, all the list's empty states, and the swipe fills.
  **Check first**, with a probe on the simulator: the swipe labels' real color; and
  `onMove` with the number in the row: drag the last row to the top and see the right
  order and numbers with no old order painted while it settles.
  Pattern: `RuledRow`; the list's own T029b comment on why a row's structure never
  changes.
  Tests: `ScreenFitTests` for both sides and each empty state (**G8**), known issue
  removed; the header suite, with the controls going under the title when they don't fit;
  `SoldItemRowTests`, `TrendArrowRenderTests`, `ItemListSidesWiringTests` and
  `ReorderWiringTests` re-pointed. The title's first ink column and a row's leading edge
  are compared at the default size.
  Files: `Trove/Views/Items/{ItemListView,ItemListHeader,ItemRow,SoldItemRow}.swift`, the
  suites named.
  **Verify:** `scripts/verify.sh` green; mutations recorded; both probes' results in the
  Done note.

- [ ] **T012 — The item page.**
  Per plan §3–§5, R1; criteria 1, 4, 6, 8, 9, 12. Photo, title, Worth now and Paid as two
  figures over rules, Keep, Details, Market, Notes, and the sold page with its mark. The
  order stays. `MarketSection` is restyled here, since the page shows it.
  Pattern: `DetailSection`; `design/elements/025-new-look/template.js` lines 89–100.
  Tests: `ScreenFitTests` for an owned, a sold, an un-valued and a full item;
  `SoldStateWiringTests` and `ProvenanceWiringTests` re-pointed.
  Files: `Trove/Views/Items/{ItemDetailView,SoldMark}.swift`,
  `Trove/Views/Market/MarketSection.swift`, the suites named.
  **Verify:** `scripts/verify.sh` green; mutations recorded.

- [ ] **T013 — Screenshots for the person. [a `general-purpose` agent with simulator tools]**
  Per plan §10; criterion 15's first half. One dispatch, given only this task.
  On "Trove Look": launch with `-uiTesting -seedLook`; in light, then in dark: Items
  Owned, scrolled to the end, filtered by a chip, with a swipe open; Items Sold; an
  owned item's page, top and bottom; a sold one's; the item form's ratings. Then the
  Owned list and an item's page at the largest text size.
  **Check**: numbers count from 1 and stay right after a sort, a search and a drag; rules
  stop short and the last row has none; tapping a numeral changes the word; nothing is cut
  off or overlapping. A failure goes to the `sdd-implementer` as a diagnosis bundle and is
  logged as a sub-lettered task, before the pause.
  Files: none; images to the scratchpad.
  **Verify:** the pass/fail list and the image paths in the Done note.

  **Phase 3 closes here — `scripts/verify.sh ui`, review, then PAUSE.** The person gets the
  screenshots beside the prototype's, and what to try. What to ask: does this match the
  look you approved, in both modes? Named for them, since each differs from the prototype:
  titles at 36 rather than 47; photo above the title; medium rather than in-between
  weights. Their findings are logged as sub-lettered tasks and applied to the shared
  pieces before Phase 4.

## Phase 4 — Every other screen, and the PDF · walkthrough: none — the same look the person has just approved, on the rest of the app; they try it all before the merge

- [ ] **T014 — The item form, the sale sheet and the purchase sheet.**
  Per plan §4, §6; criteria 1, 8, 9, 12, 14. Underlined fields, money in the serif, price
  and date restacking, date picker tinted, More details, the save bar whose sentence
  scrolls at the accessibility sizes.
  Pattern: T008's `FieldStyle`; T012 for a converted screen.
  Tests: `ScreenFitTests` for the three, empty, filled and rejected; `SaleFormWiringTests`
  and `WishlistPurchaseWiringTests` re-pointed.
  Files: `Trove/Views/Items/{ItemFormView,SaleFormView}.swift`,
  `Trove/Views/Wishlist/PurchaseFormView.swift`, the suites named.
  **Verify:** `scripts/verify.sh` green; mutations recorded.

- [ ] **T015 — The Overview.**
  Per plan §1 (the category bar), §2 (`total`), Q8; criteria 1, 2, 4, 8, 9, 12. The total,
  the value bar, the market line, Spent and Gain, the un-valued callout, Sold, Plans, the
  breakdown, and the empty Overview.
  Pattern: T012.
  Tests: `ScreenFitTests` for full, scoped to a category, and empty, with a total of ten
  characters; `DashboardWiringTests` only if it names a color.
  Files: `Trove/Views/Dashboard/{DashboardView,SoldCard,PlansCard,ValueRuler}.swift`, the
  suites named.
  **Verify:** `scripts/verify.sh` green; mutations recorded.

- [ ] **T016 — The wishlist: list, page and form.**
  Per plan §3–§5; criteria 1, 5, 8, 9, 12. The list as T011's; the page and form as T012's
  and T014's.
  Pattern: `ItemListView`, `ItemDetailView`, `ItemFormView` as converted.
  Tests: `ScreenFitTests` for the three and the empty list; the wiring suites that name a
  color.
  Files: `Trove/Views/Wishlist/{WishlistView,WishlistDetailView,WishlistFormView}.swift`,
  the suites named.
  **Verify:** `scripts/verify.sh` green; mutations recorded.

- [ ] **T017 — Plans and the Sell Plan.**
  Per plan §3, §4, §6, Q7; criteria 1, 4, 5, 8, 9, 12. The Plans list, both sides; the
  Sell Plan's figures, candidate rows, sold rows, record and empty states. The row keeps
  its two tap areas. The checkbox is 24 pt, brass, with a check, so it doesn't rest on
  color.
  Pattern: `RuledRow`; the row's own two-target comment.
  Tests: `ScreenFitTests` for both sides, a plan with two and three figures, a record and
  the empty ones; `SellPlanMarketLinesTests`, `SellPlanWiringTests` and `PlansWiringTests`
  re-pointed; the UI test that taps an empty part of a row stays unedited.
  Files: `Trove/Views/Plans/PlansView.swift`, `Trove/Views/Wishlist/SellPlanView.swift`,
  `Trove/Views/Market/SellPlanMarketLines.swift`, the suites named; if nothing else reads
  it, `selectedValueMeetsCost` and its tests.
  **Verify:** `scripts/verify.sh` green; mutations recorded.

- [ ] **T018 — Settings, import review, market and photo sheets.**
  Per plan §4, §6, Q9; criteria 1, 8, 9, 12, 14. The appearance as three chips in the same
  row; destructive rows in `red`; the review's `Ink` roles on the new colors; the market
  match, notice, fetching and value steps with the slider; the photo notice and picker,
  with its credit. Sheets at a medium height scroll.
  Pattern: `SettingsActionRow`; `ImportReviewView.ink`; T008's chips.
  Tests: `ScreenFitTests` for each; `SettingsWiringTests`, `MarketWiringTests`,
  `MarketValueSliderTests` and the review's contrast suite re-pointed. UI: the appearance
  test taps chips and checks the choice survives closing Settings.
  Files: `Trove/Views/Settings/SettingsView.swift`,
  `Trove/Views/Shared/{ImportReviewView,StockPhotoCredit}.swift`,
  `Trove/Views/Market/{MarketMatchView,MarketNoticeView,MarketFetchingView,MarketValueStepView,MarketValueSlider}.swift`,
  `Trove/Views/Photos/*`, the suites named, `TroveUITests/TroveUITests.swift`.
  **Verify:** `scripts/verify.sh` green; mutations recorded.

- [ ] **T019 — The PDF, and everything old leaves.**
  Per plan §7, §9; criteria 1, 13. **First**, before any change, record the PDF with the
  shipped typefaces: page count, each entry's page, each text run's size, and each old
  face's line height at each size. Then the faces, the line heights and `isMoney`. Then
  delete the aliases, `ExtrudedPlate.swift`, the six old font files and their plist lines,
  and `design`-only leftovers in code comments that describe the dial, gauge or plates.
  If a page break of the recorded example moves with the line heights held, stop and
  report with both pages.
  Pattern: `PDFComposer`'s `styled` and `PrintType`; `PDFComposerTests`' text reading.
  Tests: **G17**; `ExportSchemaTests`' `isMono` lines re-spelled, everything else in it
  unedited; `FontRegistrationTests` (**G5**'s "only those" half); the CSV, import and
  sample-file suites unedited.
  Files: `Trove/Export/{PDFComposer,ExportSchema}.swift`, `Trove/Fonts/` (six deleted),
  `Config/Info.plist`, `Trove/Views/Shared/Theme/*`,
  `Trove/Views/Shared/ExtrudedPlate.swift` (deleted),
  `TroveTests/{PDFComposerTests,ExportSchemaTests,FontRegistrationTests}.swift`.
  **Verify:** `scripts/verify.sh` green; mutations recorded; `grep -rnE
  "Archivo|Plex|accent(Brass|Moss)|textPrimary|monoLabel|extrudedPlate|surfaceInset" Trove
  Config` empty; then `scripts/verify.sh ui`.

  **Phase 4 closes here — review, then run on.**

## Phase 5 — Text size, the device pass and close-out · walkthrough: none — checks and documents; the person tries the whole app before the merge

- [ ] **T020 — Every screen at the largest text size.**
  Per plan §6; criteria 8, 9, 14. New `TextSizeUITests`: with `-seedLook` at the largest
  size, reach each tab, an item, a sold item, each form (saving one new item), a sell plan
  (marking one item), Settings and the import review; at each, the last control can be
  scrolled to and tapped, and Xcode's audit passes. An audit finding that is the system's
  own is excused by element and reason, never by kind. The same audit, contrast and hit
  area only, at the default size in dark. Fix what turns up; a fix that changes how a
  shared piece looks goes to a decision review.
  **Check first** that the launch argument takes effect, and that the audit reports a
  deliberately clipped label.
  Pattern: `TroveUITests`' launch and scroll helpers.
  Tests: **G15**; `ScreenFitTests` with no known issue left.
  Files: `TroveUITests/TextSizeUITests.swift` (new), and the views a finding names.
  **Verify:** `scripts/verify.sh` green; `scripts/verify.sh ui` green on the usual
  simulator and once more with `TROVE_DESTINATION` set to "Trove SE"; both counts and
  G15's mutations recorded; `grep -rn "withKnownIssue" TroveTests/ScreenFitTests.swift`
  empty.

- [ ] **T021 — Device passes. [three dispatches, `general-purpose` agents with simulator tools]**
  Per plan §3, §6, §8–§10; criteria 1, 2, 5, 8–11, 13. Each dispatch gets only its own
  section and returns a short pass/fail list. `-uiTesting -seedLook` except where said.
  **(a) Small iPhone**, on "Trove SE", default size, light then dark: every screen, sheet
  and empty state from plan §6's list; nothing cut off, no dark block in light mode, no
  card, dial or gauge.
  **(b) Largest text**, on "Trove SE": the same list, for overlap and for reaching the end.
  Then with an item's page open, and again with the Items list open, change the size with
  `simctl ui <id> content_size` and see it update without a restart. Drag a row, swipe one,
  and check the numbers.
  **(c) The update, appearance and PDF**, on "Trove Look 2", launched with no arguments:
  build `main` in a separate
  `git worktree`, install it, choose Light, add one item with a condition and a keep
  rating, then install this branch over it: still Light, the same grade and rating. Delete
  the app, install this branch: Automatic, following `simctl ui <id> appearance`. Launch
  and film the first second in each mode. Export the PDF at the default and the largest
  size and compare, then remove the worktree. **Stop and report, changing nothing**, if
  Settings doesn't say iCloud is unavailable, or the app holds rows that aren't from an
  earlier pass.
  Any failure goes to the `sdd-implementer` as a diagnosis bundle and is logged as a
  sub-lettered task.
  Files: none; images to the scratchpad.
  **Verify:** the three lists in the Done note; `git worktree list` shows none from this
  pass; the full set of screenshots, light and dark, ready for the person.

- [ ] **T022 — Close-out.**
  Dispatched to the implementer the close-out row names, on a **close-out bundle**
  assembled with shell: each criterion with the tests or Done notes that satisfied it, the
  walkthrough list and what the person said at the pause, the tier log, the spec's summary
  and decisions, `ROADMAP.md`'s `017` and `025` entries, plan §11, and `016`'s
  `main-docs-draft.md` as the shape to copy. **The dispatch forbids full reads of
  `spec.md`, `plan.md` and `tasks.md`.** It ticks criteria 1–14 in `spec.md` with a record
  each, leaving **15 for the person** at the merge; 6's record carries R2, 8's R3, 13's R6,
  and 7's says what no agent could hear; adds **As built** to `plan.md`; and drafts into
  `main-docs-draft.md` the `ROADMAP.md` lines (`025` shipped, `017` absorbed), the
  `README.md` lines and typeface credits, and the `DECISIONS.md` section: static fonts and
  why; one red; why swipe fills don't change by mode; the header at large sizes; the
  Sell Plan's green removed; condition's order as a table.
  Then `scripts/verify.sh all`, then the pre-merge `skeptical-reviewer` sweep over
  `git diff main...HEAD`.
  Files: `specs/025-new-look/{spec,plan,main-docs-draft}.md`.
  **Verify:** `scripts/verify.sh all` green with both count lines recorded; the sweep
  signed off or its findings resolved. **The merge waits for the person**, who tries the
  app and says whether the look matches (criterion 15).

---

## Walkthrough list (for the close-out)

| Phase | Paused? | What to try |
|---|---|---|
| Phase 1 | no — `walkthrough: none` | half converted |
| Phase 2 | no — `walkthrough: none` | shared pieces on old arrangements |
| Phase 3 | **yes** | Items, Owned and Sold: numbers, rules, sort, swipe, drag. An item's page: tap Keep's numerals. Settings, Automatic, Light, Dark. The same two screens with the iPhone's text size at its largest. Optional: VoiceOver on Keep, swipe up and down |
| Phase 4 | no — `walkthrough: none` | the approved look on the rest of the app |
| Phase 5 | no — `walkthrough: none` | before the merge: the whole app, light and dark, and a PDF |

## Handoff note

Involvement level: **product owner** (`CLAUDE.md`). Model policy: as its role table
resolves it — every role at the tier its row names, no dispatch carries an override, the
session at the session tier, medium effort; this draft ran at the implementation tier under
the continuing trial. Foundational phases: **1 and 2**; `review: per-task`: **T004**,
**T007**. **Pause cadence: one**, after T013. The run then continues through T022 and
stops before the merge, which is the person's. Pause earlier only if something unexpected
bears on the spec, or a task's own stop applies.

> Read `CLAUDE.md` and `specs/025-new-look/{spec,plan,tasks}.md`. Confirm the branch is
> `025-new-look` and run `scripts/verify.sh`. Begin at the first unchecked task; T001 and
> T002 must be committed before any code. Involvement is product owner. Dispatch each task
> to the implementer the role table names, on a task bundle; verify with
> `scripts/verify.sh`, then commit. The `skeptical-reviewer` reviews after each phase, and
> T004 and T007 on their own; one review and at most one re-review each. Pause once, after
> T013, with screenshots in light and dark. After my reply run to the end without pausing,
> stop when everything but the merge is done, and ask me for the merge.

The final report is plain language: what looks different and what doesn't; where it differs
from the prototype and why; what the text-size setting now does; that someone who never
chose an appearance now follows their iPhone; and the question of the merge.

## Tier log

`CLAUDE.md`'s model policy: every role at the tier its row names, no override. Token usage
from each subagent return is filled in as the spec runs, with escape-hatch misses recorded
here too.

| Task / invocation | Tier | Tokens | Outcome / miss reason |
|---|---|---|---|
| Plan and tasks draft (`sdd-planner`) | implementation | (to fill in) | Plan-and-tasks draft at the implementation tier, no override (trial continuing). 22 tasks, 5 phases, 18 guards |
