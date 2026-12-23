# 025 — New Look: Plan

**Status**: **Final** (2026-12-22) — signed off by the `skeptical-reviewer` after one fix round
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
`Condition`'s number, the appearance default, and one PDF field flag.

## Readings for sign-off (not open questions — the plan builds to each)

- **R1 — The arrangement of every screen stays.** The prototype's photo below the title,
  condition set on the item page, "Update value" and 47 pt titles belong to its new
  screens. The spec keeps screens as they are until stage 3 and says nothing moves
  (criterion 12). The item page keeps its photo first, and condition is set where it is
  today: the item form and the purchase sheet.
- **R2 — "Reads the same" in criterion 6 means the saved number, grade and level.** The
  spec itself gives new words to keep levels 2, 4 and 5.
- **R3 — "Nothing cut off" at the default size covers names too** (criterion 8). Names in
  rows wrap at every size; today they end in "…". Money stays on one line.
- **R4 — A menu, alert, navigation title or tab label keeps the system's font** (P3).
  Trove's fonts are for what Trove draws, the glass header buttons' labels included.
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
- **Q3. The page title is 36 pt, not 47**, on lists and item pages alike. The lists' title
  shares its row with three glass controls (`018`), and item names here carry the
  maker's name. 36 is the prototype's own size for a piece's name in its review screen.
  It is one number, and the person sees both at the pause (T013). The Overview's TROVE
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
  screen. At every other size the header stays pinned as today, and an empty state that
  doesn't fit under it scrolls by itself.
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
- **Q10. The glass header controls take `ink`** instead of `Color.primary`, so
  `NoHardcodedColorsTests` loses its exemptions. The side toggle keeps brass on its
  first side (`018` Decision 20).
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

**Swipe actions** have white labels drawn by the system, and white on Dusk's brass or red
is near 2.3 to 1. So those three fills are the same in both modes (6.1 to 6.3 with white
by hand). Every swipe button takes one of them in T004a: Delete red, Sell and Buy brass,
Edit and Copy neutral. **To verify in T011** that the label really is white on the build's iOS.

**The Overview's category bar** (`categorySwatches`) drops green and red, which now mean
something: it becomes brass and two paler steps of it, then `label` for the rest. Start
from 86581A / B98B4C / DDC08E and DBA850 / A07A3B / 6E5730, and adjust until each
neighbor differs by today's minimum distance.

**Left for later stages**: category tints, chart classes, the prototype's tab bar, dock,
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
| `title` | Display 36 | largeTitle |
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
| `glassLabel` | Inter Medium 11 | caption2 |

Sizes this table left open, settled at T004b with the roles it already has: the glass header
controls' labels keep today's 11 pt as `glassLabel` (Inter Medium 11, not capitals, caption2);
the market median is `rowFigure`, below Worth now and Paid; a wish's estimated cost is
`figure`; Worth now and Paid are both `stat` in `ink`. Confirmed by T004's review.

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
small 36 (18), chip 38 (19); thumbnail 56 (radius 8); photo radius 12; bar 5 (3);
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
  content, brass italic. An overlay takes no room, so it can't push anything (P1). In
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
that the UI test settles. Rows still pass under the glass while scrolling, which is what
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

