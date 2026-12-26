# Trove — Design Tokens

Source of truth for colors, type, sizes and the shared pieces, as `025`
leaves them. The direction is in `brief.md`; the prototype the values come
from is `design/elements/025-new-look/`. Every value is a named property
of `Theme` (`ThemeColors`, `ThemeTypography`, `ThemeMetrics`), never a
literal in a view.

`025` replaced the dark-first palette, the extruded plate, the desire dial
and the desire gauge. Their sections are gone; git and the specs that
built them have the history.

## Colors

Two palettes: Brass in light, Dusk in dark. `ThemeTests` pins every value
in both.

| Token | Light | Dark | For |
|---|---|---|---|
| `page` | `#FAF7F1` | `#25221D` | the screen |
| `raise` | `#FFFDF9` | `#302C26` | sheets, floating messages, the tab bar |
| `soft` | `#F1EBDF` | `#322E27` | a disabled button, the ground of a photo still loading, a bar's track |
| `onSoft` | `#6A6153` | `#B8AE9D` | text on `soft` |
| `rule` | `#DDD3C1` | `#48423A` | rules, thin outlines |
| `ink` | `#211D17` | `#F2ECE1` | names, figures |
| `muted` | `#6A6153` | `#B8AE9D` | supporting text |
| `label` | `#756A5A` | `#A79C8A` | small caps, unchosen numerals, placeholders |
| `brass` | `#86581A` | `#DBA850` | the main action, links, the chosen underline |
| `onBrass` | `#FFFBF3` | `#25221D` | text on `brass` |
| `tint` | `#F0DFBB` | `#4D3F27` | a chosen chip, the chosen tab, the `SOLD` tag |
| `onTint` | `#3A280B` | `#F7E6C4` | text on `tint` |
| `green` | `#2E6B3F` | `#76C892` | a gain; the Sell Plan's covered total |
| `red` | `#A3412A` | `#EE8D73` | a loss, a deletion, a rejected field, or something that failed |
| `redFill` | `#A3412A` | `#A3412A` | the Delete swipe |
| `brassFill` | `#86581A` | `#86581A` | the Sell and Buy swipes |
| `neutralFill` | `#6A6153` | `#6A6153` | the Edit and Copy swipes |

- **One red.** A loss, a deletion, a rejected field and something that failed
  share it. The word beside it says which.
- **Un-valued isn't red.** The un-valued chip and the Overview's callout
  take `brass`; nothing is lost or deleted.
- **The swipe fills are the same in both modes** because the system draws
  their icons white. White on Dusk's `brass` or `red` is only about
  2.3 to 1; on these three fills it is 6.1 to 6.3. The word under each
  circle is the system's too, in a gray the app can't set: 3.34 to 1 in light.
- **No dark fill in light mode.** No fill there has a relative luminance
  under 0.10. `ink` is about 0.01; `brass` and `redFill` are about 0.12.
- **`onSoft` has `muted`'s value under its own name**, so a test measures
  the pair the pieces draw.

### The category bar

`categorySwatches`: `brass`, two paler steps of it, then `label` for every
other category. Green and red are left out, because they mean a gain and
a loss.

| Swatch | Light | Dark |
|---|---|---|
| First | `#86581A` | `#DBA850` |
| Second | `#B98B4C` | `#A07A3B` |
| Third | `#DDC08E` | `#6E5730` |
| The rest | `label` | `label` |

Neighbors must stay at least the tested minimum distance apart.

### Category tints

`tints`: the ground and the lines of a gear drawing, by category. Not text
colors.

| Tint | Light tile | Light line | Dark tile | Dark line | Always |
|---|---|---|---|---|---|
| brass | `#F4E8D3` | `#7A4E14` | `#383024` | `#DDB87A` | Photo; Photography while there is no Photo |
| slate | `#E7E9EA` | `#44566F` | `#2E333A` | `#A9BCD8` | Music |
| green | `#E6ECDF` | `#3F6246` | `#2D362B` | `#A3CBA8` | Audio |
| teal | `#D9ECE9` | `#0C6166` | `#263737` | `#82C6C8` | Displays |
| rose | `#F3E3E6` | `#7E475A` | `#392D31` | `#DBAEBD` | Microphones |
| plum | `#E9E4F2` | `#644B76` | `#312D39` | `#C9AFE5` | Instruments |
| olive | `#E6E7D0` | `#5B5813` | `#39372A` | `#CDD096` | PC Components |
| clay | `#F5E1D6` | `#8E4E3D` | `#3F302C` | `#E0A68E` | Computers |
| neutral | `#F4EEE4` | `#6A6153` | `#302D28` | `#B8AE9D` | no category |

- **A tint comes from the names in use**, never from a value, a date or an
  order (`CategoryTints`). Any other category takes a free one, and past
  eight categories they repeat.
- **A line has at least 4.5 to 1** on its tile and on `page`, where a wish's
  drawing sits.
- **Any two lines are at least 0.06 apart and any two tiles 0.019** (Oklab), just under the
  prototype's own closest pair, slate and green in light.
- **None has a stronger color than brass**: no tile or line has more chroma (Oklab)
  than brass's in the same mode.

### Contrast

Text has at least **4.5 to 1** with its background, in both modes. Large,
italic and tinted text gets no lower bar. A disabled control is the one
exception, and even that is drawn to pass.

Text sits on `page` or `raise` everywhere except inside the shared pieces,
which own every other ground. So this list is complete:

| Text | On |
|---|---|
| `ink`, `muted`, `label`, `brass`, `green`, `red` | `page` and `raise`, all twelve pairs |
| `onBrass` | `brass` |
| `onTint` | `tint` |
| `onSoft` | `soft` (5.1 light, 6.2 dark) |
| `ink` | `page` at 90% over black and over white — the photo badge |
| white, drawn by the system | `redFill`, `brassFill`, `neutralFill` |

- `label` never goes on `soft` (4.46 in light) or on `tint`.
- `red` never goes on `tint` (4.22 in dark).
- `soft`, `tint`, `tints` and the swipe fills are used only in the
  shared files that own them.
- A placeholder is `label` at full strength. The prototype's 85% falls
  below 4.5.
- Green and red always come with a sign or a word: "+$200", "Loss $150",
  "Covered". The trend arrows differ by shape and have a spoken label.

## Typography

**Source Serif 4** for titles, money, large figures and numerals, and its
italic for small supporting lines. **Inter** for everything else, dates
and serial numbers included. They replaced Archivo and IBM Plex in `025`.

Seven static files, unmodified: Inter Regular, Medium and SemiBold; Source
Serif 4 Regular, It, Subhead Regular and Display Regular. Source Serif's
optical size follows the role: Display from 36 pt, Subhead from 19 to 27,
Regular and It below. Both are under the SIL Open Font License, and both
licenses ship in the bundle. "Source" is a reserved name, so the files are
never subset or renamed inside.

