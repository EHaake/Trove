# Prototype against the checkpoint build

2026-12-23. The person said the checkpoint "looks pretty good so far" but
"doesn't quite have the visual cohesion I saw on the prototypes", and asked for
this comparison. The changes below are the response, and amend `025`'s spec.
Prototype screens at 2x are in `prototype/`; exact values are in `style.css`.

## What differs, most visible first

1. **Pictures.** The prototype gives a piece without a photo a drawing of its kind
   of gear, on a warm tile. The app shows a grey photo symbol.
2. **One headline per page.** The prototype puts a large title first on every
   page, alone on its line under a small caps line. The app's list title shares
   its row with three controls, and an item's title sits under its photo.
3. **One big number.** The prototype shows a piece's value at 58 points with the
   gain in a sentence. The app shows two equal, small figures, with the gain
   under what was paid.
4. **Quiet controls.** The prototype switches with underlined words and plain
   icons. The app uses floating glass capsules, which look like another app's.
5. **Calm rows.** The prototype uses a 4:3 tile, one short italic line and a muted
   note under the price. The app uses a square tile and a long line, and prints
   green or red on every row.
6. **Tight sections.** In the prototype the rule stops before the word or button at
   its right, and the numerals sit together at the left. In the app the rule runs
   under the word and the numerals spread across the page.
7. **Two-digit margin numbers**: 01, 02, not 1, 2.
8. **A solid header once scrolled**, with the title small in serif and a hairline.
   In the app, content shows through behind the buttons and the clock.
9. **Forms.** The prototype puts label and value on one line, has a serif title at
   the left, and saves with one button. The app stacks them and saves in two places.
10. **The tab bar and + button.** The prototype has words only, with + beside them
    and the page fading out underneath. This stays in stage 3.

## What changes in stage 2

- **Illustrations.** An item or wish without a photo shows a drawing chosen from
  its category path, most specific part first, then its name. `case` is the
  fallback. `illustrations/small` is for tiles under 90 points and `large` for page
  pictures. They tint with one color: `--iP` on `--tP`. Category tints stay in
  stage 3. A real photo always wins, and drawings are never saved as photos or
  exported. They are decoration to VoiceOver.
- **Titles** are 47 points on their own line, under the small caps line. A name
  that would take more than two lines at 47 is set at 36. The item page reads caps
  line, title, photo, value.
- **List header.** Plain icon and text controls sit on a row above the caps line.
  Owned and Sold become underlined tabs under the title, as do the other
  two-sided switches. Sort is a plain text button that opens the same system menu.
- **Item page.** "Your value" at 58 points, then the gain in words, such as
  "+$900 since you paid $2,950". A loss, no change and no value each have wording
  of their own. Changing a value still happens in the form, so there is no Update
  value button until stage 5. No chart yet.
- **Rows.** Tile 56 x 42. The line under the name is the last part of the category
  and the keep rating: "Cameras, Keep 3". The gain keeps its sign and gets its
  dollar sign, in the muted color. Green and red stay on the item page and in totals.
- **Sections, numerals, margin numbers, scrolled header**: as the prototype.
- **Forms**: label and value on one line, stacked when the text size needs it; a
  serif title at the left; one Save, at the bottom. Cancel stays.

Nothing here changes what the app can do. The accessibility criteria still apply.
