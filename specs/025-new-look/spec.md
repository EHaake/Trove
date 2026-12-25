# 025 — New Look

**Status**: **Approved** (2026-12-22) by the person, with the six **P-items**
as written; they are now decisions. **Amended** 2026-12-23 after the person saw
the first screens (see "Amendment, 2026-12-23"); they judge the result at the
next look. On 2026-12-24 the person approved it ("Ok this looks much better!") and asked for
words in place of the tab bar's icons (see "Amendment, 2026-12-24").

**Depends on**: `004-themes` (light, dark and the appearance choice),
`018-system-design-language` (system controls, Trove content),
`016-collection-value-history` (merged first). Absorbs `017-dynamic-type`.
Adds no outside service and no new data.

This is stage 2 of the approved
[redesign integration plan](https://claude.ai/artifact/5h7PWziuufQchj15AByx3h).
The look is the one in the approved
[final prototype](https://claude.ai/artifact/FZXUkDKGZuxYERwMVGwA3w), whose
stylesheet holds the exact values. Its stylesheet and screen templates are copied
to `design/elements/025-new-look/`.

## Summary

Today's screens take on the redesign's colors, type and shared pieces, in light
and dark, and follow the iPhone's text-size setting. The tabs, the screens and
what each one does stay the same. The new layouts begin in stage 3.

## What and why

The person's goal for the redesign is an app that looks professional,
intentional and clean. Changing the look first means every later stage is built
once, from finished pieces. The app will look half old and half new until stage
6: new colors and type on the old arrangement of screens.

Text size comes along because every font is being replaced anyway. Today Trove
ignores the iPhone's text-size setting completely.

## Core behavior

### Colors

- **Light is Brass**: warm ivory, near-black ink and a deep brass accent. It has
  no dark blocks, including in charts, buttons and chips.
- **Dark is Dusk**: warm charcoal rather than black, with a brighter brass.
- Green means a gain and red means a loss. Both come with a sign or a word, so
  color is never the only signal.
- Text and its background always have a contrast of at least 4.5 to 1. The small
  label color in light mode falls just short on the soft fill (4.46 to 1), so it
  isn't used there.

### Type

- **Source Serif 4** for titles, money and large figures. **Inter** for
  everything else. Small supporting lines are in Source Serif italic.
- Archivo and IBM Plex leave the app.

### Shared pieces

- **No cards.** Content sits on the page, separated by space and thin rules. The
  rule under a list row stops short of the right edge, and the last row in a
  section has none. Sheets and floating messages keep a raised surface.
- **Lists** have a small italic number in the left margin that counts the rows as
  sorted. It never pushes the content sideways (P1).
- **Buttons** are rounded: solid brass for the main action, a thin outline for
  others, and a red outline for destructive ones.
- **Chips and switches** show the chosen option in a pale brass tint, never a
  dark fill.
- **Empty states, fields, search, photo frames and progress bars** take the same
  treatment.

### Ratings

- **Keep** is a row of numerals, 1 to 5, with the chosen one underlined in brass
  and its meaning in words beside it: Ready to sell, Leaning sell, On the fence,
  Keeping, Never selling. The dial goes. Saved ratings don't change.
- **Condition** uses the same control with the six grades the person kept, from 1
  for Broken to 6 for New, with the grade's name beside it. The sideways row of
  chips goes.
- **The wishlist** says Someday, Soon or Next in words. The three-bar gauge goes.
- In a list row or a sell plan, the keep rating is a short line of text, such as
  "Keep 4" (P2).

### What stays the system's

Menus, alerts, the tab bar, the navigation bar and the + button stay the
iPhone's own, colored to match (P3). The prototype's tab bar and + button arrive
with the new navigation in stage 3.

### Text size

- All text in the app follows the iPhone's text-size setting, up to the largest
  accessibility size.
- When text no longer fits side by side, it moves onto more lines. Nothing is cut
  off, overlaps or becomes unreachable. Names and money are never shortened to
  "…" at the accessibility sizes.
- The largest figures, such as the collection's total, grow less than body text
  because they start large (P4).

### Appearance setting

- System, Light and Dark stay, and "System" is renamed **Automatic**.
- Someone who chose an appearance keeps it. Someone who never chose now gets
  Automatic, where today they get Dark (P5).

### Exports

- The PDF keeps its white page, its layout and its fixed text sizes, and changes
  to the new typefaces (P6).
- Spreadsheet exports don't change.

## Acceptance criteria

- [x] 1. Every screen, sheet and empty state uses the new colors and typefaces in
  both light and dark. No old color, typeface, card, dial or gauge remains.
  **Record**: `ThemeTests` pins every color to the prototype's, in both modes, and finds no
  color written into a screen (the tab bar's soft shadow, black at a low opacity, is the one). `FontRegistrationTests.theBundleShipsOnlyTheFacesTheAppUses`
  finds the seven new faces and no other. The old names, cards, dial and gauge are deleted
  from the code (T009, T010, T019). Every screen was seen on a small iPhone in both modes (T021a);
  empty states keep their small marks, the Overview's gauge symbol among them (plan §4). What the iPhone draws itself, such as menus and alerts, keeps the iPhone's font
  (P3, plan R4).
- [x] 2. In light mode, no button, chip, chart or block has a dark fill.
  **Record**: `ContrastTests.noFillIsDarkInLightMode` holds every fill to a measured limit
  (R7), and `onlyTheirOwnersDrawTheGrounds` keeps each fill where it belongs. Looked at
  screen by screen on a small iPhone (T021a).
- [x] 3. Every pairing of text and background the app uses has a contrast of at
  least 4.5 to 1, in both modes. Disabled controls are the one exception.
  **Record**: `ContrastTests.everyTextPairIsAtLeastFourAndAHalfToOne`; the lowest pair is
  4.95. Xcode's contrast audit runs over the drawn screens in `TextSizeUITests`. **An
  exception found while building**: the word under a swipe action is drawn by the iPhone, in
  a gray Trove can't set, 3.34 to 1 in light mode. The project's coordinator accepted it and
  the person was told at the first look (plan §3).
- [x] 4. Gains and losses carry a sign or a word as well as color.
  **Record**: `CurrencyFormattingTests` and `ValueCopyTests` (the sign), `SaleCopyTests`
  (Gain or Loss), `SellPlanCaptionTests` (the word "Covered"), and
  `ItemDetailScreenTests.theSoldMarksColorRepeatsItsWord`. Rows draw the difference in
  neither color: `GainOrLossTests.aRowDrawsNoGreenAndNoRed`.
- [x] 5. List rows show their number in the margin, and rules stop short of the
  right edge. Content lines up with the title above it.
  **Record**: `RuledRowTests` (the rule, the last row, a number that moves nothing) and
  `ItemListScreenTests.aRowStartsWhereTheTitleDoes`. The numbers were right after a sort, a
  search and two drags (T013), and after a drag at the largest text size (T021b). **A reading (R9)**: at the accessibility
  text sizes the number stands above the name, because the margin has no room for one that
  can be read.
- [x] 6. Keep and condition can be set by tapping a numeral, and the meaning in
  words updates at once. Every saved rating, grade and wishlist level reads the
  same after the update as before.
  **Record**: `testKeepIsSetWithATapAndIsFixedOnASoldPage`,
  `testBrokenAndNewAreSetFromTheItemForm` and
  `testHowMuchItIsWantedIsSetOnThePageAndOnTheForm` tap them. `ConditionGradeTests` opens a
  collection saved before this spec and reads every rating, grade and level the same, and an
  item made on the version before kept its own (T021c). **A reading (R2)**: "the same" is
  the saved number, grade and level. Keep's levels 2, 4 and 5 have new words, which this
  spec gives them.
- [x] 7. VoiceOver reads a rating as its number, its scale and its meaning, and
  can change it.
  **Record**: `RatingFieldTests` reads and steps what the app hands to VoiceOver: "Keep, 4
  of 5, Keeping", stopping at both ends. **Nobody has heard it**: no agent can listen to
  VoiceOver, so how it sounds is the person's to try.
- [x] 8. At the default text size, every screen fits a small iPhone (375 points
  wide) with nothing cut off.
  **Record**: `ScreenFitTests.nothingIsShortened` measures 64 screens, sheets and states at
  375 points in both modes, with no exception left. Every screen, sheet, menu and
  empty state was looked at on a small iPhone, in both modes (T021a).
  **A reading (R3)**: this covers names too. A long name takes more lines, at every size.
- [x] 9. At the largest accessibility size, every screen can be read and used in
  full, with nothing overlapping or cut off.
  **Record**: `ScreenFitTests` again at the largest size. `TextSizeUITests` reads each
  screen to its end, uses its last control and runs Xcode's accessibility audit, on a large
  and a small iPhone. Overlaps and broken words were looked for by eye, on sheets of every screen (T020) and at the largest and the last ordinary size (T021b). **A
  limit**: while a field is being typed in, a value longer than the field shows only the
  part around the cursor, as iPhone fields do. It is whole before and after. The words in
  the tab bar stay one size, and holding one shows it large, as the iPhone's own tab bar
  does. A single word wider than the screen breaks across lines.
- [x] 10. Changing the text size while Trove is open updates the screen without a
  restart.
  **Record**: `ScreenFitTests.anOpenScreenFollowsATextSizeChange`, and
  `TypeGrowthTests.everyRoleGrows` for every kind of text. Changed on the phone with an item
  page, the Items list, the Overview and a half-typed form open (T021b).
- [x] 11. A saved appearance choice survives the update. With none saved, Trove
  follows the iPhone.
  **Record**: `AppearanceStoreTests`, with the saved words typed out. On a simulator, Light
  chosen on the version before was still Light on this one, and a fresh install followed the
  phone (T021c).
- [x] 12. Everything that can be done today can still be done, on the same screen
  (amended 2026-12-23; it said "in the same place").
  **Record**: The UI suite, which adds, edits, copies, sells, buys, plans, deletes, sorts,
  searches and imports on the same screens as before, and finds each export where it was.
  **What moved or went**: search and the category chips now scroll away with the title; an
  item's page gives the difference as an amount and not also as a percentage; a wish's note
  shows on its page and no longer in its row; a row names the last part of its category, not
  the last two; the sale, purchase, item and wish forms have their one Save at the bottom; and a
  wish's page no longer says "Wanted" above the name.
- [x] 13. The PDF has the same content and layout in the new typefaces, at the
  same size whatever the text-size setting. CSV files are identical to before.
  **Record**: `PDFComposerTests.theExampleIsLaidOutAsItWasRecorded` compares every line of a
  six-page example with positions recorded in the old typefaces, and
  `theExampleIsInTheNewTypefaces` reads the new ones. PDFs made at the default and the
  largest text size matched page for page (T021c). The code that writes a CSV wasn't
  touched, and its tests, the import's and the sample files' pass as they were. **A reading
  (R6)**: the letters have other widths, so in another document a long note can wrap at
  another word, or take a line more or less.
- [x] 14. Buttons and chips respond anywhere inside their shape, in an area at
  least 44 points tall.
  **Record**: `ControlSizeTests` asks a real window about points over each kind's whole
  shape. `testAChipAndAnOutlineButtonRespondAwayFromTheirWords`,
  `testWhatScrollsSidewaysInAFormAnswersInItsMargins` and
  `testATabAnswersFromTheTopOfTheBarToItsEnd` tap away from the words.
- [x] 15. The person has seen the main screens in light and dark and says the look
  matches the prototype.
  **Record**: On 2026-12-24 the person saw the Items list, the item
  page and the item form beside the prototype, in both modes, and said "Ok this looks much
  better!" On 2026-12-25, with pictures of every screen in both modes to hand, they ran the
  finished app on a simulator and said "Looks fantastic. [...] it really looks great now.
  [...] Go ahead and merge". They didn't say which modes they ran it in, and added that
  there is still work to do.

## Non-goals

- **New tabs, the new Collection home, category pages and the search button.**
  Stage 3, which also brings each category's own tint.
- **Changes to what a screen does**, including the market figures. Reverb leaves
  in stage 5 and wears the new look until then.
- **Charts.** The existing bars are recolored; the new charts come in stages 3, 5
  and 7.
- **A new app icon.** The redesign hasn't designed one.
- **iPad, landscape or foldable layouts.**

## Amendment, 2026-12-23: closer to the prototype

After the first pictures the person said: "It doesn't quite have the visual
cohesion I saw on the prototypes but it's most of the way there. It's hard to
point out exactly what to change, so if you don't mind I'd appreciate if you went
back to the prototypes and compare what you've built so far to them." The
comparison is `design/elements/025-new-look/comparison.md`. What follows is what
it changes, and where it differs from the text above, it wins. The person hasn't
approved each item; they see the result, beside the prototype, before the other
screens are changed.

- **Illustrations.** An item or wish without a photo shows a drawing chosen from
  its category path, most specific part first, then its name, with a plain case
  when nothing matches. All drawings share one warm color; each category's own
  tint stays in stage 3. A real photo always wins. Drawings are never saved as
  photos or exported, and VoiceOver passes over them.
- **Titles** are 47 points on their own line, under the small caps line. A name
  that would take more than two lines at 47 is set at 36. The item page reads
  caps line, title, photo, value.
- **List header.** Plain icon and text controls sit on a row above the caps line.
  Owned and Sold become underlined tabs under the title, as do the other two-sided
  switches. Sort is a plain text button that opens the same system menu.
- **Item page.** "Your value" at 58 points, then the gain in words, such as
  "+$900 since you paid $2,950". A loss, no change and no value each have wording
  of their own. Changing a value still happens in the form. No chart yet.
- **Rows.** The picture is 56 by 42. The line under the name is the last part of
  the category and the keep rating: "Cameras, Keep 3". The gain keeps its sign,
  gets its dollar sign and is muted. Green and red stay on the item page and in
  totals.
- **Sections and numbers.** A section's rule stops before the word or button at
  its right. The rating numerals sit together at the left. Margin numbers have two
  digits: 01, 02.
- **Scrolled header.** Once a page scrolls, its header is solid, with the title
  small in serif over a thin rule.
- **Forms.** Label and value share one line, and stack when the text size needs
  it. The title is serif, at the left. There is one Save, at the bottom. Cancel
  stays.

Criterion 12 becomes: everything that can be done today can still be done, on the
same screen. Nothing here changes what the app can do. The tab bar and the +
button stay as they are until stage 3, which also gets new tab bar icons.

## Amendment, 2026-12-24: words in the tab bar

The person, on seeing the first screens rebuilt: "Ok this looks much better! For the
tab bar icons, I'd just remove the icons and replace them with the text from the
prototype for now. We can do a tab bar icon spec later. Also the prototype has 3
while Trove currently has 4, we should probably consolidate down to the 3 given the
difference in the layout of the app for the overhaul. But I'll let you decide when
the right moment for that is." Where this differs from the text above, it wins.

- **The tab bar shows words only**, drawn as the prototype's: the chosen word sits on
  a pale brass pill, in light and dark. The four tabs keep their names: Overview,
  Items, Wishlist, Plans. Tapping, tapping the current tab to go back, VoiceOver and
  large text work as they do now.
- **Three tabs come in stage 3**, where Overview and Items become Collection. That
  is when the screens they lead to change (decided by the project's coordinator, the
  person having left the moment open). The + button's place waits for it too. Icons, if any, are a later spec.
- **Prices can be pasted with a currency sign and thousands separators**, such as
  "$1,200", in every form. An amount that can't be read is never dropped silently
  in any form: the Save stops and says so (the project's coordinator).

- [x] 16. The tab bar shows the four names without icons, the chosen one on a pale brass
  pill, in both modes. Every tab can be reached, read whole and heard with VoiceOver at every
  text size, and tapping the current tab goes back to its first screen.
  **Record**: `WordTabBarTests` (four whole names, the pill, both modes, default and largest
  size), `testTheTabBarIsFourWordsWithTheChosenOneSelected`,
  `testTheCurrentTabGoesBackToItsFirstScreen` and
  `testATabAnswersFromTheTopOfTheBarToItsEnd`. The words stay one size, and holding one
  shows it large. As with 7, nobody has heard VoiceOver read them.
- [x] 17. In every form, a price pasted with the item's currency sign and separators saves as
  that amount, and one that can't be read stops the Save and is marked.
  **Record**: `MoneyEntryTests`, `SaveRefusalsTests` (the sale, the purchase, the wish and
  the item) and `ItemFormViewModelRefusedFieldsTests`; on screen,
  `SaleAndPurchaseScreenTests`, `WishlistFormScreenTests` and
  `testAValueThatCantBeReadRefusesTheSave`. Another currency's sign is refused, never
  converted, and so is an amount of 1,000,000,000,000 or more.

## Project rules this changes

Each is its own commit before the code that depends on it:

- `CLAUDE.md` requires destructive actions in rust. They become the redesign's
  red, and keep asking in words before anything is deleted.
- `design/brief.md` and `design/tokens.md` get the new colors, type, spacing and
  shared pieces. Tests that guard the old dial, gauge, cards and fonts are
  replaced by tests for what takes their place.

## Decisions

1. **The look is Index: cardless, with short rules and margin numbers, in Source
   Serif 4 and Inter** (the person, 2026-12-04 and 2026-12-05).
2. **Light is Brass with no dark blocks, and dark is Dusk** (the person,
   2026-12-04).
3. **Ratings are underlined numerals, and condition keeps its six grades** (the
   person, 2026-12-21, approving the integration plan).
4. **Destructive actions confirm in words and don't rely on color alone** (the
   person, 2026-11-30).
5. **The screens move closer to the prototype within this stage**, as the
   amendment of 2026-12-23 lists (at the person's request for a comparison; the
   list came from the comparison, and they confirm it when they see the screens).

## Open questions

None.