| Role | Face | Size (pt) | Grows like | For |
|---|---|---|---|---|
| `total` | Display | 58 | largeTitle | the main figure of the Overview and of an item's page |
| `title` | Display | 47 | largeTitle | page titles, on a line of their own: lists, an item, the Overview |
| `titleLong` | Display | 36 | largeTitle | a title that would take more than two lines at 47, or has a word wider than the page |
| `barTitle` | Regular | 18 | subheadline | the small title of a scrolled header |
| `figure` | Display | 36 | largeTitle | a figure in a pair, on a Sell Plan |
| `heading` | Subhead | 25 | title | a heading, and a category's name on the Overview |
| `sectionHeading` | Subhead | 22 | title | the name of a section of rows that closes, on a category's page |
| `numeral` | Subhead | 27 | title | the rating numerals |
| `stat` | Subhead | 23 | title2 | a figure in a pair |
| `rowFigure` | Subhead | 19 | title3 | a row's money |
| `smallFigure` | Subhead | 18 | title3 | money beside a bar, or under a square |
| `moneyInput` | Subhead | 19 | title3 | a money field |
| `searchInput` | Subhead | 22 | title3 | the search page's field |
| `italic` | It | 14.5 | subheadline | supporting lines, the one under a row's name included |
| `lead` | It | 17 | body | the sentence on a page with nothing else to show yet, its lines 1.45 apart |
| `rowItalic` | It | 13 | footnote | the line under a row's money |
| `rowTitle` | Inter Medium | 15 | subheadline | names in rows |
| `button` | Inter Medium | 15 | subheadline | buttons |
| `textButton` | Inter Medium | 14.5 | subheadline | text buttons, links |
| `buttonSmall` | Inter Medium | 13.5 | footnote | small buttons |
| `body` | Inter Regular | 15 | subheadline | body text |
| `bodySmall` | Inter Regular | 13.5 | footnote | small words to choose from, and a category's types |
| `axis` | Inter Regular | 12 | caption | the dates under a chart |
| `chip` | Inter Regular | 14 | subheadline | chips |
| `chipChosen` | Inter Medium | 14 | subheadline | a chosen chip |
| `note` | Inter Regular | 14.5 | subheadline | notes |
| `statLabel` | Inter Regular | 13 | footnote | the label over one of two or three figures side by side |
| `input` | Inter Regular | 17 | body | text fields |
| `eyebrow` | Inter SemiBold | 11 | title2 | small caps: all capitals, tracked 0.115 em |
| `marginNumber` | It | 11 | caption2 | the number beside a row |

- **Every role follows the iPhone's text-size setting**, through one
  builder over `Font.custom(_:size:relativeTo:)`. The largest figures grow
  about 1.7 times at the largest size, where body text grows about 2.9.
  `eyebrow` grows on a gentler curve because tracked capitals are wide, and
  its tracking scales with it.
- **Serif titles and figures carry their own tracking and line height**,
  through `.serif(_:)`, as shares of the type: `total` −0.03 em and 1;
  `title` and `titleLong` −0.022 em and 1.02; `figure`,
  `heading`, `sectionHeading` and `stat` −0.012 em and 1.15; `rowFigure` −0.012 em
  and 1.2; `smallFigure` −0.012 em and 1.35.
  The letters stand in the middle of the line, as a browser sets them.
  `total` and the titles start 2 left of the gutter, so the letters line up
  with what is under them.
- **A page title picks its size by measuring** (`PageTitle`): `title` on up
  to two lines, else `titleLong` on as many as it needs. A word is never
  broken at 47.
- **Money stays on one line.** `total`, `figure`, `stat`, `rowFigure` and
  `smallFigure` have `minimumScaleFactor(0.5)`, so a figure shrinks before it could be
  shortened.
- **Names wrap without a limit**, at every size. In a row their lines stand 19
  apart, with a line spacing of 0.9 (`RowName`), and a short part with a slash
  stays together: "f/2.8", "500C/M".
- **The system's own text keeps the system's font**: menus, alerts,
  navigation titles. Trove's fonts are for what Trove draws, the header
  controls' labels and the tab bar's words included.

## Metrics

| Token | Value |
|---|---|
| Screen gutter | 26 |
| Row padding | 12 above and below |
| Row least height | 66; 58 for a slim row, with 9 above and below |
| Row gap, thumbnail to text | 13 |
| Section gap | 38, with 8 above a section's rule and 14 under it |
| Row rule | stops 100 short of the trailing edge |
| Detail rule | 62% of the width |
| Rule and outline weight | 1 |
| Button height | 48, radius 24 |
| Small button height | 36, radius 18 |
| Chip height | 38, radius 19 |
| Thumbnail | 56 × 42, radius 8 |
| Photo | 236 tall, 200 on a sold item's page, radius 12 |
| Bar | 5 tall, radius 3 |
| Checkbox | 24 |
| Empty state's foot | 48 |

A size that holds text is a least height, never a fixed one. An icon
beside text scales with it (`@ScaledMetric`).

**Motion**: one curve, (0.2, 0.7, 0.2, 1) over 0.2 s, and none under
Reduce Motion.

## Shared pieces

### Rows, rules and margin numbers

There are no cards. `RuledRow` draws every list row.

| Property | Value |
|---|---|
| Content | starts at the gutter, level with the title |
| Rule | 1 pt `rule` on the bottom edge, from the content's leading edge to 100 short of its trailing edge |
| Last row | its rule has opacity 0. It is never removed: a row whose structure changes while a drag settles redraws in the old order (`001` T029b) |
| Number | `marginNumber` in `brass`, two digits at least (01, 12, 1284), right-aligned in 15 pt, 21 to the left of the content. An overlay, so it never pushes the content; it shrinks to fit, four digits included |
| What it counts | the whole list as shown, after the sort, the search and the category chip |
| Middle | the number stands on the row's middle, or, where a row may grow under its picture, on the picture's (`.rowNumber`) |
| At the accessibility sizes | the number takes its own line above the name, and the thumbnail sits above the name too |
| VoiceOver | the number is hidden, because it says nothing about the item |
| Text | the name (`rowTitle`); 1 under it one line in `italic`, "Cameras, Keep 4": the last part of the category and the rating; the figure (`rowFigure`); under it, in `rowItalic`, the signed difference in the item's currency, "+$900 vs paid", or "No change" when it rounds to nothing (`ValueCopy`), and the trend arrow |
| A wanted item's row | the same, with "Cameras, Next" for its line: how soon it's wanted. The figure is the estimated cost, with the trend arrow alone under it. The notes are on its page |
| Color | the name and the figure in `ink`, everything under them `muted`. A row draws no green and no red: the sign and the words say which. A gain or a loss has its color on the item's page, a sold page, the Sold totals and the Overview. The one exception is a list of nothing but sales, below |
| A sale among sales | on a category's Sold and in "Sales", without numbers: under the price only the signed difference, "+$350", in `green` or `red`, or "At cost" in `muted`. VoiceOver says it in words, "Gain $350 vs paid". The drawing isn't faded. The Items list's Sold side and search keep the words, in `muted` |

**The fade above the tab bar** (`tabBarFade()`, `025`). What scrolls fades to
`page` before it reaches the bar: nothing 45 above the bar's top, evenly more to
solid 23 below it, and solid to the screen's bottom. It goes on every scrolling
screen above the tab bar and on no sheet. It catches no tap,
VoiceOver doesn't find it, and the keyboard doesn't lift it. What scrolls ends
at least 48 above the bar.

**When text no longer fits.** `StackingRow` turns a side-by-side pair into
a stack at the accessibility sizes: list rows, the figure pair, detail
rows, a form's price and date, the Sell Plan's figures. Beside each other,
the money keeps its width and the name wraps. `WrapLayout` starts a new
line when a child doesn't fit: header controls, the appearance and
wishlist chips, Bought / Looking for, a deep category path. The category
chips keep their sideways scroll.

### Sections and detail rows

`DetailSection` is an `eyebrow` label in `label`, 8 over a rule, with 14
between the rule and the content and 38 above the section. A word in
`italic`, or the `SOLD` tag, can stand at the right: it is centered on the
rule, which stops 14 short of it. When the two don't fit on one line it goes
under the label, and the rule takes the full width. A button beside a rule
(`.small`) goes under the rule instead, 14 below it.

`DetailRow` puts the label in `muted` at the left and the value in `ink`
at the right, 11 above and below them and a rule 62% wide
beneath; a section's last row has none.
Both are Inter; no money is shown there.

