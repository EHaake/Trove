# Trove — Design Brief

For Claude Design. This is the visual/interaction direction to generate
screens against — the functional requirements live in
`specs/001-core-inventory/spec.md` if more detail is needed on what a
screen has to show or do.

## What this is

Trove is a personal gear inventory app for hobbyists (photography,
guitars/amps, audiophile equipment) who track what they own, what they
paid, what it's worth now, and what they want to buy next — with an eye
toward selling underused gear to fund the next purchase. The app should
look like something made for their collection: a well-set catalog of
things worth owning, not a generic "clean SaaS dashboard."

**The look is Index** (`025`, the person's choice, 2026-12-04 and
2026-12-05): no cards, short thin rules, small numbers in the left
margin, a serif for titles and money. The prototype is
`design/elements/025-new-look/`, and `tokens.md` holds the values. The
first version of this brief ruled out a cream ground, a serif and thin
rules as defaults that weren't about the subject. The person has since
chosen them for this app, so that ban no longer stands.

**Flat, and not skeuomorphic.** Content sits on the page, separated by
space and rules. Only sheets and floating messages are raised. No row,
figure, field or photo gets a card, a bevel or a shadow. Nothing imitates
a physical material or instrument: no metallic gradients, no wood or
leather grain, no fake screws or stitching.

**One exception, from `018`: the system's Liquid Glass**, on the
system's own controls and on the four controls of Trove's that wear it —
Sort By, the "…", the side toggle on a list screen's top row, and the
add button floating over the rows — never on content. It is the
platform's functional layer rather than a material Trove renders, and it
goes only where Apple puts it; *System controls, Trove content* below is
the rule.

## Palette

Two modes of equal standing. **Light is Brass**: warm ivory, near-black
ink and a deep brass accent, with no dark blocks anywhere, including in
bars, buttons and chips. **Dark is Dusk**: warm charcoal rather than
black, with a brighter brass. Trove follows the iPhone unless the person
picks one.

Every color is a semantic token, never a literal in a view. The main
ones are here; `tokens.md` has the full table and the contrast rules.

| Token | Light | Dark | Use |
|---|---|---|---|
| `page` | `#FAF7F1` | `#25221D` | the screen |
| `raise` | `#FFFDF9` | `#302C26` | sheets, floating messages |
| `rule` | `#DDD3C1` | `#48423A` | rules, thin outlines |
| `ink` | `#211D17` | `#F2ECE1` | names, figures |
| `muted` | `#6A6153` | `#B8AE9D` | supporting text |
| `brass` | `#86581A` | `#DBA850` | the main action, links, the chosen underline |
| `tint` | `#F0DFBB` | `#4D3F27` | a chosen chip |
| `green` | `#2E6B3F` | `#76C892` | a gain, and a Sell Plan that covers its cost |
| `red` | `#A3412A` | `#EE8D73` | a loss, a deletion, a rejected field, or something that failed |

- **Money is `ink`, not brass.** Brass marks what can be done and what is
  chosen.
- **Color never carries a meaning alone.** Green and red always come with
  a sign or a word.
- **Text has a contrast of at least 4.5 to 1** with what is behind it, in
  both modes. Disabled controls are the one exception.

## Typography

- **Source Serif 4** — titles, money, large figures and the rating
  numerals. In italic, the small supporting lines and the margin numbers.
- **Inter** — everything else Trove draws: names, body text, fields,
  buttons, chips, dates, serial numbers and the small-caps labels.

They replaced Archivo and IBM Plex in `025`.

Menus, alerts, navigation titles and tab labels keep the system's font.
All text follows the iPhone's text-size setting. The largest figures grow
less than body text, because they start large.

## Ratings: numerals and words

**Keep** is a row of numerals, 1 to 5. The chosen one is underlined in
brass, and its meaning stands beside it in words: Ready to sell, Leaning
sell, On the fence, Keeping, Never selling. A tap on a numeral sets it,
and the words change with the tap.

