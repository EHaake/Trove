# 025 — New Look: Tasks

**Status**: **Amended 2026-12-23 — signed off by the `skeptical-reviewer`**: T013b1 to T013i, the Phase 3 pause, and
the lines marked "§14" in T014 to T022. The rest is final (2026-12-22), signed off by the
`skeptical-reviewer` after one fix round and its re-review

Drafted against the approved `spec.md` (2026-12-22) and `plan.md` in this directory,
for branch `025-new-look` off `main` (`3cf2fbb`). Every call traces to a plan section;
where a task says "per plan", that section is the authority.

**Foundational phases**: **Phase 1** (T001–T006) and **Phase 2** (T007–T010) — the rules,
the colors and type, the way screens are measured, and the shared pieces. Every later
task uses them.
**Tasks marked `review: per-task`**: **T004a and T004b, reviewed together once both are in**
(every screen inherits the colors, the type and how text grows), and **T007** (every list
inherits the row); and, from the amendment, **T013b1 and T013b2, reviewed together once both are
in**, and **T013c** (every screen inherits the title, the drawings, the sections and the row). Every other task gets the default one review per
phase; the amendment's is T013i.
T004, T008 and T018 are each planned as two tasks, a and b, one implementer run each, and T013b1
to T013i are the amendment's. Those letters are not fixes; a fix takes the next letter.

Ordering note: T001 and T002 change the project's written rules and must be committed
before any code. T019 records the PDF with the old typefaces before removing them, so the
old font files stay until then.

**Testing from 2026-12-24** (`CLAUDE.md`, "What runs when"; it replaces what the house rules,
T020, T021 and T022 say about mutations and full suites): a task runs only the suites it
touched, with no mutations. After the close-out's documents one **end-of-spec run** does the
full unit suite, the full UI suite and one batched mutation pass over money, saved-data,
import/export and syncing guards. For this spec it covers only those with no mutation recorded.

**To break at the end** (guard — what to break; all 12 red, 2026-12-25):
- found by T022 in the tests' comments and the Done notes (some may have been run unnamed):
- Build A: `MoneyEntryTests.aBlankFieldIsEmpty`, `.anAmountIsWrittenAsThePlainFigure`,
  `.theComparisonIsInTheEntrysCurrency`; `SaveRefusalsTests.anItemsPricesArePasted`;
  `SaleOutcomeTests.theOutcomeIsThePriceLessWhatWasPaid`;
  `ExportSchemaTests.itemEntrySkipsEmptyRowsAndSpeaksScreenLanguage`;
  `SellPlanRecordTests.markSoldOnACompletedPlanWritesNothing`; `AppearanceStoreTests.choosingSavesTheSameWord`
- Build B: `theComparisonIsInTheEntrysCurrency`'s last check;
  `ExportSchemaTests.soldEntryLeadsWithTheSaleThenTheOwnedGrid`, the date's typeface
- Build C: `SaleCopyTests.theOutcomeWordAgreesWithTheColourRuleAtTheBoundary`; and on screen
  `TextSizeUITests.testTheLongestNamesFormSavesUnchanged`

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
`plan.md` or `tasks.md` in full. The orchestrator re-runs `scripts/verify.sh` for T004a,
T004b, T007, T013b1, T013b2 and T013c and takes the implementer's verbatim output otherwise. One review and at most one
re-review each, on a bundle cut after `git add -A`. The UI suite runs at the end of
every phase from 2 on and in T008b, T010, T019 and T020, never while an agent holds the simulator.

**Hosted screens** (from T005): a task that changes a screen's words updates
`HostedScreen.expected` and `knownIssues` with it, and once fields draw their text (T008b)
their values join `expected`.

**One pause for the person**, in two parts: after T013 (taken 2026-12-23, and the amendment came
of it), and after T013i, with the Items list, an item's page and the item form beside the
prototype, in light and dark. No other. The merge is theirs.

**Simulators** (device passes, always a `general-purpose` agent): "Trove Look (temporary)"
`6C78C0D2-280E-4A45-A08D-279C717D3770`, "Trove Look 2 (temporary)"
`67D95CE8-E2A9-4A2C-89DE-8A3EE8561DB1` and "Trove SE (temporary)"
`02CE4239-EC7D-48C8-8455-437A741B4A01` (375 pt). Pass the id on every call. Never the
person's iPhone 17, never a new one. If one is no longer allowed, stop and say so.
No iCloud or two-device test: nothing here changes sync.

---

## Phase 1 — Rules, colors, type and measuring (**foundational**) · walkthrough: none — the app is half converted; the first screens worth looking at come in Phase 3

- [x] **T001 — `CLAUDE.md`: destructive actions take the redesign's red.**
  Its own commit, before any code. The rule under "What this project is" becomes: a
  destructive action is always drawn in the redesign's red, colored on the control itself
  wherever the app draws it, and asks in words before anything is deleted, so color is
  never the only signal. Dated, and attributed to `025`'s approved spec. The dial, given
  as an example in "Testing", is noted as retired by `025`; the lesson stays.
  Files: `CLAUDE.md`.
  **Verify:** `git show --stat` lists only `CLAUDE.md`; `grep -n "always drawn in rust"
  CLAUDE.md` finds nothing.
  **Done**: both places in CLAUDE.md, alone in their commit; the Verify grep finds
  nothing. No build needed.

- [x] **T002 — `design/brief.md` and `design/tokens.md`: the new look.**
  Per plan §1–§5. Its own commit, before any code. `brief.md`: palette, typography, and
  "Signature element: the desire dial" and "Companion element: the desire gauge" replaced
  by the numerals and the wishlist's words; "System controls, Trove content" keeps its
  rule with the new colors and records one exception: the appearance choice is three of
  Trove's own chips, because the system's switch can't be tinted. `tokens.md`: the color table with both modes and what each is
  for, the contrast rules, the type table, metrics, rows and margin numbers, buttons,
  chips, fields, ratings, destructive actions, the PDF's faces. Sections about pieces that
  leave are deleted, not kept beside the new ones. Values come from the plan's tables.
  Pattern: `tokens.md`'s own section form.
  Files: `design/brief.md`, `design/tokens.md`.
  **Verify:** `git show --stat` lists only the two; every hex and size in plan §1 and §2
  appears in `tokens.md`; `grep -nE "Archivo|Plex|dial|gauge|extruded" design/*.md` finds
  only lines saying they were replaced.
  **Done**: only the two design files in their commit; every hex in plan §1 is in
  tokens.md; the Verify grep finds only lines saying what was replaced. The heading
  'Destructive actions' stays, since CLAUDE.md names it. The brief's old ban on
  cream-and-serif looks is lifted, because that is the approved look. Code comments
  that name a deleted section are fixed by the task that owns the file (list in the
  T002 report: T004a, T004b, T007, T008b, T009, T010, T019).

- [x] **T003 — The seven typefaces come in.**
  Per plan §2, Q1. Bring the seven files and both licenses from commit `58b003b` with
  `git show <commit>:<path>`, unmodified, renaming only the license files. List the seven
  in `UIAppFonts` beside the old six. Nothing uses them yet.
  **Check first and record**: each file's PostScript name; that its default digits are
  lining; that the digits are one width with `.monospacedDigit()`; each file's size and
  the total. A name or digit result different from plan §2 is reported before T004b.
  Pattern: `FontRegistrationTests`; the plist's own comment.
  Tests (`FontRegistrationTests`): **G5**'s registration half.
  Files: `Trove/Fonts/` (nine new), `Config/Info.plist`,
  `TroveTests/FontRegistrationTests.swift`.
  **Verify:** for each file, `git hash-object` equals `git rev-parse 58b003b:<path>`;
  `ls` of the built app shows all nine; `scripts/verify.sh` green; the names, digits and
  sizes in the Done note.
  **Done**: nine files whose hashes equal 58b003b's. All seven names resolve on iOS 27
  as expected. Digits are lining by default. Source Serif's digits are one width
  already; Inter's are only with `.monospacedDigit()`, so any Inter text that shows
  money or lines up in columns needs it. 2,296,472 bytes in all. Mutations: a name
  misspelled in the plist, one in the test's list, `.monospacedDigit()` removed,
  old-style digits forced; each turned its own test red. Unit suite 2,142 tests in 267
  suites, 0 failures, on Trove Look. The worktree first sat under /tmp, a link, which
  broke 14 source-reading tests; it moved into .claude/worktrees and they pass. The
  'only those' half of G5 comes with T004b, which also drops the test's own list of
  names. No new crash reports.

- [x] **T004a — Colors. `review: per-task`, together with T004b.**
  Per plan §1, §7, Q2, Q4, Q7; criteria 2, 3, 4. `ThemeColors` rewritten to the plan's table, with
  the interim aliases and the category bar's swatches. The rust names are renamed at every
  use, to `red`, or `redFill` in a swipe. Every other swipe button on Items, the Wishlist
  and Plans takes `brassFill` or `neutralFill` here too, since the aliases would put white
  words on pale fills. `extrudedPlate` draws `raise` with a thin rule. The Sell Plan's
  covered total takes `green` and its caption gains "Covered" (Q7), here rather than in T017
  so the person sees it at the pause. The caption's words come from `SellPlanViewModel`,
  tested covered, not covered, and covered only by what has sold; mutation: the word dropped.
  Pattern: `ThemeColors` and `ThemeTests` as they are; `Contrast` and `Perceptual` in
  `TestSupport.swift`.
  Tests: `ThemeTests` pins (**G1**); new `ContrastTests` (**G2**, **G3**, **G4**);
  `DestructiveColourPolicyTests` re-pointed (**G13**). The dial's and gauge's color suites
  are deleted here; their touch suites stay until the controls go. Other suites in plan
  §12's "re-pointed" list change only a token's name.
  **Record**: every measured ratio, lowest first. A pair under 4.5 is reported, not tuned.
  Files: `Trove/Views/Shared/Theme/ThemeColors.swift`,
  `Trove/Views/Shared/ExtrudedPlate.swift`, the views the renames touch,
  `TroveTests/{ThemeTests,DestructiveColourPolicyTests,DesireDialTests,DesireGaugeTests}.swift`,
  `TroveTests/ContrastTests.swift` (new), and the suites the build names.
  **Verify:** `scripts/verify.sh` green (orchestrator re-runs), the new suite in the count;
  G1–G4 and G13's mutations recorded; `grep -rn "accentRust" Trove TroveTests` empty;
  `grep -rnE "\.tint\(theme\.colors\.(divider|surfaceInset|accentBrassMid)" Trove` empty.
  **Done**: no pair under 4.5: the lowest are label on page, light, 4.95, and label on
  raise, dark, 5.13; onSoft on soft 5.13 light and 6.16 dark. The bar's starting
  swatches stand (nearest neighbors 0.155 light, 0.136 dark). Eleven mutations, each
  alone, each red. 2,120 tests in 264 suites, 0 failures, re-run by the orchestrator
  (the dial's and gauge's color suites are gone). Captions in the Sell Plan's figures
  card now wrap, so 'Covered · 3 of 5 items' isn't cut. Until converted: un-valued is
  red (T011, T015), the SOLD tag is a dark block (T008a), the Overview ruler's lit
  minor ticks and the slider's median mark show the rule color (T015, T018b). A task
  that adds an owner of soft or tint adds its count in ContrastTests. No new crash
  reports.

- [x] **T004b — Type, sizes and growth. `review: per-task`, together with T004a.**
  Per plan §2, §7; criteria 9, 10. `ThemeTypography` and `ThemeMetrics` rewritten to the
  plan's tables, old role and metric names mapped to new ones until T019; the scaled
  tracking for `eyebrow`; the one animation curve. `addButtonBottom` gives the + button its
  own 24 on `ItemListView` and `WishlistView`, which today use the section gap.
  Pattern: `ThemeTypography`'s one builder; `ItemListHeaderLayoutTests` for measuring.
  Tests: new `TypeGrowthTests` (**G6**, the margin number included);
  `FontRegistrationTests`' role tests; suites that name a measured size, re-measured. UI:
  `testTheAddButtonKeepsItsSizeAndPlace`, gutter 24 → 26, the bottom still 24.
  Files: `Trove/Views/Shared/Theme/{ThemeTypography,ThemeMetrics,Theme}.swift`,
  `Trove/Views/Items/ItemListView.swift`, `Trove/Views/Wishlist/WishlistView.swift`,
  `TroveTests/TypeGrowthTests.swift` (new), `FontRegistrationTests.swift`, the suites the
  build names, `TroveUITests/TroveUITests.swift`.
  **Verify:** `scripts/verify.sh` green (orchestrator re-runs); G6's mutations recorded;
  the + button's UI test green, run by its own XCTest selector.
  **Done**: every role grows (body 2.9 times at the largest size, total 1.7). Sixteen
  mutations, each alone, each red. 2,120 tests in 265 suites, 0 failures, re-run by
  the orchestrator; the + button's UI test passes with the gutter at 26 and the bottom
  at 24. Until converted: a category's Overview title is heading (T015 gives it title
  once the path wraps); Paid is rowFigure (T012: Paid and Worth now are stat in ink);
  dates and serials draw in the serif until DetailRow and the fields change (T007,
  T008b); the Sell Plan's three-figure card wraps 'ESTIMATED COST' left-aligned
  (T017). Only eyebrow and button ask Inter for one-width digits (body stopped at T004c), because that
  switch also widens its hyphen. G5's 'only those' half still allows the six old faces
  the PDF uses, until T019. Header controls were 35.33 pt tall, not 36.33, until T004c. The motion curve is defined; existing animations take it as
  their screens are converted. No new crash reports.

- [x] **T004c — The review's small notes.**
  `body` stops asking for one-width digits (it draws prose, and the switch widens Inter's
  hyphen). The value slider's median mark and the Overview ruler's lit ticks are `brass`.
  The Sell Plan's figure headers center. The header controls' label padding is one value,
  4.5, so they are 36.33 pt tall again (`018` Decision 17). `tokens.md` and plan §2 catch
  up: `glassLabel`, measured growth, the median's and the wish cost's roles.
  **Verify:** `scripts/verify.sh` green; the one-width-digit mutation re-run on `eyebrow`.
  **Done**: as written; growth corrected to the measured 1.7 and 2.9 times. The digit
  mutation on eyebrow went red. 2,128 tests in 268 suites, 0 failures. No test pins
  the 36.33 pt height or the two brass marks.

- [x] **T005 — Measuring whole screens, and example data.**
  Per plan §6 (hosted screens), §10. `ScreenHost` in `TroveTests`; `-seedLook`; the
  `TROVE_DESTINATION` override.
  **Check first**: put `lineLimit(1)` on a long name inside a hosted `List` and see it
  reported as shortened; the same inside a sheet's content. Record what the recorder
  reports for a field's own text and for its hint: plan §4 expects nothing for either, and
  draws both as `Text` for that reason. If the recorder can't see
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
  **Done**: 33 screens, each at three sizes and in both modes; 12 shorten something
  today and list exactly what, 46 known issues. The recorder sees into a List but not
  across a sheet, so sheets are hosted with their own (plan §6, §11 amended). Ten
  mutations red; an eleventh, the Overview total's scale factor, stayed green because
  the total fits (T015). The seed refuses an on-disk or syncing store. 2,125 tests in
  267 suites, 0 failures; the suite takes 53 s instead of 25. No new crash reports.

