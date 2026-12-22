# 016 — Value History — Technical Plan

**Status**: Draft — pending sign-off

Drafted 2026-12-22 by the `sdd-planner` (implementation tier, no override, the
trial continuing) against the approved `spec.md` and `main` at `ce6b7af`. The
planning choices (Q1–Q8) and the readings (R1–R7) become decisions on plan
approval. No product question is open.

## Context

One new synced record, **`ValueEntry`**: a value, the day it counts from, and
the item it belongs to. An item's value gets **one writer**, which records the
entry in the same change. A **catch-up** adds what the writer could not have
recorded: the starting entry of an item that predates `016` (P1, P6), and a
value an older copy of Trove changed (P5). It runs when this device's copy is
known current, beside `009`'s carry-over, and also just before any edit.

Footprint: three new production files, one new synced model, `Item`, the five
places that set a value, one line in `TroveApp`. No view changes, no export
change, no network call, no `.pbxproj` edit (all three targets are
`PBXFileSystemSynchronizedRootGroup`s with no exceptions, so new files are
picked up), no dependency, no constitution amendment.

## Readings for sign-off (not open questions — the plan builds to each)

- **R1 — An entry never lands before the entry already at the end.** A history
  whose last entry isn't the current value would be wrong on every chart and
  re-added on every launch. So a new entry's day is never earlier than the last
  entry's. This bites in three rare cases: a wish marked bought with a **future**
  purchase date (the sheet allows one, `015` Q9), then edited before that date;
  travel west across midnight; a clock that was wrong and ahead. In each, the
  edit replaces the value of the later-dated entry until that day passes.
- **R2 — P5's date when the last edit is older than the history.** Two offline
  devices can leave an item holding a value whose last edit predates the last
  entry. P5's date would put the entry before the end, so it is dated **the day
  Trove noticed**. Nothing already recorded on an earlier day is lost.
- **R3 — A value changed and changed back on one day leaves no entry for that
  day.** P1 says a corrected typo "leaves no mark", and an entry repeating the
  value before it would be one: it bends a straight-line chart. Clearing and
  re-entering the same value on one day is the same case.
- **R4 — The starting date is `updatedAt`, literally** (Decision 1). It also
  moves for a Reverb match, a photo, the desire dial, a sale and a notes edit.
  It does not move for a reorder, a Reverb refresh or a Sell Plan change.
- **R5 — A sold item is ordinary after its starting entry.** P6 dates only the
  starting entry. The app offers no edit form for a sold item, but a spreadsheet
  can change its value; that is recorded on the day of the import.
  A **new** item imported as already sold starts on the day it is added, as the
  spec says of every import.
- **R6 — A refused save in the item form now rolls back.** Today the form leaves
  the unsaved edit in the context, where a later save would keep it, and a retry
  on a new item would store it twice. Criterion 14 requires the change. The
  form's own fields keep what was typed, so nothing on screen differs.
- **R7 — A "day" is the calendar day where the device was when it recorded.** It
  is stored as text (`2026-12-22`) and never worked out again, so travel and a
  second device in another zone never move an entry.

## Proposed at planning — approved on plan approval unless overturned

- **Q1. A related record, not a list on `Item`.** An array column would sync as
  one value, so two devices' entries would overwrite each other.
- **Q2. Entries relate to the `Item` object, never to `id`**, since two items can
  share an `id` (`021` plan §1). `.cascade` deletes them with their own item.
- **Q3. `isInferred` marks an entry Trove worked out** rather than one recorded as
  the person set the value. Without it, removing duplicates could remove the
  person's own entries (§3). It is the one field beyond what the spec names.
- **Q4. The setter is private to `Item.swift`.** `private(set)` on
  `currentValueCents` and on the relationship makes bypassing the recorder a
  compile error, in place of a source scan.
- **Q5. `Item.init` starts the history itself.** Every item created with a value
  has its first entry, whoever creates it.
- **Q6. No marker on `Item` for "history started".** `009` used one. Here it
  would rewrite every item on every device at upgrade, and a rule for duplicates
  is needed with or without it. The simpler shape; criterion 9 holds by
  construction. Its cost: on a new device, items arriving before their history
  get a temporary entry, removed when the real ones land (§3).
- **Q7. The day reuses `ExportSchema.day(from:timeZone:)`** (Gregorian,
  `yyyy-MM-dd`, sorts as text). No new date type.
- **Q8. The upgrade test opens a store the shipped code wrote**, recorded before
  the schema changes and committed. A frozen copy of the old models would test
  our memory of them, and would need all three models copied.

---

## Layout and files

New: `Trove/Models/ValueEntry.swift` (the model), `Trove/Models/ValueHistory.swift`
(the duplicate rule and the launch catch-up), `Trove/App/SettledWork.swift`.

