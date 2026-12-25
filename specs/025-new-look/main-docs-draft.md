# `025` — text for `main` after the merge

Drafted at T022's close-out (2026-12-25). Apply to `main` once the branch has
merged: `specs/ROADMAP.md`, `DECISIONS.md` and `README.md` are prose and may be
committed straight to `main` (the constitution's documentation exception).
Nothing here is live until then.

**Blanks to fill**: `<MERGE DATE>`, and from the end-of-spec run `<UNIT TESTS>`,
`<UNIT SUITES>` and `<UI TESTS>`. The status row assumes that every criterion is
met, criterion 15 included; if the person says otherwise at the merge, say so there.

---

## `specs/ROADMAP.md`

### 1. The status table — a new last row, after `016-collection-value-history`

| `025-new-look` | **Shipped** — merged to `main` <MERGE DATE> via [PR #36](https://github.com/EHaake/Trove/pull/36); every task through T022's close-out and the pre-merge sweep done; forty-nine tasks, counting lettered ones, **<UNIT TESTS> unit tests in <UNIT SUITES> suites** and **<UI TESTS> UI tests** green in the end-of-spec run. All seventeen criteria met, with a record for each in `spec.md`. **Stage 2 of the redesign: every screen has the new look, and every screen follows the iPhone's text size.** Warm ivory in light and warm charcoal in dark, Source Serif and Inter, no cards, short rules with a small number in the margin, and a drawing of the gear where an item has no photo. Keep and condition are numerals to tap, with their meaning in words. The tab bar is four words. Someone who never chose an appearance now follows their iPhone. A price can be pasted as it stands, and one that can't be read stops the Save. **It takes in `017-dynamic-type`.** Not checked by anyone: how VoiceOver sounds, and iOS 26. |

### 2. A new entry, where `017`'s stood

- **`025-new-look`** (**Shipped <MERGE DATE>** via
  [PR #36](https://github.com/EHaake/Trove/pull/36) — see
  `specs/025-new-look/` for the full record) — stage 2 of the redesign: the new
  colors, type and shared pieces on today's screens. It went before the new
  layouts so that each later stage is built once, from finished pieces. **What
  changed on the way**: after the first pictures the person asked for a comparison
  with the prototype, and three screens were rebuilt closer to it before the rest
  followed. They then asked for words in place of the tab bar's icons. **For the
  stages that follow**: `design/tokens.md` holds every size and color, and
  `design/elements/025-new-look/` the prototype they come from. A list takes
  `TabList`, a form `FormLayout`, a sheet with steps `SheetStep`. **Left open**: how
  VoiceOver sounds, and one check with two devices (`specs/SYNC-CHECKS.md` 3.18).

### 3. `017-dynamic-type`: the whole entry becomes

- **`017-dynamic-type`** (**Absorbed by `025-new-look`**, shipped <MERGE DATE>; it
  has no folder of its own) — the iOS text-size setting, which Trove used to
  ignore. Every font was being replaced anyway, so the setting came with them.
  All text the app draws now grows with it, up to the largest accessibility size,
  except the words in the tab bar. The PDF doesn't, on purpose.

And in `003`'s follow-ups, "**Numbered `017-dynamic-type` on 2026-09-19** — see its
entry below." becomes "**Shipped with `025-new-look`.**"

### 4. `024-system-navigation-bars`: a line at the end of the entry

  **Changed by `025`**: the header this entry describes is gone. The title now
  scrolls away with the list, and a plain sort word and "…" stay above it in a bar
  the app draws, without glass. The question left is whether the system's bar should
  replace that one.

### 5. "Refused saves that are never undone": what `025` fixed

At the end of the entry:

  **Partly fixed in `025`**: the wishlist form now undoes a refused save, so number 2
  is gone, and the form no longer leaves its own change pending. `toggle` and `move`
  still do, and show no message. Because the form now rolls back, the stop in number 1 may come at the
  second refusal instead of the third; that is from reading, not tried. Number 3 stands. A refused
  Keep or wanted level, set on a page, is the same kind: silent, and left pending.

### 6. Six small entries, after "Two amounts in an import…"

- **A PDF writes a sale's gain or loss in dollars, whatever the item's currency** —
  found at `025`, in merged code. `ExportSchema` calls `SaleCopy.rowOutcome` without
  the item's currency. Only an imported file can give an item another currency.
- **A refused "Return to collection" says nothing** — read from the code at `025`. The
  item stays sold, as stored, but no message appears (`ItemDetailViewModel.returnToCollection`).
- **The search's clear button at the accessibility sizes** — found by review at `025`. No test
  covers it there, and at the smallest of those sizes its area may reach about 7 pt over the end of
  the first line of text.
- **`TextSizeUITests` doesn't say when it stops short of a page's end** — found by review at `025`.
  It reads at most 20 pages of a screen, 6 of a sold item and 5 of the import review, and passes.
- **A total gain under 50 cents reads "+$0" on the Overview**, where an item says "No change".
- **A sale made from a plan whose wish was deleted on another device says nothing about
  it** — found by review at `025`. The sale is recorded without its link to the plan.

---

## `README.md`

### 7. Features

**Lines 13–19**, from "photos, and a" to "sideways.":

      photos, and a **Keep** rating from 1 to 5 that doubles as a quiet signal
      for what might be worth selling. New or used is optional and never
      guessed: an item you haven't said it for just reads "Bought", and
      nothing is inferred from its condition. Condition is a six-grade scale,
      from 1 for Broken to 6 for New. Both are a row of numerals: tap one, and
      its meaning stands beside it in words.

**Lines 20–23**, to "mean structurally different things.":

    - **A wishlist** with its own rating for how much you want a thing, in
      three words: Someday, Soon or Next. It isn't a number like Keep, since
      the two ratings mean different things.

**Line 42**: "**A dashboard**" becomes "**An Overview**". **Line 49**: "with low
desire-to-keep" becomes "with a low Keep rating". **Line 52**: "Within a desire level"
becomes "Within a Keep level".

**Lines 69–71**: "The Overview gains an "active sell plans" card that takes you" becomes
"The Overview has an "active sell plans" line that takes you".

**Lines 79–80**: "the dashboard gains a Sold card — how many" becomes "the Overview has a
Sold line — how many". **Lines 84–85**: "shows the sale directly under its name" becomes
"leads with the sale, under its picture".

**Line 161**, the whole Appearance entry:

    - **Appearance** — Automatic, Light or Dark, in Settings. Light is warm ivory
      with a deep brass accent, and Dark is warm charcoal with a brighter one.
      Automatic follows the iPhone, live, and is where everyone starts who hasn't
      chosen. The choice stays on the device.
    - **Text size** — the app's text follows the iPhone's setting, up to the largest
      accessibility size. What no longer fits side by side moves onto more lines.
      The words in the tab bar stay one size, and holding one shows it large.
    - **Drawings** — a piece with no photo shows a drawing of its kind of gear, chosen
      from its category and its name. Your own photo always takes its place, and a
      drawing is never saved or exported.

**Lines 162–172**, the whole "System controls, Trove content" entry:

    - **System menus, Trove's own drawing** — every menu is iOS's own: the sort, every
      tab's "…" and the Overview's category order. The rest is drawn by Trove: serif
      titles and figures, rows on short rules with a small number in the margin, the
      rating numerals, and a tab bar of four words. The add button is a brass glass
      disc.

### 8. Status

"Seventeen specs shipped" (line 179) becomes "Eighteen specs shipped". The "and" before
`016-collection-value-history` goes, and after that entry's closing parenthesis, before
the full stop:

    , and `025-new-look` (merged <MERGE DATE> — a new look in light and dark, with
    Source Serif and Inter, drawings for gear without a photo, ratings as numerals,
    and text that follows the iPhone's size setting)

These entries say what shipped then, and need a short note that it has changed:

- **`004-themes`** (lines 201–203): after "in Settings", add ", since repainted by `025`".
- **`018-system-design-language`** (lines 221–225): after "brass on the primary side", add
  "; `025` has since replaced the glass and the toggle with plain words and tabs".
- **`020-purchase-provenance`** (lines 228–229): "Very Good on a six-grade condition row that
  scrolls" becomes "Very Good as a sixth condition grade".

### 9. Built with — a new line after Dependencies

    - **Type**: [Source Serif 4](https://github.com/adobe-fonts/source-serif) by Adobe
      and [Inter](https://github.com/rsms/inter) by The Inter Project Authors, both
      unmodified and under the SIL Open Font License 1.1. The licenses are in
      `Trove/Fonts/` and ship inside the app. "Source" is a trademark of Adobe.

### 10. Project structure

    Trove/Fonts/            Bundled type (Source Serif 4, Inter) and their licenses

"`design/elements/`" (line 323) gains "`025`'s prototype and drawings" in its list.
"Dashboard/" in the `Views/` line stays: the folder kept its name. After the
`016-collection-value-history/` line:

      025-new-look/          Shipped — the new look, and the iPhone's text size, on every screen

And `018`'s line (313): "Shipped — the system's menus; its glass header controls, until 025".

---

## `DECISIONS.md` — a new section, after `016`'s

## A new look, and the iPhone's text size (`025`, complete <MERGE DATE>)

The product decisions are numbered 1–5, with the P-items and two amendments, in
`specs/025-new-look/spec.md`. This records what reaches beyond that spec.

- **The prototype wins on size and spacing** (plan §14). The first screens followed the
  prototype's colors and type but kept their own arrangement. The person found them most of
  the way there and asked for a comparison. Its findings became the rule: where the app and
  the prototype differ in size, spacing, weight or alignment, the prototype is right, unless
  it breaks a criterion. Three screens were rebuilt and shown before the rest followed. **For
  later stages**: put the build beside the prototype before anyone is asked how it looks.
- **Static font files, not variable ones** (Q1). SwiftUI has no way to set a variable font's
  axes. It would have taken a UIKit bridge, and lost the text growth that comes free with a
  named font. The cost is two weights rounded to the nearest file. The files are unmodified, as
  the license asks for a reserved name.
- **One red** (Q2). It marks a loss, a deletion, a rejected field and something that failed. The
  word beside it says which. An item with no value is no longer red, since nothing is lost.
- **The swipe actions' fills don't change with the mode.** The system draws their icons white in
  both modes. White on dark mode's brass or red is about 2.3 to 1, so the darker fills of light
  mode serve both. The word under each circle is the system's too, in a gray that Trove can't
  set; in light mode it is 3.34 to 1. Apart from disabled buttons, that is the one text below 4.5
  to 1.
- **The header scrolls away and its controls stay** (plan §14 D5), on the three lists, at every
  text size. This reverses `001`, which kept the title, search and chips in place. It costs a
  scroll back to the top to change a search. It gives more rows in view, and one layout instead of
  two: at the largest sizes a header that stayed would fill a small iPhone's screen. The Overview
  and the Sell Plan do the same with their bar.
- **Lists end with room under the last row** (Q11). This reverses `001`, which let the + button
  cover the last rows so that its glass had something to show through. What it covered then was
  the dial. Now it would be the money. Above the tab bar the content fades out instead.
- **List controls lose their glass** (plan §14 D4). This reverses the look of `018`, not its rule:
  every menu is still the system's. The sort is a word, "…" is plain, and the two sides are
  underlined tabs again. Glass is left on the + button and on the system's back button.
  Hiding that one on the item page cost the swipe back.
- **Words in the tab bar** (the person's instruction, 2026-12-24): "I'd just remove the icons and
  replace them with the text from the prototype for now." The system's bar can show words, but iOS
  27 ignores every setting for the color behind the chosen one. So Trove draws a small bar over
  the system's tabs. Every pushed screen has to go through `tabDestination`, which leaves room for
  it. Icons, if any, are a later spec; three tabs are stage 3.
- **Fields stay one line, and show their whole text at rest** (Q12). Turning them into growing
  fields would have changed what Return does. Instead the field draws its text in clear ink while
  nobody types, with the same words over it, wrapped. The field is never swapped for another view,
  which broke typing in `001`. Notes are the exception: they grow, and keep their line breaks. A
  one-line field turned those into spaces.
- **The Sell Plan's green has a word** (Q7). The total turned green when the plan covered the cost,
  and color was the only sign. The line under it now starts with "Covered". It states a fact and
  urges nothing, so it keeps `001`'s rule against nudging.
- **Condition's numbers are written out as a table.** The scale runs from 1 for Broken to 6 for New,
  the reverse of the order the grades are declared in. Taking the number from that order would
  have been shorter, and wrong as soon as someone reordered it. What is saved didn't change.
- **Drawings are chosen, never stored** (plan §14 D2). A piece without a photo gets a drawing from
  its category, innermost part first, then its name. It is chosen as the screen is drawn. It is
  not in the store, an export or what VoiceOver reads, so a better rule later needs no migration.
  The drawings are masks filled with one color, so one file serves both modes, and a category's own
  tint can come in stage 3. They aren't template images, because four of them cover the lines
  behind the lens, and a template turns the cover into a solid disc.
- **The PDF's Inter is set 2.5% tighter** (plan §9). Inter is 6.2% wider than the old typeface, and
  moved rows to other pages. The tracking is in the PDF alone, and puts a six-page example back
  line for line. The test compares with positions recorded in the old typefaces. They must never be
  recorded again from the new ones.
- **A price is read by Trove, not by the system** (plan §14 D15). The system's parser stops at the
  first thing it can't read and keeps the rest: "12 or 13" was 12, and "1.200,50" on an American
  phone was 1.20. A figure that can't be read whole now stops the Save, and what was typed stays in
  the field. Another currency's sign is refused, never converted. One reading to know about: a mark
  that groups thousands is ignored wherever it stands, so "$1,50" on an American phone is $150.
- **When the store refuses, the sheet stays open and says so.** Before, a refused sale or purchase
  closed its sheet, and a refused form showed nothing. Every form now says that nothing
  was changed, undoes the change and keeps what was typed.
- **What tests run when** (the person's instruction, 2026-12-24, so that a spec moves faster). A
  task runs only the test suites for what it touched. Once, at the end of the spec, everything runs,
  with one round of deliberate breaks to show that the guards can fail. That round covers only
  money, saved data, import and export, and syncing. `CLAUDE.md` has the rule ("What runs when").
- **What is untested.** How VoiceOver sounds; iOS 26; a value set from real Reverb prices, since
  Reverb changed an address the app uses (`specs/ROADMAP.md`); and a sale confirmed just after its
  item was deleted on another device (`specs/SYNC-CHECKS.md` 3.18). No test stops a list's rows from
  reading the view model, which draws a dragged row in the wrong place; `plan.md`'s "As built" says
  what to do instead.
