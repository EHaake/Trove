# Trove — Your Gear, Valued

A personal gear inventory app for hobbyists who own valuable equipment
— cameras and lenses, guitars and amps, audiophile gear — and regularly
buy and sell within their hobby. Track what you own and what you paid
for it, track what you want to buy next, and use the gap between
current value and original cost to plan sales that fund future
purchases.

## Features

- **Owned gear tracking** — name, category, purchase price and date,
  whether you bought it new or used, current estimated value, condition,
  photos, and a **Keep** rating from 1 to 5 that doubles as a quiet signal
  for what might be worth selling. New or used is optional and never
  guessed: an item you haven't said it for just reads "Bought", and
  nothing is inferred from its condition. Condition is a six-grade scale,
  from 1 for Broken to 6 for New. Both are a row of numerals: tap one, and
  its meaning stands beside it in words.
- **A wishlist** with its own rating for how much you want a thing, in
  three words: Someday, Soon or Next. It isn't a number like Keep, since
  the two ratings mean different things. An
  entry can also say whether you're looking for the thing new or used —
  optional, like its owned twin — which decides which Reverb listings its
  market figure is read from and is already chosen for you when you mark
  it bought.
- **Marking something bought** — when you finally buy the thing you were
  saving for, swipe its row on the wishlist and tap Buy (or use the same
  action from the item's "…" menu or from its Sell Plan). One sheet asks
  what you paid, when, where, whether you bought it new or used and
  what condition it's in, and says in
  passing how the price compared to what you'd estimated. The wanted item
  becomes an item in your collection, keeping its name, category, photos
  and their credits, its Reverb match, its year and your notes — nothing
  to retype — and it leaves the wishlist. Nothing is thrown away: the
  sell plan you built around it survives as a record of what you sold
  toward it, on the Plans tab's Completed side. There's no undo, on purpose — every way in goes through a
  sheet you have to confirm, and an undo would have to delete the item
  the purchase created. A purchase made by mistake is corrected by
  deleting the item and adding the want back.
- **An Overview** — total current value, total spent, the gap between
  them, and a category breakdown, with un-valued items excluded from
  every figure rather than silently treated as worthless; and a Market
  line — the sum of the current medians over the matched items, always
  stated with its coverage ("12 of 34 items"), so a partial picture
  never reads as a whole one.
- **The Sell Plan** — an advisory, persisted shortlist of owned items
  with a low Keep rating, reachable from any wishlist item, for
  answering "is this a reasonable time to buy, and what would make sense
  to sell if I did" — deliberately not a goal to complete or a sales
  ledger. Within a Keep level it lists what Reverb's asking prices say
  is rising first and falling last, with the median beside each matched
  item and one dated sentence on a rising row saying by how much.
- **Sell plans, in a tab of their own** — a sell plan is something you
  make on purpose: tap **Create a sell plan** on a wanted item, and it stays
  a plan however the items you set aside change, even once every one of
  them has sold. It ends when you buy the thing. The **Plans** tab lists
  them in two halves. **Active** holds the plans you're working on, and
  **Completed** holds the ones that ended in a purchase, each showing the
  picture of the thing you bought, when there is one. Every row says what the plan is for,
  how many items you've set aside, how many have sold toward it, and a
  quiet "Covered" once the sales alone have reached what you expect to pay.
  It never shows a money target or a total left to raise, because the plan
  is advice, not a goal. Each half keeps its own sort. From a row you can
  open the plan, swipe to buy the thing, or swipe to delete the plan. A
  completed plan opens as a read-only record of what sold toward it and
  when it was bought. Deleting a plan deletes only the plan: nothing you
  own or sold is touched, and the record of what sold toward it stays. The
  Overview has an "active sell plans" line that takes you straight to
  the Plans tab. Plans you'd already made before this feature carry over
  on their own.
- **Marking something sold** — the Items tab has an Owned side and a
  Sold side: record what it sold for, when, where and any note, and the
  item moves across to the Sold side, which says in words whether each
  sale was a gain or a loss and by how much — and it can be returned to
  the collection, its sale details removed, after a confirmation, if it
  comes home. A sold item leaves your collection totals and every sell
  plan's candidates but keeps its photos and history; the Overview
  has a Sold line — how many, for how much, and how that compares to
  what you paid — and a sell plan keeps listing what was sold toward
  it, each row marked sold, even once every candidate has gone. Marking
  something sold is on the swipe as well as in the item's menu — Sell,
  between Edit and Copy, opening the same sheet — and the sold item's
  page leads with the sale, under its picture. The Sold side has the
  same search, category chips and sort the Owned side does, with sorts
  that fit things already sold: date sold, price, what you paid, gain or
  loss, or name. Each side keeps its own search, chip and sort while you
  look at the other one.
- **Low-friction item management** — swipe to delete, edit, or copy on
  both lists (and to sell, on an owned item's row); press-and-hold drag
  reordering under a "Custom" sort, with an accessible Move up/Move down
  path for VoiceOver; and value
  and cost sorts in both directions, with ties resolving by your own
  manual order, and a Market sort on both lists.
- **Export** — the exact view you're looking at, as a data-grade CSV
  with a canonical, re-importable schema, or as a print-first PDF
  collection document — cover summary, then one photo-and-fields entry
  per item — delivered through the share sheet. On the Items tab each
  format asks which rows first: owned, sold, or both. Owned is the file
  you already had. "Owned and sold" as a CSV is the whole record — the
  owned rows as you filtered and sorted them, then the sold ones, most
  recent sale first, each with what it sold for, when and where — and as
  a PDF it is two documents in one share sheet. Sold on its own is its
  own document: a "Sold Items" PDF whose cover totals what those items
  sold for, what was paid and the realised gain or loss, each entry
  carrying the sale under the name, or a CSV of just those rows. Every
  choice follows what you have narrowed on screen, and a choice with
  nothing in it is greyed out — so a collection you have sold entirely
  still exports, in either format. The CSV carries an item's
  Reverb match, the year it was made and whether it was bought new or
  used — and the wishlist's CSV whether you're looking for new or used —
  so a round trip restores them, and a file saved before those columns
  existed still imports. The columns an import needs are starred, and the
  last one, **Trove ID**, holds each row's own code, so an edited export
  can be imported again to update what it came from;
  it never carries the fetched figures, which belong to the device that
  fetched them.
- **Import** — bring in the spreadsheet you already keep, on both
  lists. Columns are found by name in any order, and only a few are
  required; prices can read `$3,179.95`, dates `5/1/2025`, and an `N/A`
  counts as empty, while a totals row is left out. Then edit in bulk:
  export, change the sheet, and import it again. A row with a Trove ID
  updates its item, a row without one is added, an empty cell changes
  nothing, and nothing is ever deleted. Before anything is written, a
  full screen shows every item that will be updated with its old and new
  values, every item that will be added, and every row that will be
  skipped and why. Updates can't be undone, and the screen says so. A
  blank template is in Settings, and sample files live in
  [`docs/samples/`](docs/samples/README.md).
- **Market values** — a Reverb asking-price indicator beside your own
  value, never in place of it. You pick the match yourself from a
  candidate list; the pick fetches the current asking prices at once
  and offers them on a slider between the typical low and high asking
  price, resting on the median, so you set your own value with a drag
  and a tap — or step back and keep what you had. The detail then
  shows the median asking price of the current listings in your item's
  condition (for something on the wishlist, all used listings — or new
  stock only, once you've said you're looking for it new),
  narrowed to the year it was made when you've given one, with the
  spread, how many listings it came from, and how long ago it was
  taken; a refresh is one tap, at most once an hour. The figures and
  their history stay on the device that fetched them and never sync,
  and a first search asks you first — see [`PRIVACY.md`](PRIVACY.md).
- **Stock photos** — an item with no photo of its own can borrow one
  from Wikimedia Commons: tap Find a photo…, pick from the candidates,
  and the item gets a representative image, badged as a stock photo and
  carrying its credit — the photographer, the licence and a link back —
  in the app and in a PDF export. Searching happens only when you ask,
  after the same kind of one-time notice the market search uses, and a
  fetched photo syncs like your own.
- **Settings** — one sheet, reached from the "…" on every tab: export *everything* as a CSV pair or a PDF pair (one
  share sheet, two files), the blank import templates, a live iCloud
  status row that says what the app actually knows, Refresh market
  values (one walk over every matched item that is due, with its
  progress shown), Delete All for either list and for every sell plan
  (all-or-nothing, the count in the title, with "Export first if you
  want a copy" right there; deleting all sell plans leaves every item,
  wanted item and sale where it was), and About — the Reverb attribution, the contact address and
  the privacy policy.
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
- **System menus, Trove's own drawing** — every menu is iOS's own: the sort, every
  tab's "…" and the Overview's category order. The rest is drawn by Trove: serif
  titles and figures, rows on short rules with a small number in the margin, the
  rating numerals, and a tab bar of four words. The add button is a brass glass
  disc.
- **iCloud sync** across your own devices via CloudKit, with real
  handling for the window between signing in and your existing
  collection actually finishing its first download.

## Status

Eighteen specs shipped: `001-core-inventory` (v1 — item tracking, the
dashboard, the wishlist, the Sell Plan, CloudKit sync),
`010-item-management-enhancements` (merged 2026-08-30 — swipe actions,
drag-to-reorder, duplication, expanded sorting, and a design-depth
refresh across the app), `011-data-export` (merged 2026-08-31 —
view-scoped CSV and PDF export from both list screens, whose CSV
schema is the canonical contract), `012-data-import` (merged
2026-09-01 — the read half of that contract: template-based CSV
import on both lists that reads the whole file and asks before writing,
skip-and-report, and tested sample files), and `013-settings-menu` (merged 2026-09-02
— the Settings sheet with export-everything, the templates, iCloud
status, Delete All and About, reached from every root's "…"; and, by
its Amendment A, the dashboard's "…" and every in-page menu on one
bespoke dropdown surface, since retired by `018` for the system's own
menus), `002-live-market-value` (merged
2026-09-05 — a Reverb asking-price indicator beside your own value:
pick the match, set your value from the asking prices on a slider, and
see the median on the detail, the rows, a sort and the dashboard, with
the figures kept on the device that fetched them; `PRIVACY.md` and the
one-time notice came with it), `003-trend-aware-sell-plan` (merged
2026-09-07 — the Sell Plan ranks rising items first and falling last
within a desire level, with the median on each matched row and one
dated sentence saying why), `004-themes` (merged 2026-09-09 — light
mode of the brass/moss/rust identity, with a System/Light/Dark choice
in Settings, since repainted by `025`), `005-stock-photos` (merged 2026-09-13 — an item with
no photo of its own can borrow a credited one from Wikimedia Commons,
in the app and in the PDF export), `006-mark-as-sold` (merged
2026-09-15 — mark an item sold from its page or from a sell plan and
it moves to a Sold side of the Items tab with what it sold for, when
and where; a Sold card on the dashboard, a Sold figure on each sell
plan, four new CSV columns, and a sale that can be undone), and
`014-sold-side-parity` (merged 2026-09-19 — Mark as sold on the Items list's
swipe, the Sold side gaining the search, category chips and sort the
Owned side has with sorts that fit things already sold, each side
keeping its own, the sale shown under a sold item's name, and exports
that ask first whether you mean owned, sold or both), and
`015-mark-as-bought` (merged 2026-09-21 — mark a wanted item bought from
its swipe, its menu or its Sell Plan, and it becomes an item in your
collection carrying its photos, credits and Reverb match, while the sell
plan built around it survives as a record), and `009-sell-plan-list`
(merged 2026-09-24 — sell plans as things you create, the Plans tab and
its Dashboard card, completed plans showing the item they became, and
Delete all sell plans in Settings), `018-system-design-language`
(merged 2026-10-01 — every menu in the app is the system's own, the
header's Sort By, side toggle and "…" and the add button wear Liquid
Glass like the tab bar, and the Owned/Sold and Active/Completed switches
became one glass toggle, brass on the primary side; `025` has since replaced the glass
and the toggle with plain words and tabs),
`020-purchase-provenance` (merged 2026-10-07 — whether you bought each
thing new or used, whether you're looking for a wanted one new or used,
with its market figure read from the matching listings, and Very Good as
a sixth condition grade), `021-import-expansion`
(merged 2026-12-22 — your own spreadsheet imports as it is, an edited
export updates the items it came from, and a full screen shows every
change before it is written), `016-collection-value-history`
(merged 2026-12-22 — every value an item is given is kept with its date,
ready for the charts to come; nothing on screen changes yet), and `025-new-look` (merged 2026-12-25 — a new look in light and dark, with
Source Serif and Inter, drawings for gear without a photo, ratings as numerals,
and text that follows the iPhone's size setting).
See
[`specs/ROADMAP.md`](specs/ROADMAP.md) for what's shipped, what's in
progress, and what's next.

## Built with

- **Platform**: iOS 26.0+, SwiftUI only
- **Language**: Swift 6
- **Persistence & sync**: SwiftData, CloudKit
- **Architecture**: MVVM, `@Observable` view models
- **Testing**: Swift Testing for unit tests, XCTest for UI automation
- **Dependencies**: none — Apple frameworks only, by policy (see
  `CLAUDE.md`)
- **Type**: [Source Serif 4](https://github.com/adobe-fonts/source-serif) by Adobe
  and [Inter](https://github.com/rsms/inter) by The Inter Project Authors, both
  unmodified and under the SIL Open Font License 1.1. The licenses are in
  `Trove/Fonts/` and ship inside the app. "Source" is a trademark of Adobe.

## Building it

1. Open `Trove.xcodeproj` in Xcode.
2. Select the `Trove` scheme and an iOS 26.0+ simulator or device.
3. Build and run.

CloudKit sync requires an active Apple Developer Program membership and
the iCloud capability configured for your own team — without it, the
app falls back to local-only storage automatically rather than failing.
No other setup, no package manager, nothing to install.

## How this was built

Trove was built end-to-end using Claude, Claude Code, and Claude
Design, through a spec-driven development (SDD) process: a written
constitution and a spec for each feature developed in conversation,
with the technical plan and task list drafted by Claude Code against
the real codebase (an authorship split amended into the constitution
on 2026-08-30, once there was a codebase to plan against — early specs
were planned entirely in conversation, before any code existed), all
human-approved before implementation and treated as ground truth. Every commit's authorship
reflects this honestly (`Co-Authored-By: Claude`).

The methodology itself — not this project's specific content — was
generalized into a portable Claude Skill and a project template, usable
on any future project:

- [`SDD-Skill`](https://github.com/EHaake/SDD-Skill) — the process
  knowledge: document templates, the collaboration workflow governing
  when Claude Code proceeds autonomously versus loops in a person, and
  a reviewer subagent.
- [`SDD-Template`](https://github.com/EHaake/SDD-Template) — the
  starting scaffold for a new project built this way.

## Project structure

```
Trove/                 App source
  App/                 App entry point, ModelContainer setup
  Export/               CSV/PDF export — canonical schema, renderers
  Import/               CSV import — parser, field policy, service
  Market/               Reverb client, the local (unsynced) market store, figures and trend
  Models/               SwiftData models
  Photos/                Wikimedia Commons client, licence filter, the notice store
  ViewModels/            One per screen
  Views/                 Dashboard/, Items/, Wishlist/, Plans/, Settings/, Market/, Photos/, Shared/
  Extensions/            Small, flagged UIKit-bridge exceptions live here
Trove/Fonts/            Bundled type (Source Serif 4, Inter) and their licenses
TroveTests/             Swift Testing, one file per view model
TroveUITests/           XCTest smoke tests
specs/
  001-core-inventory/    Shipped v1 — spec, plan, tasks
  010-item-management-enhancements/  Shipped — item management + design refresh
  011-data-export/       Shipped — CSV + PDF export, canonical schema
  012-data-import/       Shipped — CSV import against that schema
  013-settings-menu/     Shipped — Settings, and the in-page menus (bespoke until 018)
  002-live-market-value/ Shipped — Reverb asking prices beside your value
  003-trend-aware-sell-plan/ Shipped — the trend-aware Sell Plan
  004-themes/            Shipped — light mode and the appearance choice
  005-stock-photos/      Shipped — credited stock photos from Wikimedia Commons
  006-mark-as-sold/      Shipped — the sale, the Sold side, the Sold card
  014-sold-side-parity/  Shipped — Sell on the swipe, and the Sold side's search, chips and sort
  015-mark-as-bought/    Shipped — the purchase: a wanted item becomes an owned one
  009-sell-plan-list/    Sell plans you create, the Plans tab and its Dashboard card
  018-system-design-language/ Shipped — the system's menus; its glass header controls, until 025
  020-purchase-provenance/ Shipped — bought new or used, looking for new or used, Very Good
  021-import-expansion/  Shipped — lenient CSV import, updates by re-import, the review screen
  016-collection-value-history/ Shipped — every value kept with its date, for the charts to come
  025-new-look/          Shipped — the new look, and the iPhone's text size, on every screen
  SYNC-CHECKS.md         Every untested sync check, from all specs, for one pass
  ROADMAP.md             Backlog of future specs
design/
  brief.md               Visual/interaction direction
  tokens.md               Colors, type, spacing as implemented
  screens/                Design references
  elements/               Design-pass artboards per spec (002's market surfaces, 005's photo surfaces, 006's sale surfaces, 025's prototype and drawings)
docs/
  csv-reference.md       The CSV columns, formats, and Excel caveats
  samples/                Tested sample CSVs for every import state
scripts/                 verify.sh, and the fixture recorders (Reverb, Wikimedia) — run by hand, never by the build
PRIVACY.md               The privacy policy — what leaves the device, what is stored
CLAUDE.md                Project constitution — read this first
DECISIONS.md             Business/product/process context
```

## Documentation

Start with [`CLAUDE.md`](CLAUDE.md) — the standing constitution for how
this codebase is built, read automatically by Claude Code every
session. [`DECISIONS.md`](DECISIONS.md) has the business and process
context that doesn't fit anywhere more structured. Each spec's own
`spec.md`/`plan.md`/`tasks.md` in `specs/<NNN>-<slug>/` is the detailed
record of what a feature does and why it's built the way it is.
[`docs/csv-reference.md`](docs/csv-reference.md) documents the CSV
layout the export writes and the import reads — columns, formats,
defaults, and the spreadsheet-app caveats.
[`PRIVACY.md`](PRIVACY.md) is the app's privacy policy — what Trove
stores and where, and the two things that leave your device when you
ask it to look something up on Reverb.