`StatColumn` is one of two or three figures side by side, `18` apart: a
`statLabel` in `muted`, 8 over a rule, then 8 and the figure. Where a label may
wrap, the row lines them up on their rules (`.statRule`).

### Buttons

`TroveButtonStyle` has four kinds. No view spells out its own.

| Kind | Look | For |
|---|---|---|
| `.solid` | `brass` fill, `onBrass` text | the main action |
| `.outline` | 1 pt `rule` outline | other actions |
| `.small(solid:)` | either of the first two at 36 tall, `buttonSmall` | an action inside a section or beside its rule, or in a row. Buttons that fill the width, sheet feet and empty states stay 48 |
| `.text` | no shape, `brass` | links and quiet actions |

A disabled button is `soft` with `onSoft` text. The ends of buttons and chips
are half circles: a `RoundedRectangle` with the `.circular` style, not
`Capsule()`, whose curve would cut into the words of a chip on two lines.

### Chips

A chosen `ChoiceChip` is `tint` with `onTint` text in `chipChosen`, a point
or so wider. An unchosen one has a thin `rule` outline. Never a dark fill. A chosen chip carries `.isSelected`
for VoiceOver.

Bought and Looking for are two chips, not a rating: they have no scale.

### Fields

A field's name, what it holds, and a 1 pt rule beneath: `rule` at rest,
`brass` in focus, `red` when rejected. The save bar's sentence still names
what is missing, so the red is never alone. A field that a Save has just
refused is `red` in focus too, until its text changes. Money is typed in `moneyInput`,
after the record's own currency sign, which may be typed or pasted with it;
another currency's is refused, and so is a figure with another country's
separators. Search takes the line alone, with its icon, in
`input`.

**In a form** (`025`: the item's, the wishlist's, the sale and the purchase
sheet) the name stands at the left of the field:

| Property | Value |
|---|---|
| Name | `body` in `muted`, in a column `112` wide, with `16` after it |
| Value | `body`, wrapping past the rule's end; money in `moneyInput` |
| Row | `48` tall at least, both on one baseline, one row straight under the other |
| Rule | from the gutter, 62% of the row. A group's last row has none at rest, and still turns `brass` or `red`. The wishlist form's Year, alone and with no hint, keeps its own |
| At the accessibility sizes | the name goes over the value |
| Category | its chips under the row, `14` below the rule |
| Date | the date, then its calendar `8` after it. The whole field opens the picker |
| Estimated cost | its quick picks under the row, `14` below the rule |
| Bought, Looking for, How much do you want it, Notes | an `eyebrow` label over the field, `10` apart and `24` under what comes before. Keep and Condition start `24` down too, with *Ratings*' header |
| Notes | `body` in lines `1.45` of the type apart, three lines tall at least, over a rule across the whole width, `8` under them |

Each field stays the system's one-line `TextField`, except Notes, Condition
notes, a sale's note and the wishlist's Notes, which grow downwards and where
Return adds a line. A growing note stays clear of the form's foot: a new
line moves what is above the cursor. When a field isn't focused, its whole value is shown as wrapping text in the same place, and an empty
field shows its whole hint the same way, so neither is cut off. A tap
anywhere on that text focuses the field, and the height doesn't jump. A
money value stays on one line and shrinks.

### A form's header and its Save (`025`)

`FormLayout`: the item form, the wishlist's, the sale sheet and the purchase
sheet have no navigation bar. The wishlist's reads "Add wanted item" or "Edit
wanted item", and its Save is spoken "Save to wishlist" or "Save changes".
Where the two sheets differ from the table: the sale's title says what the sheet
does and there is no name under it; the purchase has no title, only Cancel; the
one button is the sheet's own "Mark as sold", "Save" or "Mark as bought", with
no sentence under it until something is refused. The sale opens at half height,
and at full height at the accessibility sizes; the purchase always opens at full
height, so that the condition shows.

| Property | Value |
|---|---|
| Ground | `raise` |
| Header | `26` down the sheet: "Add item" or "Edit item" in `heading`, and under it, when editing, the name the item was saved under, in `italic`. **Cancel** at the right on the title's line, a word in `body` and `ink`, `44` to a tap. It stays put, with a line under it once the form has scrolled |
| Save | the one button that saves: `.solid`, as wide as the page, `22` under the end of the form. It reads "Save", and is spoken "Save item" or "Save changes". No line above it: the one there is Notes' own |
| Sentence | `10` under Save: where the item goes, or in `red` what is missing |
| At the accessibility sizes | Save alone is pinned. The header, with Cancel over the title, and the sentence scroll with the form |
| A refused Save | More details opens if a field in it was refused, and the form scrolls to the first one refused, no further than it has to. At the accessibility sizes the sentence leaves the form's foot and stands `10` under that field, on its left edge, just above Save. VoiceOver says it. When the store refuses, "Couldn't save. Nothing was changed." and then the system's reason stand in the sentence's own place, and are said too |

### Photo frames, bars, the tag and empty states

| Piece | Look |
|---|---|
| Photo frame | 236 tall (200 on a sold item's page, 214 on a wanted one's), radius 12; a thumbnail 56 × 42 with radius 8; no outline and no shadow |
| No photo | the gear drawing, in its category's tint, line on tile; a wanted item's on the page itself, in a `rule` outline. A photo that won't decode shows it too |
| Bar | 5 tall, radius 3; `soft` track, `brass` fill |
| `SOLD` tag | `tint` with `onTint`, in both places it is drawn |
| Checkbox | a 24 pt circle: `brass` with a check in `onBrass` when chosen, so it doesn't rest on color; else a 1.5 outline in `label` |
| Empty state | its mark, headline, sentence and button as before, in the new type. It scrolls when it doesn't fit |

**The gear drawings.** `GearDrawingView` draws one of 24 (`GearDrawing`),
chosen from the category, from its last part outward, and then the name. A
general category such as Cameras, Guitars, Computers or PC Components leaves
which one to the name. A PC component with no drawing of its own has the tower.

| Property | Value |
|---|---|
| Size | fills a thumbnail; `286` wide in the photo frame, `240` in a sold item's, `256` in a wanted one's |
| Shape | 4:3, centered on its ground. Three weights of line, on a width of 160: small, `1.9`, under 90 pt wide; medium, `1.5`, under 200, for a square; large, `1.05`, above |
| Shading | the tint's line at part strength over its tile, as the original has it |
| On a sold item | the drawing at 0.6 on a full-strength ground, but at full strength among sales alone. A photo is never dimmed |
| On a wanted item | the drawing at 0.72 on `page`, in its category's line, in a 1 pt `rule` outline with the frame's corners, in its row and on its page. In its form it is on a tile, as an item's is |
| VoiceOver | hidden, an empty photo frame included |
| Files | `Assets.xcassets/Gear`, written by `scripts/gear-drawings.sh` from `design/elements/025-new-look/illustrations/`. The originals are never edited. Medium is large with heavier lines |

A drawing is chosen as a view draws. It is never stored or exported.

**Photos in a form** (`PhotoPickerField`) lead the item form when editing, and
stay under More details when adding, so that adding is quick. In the wishlist's
form they come after Looking for.

| Property | Value |
|---|---|
| Tiles | `118 × 88.5`, radius 8, `10` apart, so the second starts where the values do. One row that scrolls sideways to the screen's edges, with the gutter inside it, as the category chips do. The gear drawing when there is no photo |
| Add photo | the last tile: an outline, SF `camera` in a `22` line at 72%, `3`, then "Add photo" in `buttonSmall`, both `brass`. It is at least a tile's size and grows with its words |
| Taking one off | an × on the tile's corner, `18` drawn and `44` to a tap. Taking a photo off a form doesn't ask: nothing is deleted until Save |
| Find a photo… | a `.text` button at the gutter, `4` under the tiles, while there is no photo of the person's own |

