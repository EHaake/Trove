# `016` — text for `main` after the merge

Drafted at T008's close-out (2026-12-22). Apply to `main` once the branch has
merged: `specs/ROADMAP.md`, `DECISIONS.md` and `README.md` are prose and may be
committed straight to `main` (the constitution's documentation exception).
Nothing here is live until then.

**One blank to fill**: `<MERGE DATE>`. The counts are from the close-out's own full
run, on the code at `0a99173`.

---

## `specs/ROADMAP.md`

### 1. The status table — a new last row, after `021-import-expansion`

| `016-collection-value-history` | **Shipped** — merged to `main` <MERGE DATE> via [PR #35](https://github.com/EHaake/Trove/pull/35); every task through T008's close-out and the pre-merge sweep done; eight tasks (T001–T008) and one sub-lettered addition (T006a), **2,139 unit tests in 267 suites** and **44 UI tests** green at the close-out. Fifteen of sixteen criteria verified with per-criterion records in `spec.md`; **one honest partial named**: criterion 16 (history reaching a second device, and one starting entry when two devices update separately) stays unticked until `specs/SYNC-CHECKS.md` steps 3.15 to 3.17 are run. **Every value an item is given is now kept with its date**, however it was set: the form, the Reverb slider, an import, a purchase or a copy. Each item already in a collection starts with the value it had, dated its last edit. **Nothing on screen changes yet**; the charts come later. It records each item's own values and not the collection's total, since the total for any date can be worked out from them, and so can a chart per item or per category. Checked by updating in place on a simulator: no field moved. |

### 2. The `016` backlog entry, rewritten as shipped (replaces the whole entry)

- **`016-collection-value-history`** (**Shipped <MERGE DATE>** via
  [PR #35](https://github.com/EHaake/Trove/pull/35) — see
  `specs/016-collection-value-history/` for the full record) — how what you own
  has moved in value over time. Trove kept one current value per item, and each
  new one overwrote the last. **It went early because it can't be rebuilt**: a
  value overwritten before it shipped is gone. **What shipped**: every value an
  item is given, with the day it was set. Several changes in one day count once,
  clearing a value is recorded, and selling or returning an item changes nothing.
  Nothing on screen shows it yet. **What changed from the idea**: this entry
  first asked for regular snapshots of the collection's total. Each item's own
  values are recorded instead, because they give the total for any date and also
  the per-item and per-category charts the redesign draws. **For the specs that
  follow**: read the history through the item (`Item.valueEntries`), never the
  entries on their own (`DECISIONS.md`). Reading costs grow with the history, so
  measure a chart over a large one. **Left open**: criterion 16 waits on the
  two-device pass (`specs/SYNC-CHECKS.md` 3.15 to 3.17); the CloudKit schema has to
  be deployed to Production before the first TestFlight build (6.1); and a refused
  save can still stop the app in Mark as sold, Mark as bought and deleting a plan,
  as it could before, which is for a `fix/` branch.

### 3. One sentence in the `023-dashboard-charts` entry

"A chart of the collection's **value over time** needs `016`'s snapshots, not this
spec — and a collection this size is one more argument for starting `016` early."
becomes:

    A chart of the collection's **value over time** draws on the item values
    `016` records.

---

## `README.md`

### 4. The Status paragraph and the project tree

In **Status**: "Sixteen specs shipped" becomes "Seventeen specs shipped", the
"and" before `021-import-expansion` goes, and after that entry's closing
parenthesis, before the full stop:

    , and `016-collection-value-history` (merged <MERGE DATE> — every value an
    item is given is kept with its date, ready for the charts to come; nothing
    on screen changes yet)

In **Project structure**, after the `021-import-expansion/` line:

      016-collection-value-history/ Shipped — every value kept with its date, for the charts to come

---

## `DECISIONS.md` — a new section, after `021`'s

## Every value, with its date (`016`, complete 2026-12-22)

The product decisions are numbered 1–3 (plus the P-items, now decisions) in
`specs/016-collection-value-history/spec.md`. This records what reaches beyond
that spec.

- **Each item's values are recorded, not the collection's total.** The roadmap's
  idea was a regular snapshot of the total. Item values give that total for any
  date, and the per-item and per-category charts as well.
- **There is one writer** (plan Q4, Q5). `Item.setCurrentValue` is the only way a
  value changes, and it takes the history with it. The setter is private, so code
  that skips it doesn't compile. A new item starts its own history when it is
  created.
- **Read history through the item, never on its own.** `Item.valueEntries` gives
  the entries in order, without duplicates and repeats. A plain fetch of the
  entries would include those, and any left behind by an item deleted on another
  device.
- **An entry never changes after it is made** (plan Q3). A later value for the
  same day is a new entry, and the old one is deleted. If entries were rewritten,
  two devices could each delete the one the other had just updated.
- **The duplicate rule** (plan §3). Two devices can each record a day before
  seeing the other's entry. For one day, the entry set later stays; if they were
  set in the same second, the one with the greater `id`. One write seen in two
  time zones keeps the earlier day. The rule never looks at the order entries
  arrive in, so every device that has the same entries keeps the same one.
- **Repeats are left out on reading, not deleted.** With 400, 500 and 400
  recorded, a device that hasn't received the 500 yet sees two 400s in a row.
  Deleting the second would lose a real value for good.
- **What a day is** (plan R7): the calendar day where the device was, stored as
  text and never worked out again. Travel or a second time zone doesn't move an
  entry.
- **Three readings of the spec.** *R2*: when the last entry is newer than the item's
  last edit, Trove adds nothing, because the item's own change may still be
  arriving. The history comes back in step at the item's next edit. *R8*: "one
  starting entry" is what a reader gets, and usually what is stored. An item edited
  on the old build in between can have two stored. Both differ from the spec's
  words, and only with more than one device. *R3*: a value changed and changed
  back on one day leaves no entry for that day.
- **A refused save could stop the app; the form, the slider, an import and
  the item deletes now guard against it.** Recording a
  value changes a relationship, and SwiftData's `rollback()` aborts, or loses
  links, when an item's relationships weren't loaded before the change (seen on
  iOS 27.0). An existing import test crashed on it during the build. **The rule for
  later work**: code that changes anything else on an item before its value calls
  `Item.loadRelationships()` first, code that deletes an item calls
  `loadForDeletion()` first, and each brings a refused-save test.
- **A weakness that shipped, for a `fix/` branch.** Mark as sold, Mark as bought and
  deleting a plan can still stop the app when a save is refused. A refused delete
  on the item's page isn't undone, so a later save can carry it out. Both were
  there before `016`.
- **A limit accepted in the form** (plan §5). After a refused save, the photo tiles
  can show in the wrong order if a kept photo had moved. Saving again stores the
  right order, unless another photo is added or removed first. Fixing it needs the
  form to keep its own order.
- **What it costs at launch.** The catch-up looks at every item each time iCloud
  settles, on the main thread. On the simulator, 500 items with six entries each
  took about 0.11 s with nothing to do, and 0.15 s on the first run. It grows with
  the history, so it is worth measuring again if collections get much larger.
- **Before any TestFlight or App Store build, deploy the CloudKit schema to
  Production** (`specs/SYNC-CHECKS.md` 6.1). Builds run from Xcode add the new
  record type by themselves; those builds don't. Without it, history stops syncing
  and nothing says so.
- **What is untested, and waiting.** Two devices, and a real older copy changing a
  value (`specs/SYNC-CHECKS.md` 3.15 to 3.17); updating a store that has already
  been syncing, since the ones tried never had. `ValueEntry` sorts before `WishlistItem`, and in 2020 adding a
  type in that position was reported to duplicate synced rows on update (reported fixed
  in iOS 14). It waits
  for the one iCloud pass (3.16). Also untested: a real refused save in the form,
  the slider, an import or a copy; and iOS 26.
- **iCloud is tested once, at the end** (the person, 2026-12-22): "I think we should
  test iCloud compatibility once all features that use it are in place, instead of
  stopping at the end of each section with a manual test." So no stage of the redesign
  stops for a manual iCloud or two-device pass. Each adds its steps to
  `specs/SYNC-CHECKS.md`, leaves its sync criteria unticked, and keeps the automated
  CloudKit schema tests.