**Condition** is the same control with six grades: 1 Broken, 2 Fair,
3 Good, 4 Very Good, 5 Excellent, 6 New.

**In a list row or a Sell Plan** the keep rating is a short piece of
text, "Keep 4". A row carries no control for it.

**The wishlist** uses words alone: Someday, Soon or Next, as three chips
where it is set and as the word in a row. It isn't a row of numerals,
because wanting something and keeping something are different questions
and the two should not look alike.

`025` replaced the desire dial and the wishlist's desire gauge with these.
Saved ratings didn't change.

## Screens to design

Mapped to the flows in spec.md — see that file for the exact fields each
screen needs, this is the visual/layout brief for each:

1. **Dashboard** — total current value, total spent, the delta between
   them, a count of items not yet valued, and a category breakdown. This
   is the "open the app and see how you're doing" screen — it should feel
   like the most considered screen in the app, since it's the one seen
   most often.
2. **Item list** — browsable, filterable by category, sortable. Should
   not feel like a spreadsheet row — this is a collection someone's proud
   of. Each row says its keep rating in text, "Keep 4".
3. **Item detail** — full view of a single item: photos, all fields,
   the keep numerals (editable), edit/delete actions.
4. **Add/edit item form** — the required fields (name, category, price,
   date) prominent and fast; everything else behind a "more details"
   disclosure. This is a frequently-used screen and needs to feel quick,
   not like filling out a form.
