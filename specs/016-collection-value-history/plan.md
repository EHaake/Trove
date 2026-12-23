# 016 — Value History — Technical Plan

**Status**: **Final** (2026-12-22) — signed off by the `skeptical-reviewer` after one fix round (three blocking findings, all in §1–3) and its re-review

Drafted 2026-12-22 by the `sdd-planner` (implementation tier, no override, the
trial continuing) against the approved `spec.md` and `main` at `ce6b7af`. The
planning choices (Q1–Q8) and the readings (R1–R8) become decisions on plan
approval. **R2 and R8 differ from the spec's words**, both only where two devices
are involved. No product question is open.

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
  whose last entry isn't the current value would be wrong on every chart. So a
  new entry's day is never earlier than the last entry's. This bites in three
  rare cases: a wish marked bought with a **future** purchase date (the sheet
  allows one, `015` Q9), then edited before that date; travel west across
  midnight; a clock that was wrong and ahead. In each, the edit's entry takes the
  place of the later-dated one, on that day, until the day passes.
- **R2 — An entry newer than the item's last edit is left alone.** *A difference
  from the spec.* P5 says that a value the history doesn't end with is added.
  When the last entry was set **after** the item's last edit, Trove adds nothing:
  the item's own change may still be arriving, or may have lost to another
  device's. The two look the same, and guessing would delete a real entry or
  record a value nobody set. After the item's next edit of any kind, the history
  comes back in step. P5's own case, an older copy changing a value, is recorded
  as written.
- **R3 — A value changed and changed back on one day leaves no entry for that
  day.** P1 says a corrected typo "leaves no mark", and an entry repeating the
  value before it would be one: it bends a straight-line chart. Clearing and
  re-entering the same value on one day is the same case. Criterion 5's "one
  entry" is for a day that ends on a different value from the day before.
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
  form's own fields keep what was typed, so nothing on screen differs, except the
  photo order §5 describes.
- **R7 — A "day" is the calendar day where the device was when it recorded.** It
  is stored as text (`2026-12-22`) and never worked out again, so travel and a
  second device in another zone never move an entry.
- **R8 — Criterion 16's "one starting entry" is what a reader gets, and usually
  what is stored.** *A difference from the spec*, whose criteria are checked
  against the stored history. Two devices that hold the same copy of an item
  store one. If one was edited on the old build while offline, the two starting
  entries have different dates, and both stay stored. When they hold the same
  value, the later is left out on reading (§3). When they don't, both are real
  history. Deleting the repeat is what the first review showed to be unsafe.

## Proposed at planning — approved on plan approval unless overturned

- **Q1. A related record, not a list on `Item`.** An array column would sync as
  one value, so two devices' entries would overwrite each other.
- **Q2. Entries relate to the `Item` object, never to `id`**, since two items can
  share an `id` (`021` plan §1). `.cascade` deletes them with their own item.
- **Q3. An entry never changes after it is made.** A later value for the same day
  is a new entry, and the old one is deleted. If entries were rewritten, two
  devices could rank the same pair differently and each delete the other's.
- **Q4. The setter is private to `Item.swift`.** `private(set)` on
  `currentValueCents` and on the relationship makes bypassing the recorder a
  compile error, in place of a source scan. An entry can still be attached through
  `ValueEntry.item`, which tests use; shipping code must not.
- **Q5. `Item.init` starts the history itself.** Every item created with a value
  has its first entry, whoever creates it.
- **Q6. No marker on `Item` for "history started".** `009` used one. Here it
  would rewrite every item on every device at upgrade, and a rule for duplicates
  is needed with or without it. The simpler shape; criterion 9 holds by
  construction. Its cost: on a new device, an item arriving before its history
  gets an entry of its own, which may stay stored as a repeat (§3).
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
`ItemListViewModel.duplicate`, `UITestSeed` and `ItemSaleStore` need **no edit**; the
three item deletes gain one call (§2), in `ItemListViewModel`, `ItemDetailViewModel` and
`SettingsViewModel`.