### Ratings

`RatingField` is one control with two callers, Keep and Condition.

| Property | Value |
|---|---|
| Header | `DetailSection`'s, with the meaning in italic at the right |
| Numerals | `numeral`, equal shares of a grid `306` wide that starts 14 left of the gutter, 50 tall, `8` under the rule; the chosen one `ink`, the others `label`. Six grades share the same 306 as five |
| Underline | 22 × 2 `brass` under the chosen numeral |
| At the accessibility sizes | three to a line |
| VoiceOver | one adjustable element: "Keep, 4 of 5, Keeping" |
| On a sold item's page | the same numerals, not tappable or adjustable |

**Keep** (`DesireLevel.summary`). The hint under it is italic and says what
the rating does in a Sell Plan today.

| Level | Meaning | Hint |
|---|---|---|
| 1 | Ready to sell | First in line when a sell plan needs candidates. |
| 2 | Leaning sell | Offered early among sell candidates. |
| 3 | On the fence | Still a sell candidate — the last in line. |
| 4 | Keeping | Left out of the sell-candidate pool. |
| 5 | Never selling | Never offered up. This one stays. |

An un-valued item at 1 to 3 says "Won't appear in a sell plan until it has
a value." instead.

**Condition** (`Condition.grade`): 1 Broken, 2 Fair, 3 Good, 4 Very Good,
5 Excellent, 6 New.

**In a row** a keep rating is the text "Keep 4", after a comma, spoken "Keep 4 of 5,
Keeping". The sort order is still called Desire.

**The wishlist** has three chips, Someday, Soon and Next, each spoken with
its place ("1 of 3"). In a row it is the word in the italic line.

### Destructive actions (`009`, 2026-09-23)

Any control with `role: .destructive` is drawn in red, wherever it
appears, and **deleting asks in words first**: a system alert names what
will be deleted before anything is. Color is never the only signal. It was
rust until `025`.

| Drawn by | How it gets red |
|---|---|
| The app: toolbar buttons, swipe actions, rows | Colored on the control itself: `redFill` behind a swipe's white icon, `red` where red is the word or the outline. The role alone draws **brass** here, because `ContentView`'s brass `.tint` cascades over the role's red. |
| The system: alert buttons, the detail "…" menu's Delete | The role alone. The system draws its own red, and nothing is added. |

Guarded by `DestructiveColourPolicyTests`.

### Tap targets (`009`, 2026-09-23)

A row, chip or button drawn as a box responds to a tap anywhere inside its
box. Put `.contentShape(Rectangle())` last on the label, after its padding
(or the box's own shape when its corners are large: `Capsule()` on a chip
or a button), whether or not the box has a fill or an outline. A clear
fill can't be relied on to catch taps. An outline happens to catch them
today, but don't rely on that, because restyles remove outlines.

The area is at least 44 tall. A 36 pt button extends 4 above and below its
shape, a 38 pt chip 3. `TroveButtonStyle` and `ChoiceChip` do all of this
themselves, and `ChipScroll` keeps a scrolling row from cutting the chips'
extra area off.

Guarded by `ControlSizeTests`, and by UI tests that tap the padding, away from the label: the Sell
Plan row and the Overview's not-yet-valued callout among them.

## The system's controls

Menus, alerts and the navigation bar are the system's, colored
by the app's `brass` tint. The rule is in `brief.md`, *System controls, Trove
content*. Two exceptions, because the chosen part of the system's own can't be
colored: the appearance choice in Settings is three chips, and the *Tab bar* is
Trove's.

### Sort picker (`010`) — a system menu since `018`, plain since `025`

Same component on Items, the Wishlist and Plans: the current selection's name
and a small chevron, plain on the page, opening the system menu (`SortMenu`):
one "Sort by" header over checkmark rows, the current option checked, and
the manual order's row carrying the subtitle "Drag rows to reorder". The
system draws the menu, so what is recorded here is only what stays Trove's.

| Property | Value |
|---|---|
| Opens | the system menu; Trove supplies only its "Sort by" header, its rows and the one subtitle |
| Surface | none: no glass, no fill, no outline |
| Label | the current option's name in `body`, in `ink`, then SF `chevron.down` at `10` medium, `6` after it. Both grow with the text. The word stays on one line and may shrink a little: "Alphabetical" at the largest size on a small phone |
| Tap area | from `12` before the word to the end of the chevron, `44` tall at least |
| Short label (Plans) | on Plans' Active side the label reads **Wishlist** under the "Wishlist order" sort, the menu row keeping "Wishlist order", so the title keeps its room (`018` Decision 23) |

### Export badge and menu (`011`) — the "…", a system menu since `018`, plain since `025`

The "…" overflow control, right of the other header controls on Items,
the Wishlist and Plans, and at the root Dashboard's top-right. It shows
regardless of collection size since `012`. It is three plain dots
opening the system menu the screen writes (`OverflowMenu`); the system
draws the menu, its group breaks, its disabled rows and its submenus.

| Property | Value |
|---|---|
| Opens | the screen's system menu. **Items**: Export as CSV and Export as PDF, each a submenu of Owned items · Sold items · Owned and sold (`014` Decision 7), each row disabled with nothing under the on-screen narrowing, and a plain disabled row when no scope has any; then Import; then Settings — three groups. **Wishlist**: "Export as CSV…" and "Export as PDF…" as rows that export directly, Import, Settings. **Dashboard** and **Plans**: Settings alone |
| Surface | none, as Sort By |
| Tap area | 44 × 44 at every text size |
| Glyph | SF `ellipsis` at `15.5`, in `ink`: 14 wide, as the prototype's 22 pt glyph draws it. It grows on `largeTitle`'s curve, so it stays inside its area |
| Busy state | the glyph swaps to a small `ProgressView`; the whole control disabled, spoken "Working" |
| Accessibility | "More actions", no hint: a menu's button announces itself as a pop-up button (`018` criterion 11). Sort By and the Dashboard order control carry no hint either |
| Dashboard order control (`013` A, P12; `018` Decision 12) | the "By value" label, drawn as Sort By's (`MenuWord`), at the right of the By category rule; **no glass** (`018` Decision 13). It opens the system menu: `Section("Order by")` over `Toggle` checkmark rows, the current order checked |

### List header (`018`, `025`)

On the Items list, the Wishlist and Plans, from the top (`HeaderBar`, then `TabList`,
whose first row is the header):

| Property | Value |
|---|---|
| Bar | the only pinned part, at every text size: `page`, solid up through the clock, `48` tall at least. Sort By at the left while the side has something to narrow, the "…" at the right always |
| Bar edges | what is drawn lines up with the gutter: the sort word starts at `26`, and the last dot of the "…" ends within 3 of the other gutter. Both touch areas start `14` from the edges |
| Once scrolled | a 1 pt `rule` across the whole width under the bar, and, once the page's title is wholly under it, that title in `barTitle`, centered on the bar, no larger than at the text size `xxLarge`, where the system holds its own bars' text. Both fade over the app's one motion |
| Small title | on one line, down to `0.8` of its size; left out where even that has no room between the controls. Hidden from VoiceOver |
| Under the bar | `4`, the meta line in `eyebrow`, `8`, `PageTitle`, `18`, the *Side tabs*, `14`, search, `14`, the category chips, `10`, the rows. All of it scrolls with them. The Wishlist has no tabs: `14`, then search. Plans has no search and no chips: the tabs, `10`, the rows |
| Empty state | a row of the same list, centered in what the header leaves; never less tall than its content |

### Add button (`026`)

`AddButton`, beside the words of the tab bar on every screen that shows it. It
replaced `018`'s glass button over the lists.