5. **Wishlist list** — wanted items with estimated cost, filterable by
   category (same treatment as the item list's filter). No per-row Sell
   Plan shortcut — an earlier version had one, but a control repeated
   identically on every row read as noise and overemphasized a feature
   meant to stay quietly available rather than prominent. Reachable only
   from the wishlist item's own detail screen.
6. **Wishlist detail** — a plain, quiet view of the wishlist item itself:
   name, category, estimated cost, notes. Reserve visual space for
   pricing/trend info that doesn't exist yet (a future feature) rather
   than designing as if this is the finished screen. One clear action
   ("Find items to sell") leads to the Sell Plan below — this should
   read as a single deliberate button, not a dominant module on the
   page.
7. **Sell Plan** — reached only via the button on Wishlist detail or the
   wishlist list's shortcut, not shown by default. This is the core
   feature screen in its v1 form: a ranked, *selectable* list of owned
   items (low desire-to-keep first) — items are checked in or out of the
   plan, not just displayed. Starts with nothing selected; the plan
   persists once the user starts choosing, so returning to this screen
   later shows the same selection, not a fresh computation.

   **This is advisory, not a goal to complete.** Show the selected
   items' combined value next to the wishlist item's cost as two
   figures the user can compare. When the selection and what has already
   sold cover the cost, the total turns `green` and its caption says so,
   "Covered · 3 of 5 items". That states a fact; no copy nudges the user
   toward covering the gap. Specifically avoid anything like "keep
   going," "check another item," "you need $X more," or a celebratory
   treatment for crossing into surplus — that framing implies the user
   is supposed to fully fund the purchase from a sale, which isn't the
   point. The point is showing good sell candidates for a purchase that
   might make sense right now, nothing more prescriptive than that.

   **One future-proofing note**: v1 ranks candidates by desire-to-keep
   only, but a later version will likely add a per-item trend signal
   (roughly: "this item's resale value is currently trending up," shown
   as a small indicator on the row — an arrow or similar, not a chart).
   Nothing needs to be built now, but leave each candidate row with a
   little room — don't design it so tightly that adding one small
   indicator later means redoing the row layout.
8. **Add/edit wishlist item form** — simpler than the item form: name,
   category, estimated cost, notes.
9. **Empty states** — items list, wishlist, and dashboard with no data
   yet. Should point at the add action, not just say "nothing here."

## Market figures (`002`)

The Market section on both detail screens shows a Reverb **asking
price** — the median of current listings — beside the person's own
value, never in place of it. Two rules hold everywhere the figure
appears: it is an asking price and never a value, a worth or a price
(the vocabulary scan enforces the words); and the person's own figure
comes first — the median is set smaller than Worth now and Paid, in a
section like Details and Notes. "View on
Reverb" is the app's first external link, drawn with an outward glyph
and kept visually apart from the buttons that act in place. A solid
button means "writes your data" and appears once, on the adopt action;
an outlined one fetches; text buttons manage the match, `red` for the
destructive one. The dashboard's market line is a small supporting line
with only the amount lifted, so it cannot be mistaken for the total, and
it never separates from its coverage.

## System controls, Trove content

**System controls, Trove content** (`018`). Every menu in the app is the
system's menu, and every control that opens one is the system's control;
what those controls say and what the pages hold stay Trove's. Sort By,
the lists', Plans' and the Dashboard's "…", the Dashboard's category
order, the detail screens' "…" and the tab bar wear the same system
glass, and every menu is the same system menu, so a "…" in a header, a "…" in a bar and the tab bar wear
and open one language. Two designs for a selection window is the
inconsistency this rule exists to stop (`018` Decision 12), and no later
spec brings a second one back.

Glass goes where Apple puts it: on the functional layer that floats over
content, never on content itself, used sparingly, and never glass on
glass. So four of Trove's own controls wear it, all on a list screen's
top row or floating over its rows: **Sort By**, a glass capsule sized to
its text; the **"…"**, a glass circle, as the one in an item's detail
is; the **side toggle** between them (Owned / Sold, Active / Completed),
a glass capsule showing the current side that shows the other when
tapped; and the **add button**, prominent glass tinted `brass`, its plus
in `onBrass`. The three on the top row read in `ink`, the one-color label
the guidelines ask for on glass, except the toggle's primary side, Owned
or Active, which reads `brass` so it is plain which side is primary. The
add button's brass fill says it is the screen's one prominent action.
Their words keep Trove's voice and type, Inter: the system's segmented
control, which takes no font or color from the app, was tried for the
toggle and retired for exactly that (`018` Decision 19).

**One exception, from `025`: the appearance choice in Settings.**
Automatic, Light and Dark are three of Trove's own chips rather than the
system's switch, because the switch's selected part can't be tinted and
the chosen option has to be the pale brass every other choice uses.

What sits in the body keeps Trove's drawing: the search field, the
Dashboard's "By value" order label, the rows and their rules. The bars
are the system's, as they always were — the tab bar, the navigation bar's
back chevron and the detail screens' "…", a sheet's Done. They take
`brass` from the app's tint and keep the system's font. `MenuPolicyTests`
holds the line, now pointed the other way: no bespoke menu surface inside
a page.

**This rule superseded `013` Amendment A.** From `013` to `018` the rule
was the reverse, and read, in its words: "**Bespoke inside the page, system
in the bars.** Every menu drawn inside a page's content — Sort By, the
lists' and the Dashboard's '…', the Dashboard's category-order control —
is Trove's own dropdown surface, never a system menu: iOS 26's glass is
a rendered material the skeuomorphism rule above keeps out of the page,
and two badges side by side must open one visual language." `018`
reversed it at the person's instruction — full iOS standard, Liquid
Glass wherever it belongs — and the bespoke dropdown (`013`, retired in
`018`) went with it.

## Voice

Plain, direct, no filler. Name things by what the person controls, not
how the system works — "Add item," not "Create record." Buttons and their
resulting confirmations share vocabulary (a "Save" button doesn't produce
a "Changes recorded" toast). Empty states are an invitation to act, not
an apology.

## Open for Design to refine

- Icon language — hasn't been specified. It should feel at home beside the
  serif and the thin rules, flat and drawn in one weight. SF Symbols are
  fine where they're the right, unobtrusive choice; a custom mark is worth
  it where they aren't.