New tests: `ValueHistoryTests` (rules), `ValueRecordingTests` (every write path),
`ValueHistoryUpgradeTests`, `SettledWorkTests`; fixtures under
`TroveTests/Fixtures/Stores/`. Extended: `CloudKitSchemaTests` (comment),
`ItemFormViewModelTests`, `TestSupport`. Tests that assign `currentValueCents`
to an `Item` are re-spelled to the writer; the compiler finds them.

## 1. The record (foundational)

```swift
/// 016: one value an item was given, and the day it counts from.
/// Never changed after it is made (Q3): there is no setter and no method that does.
@Model
final class ValueEntry {
    private(set) var id: UUID = UUID()
    /// nil: the item had no value from this day (P2).
    private(set) var valueCents: Int?
    /// "2026-12-22", the calendar day on the device that recorded it (R7).
    private(set) var day: String = ""
    /// When the value was set. The same instant as the item's `updatedAt` for that
    /// write, rounded down to the whole second — except a sold item's starting
    /// entry, and where §2 step 4 moves it on.
    private(set) var setAt: Date = Date.now
    var item: Item?                                   // inverse of Item.valueHistory

    init(valueCents: Int?, day: String, setAt: Date)  // rounds `setAt` down
}
```

`day` and `setAt` differ for a purchase: the day is the purchase date (P3), and
`setAt` is when it was recorded. `setAt` always **rounds down**, so it reads the
same on every device and is never later than the `updatedAt` it came from. "At or
before `updatedAt`" below compares it with the unrounded `updatedAt`, so equal
instants count as at or before.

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

/// Oldest first, by (day, setAt, id), without an entry that repeats the value
/// before it. What stages 3, 5 and 7 read. Never used to decide a write.
var valueEntries: [ValueEntry]