- [x] **T005b — The recorder sees squeezed and overflowing text.**
  From Phase 1's review (B1, blocking; N1, N2, N3, N11). A text its neighbor squeezes to no
  width, or wider than the phone, counts as shortened: probe the photo credit's author
  first, then teach `ScreenHost` both cases, each proved by its mutation. A screen's text is
  shown taller at the largest size. `tokens.md`: the downloading row, and what `red` marks.
  The seed's dates hold in any time zone.
  **Verify:** `scripts/verify.sh` green; both mutations recorded; every newly listed text
  under the task that owns it.
  **Done**: the review was right: at the largest size the author keeps all 23 glyphs
  in a width of 0 and the system's flag says it fits. Newly found, all at the largest
  size: the titles Items (T011) and Plans (T017), and the photo credit's author and
  dot (T018b). Three mutations red. No text is wider than the phone today. 2,147 tests
  in 272 suites, 0 failures, 50 known issues. The seed's dates hold in Auckland and
  Honolulu. No new crash reports.

- [x] **T006 — Automatic, and the launch color.**
  Per plan §8; criterion 11. The name, the fallback, the comments that say runs start from
  Dark, and `UILaunchScreen` with `LaunchBackground`. If the built app's plist doesn't
  carry that entry, drop the launch part and amend §8. The picker itself changes in T018a,
  so the UI test looks for "Automatic" and expects it selected.
  Pattern: `AppearanceStore` and its tests; an existing color set in the asset catalog.
  Tests (`AppearanceStoreTests`, `AppearanceChoiceTests`): **G14**, including each saved
  choice surviving. The tests write the literals `"appearanceChoice"`, `"system"`, `"light"`
  and `"dark"`, not `AppearanceStore.defaultsKey`, or a renamed key would move test and code
  together. UI: `testAppearanceControlDefaultsToDarkAndOffersThreeChoices`, renamed
  for the new default.
  Files: `Trove/Models/AppearanceChoice.swift`, `Trove/App/{AppearanceStore,TroveApp}.swift`,
  `Config/Info.plist`, `Trove/Assets.xcassets/LaunchBackground.colorset` (new),
  `TroveTests/{AppearanceStoreTests,AppearanceChoiceTests}.swift`,
  `TroveUITests/TroveUITests.swift`.
  **Verify:** `scripts/verify.sh` green; mutations recorded; `plutil -p` on the built
  app's `Info.plist` shows the launch color.
  **Done**: the launch color reaches the built app. A saved choice survives, its key
  and words typed as literals; five mutation runs red. No other UI test relied on a
  dark start. 2,131 tests in 268 suites, 0 failures; the renamed UI test passes.
  LaunchBackground repeats the page token's two values, with no test tying them.
  README still says System and 'Dark by default' (T022). No new crash reports.

  **Phase 1 closes here — review, then run on.**

## Phase 2 — The shared pieces (**foundational**) · walkthrough: none — pieces used on screens still in their old arrangement; Phase 3 shows them finished

- [x] **T007 — Rows, rules, margin numbers, sections and photo frames. `review: per-task`.**
  Per plan §3; criterion 5. `RuledRow`, `StackingRow` and `WrapLayout`; `DetailSection`,
  `DetailRow` and `DetailProse` in the new form, `isMono` gone; `RowThumbnail`,
  `PhotoCarousel` and `StockPhotoBadge` with the new sizes, the badge in `ink`, "No photos"
  in `onSoft`. `CategoryPathLabel` wraps a deep path through `WrapLayout`; inside the
  sideways chip row it stays on one line.
  Pattern: `DetailSection.swift`; `TitleRowLayout` for a custom `Layout`;
  `TrendArrowRenderTests` for measuring a render.
  Tests: new `RuledRowTests` (**G9**, both modes, with one-, two- and four-digit numbers,
  and at the largest size the number on its own line); `WrapLayout` in 323 pt with one, two
  and three children that don't fit. `StockPhotoBadgeTests`, `RowThumbnailTests` and
  `PhotoCarouselTests` re-pointed.
  Files: `Trove/Views/Shared/{RuledRow,WrapLayout}.swift` (new),
  `Trove/Views/Shared/{DetailSection,RowThumbnail,PhotoCarousel,StockPhotoBadge,CategoryPathLabel}.swift`,
  their callers, `TroveTests/RuledRowTests.swift` (new), the three suites.
  **From T004's review**: `RuledRowTests` shows the drawn margin number taller at the largest size
  than at xxLarge. `PhotoCarousel`'s animation takes the one motion curve.
  **Verify:** `scripts/verify.sh` green (orchestrator re-runs); G9's mutations recorded.
  **Done**: 27 mutations, each alone, each red; three guards were tightened first. The
  drawn margin number grows from xxLarge to the largest size (1: 11.3 to 26.7 pt).
  2,146 tests in 272 suites, 0 failures, 46 known issues, re-run by the orchestrator.
  For the lists: the row needs 26 pt insets, the money column a layout priority and a
  leading edge once stacked, and no Spacer in a StackingRow. Not covered by a test:
  the number hidden from VoiceOver, the row's tap area, the carousel's curve. No new
  crash reports.

- [x] **T007b — The last detail row has no rule.**
  From T007's review (B1, blocking; N1, N3). `DetailRow` takes `isLast`; `WrapLayout` places
  from the width it measured with; the comment and `tokens.md` stop claiming that VoiceOver
  reads a row's position.
  **Verify:** `scripts/verify.sh` green; the mutation (opacity 1 on the last row) red; the
  Wrap layout mutations re-run.
  **Done**: the last row's rule at opacity 1 goes red in both modes; the five Wrap
  layout mutations are red again. No test guards the width WrapLayout places from:
  putting the old line back stays green, since the fault was never seen. No test
  checks which row a page marks last (T012 looks). 2,147 tests in 272 suites, 0
  failures. No new crash reports.