| Property | Value |
|---|---|
| Surface | a solid `brass` circle, `56` across, with a 1 pt `rule` ring around it and the bar's shadow; no glass |
| Glyph | SF `plus`, `19` medium, in `onBrass`: 15 across. One size at every text size; the large-content viewer shows it bigger |
| Place | `10` after the words, centered on the screen with them |
| Pressed | shrinks to `0.94`, or dims under Reduce Motion |
| Says | "Add a piece", "Add a wish" or "Start a plan", by tab |

### Tab bar (`025`)

`WordTabBar`: Collection, Wishlist, Plans, in words alone, and + beside them.
It lies over the system's `TabView`, whose own bar is hidden.

| Property | Value |
|---|---|
| Bar | a capsule `56` high in `raise`, with a 1 pt `rule` outline and a soft shadow; no glass. `27` above the screen's bottom edge, centered with the + button, `16` at least from the sides |
| Words | Inter Medium `14.5` in `ink`, each centered in its place. One size at every text size, as in the system's bar; the large-content viewer shows them bigger |
| Chosen | `onTint` on a `tint` capsule `46` high, `5` inside the bar |
| Beside each word | `17`, less on a narrow phone. The words never shrink |
| Tap area | each place is a full rectangle, `46` high, with no gap to the next |
| Tap | another tab opens as it was left. The current one goes back to its first screen, and there to its top |
| Room | `83` at the bottom of every screen above it: `roomForTabBar()` on a tab's first screen, `tabDestination` for every push. The keyboard covers the bar |
| VoiceOver | a tab bar named "Tab Bar", each word a button, the chosen one selected. The + button is outside it |

### Side tabs (`025`)

`SideTabs`: Owned and Sold on Items, Active and Completed on Plans, Overview,
Pieces and Sold on a category's page. They replaced `018`'s glass side toggle.
Two smaller kinds since `026` choose how something is shown.

| Property | Value |
|---|---|
| Words | `24` apart; the side showing in `rowTitle` and `ink`, the other in `body` and `muted` |
| Lines | a 2 pt `brass` line as wide as the word under the side showing, over one 1 pt `rule` across the whole width |
| Height | `44` at least, `8` above and below the word when the text is larger |
| Tap area | the whole height, and `12` past the word at each side, which is half the way to the next |
| When both don't fit | one above the other |
| Motion | the brass line grows from its middle, on the app's one motion |
| VoiceOver | a pair named "Owned or sold" ("Active or completed" on Plans), each word a button, the one showing selected |
| Small (`026`) | Type, Keep and Value on Pieces: `40` high, the chosen word in `buttonSmall`, the others in `bodySmall`. Their rule stops `10` short of the list and squares buttons |
| Small and even (`026`) | the chart's period, 1M to All: as small, but each has an equal part of the width, and the `brass` line is `56%` of its part, in its middle. When they don't fit side by side they stand one above the other, as wide as their words |

### Drawn glyphs (`026`)

Three are the prototype's own, drawn as lines on a box of 24, `1.7` thick with
round ends, because SF's differ: its Settings has three sliders, and its list's
lines stand closer. Each grows as `largeTitle` does and stands in a button of
44 × 44 to the finger.

| Glyph | Box | Look |
|---|---|---|
| Settings | `22` | two sliders in `ink`, their middle 36 from the screen's edge in the bar |
| List and Squares | `21` | three lines, and four squares; the chosen one `brass`, the other `label` |

A section's chevron is SF `chevron.down`, `12` medium in `label`, turned to the
right when the section is closed.

### Swipe-action rows (specific)

| Property | Value |
|---|---|
| Leading action button width | `76` each — Edit and Copy on both lists, plus a third between them on each: **Sell** on the Items list's **owned** rows since `014`, and **Buy** on the Wishlist's rows since `015` (Edit stays nearest the edge on both, so a full swipe still edits). Sold rows carry no leading swipe; a **bought** wanted entry has no row at all — it has left the Wishlist |
| Trailing delete button width | `88` |
| Action height | the row's full height |
| Edit and Copy background | `neutralFill` |
| Sell (`014`) and Buy (`015`) background | `brassFill`. The two lists' middle action is the same color because it is the same *kind* of action — a sheet follows it, and the sheet is the confirmation |
| Delete background | `redFill` |
| Icon and label | the system's: a white icon on the fill, and a gray word under it |
| Sell glyph (`014`) | `ActionSell` — a price-tag outline in `action-edit.svg`'s house style (24 viewBox, 1.5 stroke, template, vector preserved); the "…" menu row wears SF `tag`, so the swipe wears the same sign |
| Buy glyph (`015`) | `ActionBuy` — a bag outline in `action-sell.svg`'s house style (24 viewBox, 1.5 stroke, `#000`, template, vector preserved); the wanted page's "…" menu row wears SF `bag`, so the swipe wears the same sign. The button's visible word is **Buy** and its spoken name is **Mark as bought…** |
| Icon box | `20`, `1.5` stroke — matches the four tab marks |

Leading actions avoid red, so it stays the only **consequential** color on
a swiped-open row and nothing competes with Delete. Two neutrals with one
brass between them, on both lists, so they read as one pattern.

The button that duplicates an item says "Copy", not "Duplicate".

## Screens

Where a table names no size, the shared pieces above decide it.

### Overview

In order: bar, caps line, title, Current value, Spent and Gain, the
not-yet-valued callout, Sold, Sell plans, By category. All but the bar
scrolls, at every text size. A category's Overview is the same page, pushed.

| Property | Value |
|---|---|
| Bar | on the root, the *List header*'s, with the "…" alone. On a category's page, the item page's |
| Caps line and title | "8 items · 3 categories" in `eyebrow`, `52` under the clock; `8`; `PageTitle`: "Trove" on the root, the path on a category's page, "Photography → Cameras". An arrow ends a line rather than starting one, unless the name before it leaves no room |
| Current value | `30` under the title: a section with the figure in `total` and `ink` (`PageFigure`). Not yet valued, those words stand there in `heading`, with no bar |
| Value bar | `14` under the figure, `barHeight` tall: the share of items that have a value. A share, not a gain, so it is `brass`, on a `soft` track |
| Market line (`002`) | `10` under the value bar: one line in `italic`, `muted`, the amount alone in `ink`. Never brass and never a figure role, so it can't read as the total. Drawn under "Not yet valued" too. It shrinks to stay on one line, and wraps at the accessibility sizes |
| Market line's one rule | one string on one element: the amount is never separated from its coverage |
| Spent and Gain | `26` under that, the sold page's pair (*Mark as sold*); Gain in `green` or `red` with its sign, and no arrow |
| Not-yet-valued callout | `20` under the pair, with no rule: the count in `rowTitle` and "Value →" in `textButton`, both `brass`, over a line in `italic`, `muted`. The whole callout is the button |
| Sold | a section that is one button, its rule stopping before an `arrow.right` in `brass`: count and proceeds in `rowFigure`, the money in `ink`, then the realized line in `italic`, in `green` or `red` with its sign |
| Sell plans (`009`) | the same shape, below Sold, with the count line in `rowTitle`. On the root Overview only, and absent on the first-run screen |
| By category | a section, its rule stopping before the order control: the category bar, then one `RuledRow` per category, numbered |
| A category's row | the name in `heading`, its value in `stat`, and under the name a line in `italic`, "4 items · 80%", after a `14`-wide piece of the bar in the category's color. No piece where there is no bar |
| Empty | the title stays, and the empty state stands in the middle of the room under it |
| VoiceOver | Current value, its bar and the market line are one element; so is each other figure with its label, each section that is a button, and each row |

### Item detail (`010` refresh, 2026-08-29; `025`)

In order: bar, category, title, photo, Your value, Keep, Details, Market,
Notes, the sections 38 apart. On a sold item the sale stands where the value
was: *Mark as sold*, below.

