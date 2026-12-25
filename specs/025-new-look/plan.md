# 025 — New Look: Plan

**Status**: **Amended 2026-12-23 — signed off by the `skeptical-reviewer`** (§14, and the lines marked "§14").
The rest is final (2026-12-22): signed off by the `skeptical-reviewer` after one fix round
(six blocking findings) and its re-review

Drafted 2026-12-22 against the approved `spec.md`, on branch `025-new-look` off
`main` (`3cf2fbb`). The look's exact values are in
`design/elements/025-new-look/style.css` and `template.js` ("the prototype").

## Context

Every color, font and size a view uses already comes from `\.theme`
(`Trove/Views/Shared/Theme/`), and `NoHardcodedColorsTests` keeps it that way. So the
colors and type change in one place. What doesn't come from the theme is structure: cards
(`extrudedPlate`, used by most screens), the dial, the gauge, the condition chips, and
rows built for text that never grows. Every font is `Font.custom(_:fixedSize:)`, so
nothing follows the text-size setting today.

This spec changes how things look. No model, view-model rule, export, import or
navigation changes, with these exceptions: the words for five keep levels,
`Condition`'s number, the appearance default, and one PDF field flag. **§14** adds two pure
types, for the drawings and the value sentence, and rearranges the Items list, the item page
and the item form.

## Readings for sign-off (not open questions — the plan builds to each)

- **R1 — What each screen can do stays; its arrangement follows §14.** (Amended 2026-12-23:
  it said the arrangement stays, with the photo first and 36 pt titles.) Condition is still
  set in the item form and the purchase sheet, and a value in the form. "Update value",
  condition on the page and the chart belong to later stages.
- **R2 — "Reads the same" in criterion 6 means the saved number, grade and level.** The
  spec itself gives new words to keep levels 2, 4 and 5.
- **R3 — "Nothing cut off" at the default size covers names too** (criterion 8). Names in
  rows wrap at every size; today they end in "…". Money stays on one line.
- **R4 — A menu, alert, navigation title or tab label keeps the system's font** (P3).
  Trove's fonts are for what Trove draws, its header controls' labels and the small title
  of a scrolled header (§14) included.
- **R5 — Margin numbers count the whole list as shown**: after the sort, the search and
  the category chip. No list has sections today.
- **R6 — "Same layout" for the PDF** is the same order, columns, sizes and line heights.
  Letters have other widths, so a long note can wrap at another word. The page breaks of
  the recorded example are held (§9).
- **R7 — "No dark fill" is a number.** In light mode no fill is darker than a relative
  luminance of 0.10. The ink is about 0.01; brass and the red fill are about 0.12.
- **R8 — Bought and Looking for stay two words, not a rating.** They have no scale.
- **R9 — At the accessibility sizes the row's number sits above the name.** Criterion 5
  describes the margin at every other size.

## Proposed at planning — approved on plan approval unless overturned

- **Q1. Seven static font files, not the variable ones.** `Font.custom(_:size:relativeTo:)`
  and the PDF's `CTFontCreateWithName` each need only a PostScript name. SwiftUI has no way
  to set a variable font's axes, so the variable files would need a UIKit bridge, and
  lose the automatic growth that criterion 10 rests on. Cost: weight 550 becomes Medium (500)
  and 380 becomes Regular (400).
- **Q2. One red.** `red` marks a loss, a destructive action, a rejected field and
  something that failed. The word
  beside it says which. `redFill` is separate because swipe labels are always white (§1).
- **Q3. The page title is 47 pt on a line of its own, and 36 when it would take more than
  two lines** (§14 D3; until 2026-12-23 it was 36 everywhere, beside the controls). The
  Wishlist and Plans keep 36 beside their controls until T016 and T017. The Overview's TROVE
  wordmark takes `heading`, tracked as today, and a category's Overview takes `title`.
- **Q4. Two sets of tokens live side by side only during this branch.** Old names become
  aliases of new ones in T004a and are deleted in T019, so the compiler proves
  none is left. No setting switches between looks.
- **Q5. Rows and headers restack by measurement or at the accessibility sizes, in shared
  pieces**, never per screen. `StackingRow` and `WrapLayout` each have five or more
  callers.
- **Q6. At the accessibility sizes a screen's header scrolls with what is under it**, on
  the three lists, the Sell Plan and the Overview. One scroll container holds the header
  and either the rows or the empty state, so the search field keeps its focus when a search
  stops matching. Pinned, the title, controls and search would fill a small iPhone's
  screen. On the Items list this is now so at every size, with only the row of controls
  pinned (§14 D5); the Wishlist and Plans follow in T016 and T017. Elsewhere, at every other
  size, the header stays pinned as today, and an empty state that doesn't fit under it
  scrolls by itself.
- **Q7. The Sell Plan keeps its "covered" signal, and gains a word.** Today the selected
  total turns green when the selection and what has already sold cover the cost, and color
  is the only sign. It takes the redesign's `green`, and its caption starts with the word:
  "Covered · 3 of 5 items". The caption is ordinary text, so VoiceOver reads it.
  `selectedValueMeetsCost` and its tests stay as they are. The word states a fact and
  urges nothing, so it keeps `001`'s rule against copy that nudges. (Changed 2026-12-22
  after sign-off, at the project's instruction; it had removed the green.)
- **Q8. "Un-valued" is no longer red.** Red now means a loss or a deletion. The chip and
  the Overview's callout keep their words and take brass.
- **Q9. The appearance choice becomes three chips.** A segmented control's selected part
  can't be tinted from SwiftUI, and the spec wants the pale brass.
- **Q10. The header controls take `ink`** instead of `Color.primary`, so
  `NoHardcodedColorsTests` loses its exemptions. They lose their glass too, and the side
  toggle becomes tabs (§14 D4, which says what it undoes of `018`).
- **Q11. Items and the Wishlist end with room for the + button.** This reverses a recorded
  `001` choice (its plan, "uncapped by any artificial margin"). That choice was made when
  the button hid the dial; now it would hide the money (§3).
- **Q12. Fields stay the same one-line fields, and show their whole text when not being
  typed in** (§4). Turning them into growing fields would change what Return does and what
  kind of field the existing form tests find.

## Layout and files

```
Trove/Fonts/                         + 7 .ttf, + 2 licenses; − the 6 old files (T019)
Config/Info.plist                    UIAppFonts; UILaunchScreen (§8)
Trove/Assets.xcassets/LaunchBackground.colorset   new
Trove/Views/Shared/Theme/
  ThemeColors, ThemeTypography, ThemeMetrics, Theme   rewritten (§1, §2)
Trove/Views/Shared/
  RuledRow.swift        new   row, its rule, its margin number, StackingRow (§3)
  WrapLayout.swift      new   chips and controls that take more lines (§3)
  TroveButtonStyle.swift new  the five buttons (§4)
  FieldStyle.swift      new   underlined field and its label (§4)
  RatingField.swift     new   the numerals (§5)
  ChoiceChips, DetailSection, SearchField, EmptyStateView, RowThumbnail,
  PhotoCarousel, StockPhotoBadge, TrendArrow, AddButton, SideToggle, SortMenu,
  OverflowMenu          restyled
  DesireDial, DesireGauge, ExtrudedPlate, Market/MarketButtons    deleted
§14's:
Trove/Assets.xcassets/Gear/          42 imagesets, 21 drawings in two sizes (D2)
Trove/Models/GearDrawing.swift       which drawing an item gets (D2)
Trove/Models/ValueCopy.swift         the sentence under a value (D7)
Trove/Views/Shared/GearDrawingView, PageTitle, HeaderBar, SideTabs   new (D2 to D5)
Trove/App/UITestSeedPictures.swift   the example photos (D9)
scripts/gear-drawings.sh             originals → imagesets (D2)
Trove/Models/Condition, DesireLevel, AppearanceChoice   words and numbers only
Trove/App/AppearanceStore            the default (§8)
Trove/App/UITestSeed, TroveApp       -seedLook (§10)
Trove/Export/PDFComposer, ExportSchema   faces and one flag (§9)
scripts/verify.sh                    TROVE_DESTINATION override (§10)
```

New files land in synchronized folders, so **no `.pbxproj` edit**. `Config/Info.plist`
isn't in the project file and is edited directly.

## 1. Colors (foundational)

`ThemeColors` holds the names below. Hex values are the prototype's.

| Token | Light | Dark | For |
|---|---|---|---|
| `page` | FAF7F1 | 25221D | the screen |
| `raise` | FFFDF9 | 302C26 | sheets, floating messages |
| `soft` / `onSoft` | F1EBDF / 6A6153 | 322E27 / B8AE9D | disabled button, photo placeholder, bar track |
| `rule` | DDD3C1 | 48423A | rules, thin outlines |
| `ink` | 211D17 | F2ECE1 | names, figures |
| `muted` | 6A6153 | B8AE9D | supporting text |
| `label` | 756A5A | A79C8A | small caps, unchosen numerals, placeholders |
| `brass` | 86581A | DBA850 | main action, links, the chosen underline |
| `onBrass` | FFFBF3 | 25221D | text on brass |
| `tint` / `onTint` | F0DFBB / 3A280B | 4D3F27 / F7E6C4 | a chosen chip |
| `green` | 2E6B3F | 76C892 | a gain; the Sell Plan's covered total (Q7) |
| `red` | A3412A | EE8D73 | a loss, a deletion, a rejected field, something that failed |
| `redFill`, `brassFill`, `neutralFill` | A3412A, 86581A, 6A6153 | the same | swipe actions |
| `tile` / `drawing` | F4E8D3 / 7A4E14 | 383024 / DDB87A | a drawing's ground and its lines (§14 D1) |

**Swipe actions** have white labels drawn by the system, and white on Dusk's brass or red
is near 2.3 to 1. So those three fills are the same in both modes (6.1 to 6.3 with white
by hand). Every swipe button takes one of them in T004a: Delete red, Sell and Buy brass,
Edit and Copy neutral. **To verify in T011** that the label really is white on the build's iOS.

**The Overview's category bar** (`categorySwatches`) drops green and red, which now mean
something: it becomes brass and two paler steps of it, then `label` for the rest. Start
from 86581A / B98B4C / DDC08E and DBA850 / A07A3B / 6E5730, and adjust until each
neighbor differs by today's minimum distance.