/// The only way a value changes. Nothing when it isn't different.
/// Call before stamping `updatedAt`, which the catch-up reads as the previous
/// edit's date, and stamp it with the same `now`.
func setCurrentValue(_ cents: Int?, at now: Date, timeZone: TimeZone = .current) {
    guard cents != currentValueCents else { return }
    catchUpValueHistory(timeZone: timeZone)               // the old value first
    currentValueCents = cents
    record(cents, on: day(now), setAt: now)
}
```

`record(_:on:setAt:)`, private, works on every stored entry, in this order:

1. The day is the later of the one asked for and the last entry's (R1).
2. *The value before* is the last entry on an earlier day, or none. No entry and
   "no value" are equal here, so clearing an item never recorded, or an item
   valued and cleared on one day, records nothing.
3. Every entry already on that day is deleted.
4. If the new value differs from the value before, a new entry is added. If not,
   nothing is (R3). The new entry's `setAt` is **at least one second after any
   entry step 3 deleted**, so it outranks what it replaces on every device (§3).

Step 4's second matters twice: two edits within one second, and an entry left by a
clock that was ahead. Without it another device could see both, keep the old one,
then receive its deletion, and have neither.

Deleting removes the entry from the array and from `entry.modelContext`.

`Item.init` gains `valueCountsFrom: Date? = nil` after `bought`. With a value, it
creates one entry whose day is that date's, or today's, and whose `setAt` is the
`now` it stamps `updatedAt` with. **One instant per write**, on every path:

| Path | Change |
|---|---|
| Item form | one `now()` read into a local; the writer where `:128` assigns, then `updatedAt` at `:141`, both from it |
| Reverb slider | `adopt`: the same, at `:387` and `:388` |
| Import, update | `write(_:to:in:)` takes `apply`'s `now`; `:221` becomes the writer inside its `if let`; `apply` stamps `updatedAt` with the same `now` after it |
| Mark as bought | `valueCountsFrom: purchase.date` (P3) |
| Import of a new row, Copy, UI-test seeds | none: `Item.init` starts a fresh history (P4) |

**The form.** `ItemFormViewModel` gains `now: @escaping () -> Date = Date.init`
(`ItemDetailViewModel`'s shape), and
`saveContext: (ModelContext) throws -> Void = { try $0.save() }`. The second is a
seam for one test, and this is
the one path whose failure handling changes (R6). The `catch` calls
`rollback()`. `save()` renumbers the photos it assigns, since a rollback restores stored
photos' old positions and a retry could tie; and `populate` loads them in display order, since SwiftData returns
them in none.
**To verify in T004**: that a retry after the rollback stores one item, with a
photo added in the form. If the photo doesn't survive the rollback, the routine
fix is to rebuild new photos from their values.

**A refused save must not stop the app.** (Added 2026-12-22, after an existing test
crashed on T003's build; decision review the same day.) A value change is now a change
to a relationship, and SwiftData's `rollback()` mishandles those (measured on the iOS
27.0 simulator). A list first loaded once the item has unsaved changes, and then
changed, aborts inside `rollback()`. After a rollback that returns, a list never loaded
aborts when it is read, and a single link never loaded reads as nil. The store is not
harmed.

`Item.loadRelationships()` reads all five relationships. It runs **before the first
change to the item, scalars included**, and again for each edit, since a save undoes it.
`catchUpValueHistory` calls it, which covers the launch and any path whose first change
is the value (`adopt`). `ItemFormViewModel.save` and `ImportStore.write` change other
fields first, so each calls it itself. A new item has nothing to load. **A new caller of
`setCurrentValue` that changes anything else first calls it too, and brings a
refused-save test.**

Not chosen: refetching after the rollback (doesn't help the first case), a throwaway
context (the screens hold the main context's objects), and no relationship (Q1, Q2).

`adopt`, `duplicate`, `confirmImport` and the four purchase hosts already roll back on
failure, each pinned by an existing scan. There is no undo of a purchase in the app
(`PurchaseUndoTests`), and no other path deletes and reinserts an item.

**Deleting.** The two single deletes and Delete All Items all delete object by
object (`SettingsViewModel` avoids `delete(model:)`), so the cascade applies, and
takes only the history of the row deleted when two items share an `id`.

Each calls `Item.loadForDeletion()` just before the delete. It reads one property of
every entry and photo, because SwiftData's `rollback()` aborts when a deleted item's
children were never fully loaded and no save was attempted (iOS 27.0).
`loadRelationships()` isn't enough, and neither is deleting the children first. Unlinking
and then deleting them works, but takes twice as long and shows the item without its
photos until the save or rollback. The cascade still does the deleting.

## 3. Catching up, and two devices

```swift
/// Deletes superseded entries, then adds the current value if the history doesn't
/// end with it and isn't newer than the item.
func catchUpValueHistory(timeZone: TimeZone = .current)
```

| The stored history… | Records the current value at |
|---|---|
| is empty, and the item has a value | the earlier of `updatedAt` and `soldDate` (Decision 1, P6) |
| ends with another value, and that entry's `setAt` is at or before `updatedAt` | `updatedAt` (P5) |
| ends with another value, and that entry's `setAt` is after `updatedAt` | nothing: the item's own change hasn't arrived, or it lost to another device's (R2) |
| ends with the current value, or both are "no value" | nothing |

That instant gives both the day and `setAt`, and the entry goes through `record`.
The catch-up writes the history and nothing else, so criterion 9 holds by
construction. After any row but the third the history ends with the current value;
a second run still adds nothing (criteria 8 and 13).

**Duplicates.** `ValueHistory.superseded(in: [ValueEntry]) -> [ValueEntry]`, pure,
returns only entries a better one replaces for good:

1. **Two entries for one day**: the later `setAt` stays, then the greater `id`.
2. **Two entries with the same `setAt` and the same value on different days** (one
   write seen in two time zones): the earlier day stays.

Entries never change, and every deletion here and in `record`'s replacing goes
from lower to higher in one order: `setAt`, then the earlier day, then `id`. So
there is no circle in which devices delete each other's, whatever has arrived, and
the highest entry survives unless R3 removes it. The one deletion with nothing in its place is
R3's, where the item is back at the value before.

**Repeats are left out on reading, never deleted.** With 400, 500, 400 recorded
and the 500 not here yet, deleting the second 400 would lose it for good.
`valueEntries` leaves it out instead, so it counts again when the 500 lands. A
first entry of "no value" is left out the same way. It leaves out superseded entries
too, through the same `superseded(in:)`, so a reader gets one answer whether or not a
catch-up has run. `record` and the catch-up work
on the stored entries, not on that list.

The cases this settles:

- **An edit before the starting entry exists** (before the first settle, or a
  `.localOnly` launch): the writer catches up first, so the old value is recorded
  at its own date. If another device's history then arrives, the extra entry is
  deleted as a duplicate or left out as a repeat.
- **Both devices make a starting entry**: from the same copy of the item, one
  stays stored, on the earlier day if their time zones differ. From different
  copies, R8.
- **An item arrives before its history**: it gains an entry at its `updatedAt`. If
  its last edit was the value change, the two entries share `setAt`, and one is
  deleted when the real one lands (the wrong one if the purchase date is in the
  future: §5). If it was edited since, the extra may stay
  stored as a repeat, left out on reading.
- **History arrives before its item's new value**: the third row. No write.
- **A future purchase date, edited on both devices before that date** (R1): each
  edit's entry sits on the purchase day and outranks the one it replaced, since
  `setAt` is when each was recorded. Both devices keep the later edit.

**When it runs.** `ValueHistory.runCatchUp(in:timeZone:)` fetches every item
with `relationshipKeyPathsForPrefetching = [\.valueHistory]`, catches each up,
saves only if `context.hasChanges`, and rolls back on failure — `runCarryOver`'s
shape. `SettledWork.run(in:now:)` calls the carry-over and then the catch-up, and
is what `TroveApp` hands `SyncMonitor`. It exists so that "a settle does both" is
testable: the closure in `TroveApp.init` can't be reached, but the Plans tab's UI
test already proves the closure runs, and G10 proves what it does. It inherits
the carry-over's rules: every successful import, a signed-out launch, never
`.localOnly`, never after a failed import.

It adds no reload: no view reads the history, and `completedImports` and
`settledCount` move as before. Its cost over 500 items, on the first run and with
nothing to do, is **measured** in T006, not asserted, since a timing test would be
flaky.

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
  same stored entries on both devices, and one starting entry. Known edge, not a
  failure: a second entry with the same value and a later date, on an item edited
  on the old build in between (R8, criterion 16).
- **3.17**: change a value on A and delete another item on A. B shows the new
  entry, and none for the deleted item (criterion 16).
- **Before the first TestFlight or App Store build**: deploy the CloudKit schema
  to Production, and check `CD_ValueEntry` is listed.

## 5. What is untested, and limits that ship

- **Two real devices** (criterion 16). The rule is tested over partial and
  repeated arrival; CloudKit's own ordering and merging is not.
- **A refused save.** The form's is simulated by a test seam that throws before saving.
  The catch-up's is real, against a read-only store. For the value writer, an import
  update and a new item, tests call `rollback()` themselves (G7).
- **Refused saves outside `016`'s paths.** (Corrected 2026-12-22,
  `fix/refused-save-relationships`.) This said Mark as sold, Mark as bought and deleting
  a plan can stop the app when a save is refused. That was carried over from photo
  changes, not measured on those paths. Measured since on the iOS 27.0 simulator, they,
  Return to collection, editing a sale and creating a plan all roll back cleanly,
  including against a store that really refuses. In every failing edit measured,
  something newly created had joined one of the object's lists. The one such path left
  was a photo added in the wishlist form, which now calls
  `WishlistItem.loadRelationships()` first. The safe paths were checked by hand and have
  no automated test.
- **One case still stops the app** (measured the same day). The load comes too late if
  the wishlist entry already has an unsaved change and its photos weren't loaded before
  it. Ticking or unticking an item on a sell plan leaves one when its save is refused,
  since that isn't rolled back.
  Any other change to the entry left unsaved does the same; reordering the wishlist
  leaves one too, but wasn't tried. If a photo is then added in the entry's form and that
  save is refused too, the next rollback stops the app. A save that succeeds in between
  clears it.
- **A refused delete.** Rolling back an unsaved delete stopped the app on any item with
  an entry or a photo. The three item deletes now load both first (§2). Tests cover the
  method and each of the three calls to it. A save refused by a read-only store didn't stop the
  app even without the fix; other kinds of refusal weren't measured. Deleting a wish that
  has photos behaved the same way. Its three deletes now call
  `WishlistItem.loadForDeletion()` (`fix/refused-save-relationships`).
- **A refused delete on the item page** isn't rolled back, so the page can lose its photos
  and a later save can carry out the delete. The missing rollback predates `016`; left for
  a `fix/` branch.
- **Photo order after a refused save.** If a kept
  stored photo had moved (the first was removed and another added, or an own photo was
  added ahead of a stock one), the form's tiles can show in the wrong order after the
  refusal, since a rollback restores its old position. Saving again stores the right order; adding or
  removing another photo first may keep the wrong one. Fixing it needs the form to hold
  its own order, which is more than this spec's change.
- **The launch catch-up's cost grows with the history.** With nothing to do it takes
  0.11 s over 500 items with six entries each, on the simulator, on the main thread at
  every settle; about 0.25 s at roughly fourteen entries each, extrapolated. Worth
  revisiting if collections or histories get that large.
- **iOS 26** was not measured, only 27.0.
- **An older copy changing a value twice** leaves only the last one to record.
- **Stored repeats.** A new device can leave one stored repeat per item. Reading
  leaves it out.
- **Conflicting edits.** If two devices' edits conflict and the item keeps the
  older value, the history ends with the newer one until the item is next edited
  (R2).
- **A backdated sale on a partly downloaded device.** If an item sold with a date
  *before* its last value change arrives ahead of its history, the first row
  records its final value on the sale date. That entry stays among the real ones,
  so a chart ending at the sale would end on the final value, not the one it had
  then. A rule to spot it would need a mark on the entry, for a case this narrow.
- **A future purchase date** whose item arrives ahead of its entry keeps the day
  it was recorded, not the purchase date (duplicate rule 2).
- **Stray entries.** An older copy that deletes an item doesn't know its history,
  and a device adding an entry as another deletes the item leaves it behind.
  These belong to no item, so nothing shows them. They are not cleaned up: one
  can't be told from an entry whose item hasn't arrived.
- **A clock wrong and ahead** holds the end of the history until that day (R1),
  and an older copy's change isn't recorded until then (R2).
- **Uploads.** Whether adding an entry makes CloudKit re-upload its item is not
  known. No field on the item changes either way.
- **Two changes either side of midnight.** A device in another time zone that sees both on
  one day, and gets the item before the second entry, keeps only the later value.
- **Currency.** An import can change an item's currency. Its earlier entries carry none, so
  a chart would read them in the new one. For the chart specs to settle.
- **Upgrading a store that already syncs.** Not tried. `ValueEntry` sorts before `WishlistItem`, and in 2020 adding a
  type in that position was reported to duplicate synced rows on update (reported fixed
  in iOS 14). It waits for the one
  iCloud pass at the end (`specs/SYNC-CHECKS.md` 3.16).

## 6. Guards that can fail (each with the mutation that turns it red)

| # | Test | Red when |
|---|---|---|
| G1 | `CloudKitSchemaTests` over `ValueEntry` | `@Attribute(.unique)` on `id` · no inverse at all (`inverse:` removed and `ValueEntry.item` made `@Transient`; removing `inverse:` alone stays green, since SwiftData pairs the two ends itself) |
| G2 | `ValueHistoryTests`, the duplicate rule. For every pair of subsets of a six-entry pool (two on one day, two on one day in one second, one instant on two days), each side deletes its own superseded entries: **every day in the union keeps its best entry, unless that entry has a same-instant, same-value copy on an earlier day**, and every fetch order gives one answer. And the first review's case, scripted as two devices: 500 at 10:00; B records 600 at 12:00; A, not having seen it, records 700 at 16:00. With the inserts and deletes delivered in every order, 700 survives | ties broken by array position · the earlier `setAt` kept · entries rewritten in place |
| G3 | `ValueHistoryTests`, recording: P1; R3 both ways; cleared, then set another day; valued and cleared the same day; the R1 cases, with a future purchase edited on two devices that both already hold its first entry, delivered to each in every order (a device that gets the item before the entry is §5's limit); two edits in one second, delivered to a second device before the deletion. The replacing entry's `setAt` is asserted later than the replaced one's, directly, for two edits in one second and for an entry left by a clock that was ahead. The 500 / 600 / 700 case on two devices, in every order, through the real recorder | step 3 removed · step 4 always adding · the day not held at the last entry's · the one-second rule dropped |
| G4 | `ValueHistoryTests`, catch-up: each table row; two runs equal one; sold before and after the last edit; an edit before the starting entry; an entry from the same instant as `updatedAt`, with a fraction of a second on it, counts as at or before. Row 3, on the same day and on a later one: nothing inserted, nothing deleted | `soldDate` ignored · `setAt` compared by day · row 3 writing · `setAt` rounded up · the writer not catching up first |
| G5 | `ValueHistoryTests`, arrival: a value set in one time zone whose item reaches a device in another before its entry — **one entry stored** once it lands; the two halves of a history in either order; two devices starting from different `updatedAt`s — two stored, one read (R8); 400, 500, 400 with the 500 last — all three stored and read | `superseded` not called from the catch-up · duplicate rule 2 removed · repeats deleted rather than left out at reading |
| G6 | `ValueRecordingTests` on a second context: form, slider, import update, import of other fields only, new item, new import, purchase in the past and in the future, copy, sale, edited sale and return; two time zones. **For the form, the slider and an import update, `setAt` is `updatedAt` rounded down**, under a clock that moves on 5 s each time it is read. For the form, the slider and an import update, one leg starts from an item with a value and no history: the old value's entry is dated its earlier `updatedAt`, and the new one today (run by hand in Tokyo and Honolulu; the suite runs in the machine's own zone) | `valueCountsFrom` dropped by the purchase · the form or the slider reading the clock twice · `updatedAt` stamped before the value |
| G7 | `ValueRollbackTests`, on an item fetched into a fresh context, with a photo, on a plan, sold toward one wish and bought from another. After `rollback()`, value, entries and **all five relationships, read on the same object and not a refetch**, are as stored: for a change on a new day, a second change on one day, a clear, and a catch-up with no history. A single link is required first, so a regression fails instead of aborting. The same change then made again and saved stores one entry and keeps every link. A new item with a value and a photo leaves no item, entry or photo. `ItemListViewModelTests.rollbackRestoresTheItemsAnUpdateWroteOnto` guards the import's own call | the load removed from `catchUpValueHistory` · the load removed from `ImportStore.write` (aborts; seen when T003 was built, not run again) |
| G8 | `ItemFormViewModelTests`: a refused save leaves nothing pending, for a new and an edited item, and a retry stores one item with one entry and its photo; an edited item whose stored photo was removed in the form has it back after the refusal. The edited item is opened from a fresh context with its name, value and photos all changed; after the refusal all five relationships read right on the same object | the form's `rollback()` removed · the form's `loadRelationships()` removed (the single link reads nil on the same object; no abort in this shape) |
| G9 | `ValueHistoryUpgradeTests`: the recorded store opens; one entry per valued item with literal value and date; none for the others; a second run and a reopen add none; every `StoredItem` as before; the CSV byte for byte the recorded one | a stored property without a default · the catch-up stamping `updatedAt` |
| G10 | `SettledWorkTests`: one run makes both the carried plan and the starting entry, on a second context. A run with nothing to do saves nothing; a refused one leaves nothing behind | either call dropped |
| G11 | `ValueRecordingTests`: each delete path takes its item's entries and no others, a shared `id` included; Delete All Items leaves none. Each delete rolled back leaves every link readable | `.nullify` in place of `.cascade` · `loadForDeletion()` skipping photos or entries (aborts) |

The compiler guards Q4. Every mutation is run and recorded before its test lands,
and persisted claims are read on a second `ModelContext`.

## As built (close-out, T008, 2026-12-22)

The sections above were corrected as the work went, so they describe what was
built. This one says where that differs from the plan as signed off, what was
measured, and what nobody has tested.

### Where it differs from the signed-off plan

- **A refused save could stop the app** (T003). A value change is now a change to a
  relationship, and SwiftData's `rollback()` aborted on one in an existing import
  test. `Item.loadRelationships()` reads all five relationships before the first
  change (§2). Eight crash reports, 11:31:54 to 11:39:48, all this cause.
- **A refused delete needed its own fix** (T005). Deleting the children first, as
  planned after T003, still aborted. `Item.loadForDeletion()` reads one property of
  each entry and photo, and the three item deletes call it.
- **The form reads its photos in display order, and numbers them again on save**
  (T004). `PhotoSelection.renumbered` now writes only where the number differs, so
  editing another field doesn't save the photos again.
- **`Item.valueEntries` leaves out superseded entries too** (T003), so a reader gets
  one answer whether or not a catch-up has run.
- **G1's mutation changed** (T002): removing `inverse:` alone stays green, because
  SwiftData pairs the two ends itself. Removing the inverse altogether goes red.
- **More refused saves are tested than planned** (T006, T006a): the catch-up's on a
  read-only store, and each of the three deletes undone as it saves.

### What was measured

All on the iOS 27.0 simulator.

- **The launch catch-up**, 500 items on disk, each with a 300 KB photo: 0.152–0.155 s
  the first time; 0.111–0.117 s with nothing to do and six entries each. It runs on
  the main thread at every settle.
- **Delete All** over 300 items: 0.75 s, against 0.73–0.82 s without the new load.
- **The upgrade on a simulator** (T007, signed out of iCloud): `main` at `ce6b7af`,
  then this branch at `48b5cde` over it. One entry per valued item, the sold one on
  its sale date, none for the item with no value. Every app column, the plan and
  sold-toward links and the 4.1 MB photo file were unchanged. Relaunching added
  nothing. The items were made and upgraded on one day; earlier days are G9's.
- **Time zones**: the recording suites also passed by hand in Tokyo and Honolulu.

### What is untested

§5 has the full list, with the limits that ship. The ones to remember:

- **Two devices** (criterion 16; `specs/SYNC-CHECKS.md` 3.15 to 3.17), and a real
  older copy changing a value (criterion 13).
- **Upgrading a store that has been syncing.** The recorded store and the
  simulator's had never synced, so neither had CloudKit's own tables.
- **CloudKit's Production schema.** It has to be deployed by hand before the first
  TestFlight or App Store build (`specs/SYNC-CHECKS.md` 6.1).
- **A real refused save** in the form, the slider, an import or a copy.
- **iOS 26.**

### Left for a `fix/` branch

Both were there before `016`. The first, that Mark as sold, Mark as bought and deleting
a plan can stop the app when a save is refused, turned out to be wrong (§5). Still open:
a refused delete on the item's page or the wishlist entry's page isn't rolled back, so a
later save can carry it out.
