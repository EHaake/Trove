# 016 — Value History

**Status**: **Complete** (2026-12-22, the close-out) — criteria 1–15 met, 16 waits on two
devices. Approved the same day by the person, with the six **P-items**
as written; they are now decisions.

**Depends on**: `001-core-inventory` (`Item`, its value), `006-mark-as-sold`,
`015-mark-as-bought`, `021-import-expansion` (updates by re-import). Adds no
outside service.

This is stage 1 of the approved
[redesign integration plan](https://claude.ai/artifact/5h7PWziuufQchj15AByx3h).
It replaces the roadmap entry's idea of periodic snapshots of the collection's
total. Recording each item's own values gives the total for any date, and also
the charts per item and per category that the redesign draws.

## Summary

Trove keeps one current value per item, and each new value overwrites the last.
This spec keeps every value with the date it was set. **Nothing on screen
changes.** The charts that read the history arrive in stages 3, 5 and 7.

## What and why

The redesign's charts show what the collection was worth over time, drawn from
values the person enters. That history cannot be rebuilt later: a value
overwritten before this ships is gone. So the recording goes first, on its own.

## Core behavior

### What is recorded

- When an item's value is set or changed, Trove keeps the new value and the
  date. This holds however it changed: the item form, Reverb's value slider, or
  a spreadsheet import.
- **Saving without changing the value records nothing.**
- **Several changes in one day count once.** The last one stands, so a typo
  corrected a minute later leaves no mark (P1).
- **Clearing a value** keeps the earlier values and records that the item had no
  value from that day (P2). Without that, a chart would go on counting it.
- The price paid is not copied into the history. A chart starts its line from
  the purchase date and price the item already has, so correcting either one
  corrects the chart.

### Items already in the collection

- Each existing item with a value gets one starting entry: today's value, dated
  the day the item was last edited or imported (Decision 1). A sold item's entry
  is dated the day it sold, if that is earlier (P6).
- An item with no value starts with an empty history.
- This happens once per item. Relaunching or updating again never adds a second
  starting entry.
- No value, price, date or other field on any item changes.

### New items

- An item added by hand or by import, with a value, starts its history on the
  day it is added.
- **Mark as bought** starts the new item's value at the price paid, as today.
  That entry is dated the purchase date (P3).
- **A copy** starts its own history from the value it was copied with, on the
  day it was made. It does not inherit the original's past (P4).

### Selling and deleting

- Selling an item keeps its history, and records nothing new. The sale already
  holds its own price and date.
- Returning an item to the collection continues the same history.
- Deleting an item, or Delete All Items, deletes its history too.

### More than one device

- History syncs through iCloud with the item.
- If an older copy of Trove changes a value, it can't record it. The next time
  this version opens and sees a value its history doesn't end with, it adds that
  value, dated when the item was last edited (P5).

## Acceptance criteria

Each is checked against the stored history, because nothing is visible yet.

Checked at T008's close-out (2026-12-22): 2,139 unit tests in 267 suites and
44 UI tests green. "The simulator upgrade" below is T007's pass:
`main`'s build, then this branch's installed over it, and the app's own store
read before and after. It was signed out of iCloud.

- [x] 1. Changing a value in the item form adds one entry with the new value and
  today's date, and earlier entries are unchanged.
  **Record**: `ItemFormViewModelValueHistoryTests.aNewValueAddsOneEntryAndLeavesTheEarlierOne`
  and `theEntryIsSetAtTheInstantTheItemIsStamped`, read back from the store.
- [x] 2. Setting a value from the Reverb slider does the same.
  **Record**: `ValueRecordingTests.theSliderRecordsTheValueAtTheInstantTheItemIsStamped`. It
  calls what the slider's button calls; the slider itself wasn't dragged.
- [x] 3. A spreadsheet import that changes a value does the same. A row that
  changes other fields but not the value adds nothing.
  **Record**: `ValueRecordingTests.anImportThatChangesTheValueRecordsItAtTheInstantTheItemIsStamped`
  and `anImportThatLeavesTheValueAddsNothing`, each with and without a history.
- [x] 4. Saving the form with the value unchanged adds nothing.
  **Record**: `ItemFormViewModelValueHistoryTests.savingWithTheValueUnchangedAddsNothing`,
  with another field changed in the same save.
- [x] 5. Two changes on one day leave one entry, holding the later value.
  **Record**: `twoChangesInOneDayLeaveTheLaterValue`, through the form and through the
  recorder. **A reading (R3)**: a value changed and changed back on one day leaves no
  entry for that day, since P1 says a corrected typo leaves no mark
  (`aValueChangedAndChangedBackInOneDayLeavesNoEntry`).
- [x] 6. Clearing a value keeps earlier entries and records "no value" from that
  day. Setting a value again later adds a normal entry.
  **Record**: `ItemFormViewModelValueHistoryTests.clearingTheValueIsRecordedAndALaterValueIsANewEntry`.
- [x] 7. After updating, every item that had a value has exactly one entry with
  that value, dated its last edit, or its sale date if that is earlier. Items
  without a value have none.
  **Record**: `ValueHistoryUpgradeTests` on a store the code before `016` wrote: nine items,
  with sales before and after the last edit. The simulator upgrade gave the same, with
  one item sold earlier and one with no value.
- [x] 8. Relaunching, or updating again, adds no further starting entries.
  **Record**: `ValueHistoryUpgradeTests` settles again and reopens the store, and
  `SettledWorkTests.aRunWithNothingToDoSavesNothing`. Relaunching after the simulator
  upgrade added nothing.
- [x] 9. Updating changes no other field on any item.
  **Record**: The simulator upgrade: every column of the app's own was the same before and
  after, with the links and the photo file. `ValueHistoryUpgradeTests` compares the
  items' fields and the export.
- [x] 10. A new item, an imported item, a bought wish and a copy each start as
  described above, and a copy has none of the original's entries.
  **Record**: `ValueRecordingTests.anItemAnImportAddsStartsOnTheDayItIsAdded`,
  `aPurchaseCountsFromItsPurchaseDate` and `aCopyStartsAHistoryOfItsOwn`; for a new
  item, `ItemFormViewModelValueHistoryTests.theEntryIsSetAtTheInstantTheItemIsStamped`.
- [x] 11. Selling an item and returning it to the collection both leave its
  history as it was.
  **Record**: `ValueRecordingTests.aSaleAnEditedSaleAndAReturnLeaveTheHistoryAsItWas`,
  checked after each step.
- [x] 12. Deleting an item deletes its history and no other item's. Delete All
  Items leaves none.
  **Record**: `ValueHistoryDeletionTests.deletingAnItemTakesItsHistoryAndNoOthers` (from
  the list and the item's page, two items sharing an `id` included) and
  `deleteAllItemsLeavesNoHistory`. In the simulator upgrade, none was left for the
  deleted item.
- [x] 13. A value changed by an older copy of the app is added on the next
  launch, dated the item's last edit.
  **Record**: `SettledWorkTests.aValueChangedWithNoEntryGainsOneAtTheLastEditAndOnlyOnce`
  and `ValueCatchUpTests`. The older copy's change is set up by the test; a real one is
  `specs/SYNC-CHECKS.md` 3.15. **A difference from the spec (R2)**: when the last entry
  is newer than the item's last edit, nothing is added until the item is next edited,
  since the item's own change may still be arriving.
- [x] 14. If a save fails, neither the value nor its history entry is kept.
  **Record**: The form's refused save is run through a test seam
  (`ItemFormViewModelRefusedSaveTests`), and the launch catch-up's is a real refusal, by
  a read-only store (`SettledWorkTests.aRefusedCatchUpLeavesNothingBehind`). For the
  slider and an import, tests make the same writes and roll them back by hand
  (`ValueRollbackTests`,
  `ItemListViewModelTests.rollbackRestoresTheItemsAnUpdateWroteOnto`); a real refusal
  wasn't forced there. A refused Mark as bought keeps neither, but can stop the app, as
  it could before `016`; no test here refuses one.
- [x] 15. Every screen looks and behaves as it did, and both exports are
  identical to before.
  **Record**: No file under `Trove/Views` or `Trove/Export` changed, and the UI tests and
  the export tests pass unedited. The items CSV from the older store is byte for byte
  the one recorded before (`ValueHistoryUpgradeTests`). The PDF and the wishlist CSV
  rest on their untouched code and tests, and no screens were compared side by side.
  Only refused saves differ: the form's is now undone, which can leave its photo tiles
  out of order (plan §5), and undoing an unsaved delete no longer stops the app
  (`ValueHistoryDeletionTests.aDeleteUndoneAsItSavesLeavesTheItemAsStored`).
- [ ] 16. History reaches a second signed-in device, and two devices opening the
  update separately leave one starting entry per item. (Needs two devices; joins
  `specs/SYNC-CHECKS.md`.)
  **Unticked — sync untested.** An honest partial until the two-device pass
  (`specs/SYNC-CHECKS.md` 3.15 to 3.17). The rules are tested over entries arriving
  late, twice and in any order (`ValueRecordingOnTwoDevicesTests`,
  `ValueArrivalTests`); iCloud itself isn't. **A difference from the spec (R8)**:
  "one starting entry" is what a reader gets, and usually what is stored. If an item was
  edited on the old build in between, two devices can each store one with a different
  date. The later repeat is left out on reading, never deleted.

## Non-goals

- **Any chart or history screen.** Stages 3, 5 and 7 of the plan.
- **Editing or deleting a past entry.** No screen shows entries yet.
- **Confirming that a value is still right.** Stage 5's value check adds that.
- **History in the spreadsheet or PDF.** One row per item has no room for it. A
  collection rebuilt from a spreadsheet alone would start its history again;
  iCloud and device backups keep it.
- **Reverb's asking prices.** Those stay separate and leave in stage 5.

## Decisions

1. **An existing item's value is dated when the item was last edited**
   (the person, 2026-12-21, approving the integration plan).
2. **History comes from the values the person enters**, and a straight line joins
   them (the person, 2026-11-30, the redesign decision log).
3. **A sale never rewrites history** (the person, 2026-11-30, same log).

## Open questions

None.