- [x] **T008a — Buttons, chips and the glass controls.**
  Per plan §4, Q10; criteria 2 and 14. `TroveButtonStyle` replaces every spelled-out
  capsule, filled and outlined treatment; `MarketButtons.swift` is deleted. `ChoiceChip`,
  `TrendArrow` and the `SOLD` tag take the new look. `AddButton`, `SideToggle`, `SortMenu`
  and `OverflowMenu` take the new label type, `ink` and `onBrass`; their sizes stay.
  Pattern: `MarketButtons.swift` for one treatment with many callers; `ChoiceChip`.
  Tests: new `ControlSizeTests` (**G16**'s measured half); `NoHardcodedColorsTests` loses
  its exemptions; `ItemListHeaderLayoutTests` and `HeaderControlsWiringTests` re-pointed.
  UI: a tap at the edge of a chip and of an outline button (**G16**).
  Files: `Trove/Views/Shared/TroveButtonStyle.swift` (new),
  `Trove/Views/Market/MarketButtons.swift` (deleted), the shared views named, their
  callers, `Trove/Views/Items/SoldMark.swift`, `TroveTests/ControlSizeTests.swift` (new),
  the suites named, `TroveUITests/TroveUITests.swift`.
  **From T004's review**: G3's scan grows to fills and backgrounds drawn in `ink`, `muted` or their
  old names, with counted exemptions; the `SOLD` tag is drawn in `SoldMark.swift` and in
  `SellPlanView.swift`; `SideToggle` takes the one motion curve, its 0.3 s pin re-pointed;
  the "…" label's width and glyph scale with its height, which grows 3.7 times.
  **Verify:** `scripts/verify.sh` green; G16's mutations recorded; `grep -rn
  "marketFilledChrome\|marketOutlinedChrome" Trove` empty.
  **Done**: five kinds of button in one style; no outline or fill is spelled out
  elsewhere. The tap areas are asked of a real window point by point; the UI test taps
  away from the words. 20 or so mutations, each red; the UI test was rewritten twice,
  because the system forgives a near miss. Outline buttons' words are ink, as in the
  prototype. The wish form's price presets are chips that wrap. The un-valued chip is
  an unchosen chip with brass words (Q8). The sort bars grow more gently than their
  label, or 'Alphabetical' would pass the screen's edge. 2,152 tests in 273 suites, 0
  failures, 52 known issues. No new crash reports.

- [x] **T008b — Fields, search and empty states.**
  Per plan §4, Q12; criteria 8, 9, 12. `FieldStyle`, with its resting text, for every field
  on the four forms and sheets, `CategoryPickerField` and `SearchField`; `SaveCaption`,
  `PhotoPickerField`; `EmptyStateView`, which scrolls when it doesn't fit under a pinned
  header. **No field changes its kind, focus, Return, keyboard, label or identifier.**
  **First**, on the code as it stands: write and pass a UI test that types a name ending in
  a return, sees the keyboard go, saves, and finds the name in the list with no line break.
  It must stay green, unedited, afterwards (**G20**).
  Pattern: `ItemFormView.plainTextField` and its reason for the separate label;
  `CategoryPickerField`'s note on never swapping a focused field.
  Tests: `ScreenFitTests` with the 52-letter name and the longest hints on the item form
  (**G20**), its known issue kept for the rest of the form until T014; `SaveCaptionTests`
  re-pointed. Every existing test that types into a form stays unedited; if one needs an
  edit, stop and report.
  Files: `Trove/Views/Shared/FieldStyle.swift` (new),
  `Trove/Views/Shared/{SearchField,EmptyStateView,SaveCaption,CategoryPickerField,PhotoPickerField}.swift`,
  `Trove/Views/Items/{ItemFormView,SaleFormView}.swift`,
  `Trove/Views/Wishlist/{PurchaseFormView,WishlistFormView}.swift`, the suites named,
  `TroveUITests/TroveUITests.swift`.
  **From T004's review**: `searchFieldHeight` (40) becomes a least height that grows.
  **From T008a**: the photo picker's remove button is 18 pt; its tap area is 44.
  **Verify:** `scripts/verify.sh` green; G20's mutations recorded, saying which test each
  turned red; then `scripts/verify.sh ui`, since it holds every form's behavior.
  **Done**: Every form field, the search field and the empty states are on the new
  line. The resting text wraps, and one field stays in the tree throughout; G20's
  return test was written on the old code and is unedited. Eighteen breaks, every one
  caught; swapping the field on focus can only hang (it held the simulator for six
  hours overnight), so the test's comment warns against it and mutation scripts now
  have a time limit. Open for the Phase 2 review: a pasted amount the field can't read
  shows under the '0' hint until the field is left. 2,160 unit tests, 47 UI tests, 0
  failures.

- [x] **T009 — The keep numerals; the dial goes.**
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
  **Done**: `RatingField` and the rows' `KeepLine`; the dial, its tests and its two
  theme aliases are gone. The five phrases are the spec's; saved numbers unchanged.
  Spoken labels are tested by reading and stepping the real accessibility tree.
  Twenty-one breaks, all red (one was green at first and its test was fixed). Removing
  only `allowsHitTesting` changes nothing, since a sold page's binding is constant
  too. 2,157 unit tests, 48 known issues; the new UI test passes.

- [x] **T010 — The condition numerals and the wishlist's words; the gauge goes.**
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
  **From T008a**: the Condition row's own scroll view answers over 38 pt; it goes with the row.
  **From T009**: `WishlistDetailView`'s comments still compare it to the dial. The rows' spoken
  labels changed, so this task's full UI run is their first check.
  **Verify:** `scripts/verify.sh` green; mutations recorded; then `scripts/verify.sh ui`.
  **Done**: Condition is six numerals in both forms; the wishlist has three chips and
  a word in its row, spoken "Next, 3 of 3". Saved values unchanged, read back from an
  old store. Twenty-two breaks, all red. The purchase UI tests tap a numeral; no other
  UI test needed a change after T009's new row labels. 2,151 unit tests with 48 known
  issues, 48 UI tests, 0 failures.

- [x] **T010b — A pasted amount, and a rating that VoiceOver can't set by accident.** From
  Phase 2's review.
  1. **Blocking**: a paste the amount can't read ("$1,200", "abc") shows under the drawn hint.
     Per plan §4's amendment: one `MoneyField` for the five money fields. The prompt's color
     changes with focus and the view never branches; our words stay laid out and are hidden
     whenever a money field is focused. The caller's label and identifier stay on the
     `TextField`. The comment on `fieldStyle` is corrected.
  2. Measure whether activating a `RatingField` as VoiceOver does changes the rating. If so
     it's a criterion 7 defect: fix it. If not, the guard goes in anyway: a default action
     that does nothing, with a test that `accessibilityActivate()` is true and the value stays.
  3. Measure whether the drawn hint overlaps text still being composed (marked text) in a
     plain field; if so, return options.
  4. Run Xcode's contrast and hit-area audits once on the item form, as a probe, to learn
     early whether clear ink or the 40 pt search field trips T020.
  Tests: the reviewer's three in `FieldStyleTests` (prompt ink through focus on one
  `UITextField`; the paste itself, compared by pixels with a blank hint; the first key).
  **Verify:** `scripts/verify.sh` green; mutations recorded; the UI tests that use money
  fields.
  **Done**: One `MoneyField` for the five money fields; the system draws a focused
  one's prompt, so a paste it can't read shows alone. Activating a rating as VoiceOver
  does changed 1 to 3 (measured with a UI-test touch): it now does nothing, and
  VoiceOver isn't told it's a button. Text being composed doesn't overlap. The
  hit-area audit passes, the 40 pt search field included; the contrast audit read
  `.clear` as black in dark mode, so resting ink is the theme's ink at zero opacity
  and no field is flagged. Nine breaks and one more for the ink, all red. 2,154 unit
  tests, 48 known issues; 17 UI tests.


  **Phase 2 closes here — review, then run on.**

## Phase 3 — The Items list and the item page · walkthrough: the Items list, Owned and Sold, and an item's page, finished in light and dark — the one pause

- [x] **T011 — The Items list, both sides.**
  Per plan §3, §6, Q3, Q6, Q8; criteria 1, 4, 5, 8, 9, 12. `ItemRow`, `SoldItemRow`, the
  header and its restacking, the header inside the list at the accessibility sizes, the
  category chips, all the list's empty states, and the room under the last row (Q11). At the
  accessibility sizes one `List` holds the header and either the rows or the empty state.
  **Its own step**: replace the "No bottom margin, deliberately" comment in `ItemListView`,
  and add a dated note under the "uncapped by any artificial margin" paragraph of
  `specs/001-core-inventory/plan.md`, in the form of the `009` note above it: superseded by
  `025`, because the money now sits where the dial did, and only for the lists with a +
  button.
  **Check first**, with a probe on the simulator: the swipe labels' real color; the color of
  an alert's default button in both modes, filling `AccentColor` if it is system blue; and
  `onMove` with the number in the row: drag the last row to the top and see the right
  order and numbers with no old order painted while it settles.
  Pattern: `RuledRow`; the list's own T029b comment on why a row's structure never
  changes.
  Tests: `ScreenFitTests` for both sides and each empty state (**G8**), known issue
  removed; the header suite, with the controls going under the title when they don't fit;
  `SoldItemRowTests`, `TrendArrowRenderTests`, `ItemListSidesWiringTests` and
  `ReorderWiringTests` re-pointed. The title's first ink column and a row's leading edge
  are compared at the default size. UI (**G19**): scrolled to the end, the last row's bottom
  edge is above the + button's top, at the default and the largest size.
  Files: `Trove/Views/Items/{ItemListView,ItemListHeader,ItemRow,SoldItemRow}.swift`,
  `specs/001-core-inventory/plan.md`, if needed
  `Trove/Assets.xcassets/AccentColor.colorset/Contents.json`, the suites named,
  `TroveUITests/TroveUITests.swift`.
  **From T004's review**: "Alphabetical" in the sort control fits a 375 pt screen at the largest size.
  **From T007's review**: `listRowInsets` top and bottom are 0, and one `contentShape`, not two. The
  money width is measured on the real `ItemRow` (a `¥123,456,789` item at xxxLarge), and
  `StackingRow`'s copy of that test goes. The drag probe takes the last row up, and another
  into last place.
  **From T008a**: the "…" and the glyphs now grow, so at xxxLarge the title "Items" is cut, and
  on the empty list at the largest size the controls overlap it, which the recorder can't see.
  Look at the picture, not only the test.
  **From T009**: at the largest size "+1,500 vs paid" is cut (a known issue to clear).
  `ItemListView` and `SoldItemRow` still mention the dial in comments.
  **Verify:** `scripts/verify.sh` green; mutations recorded; the three probes' results in
  the Done note; `grep -n "025" specs/001-core-inventory/plan.md` shows the note.
  **Done**: Both sides on `RuledRow` and `StackingRow`, the header inside the list at
  the accessibility sizes, the controls under the title when they don't fit, room
  under the last row. Probes: alert buttons are brass; swipe words are the system's
  gray; dragging was broken as planned (7 of 8 wrong) because the row read the view
  model, fixed and guarded (plan §3). Eighteen breaks, all red. 2,159 unit tests,
  known issues 48 to 32; 17 UI tests. The full UI suite passed on Phase 2's final
  commit (48 tests).

- [x] **T012 — The item page.**
  Per plan §3–§5, R1; criteria 1, 4, 6, 8, 9, 12. Photo, title, Worth now and Paid as two
  figures over rules, Keep, Details, Market, Notes, and the sold page with its mark. The
  order stays. `MarketSection` is restyled here, since the page shows it.
  Pattern: `DetailSection`; `design/elements/025-new-look/template.js` lines 89–100.
  Tests: `ScreenFitTests` for an owned, a sold, an un-valued and a full item;
  `SoldStateWiringTests` and `ProvenanceWiringTests` re-pointed.
  Files: `Trove/Views/Items/{ItemDetailView,SoldMark}.swift`,
  `Trove/Views/Market/MarketSection.swift`, the suites named.
  **From Phase 1's review**: host the page of the seed's Leica Noctilux too, the only stock photo with a
  full credit.
  **From T007's review**: the pager dots sit on a small capsule of `page` at 90% with a `rule`
  outline, like the badge, so they show on any photo; `tokens.md` follows, with a render
  test over a black and a white photo. The hosted page shows `DetailRow` stacking.
  **From T008a**: at the largest size "Remove match" beside "Change match…" breaks inside a
  word; the Market section's buttons stack instead.
  **From T009**: at the largest size "$3,850" breaks across two lines in the Worth now cell.
  **From T010**: the Condition row spells `rawValue.capitalized`; use `Condition.title`.
  **Verify:** `scripts/verify.sh` green; mutations recorded.
  **Done**: Two figures over rules, Keep, Details, Market and Notes on the shared
  sections, the sold page's mark, dots on a capsule. Order unchanged. Nineteen breaks;
  six were green at first, the tests were tightened, and all go red. 2,164 unit tests
  (32 known issues) and the full UI suite, 50 tests, 0 failures.

- [x] **T012b — What Phase 3's review found.**
  1. **Blocking**: switching Owned/Sold no longer starts a new list, so the scroll position may
     carry over. Measure first (Owned scrolled to the end, then a Sold side longer than the
     screen: where is its first row?). If it carries over, give the pinned branch's list the side
     as its identity, never the accessibility branch's; a UI test, red without the line.
  2. **Blocking**: `ownedRows` still reads `viewModel.trend(for:)` and `viewModel.canReorder`
     inside the row's closure, against plan §3. Read both once, outside the `ForEach`.
  3. Drag once at the largest size, where the header is a row of the same list, including a drop
     at the very top against the header; the drag UI test covers it if it holds.
  4. Look at a sold loss at xxxLarge: if a name breaks inside a word, the outcome line wraps and
     only the figure keeps its priority.
  5. "Worth now" with its amount, and "Paid" with its amount and difference, are each one spoken
     element, tested on the real accessibility tree.
  6. `ScreenFitTests` hosts the Market section's stale state at the three sizes.
  7. The room under the last row takes the + button's size from `AddButton`, and `tokens.md`'s
     example of the difference reads as the page draws it.
  **Verify:** `scripts/verify.sh` green; mutations recorded; the UI tests that touch the list.
  **Done**: Coming back to Owned opened at Sold's offset (first row at 219 instead of
  297.7), fixed with the side as identity; the other direction was right already.
  Trend and reorder gate read once, outside the rows; nothing goes red if the trend
  read moves back, only the comment holds it. Dragging holds at the largest size. A
  sold loss broke names at xxxLarge; it now wraps. Each figure is one spoken element.
  The Market section's stale state is hosted. 2,167 unit tests, 32 known issues; 17 UI
  tests.

- [x] **T013 — Screenshots for the person. [a `general-purpose` agent with simulator tools]**
  Per plan §10; criterion 15's first half. One dispatch, given only this task.
  On "Trove Look": launch with `-uiTesting -seedLook`; in light, then in dark: Items
  Owned, scrolled to the end, filtered by a chip, with a swipe open; Items Sold; an
  owned item's page, top and bottom; a sold one's; the item form's ratings; a delete alert;
  the Sell Plan with enough selected to cover the cost. Then the Owned list and an item's
  page at one large accessibility size and at the largest. Then **the title at 47**: a build with that one number
  changed, never committed, showing the page of an item with a long name and the Items
  list, in light and dark; the same two at 36 beside them. If the list's title
  is shortened or shrinks to fit there, say so in the caption.
  **Check**: numbers count from 1 and stay right after a sort, a search and a drag; rules
  stop short and the last row has none; tapping a numeral changes the word; nothing is cut
  off or overlapping. A failure goes to the `sdd-implementer` as a diagnosis bundle and is
  logged as a sub-lettered task, before the pause.
  Files: none; images to the scratchpad.
  **Wording question for the person**: the Sell Plan still says "Lowest desire to keep first" and
  "rated 3 or lower on desire to keep", while the control is now headed "Keep".
  **From T011**: at the largest size the Items list's first screen is all header; the first row
  starts at the tab bar (Q6). Show it.
  **Verify:** the pass/fail list and the image paths in the Done note; `git status` clean
  after the 47 pt build.
  **Done**: Nine sheets in `design/elements/025-new-look/checkpoint/`, taken on Trove
  Look 2 with invented items. At 47 the long name takes four lines, "HH" alone on the
  last, and pushes Keep behind the tab bar; at 36, three. "Items" fits at both. Checks
  passed: numbers after a sort, a search and two drags; rules; each side opening at
  its first row; the keep word; alert colors. Seen: the + button covers a row's price
  until you scroll; "f/0.95" can break after the slash; in dark mode the Sell swipe
  keeps the darker brown; "COVERED · 3 OF 5 ITEMS" wraps (T017).

- [x] **T013a — A zero difference takes no color, and "Lowest Keep first".** Asked for at the
  checkpoint (the project's coordinator, 2026-12-23).
  1. "+0 vs paid" is green today. Zero is neither a gain nor a loss: `muted`, everywhere a gain
     or loss is drawn (rows, the item page, sold rows and mark, the Sold totals, the Overview),
     decided in one place, with a test. The words stay as they are.
  2. The Sell Plan's "Lowest desire to keep first" becomes "Lowest Keep first".
  3. Added: the Sell Plan's empty state says "rated Keep 3 or lower"; the sort "Desire" becomes
     "Keep" on Items and "How soon" on the Wishlist. The CSV column,
     the messages naming it and the PDF's label stay.
  No other screen is restyled here.
  **Verify:** `scripts/verify.sh` green; mutations recorded; the UI tests that read either.
  **Done**: `GainOrLoss` decides once; seven places use it, and zero is `muted`.
  Wordings: "Lowest Keep first", "rated Keep 3 or lower", sorts "Keep" and "How soon",
  and two found in a sweep: "Browse your lowest Keep items" and the wish chips' spoken
  name, "How much you want it". Every break red, each place alone. 2,169 unit tests;
  38 known issues, six of them the Wishlist's counted again under a second sort; 7 UI
  tests. The full UI suite, 52 tests, passed on the checkpoint's code before this.

**The amendment, T013b1 to T013i** (plan §14). Each implementer's bundle carries plan §14's parts
named in the task, `style.css` and the prototype pictures named, and the matching checkpoint
picture. **Open the pictures** and compare the values with `style.css` before writing code. No
task touches a sheet, page or form the plan doesn't name; a shared piece changes for everyone at
once, and the screens not converted only have to work and pass.

- [x] **T013b1 — Type and the page title. `review: per-task`, together with T013b2.**
  Per plan §14 D3; criteria 1, 8, 9. `title` 47, `titleLong`, `barTitle`, with all three present
  uses of `title` (`ListTitle`, the item page, the `listTitle` alias) on `titleLong`, so no title
  moves yet; the `.serif(_:)` modifier; `PageTitle`.
  Pattern: `ThemeTypography`; the `eyebrow` modifier; `TitleRowLayout` for a small `Layout`.
  Tests: **G25**, **G26**; `ThemeTests` and `TypeGrowthTests` re-pointed.
  Files: `Trove/Views/Shared/Theme/ThemeTypography.swift`, `Trove/Views/Shared/PageTitle.swift`
  (new), `Trove/Views/Items/{ItemListHeader,ItemDetailView}.swift`, the suites named,
  `design/tokens.md`.
  `design/tokens.md`: the Typography table.
  **From the sign-off**: the title's layout proposes the same height when it places the
  text as when it measured it, or the two passes can pick different sizes.
  **Verify:** `scripts/verify.sh` green; mutations recorded; how many lines the 52-letter name
  takes at 36 on 375 pt, in the Done note.
  **Done**: `SerifRole` and `.serif(_:)` set font, tracking, line height and lift the
  letters inside their line, so the prototype's gaps can be copied as they are: M6
  under its caps line is 19.7 pt here and 19.5 there. The 52-letter name takes three
  lines at 36 on 375 pt, uncut; 4 at xxxLarge, 6 at the largest. Line heights of the
  other roles come from style.css. `barTitle`, `numeral` and `moneyInput` have no
  role: the prototype tracks none of them. Eleven breaks red; placing the title at its
  own measured size stays green, because the taller text never changes the pick. 2,174
  tests, 38 known issues.

- [x] **T013b2 — Colors and drawings. `review: per-task`, together with T013b1.**
  Per plan §14 D1, D2; criteria 1, 2, 8, 9. **First** the probe of G23 on `range` and `case`: is a
  part-strength area its plain blend, in both modes? If not, plan D2's split into template images,
  recorded in the Done note. Then `tile` and `drawing`; the script and its 42 imagesets;
  `GearDrawing` and `GearDrawingView`; `RowThumbnail` at 56 × 42, `PhotoCarousel` at 236 and
  `PhotoPickerField` with their `drawing:` argument, and one argument at each caller (Items, Plans,
  the Wishlist's list, page and form). The tiles' new size and arrangement in a form are T013f's.
  Pattern: `ThemeColors`; `ActionSell.imageset`; `CategoryPathHelper` and its tests for a pure
  helper.
  Tests: **G21** to **G24**; `RowThumbnailTests`, `PhotoCarouselTests`, `PlansWiringTests`'
  thumbnail line, `ContrastTests` and `ThemeTests` re-pointed.
  Files: `Trove/Assets.xcassets/Gear/`, `scripts/gear-drawings.sh`,
  `Trove/Models/GearDrawing.swift`, `Trove/Views/Shared/{GearDrawingView,RowThumbnail,PhotoCarousel,PhotoPickerField}.swift`,
  `Trove/Views/Shared/Theme/{ThemeColors,ThemeMetrics}.swift`, the callers, the suites named,
  `design/tokens.md`.
  `design/tokens.md`: the Colors and Metrics tables; Photo frames.
  **From the sign-off**: a model phrase in the path is skipped when another segment names
  something that isn't a camera. Pairs: "Lenses/Leica M" is `lens`, "Cameras/Leica M" is
  `range`. The empty frame's "No photos" text and spoken label go with the drawing, and
  `PhotoCarouselTests`' check of that text's color is replaced.
  **Verify:** `scripts/verify.sh` green; mutations recorded; `git diff --stat` on
  `design/elements/` empty; a second run of the script changes nothing; `du -sh` of the imagesets in
  the Done note.
  **Done**: the probe failed as written: without `.compositingGroup()` everything but
  the white covers came out solid. With it, part-strength areas match their plain
  blend within 2 per channel, in both modes, so the mask stays and the split isn't
  needed. The script gained a fourth replacement: iOS ignores `stroke-opacity` on an
  inherited stroke, so it writes the stroke beside it. All 42 were rendered in WebKit
  against ours: at most 0.24% of pixels differ. Imagesets are 340K. `RowThumbnail`'s
  unused `side` is gone. The row half of G24 can't go red, since a masked image is
  never a VoiceOver element. All other breaks red. 2,182 tests, 38 known issues.

- [x] **T013c — The shared section, ratings, row pieces and header controls. `review: per-task`.**
  Per plan §14 D4's `SortMenu` and `OverflowMenu`, D6; criteria 4, 5, 7, 8, 9, 14.
  `DetailSection`'s short rule and its right side; `RatingField`'s grid; two-digit numbers;
  `KeepLine`; `ItemRow` and `SoldItemRow`, their second lines muted, with `TrendArrow`; the
  signed currency, and `formattedAsSignedWholeAmount` deleted; plain `SortMenu` and
  `OverflowMenu`. The stock mark is checked on the lower tile. (`SideTabs` and `HeaderBar` are
  T013d's: with them this is more than one run.)
  Pattern: `RuledRow`; `DetailSection`'s own stacking.
  Tests: **G27**, **G28**, **G29**, **G31**'s rows, **G34** for sort and "…"; `RuledRowTests`, `RatingFieldTests`,
  `TrendArrowRenderTests`, `SoldItemRowTests`, `SoldStateWiringTests`' colored list,
  `CurrencyFormattingTests`, `HeaderControlsWiringTests`, `MenuPolicyTests`,
  `ItemListHeaderLayoutTests` re-pointed as plan §14's "Tests this changes" says;
  `ScreenFitTests`' texts. The UI tests that tap a numeral stay unedited.
  Files: `Trove/Views/Shared/{DetailSection,RatingField,RuledRow,TrendArrow,SortMenu,OverflowMenu}.swift`,
  `Trove/Views/Items/{ItemRow,SoldItemRow}.swift`,
  `Trove/Extensions/Int+Currency.swift`, the suites named, `design/{tokens,brief}.md`.
  `design/tokens.md`: Rows; Sections and detail rows; Ratings; Sort picker; the "…" menu; trend
  arrow; stock mark. `design/brief.md`: "System controls, Trove content", which
  says four of Trove's controls wear glass; one does now, and why.
  **Look at**: the Wishlist, Plans, Settings and an item's Market section still lay out, in the
  hosted screens, at all three sizes.
  **From the review of T013b1 and T013b2**, first: `GearDrawing` ranks a category's phrases by
  specific, then nearest the end, then longest, and a name's as now (plan §14 D2, rule 4); the
  new phrases of D2's table; pairs "Photography/Leica M Lenses" `lens`, "Music/Bass guitar
  pedals" `pedal`, "Music/Bass guitar cases" `case`, "Cameras/Point & Shoot" `compact`,
  "Audio/Preamplifiers" `hifi`, "Integrated amplifiers" `hifi`, "Audio/Guitar amplifiers"
  `amp`. One rendered check that a row passes its own category and name (a Lenses row and a
  Cameras row differ; break: `.case` in the row), for the item, sold and wish rows. Try an
  unmasked, unhidden image in `RowThumbnail` against the row half of G24: name it as the break
  if red, delete that half if not. Trim the interim alias comment in `ThemeTypography.swift`
  and the middle sentence of `SerifRole.rise`'s.
  **Verify:** `scripts/verify.sh` green; mutations recorded; `grep -rnE
  "glassEffect|buttonStyle\(\.glass" Trove` finds `AddButton.swift` alone and, until T013d, `SideToggle.swift`.
  **Done**: beside the prototype at 390 pt, the tile, the rules and the row height are
  the same and text is within 1 pt; the money is 2 pt narrower (the static face) and a
  two-line name sits on 18 pt lines, not 19.2. The review's items came first. Of 38
  breaks 35 are red. The row half of G24 is deleted: a row is one combined element, so
  an unhidden image can't show. `contentShape` off a system menu stays green, because
  the system answers over the whole frame; the 44 pt frame off is the real break. The
  page's difference reads '+$900 · +31%' until T013e. 2,174 tests, 38 known issues,
  run twice; eight UI tests.

- [x] **T013d — The Items list.**
  Per plan §14 D4, D5; criteria 5, 8, 9, 12, 14. **First** `SideTabs` and `HeaderBar`, new. Then one
  `List` at every size, `HeaderBar` pinned, everything else in the header row; the summary,
  `PageTitle`, `SideTabs`, search and chips at the plan's gaps; hairline and small title, their
  flags in the observable only the bar reads; the empty state centered under the header; an
  explicit style on every button in the header row. `ItemsListHeader` leaves this screen.
  `SideToggle` is deleted, and `glassLabel` with it: on Plans, `SideTabs` moves from the title's
  row to under it, and nothing else there changes. The rows still never read the view model (plan §3).
  Pattern: this screen's own accessibility branch, which becomes the only one; `SearchField`'s
  rule for a tab line; `ChoiceChip` for `.isSelected`; `prototype/pieces-light.jpg` and
  `pieces2-light.jpg`.
  Tests: **G32**, **G34**'s tabs and bar edges, **G37**, here; `ItemListScreenTests` (a row starts where the title does, the
  search keeps its focus), `ItemListSidesWiringTests`, `PlansWiringTests`,
  `ItemListHeaderLayoutTests`' Items cases. UI: `showSide` and the readings of the switch, its
  callers unedited; `testEachSideOpensAtItsFirstRow`, which asserts inside its loop that each side
  really had scrolled (Phase 3's re-review); `testTheAddButtonKeepsItsSizeAndPlace`;
  **G19** and both drag tests unedited.
  Files: `Trove/Views/Shared/{SideTabs,HeaderBar}.swift` (new),
  `Trove/Views/Items/ItemListView.swift`, `Trove/Views/Plans/PlansView.swift`,
  `Trove/Views/Shared/SideToggle.swift` (deleted), `Trove/Views/Shared/Theme/ThemeTypography.swift`,
  the suites named, `TroveUITests/TroveUITests.swift`, `design/tokens.md`.
  `design/tokens.md`: List header; Side toggle, which becomes Side tabs; `glassLabel`'s row.
  **Check and record**: pull to refresh shows its spinner under the bar; a request from the
  Overview's Sold card lands at the top when the list had been scrolled; the search field stays
  in view while typing as the results shrink.
  **From the sign-off**: the empty state's least height stops at 0. `SearchField`'s header
  comment about the fixed block stops being true here.
  **From T013c and its review**: sort's touch area starts at its word, so the bar adds 12
  inside it. Nothing guards that sort and "…" are `ink` (the root tint is brass): add it to
  the bar's pixel test. At the largest size Plans' controls run off the screen and hide "…":
  check the tabs under the title cure it.
  **Verify:** `scripts/verify.sh` green; the UI tests that open Items or Plans green, by name;
  mutations recorded.
  **Done**: 2,172 unit tests pass (38 known issues). Full UI run 50 of 53: the three
  red tests relied on where the old header was, and pass with the two changes now in
  plan §12. Within about 1 pt of the prototype, light and dark alike; rows start lower
  because search and chips stand where it has groups. The bar is 48 tall, not 44, as
  the prototype draws it. Pull to refresh shows under the solid bar; the Sold card
  lands at the top; the search field stays in view, though the simulator showed no
  software keyboard; Plans shows its … again at the largest size. 33 of 34 mutations
  red. Green: a row reading the view model does not fail
  testADraggedRowStaysWhereItIsDropped, so that rule is unguarded (T013d1).
  PageTitleTests fails now and then, 3 of 12 full runs (T013d1). FieldStyleTests lost
  focus to another suite typing; typing tests now take turns. No crash reports.

- [x] **T013d1 — Two test gaps T013d left.**
  (a) `PageTitleTests.aTitleTakesTheLargerSizeWhereItFits` is red in about one full run in four:
  the title is recorded more than once. Find which it is, the recorder counting one drawing twice
  or the title drawn twice, by instrumenting it, and fix the cause; no assertion about size,
  lines or height weakened. (b) A row that reads the view model turns no drag test red. Try the
  largest-size drag test against that mutation; if it stays green too, say so here and stop.
  Files: `TroveTests/PageTitleTests.swift`, `TroveTests/ScreenHost.swift`.
  **Verify:** four full `scripts/verify.sh` runs green; the title suite's mutations still red.
  **Done**: (a) The recorder's fault, not the app's: a screen can be drawn several
  times within one reading, and each drawing was counted. A drawing whose TextKit line
  is gone, with the same words on another line, is now left out; two copies on screen
  are still both reported (aTextIsCountedOncePerPlaceAndNotPerDrawing, red on the old
  recorder). The natural failure was never caught with logging on; its shape was
  reproduced on demand. Eight mutations red. (b) Green on the largest-size drag test
  too: **no test guards that a row never reads the view model**. Two of the four final
  runs were green; the other two were red only at FieldStyleTests' focus test, whose
  cause T013d misread: UIKit's keyboard connection fails once per run and takes the
  focus (T013d2).

- [x] **T013d2 — The focus test, done first within T013f.**
  `FieldStyleTests.theFieldIsClearAtRestAndIsNeverSwapped` is red in about three full runs in ten.
  UIKit's connection to the simulator's keyboard service fails once in a run and takes the focus
  from whichever field has it. Let that happen before the test starts, or take the focus again
  after it, with no assertion weakened. T013d's `Keyboard` holder answered a cause that was never
  shown; it goes unless something is found that needs it.
  Files: `TroveTests/EmptyStateFitTests.swift`, `TroveTests/FieldStyleTests.swift`.
  **Verify:** six full `scripts/verify.sh` runs with this test green in each; its mutations still red.
  **Done**: In a full run the simulator's keyboard process drops its connection some
  17 to 20 s after the first focus, and the focused field loses it. The test's field
  is now given an inputView, so it never asks for that keyboard and only the app can
  take its focus. The loss showed in both traced full runs before and in none of three
  after; green in six full runs. Four mutations red, one new (the app dropping its own
  focus). The Keyboard holder is gone. No assertion changed.

- [x] **T013e — The item page.**
  Per plan §14 D4's bar, D5's ground, D7; criteria 4, 8, 9, 12, 14. **First** G33's UI test, green on today's page; then
  D4's three steps, in order, stopping at the first that passes; the Done note says which. Then
  the page's order, Find a photo… as a plain text button (D7), `ValueCopy`, the value section, the
  sold page and its pair, one spoken element for each figure.
  Pattern: T013d's bar; `SaleCopy` for a copy type; `prototype/piece-light.jpg`,
  `piece2-light.jpg`.
  Tests: **G30** to **G33**, **G34**'s Back and bar edges;
  `testAChipAndAnOutlineButtonRespondAwayFromTheirWords` on Find on Reverb…; `ItemDetailScreenTests` (the pair's rules on the sold page now),
  `SoldStateWiringTests`' order, `SaleCopyTests`, `ProvenanceWiringTests`, `ScreenFitTests`'
  texts for the owned, un-valued, sold and stock pages, plus one bought for $0.
  Files: `Trove/Views/Items/{ItemDetailView,SoldMark}.swift`, `Trove/Models/{ValueCopy,SaleCopy}.swift`,
  the suites named, `TroveUITests/TroveUITests.swift`, `design/tokens.md`.
  `design/tokens.md`: Item detail; Mark as sold; the Market section's "Button rule" (outlined means
  it fetches), which gains its exception: Find a photo… is a text button, because it belongs to
  the picture above it.
  **If only the third step passes**, go on, and put it on the pause's list.
  **From the sign-off**: the small title's `.principal` view reads the scroll flags
  itself, as `HeaderBar` does.
  **From T013c**: `DetailSection(title:) { … } aside: { … }` is there for the `SOLD` tag.
  **Verify:** `scripts/verify.sh` green; the UI tests that open an item, by name; mutations
  recorded.
  **Done**: D4's third step: the system's back button in its glass circle. Hiding it,
  or the bar, each lost both drags back, at rest and scrolled; for the pause's list.
  2,187 unit tests pass on the iPhone 18 Pro with T013f merged in (38 known issues);
  12 UI tests that open an item pass, five of them again after the merge. 38 of 38
  mutations red. Within 1 pt of the prototype once the taller clock area (12) is
  allowed for, but for the system bar, 54 tall and not 48: the … and small title 2
  low, the hairline 6. The outline-button test taps Not now in Find on Reverb…'s
  notice, since no outline on the page is wide enough to test far from its word. For
  T013h: at the largest size the sale line can break before its dot; an empty category
  draws an empty caps line; the stock credit mixes an italic serif license into sans
  text.

- [x] **T013f — The item form.**
  Per plan §14 D8, §4, §6; criteria 1, 8, 9, 12, 14. The form's own header with Cancel, one Save,
  the rows, the photos. The fields' behavior isn't touched. From T014, done here for this form:
  the price and date stack, the save bar gives a small phone its room at the largest size, the
  gap between a label and its chips is one value (10) on condition and Bought; the × on a photo
  tile asks nothing: if the photo stays until Save, `tokens.md` says so ("Taking a photo off a
  form doesn't ask: nothing is deleted until Save"), and if it goes at once, stop and report;
  `symbol:` unavailable outside `FieldStyle.swift` if nothing else passes it, and one source for
  the currency sign; and one probe, after pasting "abc" in a money field and tapping Save: what
  stays, what is spoken.
  Pattern: `LabelledField`; `ItemDetailView` as converted; `prototype/edit-light.jpg`.
  Tests: **G34**'s Cancel and Add photo, **G35**; `ScreenFitTests` for the form empty, filled and rejected, one
  value rejected in each kind of field; `FieldStyleTests`. The UI tests that type into the form,
  **G20**'s return test among them, stay unedited.
  Files: `Trove/Views/Items/ItemFormView.swift`,
  `Trove/Views/Shared/{FieldStyle,CategoryPickerField,PhotoPickerField,ChoiceChips}.swift`, the
  suites named, `design/tokens.md`.
  `design/tokens.md`: Fields; Photo frames.
  The sale, purchase and wishlist forms keep stacked fields and must pass as they are.
  **Verify:** `scripts/verify.sh` green; the UI tests that open the form, by name; mutations
  recorded.
  **Done**: 2,182 unit tests pass (38 known issues); 18 UI tests that open a form
  pass, the existing ones unedited; 26 of 26 mutations red. Within 0.7 pt of the
  prototype, light and dark. Left by the plan: values start at 154, not 140; money in
  the serif with its sign; other fields. Open for T013h: the drawing's lines at 104
  wide are thinner than the prototype's third weight; with three photos Add photo
  starts at the screen's edge; at the largest size a rejected Save can leave its
  sentence and red rules out of view. A photo's × waits for Save. The abc probe: Price
  paid empties and says Needs a price, unannounced; an optional money field drops it
  silently and saves (for the pause's list). Condition keeps RatingField's gaps, so
  the plan's 10 is Bought's alone. WrapLayout now reports its first baseline. Three
  crash reports (18:25 to 18:29) are the agent's own paste probe, since deleted.

- [x] **T013g — The example pictures.**
  Per plan §14 D9, §10. **First** list every test that reads the seed's photos. Then the four
  drawn forms and who has a photo.
  Pattern: `UITestSeed.drawing`, which they replace.
  Tests: **G36**; every existing `UITestSeedTests` case unedited.
  Files: `Trove/App/UITestSeedPictures.swift` (new), `Trove/App/UITestSeed.swift`,
  `TroveTests/UITestSeedTests.swift`.
  **Verify:** `scripts/verify.sh` green; mutations recorded; the four pictures written to the
  scratchpad as PNG by a temporary test, looked at, and their paths in the Done note.
  **Done**: Six pictures in four forms, 800 × 600, drawn once per launch in 0.87 s;
  looked at whole and at thumbnail size. Only
  theLookSeedHoldsOneOfEverythingAScreenDraws read the seed's photos, and it passes
  unedited. Three mutations red. 2,175 unit tests: one full run green on the iPhone 18
  Pro, one red only at FieldStyleTests' focus test (T013d2). Trove Look 2 can't give a
  green unit run: accessibility is off there, so ten tests that read the spoken
  elements fail with or without this change. Box camera, amp and rangefinder are
  turned slightly to show a side.

- [x] **T013h — Beside the prototype, before any final picture. [a `general-purpose` agent with
  simulator tools]**
  Per plan §14, "the prototype wins"; criteria 5, 8, 15. On "Trove Look", `-uiTesting -seedLook`,
  light then dark. **Before any final photograph**, scale each app screen to the prototype
  picture's width, put the two side by side, and list every difference left in **size, spacing,
  weight and alignment**, with a number for each, measured on the picture:
  the list at rest against `pieces-*.jpg` and scrolled against `pieces2-*.jpg`; the item page's
  top against `piece-*.jpg` and scrolled against `piece2-*.jpg`; the form when editing against
  `edit-*.jpg`. Then the list, page and form on "Trove SE" at the default size, and all three at
  the largest size, for anything cut, overlapping or out of reach. Check too: a swipe back by
  hand, the header as it turns solid, drawings and example pictures at both sizes. If the example
  photos look artificial, fewer of them, not a round of polishing.
  Each difference is marked: a plan "Conflict", meant (say where the plan says so), or wrong.
  The wrong ones go to the `sdd-implementer` as one bundle, logged as a sub-lettered task, and
  the agent then looks again at those points only. At most two rounds; what is left goes on the
  pause's list.
  Files: none; images to the scratchpad.
  **From the review of T013b2**: scroll a list of 200 or more items without photos and measure
  dropped frames; if it stutters, one rendered image is kept per drawing, mode and size.
  **Verify:** the difference list with its marks in the Done note; no "wrong" left unexplained.
  **Done**: In two passes on the build of 0acd096. Beside the prototype: the three
  screens hold together as it does; colors match; six small differences and three open
  points, decided in plan §14 D10 (T013h1). Agreed differences: the glass back circle,
  the clock area, the tab bar and +, weights, the 112 label column. Small phone and
  largest size: three things wrong, a refused Save that shows nothing, a minus sign
  apart from its figure, and notes that lose their paragraphs (D11, T013h2); the rest
  on the pause's list or left. 240 drawn rows at 60 Hz in Release: 0.3 to 0.7 % of
  frames dropped against 0.1 to 0.3 % for plain color, 1.2 ms more a frame; no kept
  image needed, though a 120 Hz phone is worth one fast scroll. Back by the left edge
  works; the header turns solid with no flash; the example photos read well small, a
  little like renders at full width. No new crash reports.

- [x] **T013h1 — What the comparison beside the prototype found.**
  Per plan §14 D10. The fade above the tab bar on the Items list and the item page; the small
  "Find on Reverb…"; the chosen chip's weight; true half circles; the name's line pitch; the stock
  photo's credit.
  Pattern: `HeaderBar`'s ground for the fade; `TroveButtonStyle`'s `.small`.
  Tests: **G38** to **G43**; **G19** tightened. **First** confirm on the simulator where the tab
  bar's top edge is.
  Files: a new shared modifier for the fade, `Trove/Views/Items/{ItemListView,ItemDetailView}.swift`,
  `Trove/Views/Shared/{TroveButtonStyle,ChoiceChips,PhotoCarousel}.swift`, the row's name, the
  market section, `Theme/ThemeTypography.swift`, their suites, `TroveUITests.swift`,
  `design/tokens.md`.
  **Verify:** `scripts/verify.sh` green; the UI tests touched, by name; mutations recorded;
  pictures of the list, the page and the credit looked at beside the prototype.
  **Done**: 2,193 unit tests pass (38 known issues) and 16 UI tests, by name. The
  bar's top is level with the safe-area edge, 791 of 874. A tap 14 above the bar,
  inside the fade, opens the row. 25 of 25 mutations red; two corner ones were green
  until G41 measured along each row. A second line adds 19.0; chosen chips are 0.3 to
  1.3 wider. The credit's arrow takes 1.5 of space, not 4, since the symbol has its
  own margin: 4.3 is seen. G43 replaces three source scans of the arrow with a render
  test. No automated test: the keyboard not lifting the fade (seen in pictures) and a
  real tap on the credit's link (done once by hand). For Phase 4: .tabBarFade() goes
  before the + button; Refresh and Use as my value become small; the other lists'
  names take the 0.9; the picker's compact credit.

- [x] **T013h2 — A refused Save that shows, notes that keep their lines, and a minus sign.**
  Per plan §14 D11, from T013h's look at the largest size. The Notes fix was asked for by the
  project's coordinator on 2026-12-24, as part of matching the prototype's notes area.
  Pattern: `WishlistFormView`'s Notes; `SaveCaption`; an injected protocol for the announcer.
  Tests: **G44** to **G48**; G20's return test and the UI tests that type into the forms unedited.
  Files: `Trove/Views/Items/{ItemFormView,SaleFormView}.swift`,
  `Trove/ViewModels/ItemFormViewModel.swift`, `Trove/Views/Shared/{FieldStyle,SaveCaption}.swift`,
  the money text that carries the sign, their suites, `TroveUITests.swift`, `design/tokens.md`.
  **Verify:** `scripts/verify.sh` green; the UI tests that type into the item and sale forms, by
  name; mutations recorded.
  **Done**: 2,206 unit tests pass on the iPhone 18 Pro with T013h3 merged in (38 known
  issues). Each fault was reproduced first: a three-paragraph note opened as one line
  and saved so after one word; the refused Save's sentence stood at y 1010 with Save
  at 344; a line could break after the minus. All three gone. A growing note also slid
  its cursor behind Save, a plain system field's behavior; the form now follows it
  (G50). defaultScrollAnchor alone held only at the normal size. 30 mutations red. Not
  tested: VoiceOver by ear. For Phase 4: .refusable and keepsNotesInView/staysInView
  are ready for the other forms, and the wishlist's Notes still goes behind its Save;
  the marking logic is in ItemFormViewModel until a second form needs it. Found, not
  from this spec: when the store refuses a save the item form shows nothing, since
  saveFailureMessage is never drawn. A + can still part from its figure.

- [x] **T013h3 — What the independent review found.**
  Per plan §14 D12. **First** show the fault with one tap in the form's margin.
  Pattern: `ChipScroll(inset:)` on the lists; `RuledRow`'s callers for a rows view.
  Tests: **G49**; the drag tests and G19 unedited; the comments at `testADraggedRowStaysWhereItIsDropped`
  and the one that calls the header pinned at every other size corrected.
  Files: `Trove/Views/Shared/{CategoryPickerField,PhotoPickerField}.swift`,
  `Trove/Views/Items/{ItemListView,ItemRow,SoldItemRow,SoldMark}.swift` and new files for what moves,
  `Trove/Models/SaleCopy.swift`, their suites, `TroveUITests.swift`, `design/tokens.md`.
  **Verify:** `scripts/verify.sh` green; the UI tests touched, by name; mutations recorded.
  **Done**: 2,195 unit tests pass (38 known issues) and 11 UI tests, by name. The
  fault was real: a tap 13 pt from the edge on a photo's × left three photos, at both
  sizes; the chips failed the same way with the old row put back. OwnedRows and
  SoldRows get rows and closures, never the view model. Add photo starts where the
  values do, within 0.5. All mutations red. Four wiring and ground suites re-pointed
  with the same claims. The sold row takes the item's currency as the page does. For
  Phase 4: copy OwnedRows, RowName and ruledRowInsets; the PDF export still writes a
  sale's outcome in USD (ExportSchema, about line 274); the two picker fields stand
  exactly one gutter from the edge.

- [x] **T013h4 — A refused Save isn't pulled back to the note.**
  The re-review's one blocker. Per plan §14 D11. **First** show it: normal size, cursor in Notes,
  Price empty, year "12", Save. Tests: **G51**. Files: `Trove/Views/Shared/FieldStyle.swift`,
  `TroveUITests.swift`.
  **Verify:** `scripts/verify.sh` green; G45, G50 and G51 green; the mutation red.
  **Done**: The fault was real at the default size: a second after Save the price
  stood 705 above the top of the screen. A note is now shown again only when the form
  has lost 150 pt or more, which the keyboard takes and a second line of the sentence
  doesn't: a difference told by size, since SwiftUI gives a scroll view no keyboard
  height. G51 red on the old trigger. 2,206 unit tests pass on the iPhone 18 Pro (38
  known issues). Untested: a Save within about half a second of tapping into the note.
  On Trove SE alone the credit's arrow measures 4.67 from its word against the test's
  4.5.

- [x] **T013i — Independent review, the final sheets, and the pause. [three dispatches, in order]**
  **(a) Review** (`skeptical-reviewer`): the diff since T013a, plan §14, the amendment and its
  criteria, **and the pictures**. The reviewer opens T013h's app pictures and the prototype's and
  makes the same comparison itself, before reading T013h's list, then says what that list missed.
  A visual difference no plan line explains is blocking. One review and at most one re-review; a
  changed screen is photographed again for it.
  **(b) Final sheets** (`general-purpose`, simulator tools), app left and prototype right at one
  width: the list; the item page's top; the page scrolled; the form; each light and dark; and one
  large accessibility size of the list and the page. Files to
  `design/elements/025-new-look/checkpoint/`, numbered on from 10, invented data only.
  **(c)** `scripts/verify.sh ui` in full on the final commit, and the crash check.
  **Verify:** the reviewer's sign-off; the sheets listed; the UI suite's count and 0 failures.
  **Done**: (a) The reviewer judged the pictures first: the list and page have the
  prototype's cohesion, the form is close. Two blockers, fixed in T013h3; the
  re-review confirmed them and found one new, fixed in T013h4 and shown by G51 red and
  then green, with no third round, as the cap says. (b) Sheets 11 to 18. (c) The full
  UI suite on 09c70a4: 60 of 60, in two halves on two simulators; the unit suite 2,206
  with 38 known issues. No new crash reports since the three of 18:25 to 18:29, which
  were a probe's. **Paused for the person, 2026-12-23.**

  **Phase 3 closes here — PAUSE.** The person gets the final sheets, and what to try: the Items
  list scrolled down and back, Owned and Sold, an item's page and a sold one's, editing and
  adding an item. What to ask: is this the look you saw in the prototype, in both modes, and
  shall the other screens follow it? Pointed out to them, in plain words:
  - the search field and the category chips now scroll away with the title; only sort and "…"
    stay at the top;
  - an item's page no longer shows the percentage, only the amount;
  - adding an item keeps photos under More details, while editing shows them first;
  - a sold item's page leads with the sale price;
  - condition is still set in the form, not on the page;
  - the + button covers a row's price until stage 3 gives it its new place;
  - "+$0 vs paid" in the list, where the page says "No change": keep the words?
  - from T013h, at the largest size only: a caps line or sale line can break beside its "·", and
    Cancel scrolls away with the form's title;
  - letters pasted into an optional money field are dropped without a word when saving, leave
    it, or say so?
  - the back button, if it kept its glass circle, and why; anything T013h left;
  - already told at the first look, and unchanged: the Sell Plan's green, brass for "un-valued",
    the system's gray swipe words in light mode, room under the last row, a long name sliding
    while you type.
  Their findings are logged as sub-lettered tasks and applied to the shared pieces before
  Phase 4.

- [x] **T013j — "No change" in the list, and an unreadable price refuses the Save.**
  Per plan §14 D13. Asked for by the project's coordinator on 2026-12-24, during the pause; the
  person's verdict on the look is still open, and Phase 4 waits for it.
  Pattern: `ValueCopy` for the rule; `ItemFormViewModel`'s refusals and `MoneyField`.
  Tests: **G52**, **G53**; the row's words, seen and spoken.
  **Verify:** `scripts/verify.sh` green; the UI tests that type a price, by name; mutations recorded.
  **Done**: 2,212 unit tests pass (38 known issues) and 16 UI tests that type a price
  or a note, by name; the full UI suite last ran on 09c70a4, before this. Words:
  "Needs a price in numbers only", "Needs a value in numbers only", "No change".
  Reproduced first: abc in Current value vanished at the next redraw, and Save then
  erased the $300 already stored. The field now hands the view model an amount or the
  text it couldn't read. 17 of 17 mutations red. A figure with a sign before it,
  $1,200, is still not read, as before, but now says so; reading it is a product
  choice. The sale, purchase and wishlist forms run the old path until T014 and T016.

## Phase 4 — Every other screen, and the PDF · walkthrough: none — the same look the person has just approved, on the rest of the app; they try it all before the merge

- [x] **T014a — Words in the tab bar.** (spec amendment, 2026-12-24)
  Per plan §14 D14; criteria 1, 2, 3, 8, 9, 14, 16. Probed and decided 2026-12-24; the probe's
  `fallback.diff` is the start.
  Know first: the probe passes an optional id to `scrollTo`, which may be why the Wishlist and Plans
  weren't seen to scroll. Keep four literal `Tab(` closures with each root's `…View(` inside
  (`MenuPolicyTests`, `SettingsWiringTests` find roots by them). `TabBarFadeTests` hosts its content with
  `.roomForTabBar()` and no bar, the bar's top at the height less 83. With a search open on Items, the last
  row still scrolls clear of the keyboard; else only the bar ignores the keyboard. The + button
  doesn't jump at launch.
  Tests: **G54–G56, G58**; `TabIconTests` comments only; the three `app.tabBars` lookups become one
  helper, their assertions unchanged; no test that taps a tab changes.
  Files: `Trove/App/{ContentView,WordTabBar}.swift`, `Trove/ViewModels/AppRouter.swift`; for the push, the
  return to top and stale comments only: `DashboardView`, `ItemListView`, `WishlistView`,
  `WishlistDetailView`, `PlansView`; `TroveTests/{WordTabBarTests,AppRouterTests,TabBarFadeTests,TabIconTests}.swift`,
  `TroveUITests/TroveUITests.swift`; `design/{tokens,brief}.md`. README lines 166 and 224 wait for the close-out.
  **Verify:** `scripts/verify.sh` green; mutations recorded; the UI tests that switch tabs.
  **Done**: WordTabBar over the system TabView, its own bar hidden; every push through
  tabDestination; the current tab goes back, then to the top, on all four. The room is
  read with a GeometryReader, so the + button has no wrong first frame (untested). 20
  mutations red. On Trove Look 2,217 unit and all 66 UI tests pass; with the Overview
  merged in, 2,248 unit and seven UI tests; no crash reports. scrollUntilHittable now
  also scrolls when an element's middle is under the bar: the system's bar was opaque
  to XCUITest, ours isn't. Not guarded: the 46 pt touch height. For T020:
  EmptyStateView's 'tab icons' comment is stale; the audit flagged the four words'
  contrast, which G56 measures as passing.

- [x] **T014 — The sale sheet and the purchase sheet.** (§14: the item form is T013f.)
  Per plan §14 D8, §4, §6; criteria 1, 8, 9, 12, 14. Both take the item form's arrangement: their
  own header with Cancel, `.beside` fields, one main button at the bottom whose sentence scrolls
  at the accessibility sizes. The fields' behavior isn't touched.
  Pattern: `ItemFormView` as converted.
  Tests: `ScreenFitTests` for the two, empty, filled and rejected; `SaleFormWiringTests`
  and `WishlistPurchaseWiringTests` re-pointed.
  Files: `Trove/Views/Items/SaleFormView.swift`,
  `Trove/Views/Wishlist/PurchaseFormView.swift`, the suites named.
  **From T008b**, at the largest size: the sale sheet's navigation title disappears; the form's own
  header replaces it.
  **From T010**: Mark as bought opens at half height and the condition numerals are just below
  the edge, so setting it takes a swipe (the chips used to fit): make them show as it opens. At
  the largest size "PURCHASE" breaks inside the word in both paired labels. One overlong
  comment line above `boughtField`.
  **Verify:** `scripts/verify.sh` green; mutations recorded.
  **From T013i's reviews**: when the store refuses a save, the form's caption goes back to "Saves
  to your library…" and nothing says it failed (`saveFailureMessage` is never drawn, in the item
  and wishlist forms; older than this spec). Draw and speak it with the pieces of §14 D11.
  **From the amendment of 2026-12-24**: D15 is built here first, in `MoneyEntry` for every form that
  uses it, the item form included, then the sale and purchase forms take `entry:`; criterion 17, G57.
  Not here: the PDF writes a sale's outcome in USD whatever the item's currency, which only an
  imported file can set. It gets its own fix; criterion 13 keeps the PDF as it is.
  **Done**: Both sheets take the item form's arrangement.
  `MoneyEntryFormat(currencyCode:)` reads D15's figures; `SaveRefusals` holds the
  marking for three forms. A refused store keeps the sheet open, says 'Couldn't save.
  Nothing was changed.' and the reason, and rolls back; the alert that came after the
  sheet closed is gone from the four purchase hosts. The purchase sheet has Cancel and
  no title (T012a's decision) and opens at full height, so the condition numerals
  show; the sale sheet is full height at the accessibility sizes. 65 mutations red.
  2,234 unit tests pass, 38 known issues; 25 form UI tests pass; no crash reports. Not
  covered: the sale and purchase hosts' own catch, except by source scans, since no
  test store refuses. For T016: the wish form takes entry, SaveRefusals and a rollback
  in save(), then MoneyField's amount goes; share the scroll and save-bar layout, now
  in three forms.

- [x] **T015 — The Overview.**
  Per plan §1 (the category bar), §2 (`total`), Q3, Q6, Q8; criteria 1, 2, 4, 8, 9, 12. The
  wordmark in `heading`, a category's title in `title` with a deep path wrapping, the total,
  the value bar, the market line, Spent and Gain, the un-valued callout, Sold, Plans, the
  breakdown, and the empty Overview.
  Pattern: T012.
  Tests: `ScreenFitTests` for full, scoped to a three-part category, and empty, with a total
  of ten characters; `DashboardWiringTests` only if it names a color.
  Files: `Trove/Views/Dashboard/{DashboardView,SoldCard,PlansCard,ValueRuler}.swift`, the
  suites named.
  **From §14**: figures take `.serif(_:)`; Spent and Gain take the sold page's pair, with 13 pt
  sentence-case labels; a category's title is a `PageTitle`; the order control becomes plain as
  `SortMenu` is, and the page takes `HeaderBar` or, on a scoped page, the item page's bar.
  **From T004's review**: the wordmark's tracking scales; the market line stops asking the italic
  for a weight it doesn't have.
  From T005: "BY CATEGORY" breaks inside the word at the largest size, which the recorder
  can't see; the total's scale factor has no guard, so the test uses a six-digit total.
  **From T007's review**: a category path's arrow doesn't start a line, if that can be had simply.
  **Verify:** `scripts/verify.sh` green; mutations recorded.
  **Done**: In the order and at the sizes of the prototype's home: caps line, 47 pt
  title, 58 pt total, value bar, Spent and Gain, the callout, Sold, Sell plans, By
  category; only the bar stays put. The wordmark is a PageTitle, 'Trove' in mixed case
  as the prototype's titles are, not Q3's tracked heading. New OnwardArrow and
  MenuWord. 28 of 30 mutations red; the other two claims dropped. 2,243 unit tests
  pass, 34 known issues; eight UI tests pass; no crash reports. At the largest size on
  375 pt a path's arrow starts a line ('Photography' leaves it no room). Left: '1 item
  not yet valued / They're left out' disagrees in number (older copy; T020). For the
  merge with T014a: its UI test waits for 'TROVE'. For T019: the old Overview aliases
  go.

- [x] **T016 — The wishlist: list, page and form.**
  Per plan §3–§5, Q6, Q11; criteria 1, 5, 8, 9, 12. The list as T011's, its shared scroll
  container and the room under the last row included, with `WishlistView`'s "No bottom
  margin" comment replaced; the page and form as T013e's and T013f's.
  **From §14**: `HeaderBar`, `PageTitle` and a header that scrolls with the rows, as Items; the
  page's order, title and bar as the item page's; the wish's tile is outlined in `rule` on the
  page's own color with the drawing at 0.72, in the row and on the page; the row's line is
  "Lenses, Someday"; the form sets `.beside` and gets its own header, and then `LabelledField`'s
  stacked kind goes, except for Notes.
  Pattern: `ItemListView`, `ItemDetailView`, `ItemFormView` as converted.
  **From the amendment of 2026-12-24**: the wish form's money takes `entry:` and the refusal (D15,
  criterion 17), and `LabelledField`'s `amount` kind goes with its last caller.
  Tests: `ScreenFitTests` for the three and the empty list; the wiring suites that name a
  color. UI: **G19** on the Wishlist, both sizes.
  Files: `Trove/Views/Wishlist/{WishlistView,WishlistDetailView,WishlistFormView}.swift`,
  the suites named, `TroveUITests/TroveUITests.swift`.
  **From T007's review**: the page's last detail row, whichever fields are empty, has no rule.
  **From T008a**: check the title isn't overlapped by its controls at the largest size.
  **From T010**: at the largest size the wishlist row stays side by side, so "Photography" and
  "Someday" break inside the word and the cost is cut.
  **From T011**: never read the view model inside a row's closure (plan §3); share
  `roomForAddButton`, private to `ItemListView`; controls wrap under a wide sort label.
  **From T012**: "Use as estimated cost" wraps beside Refresh at the default size, so the pair's
  heights differ; the page's title takes the item page's 1.1 line height. A category path can
  start a line with its dot at the largest size: fix it once, in the shared piece. (§14: the line
  height is 1.02, and comes with `PageTitle`.)
  **From T012b**: read `canReorder` once too, and change its spelling in `ReorderWiringTests`.
  **From T013a**: at the largest size "How soon" and "Alphabetical" wrap inside the sort button.
  Check whether T013c's plain word settled it.
  **Verify:** `scripts/verify.sh` green; mutations recorded.
  **Done**: The list, page and form follow the prototype. Items and the Wishlist share
  `TabList`, the four forms share `FormLayout`, and both pages share `DetailTitle`.
  The wanted tile is outlined. The form's cost takes `entry:`, with the refusal and
  rollback of the other forms. Year keeps its rule at rest, since an empty one showed
  nothing to tap. The sort word may shrink to 0.7 on every screen, because
  "Alphabetical" broke inside the word on a small phone at the largest size; the
  market section's small buttons sit side by side on the item page too. A row shows no
  note, and the page no Category row. A source scan in `TrendArrowRenderTests` was
  replaced by a reading of the real row. 2,261 tests pass, 22 known issues; 57 of 66
  UI tests; 47 mutations red. Differs from the prototype: no pair of figures, groups
  with totals, price history or bottom dock; "What do you want" takes two lines. T017:
  `TabList` builds its content in the screen's own body on purpose. The Sold side at
  the default size still doesn't fill G19's screen.

- [x] **T017 — Plans and the Sell Plan.**
  Per plan §3, §4, §6, Q6; criteria 1, 4, 5, 8, 9, 12. The Plans list, both sides; the
  Sell Plan's figures, candidate rows, sold rows, record and empty states. At the
  accessibility sizes both screens' headers sit in one scroll container with what is under
  them, the Sell Plan's name, figures and section header included. The row keeps
  its two tap areas. The checkbox is 24 pt, brass, with a check, so it doesn't rest on
  color.
  **From §14**: Plans takes `HeaderBar`, `PageTitle` and one list, as Items; with the Wishlist
  already converted, `TitleRowLayout`, `ItemsListHeader`, `ListTitle` and what is left of
  `ItemListHeaderLayoutTests` are deleted here. The Sell Plan's bar and title follow the item
  page's, and its rows the 56 × 42 tile. It keeps its system bar and `navigationTitle` whichever of
  D4's steps the item page took: the UI suite finds the screen by them.
  Pattern: `RuledRow`; the row's own two-target comment.
  Tests: `ScreenFitTests` for both sides, a plan with two and three figures, a record and
  the empty ones; `SellPlanMarketLinesTests`, `SellPlanWiringTests` and `PlansWiringTests`
  re-pointed; the UI test that taps an empty part of a row stays unedited. UI: scrolled to
  the end, each screen's last row is wholly above the tab bar; if Plans' isn't, it gets a
  margin for the tab bar alone and its comment changes.
  Files: `Trove/Views/Plans/PlansView.swift`, `Trove/Views/Wishlist/SellPlanView.swift`,
  `Trove/Views/Market/SellPlanMarketLines.swift`, the suites named,
  `TroveUITests/TroveUITests.swift`.
  **From T004's review**: the checkbox is a full circle, radius 12, its check in `onBrass`; record it in
  `tokens.md`. The figures don't change height when a plan becomes covered. The Selected
  cell is one VoiceOver element, as Sold is. `ScreenFitTests` finds "Covered" drawn.
  **From Phase 1's review**: host Plans' Completed side, and take its line out of plan §11.
  **From T007's review**: every Sell Plan row is numbered, candidates included: criterion 5 says list
  rows, and the spec wins over the prototype. If nothing then passes no number, `RuledRow`
  takes an `Int`. Check the stacked figures don't squeeze the name.
  **From T008a**: at xxxLarge a sold row's date and "$1,400 on Reverb" are cut, and so is the
  title "Plans". "Mark as sold…" still has its own drawing.
  **From T009**: at the largest size the Sell Plan row's text column is so narrow that
  "Headphones" breaks mid-word; the recorder can't see it, so look at the picture. The two
  "desire to keep" phrases wait for the person's answer at T013.
  **From T011**: never read the view model inside a row's closure (plan §3). At the largest size
  Plans' controls run off the right edge and "…" can't be reached: `WrapLayout`, no `fixedSize`.
  **From T012b**, changed by §14: Plans' header scrolls with its rows, so its list needs no
  identity by side. Test that each side opens at its first row, both ways, as on Items.
  **From T013**: "COVERED · 3 OF 5 ITEMS" wraps at the default size and unbalances the card.
  **Verify:** `scripts/verify.sh` green; mutations recorded.
  **Done**: Plans takes `TabList`, `HeaderBar` and `SideTabs`; the Sell Plan is one
  scrolling page with only its bar pinned, two 36 pt figures or three at 23, and
  numbered candidates with a 24 pt checkbox. `RowName` keeps a short slashed part
  (f/2.8) together on every row. `ItemListHeader.swift` and its tests are deleted.
  `ScreenFitTests`' known-issue list is empty and its mechanism gone. Plans' last row
  ends 48 above the bar. Plans has a caps line, "3 ACTIVE". 2,274 tests pass with no
  known issues; 22 UI tests; 48 of 49 mutations red, the last claimed by no guard.
  Differs from the prototype: no fund bar or "under the goal" (the spec forbids
  framing a shortfall), no "Open the wish", "Add pieces", eBay or "New plan", Buy and
  Delete as words, rules between candidates, no money on the Plans list.

- [x] **T018a — Settings and the import review.**
  Per plan §4, §6, Q9; criteria 1, 8, 9, 12, 14. The appearance as three chips in the same
  row; destructive rows in `red`; the review's `Ink` roles on the new colors.
  Pattern: `SettingsActionRow`; `ImportReviewView.ink`; T008a's chips.
  Tests: `ScreenFitTests` for both; `SettingsWiringTests` and the review's contrast suite
  re-pointed; `MenuPolicyTests`' header comment names the exception, its tests unedited. UI:
  the appearance test taps chips and checks the choice survives closing Settings.
  Files: `Trove/Views/Settings/SettingsView.swift`,
  `Trove/Views/Shared/ImportReviewView.swift`, the suites named,
  `TroveUITests/TroveUITests.swift`.
  **From §14**: the bar's buttons are plain (`.sharedBackgroundVisibility(.hidden)`), `ink`, or
  `brass` for the one that confirms; solid ground with a hairline once scrolled; the small title in
  `barTitle`. Both screens keep `navigationTitle`: the UI suite finds them by it.
  **From T004's review**: `SettingsWiringTests`' check for `theme.colors.red` can't fail as written;
  it expects exactly two uses. From T006: its list of words the
  view may not type gains "Automatic"; the UI test finds the picker as a segmented control.
  **Verify:** `scripts/verify.sh` green; mutations recorded.
  **Done**: Settings on raise: 47 pt title, plain Done, solid bar once scrolled, the
  appearance as three chips, ruled rows, red delete rows, iCloud's state in italic on
  its rule. The review on page: a 2 pt full rule between sections and a 1 pt short one
  between items, as the person asked on 2026-12-22, and changes laid out like the
  forms. 25 mutations red. 2,246 unit tests pass, 34 known issues; eight UI tests; no
  crash reports. Left from the prototype: no italic line under a row's name (we have
  no such words), Export and Templates stay two sections, three delete rows. For T021:
  a word in the system bar needs fixedSize and its padding; look at other widths. The
  pinned notice is about 320 pt at the largest size. Committed pictures leave out
  Settings' About, which shows an address.

- [x] **T018b — The market and photo sheets.**
  Per plan §4, §6; criteria 1, 8, 9, 12, 14. The market match, notice, fetching and value
  steps with the slider; the photo notice and picker, with its credit. Sheets at a medium
  height scroll.
  Pattern: T012's `MarketSection`; T008a's buttons.
  Tests: `ScreenFitTests` for each step, over the existing fakes; `MarketWiringTests` and
  `MarketValueSliderTests` re-pointed.
  Files: `Trove/Views/Market/{MarketMatchView,MarketNoticeView,MarketFetchingView,MarketValueStepView,MarketValueSlider}.swift`,
  `Trove/Views/Photos/*`, `Trove/Views/Shared/StockPhotoCredit.swift`, the suites named.
  **From §14**: the bars as T018a's, plain buttons, solid ground, hairline, title in `barTitle`.
  After this, glass is left on the + button and the tab bar alone.
  **From T004's review**: the slider's label row, caption tracking and height grow with its text.
  **From T012**: the credit mixes Inter with an italic license, and its arrow touches "Commons".
  **Verify:** `scripts/verify.sh` green; mutations recorded.
  **Done**: Both notices, the fetching step and the value step share `SheetStep`
  (serif title, scrolling content, buttons pinned at the foot, scrolling with the text
  at the accessibility sizes); both pickers share `SearchSheet` (the item form's
  header, not a system bar, since that is the prototype's sheet). `StatusLine`
  replaces two copies. Candidate photos are 56 by 42, the photo grid is 4:3 and one
  column at the accessibility sizes. The value step now scrolls, and a scroll begun on
  the slider changed the amount, so a drag starts after 15 pt and a tap still sets it;
  one new UI test. 2,257 tests pass, 28 known issues; 4 UI tests; 22 mutations red.
  Differs from the prototype: Cancel is a word, two buttons stay at the foot, no 54 pt
  figure with minus and plus, no margin numbers or right-hand price in Reverb's
  results. Search, results, failed and fetching steps were seen only as hosted renders
  with invented pictures: T021 looks at real results once, and tries the slider. T020:
  `SearchField` breaks a long word beside its clear button at the largest size; an "On
  Reverb" line can end in a dot when it wraps.

- [x] **T019 — The PDF, and everything old leaves.**
  **Run as two halves (2026-12-24)**: T019a, the PDF alone, beside T016, since it shares no
  file with a screen; T019, everything else below, after T017.
  **T019a done (2026-12-24)**: G17 holds all 211 recorded lines of the invented example. Inter is
  6.2% wider than the old face and moved rows across pages, so a decision review tracked it by
  −2.5% in the PDF alone (plan §9). 2,258 tests pass, 28 known issues; 3 mutations red. A
  category path that wraps is 1 pt taller than before. Left for T019: the six font files and
  their plist lines, `FontFamily`, and two comments in `ThemeTypography.swift`.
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
  **From T004's review**: `grep -rnE "\.snappy|\.smooth" Trove/Views` is empty, and every
  `.system(size:` left is explained.
  **From Phase 1's review**: a `ThemeTests` case compares the `LaunchBackground` color with `page` in
  both modes.
  **From Phase 2's review**: a button kind still without a caller (`.danger`, `.small`) is deleted
  here with its `ControlSizeTests` rows. `noTextColorIsAFill` misses a color inside an `if` in a
  `.background { }` block.
  **From T011**: `SoldStateWiringTests` accepts the old or the new green name until the aliases go.
  **From T013a**: `isLoss` on `SaleOutcome` and `SaleTotals` is used only by tests now.
  **Verify:** `scripts/verify.sh` green; mutations recorded; `grep -rnE
  "Archivo|Plex|accent(Brass|Moss)|textPrimary|monoLabel|extrudedPlate|surfaceInset" Trove
  Config` empty; then `scripts/verify.sh ui`.
  **Done**: Every old alias, the six old font files and their plist lines,
  `ExtrudedPlate.swift`, `FontFamily`, the `.danger` button and the test-only `isLoss`
  are gone; the app is about 1.2 MB smaller and ships seven faces. `.small` stays,
  with callers. `theLaunchScreenIsThePage` is new, and `noTextColorIsAFill` sees a
  color under an `if`. `SaleOutcomeTests`, which §12 lists as untouched, lost its
  `isLoss` checks, as Phase 3's note asked; `GainOrLossTests` holds the zero boundary.
  2,274 tests pass; every mutation red. The full UI suite runs once T020 is in, on the
  combined commit. Close-out: the README names an old typeface.

- [x] **T019b — What the Phase 4 reviews found.** (added 2026-12-24)
  Blocking: a sale the store refuses, or with no item or a completed plan behind it, must keep
  its sheet open and say why, at all three hosts, guarded by a behavior test; Reverb's results
  take margin numbers (criterion 5); the Overview's rows never read the view model in a closure.
  With them: the wish form's cost chips in the wish's currency; an upper bound on a typed amount;
  the fade tested on every screen; G17 reads the typeface; one owner for the covered caption;
  `PageTitle` is a heading; the unvalued callout's spoken order; return to top follows Reduce
  Motion; `saveFailureMessage` gone from the two forms.
  Left, by choice: the four copies of the scrolled-bar code and of the refusal pass-throughs; a
  refused delete of a wish that stays pending (already on the roadmap's list for after `016`).
  **Verify:** `scripts/verify.sh` green; mutations recorded.
  **Done**: All findings confirmed. The sale hosts close only on a recorded sale; an
  item gone or a plan completed elsewhere has its own sentence; five sale intents go
  through `saveContext` and are guarded by behavior (so T014's note that only scans
  cover the hosts' catch no longer holds for sales). Reverb's results are numbered.
  The Overview reads its rows before the `ForEach`, unguarded. A typed amount stops at
  1,000,000,000,000. G17 reads the typeface; the fade is tested on seven screens;
  `PageTitle` is a heading. Return to top follows Reduce Motion, untested: the setting
  can't be set in a hosted view. 2,281 tests pass; 4 UI tests; 56 mutations red. For a
  later fix: the import has no such bound on an amount, so two huge ones in a file
  could overflow the Overview's sums; `returnToCollection` is silent when refused; a
  sale made after its plan's wish was deleted elsewhere says nothing about it.

  **Phase 4 closes here — review, then run on.**

## Phase 5 — Text size, the device pass and close-out · walkthrough: none — checks and documents; the person tries the whole app before the merge

- [x] **T020 — Every screen at the largest text size.**
  Per plan §6; criteria 8, 9, 14. New `TextSizeUITests`: with `-seedLook` at the largest
  size, reach each tab, an item, a sold item, each form (saving one new item), a sell plan
  (marking one item), Settings and the import review; at each, the last control can be
  scrolled to and tapped, and Xcode's audit passes. Launched again with `-uiTesting` alone:
  each tab's empty state, its button scrolled to and tapped. With `-seedLook`: a search
  typed letter by letter until nothing matches, the field still focused and the keyboard
  still up; and the 52-letter item's edit form, opened and saved unchanged. An audit finding that is the system's
  own is excused by element and reason, never by kind. A contrast or clipped-text finding
  on a resting `FieldStyle` field, whose own text is clear on purpose, may be excused the
  same way, by element, once G20 shows that field's wrapping text is whole. The same audit, contrast and hit
  area only, at the default size in dark. Fix what turns up; a fix that changes how a
  shared piece looks goes to a decision review.
  **Check first** that the launch argument takes effect, and that the audit reports a
  deliberately clipped label.
  Pattern: `TroveUITests`' launch and scroll helpers.
  Tests: **G15**; `ScreenFitTests` with no known issue left.
  Files: `TroveUITests/TextSizeUITests.swift` (new), and the views a finding names.
  **From Phase 1's review**: the audit at the default size includes clipped text; the Verify grep is
  `grep -rniE "knownIssue" TroveTests/ScreenFitTests.swift`, empty.
  **From Phase 2's re-review**: the contrast audit runs in dark mode too (only that catches a
  return to `.clear`). On the item form it flagged 2 to 8 other elements a screen: Cancel and Save
  in the bar, glass controls, and text scrolled near a bar. (§14 removes the first two; expect
  fewer.)
  **From T011**: with a swipe tray open the contrast audit flags the system's gray words in light.
  A hosted unit test never calls `makeKey()`: it took another suite's focus.
  **From T013a**: on Trove Look 2 the unit tests that read spoken elements get nothing back, though
  they pass on the usual simulator: accessibility is probably off there. Run units on the usual one.
  **Verify** (changed 2026-12-24): the suites it touched green; `TextSizeUITests` green on the
  usual simulator and on "Trove SE", both counts recorded; no mutations; `grep -rn "withKnownIssue" TroveTests/ScreenFitTests.swift`
  empty.
  **Done**: Fourteen audits pass on Trove Look and Trove SE, about 27 minutes a phone,
  in light and dark. Fixed: a searched word broke beside the clear button; two lines
  started with a dot; the signs beside More details didn't grow; 'It's' for one
  unvalued item; the empty Overview's mark. Excused by element: the tab words and the
  system bar's own text (one size on purpose), small caps (they grow less,
  TypeGrowthTests), resting fields (whole in ScreenFitTests), text partly under a bar.
  Weakest excuses: findings on an element the audit can't name, by screen, some by
  analogy. Xcode's contrast audit can loop at some scroll positions; the suite retries
  40 pt higher, and a log saying 'timed out' means restart that simulator first. The
  Save scroll test read the form before its scroll had stopped; it now waits. No
  mutations (the new rule).

- [x] **T021 — Device passes. [three dispatches, `general-purpose` agents with simulator tools]**
  Per plan §3, §6, §8–§10; criteria 1, 2, 5, 8–11, 13. Each dispatch gets only its own
  section and returns a short pass/fail list. `-uiTesting -seedLook` except where said.
  **(a) Small iPhone**, on "Trove SE", default size, light then dark: every screen, sheet
  and empty state from plan §6's list; nothing cut off, no dark block in light mode, no
  card, dial or gauge.
  **(b) Largest text**, on "Trove SE": the same list, for overlap and for reaching the end.
  No name or label runs a letter or two to a line.
  Then with an item's page open, and again with the Items list open, change the size with
  `simctl ui <id> content_size` and see it update without a restart. Drag a row, swipe one,
  and check the numbers. At the size just below the accessibility ones (xxxLarge), the three
  lists, the Sell Plan and the Overview leave room to scroll the rows under their headers.
  **(c) The update, appearance and PDF**, on "Trove Look 2", launched with no arguments:
  build `main` in a separate
  `git worktree`, install it, choose Light, add one item with a condition and a keep
  rating, then install this branch over it: still Light, the same grade and rating. Delete
  the app, install this branch: Automatic, following `simctl ui <id> appearance`. Launch
  and film the first second in each mode. Export the PDF at the default and the largest
  size and compare the files; if they differ, compare the drawn pages instead, since the date
  and document ID alone can differ. Then remove the worktree. **Stop and report, changing nothing**, if
  Settings doesn't say iCloud is unavailable, or the app holds rows that aren't from an
  earlier pass.
  Any failure goes to the `sdd-implementer` as a diagnosis bundle and is logged as a
  sub-lettered task.
  Files: none; images to the scratchpad.
  **From T007's review**: whether VoiceOver reads "row 3 of 12" itself is unchecked; nothing may claim it.
  **From T013**: a delete alert left open while the phone turns dark keeps the light brass on Keep.
  Known limit unless it is cheap.
  **Verify:** the three lists in the Done note; `git worktree list` shows none from this
  pass; the full set of screenshots, light and dark, ready for the person.
  **(a) done (2026-12-25)**, on "Trove SE": 85 pictures in light and 87 in dark, every group passes.
  While the keyboard is up, a search with no match shows its mark and hides its sentence behind the
  keyboard, until the keyboard goes. Not visited: the PDF submenu, a category's order menu, the
  Wishlist's right-hand swipe.
  **(b) done (2026-12-25)**, on iPhone 18 Pro, the largest size on "Trove SE" having been read in
  T020: an item's page, Items, the Overview and a half-typed form all follow a live change and
  back; a dragged row stays and the numbers follow; the swipe trays' words are whole; at xxxLarge
  rows scroll under every header. The + button can cover the end of a row until it is scrolled,
  at any size. A long Wishlist or Plans list at xxxLarge wasn't tried.
  **(c) done (2026-12-24)**, on "Trove Look 2": an item added on `main`'s build in Light kept its
  grade, keep rating and appearance under this build; Automatic follows the phone; the launch
  shows no other color and the + button doesn't jump; the PDFs at the default and largest size
  differ only in date and document ID, page for page. Real searches: Reverb's fifteen results
  read well, and photo credits are whole. The slider's knob waits about 17 pt, then hops to the
  finger. **Found in merged code, not from this branch** (`specs/ROADMAP.md`): picking a Reverb
  match or refreshing one always fails; a busy Wikimedia reads as "no photos". So the value step
  was seen with seeded prices only.

- [x] **T022 — Close-out.**
  Dispatched to the implementer the close-out row names, on a **close-out bundle**
  assembled with shell: each criterion with the tests or Done notes that satisfied it, the
  walkthrough list and what the person said at the pause, the tier log, the spec's summary
  and decisions, `ROADMAP.md`'s `017` and `025` entries, plan §11, and `016`'s
  `main-docs-draft.md` as the shape to copy. **The dispatch forbids full reads of
  `spec.md`, `plan.md` and `tasks.md`.** It ticks criteria 1–14 in `spec.md` with a record
  each, leaving **15 for the person** at the merge; 5's record carries R9, 6's R2, 8's R3,
  9's the limit on a field being typed in, 13's R6,
  and 7's says what no agent could hear; adds **As built** to `plan.md`; and drafts into
  `main-docs-draft.md` the `ROADMAP.md` lines (`025` shipped, `017` absorbed), the
  `README.md` lines and typeface credits, and the `DECISIONS.md` section: static fonts and
  why; one red; why swipe fills don't change by mode; the header at large sizes; room under
  the last row, reversing `001`; fields that stay one-line and show their whole text at rest;
  the Sell Plan's green joined by the word "Covered"; condition's order as a table; from §14, the
  prototype winning on size and spacing, a list's header that scrolls away with its controls
  pinned (reversing `001`), list controls without glass (reversing `018`), and drawings chosen by
  category, drawn as masks and never stored.
  Then the end-of-spec run (changed 2026-12-24): the full unit suite, the full UI suite, and the
  mutation pass over the "To break at the end" list, each one's time recorded. Then the
  pre-merge `skeptical-reviewer` sweep over `git diff main...HEAD`.
  Files: `specs/025-new-look/{spec,plan,main-docs-draft}.md`.
  **From T010**: `README.md` still describes the dial and the gauge (lines 22-23 and 171).
  **Verify:** the end-of-spec run green with both count lines and its times recorded; the sweep
  signed off or its findings resolved. **The merge waits for the person**, who tries the
  app and says whether the look matches (criterion 15).
  **Done (2026-12-25)**: the end-of-spec run took 39 minutes on the finished code (`0d2ecd0`; what
  came after touches `scripts/verify.sh` and documents only): **unit** 5 min 50 s, 2,283 tests in
  295 suites; **UI** 28 min 30 s, 81 tests over three simulators at once (67 on iPhone 18 Pro and
  Trove Look, the 14 of `TextSizeUITests` on Trove SE, which set the length); **mutations** 4 min
  36 s, 12 breaks in three builds, 12 red. One contrast audit timed out and passed on its retry. No
  crash report. The sweep ran in three parts beside it: one blocking finding, in `verify.sh`, fixed
  and re-reviewed; the rest are notes, in `main-docs-draft.md` where they outlast this spec.
  Criterion 15 and the merge are the person's.

---

## Walkthrough list (for the close-out)

| Phase | Paused? | What to try |
|---|---|---|
| Phase 1 | no — `walkthrough: none` | half converted |
| Phase 2 | no — `walkthrough: none` | shared pieces on old arrangements |
| Phase 3, first look | **yes** (2026-12-23) | Items, Owned and Sold: numbers, rules, sort, swipe, drag. An item's page: tap Keep's numerals. Settings, Automatic, Light, Dark. The same two screens with the iPhone's text size at its largest. Optional: VoiceOver on Keep, swipe up and down |
| Phase 3, after the amendment | **yes** | Items: scroll down and back, Owned and Sold, a search. An item with a photo and one with a drawing; a sold one; swipe back. Edit an item, add one, cancel. The final sheets beside the prototype |
| Phase 3, the person's answer | 2026-12-24 | "Ok this looks much better!", with words for the tab bar's icons (T014a) |
| Phase 4 | no — `walkthrough: none` | the approved look on the rest of the app |
| Phase 5 | no — `walkthrough: none` | before the merge: the whole app, light and dark, and a PDF |

## Handoff note

Involvement level: **product owner** (`CLAUDE.md`). Model policy: as its role table
resolves it — every role at the tier its row names, no dispatch carries an override, the
session at the session tier, medium effort; this draft ran at the implementation tier under
the continuing trial, the amendment's too. Foundational phases: **1 and 2**; `review: per-task`: **T004a with
T004b**, **T007**, **T013b1 with T013b2**, and **T013c**. **Pause cadence: one, in two parts**: after T013
(taken) and after T013i. The run then continues through T022 and
stops before the merge, which is the person's. Pause earlier only if something unexpected
bears on the spec, or a task's own stop applies.

> Read `CLAUDE.md` and `specs/025-new-look/{spec,plan,tasks}.md`. Confirm the branch is
> `025-new-look` and run `scripts/verify.sh`. Begin at the first unchecked task, T013b1 if the
> amendment is signed off. Involvement is product owner. Dispatch each task
> to the implementer the role table names, on a task bundle with its pictures; verify with
> `scripts/verify.sh`, then commit. The `skeptical-reviewer` reviews after each phase, and
> T013b1 with T013b2, and T013c, on their own; one review and at most one re-review each. Pause after
> T013i, with the sheets beside the prototype. After my reply run to the end without pausing,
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
| Plan and tasks draft (`sdd-planner`) | implementation | 285,973 (156 tool uses, 16.0 min) | Plan-and-tasks draft at the implementation tier, no override (trial continuing). 22 tasks, 5 phases, 18 guards |
| Sign-off (`skeptical-reviewer`) | top | 427,456 (75 tool uses, 5.2 min) | Fix and re-review: 6 blocking |
| Sign-off fixes (`sdd-planner`, resumed) | implementation | 416,277 cumulative (103 tool uses, 4.9 min) | All six applied, finding 4 with a different design; T004, T008 and T018 split. 25 tasks, 20 guards |
| Sign-off re-review (`skeptical-reviewer`, resumed) | top | 78,236 (20 tool uses, 2.0 min) | Signed off; four second-look edits applied by the orchestrator |
| T001 (`sdd-implementer`) | implementation | 35,622 (3 tool uses, 0.4 min) | Clean |
| T002 (`sdd-implementer`) | implementation | 173,045 (21 tool uses, 4.8 min) | Clean; a few sizes the plan leaves open, settled before the tasks that need them |
| T003 (`sdd-implementer`) | implementation | 87,195 (15 tool uses, 13.5 min) | Clean; the worktree's place under /tmp broke 14 unrelated tests, fixed by moving it |
| T004a (`sdd-implementer`) | implementation | 229,506 (43 tool uses, 30.0 min) | Clean; two mutation batches overlapped once, thrown away and re-run |
| T004b (`sdd-implementer`) | implementation | 327,135 (66 tool uses, 30.7 min) | Clean; two mutation batches overlapped once, re-run alone |
| T004a+b review (`skeptical-reviewer`) | implementation | 282,900 (49 tool uses, 3.8 min) | Signed off; five small notes done as T004c, the rest written into the tasks that own them |
| T005 (`sdd-implementer`) | implementation | 286,838 (45 tool uses, 38.1 min) | Clean |
| T004c (`sdd-implementer`) | implementation | 121,373 (16 tool uses, 5.4 min) | Clean |
| T006 (`sdd-implementer`) | implementation | 74,165 (9 tool uses, 10.5 min) | Clean |
| Phase 1 review (`skeptical-reviewer`) | implementation | 210,004 (28 tool uses, 3.3 min) | Fix and re-review: 1 blocking (the recorder misses squeezed text), T005b |
| T007 (`sdd-implementer`) | implementation | 283,724 (61 tool uses, 53.8 min) | Clean |
| T007 review (`skeptical-reviewer`) | implementation | 142,616 (25 tool uses, 2.3 min) | Fix and re-review: 1 blocking (a rule under the last detail row), T007b |
| T005b (`sdd-implementer`) | implementation | 109,672 (20 tool uses, 15.6 min) | Clean |
| Phase 1 re-review (`skeptical-reviewer`, resumed) | implementation | 223,614 cumulative (2 tool uses, 0.4 min) | Signed off |
| T007b (`sdd-implementer`) | implementation | 72,958 (12 tool uses, 9.8 min) | Clean |
| T007 re-review (`skeptical-reviewer`, resumed) | implementation | 156,169 cumulative (3 tool uses, 0.3 min) | Signed off |
| T008a (`sdd-implementer`) | implementation | 398,787 (80 tool uses, 60.1 min) | Clean |
| T008b (`sdd-implementer`) | implementation | 345,649 (78 tool uses; 26,271 s wall, most of it one hung mutation) | Green; two gaps closed on a second message |
| T009 (`sdd-implementer`) | implementation | 300,310 (62 tool uses, 38.0 min) | Green; no fix needed |
| T010 (`sdd-implementer`) | implementation | 297,711 (61 tool uses, 62.5 min) | Green; no fix needed |
| Phase 2 review (`skeptical-reviewer`) | top | 213,360 (11 tool uses, 2.4 min) | One blocking finding (a pasted amount under the hint) and eight notes; T010b. Current value now turning red when negative is an improvement T008b's note left out |
| T010b (`sdd-implementer`) | implementation | 176,772 (40 tool uses, 36.9 min) | Green; the clear ink on a second message |
| Phase 2 re-review (`skeptical-reviewer`) | top | 51,991 (1 tool use, 0.9 min) | Signed off. Full UI suite to run on the final commit |
| T011 (`sdd-implementer`) | implementation | 401,593 (107 tool uses, 71.4 min) | Green; one planned design found broken and fixed inside the task |
| T012 (`sdd-implementer`) | implementation | 350,150 (83 tool uses, 58.4 min) | Green; no fix needed |
| Phase 3 review (`skeptical-reviewer`) | top | 143,202 (4 tool uses, 2.3 min) | Two blocking findings in `ItemListView` and eight notes; T012b |
| T012b (`sdd-implementer`) | implementation | 253,615 (55 tool uses, 43.8 min) | Green |
| Phase 3 re-review (`skeptical-reviewer`) | top | 62,306 (2 tool uses, 1.4 min) | Signed off, on condition that the full UI suite passes on the final commit |
| T013 (`general-purpose`, two rounds) | implementation | 195,267 then 282,006 cumulative (119 and 89 tool uses, 13.6 min) | No failures |
| T013a (`sdd-implementer`) | implementation | 233,885 (53 tool uses, 44.2 min) | Green; asked for at the checkpoint, grew twice |
| Amendment plan (`sdd-planner`, two rounds) | implementation | 353,353 then 409,639 cumulative (209 and 56 tool uses, 17.7 min) | §14 and nine tasks; three of the review's points corrected on the facts |
| Amendment sign-off (`skeptical-reviewer`, with re-review) | top | 231,268 for the first round (44 tool uses, 4.2 min) | Six blocking findings, all fixed; signed off, judged against the prototype pictures too |
| T013b1 (`sdd-implementer`) | implementation | 156,447 (32 tool uses, 18 min) | Green; no fix needed |
| T013b2 (`sdd-implementer`) | implementation | 271,056 (57 tool uses, 47 min) | Green; one planned snippet needed a modifier |
| T013b1 and T013b2 review (`skeptical-reviewer`) | top | 149,857 (31 tool uses, 2.6 min) | Signed off, eleven notes; into T013c, T013h and the plan |
| T013c (`sdd-implementer`) | implementation | 426,255 (92 tool uses, 54 min) | Green; no fix needed |
| T013c review (`skeptical-reviewer`) | top | 222,434 (49 tool uses, 2.5 min) | Signed off, five notes; into T013d, T013e and the plan |
| T013d (`sdd-implementer`) | implementation | 143,100 (122 tool uses, 129 min) | Built; two old UI-test positions corrected by the orchestrator from its tested patches |
| T013g (`sdd-implementer`) | implementation | 171,447 (36 tool uses, 23 min) | Built in the second worktree beside T013d1 |
| T013d1 (`sdd-implementer`, T013d's agent continued) | implementation | about 87,000 more (35 tool uses, 65 min) | (a) fixed, (b) recorded as a gap; past its 45-minute box |
| T013d2 and T013f (`sdd-implementer`) | implementation | 433,473 (118 tool uses, 89 min) | Green; no fix needed |
| T013e (`sdd-implementer`) | implementation | 141,075 (166 tool uses, 169 min) | Green. It signalled one process group that wasn't its own, by a loose match on verify.sh; no harm found |
| T013h comparison (`general-purpose`) | implementation | 246,697 (82 tool uses, 7 min) | Six small differences, three open points |
| T013h decision review (`skeptical-reviewer`) | top | 86,976 (10 tool uses, 1.6 min) | Plan §14 D10 |
| T013h fit and scrolling (`general-purpose`) | implementation | 319,833 (235 tool uses, 15 min) | Three wrong, all fixed in T013h2 |
| T013h, a refused Save (`skeptical-reviewer`, continued) | top | about 5,700 more (3 tool uses, 0.4 min) | Plan §14 D11 |
| T013h1 (`sdd-implementer`) | implementation | 319,139 (74 tool uses, 60 min) | Green; no fix needed |
| Final pictures (`general-purpose`) | implementation | 170,147 (66 tool uses, 4 min) | Seven sheets |
| T013i review (`skeptical-reviewer`) | top | 369,898 (56 tool uses, 4 min) | Not signed off: two small blockers, five things T013h missed; plan §14 D12 |
| T013h3 (`sdd-implementer`) | implementation | 289,396 (66 tool uses, 45 min) | Green; no fix needed |
| T013h2 (`sdd-implementer`) | implementation | 425,451 (143 tool uses, 143 min) | Green after one follow-up: the form follows a growing note |
| T013i re-review (`skeptical-reviewer`) | top | about 96,000 more (15 tool uses, 1.4 min) | Not signed off: one blocker, new in T013h2 (T013h4); no third review |
| T013h4 (`sdd-implementer`, T013h2's agent continued) | implementation | about 29,000 more (16 tool uses, 27 min) | Green |
| Final pictures, retaken (`general-purpose`, continued) | implementation | about 116,000 more (91 tool uses, 6 min) | Eight sheets, 11 to 18 |
| T013j (`sdd-implementer`) | implementation | 188,013 (44 tool uses, 50 min) | Green; no fix needed |
| T014a probe (`general-purpose`) | implementation | 217,362 (46 tool uses, 26 min) | The system's bar can't be colored; a small bar of ours |
| T014a decision review (`skeptical-reviewer`) | top | not reported | Plan §14 D14 |
| T014a decision review usage | top | 141,679 (30 tool uses, 3 min) | |
| T014 (`sdd-implementer`) | implementation | 423,312 (82 tool uses, 78 min), plus a follow-up | Green; amounts pasted in another country's form are now refused |
| T015 (`sdd-implementer`) | implementation | 423,010 (69 tool uses, 59 min) | Green; no fix needed |
| T018a (`sdd-implementer`) | implementation | 410,829 (70 tool uses, 51 min) | Green; no fix needed |
| T014a (`sdd-implementer`) | implementation | 300,978 (68 tool uses, 155 min) | Green; merged by the orchestrator with T015 |
| T018b (`sdd-implementer`) | implementation | 417,911 (91 tool uses, 63 min) | Green; no fix needed. Found and fixed a scroll that moved the slider |
| T019a (`sdd-implementer`, two rounds) | implementation | 253,197 cumulative (50 tool uses, 27 min) | Stopped on a judgment call: page breaks moved; built after the review |
| T019a decision (`skeptical-reviewer`) | top | 62,847 (4 tool uses, 1 min) | Track Inter by −2.5% in the PDF alone |
| T016 (`sdd-implementer`) | implementation | 185,167 (211 tool uses, 127 min) | Green; no fix needed |
| T017 (`sdd-implementer`) | implementation | 348,662 (153 tool uses, 105 min) | Green; no fix needed |
| T019 (`sdd-implementer`) | implementation | 211,996 (39 tool uses, 20 min) | Green; no fix needed |
| Phase 4 review A (`skeptical-reviewer`) | implementation | 349,400 (38 tool uses, 3 min) | 1 blocking: a refused sale could close silently |
| Phase 4 review B (`skeptical-reviewer`) | implementation | 320,044 (35 tool uses, 3 min) | 2 blocking: unnumbered Reverb results; rows reading the view model |
| T019b (`sdd-implementer`) | implementation | 306,983+ (47+ tool uses, 51 min) | Green; every finding was real |
| Phase 4 re-review (`skeptical-reviewer`) | implementation | 127,778 (23 tool uses, 1 min) | Signed off. Notes for the small-fix round before close-out: "Its item may have been bought" is ambiguous; the comment on `aSaleOfAnItemThatIsGoneSaysSo` overclaims; a sync check for an item deleted elsewhere while its sale sheet is open |
| T021c (`general-purpose`) | implementation | 259,162 (176 tool uses, 19 min) | Pass; two faults found in merged code |
| T020 (`sdd-implementer`) | implementation | 290,834 (275 tool uses, 317 min) | Green on both phones; two merge conflicts, both small |
| T021b, first try (`general-purpose`) | implementation | 85,443 (6 tool uses) | No access to Trove Look from an agent; run again on iPhone 18 Pro |
| T021b (`general-purpose`) | implementation | 156,448 (92 tool uses, 5 min) | Pass |
| T022 documents (`sdd-implementer`) | implementation | 364,674 (45 tool uses, 7 min) | Done; also listed the guards with no recorded mutation |
| Picture sheets (`general-purpose`) | implementation | 285,777 (145 tool uses, 11 min) | 21 sheets, 19 to 39; nothing wrong for its mode |
| T021a (`general-purpose`) | implementation | 179,444 (38 tool uses, 30 min) | Pass in both modes |
| Sweep A, data and documents (`skeptical-reviewer`) | implementation | 283,869 (48 tool uses, 3 min) | 1 blocking: `verify.sh <file>` skipped suites without `@Suite`, imports among them |
| Sweep B, list, page and form views (`skeptical-reviewer`) | implementation | 294,995 (47 tool uses, 2 min) | Signed off |
| Sweep C, shared and other views (`skeptical-reviewer`) | implementation | 360,519 (60 tool uses, 3 min) | Signed off |
| Sweep A re-review (`skeptical-reviewer`) | implementation | 31,957 more (8 tool uses, under 1 min) | Signed off |