Changed: `Item.swift`, `TroveSchema.swift`, `TroveApp.swift`,
`ItemFormViewModel.swift`, `ItemDetailViewModel.swift` (`adopt`),
`ImportStore.swift` (items side), `WishlistPurchaseStore.swift`.
`ItemListViewModel.duplicate`, `UITestSeed`, `ItemSaleStore` and every delete
path need **no edit** and are covered by tests.

New tests: `ValueHistoryTests` (rules), `ValueRecordingTests` (every write path),
`ValueHistoryUpgradeTests`, `SettledWorkTests`; fixtures under
`TroveTests/Fixtures/Stores/`. Extended: `CloudKitSchemaTests` (comment),
`ItemFormViewModelTests`, `TestSupport`. Tests that assign `currentValueCents`
to an `Item` are re-spelled to the writer; the compiler finds them.

## 1. The record (foundational)

```swift
/// 016: one value an item was given, and the day it counts from.
@Model
final class ValueEntry {
    var id: UUID = UUID()
    /// nil: the item had no value from this day (P2).
    private(set) var valueCents: Int?
    /// "2026-12-22", the calendar day on the device that recorded it (R7).
    private(set) var day: String = ""
    /// The instant `day` was taken from. Orders two entries for one day.
    private(set) var setAt: Date = Date.now
    /// Worked out by Trove, not recorded as the person set the value (Q3).
    private(set) var isInferred: Bool = false
    var item: Item?                                   // inverse of Item.valueHistory

    init(valueCents: Int?, day: String, setAt: Date, isInferred: Bool)
    /// The same-day rule's write: this day's entry takes a later value.
    func replace(valueCents: Int?, setAt: Date, isInferred: Bool)
}
```

`Item` gains the owning side, and `ValueEntry.self` joins `TroveSchema.models`:

```swift
@Relationship(deleteRule: .cascade, inverse: \ValueEntry.item)
private(set) var valueHistory: [ValueEntry]? = []
```

Everything is optional or defaulted, nothing is unique, and the relationship is
optional with an inverse, so it is additive to stores in the field.
`CloudKitSchemaTests` reads `TroveSchema.models` and covers it (G1).

**To verify in T002**: that `@Model` accepts `private(set)` on a stored property
and a relationship. If it doesn't, the fallback is a count of the writers in the
shape of `PurchaseUndoTests` — an absence across all files, which a scan may pin
— and the Done note says so.

## 2. The one writer

All in `Item.swift`, since the setters are private to it.

```swift
private(set) var currentValueCents: Int?

/// Oldest first, by (day, setAt, id). What stages 3, 5 and 7 read.
var valueEntries: [ValueEntry]

/// The only way a value changes. Nothing when it isn't different.
/// Call before stamping `updatedAt`: the catch-up reads the previous edit's date.
func setCurrentValue(_ cents: Int?, at now: Date, timeZone: TimeZone = .current) {
    guard cents != currentValueCents else { return }
    catchUpValueHistory(at: now, timeZone: timeZone)      // the old value first
    currentValueCents = cents
    record(cents, on: day(now), setAt: now, isInferred: false)
}
```

`record(_:on:setAt:isInferred:)`, private, in this order:

1. The day is the later of the one asked for and the last entry's (R1).
2. *The value before* is the last entry on an earlier day, or none. No entry and
   "no value" are equal here, so clearing an item never recorded, or an item
   valued and cleared on one day, records nothing.
3. If the new value equals the value before, that day's entry is deleted if
   there is one, and nothing is added (R3).
4. Otherwise that day's entry is replaced (P1), or a new one is appended.

Deleting removes the entry from the array and from `entry.modelContext`.

`Item.init` gains `valueSetAt: Date? = nil` after `bought`. With a value, it
creates one entry dated `valueSetAt ?? now`, not inferred. The callers:

| Path | Change |
|---|---|
| Item form | `setCurrentValue(…, at: now())` where `:128` assigns, ahead of `updatedAt` at `:141` |
| Reverb slider | `adopt`: the same at `:387`, ahead of `:388` |
| Import, update | `write(_:to:in:)` takes `now`; `:221` becomes the writer inside its `if let`; `apply` stamps `updatedAt` after it, as now |
| Import, new row | `apply` passes `valueSetAt: now` |
| Mark as bought | `valueSetAt: purchase.date` (P3) |
| Copy, UI-test seeds | none: `Item.init` starts a fresh history (P4) |