| Property | Value |
|---|---|
| Bar | the system's, `54` tall, on the *List header*'s ground: `page`, solid up through the clock, with its hairline once scrolled and its small title once the page's own is under it. Left out where it doesn't fit |
| Back | the system's button in its glass. Hiding it, or the bar, costs the drag back to the list (`025` T013e tried both) |
| "…" | three plain dots in `ink`, no glass, ending within 3 of the gutter; the area is 44 |
| Eyebrow and title | the whole category path in `eyebrow`, `52` under the clock as on the Items list; `8`; `PageTitle` |
| Photo | `22` under the title, `236` tall, radius 12, no outline; with no photo, the gear drawing in a frame of the same height |
| Pager dots | `6` circles, `6` gap; the current one `brass`, the rest `ink` at 45%, on a small capsule `10` from the photo's bottom edge: the badge's ground, `page` at 90% with a thin `rule` outline, so they show on any photo. No caption: the dots carry the position, and VoiceOver reads it from the element's accessibility value |
| Adding photos | on the edit form only, whose strip of tiles is also where one is removed (*Photos in a form*). The detail screens are read-only |
| Find a photo… | while there is no photo of one's own: a `.text` button at the gutter, `4` under the picture, with Your value `24` below it |
| Your value | `32` under the photo: a section with the figure in `total` and `ink`, `8`, and a sentence in `italic`. Not yet valued, those words stand there in `heading` |
| The sentence | "+$900 since you paid $2,950": the amount in `green` or `red`, the rest `muted`. "No change since you paid $900" when the difference rounds to nothing, "You paid $180" with no value, "You paid nothing for it" for a gift. No percentage. `ValueCopy` |
| VoiceOver | the label, the figure and the sentence are one element |
| Keep | `RatingField`, headed "Keep", with the hint in italic beneath |
| Details and Notes | `DetailSection` with `DetailRow`s, and `note` for the notes |

There is no "Add to a sell plan" row: a plan belongs to a wishlist item,
and owned items are picked into it from there.

### Wishlist detail (`010`, redrawn by `025`)

The item page's arrangement, from its bar to its end: category, title, photo,
Estimated cost, How much you want it, Details, Market, Notes, the Sell Plan
button. Only what differs is here.

| Property | Value |
|---|---|
| Photo | `214` tall. With none, the drawing `256` wide in a `rule` outline (*The gear drawings*) |
| Estimated cost | where Your value is on an item: the figure in `total` and `ink`, `8`, and "Your estimate · Added …" in `italic` and `muted`, all one element to VoiceOver |
| How much you want it | the three chips |
| Details | Added and Looking for. The category is over the title, and the cost isn't repeated |
| Sell Plan button | "Create a sell plan" or "View your sell plan" over a supporting line in `muted`, `.outline`, as wide as the page. The whole shape is the button |

### Market section, candidate picker, dashboard variant (`002`)

Every string is a `MarketCopy` string. `design/elements/002-market-values/`
has the original drawings: their arrangement stands, their colors and type
don't. The dashboard's line is under *Overview*, above.

**The Market section** (both detail screens, after Details and before
Notes). A section like the others, headed "Market".

| Property | Value |
|---|---|
| Source line | "On Reverb · {title} · {year}", a supporting line in `muted`; wraps |
| All-years line | the same, `4` under the source line; drawn only over a **current** figure, never over a withheld one |
| Median | `rowFigure` in `ink`, far below the page's own figure. Never brass: it is an asking price, not the person's value |
| Count | after the median, `muted`, on its baseline |
| Reading row | the spread at the left, its age at the right; a withheld or stale reading puts its sentence on the left. A withheld sentence takes its own line with the age beneath |
| Link | "View on Reverb" with `arrow.up.right`, a text button in `brass`, `44` tall to a tap; visually distinct from the buttons that act in place |
| Failure line | `red`, with its sentence, between the link and the actions; the reading beneath unchanged |
| Button rule | Solid = writes the person's data (the adopt action only, "Use as my value" or "Use as estimated cost"); outlined = fetches (Refresh and Find on Reverb…), both `.small`; `.text` = manages the match, `red` for Remove match. One exception, on both pages: Find a photo… fetches and is a text button, because it belongs to the picture above it |
| At the accessibility sizes | everything side by side stacks: the median and its count (without the dot), the spread and its age, Refresh and the solid button, Change match… and Remove match |
| Refresh and the solid button | side by side, `8` apart, each hugging its words; the solid one disabled while a refresh is running |
| Refresh within the hour | disabled; the age line above says why, and VoiceOver gets `MarketCopy.refreshWithinHourHint` |
| Refreshing | a small spinner before the label |

**The candidate picker** — one sheet, four phases (notice, pick, fetching,
value).