`TitleRowLayout` (the lists' header) gains one rule: when the controls plus the title
at its smallest scale don't fit, the title goes above and the controls below, wrapped. Its
geometry at the default size stays as `018` left it (the title centered on
the controls, the row their height).

`DetailSection` becomes the prototype's section: the small-caps label with a rule under
it, and an optional italic word at the right, which moves under the label when it doesn't
fit. A section's last
row has no rule. `DetailRow` drops `isMono`: no money is shown there, and dates and serials are Inter.

Rows say: name; one italic line with the category and "Keep 4"; the figure; and an italic
line with the signed difference and the trend arrow.

**A row's closure never reads the view model (measured in T011).** Working out "is this the
last row" from `viewModel.items.count` inside the row left 7 of 8 drags drawn in a different
order from the saved one. Read the items once, outside the `ForEach`; `ItemListView.ownedRows`
is the pattern, and `testADraggedRowStaysWhereItIsDropped` the guard, for the items read only: a trend read
moved back inside the row stays green, so this rule and the code's comment hold that one. Every ruled list from
here on does the same. Also measured there: an alert's default button is brass in both modes,
so `AccentColor` stays empty; a swipe action's word is drawn by the system in gray beneath a
colored circle, 3.34 to 1 in light, which we don't control.
**Exception to criterion 3, recorded at the checkpoint (2026-12-23):** those words stay the
system's gray. The coordinator accepted it for the project and the person was told in the
checkpoint report; the criterion's own text in `spec.md` is theirs and is unchanged.

**A pinned list with two sides takes the side as its identity (measured in T012b)**, so each
side opens at its first row; coming back to Owned kept Sold's offset without it. Never in the
accessibility branch, where it would rebuild the header and the search field. Test both
directions: only one showed the fault.

## 4. Buttons, chips, fields, states

`TroveButtonStyle` has five kinds: `.solid` (brass), `.outline` (1 pt rule), `.danger`
(1.5 pt red outline, red text), `.small(solid:)`, `.text`. Five replaces the capsule, the
filled and the outlined treatments now spelled in `EmptyStateView`, `MarketButtons`,
`WishlistDetailView` and the forms. Each sets a hit area of at least 44 pt covering its
whole shape, so a 36 pt button or 38 pt chip extends 4 or 3 pt above and below. A disabled
one is `soft` with `onSoft` text.

A chosen `ChoiceChip` is `tint` with `onTint` text; an unchosen one has a thin outline.
Both carry `.isSelected` for VoiceOver.

Fields are a small-caps label over a line of `input` text with a 1 pt rule beneath: brass
in focus, `red` when rejected. The save bar's sentence still names what is missing, so
the red is never alone. Search takes the same line, with its icon.

**Long text and long hints (Q12).** Each field stays the system's one-line `TextField`, so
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

Empty states keep their marks, words and buttons. Photo frames take the new radii. The
`SOLD` tag becomes `tint` with `onTint` in both places it is drawn; today it is a dark
block in light mode.

**System controls** (P3): the root `.tint(brass)` colors the tab bar and bar buttons.
**To verify in T011**: that it reaches an alert's default action. If one is system blue, fill the
empty `AccentColor` asset with brass, light and dark, which needs no project edit.
`AddButton` sets `onBrass` on its icon explicitly. Alerts and
menus color a destructive role themselves. On a control Trove draws, the root tint
overrides that role, so the color is set there: the rule `DestructiveColourPolicyTests`
guards, now looking for `red`.

**Gains and losses**, audited: the Overview's gain, the item page, item and sold rows, the
Sold card and the outcome line all carry a sign or "Gain"/"Loss" already. The trend arrows
differ by shape and have a spoken label. The value bar is a share, not a gain. The one color-only use is the Sell Plan's, which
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
with a 22 × 2 brass underline and the others `label`. Six across 323 pt gives 53 pt each.
At the accessibility sizes they go three to a line. The word is derived from the bound
value, so it changes with the tap.

VoiceOver gets one adjustable element over the numerals: "Keep, 4 of 5, Keeping", swipe up
or down to change. On a sold item's page `isInteractive` is false: the same numerals, not
tappable or adjustable, as the dial is there now. Identifiers `rating.keep` and
`rating.condition` let UI tests tap a numeral by its position.

**Keep**: `DesireLevel.summary` becomes the spec's five phrases. Raw values, `detail`,
`isSellCandidate` and the case names stay. The section is headed "Keep"; the hint about
Sell Plans stays under it, in italic. "Tap or drag" goes, as does "Tap to set" on the
wishlist. In a row, "Keep 4" is spoken "Keep 4 of 5, Keeping". The sort order is still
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

## 10. Example data, screenshots, and the test command

`-seedLook` fills the temporary store with invented things: eight owned items (one with a
52-letter name, one un-valued, one worth less than it cost, one with every field and long
notes), two sold (a gain and a loss), three wanted, one active plan and one completed. Its
photos are simple shapes drawn in code. It is a new argument because no existing seed has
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
- **Glass controls** can't be rendered in a stack by `ImageRenderer` (`018`); the header
  suite keeps its stand-ins.
- **Hosted screens** see only text that SwiftUI draws. A field's own text and hint, a
  segmented picker, a navigation title and an alert aren't seen; nor is a word broken in
  the middle. A sheet is measured only where `HostedScreen` lists it.
- **The Plans tab's Completed side** isn't hosted, since only a tap opens it. Its rows are
  the Active side's.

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
is a stop.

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
| G15 | At the largest size every screen and empty state is reachable and passes Xcode's audit; search keeps its focus | new `TextSizeUITests` | header pinned at accessibility sizes, run on "Trove SE"; a 30 pt chip; the header outside the shared container |
| G16 | Hit areas are at least 44 and cover the shape | `ControlSizeTests`; UI tap at a chip's and an outline button's edge | `contentShape` removed |
| G17 | The PDF keeps text, sizes, pages and columns | `PDFComposerTests` against the recording | line-height style removed; 10.5 → 11 |
| G18 | `-seedLook` refuses a stored collection | `UITestSeedTests` | gate removed |
| G19 | Scrolled to the end, the last row is wholly above the + button, default and largest size | UI tests on Items and the Wishlist | the content margin removed |
| G20 | A resting field shows its whole value or hint, at three sizes; Return ends typing and adds nothing to the name | `ScreenFitTests` with the 52-letter name; a UI test typing a return | `lineLimit(1)` on the resting text; the field given `axis: .vertical` |