**The form.** `ItemFormViewModel` gains `now: @escaping () -> Date = Date.init`
(`ItemDetailViewModel`'s shape), used for the value and `updatedAt`, and
`saveContext: (ModelContext) throws -> Void = { try $0.save() }`. The second is a
seam for one test: a refused save can't be forced on the test store, and this is
the one path whose failure handling changes (R6). The `catch` calls `rollback()`.
**To verify in T004**: that a retry after the rollback stores one item, with a
photo added in the form. If the photo doesn't survive the rollback, the routine
fix is to rebuild new photos from their values.

The other write paths already save value and entry in one context and roll back
on failure: `adopt`, `duplicate`, `confirmImport` and the four purchase hosts,
each pinned by an existing scan. What is new to prove is that `rollback()`
restores the pair (G7). There is no undo of a purchase in the app
(`PurchaseUndoTests`), and no other path deletes and reinserts an item.

**Deleting.** The two single deletes and Delete All Items all delete object by
object (`SettingsViewModel` avoids `delete(model:)`), so the cascade applies, and
takes only the history of the row deleted when two items share an `id`.

## 3. Catching up, and two devices

```swift
/// Removes duplicates, then adds the current value if the history doesn't end with it.
func catchUpValueHistory(at now: Date, timeZone: TimeZone = .current)
```

| The history… | Adds an inferred entry dated |
|---|---|
| is empty, and the item has a value | the earlier of `updatedAt` and `soldDate` (Decision 1, P6) |
| ends with another value, last edit on or after the last entry's day | `updatedAt` (P5) |
| ends with another value, last edit on an earlier day | the later of today and the last entry's day (R2) |
| ends with the current value, or both are "no value" | nothing |

It writes the history and nothing else, so criterion 9 holds by construction.
After any row the history ends with the current value, so a second run adds
nothing (criteria 8 and 13).

**Duplicates.** `ValueHistory.superseded(in: [ValueEntry]) -> [ValueEntry]`, pure:

1. **Per day**, keep one: the person's before an inferred one, then the later
   `setAt`, then the greater `id`.
2. **Then**, oldest first, an *inferred* entry goes if the kept entry before it
   has the same value, or if the next one is the person's and has the same value.

Why two devices can't delete each other's copy: the order depends only on synced
fields, so both pick the same one. An entry goes only because a better one is
there to be seen. The person's best entry for each day is never removed, and if
all are inferred, the earliest day's best never is. That holds when each device
sees only part of the set, which is what batches do.

**Why `isInferred`.** "Drop any entry that repeats the one before" needs no flag,
but fails on partial arrival: with 400, 500, 400 recorded and the 500 not here
yet, it would delete the person's second 400 for good. Only Trove's own guesses
can be removed that way, and the catch-up replaces one that was needed.

The cases this settles:

- **An edit before the starting entry exists** (before the first settle, or a
  `.localOnly` launch): the writer catches up first, so the old value is recorded
  at its own date. If another device's history then arrives, the inferred copy
  is removed as a duplicate.
- **Both devices make a starting entry**: one stays. In different time zones they
  may differ by a day; the earlier stays.
- **An item arrives before its history**: it may gain an inferred entry. When the
  real ones land, that import settles too, and the duplicate goes.
- **History arrives before its item's new value**: the end briefly disagrees and
  an inferred entry is written, on today's date or over today's entry. The next
  settle, with the item current, corrects it.

**When it runs.** `ValueHistory.runCatchUp(in:now:timeZone:)` fetches every item
with `relationshipKeyPathsForPrefetching = [\.valueHistory]`, catches each up,
saves only if `context.hasChanges`, and rolls back on failure — `runCarryOver`'s
shape. `SettledWork.run(in:now:)` calls the carry-over and then the catch-up, and
is what `TroveApp` hands `SyncMonitor`. It exists so that "a settle does both" is
testable: the closure in `TroveApp.init` can't be reached, but the Plans tab's UI
test already proves the closure runs, and G10 proves what it does. It inherits
the carry-over's rules: every successful import, a signed-out launch, never
`.localOnly`, never after a failed import.

It adds no reload: no view reads the history, and `completedImports` and
`settledCount` move as before. Its cost over 500 items is **measured** in T006,
not asserted, since a timing test would be flaky.

**Reading it later.** Stages 3, 5 and 7 read `item.valueEntries`: the value on a
date is the last entry on or before that day, preceded by the item's own purchase
date and price, and ending at its sale. **Read through the item, never by
fetching `ValueEntry` alone** (§5, stray entries). Nothing else is built for them.

## 4. The upgrade, the device pass and CloudKit

**The recorded store (T001, before any model change).** A temporary test writes a
store with today's code through `TroveStore.buildContainer` and the `.cloudKit`
configurations, plus the items CSV for the same rows (UTC). Invented rows only.
Committed with a note naming the commit and the rows, and the temporary test
deleted. `ValueHistoryUpgradeTests` copies it to a scratch folder, opens it as
the app does, and runs the settle (G9, criteria 7–9, 15).

**Device pass (T007).** A `general-purpose` agent installs `main`'s build, adds
rows, installs this branch over it, and reads the app's SQLite file. It is what
shows the real launch wiring on a real upgrade. Terms are in the task.

**CloudKit.** `ValueEntry` is a new record type (`CD_ValueEntry`). Builds run
from Xcode use CloudKit's **Development** environment, which creates a record
type the first time one is uploaded, so the person has nothing to do now.
TestFlight and App Store builds use **Production**, which does not; its schema is
deployed by hand in the CloudKit Console. Trove has no such build yet
(`DECISIONS.md`). Skipping that step later would stop history syncing with no
message, so it goes into `SYNC-CHECKS.md` as a step before the first such build.

**`specs/SYNC-CHECKS.md` gains**, in its own Do / You should see / Record form.
Nothing is on screen yet, so results are read from the simulator's store with a
read-only query the step prints:

- **3.15** (straight after 3.11, B still on the old build): on B change an item's
  value; on A, wait and relaunch. A's history gains one entry with B's value,
  dated B's edit (criterion 13).
- **3.16** (after 3.2, both on the new build): every item with a value has the
  same entries on both devices, and one starting entry (criterion 16).
- **3.17**: change a value on A and delete another item on A. B shows the new
  entry, and none for the deleted item (criterion 16).
- **Before the first TestFlight or App Store build**: deploy the CloudKit schema
  to Production, and check `CD_ValueEntry` is listed.

## 5. What is untested, and limits that ship

- **Two real devices** (criterion 16). The rule is tested over partial and
  repeated arrival; CloudKit's own ordering and merging is not.
- **A real refused save**, except in the form. Elsewhere: existing scans, plus G7.
- **An older copy changing a value twice** leaves only the last one to record.
- **Stray entries.** An older copy that deletes an item doesn't know its history,
  and a device adding an entry as another deletes the item leaves it behind.
  These belong to no item, so nothing shows them. They are not cleaned up: one
  can't be told from an entry whose item hasn't arrived.
- **A clock wrong and ahead** holds the end of the history until that day (R1).
- **Uploads.** Whether adding an entry makes CloudKit re-upload its item is not
  known. No field on the item changes either way.

## 6. Guards that can fail (each with the mutation that turns it red)

| # | Test | Red when |
|---|---|---|
| G1 | `CloudKitSchemaTests` over `ValueEntry` | `@Attribute(.unique)` on `id` · `inverse:` removed |
| G2 | `ValueHistoryTests`, the duplicate rule: for every pair of subsets of a six-entry pool (two inferred, four the person's, two on one day), each side deletes its own superseded entries; what is left is never empty and keeps the person's best entry for each day. Every fetch order gives one answer. Two starting entries leave one | ties broken by array position · the person's entry made droppable in step 2 · an inferred entry preferred for a day |
| G3 | `ValueHistoryTests`, recording: P1's replace; R3 both ways; cleared, then set another day; valued and cleared the same day; the R1 cases | always append · step 3 removed · the day not held at the last entry's |
| G4 | `ValueHistoryTests`, catch-up: each table row; two runs equal one; sold before and after the last edit; an edit before the starting entry | `soldDate` ignored · R2's row using `updatedAt` · the writer not catching up first |
| G5 | `ValueHistoryTests`, arrival: item first and history later; the two halves of a history in either order; two edits on one day from two devices. Each ends as the full history | `superseded` not called from the catch-up |
| G6 | `ValueRecordingTests` on a second context: form, slider, import update, import of other fields only, new item, new import, purchase in the past and in the future, copy, sale, edited sale and return; two time zones | `valueSetAt` dropped by the purchase or the import · `updatedAt` stamped before the value |
| G7 | `ValueRecordingTests`: after `rollback()`, value and entries are as stored, for a change and for a clear | *(mechanism; `rollback()` removed from the test → red)* |
| G8 | `ItemFormViewModelTests`: a refused save leaves nothing pending, for a new and an edited item, and a retry stores one item with one entry and its photo | the form's `rollback()` removed |
| G9 | `ValueHistoryUpgradeTests`: the recorded store opens; one entry per valued item with literal value and date; none for the others; a second run and a reopen add none; every `StoredItem` as before; the CSV byte for byte the recorded one | a stored property without a default · the catch-up stamping `updatedAt` |
| G10 | `SettledWorkTests`: one run makes both the carried plan and the starting entry, on a second context | either call dropped |
| G11 | `ValueRecordingTests`: each delete path takes its item's entries and no others, a shared `id` included; Delete All Items leaves none | `.nullify` in place of `.cascade` |

The compiler guards Q4. Every mutation is run and recorded before its test lands,
and persisted claims are read on a second `ModelContext`.