| Property | Value |
|---|---|
| Sheet | on `raise`; the notice and value steps at a medium height, the picker at large. The grabber, corners and scrim are the system's |
| Header | the item form's, in place of a navigation bar: the title in `heading` at the left, Cancel in the picker as a plain `ink` word at the right, a hairline once scrolled. "Find on Reverb" stays through the notice, the picker and the fetching |
| Steps without a search (`SheetStep`) | title, what it says, and the buttons pinned at the foot; what is between scrolls. At the accessibility sizes the buttons scroll with it |
| The picker (`SearchSheet`) | the search line scrolls with what came back; only the header is pinned, and at the accessibility sizes nothing is |
| Notice | its paragraph in `italic`, `muted`, "See the privacy policy" as a text button under it (a SwiftUI `Link` can't flow inside a `Text`), then Continue `.solid` over Not now `.outline`, `8` apart. Swiping down means Not now |
| Search | the shared `SearchField`; the picker searches on submit only |
| Status line | a supporting line with a small spinner, `8` apart |
| Candidate | a numbered ruled row, the number level with the picture whatever is under the name. The body picks it, and its link is the only target that leaves the app |
| Candidate's photo | a row's, `56 × 42`; `soft` while it loads, and the gear drawing for its title when there is none |
| Candidate's text | the title in `rowTitle`, wrapping in full; the brand and the reading in `italic`, `muted`. Where the price and the count don't fit on one line, a break takes the dot's place |
| Empty and failed | `EmptyStateView` with the `magnifyingglass` mark. Empty has no action; failed has "Try again" |

### The value step and the slider (`002` Amendment B)

The sheet's fourth phase: the title over the source line, the figure as the
Market section draws it with the true spread at its right, Trove's own slider
between the trimmed bounds, the guidance line, the solid button with the live
amount, Not now.

| Property | Value |
|---|---|
| Title | `heading` — "Set your value" / "Set your estimated cost" |
| Figure block | the Market section's own pieces (`MarketFigureRow`, `MarketSpreadLine`), one under the other where they don't fit side by side, so the two surfaces draw one composition. The spread is the true low–high, not the slider's ends (Decision 36) |
| Track | `2` tall, `rule`, full width; `brass` from the left end to the knob |
| Knob | `20` circle in `brass` with a `3` ring in the sheet's own ground, no shadow; centered on the chosen amount |
| Marks | the two ends `1 × 12` in `rule`; the median `1.5 × 18` in `brass`, taller than the ends (`MarketValueSlider.marks`); a zero-width range draws the median alone |
| Captions | the bounds' amounts under the ends and "median" under its mark, in `rowItalic`, `muted`. They grow, and one that would run into another takes the next line |
| Default | the knob at the whole-currency median |
| Touch | a tap anywhere on its row, `44` tall, moves the knob there; a drag starts after `15` pt, so that a scroll which begins on it stays a scroll |
| Snap and step | snaps to the median within `6`; the accessibility step is 1% of the range in whole currency, at least one unit |
| Buttons | the notice's pair: `.solid` "Use $1,450 as my value", which changes as the knob moves, over `.outline` "Not now" |
| Zero-width range | one mark, the drag inert, the button live at that amount |

### Market trend arrow (`002`)

`TrendArrow` — the market's direction beside a row's own figure (spec
`002` criterion 13, Decision 8). One glyph, no label, nothing at all when
the trend is flat or not yet known.

| Property | Value |
|---|---|
| Rising | `arrowtriangle.up.fill` in `muted` |
| Falling | `arrowtriangle.down.fill` in `muted` |
| Size | `9` |
| Flat or unknown | draws nothing, takes no width |
| Accessibility label | "trending up" / "trending down" — `MarketCopy.trendUp` / `.trendDown`, joined into the row's combined label |
| Placement, owned row | last on the line with the signed difference |
| Placement, wanted row | alone under the estimated cost, so the costs keep one right edge and the cost's own label reads first |

It is `muted` like the line it stands in. Only rows draw it, and a row takes
no gain or loss color: the shape says which way, and the label says it aloud.

### Stock photos (`005`)

Every string is a `StockPhotoCopy` string. The picker sheet has the
candidate picker's shape and its notice is that notice with `005`'s copy,
so these tables cover only what is new. The original drawings are in
`design/elements/005-stock-photos/`.

**The results grid.** The photo is the choice, the credit secondary.

| Property | Value |
|---|---|
| Search | the shared `SearchField`, seeded with the item's name; searches on submit only |
| Grid | 2 columns, `18` between columns, `20` between rows; one column at the accessibility sizes |
| Photo | 4:3, as every picture of a piece is, **fill-cropped**, the thumbnail radius, the `soft` placeholder while loading; the whole cell is the tap target |
| Credit | `9` under the photo: author, `·`, license, in `rowItalic`, `muted`, whole; on two lines a break takes the dot's place. The linked form is on the detail screen |
| Downloading | the whole grid dims under one large `brass` spinner |
| Empty and failed | `EmptyStateView` with "Search again" |

**The stock-photo badge.** Over the fetched photo, never on an owned one.
It carries its own near-opaque ground, so it holds over a light or a dark
image.

| Property | Value |
|---|---|
| Shape | a capsule `12` from the photo's top and leading edges; `page` at 90% with a thin `rule` outline |
| Glyph | the "photo-on-photo" mark, `12 × 12`, `1.4` stroke, `ink` |
| Label | "Stock photo" in `eyebrow`, `ink`; accessibility label "Representative stock image" |

**The credit line**, `12` under the photo on the detail screen.

| Property | Value |
|---|---|
| Lines | two, both in `rowItalic`: "Photo: {author} · {license}", the license in `label` and the rest in `muted`, then "Wikimedia Commons". The break stands for a second dot. No-break spaces after the dot and inside the license keep a line from ending in the dot |
| Link | "Wikimedia Commons" in `brass` with the `arrow.up.right` glyph, `4` after the word; opens the Commons file page; the whole credit is one link to VoiceOver; hint "Opens Wikimedia Commons in your browser" |

**The list-row stock mark**, only when the leading photo is the fetched
one.

| Property | Value |
|---|---|
| Mark | `16 × 16` on the 56 × 42 thumbnail, `4` from its top and leading edges, radius `3`; the badge's ground and outline, with its glyph centered in `ink` |

### Mark as sold (`006`)

Every string is a `SaleCopy` string. The original drawings are in
`design/elements/006-mark-as-sold/`.

**Decision 10 — the outcome's form.** Words first, then the amount, then
the basis; the same strings on a row and on the page.
`Gain $350 vs paid` (`green`) / `Loss $150 vs paid` (`red`) / `At cost`
(`muted`). The color only repeats the word. Totals (the Overview's Sold
section, the Sold side's summary) keep the signed `+$200 vs paid` form.

| Property | Value |
|---|---|
| **Sold side of Items** | |
| Tabs | the *Side tabs*, above |
| Header | nothing is hidden: search, the category chips and Sort By stay in the Owned side's places once anything has been sold (`014`). The order is that side's own ("Date sold" by default), and the chips are the sold categories only, with no un-valued chip. The meta line is the sold summary, its realized part in `green` or `red` |
| Row | the Owned row with no keep rating and no trend arrow: name, the sale date, the price and the outcome. The stock mark is kept |
| Empty | `EmptyStateView`, no action, SF `tag` |
| **Sold page (detail)** | |
| Order | the owned page's: category, title, photo at `200` tall, the sale, Worth now and Paid, Keep, Details, Notes |
| The sale | `32` under the photo: a section headed "Sold for" with the `SOLD` tag at its right, centered on the rule; the price in `total` and `ink` |
| Outcome | `8` under the price, in `italic`, in `green`, `red` or `muted` |
| Sale line | `2` under that, in `italic` and `muted`: the date and the place, without the price. The sale's note follows in `note` |
| Tag | `SOLD` in `eyebrow`, `onTint` on `tint`; hidden from VoiceOver here, where "Sold for" says it |
| Worth now and Paid | `26` under the sale: two `StatColumn`s with `stat` figures in `ink`, stacked at the accessibility sizes. With no value, "Not yet valued" in `italic` on the other figure's baseline |
| Read-only page | the keep numerals fixed, with no hint; no Market section; no Find a photo… |
| **Sell Plan** | |
| Order | the owned page's title block, "Wanted" and the category in small caps, `30`, the figures, then Sell candidates with "Lowest Keep first" at its right, then Sold. Only the bar is pinned, at every text size |
| Figures | Selected and Estimated cost, `StatColumn`s with `figure` amounts; with Sold between them once there are sales, all three `stat`. One line each, shrinking to fit, stacked `16` apart at the accessibility sizes. A caption under each in `italic`, or `rowItalic` under three |
| Covered | when the selection and what has already sold cover the cost, the selected total turns `green` and its caption starts with the word: "Covered · 3 of 5 items", on two lines under three figures. Its room is kept, so nothing moves |
| Candidate row | numbered: the checkbox, the thumbnail, the name, "Amps, Keep 2", and the price. The first two and the price are level with the thumbnail whatever is under the name. A strip under it, `44` tall and as wide as the row, carries "Mark as sold…" as a text button, starting under the name; the body above stays the toggle |
| Market lines | under the keep line, in `italic` and `muted`: the asking price with its trend arrow, then why it is rising. Both wrap |
| Sold section | numbered ruled rows: a sold item's thumbnail, the name, the `SOLD` tag beside the date in `italic`, the price in `rowFigure` |
| Empty | under the section's title, centered in the room left |
| **Sale sheet** | |
| Arrangement | *A form's header and its Save*, above: its own header with the title and Cancel, and one button, "Mark as sold" or "Save", as wide as the page |
| Size | a medium height, large when the keyboard rises; always large at the accessibility sizes |
| Fields | a row each: Sale price, Sold on, Sold at. Note is under its label, as Notes is in the item form |
| Refused | the rule of a refused field turns `red` and the sentence stands under the button. When the store refuses, the item is gone, or its plan was completed meanwhile, the sheet stays open and says so after "Couldn't save. Nothing was changed." |

### Mark as bought (`015`)

The purchase sheet is arranged as the sale sheet is.

| Property | Value |
|---|---|
| **Purchase sheet** | |
| Arrangement | *A form's header and its Save*, above. The header has Cancel and **no title** (`015` T012a): the one button, "Mark as bought", says it |
| Size | always large, so that the condition shows as it opens |
| Fields | a row each: Purchase price, with the comparison line under it, Purchase date, Bought from. Then Bought (the shared `NewOrUsedField`) and Condition, each under its label and `24` down |
| Date popover | **unbounded** — deliberately not the sale sheet's `in:` bound (plan Q9), because `ItemFormView`'s "Date bought" fills the same field and takes any date |
| Condition | `RatingField`, the same one `ItemFormView` uses |
| Comparison line | `note` in `label`, `8` clear above and below; sentence case, no color and no arrow — "$120 less than you estimated" |
| Refused | as the sale sheet: a refused price's rule turns `red`, and a purchase that wasn't recorded keeps the sheet open and says why |
| **Sell Plan bar button** | |
| Action | `Text(PurchaseCopy.swipeBuy)` — the word **Buy** — at `.topBarTrailing`. A bar button rather than a menu: a one-row menu is a menu for nothing. The word rather than a bag glyph, which read as *cart* on the one screen whose subject is selling (`015` T012a). Shown while the plan offers a purchase, not on a completed plan's record, and joined by a red **Delete** of its own (`009`) |

### Sell plan list (`009`)

| Property | Value |
|---|---|
| **Mark** (the tab's icon until `025`) | `TabPlans` — `design/icons/tab-plans.svg`, in the tab set's language (24 viewBox, flat `#000` fills, the `scale(1.2)` group, round-capped `1.5` strokes): a tipped scale — a post on a base carrying a beam that rises to the right, a block at 0.45 opacity on the low end and a solid block on the high end. The faint block is what's set aside, the solid one what's wanted. Template, vector preserved |
| **Plans screen header** | |
| Header | the *List header*, with "3 Active" or "1 Completed" for its small caps |
| Controls | **Sort By** at the left while the side has rows, the **"…"** (`moreActions.plans`) at the right **always**, over an empty side too, since Settings is never gated (spec Decision 17). Its system menu holds one row, **Settings** |
| **Row** | |
| Head | a numbered ruled row: the thumbnail, then the name, and the last part of the category in `italic` and `muted` |
| Picture | **a slot on every row, on both sides** (spec Decision 16). An Active row draws the wanted item's photos, or its drawing in a wish's outline. A Completed row draws the photos of the item the purchase created, and the gear drawing when the purchase recorded none or that item has since been deleted. It never falls back to the wanted entry's own photos |
| Lines | `SellPlanSummary.rowLines`, a line each under the category, in the same `italic`: on Active, set-aside count, then sold count, then **Covered**; on Completed, the bought date, the past-tense sold count, then **Covered**. A zero count gets no line. **No money figure, no rating, no trailing column** (spec Decision 5) |
| Covered | a word like the other lines, never a badge and never `green`. It is an observation, not a gain |
| Tap | the whole row (`.contentShape`), per *Tap targets* above |
| Swipes | leading, **Active rows only**: **Buy** on `brassFill`, `ActionBuy`, spoken "Mark as bought…", the Wishlist's middle action exactly. Trailing, both sides: **Delete** on `redFill` |
| **Empty states** | `EmptyStateView`, no action. Marks: `TabPlans` for no plans and for nothing completed, `TabWishlist` for nothing wanted, and the app's iCloud mark for still syncing |
| **Sell Plan bar** | |
| Active plan | **Buy** (`brass`, the word) and **Delete** (`red`, the word) as **two separate buttons**, with a `ToolbarSpacer(.fixed)` between them (spec Decisions 13, 14). Plain words in `button` with no glass, ending at the gutter |
| Completed plan | **Delete alone**, with no stray gap before it |
| **Completed plan's record** | the active heading's shape with **Completed** as its state word, then "Bought <date>" in `italic` and `muted`, then the Sold section or "Nothing was sold toward it.". No figures (R1), no candidates |
| **Settings** | |
| Delete All Sell Plans… | the third row under Delete, above the unchanged footer |

### Settings (`013`, `025`)

A sheet over every tab, on `raise`.

| Property | Value |
|---|---|
| Bar | the system's, on the sheet's own ground with the *List header*'s hairline and small title once scrolled. **Done** at the right, a plain word in `body` and `ink`, ending at the gutter. Never disabled |
| Title | `PageTitle`, scrolling with the page; the first section `30` under it |
| Order | Appearance, Export, Templates, Market, iCloud, Delete, About, each a `DetailSection` |
| Appearance | Automatic, Light and Dark as three chips |
| Rows | `RuledRow`'s slim kind, without a number: `58` tall at least, `9` above and below. The group is drawn `10` past its own edges, so that the first name stands about as far under the section's rule as in the prototype |
| A row | its name in `rowTitle` and `ink`; a chevron at the right when it opens the share sheet; while it works, "3 of 12" in `italic` and a small spinner |
| Delete | the three names in `red`, no chevron, over one line in `body` and `muted` |
| Nothing to act on | the name in `label` at full strength, never faded further |
| iCloud | the state in italic at the right of the rule, what it means under it in `body` and `muted`. One element to VoiceOver |
| About | "Trove" in `heading`, the tagline in `italic`, the version in `rowItalic`, the attribution in `body` and `muted`, two text buttons |

### Import review (`021`, `025`)

A screen of its own, on `page`, over either list.

| Property | Value |
|---|---|
| Bar | as Settings'. **Cancel** (or Close) at the left in `body` and `ink`, **Import** at the right in `button` and `brass`; both always in reach |
| Notice | under the bar, pinned with it at every size: `rowTitle` in `ink` over a rule across the whole width |
| Title and counts | `PageTitle`, `18`, then a line each in `body` and `muted` |
| Between sections | a rule `2` tall across the page, `38` above it and `14` under it, then the section's `eyebrow` |
| Between items | `RuledRow`'s rule, `1` tall and stopping 100 short, `12` above and below it |
| An update | the item's name in `rowTitle`; per field, its name in `muted` in a column `112` wide, and beside it "Was …" in `italic` and `muted` over "Now …" in `body` and `ink`. Stacked at the accessibility sizes |
| An addition | its name in `rowTitle`. Skipped rows and notes in `body` and `muted` |

## Print palette and type — PDF export (`011`)

The exported PDF is print-first: a white page and dark text, whatever mode
the app is in. These are **print-only tokens** (`PrintPalette` and
`PrintType` in `PDFComposer`). The palettes above are for screens, and the
two must not be "unified". `025` changed the PDF's typefaces and nothing
else about it.

| Token | Value |
|---|---|
| Paper | `#FFFFFF` |
| Ink | `#1C1A17` |
| Secondary | `#6A645C` |
| Hairline rule | `#D8D3CA`, `0.75pt` |
| Print brass | `#8F6E3E` (≥4.5:1 on paper) — cover money figures |
| Page | US Letter `612×792pt`, `54pt` margins |
| Photo box | `132×99pt`, aspect-fit, top-right of the entry |

`014` adds a **second document, "Sold Items"**, on exactly these tokens and
no new ones: TOTAL SOLD FOR in print brass (the headline slot), TOTAL PAID
and REALISED in ink, the count line "N sold", no floor note, and each entry
led by Sold · Sold for · Sold at · Outcome · Sale note above the owned grid.
The sale's sign is carried by `SaleCopy`'s words, never by color —
`PrintPalette` has no green or red and gains none.

| Text | Face | Size (pt) |
|---|---|---|
| Wordmark, tracked `4` | Source Serif Display | 26 |
| Cover title | Source Serif Subhead | 20 |
| Entry name | Source Serif Subhead | 14 |
| Cover totals | Source Serif Subhead | 15 |
| Money in an entry | Source Serif Regular | 10.5 |
| Field values, dates, codes and serial numbers | Inter Regular | 10.5 |
| Notes | Inter Regular | 10 |
| Cover floor note | Inter Regular | 9.5 |
| Labels, tracked capitals | Inter Medium | 7.5 |

The faces are the app's own, by PostScript name. The sizes are fixed and
ignore the iPhone's text-size setting. Each style's line height is held at
what the previous faces gave, so the pages break where they did.