**Left for later stages**: a tint per category (all drawings share one), chart classes, the prototype's tab bar, dock,
search button, `veil` and `lift` (the system draws sheets and their shadow).

**Contrast.** Text sits on `page` or `raise` everywhere except inside the shared pieces,
which own every other ground. That is what makes a complete list possible:

- every text color (`ink`, `muted`, `label`, `brass`, `green`, `red`) on both `page` and
  `raise`: all twelve pairs, both modes, with no exceptions;
- `onBrass` on `brass`; `onTint` on `tint`; `onSoft` on `soft` (5.1 light, 6.2 dark:
  disabled buttons and the empty photo frame's words); `ink` on `page` at 90% over black
  and over white (the photo badge); white on the three swipe fills;
- `onSoft` is `muted`'s value under a name of its own, so the test measures what the pieces
  draw. `label` never goes on `soft` (4.46) or `tint`, and dark `red` never on `tint` (4.22).

The list is kept honest from two sides. A scan allows `soft`, `tint` and the fills only in
the shared files that own them (G3): a fact about view bodies that nothing else can reach.
And the UI suite runs Xcode's contrast audit over the drawn screens (G15), which knows
nothing of the list. Disabled controls are the spec's one exception. Large, italic and
tinted text gets no lower bar. The placeholder is `label` at full strength: the
prototype's 85% falls below 4.5.

**Interim aliases** (T004a to T019): `background`→`page`, `surface`→`raise`,
`surfaceInset`→`soft`, `divider`→`rule`, `textPrimary`→`ink`, `textBody` and
`textLabelSecondary`→`muted`, the other text names→`label`, the brass names→`brass`,
`tint`, `rule` or `brassFill`, the moss names→`green`, `dialMidpoint` and
`categoryNeutral`→`label`, plate shadows→clear. The **rust names are not aliased**: they
are renamed everywhere in T004a, so the destructive rule holds from the first commit. An
old card draws `raise` with a thin rule until its screen is converted.

## 2. Type, sizes and growth (foundational)

**Files**, unmodified, from commit `58b003b`,
`design/elements/025-new-look/fonts/`: Inter Regular, Medium, SemiBold; Source Serif 4
Regular, It, Subhead Regular, Display Regular. Both licenses ship in the bundle as
`Inter-LICENSE.txt` and `SourceSerif4-LICENSE.md` (resources land in one flat folder, so
the names must differ), which is what the SIL Open Font License asks for. "Source" is a
reserved name: no subsetting, no renaming inside a file. **To verify in T003**: the seven
PostScript names (expected `Inter-Regular`, `Inter-Medium`, `Inter-SemiBold`,
`SourceSerif4-Regular`, `SourceSerif4-It`, `SourceSerif4Subhead-Regular`,
`SourceSerif4Display-Regular`); that default digits are lining; that
`.monospacedDigit()` makes `1` and `0` one width in both families; the size they add.

Source Serif's optical size is chosen by role: Display from 36 pt, Subhead from 19 to 27,
Regular and It below.

| Role | Face, size | Grows like |
|---|---|---|
| `total` | Display 58 | largeTitle |
| `title` | Display 47 (§14; 36 until T013b1) | largeTitle |
| `titleLong` | Display 36, for a long name, and on the Wishlist and Plans until they convert | largeTitle |
| `barTitle` | Regular 18, the small title of a scrolled header (§14) | subheadline |
| `figure`, `heading` | Subhead 26, 25 | title |
| `numeral` | Subhead 27 | title |
| `stat` | Subhead 23 | title2 |
| `rowFigure`, `moneyInput` | Subhead 19 | title3 |
| `italic`, `rowItalic` | It 14.5, 13 | subheadline, footnote |
| `rowTitle`, `button`, `textButton` | Inter Medium 15, 15, 14.5 | subheadline |
| `buttonSmall` | Inter Medium 13.5 | footnote |
| `body`, `chip`, `note` | Inter Regular 15, 14, 14.5 | subheadline |
| `input` | Inter Regular 17 | body |
| `eyebrow` | Inter SemiBold 11, caps, tracked .115 em | title2 |
| `marginNumber` | It 11 | caption2 |

Sizes this table left open, settled at T004b with the roles it already has: the market median
is `rowFigure`, below Worth now and Paid; a wish's estimated cost is `figure`; Worth now and
Paid are both `stat` in `ink`. Confirmed by T004's review. Changed by §14: an owned item's
value is `total`, and Worth now and Paid are left on a sold item's page only; `glassLabel`
goes with the glass, and the header controls' words are `body`; a row's line under the name is
`italic`, and `rowItalic` is only for the line under its price.

Every role goes through one builder, `font(_ face:, size:, relativeTo:)`, returning
`Font.custom(_:size:relativeTo:)`. SwiftUI re-reads the setting itself, so an open screen
updates (criterion 10). **P4 falls out of the styles**: largeTitle grows about 1.7 times
at the largest size where body text grows about 2.9. `eyebrow` grows on a gentler curve because
tracked capitals are wide: at caption2's rate "ACCESSORIES" would break in the middle at
375 pt. Tracking is a length, not a share of the type, so the eyebrow modifier scales it
with `@ScaledMetric` on the same curve.

`total`, `figure`, `stat` and `rowFigure` stay on one line with `minimumScaleFactor(0.5)`,
so money shrinks before it could be shortened, and G8 fails if it ever is. Names wrap
without a limit. A single word wider than the screen breaks across lines.

**Metrics**: gutter 26; row padding 12, least height 66, gap 13; section gap 38 with 14
under its rule; row rule stops 100 short; detail rule 62% wide; button 48 (radius 24),
small 36 (18), chip 38 (19); thumbnail 56 × 42 (radius 8; §14, 56 square until then); photo
radius 12; bar 5 (3);
checkbox 24; `addButtonBottom` 24, so the + button keeps its height above the tab bar
instead of following the section gap; its trailing inset is the gutter, now 26. The empty
state's foot becomes its own 48, not twice the section gap. Sizes that hold text are minimum heights, never fixed ones. Icon sizes that
sit beside text use `@ScaledMetric`. Animations use one curve, (.2, .7, .2, 1) for .2 s,
and none under Reduce Motion.

## 3. Cardless rows, rules and margin numbers

`RuledRow(number:isLast:) { content }` replaces the card in every list:

- The content starts at the gutter, level with the title. The rule is an overlay on
  the bottom edge, from the content's leading edge to 100 pt short of its trailing edge. The last
  row's rule has opacity 0. It isn't removed, because a row whose **structure** changes
  while a drag settles redraws in the old order (`001` T029b).
- The number is an overlay in the 26 pt gutter: right-aligned in 15 pt, 21 pt left of the
  content, brass italic, two digits at least ("01", §14). An overlay takes no room, so it can't push anything (P1). In
  the gutter it shrinks to fit 15 pt, four digits included. At the accessibility sizes there
  is no room for a readable number there, so it moves onto its own line above the name and
  grows like everything else (R9). It is hidden from
  VoiceOver, because it says nothing about the item.
- Lists pass `Array(rows.enumerated())`, with the identity still the store row
  (`\.element.persistentModelID`, or `rowID` on Plans), so two items sharing an `id` stay
  two rows (`021`). Sort, search, chips and drags all reorder the array the numbers are
  read from. **To verify in T011**: `onMove`, swipes and the drag's settling with the
  number in the row.

**Room under the last row (Q11).** The + button covers 24 to 80 pt above the tab bar at the
right, exactly where a row's figure and difference now sit. On Items (both sides) and the
Wishlist the scroll content therefore ends with room to clear it, at every size:
`.contentMargins(.bottom, 56 + addButtonBottom + 12, for: .scrollContent)`, a starting value
that the UI test settles. Rows still pass under the glass while scrolling (until §14 D10: they fade out before it), which is what
`001` wanted to keep. Plans and the Sell Plan have no + button, but Plans' comment says the
tab bar sits over the last row; T017 checks that its last row can clear the tab bar.

`StackingRow` is an `HStack` that becomes a leading `VStack` at the accessibility sizes,
through `AnyLayout`. It serves the four list rows, the stat pair, the detail rows, the
form's price and date, and the Sell Plan's figures. Beside each other, the money column
keeps its width and the name wraps. At the accessibility sizes the thumbnail sits above
the name.

`WrapLayout` places its children left to right and starts a new line when one doesn't
fit. It serves the header controls, the appearance and wishlist chips,
Bought/Looking for, and `CategoryPathLabel`, whose deep paths already overflow the
Overview's title at 34 pt. The category chips keep their sideways scroll, where everything is
reachable at any size.

`TitleRowLayout` (the lists' header until §14) has one rule more than `018` gave it: when the
controls plus the title at its smallest scale don't fit, the title goes above and the controls
below, wrapped. The Items list no longer uses it; it is deleted once the Wishlist (T016) and
Plans (T017) don't either.

`DetailSection` becomes the prototype's section: the small-caps label with a rule under
it, and an optional italic word at the right, which moves under the label when it doesn't
fit. The rule stops before that word (§14 D6). A section's last
row has no rule. `DetailRow` drops `isMono`: no money is shown there, and dates and serials are Inter.

Rows say: name; one italic line, "Cameras, Keep 4"; the figure; and an italic line with the
signed difference, muted, and the trend arrow (§14 D6).

**A row's closure never reads the view model (measured in T011).** Working out "is this the
last row" from `viewModel.items.count` inside the row left 7 of 8 drags drawn in a different
order from the saved one. Read the items once, outside the `ForEach`; `ItemListView.ownedRows`
is the pattern. No test guards it: since the list became one `List` (T013d) no drag test turns
red, so the owned rows are a view that is never given the view model (§14 D12). Every ruled list from
here on does the same. Also measured there: an alert's default button is brass in both modes,
so `AccentColor` stays empty; a swipe action's word is drawn by the system in gray beneath a
colored circle, 3.34 to 1 in light, which we don't control.
**Exception to criterion 3, recorded at the checkpoint (2026-12-23):** those words stay the
system's gray. The coordinator accepted it for the project and the person was told in the
checkpoint report; the criterion's own text in `spec.md` is theirs and is unchanged.

**A pinned list with two sides takes the side as its identity (measured in T012b)**, so each
side opens at its first row; coming back to Owned kept Sold's offset without it. Never in the
accessibility branch, where it would rebuild the header and the search field. Test both
directions: only one showed the fault. (§14 D5 ends this on the Items list: the header, tabs
included, scrolls with the rows, so there is one branch and no such identity. Plans has it
until T017.)

## 4. Buttons, chips, fields, states

`TroveButtonStyle` has four kinds: `.solid` (brass), `.outline` (1 pt rule),
`.small(solid:)`, `.text` (`.danger` had no caller and went in T019). Four replaces the capsule, the
filled and the outlined treatments now spelled in `EmptyStateView`, `MarketButtons`,
`WishlistDetailView` and the forms. Each sets a hit area of at least 44 pt covering its
whole shape, so a 36 pt button or 38 pt chip extends 4 or 3 pt above and below. A disabled
one is `soft` with `onSoft` text.

A chosen `ChoiceChip` is `tint` with `onTint` text; an unchosen one has a thin outline.
Both carry `.isSelected` for VoiceOver.

Fields are a small-caps label over a line of `input` text with a 1 pt rule beneath: brass
in focus, `red` when rejected. The save bar's sentence still names what is missing, so
the red is never alone. Search takes the same line, with its icon. In the item form the label
stands at the left of its value instead (§14 D8); the other forms follow in T014 and T016.

**Long text and long hints (Q12).** Each field but the notes (§14 D11) stays the system's one-line `TextField`, so
typing, Return, focus, the keyboard, saving and its VoiceOver name are exactly today's. While
it isn't focused, `FieldStyle` draws the field's own text in clear ink and shows the value
as wrapping `Text` in the same place: hidden from VoiceOver and taking no taps. Clear ink,
not zero opacity, because a view at zero opacity leaves VoiceOver and the UI tests. A tap
anywhere on it focuses the field. The hint is drawn the same way whenever the field
is empty, focused or not: the field keeps its `prompt:`, in clear ink, never blank,
because an empty field reports its prompt as its value, and VoiceOver and the sale
sheet's UI test (`"0"` for a blank price) both read it. The wrapping text always sets the field's height, so nothing jumps
on a tap. A focused field is never removed or swapped, which is what broke typing in
`001` T044. Category keeps its breadcrumb button when it has a value and isn't focused,
under the existing `showsReadOut` rule; the breadcrumb wraps (T007), and the resting text
applies there only to the hint.

So a 52-letter name is shown in full on opening the form, at every size. Money fields do the
same with their formatted value, shrinking to one line. While focused, a line longer than
the field scrolls with the cursor, as one-line iPhone fields do (§11). The wishlist's notes
already grow downwards; they lose their eight-line cap.

Empty states keep their marks, words and buttons. Photo frames take the new radii, and one
without a photo shows a drawing (§14 D2). The
`SOLD` tag becomes `tint` with `onTint` in both places it is drawn; today it is a dark
block in light mode.

**System controls** (P3): the root `.tint(brass)` colors the tab bar and bar buttons. The
item page's bar buttons are plain `ink` over a ground of ours (§14 D4).
**To verify in T011**: that it reaches an alert's default action. If one is system blue, fill the
empty `AccentColor` asset with brass, light and dark, which needs no project edit.
`AddButton` sets `onBrass` on its icon explicitly. Alerts and
menus color a destructive role themselves. On a control Trove draws, the root tint
overrides that role, so the color is set there: the rule `DestructiveColourPolicyTests`
guards, now looking for `red`.

**Gains and losses**, audited: the Overview's gain, the item page, item and sold rows, the
Sold card and the outcome line all carry a sign or "Gain"/"Loss" already. The trend arrows
differ by shape and have a spoken label. In rows both the difference and the arrow are now
`muted` (§14 D6). The value bar is a share, not a gain. The one color-only use is the Sell Plan's, which
gains a word (Q7).

**A money field's hint, amended at Phase 2's review.** A money field's hint is drawn by us
only while the field isn't focused. While it is focused the system draws the prompt, in
`label`, because only the system knows whether the field is empty: text that isn't an amount
leaves the bound value nil. The field is the same view throughout, and its prompt is never
blank. While focused, a hint longer than the field may be cut, under §11's limit on a field
being typed in. One `MoneyField` owns this for the five money fields.

## 5. Ratings

```swift
struct RatingField: View {
    let title: String            // "Keep", "Condition"
    let count: Int               // 5, 6
    @Binding var value: Int
    let word: (Int) -> String
    var isInteractive = true
    static func stepped(_ value: Int, by change: Int, count: Int) -> Int
}
```

One control, because keep and condition are two real callers. It draws the section header
with the word at the right, then equal-width numerals 50 pt tall, the chosen one `ink`
with a 22 × 2 brass underline and the others `label`. They stand in a grid 306 wide from 14
left of the gutter (§14 D6): five of 61 pt, six of 51.
At the accessibility sizes they go three to a line. The word is derived from the bound
value, so it changes with the tap.

VoiceOver gets one adjustable element over the numerals: "Keep, 4 of 5, Keeping", swipe up
or down to change. On a sold item's page `isInteractive` is false: the same numerals, not
tappable or adjustable, as the dial is there now. Identifiers `rating.keep` and
`rating.condition` let UI tests tap a numeral by its position.

**Keep**: `DesireLevel.summary` becomes the spec's five phrases. Raw values, `detail`,
`isSellCandidate` and the case names stay. The section is headed "Keep"; the hint about
Sell Plans stays under it, in italic. "Tap or drag" goes, as does "Tap to set" on the
wishlist. In a row, "Cameras, Keep 4" is spoken "Cameras, Keep 4 of 5, Keeping". The sort order is still
called Desire and the exports' columns keep their names, so files and habits carry over.
*Amended at the checkpoint (2026-12-23, the project's coordinator)*: the sort is now called
"Keep" on Items and "How soon" on the Wishlist. Only the words change; the
chosen sort was never saved between launches, so nothing stored is affected. The exports' columns, the messages that name them and the PDF's label stay.

**Condition** gains `grade` (Broken 1 … New 6), `init?(grade:)` and `title`. This is the
reverse of the enum's declared order, so it is written out as a table, not taken from
`allCases`. The saved text and `conditionRefinement` are untouched.

**The wishlist** gets three chips, Someday, Soon and Next, where the gauge could be set,
each spoken with "1 of 3" and so on. In a row it is the word in the italic line.

## 6. Text size, tested

Three layers, because each sees what the others can't:

- **Hosted screens** (`ScreenHost`, T005): a real screen over an in-memory store, in a
  `UIHostingController` inside a window 375 pt wide and tall enough to draw every row, with
  a recording `TextRenderer` at the root, the instrument `ItemListHeaderLayoutTests`
  already uses on a title. It reports each line drawn and whether the system shortened it.
  Run at the default size, xxxLarge and the largest accessibility size, in both modes.
  Checked in
T005: a recorder at the root reaches text inside a `List` but not inside a sheet, because it
doesn't cross a presentation. So each sheet's content is a hosted screen of its own:
`ScreenHost(inSheet: true)` presents it with a recorder inside it. Both are shown by a name
held to one line being reported. A text squeezed to no width by its neighbor, or wider
than the phone, counts as shortened too: the system's own flag misses both. The recorder can't see text a system field draws itself; it does see
  the wrapping text of §4, which is what a form shows at rest. The tall window can't see
  content that runs off a real screen; `TextSizeUITests` covers that.
- **UI tests at the largest size** (T020), launched with
  `-UIPreferredContentSizeCategoryName UICTContentSizeCategoryAccessibilityXXXL`: each
  screen is reached and used, and Xcode's accessibility audit runs on it
  (clipped text, text size, hit area, contrast). **To verify**: the argument takes effect,
  by comparing one label's height with and without it.
- **Eyes** (T021), for overlap and for changing the size while the app is open.

Fixed heights that hold text go: `searchFieldHeight`, the market slider's captions, the
Sell Plan's row, and every `lineLimit(1)` on a name or category. The Sell Plan's two tap
areas and its strip stay apart (`006`). Sheets at a medium height scroll their content.
Form save bars keep the button pinned, and at the accessibility sizes their sentence
scrolls with the form.

## 7. Old and new together

The app builds and is coherent after each commit. After T004b the old screens have new
colors, fonts and growing text on plain outlined cards. T007 to T010 replace the shared
pieces everywhere at once, so a control never exists in two looks. T011 to T018 then
convert screens. T019 deletes what is left. Between T004b and T020 a screen not yet
converted may shorten text at large sizes; nothing ships until the merge.

## 8. Appearance

`AppearanceChoice.system.displayName` becomes "Automatic"; the saved text stays `system`.
`AppearanceStore`'s fallback becomes `.system` for no saved choice, and also for text it
doesn't recognize. A saved choice wins as before. UI tests launch with an empty
suite, so they now follow the simulator; none of them reads a color.

**The first instant after a tap on the icon**: the system draws a launch screen before
Trove runs, so it can only follow the iPhone. Today it is plain white or black. A
`UILaunchScreen` entry naming `LaunchBackground` (FAF7F1 / 25221D) makes it match for
everyone on Automatic. Someone who chose the opposite of their iPhone sees the other
color for that instant, as today. **To verify in T006**, in the built app: the project also
generates a launch-screen key, and if that one wins, drop this part, since changing it
means a project-file edit.

## 9. PDF

White page, `PrintPalette`, sizes and positions stay. `PrintType` maps display→Source
Serif (Display at 26, Subhead at 20 and 14, Subhead at 15 for totals), text→Inter
Regular, and the 7.5 pt labels→Inter Medium. `PDFField.isMono` becomes `isMoney`, true
only for money, which is set in Source Serif Regular; dates, codes and serials are Inter.
The CSV half of `ExportSchema` isn't touched.

**Holding the layout**: the new faces have other line heights; from memory Source Serif is
taller than the old display face and Inter shorter than the old text face, and T019
measures them. A paragraph style sets each style's minimum **and** maximum line height to the
old face's, recorded first. T019
records, with the shipped faces, the page count, each entry's page and the size of every
run of text for one example export (items with short and long notes, sold, wishlist), then
swaps the faces and compares. The PDF asks for exact sizes and reads no text-size setting;
T021 exports at the default and the largest size and compares them. Two files can differ in
their date and document ID alone, so if the bytes differ the drawn pages are compared.

**Width (decision review, 2026-12-24)**: Inter Regular sets wider than the old text face (6.2%
in 10 pt notes), so in the PDF alone it is tracked by −2.5% of its size. The value lives once,
on `PrintType`, and `styled` applies it for measuring and drawing alike. Inter Medium labels
keep their own tracking; the serif has none. This is fitted to one example: another document's
note can still take a line more or less. G17 holds the example's every line on every page
against numbers recorded with the old faces, never re-recorded from the new.

## 10. Example data, screenshots, and the test command

`-seedLook` fills the temporary store with invented things: eight owned items (one with a
52-letter name, one un-valued, one worth less than it cost, one with every field and long
notes), two sold (a gain and a loss), three wanted, one active plan and one completed. Its
photos are drawn in code, some items have none, and those show their drawing (§14 D9). It is a new argument because no existing seed has
photos or notes, and changing one would move other tests' starting state. It is gated like the others: only on
the in-memory store.

A set of screenshots is: launch with `-uiTesting -seedLook`, `simctl ui <id> appearance
light|dark`, and a fixed list of screens. Since tests start on Automatic, the app follows.
Files go to the scratchpad, never the repository.

`scripts/verify.sh` reads `TROVE_DESTINATION` if set, so the UI suite can run on the
375 pt simulator; without it nothing changes.

## 11. What is untested, and limits that ship

- **Margin numbers in a live list** are hidden from accessibility, so UI tests can't read
  them. `RuledRow` is rendered in tests; sorting, filtering and dragging are checked by
  eye (T013, T021).
- **VoiceOver itself** isn't run by an agent. Tests read the element's label, value and
  adjustable trait. Hearing it is a step for the person, optional at the checkpoint.
- **Overlap** is checked by eye. The layouts can't overlap by construction outside the
  overlays (number, photo badge, arrow), which are rendered in tests.
- **While typing**, a value longer than its field shows the part around the cursor. It is
  shown in full before and after.
- **A long word in a name** breaks across lines at the largest sizes.
- **Glass** can't be rendered in a stack by `ImageRenderer` (`018`). Only the + button has any
  after §14.
- **Hosted screens** see only text that SwiftUI draws. A field's own text and hint, a
  segmented picker, a navigation title and an alert aren't seen; nor is a word broken in
  the middle. A sheet is measured only where `HostedScreen` lists it.

## 12. Tests: replaced, re-pointed, untouched

**Deleted with what they guard**: `DesireDialTests`, `DesireGaugeTests`,
`ConditionFieldLayoutTests`; the UI tests
`testTheConditionRowIsOneScrollingRowAndOpensOnTheSelectedGrade` and
`testThePurchaseSheetsConditionRowIsOneScrollingRow` with their helpers. Their dial and
gauge color rules go in T004a, their touch mapping in T009 and T010. Replacements: G2, G4,
G10 to G12.

**Re-pointed, same claim**: `ThemeTests`, `FontRegistrationTests`,
`DestructiveColourPolicyTests`, `ThemeWiringTests`, `ItemListHeaderLayoutTests`,
`AppearanceStoreTests`, `AppearanceChoiceTests`, `DesireLevelTests` (one test's words),
`ImportReview`'s contrast suite, the render suites that name a color (`SoldItemRowTests`,
`TrendArrowRenderTests`, `MarketValueSliderTests`, `SellPlanMarketLinesTests`,
`StockPhotoBadgeTests`, `RowThumbnailTests`, `SaveCaptionTests`, `PhotoCarouselTests`), the
seven `*WiringTests` files that name a color or a deleted piece, `ExportSchemaTests`'
`isMono` lines, `MenuPolicyTests`' header comment (Q9's exception), and in the UI suite the
appearance test, the taps on a condition, and `testTheAddButtonKeepsItsSizeAndPlace` (gutter
24 → 26; the bottom stays 24).
`theListTitleRendersTallerThanTheScreenTitle` goes: there is one title now.

**Untouched, and how criterion 12 is shown**: every view-model, model, store, sync,
import, CSV, copy, market and photo suite, and every other UI test, the ones that type into
a form included. A diff in one of them
is a stop, except those §14 names.

**Two more, found at T013d**, where the header changed place under the test and not the
behavior. `tapOutsideMenu` tapped at the top left, where sort now sits, so its tap landed on
the open menu; it taps low on the left instead. `testARowIsDraggedToTheTopAtTheLargestSize`
expected "Items" to be the first text and one swipe to clear the header; it reads the first text
from the screen and scrolls until the bar covers nothing of the row. No order it asserts changed.

## 13. Guards that can fail (each with the mutation that turns it red)

| # | Claim | Test | Mutation |
|---|---|---|---|
| G1 | Tokens are the prototype's | `ThemeTests` pins, both modes, hand-typed | one digit changed |
| G2 | Every text pair is at least 4.5 | new `ContrastTests`, the list in §1 | light `label` at 7F7464; dark `red` at D4705A; `onBrass` dark at ink; `onSoft` given `label`'s value |
| G3 | `soft`, `tint` and the fills are used only by their owners | `ContrastTests` scan, with a count per file | `.background(theme.colors.soft)` in a screen |
| G4 | No dark fill in light mode; bar colors differ | `ContrastTests` | `brassFill` at 4A3010; two swatches equal |
| G5 | The seven faces are registered, and only those | `FontRegistrationTests`, bundle list = roles' names | a Plex file back in the plist; a name misspelled |
| G6 | Every role grows; `total` grows less than `body` | new `TypeGrowthTests`, line height at default and largest | `fixedSize:` in the builder; `total` relative to body; the margin number held at xxLarge |
| G7 | An open screen follows a size change | `ScreenHost`, category changed on the mounted window | `fixedSize:` in the builder |
| G8 | Nothing is shortened on any screen, 375 pt, three sizes, both modes | new `ScreenFitTests` | `lineLimit(1)` on a row's name; money's scale factor removed |
| G9 | The rule stops short, is absent on the last row; the number moves nothing | new `RuledRowTests`, content edge equal with no number, 1 and 1284 | rule full width; number in the `HStack` |
| G10 | Keep's words; condition's numbers, all six both ways | `DesireLevelTests`, new `ConditionGradeTests`, literals | `allCases` order used; two words swapped |
| G11 | A tap sets the value and the word; VoiceOver's label, value, stepping and its ends | new `RatingFieldTests`; UI test on form, page and purchase sheet | word read from the first value; step past 5 |
| G12 | Saved ratings, grades and levels are unchanged | `ConditionGradeTests` opens `pre-016.store` and compares with its note; it holds no Broken item, whose saved text `ModelTests` pins | a raw value renamed, `broken` included |
| G13 | A drawn destructive control is `red` | `DestructiveColourPolicyTests` | `.tint` removed from the Sell Plan's Delete |
| G14 | None saved → Automatic; saved wins | `AppearanceStoreTests`, with the key and saved words typed as literals | fallback `.dark`; key renamed |
| G15 | At the largest size every screen and empty state is reachable and passes Xcode's audit; search keeps its focus | new `TextSizeUITests` | the whole header pinned with the bar at the accessibility sizes, run on "Trove SE"; a 30 pt chip; the header outside the shared container |
| G16 | Hit areas are at least 44 and cover the shape | `ControlSizeTests`; UI tap at a chip's and an outline button's edge | `contentShape` removed |
| G17 | The PDF keeps text, sizes, pages and columns | `PDFComposerTests` against the recording | tracking 0; line-height style removed; 10.5 → 11 |
| G18 | `-seedLook` refuses a stored collection | `UITestSeedTests` | gate removed |
| G19 | Scrolled to the end, the last row is wholly above the + button, default and largest size | UI tests on Items and the Wishlist | the content margin removed |
| G20 | A resting field shows its whole value or hint, at three sizes; Return ends typing and adds nothing to the name | `ScreenFitTests` with the 52-letter name; a UI test typing a return | `lineLimit(1)` on the resting text; the field given `axis: .vertical` |

## 14. Amendment: closer to the prototype (2026-12-23)

Requirement: `spec.md`'s "Amendment, 2026-12-23", Decision 5, criterion 12. Built now: the
Items list, the item page, the item form and the shared pieces they use. Every other screen
follows after the person has looked again. The prototype (`style.css`, `template.js`,
`prototype/*.jpg`, 390 pt wide) wins on size, spacing, weight and alignment unless it breaks a
criterion; those cases are under "Conflicts" below. Where §1–§13 disagree with this section,
this section wins.

**What the other screens get meanwhile.** A shared piece changes once, for everyone. So the
Wishlist, Plans, the Sell Plan, Settings and the Overview get plain header controls, tabs,
drawings, the 56 × 42 tile, the shorter section rule and "Electric, Keep 2" at once, on their
present arrangement. The interim measures are three: `titleLong` keeps their titles at 36,
`TitleRowLayout` and `ItemsListHeader` stay for them, and their forms keep stacked fields. They
must work and pass; nobody judges their look until T016 and T017.

### D1. Colors

`tile` and `drawing` (§1). They are the prototype's photography pair, used for every category
(the spec keeps tints for stage 3). Only `GearDrawingView.swift` may name them. `tile` joins
G4's list of fills. `drawing` doesn't: it is a line color, at 0.097 just under the 0.10 floor
for fills, and its shaded parts are at most part-strength over `tile`.

### D2. Drawings

**Which one.** `GearDrawing` is an enum of the 21 names with one pure function,
`GearDrawing.matching(categoryPath:name:)`, `nonisolated`, no SwiftUI. The table is a literal
array of (phrase, drawing).

1. The path is split by `CategoryPathHelper`; each segment, then the name, is folded (case,
   diacritics), and split into words at anything that isn't a letter or digit.
2. Segments are tried from the last to the first, then the name. The first that matches wins.
3. A phrase matches **whole words in a row**, never part of a word. The last word may be plural:
   `s`, `es`, or `y` as `ies`. So "Lamps" and "Preamps" aren't "amp" and "Bagpipes" isn't "bag".
4. Inside one segment a specific phrase beats a general one (rule 6), then, in a
   category, the one nearest the end, then the longest, because English puts the thing last:
   "Camera Bags" is a bag, "Electric Guitar Amps" an amp, "Leica M Lenses" a lens. In a name the
   longest comes before the nearest, because names list extras last: "Contax G2 with 45mm lens".
5. Nothing matches: `case`.
6. **A general word leaves the variant to the name.** `camera`, `film body`, `medium format`,
   `large format`, `guitar` and `electric guitar` say what a thing is, not which drawing. When
   one is the path's match, the name is tried against that family's phrases only (cameras:
   `slr`, `range`, `compact`; guitars: `strat`, `lespaul`). If none match, the general word
   keeps its own drawing. The name never moves an item out of its family, and a specific word in
   the path never defers.

| Drawing | Phrases |
|---|---|
| `slr` | camera, slr, dslr, mirrorless, medium format, large format, film body |
| `range` | rangefinder; models: leica m, leica mp, leica m2 to leica m11 (each written out), contax g1, contax g2, bessa, mamiya 6, mamiya 7 |
| `compact` | compact, compact camera, point and shoot, point shoot, instant camera; models: contax t2, contax t3, x100, x100s, x100t, x100f, x100v, x100vi, ricoh gr, olympus xa, mju, minilux, rollei 35 |
| `lens` | lens, camera lens, filter, teleconverter, extender |
| `tripod` | tripod, monopod, light stand, mic stand |
| `head` | ball head, tripod head, gimbal head, gimbal |
| `clamp` | clamp, plate, quick release, l bracket, bracket |
| `bag` | bag, camera bag, backpack, sling, pouch, gig bag |
| `strat` | guitar, electric guitar, acoustic guitar, bass, bass guitar, stratocaster, strat, telecaster, jazzmaster, ukulele (not "tele", which is also a lens) |
| `lespaul` | les paul, single cut, sg |
| `amp` | amp, amplifier, combo, amp head, guitar amp, guitar amplifier, bass amp, bass amplifier |
| `pedal` | pedal, stompbox, effect, pedalboard |
| `keyboard` | keyboard, synth, synthesizer, piano, organ |
| `mic` | mic, microphone |
| `headphones` | headphone, earphone, earbud, iem, in ear monitor, headset |
| `turntable` | turntable, record player, cartridge, tonearm |
| `speaker` | speaker, loudspeaker, subwoofer, studio monitor, cabinet, cab |
| `hifi` | hi fi, hifi, stereo, receiver, preamp, preamplifier, phono stage, power amp, power amplifier, integrated amp, integrated amplifier, headphone amp, headphone amplifier, dac, streamer, cd player, tuner, tape deck, cassette deck |
| `computer` | computer, laptop, desktop, macbook, imac, tablet |
| `display` | display, monitor, screen, tv, television |
| `case` | case, flight case, and everything else |

The model phrases are ordinary rows of the table, so they also work when no part of the path
matched and the name is tried on its own.

Two exceptions, for words that mean another thing beside others. When any segment of the path
has the word audio, audiophile, hifi, "hi fi" or stereo, `amp` and `amplifier` give `hifi`, and
`monitor` gives `speaker`. When any has computer, laptop, desktop, pc, mac, imac or macbook,
`keyboard` gives `computer`. "Photography", "Music" and "Audio" are not in the table: matched on
the way out, they would stop the name from being asked.

**The files.** Two imagesets per name, `Gear/<name>-small` (tiles under 90 pt) and
`Gear/<name>-large`, vectors kept, as `ActionSell.imageset` does. The originals are untouched.
`scripts/gear-drawings.sh`, run by hand, writes the imagesets by text replacement alone:
`currentColor` → `#000`; the root's `color="#000"` dropped; `style="fill: var(--tile, #F3E6D0)"`
→ `fill="#fff"`; and `stroke="#000"` beside each `stroke-opacity`, which iOS ignores on an
inherited stroke. No reliance on Xcode resolving `currentColor` or a CSS variable.

**Drawing them.** Not as template images, which was the first idea: `range`, `slr`, `compact`
and `head` cover the lines behind the lens with a shape in the tile's color, and a template
image turns that into a solid disc. The assets are black on white covers, rendered as
originals, and used as a mask:

```swift
theme.colors.drawing.mask {
    Image(asset).resizable().scaledToFit()
        .background(white).compositingGroup().colorInvert().luminanceToAlpha()
}
```

Black at 12 % opacity becomes the drawing color at 12 %, and a white cover becomes clear. One
asset serves both modes. **To verify first in T013b2**, by G23: that a part-strength area comes
out as its plain blend. **If it doesn't**: the drawings without a cover become plain template
images. For the four with one, the script splits the file at the cover into three template
images (what is behind; the cover without its outline; what is in front), stacked in `drawing`,
the ground's color, `drawing`, and dimmed as one group. No color is baked in. The split loses
no line: in all four, both sizes, the next shape after the cover is the same circle, outlined.

**Where.** `GearDrawingView(drawing:size:)` is the only file that names the assets.
`RowThumbnail`, `PhotoCarousel` and `PhotoPickerField` take a `drawing:` argument with no
default, so the compiler finds every caller. The drawing fills a 4:3 tile (56 × 42, and
104 × 78 (118 × 88.5 since D12) in a form) and is 286 wide in the page's frame, 240 in a sold page's. A photo, stock included, always wins; one that won't
decode shows the drawing. On a sold item the drawing is at 0.6, the photo is not dimmed. The
outlined tile for a wish waits for T016.

**Never data.** The drawing is chosen while drawing a view and stored nowhere. It is hidden from
VoiceOver, the page's empty frame included.

### D3. Type

- `title` 47, `titleLong` 36, `barTitle` 18 (§2). `ListTitle` and the aliases that other screens
  use move to `titleLong` in the same commit.
- **Tracking and line height come with the role.** One modifier, `.serif(_ role:)`, sets the
  font, the tracking and the line height, as `.eyebrow()` does for small caps: titles −0.022 em
  and line height 1.02 (it was 1.1); `total` −0.03 em; every other serif figure and heading
  −0.012 em, except `barTitle`, `numeral` and `moneyInput`, which keep the font alone. Tracking is scaled with `@ScaledMetric` on the role's own curve. Titles and `total`
  start 2 pt left of the gutter, so the letters line up. Screens not converted keep `.font(…)`.
- **`PageTitle(text)`** picks the size by measuring, with no state and no first wrong frame:
  `ViewThatFits(in: .vertical)` over the text at 47 and at 36, both
  `.fixedSize(horizontal: false, vertical: true)`, inside a small `Layout` that offers it the
  height of two lines at 47, measured from a hidden two-line text, not calculated. The layout
  offers a height of **0**, not nil, when the widest single word, measured from a hidden text with
  a word to a line, is wider than the room at 47; then 36 is taken and no word breaks at 47. The
  layout takes the chosen text's own height, which may exceed what it offered. The hidden texts
  are hidden from VoiceOver too. It follows a text-size change by itself. At the largest size
  "Items" stays the larger one and "Hasselblad" takes 36.

### D4. Header controls, and what this undoes

`SortMenu` and `OverflowMenu` change in place, so all four tabs get them. Sort is the order's
word in `body`, `ink`, with a small down chevron; "…" is a 22 pt glyph in `ink`. No glass, no
capsule, no circle. Each has a 44 pt high area at least. Menus, rows, spoken labels, identifiers
and the busy spinner are unchanged.

`SideTabs` replaces `SideToggle`: two words, 24 apart, 44 tall, over one full-width rule; the
showing one is `ink` in `rowTitle` with a 2 pt `brass` line, the other `muted` in `body`. Each
is a button with `.isSelected`; the pair is a container with today's label and identifier, and
each word asks `show(_:)`. At sizes where both don't fit they wrap. Settings and the forms have
no two-sided switch, so Items and Plans are the only callers.

**Undone, from `018`**: the glass capsules and circle on list headers (Decisions 5, 8, 11 and 15 to 18), the
side toggle, its glyphs, its brass side and its one width (19 to 21), and, on the Items list,
the title centered on the controls with the summary under it (22, 23). Kept: every menu is the
system's, "…" always shows, sort hides when there is nothing to sort. Glass is left on the +
button and the tab bar once T018b is done; until then the bars of screens not yet converted
keep the system's.

**The item page's bar and P3.** The amendment asks for plain controls and a solid header, and
wins over P3 where they differ. The system's bar stays, with its place, its height, its menu and
going back; what changes is the glass and the ground. "…" gets
`.sharedBackgroundVisibility(.hidden)`; the small title is a `.principal` item; the ground is
D5's. That modifier doesn't reach the system's own back button. **Probe first in T013e**, with a
UI test written against today's page: a drag from the left edge, a drag from mid-page, and a tap
on "Back", each return to the list. A leg that fails on today's page is dropped, and said so.

1. Hide the system's back button and add a leading item: a chevron and the parent's name,
   "‹ Items", in `body` and `ink`, 44 pt, spoken "Back", calling `dismiss()`. The word drops when
   the small title needs the room.
2. If a drag no longer works, hide the bar as the Items list does and use `HeaderBar` with the
   same button.
3. If it fails there too, keep the system's back button in its glass, and tell the person at the
   pause. No UIKit bridge to the gesture: it would be a flagged exception for one glass circle,
   and the person can still ask for it.

### D5. The Items list and the scrolled header

From the top: sort at the left and "…" at the right, in `HeaderBar`; the summary in small caps;
"Items"; 18; the tabs; 14; search; 14; chips; 10; the rows. The summary starts 4 below the bar
and the title 8 below the summary.

**Only `HeaderBar` is pinned.** Everything under it scrolls with the rows, at every size, as in
the prototype. That reverses two standing choices, on purpose: `001`'s, that the title, search
and chips stay put, and Q6's "pinned otherwise". The cost is a scroll back to the top to change
the search or the side; the gain is more rows in view once scrolled, and one layout instead of
two. So the screen is one `List` with one branch: a header row, then the
rows or the empty state. `.id(side)` goes; a request from the Overview scrolls to the top. The
empty state's row takes at least the height left under the header, so it stays centered as today.
The tabs and the chips share the header row, where the system's default button style would let
one tap fire every button in it: each has an explicit style of its own.

`HeaderBar(title:scroll:)` is a `safeAreaInset` at the top edge, `page` solid up through the
clock, 44 high at least, with the system's own edge effect hidden. **The bar's touch areas start
14 from the sides; what is drawn lines up with the gutter.** The first letter of the sort word
and the left edge of the back chevron stand at 26, and the last dot of the "…" ends within 3 pt
of the right gutter. The same holds for the item page's bar.

Its hairline fades in once anything has scrolled, and the small title once the large one is
wholly under the bar; both 0.2 s, at once under Reduce Motion. The two flags live in a small
`@Observable`, `scroll`, written from `onScrollGeometryChange` and the title's measured height,
and **read only by the bar**: as `@State` read in `ItemListView`'s body they would draw the whole
list again mid-scroll. The small title is
centered, on one line, hidden from VoiceOver, and left out when it doesn't fit between the
controls at 0.8 of its size. At the accessibility sizes the bar is one line of controls and the
same rules hold. The item page uses the same ground and rules under the system's bar; the form
uses them under its own header (D8).

### D6. Rows, sections, ratings

- **Row**: tile 56 × 42; name; 1; `italic` line "Cameras, Keep 3", the path's last part and the
  rating, no category meaning just "Keep 3". `KeepLine` changes for the Sell Plan too. Under
  the price, `rowItalic`: "+$900 vs paid", its words as today, since a bare "+$900" doesn't say
  against what.
- **Currency**: `formattedAsSignedWholeCurrency(currencyCode:)`, which exists, with the item's
  currency; `formattedAsSignedWholeAmount` and its tests go, and the kept one gains cases for
  EUR, GBP and JPY.
- **Muted**: the difference, a sold row's outcome and `TrendArrow`, which only rows draw. Signs,
  words, shapes and spoken labels stay, so criterion 4 holds. Color stays on the item page, a
  sold page, the Sold totals and the Overview.
- **Margin numbers** have two digits at least and no separator: 01, 12, 1284.
- **Stock mark**: 16 pt, 4 from the corner, unchanged on the lower tile.
- **`DetailSection`**: the rule stops 14 before what stands at the right, which is centered on
  the rule's own line; label, 8, rule, 14, content. When both don't fit, it goes under, as
  today, with the rule at full width. The right side is a view builder, with today's word as its
  shorthand: it has two kinds of content now, a word and the `SOLD` tag. Detail rows are padded
  11.
- **Ratings**: a grid 306 wide from 14 left of the gutter, 50 tall, 8 under the rule. Six grades
  share the same 306. The spoken element's frame is the grid. Three to a line at the
  accessibility sizes, as today.

### D7. The item page

Bar; category in small caps; 8; `PageTitle`; 22; photo or drawing, 236 tall, radius 12; 32;
**Your value**; then Keep, Details, Market, Notes, 38 apart. The page's empty frame no longer
collapses to 108 pt.

**Find a photo…**, when offered, stands in that 32: a plain brass text button (`.text`) at the
gutter, 44 tall, 4 under the picture, with "Your value" 24 below it. Same words and identifier.
It was outlined because it fetches, a rule `tokens.md` states for the Market section's buttons;
that rule stays theirs, and T013e writes the exception there.

"Your value" is a section label, the figure in `total` in `ink`, 8, and a sentence in `italic`:
the amount in its gain or loss color, the rest `muted`. `ValueCopy` (pure) decides it:

| Case | Figure | Sentence |
|---|---|---|
| worth more | $3,850 | **+$900** since you paid $2,950 |
| worth less | $950 | **−$749** since you paid $1,699 |
| the same, or a difference that rounds to $0 | $900 | No change since you paid $900 |
| no value | "Not yet valued", in `heading` | You paid $180 |
| paid 0, with a value | $300 | You paid nothing for it |
| paid 0, no value | "Not yet valued" | You paid nothing for it |

The **percentage goes**: the prototype has none, and the spec's example has none. The label,
figure and sentence are one spoken element.

**Sold page**: same order. The photo is 200 tall. The section reads "Sold for", with the `SOLD`
tag at its right, the sale price in `total`, the outcome in its color, and the date and place
beneath, then the sale's note. The prototype's figure there is what the person kept after
fees; Trove records no fees, so the price is that figure. `SaleCopy.saleLine`, used only here,
loses the price it would repeat. Worth now and Paid follow side by side, 18 apart, with 13 pt
sentence-case labels in `muted` over their rules, the prototype's `.stats.two`; T015 uses the
same piece for the Overview's figures.

### D8. The item form

On `raise`. Its own header replaces the navigation bar: "Add item" or "Edit item" in `heading`
at the left, the item's saved name in `italic` under it when editing, and **Cancel** at the
right as a plain `ink` word, where the prototype has an ×. 26 above, a hairline once scrolled.
At the accessibility sizes the header scrolls with the form, Cancel above the title.

One main button at the bottom, reading "Save", spoken "Save item" or "Save changes". That keeps
today's spoken names, which say more, and every UI test that taps them. The sentence under it
stays, and at the accessibility sizes scrolls with the form (§6), as the button's bar alone is
pinned. **The bar loses its rule**: the line above Save in `edit-light.jpg` is Notes' own, full
width (`.area`'s bottom border, 22 above the button, which is `.shb`'s 8 and `.shf`'s 14), and
`.shf` draws none. So Notes takes a full-width rule, the one field that isn't 62 %.

**Rows.** Label in `muted` `body` in a 112 pt column, 16, value; 48 tall at least; the rule 62 %
wide, `brass` in focus and `red` when rejected. Longer values wrap past the rule, as in the
prototype. At the accessibility sizes the label stands above. Values are 15 pt (`body`) instead
of `input`'s 17, money `moneyInput`. Order: Name, Category with its chips under the row, Price
paid, Date bought, Keep, More details with everything it holds today. Notes is small caps over
its text.

`LabelledField` reads its arrangement from the environment, `.stacked` by default; the item form
sets `.beside`. That reaches `CategoryPickerField`, which builds its own label. It is an interim
switch: T014 and T016 set it on the last three forms, and T016 deletes the stacked kind for
everything but Notes. `FieldStyle`, `MoneyField` and their rules (§4) don't change; only who
draws the rule does.

**Photos** lead the form when editing: tiles 104 × 78 (118 × 88.5 since D12), 10 apart, the drawing when there is
none, then an outlined "Add photo" tile with a camera glyph and `brass` words, then Find a
photo… as D7 draws it. **When adding** they stay inside More details, first, as today: the form has to stay quick
(`001`), and the prototype pictures only the edit sheet. The wishlist's form gets the new tiles
through the shared `PhotoPickerField`, in its present place.

### D9. Example pictures

`UITestSeedPictures.swift` draws them with CoreGraphics, so nothing is downloaded, licensed or
committed: 800 × 600, a pale, warm neutral seamless ground that darkens toward one lower corner, a soft
contact shadow, and one shaded form with gradients and a highlight. Four forms: a boxy camera
from the front, a lens standing on end, an amp with grille cloth, and a rangefinder. A crop of the first
and a second light give the Hasselblad its three. They should read as neutral product photos at
56 × 42 and at 236 tall; T013h judges that. If they look artificial there, use fewer photos rather
than polish them.

| Photo | No photo, so the drawing shows |
|---|---|
| Hasselblad (3), Vox, Noctilux (the stock one, credit kept), the wished Leica M6 | Telecaster, Olympus, Sennheiser, Rega, Contax, both sold items, the other wishes |

Five of eight owned rows show a drawing, of five kinds: `strat`, `slr`, `headphones`, `turntable`
and, for the Contax T2, `compact`. `UITestSeedTests` holds one
item with no photo, one with stock, three on the Hasselblad and that each picture decodes: all
still true, unedited. No other test was found that reads the shapes (**check in T013g**:
`ScreenFitTests` and the UI suite).

### D10. What the comparison beside the prototype changed (T013h, decision review)

- **The fade above the tab bar.** Content fades to `page` before it reaches the bar, on every
  scrolling screen above the tab bar: the Items list and the item page now, the rest in Phase 4,
  no sheets. One modifier. Measured from the bottom safe-area edge (the bar's top): opacity 0 at
  45 above it, rising evenly to 1 at 23 below it, solid to the screen's bottom. Over the content,
  under the + button, no hit testing, hidden from VoiceOver, never lifted by the keyboard. No
  branch for Reduce Transparency or Increase Contrast: it is paint. The bar isn't touched.
  Content ends at least 48 above the edge; the item page's 38 becomes 48. This replaces §3's
  "Rows still pass under the glass while scrolling". Not `scrollEdgeEffectStyle(.soft)`: it takes
  no color and no height. G38: light and dark, scrolled mid-list, the strip under the bar is
  `page`; at the end of the scroll the last content is at least 45 above the bar; a tap on a row
  inside the fade opens it.
- **A button inside a section, or beside its rule, is `.small(solid: false)`**: 36 high, tap area
  44. "Find on Reverb…" now; Refresh and the like in Phase 4. Full-width buttons, sheet feet and
  empty states stay 48. G39: its outline is 36 high; a tap 3 pt above the outline works.
- **A chosen chip's word is Inter Medium** at `chip`'s size and scaling (`chipChosen`; amends §2).
  A neighbor may move a point or two. G40: wider when chosen, by 3 pt at most.
- **Chips and buttons**: `RoundedRectangle(cornerRadius:style: .circular)` at today's radii, in
  `TroveButtonStyle` and `ChipStyle` only. Not `Capsule()`: on a two-line chip its curve would cut
  into the words. G41: a 48 pt button's left edge lies within 0.5 of a 24 pt circle.
- **A row's name** takes `.lineSpacing(0.9)`. G42: a second line adds 19.2 ± 0.4.
- **A stock photo's credit** is `italic` 13 throughout, on two lines of its own: "Photo: author ·
  CC BY 4.0", then "Wikimedia Commons ↗", the arrow 4 after the word. The break stands for the
  second dot. No-break spaces after the "·" and inside the license name, so no line ends in a
  dot. Colors, links, tap heights and what is spoken stay. G43: every visible "·" is followed by a
  no-break space; a long author at 320 pt and at the largest size isn't cut; each link still opens.
- **Left**: "Add photo" at 13.5, not 13; the drawing's lines on the form's 104-wide tile, 0.7
  and not 0.9, which would need a third set of assets.

### D11. A refused Save, and notes that keep their lines (T013h, decision review)

**A refused Save**, in the item form now and in the other forms in Phase 4, through shared
pieces. At the largest size it could show nothing: brass beat red on the focused field, and the
sentence stood screens away. On every refusal:
- the rule is red on each rejected field, focused or not, until that field's text changes; then
  §4's rules apply again;
- More details opens first if the year (or another field in it) is rejected;
- the form scrolls to the first rejected field: at the normal sizes the least it can, with the
  sentence pinned under Save as today; at the accessibility sizes the sentence leaves the form's
  foot, stands directly under that field, and is scrolled to with `anchor: .bottom`, just above
  Save. It stays there while the person types and leaves when it does today;
- focus and keyboard stay as they are, and a note that has the focus doesn't pull the form back:
  only taking focus and the keyboard's coming bring a note into view, never a change of the
  sentence's height (G51, UI, normal size: from Notes, Price empty and a wrong year);
- VoiceOver is told the sentence, at high priority so that "Save" doesn't cut it off.
G44, view model: a refusal marks the fields and names the first in form order; changing one
field's text clears only its mark; a second refusal fires again; a fake announcer gets the
sentence once for each. G45, UI, small phone, largest size: Price cleared and Save tapped, the
sentence and the field are both on screen above Save; again from Notes, and with a bad year while
More details is closed. G46, render: a focused, refused field's rule is red.

**Notes.** §4 kept every field the system's one-line `TextField`. In one, editing a note turns its
line breaks into spaces, before this spec too. Notes, Condition notes and a sale's note become
growing fields (`axis: .vertical`), as the wishlist's Notes is; the prototype's Notes is an area
of several lines. Return adds a line in them. Every other field stays one line, with Return as it
is (G20). A growing note
stays above Save: on focus, once the keyboard has settled, the form scrolls just far enough to show
the note, and by one line for each line that would pass its foot; a tap or a new line in the middle
of a long note doesn't jump. G50, UI, small phone. G47: a note with blank lines, opened and saved, is unchanged, and still has them after
a word is typed into it, for each of the three fields.

**A minus sign stays with its figure**, in the list's summary and wherever an amount can wrap.
G48: no break is possible between the sign and "$". The sign is
followed by a word joiner, which the PDF drops and CSV and saved data never get; four copy and
currency suites' expected strings gain it, and `MarketVocabularyTests` looks for the year's
message in `ItemFormViewModel`, where it now lives. Those are the exceptions to §12's list.

### D12. What the independent review changed (T013i)

- **A row that scrolls sideways in a form reaches the screen's edges**, with the margin inside it:
  the category chips and the photo tiles, as `ChipScroll(inset: gutter)` does on the lists. Drawn
  past a frame that stops at the margin, a chip or a tile's × there can't be tapped. G49: a tap in
  the form's side margin on a chip, and on a photo's ×, works.
- **Items' owned rows are a view of their own** that is given the rows, whether they can be
  reordered, and closures, and never the view model. That, and not a drag test, is what keeps the
  rows from reading it: T013d and T013d1 found that no drag test turns red. Phase 4's lists copy it.
- **The form's tiles are 118 × 88.5**, not 104 × 78, 10 apart. In the prototype the values start
  under the second tile's left edge, at 114. The wider label column moved the values to 128, so the
  tiles follow and the two edges meet again.
- A sold page's outcome is written in the item's own currency, as its price is.
- One home for the name's line spacing; `PageFigure` and `StatColumn` leave `SoldMark.swift`.
- **Left**: search at 17 pt is the prototype's own size.

### D13. Two answers at the pause (the project's coordinator, 2026-12-24; not the person's words)

- **"No change" in the Items list**, where the value equals the price paid, in place of "+$0 vs
  paid" (D6), by the same rule as the page's sentence: when the difference rounds to nothing. It is
  what VoiceOver reads there too. A sold row's words stay.
- **An optional price that can't be read refuses the Save**, as a missing one does (D11): a red
  rule, a sentence at the field, spoken; never saved silently without it. The typed text stays in
  the field until the person changes it. An empty field still means no value. In the item form
  now, for Current value; the other forms' optional prices with T014 and T016, through the same
  pieces. G52: view model, unreadable text refuses, empty saves as none, a corrected price saves;
  G53, UI: text put in Current value and Save shows the sentence, and the form stays open.

### D14. Words in the tab bar (spec amendment, 2026-12-24)

**Target**, from the prototype: no icons; the words in Inter Medium 14.5, `ink`; the chosen one in
`onTint` on a `tint` capsule 46 high, 5 inside a `raise` bar 56 high; each word centered in
its place, top to bottom. Four words fit 375 pt whole.

**Built as step 2: a small bar of ours** (probe and decision review, 2026-12-24). The system's bar
can center words, but iOS 27 ignores every public setting for the color of the chosen shape: gray
in light, near black in dark. So it can't be pale brass.

The system `TabView` still holds the four tabs and their state, its bar hidden on each tab.
`WordTabBar` lies over it: 56 high, 27 from the screen's bottom, so its top is 83 up, where the
system's was. The names are written once, there; the `Tab`s carry no label. It is paint, not glass.
The words stay one size, as the system's do, and the large-content viewer shows them bigger. Each
place is a full rectangle to the finger.

**Room.** An inset around the stack or the `TabView` doesn't reach the screens inside. So each root
takes `.roomForTabBar()` in `ContentView`, and every push goes through `tabDestination(for:)` or
`tabDestination(item:)`, which add it. No screen calls `navigationDestination` itself. The room is 83
less the safe area already there, and nothing above the keyboard, which covers the bar.

**Tapping.** `AppRouter.tapTab` decides. Another tab opens as it was left. The current tab goes back
to its first screen, from any depth; at its first screen it scrolls to the top, on all four, through
one modifier, `returnsToTop(on:to:)`, which holds a `ScrollViewReader`. The Overview's and the
Wishlist's open screens move into the router. Nothing is stored.

**VoiceOver.** A container with the tab bar trait and the label "Tab Bar"; each word a button, the
chosen one selected. UI tests see it as "Other" and find it through one helper. What VoiceOver says
("tab, 2 of 4") is the person's to hear.

The icons' assets stay for the empty states. Stage 3 changes the names and width here, not the screens.

- **G54**, `ContentView` hosted at 375 pt, both modes, default and largest: four names whole, one line
  each; the bar inside the gutters; in each place the ink is 13 high at most and centered within 1;
  the container has the tab bar trait. Red: the word at 20 pt; an icon above it; moved by 3; no trait.
- **G55**, UI and `AppRouterTests`: four buttons in order, one selected after each switch,
  `app.tabBars.count` 0 on every tab; the current tab returns from an Overview category, an item, a
  plan, and the Sell Plan two deep from a wish; again when scrolled, its first content is back, on all
  four. Red: `tapTab` returning early; `.isSelected` removed; the hidden bar back on Plans;
  `returnsToTop` off the Wishlist, then Plans.
- **G56**, hosted, each tab chosen in turn, both modes: behind the chosen word `tint` within 0.05, behind
  the others `raise`; every word 4.5 to 1. Red: fill as `raise`; all on `tint`; the chosen word in `raise`.
- **G58**, no screen forgets its room. A scan: `.navigationDestination(` only in `WordTabBar.swift`, every
  `NavigationLink` is `NavigationLink(value:` (no running test reaches a push nobody has written).
  And UI: at the end of the scroll the last content is above the bar on the Overview, Plans, an item and a
  wish. Red: Plans' push put back; the room off each `tabDestination`; off the Plans root.

### D15. Prices as people paste them (spec amendment, 2026-12-24)

`MoneyEntryFormat` reads what `moneyInput` reads, and also an amount with spaces around it (no-break
ones too), with one currency sign before or after it, and with separators. **Only the sign
the record's own currency is written with**: "€1,200" in a dollar item is refused, never saved as
$1,200. We read the figure ourselves: the locale's grouping separators are dropped before the decimal
one, so deleting digits from "1,200" gives 120, then 12. One after it, or a third decimal, is refused: it
marks another country's figure ("1.200,50" and "1.200" in US), which the system's parser read wrongly and silently. The field shows the plain figure once it is left. The sentence for a
refusal stays. Sale, purchase and wishlist forms take `entry:` and the refusal of D11 for every
money field, optional ones included; then `LabelledField`'s `amount` kind goes. G57: a table of literal texts, US and German
locales: "$1,200", "1,200 $", " $1,200.50 ", "1200", "1,20" while editing, "€5" refused in dollars, "$" alone, "12 or 13",
"$1,200 obo", "-5" as today; and one view-model case per form: pasted, unreadable, empty.

### Conflicts with the amendment

| What | Why not | Nearest thing |
|---|---|---|
| The system's back button without glass | the API doesn't reach it; hiding it may cost the swipe back | D4's three steps, in order |
| Template images for the drawings | four carry an opaque cover | a mask (D2) |
| The small title, always | a long name doesn't fit between the controls, and names are never cut | left out, D5 |
| The label column at 98 | "Condition notes" and "Current value" don't fit | 112 |
| Five numerals to 306 | condition has six grades (Decision 3) | six in the same 306 |
| Two-line titles with even lines (`text-wrap: balance`) | SwiftUI has nothing like it | lines fill from the first |
| Weights 380 and 550 | static files (Q1) | Regular and Medium |
| "Update value", condition and the chart on the page | later stages, or the form | as today |

### Tests this changes

`ItemListHeaderLayoutTests` keeps only what the Wishlist and Plans still draw (36 pt titles,
stacking, controls of one height) and loses its glass and Items cases.
`HeaderControlsWiringTests` keeps identifiers, spoken labels, no hints and the busy branch.
`MenuPolicyTests`' glass rule allows `AddButton.swift` alone. `ItemListSidesWiringTests` and
`PlansWiringTests` name `SideTabs`; the control-row order test goes, since the two now stand
apart. `SoldStateWiringTests`: the page's order, and `SoldItemRow` leaves the colored
list. Also re-pointed: `ContrastTests`' owners, `ThemeTests`, `TypeGrowthTests`, `ScreenFitTests`'
expected texts, `ItemListScreenTests`, `ItemDetailScreenTests`, `RowThumbnailTests`,
`PhotoCarouselTests`, `RuledRowTests`, `RatingFieldTests`, `FieldStyleTests`,
`TrendArrowRenderTests`, `SoldItemRowTests`, `CurrencyFormattingTests`, `SaleCopyTests` and
`ProvenanceWiringTests`. In the UI suite: `showSide` and the readings of the switch's value (a
tab is tapped and `isSelected` read; every caller unchanged), the gutter in
`testTheAddButtonKeepsItsSizeAndPlace` (26 as a number, since the "…"'s touch area moved to 14),
`testAChipAndAnOutlineButtonRespondAwayFromTheirWords` (its outline button was the page's Find a
photo…; it takes Find on Reverb…, whose notice opens the same way), and
`testEachSideOpensAtItsFirstRow` (scrolled to the end, back up to the tabs, switched: the tabs
don't move, and the first row is the side's own). **Everything else in §12's untouched list stays so.**

### Guards

| # | Claim | Test | Mutation |
|---|---|---|---|
| G21 | `tile` and `drawing` are the prototype's, and one file draws them | `ThemeTests`; `ContrastTests`' owner scan (G3) and fill list | one digit; `theme.colors.tile` in `SettingsView`; `tile` at `drawing`'s value |
| G22 | The right drawing: whole words, plurals, inner part first, then outward, then the name | new `GearDrawingTests`, about 60 literal pairs for cameras, guitars, audio, computers, and the traps: Lamps, Preamps, Bagpipes, Camera Bags, Electric Guitar Amps, Rangefinder Cameras, Heads under Amps, Amps under Audio, Keyboards under Computers, É. Under Cameras: Leica M6, Contax T2, Olympus OM-1, and "Leica M6 case", still a camera. Mamiya 7 II under Medium format; a Les Paul under Guitars | `contains` for words; outermost first; the name first; the plural rule off; either exception off; the family rule off; the name allowed out of its family; a general word allowed to beat a specific one |
| G23 | Each asset is its original transformed, and part-strength areas keep their strength, both modes; the four covers hide what is behind | new `GearDrawingAssetTests`: all 42 against the originals' text; pixels of `case`, `range` | one opacity edited in an asset; `.renderingMode(.template)` for the mask |
| G24 | A drawing is never stored, exported or spoken | an item saved without a photo has none, its export record carries none and its PDF page draws no image; the hosted page finds no image element (a row is one combined element, so none can show there) | the form given a rendered drawing as a photo; `accessibilityHidden` removed |
| G25 | 47 to two lines, 36 beyond or when a word is too wide; follows the size | new `PageTitleTests`: "Items", "Hasselblad 500C/M", the 52-letter name, three sizes, 375 pt. The 52-letter name is drawn whole at 36, on three lines at the default size (T013 counted three on Trove Look 2; if 375 pt takes four, the test says four and the Done note too) | the word rule removed; three lines allowed at 47; both texts at 47; `fixedSize` removed |
| G26 | Serif titles and figures are tracked, and grow so | `TypeGrowthTests`: width against the untracked text | tracking 0; tracking unscaled |
| G27 | The section rule stops 14 short and the word is centered on it | `DetailSectionTests` | the rule at full width; the word on the label's baseline |
| G28 | Numerals start 14 left of the gutter in 306, five and six; a tap lands on its numeral | `RatingFieldTests`; the UI tests that tap one, unedited | equal shares of the whole width |
| G29 | 01, 12, 1284 | `RuledRowTests` | the plain number |
| G30 | The value sentence, all six cases, three currencies | new `ValueCopyTests` | the sign dropped; 40 cents read as a gain; paid 0 as a gain |
| G31 | Rows have no green or red; the page colors only the amount | render tests on `ItemRow`, `SoldItemRow` and the value section, gain and loss, both modes | the row's color put back; the whole sentence colored |
| G32 | Scrolled, nothing shows through the bar or the clock; the hairline and the small title are there, and aren't at rest | `ScreenHost` at 667 pt, first asserting that the window's top safe area is above 0; then the list and the page scrolled 300, pixels of the bar, default and largest size | the ground not reaching the top edge; the title shown at rest |
| G33 | A drag from the edge, a drag from mid-page and "Back" each go back, after scrolling too | UI test | the page put up with `fullScreenCover` instead of pushed → both drags; the back button's action emptied → "Back" |
| G34 | Sort, "…", tabs, Cancel, Back and Add photo have 44 pt; in both bars what is drawn starts at 26 and the "…" ends within 3 of the right gutter | `ControlSizeTests`; a UI tap at a tab's edge; `ScreenHost` pixels of each bar | `contentShape` removed (for sort and "…", which the system answers whole, the 44 pt frame removed); the bar's inner padding removed |
| G35 | One Save, and Cancel; label and value on one line at the default size and stacked at the largest; the rule is 62 % and turns `brass` and `red` | `FieldStyleTests`; `ScreenFitTests`; a UI count of the buttons saying Save | a second Save in a toolbar; stacked at every size; the field's own rule left on |
| G36 | The example collection shows photos and drawings, and no picture is flat | `UITestSeedTests`, two new cases: the counts; more than 500 colors in each, a floor only (T013h judges how they look) | a photo on every item; one picture filled with one color |
| G37 | One tap in the header row fires one button; an empty side is centered in the room under the header | UI test: "Sold" changes the side and leaves "All" chosen, a chip leaves the side alone; `ItemListScreenTests` for the empty state's place | the tabs on the default button style; the row without its least height |

### Limits

- **The category speaks first**, as the spec says; the name only picks the kind of camera or
  guitar under a general category. A model not in the table gets the SLR or the Strat. An
  acoustic guitar gets an electric one.
- With no audio word in the path, "Headphones/Amps" gets a guitar amp, "Monitors" a computer screen
  and "Tuners" a hi-fi unit.
- Categories in other languages get the case, unless a word is shared.
- `ScreenHost` can't drag; G33 and the feel of the scrolled header are the UI suite's and T013h's.
- The unit tests compare sizes with numbers copied from `style.css`. Whether a screen looks like
  the prototype is T013h's comparison, the reviewer's in T013i, and the person's.

## As built (close-out, T022, 2026-12-25)

The sections above were corrected as the work went, so they describe most of what was built.
This one has what they don't say, or say differently.

### Where it differs from the sections above

- **The Overview's title is "Trove" at 47 pt**, a `PageTitle` in mixed case like the other
  titles. Q3 has it in `heading`, tracked, in capitals.
- **`HeaderBar` is 48 high**, as the prototype draws it. D5 says 44. The item page keeps the
  system's bar, which is 54, so its "…" and small title sit 2 lower and its line 6 lower than
  the prototype's.
- **The item page's back button keeps its glass circle**: D4's third step. Hiding the button, or
  the bar, lost both ways of dragging back.
- **All three lists scroll their header away and pin their controls**, through `TabList`. That
  replaces what Q6 and §3 say about Plans and the Wishlist.
- **The sort's word may shrink to 0.7** on every screen. "Alphabetical" broke inside the word on a
  small iPhone at the largest size.
- **The purchase sheet has Cancel and no title**, which is `015`'s decision, and opens at full
  height so that the condition numerals show.
- **A refused purchase is shown in its sheet.** The alert that followed the closed sheet is gone.
  All four forms share `SaveRefusals` and `FormLayout`.
- **A typed amount stops short of 1,000,000,000,000** (`MoneyEntryFormat.limit`). D15 sets no
  limit, and a larger one could overflow a sum. An import has no such limit yet.
- **The value step scrolls**, and a scroll begun on the slider changed the amount. So a drag has to
  go 15 pt before the knob moves, and then the knob hops to the finger. A tap still sets it.
- **Two faults of the wish form are fixed on the way**: a refused save left its edit pending, and
  a new wish could then be stored twice; and saving an edited wish could change its photos' order.
- **G24 has no test for a row.** A row is one spoken element, so an image in it can't show up there.
- **G19 says little about the Sold side at the default size**: its example rows don't fill the screen.
- **`SaleOutcomeTests` was edited**, though §12 says otherwise. `isLoss` went with its last caller,
  and `GainOrLossTests` holds the boundary at zero.
- **T014's note is out of date**: it says that only source scans cover a sale the store refuses.
  Since T019b `ItemDetailViewModelTests.aRefusedSaveRollsBackAndReReadsWhatIsStored` refuses the
  save for real, for all five ways to change a sale. The four purchase hosts still have only
  scans, and `SaleRollbackTests` for what is stored.
- **T014a's note says that nothing guards the tab words' touch height.** Since T020
  `testATabAnswersFromTheTopOfTheBarToItsEnd` does.

- **The tab bar holds two values outside the theme** (`WordTabBar`): its shadow's black, and its
  words' fixed 14.5 pt font, which must not grow. The scan for colors reads `Trove/Views` only.

### What was measured

- **Inter sets 6.2% wider than the old text face** in the PDF, which moved rows to other pages. The
  tracking of −2.5% puts all 211 lines of the example back (§9).
- **Scrolling 240 rows with drawings**, 60 Hz, Release build: 0.3 to 0.7% of frames dropped, against
  0.1 to 0.3% with plain color. No picture of a drawing is kept.
- **The mask draws the 42 drawings as a browser does**: at most 0.24% of pixels differ.
- **The seven typefaces** are 2.3 MB. The app is about 1.2 MB smaller for losing the old six.
- **The hosted screens** took the unit suite from 25 to 53 seconds when they came in (T005, 33
  screens; there are 64 now). `TextSizeUITests` takes about 27 minutes on each phone.

### What a test can't tell you here

- **A list row must never read the view model**, or a dragged row can be drawn out of order. No
  drag test turns red when one does. `OwnedRows` and `WishlistRows` are given plain rows and
  closures, and that is the guard. The Overview reads its rows before the `ForEach`, unguarded.
- **The weakest excuses in `TextSizeUITests`** are for findings on an element the audit can't
  name. They are excused by screen, some by analogy with another screen.
- **Xcode's contrast audit can hang** at some scroll positions. The suite tries again 40 pt further
  up. If the log says "timed out", restart that simulator before believing anything else in it.
- **The simulator's software keyboard drops its connection** once in a full run, and the focused
  field loses the focus. A test about focus gives its field an `inputView`.
- **A test that swaps a field while it has the focus hangs** and doesn't fail. Give a mutation
  script a time limit.

### What is untested

§11 and §14's limits, and these:

- **VoiceOver by ear**: the ratings, the tab words ("tab, 2 of 4"), and whether a list says "row 3
  of 12" by itself.
- **A sale confirmed after its item was deleted on another device**, while the sheet is open and the
  page hasn't noticed (`specs/SYNC-CHECKS.md` 3.18).
- **Setting a value from real Reverb prices.** Reverb's address for a product has changed, in code
  merged before this spec, so the step was seen with example prices only (`specs/ROADMAP.md`).
- **Return to top without motion.** It follows Reduce Motion, which a hosted view can't set.
- **A fast scroll on a 120 Hz phone, and iOS 26.** No run on iOS 26 is recorded.
- **A delete alert left open while the phone turns dark** keeps the light brass on its Keep button.
