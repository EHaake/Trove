import Foundation
import SwiftData
import Testing
@testable import Trove

@Suite("ItemFormViewModel — creating")
struct ItemFormViewModelCreateTests {
    @Test func savesAValidItem() throws {
        let context = try makeInMemoryContext()
        let viewModel = ItemFormViewModel(modelContext: context)
        viewModel.name = "Fender Telecaster"
        viewModel.categoryPath = "Music/Guitars/Electric"
        viewModel.purchasePrice = 1_299
        viewModel.purchaseDate = Date(timeIntervalSince1970: 1_000)

        #expect(viewModel.save())
        #expect(viewModel.validationErrors.isEmpty)

        let items = try context.fetch(FetchDescriptor<Item>())
        #expect(items.count == 1)
        #expect(items.first?.name == "Fender Telecaster")
        #expect(items.first?.categoryPath == "Music/Guitars/Electric")
        #expect(items.first?.purchasePriceCents == 129_900)
    }

    /// Added from a category's page, it is saved there unless the person types
    /// another. An item being edited keeps its own.
    @Test func aNewItemStartsInTheCategoryItIsAddedFrom() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        context.insert(Item(name: "Contax T2", categoryPath: "Music/Amps"))
        try context.save()

        let viewModel = ItemFormViewModel(modelContext: context, startingIn: "Music")
        #expect(viewModel.categoryPath == "Music" && viewModel.savedItem == nil)
        viewModel.name = "Vox AC15"
        viewModel.purchasePrice = 900
        #expect(viewModel.save())

        let stored = try ModelContext(container).fetch(FetchDescriptor<Item>()).filter { $0.name == "Vox AC15" }
        #expect(stored.map(\.categoryPath) == ["Music"])
        #expect(viewModel.savedItem?.id == stored.first?.id, "what was saved is what opens next")

        #expect(ItemFormViewModel(modelContext: context).categoryPath.isEmpty)
        let edited = try #require(try context.fetch(FetchDescriptor<Item>()).first { $0.name == "Contax T2" })
        #expect(ItemFormViewModel(modelContext: context, editing: edited, startingIn: "Photo").categoryPath == "Music/Amps")
    }

    @Test func appliesModelDefaultsToFieldsLeftAlone() throws {
        let context = try makeInMemoryContext()
        let viewModel = ItemFormViewModel(modelContext: context)
        viewModel.name = "Fender Telecaster"
        viewModel.categoryPath = "Music/Guitars"
        viewModel.purchasePrice = 0

        #expect(viewModel.save())

        let item = try #require(try context.fetch(FetchDescriptor<Item>()).first)
        #expect(item.desireToKeep == 3)
        #expect(item.currencyCode == "USD")
        #expect(item.condition == .excellent)
        #expect(item.currentValueCents == nil)
        #expect(item.purchasePriceCents == 0)
    }

    @Test func rejectsAMissingName() throws {
        let context = try makeInMemoryContext()
        let viewModel = ItemFormViewModel(modelContext: context)
        viewModel.categoryPath = "Music/Guitars"

        #expect(viewModel.save() == false)
        #expect(viewModel.validationErrors.contains(.nameMissing))
        #expect(try context.fetch(FetchDescriptor<Item>()).isEmpty)
    }

    /// Whitespace isn't a name.
    @Test func rejectsAWhitespaceOnlyName() throws {
        let context = try makeInMemoryContext()
        let viewModel = ItemFormViewModel(modelContext: context)
        viewModel.name = "   \n "
        viewModel.categoryPath = "Music/Guitars"

        #expect(viewModel.save() == false)
        #expect(viewModel.validationErrors.contains(.nameMissing))
    }

    @Test func rejectsAMissingCategory() throws {
        let context = try makeInMemoryContext()
        let viewModel = ItemFormViewModel(modelContext: context)
        viewModel.name = "Fender Telecaster"

        #expect(viewModel.save() == false)
        #expect(viewModel.validationErrors.contains(.categoryMissing))
    }

    @Test func rejectsANegativePrice() throws {
        let context = try makeInMemoryContext()
        let viewModel = ItemFormViewModel(modelContext: context)
        viewModel.name = "Fender Telecaster"
        viewModel.categoryPath = "Music/Guitars"
        viewModel.purchasePrice = -1

        #expect(viewModel.save() == false)
        #expect(viewModel.validationErrors.contains(.priceNegative))
    }

    @Test func rejectsANegativeCurrentValue() throws {
        let context = try makeInMemoryContext()
        let viewModel = ItemFormViewModel(modelContext: context)
        viewModel.name = "Fender Telecaster"
        viewModel.categoryPath = "Music/Guitars"
        viewModel.purchasePrice = 0
        viewModel.currentValue = -5

        #expect(viewModel.save() == false)
        #expect(viewModel.validationErrors.contains(.currentValueNegative))
    }

    /// The field starts empty rather than pre-filled with 0, or the digits the
    /// user types append to that zero. See `rejectsABlankPrice` for what
    /// leaving it empty then means.
    @Test func startsWithNoPriceEntered() throws {
        let context = try makeInMemoryContext()
        #expect(ItemFormViewModel(modelContext: context).purchasePrice == nil)
    }

    /// Price is required, so an untouched field is rejected rather than
    /// quietly stored as zero. That's the whole reason a deliberate zero and a
    /// blank field are different states.
    @Test func rejectsABlankPrice() throws {
        let context = try makeInMemoryContext()
        let viewModel = ItemFormViewModel(modelContext: context)
        viewModel.name = "Hand-me-down amp"
        viewModel.categoryPath = "Music/Amps"

        #expect(viewModel.save() == false)
        #expect(viewModel.validationErrors.contains(.priceMissing))
        #expect(try context.fetch(FetchDescriptor<Item>()).isEmpty)
    }

    /// Blank and zero must not collapse into each other: one is an unanswered
    /// required field, the other is an answer.
    @Test func distinguishesABlankPriceFromADeliberateZero() throws {
        let context = try makeInMemoryContext()
        let viewModel = ItemFormViewModel(modelContext: context)
        viewModel.name = "Hand-me-down amp"
        viewModel.categoryPath = "Music/Amps"

        #expect(viewModel.save() == false)

        viewModel.purchasePrice = 0

        #expect(viewModel.save())
        #expect(viewModel.validationErrors.isEmpty)
    }

    /// A gift or a hand-me-down is a real thing to own.
    @Test func acceptsAZeroPrice() throws {
        let context = try makeInMemoryContext()
        let viewModel = ItemFormViewModel(modelContext: context)
        viewModel.name = "Hand-me-down amp"
        viewModel.categoryPath = "Music/Amps"
        viewModel.purchasePrice = 0

        #expect(viewModel.save())
        #expect(viewModel.validationErrors.isEmpty)
    }

    /// 020 G10 (criteria 1, 4): a new form's Bought is not recorded, and it
    /// saves that way — no validation error, nothing to answer first.
    ///
    /// Mutation: add a validation case for a nil `bought` → `save()` returns
    /// false and the error set is not empty.
    @Test func startsWithBoughtNotRecordedAndSavesWithoutIt() throws {
        let container = try makeInMemoryContainer()
        let viewModel = ItemFormViewModel(modelContext: ModelContext(container))
        #expect(viewModel.bought == nil)

        viewModel.name = "Fender Telecaster"
        viewModel.categoryPath = "Music/Guitars"
        viewModel.purchasePrice = 1_299

        #expect(viewModel.save())
        #expect(viewModel.validationErrors.isEmpty)

        let stored = try #require(try ModelContext(container).fetch(FetchDescriptor<Item>()).first)
        #expect(stored.bought == nil)
        #expect(stored.boughtRawValue == nil)
    }

    @Test func reportsEveryValidationFailureAtOnce() throws {
        let context = try makeInMemoryContext()
        let viewModel = ItemFormViewModel(modelContext: context)
        viewModel.purchasePrice = -1

        #expect(viewModel.save() == false)
        #expect(viewModel.validationErrors == [.nameMissing, .categoryMissing, .priceNegative])
    }

    /// Fixing the problem and re-saving must clear the old complaints.
    @Test func clearsValidationErrorsOnASubsequentValidSave() throws {
        let context = try makeInMemoryContext()
        let viewModel = ItemFormViewModel(modelContext: context)

        #expect(viewModel.save() == false)
        #expect(viewModel.validationErrors.isEmpty == false)

        viewModel.name = "Fender Telecaster"
        viewModel.categoryPath = "Music/Guitars"
        viewModel.purchasePrice = 0

        #expect(viewModel.save())
        #expect(viewModel.validationErrors.isEmpty)
    }

    @Test func trimsWhitespaceFromTextFields() throws {
        let context = try makeInMemoryContext()
        let viewModel = ItemFormViewModel(modelContext: context)
        viewModel.name = "  Fender Telecaster  "
        viewModel.categoryPath = "  Music/Guitars  "
        viewModel.purchasePrice = 0

        #expect(viewModel.save())

        let item = try #require(try context.fetch(FetchDescriptor<Item>()).first)
        #expect(item.name == "Fender Telecaster")
        #expect(item.categoryPath == "Music/Guitars")
    }

    /// Blank optional fields are absent, not empty strings — the model uses
    /// `nil` to mean "not provided".
    @Test func storesBlankOptionalFieldsAsNil() throws {
        let context = try makeInMemoryContext()
        let viewModel = ItemFormViewModel(modelContext: context)
        viewModel.name = "Fender Telecaster"
        viewModel.categoryPath = "Music/Guitars"
        viewModel.purchasePrice = 0
        viewModel.serialNumber = "   "
        viewModel.purchaseLocation = ""
        viewModel.conditionNotes = ""
        viewModel.notes = "  "

        #expect(viewModel.save())

        let item = try #require(try context.fetch(FetchDescriptor<Item>()).first)
        #expect(item.serialNumber == nil)
        #expect(item.purchaseLocation == nil)
        #expect(item.conditionNotes == nil)
        #expect(item.notes == nil)
    }

    /// The save-time canonicalization rule from plan.md, reaching through the
    /// form: typing an existing path in different casing reuses the stored one.
    // MARK: - The year field (002 Amendment A, P18)

    /// P18's table. `nil` expects a save with no year; a non-`nil` expects a
    /// save with that year; `.rejected` expects no save at all and the year
    /// error. The bounds are computed from the calendar rather than written
    /// down, so this suite doesn't expire on New Year's Day.
    @Test(arguments: YearCase.all)
    func validatesTheYearField(yearCase: YearCase) throws {
        let context = try makeInMemoryContext()
        let viewModel = ItemFormViewModel(modelContext: context)
        viewModel.name = "Fender Telecaster"
        viewModel.categoryPath = "Music/Guitars"
        viewModel.purchasePrice = 1_299
        viewModel.yearText = yearCase.typed

        let saved = viewModel.save()
        #expect(saved == yearCase.isAccepted)
        #expect(viewModel.validationErrors.contains(.yearInvalid) == !yearCase.isAccepted)

        let items = try context.fetch(FetchDescriptor<Item>())
        if yearCase.isAccepted {
            #expect(items.count == 1)
            #expect(items.first?.year == yearCase.expected)
        } else {
            #expect(items.isEmpty)
        }
    }

    /// The message the form shows, pinned whole — the sentence and the bound
    /// it names, not just "some error".
    @Test func pinsTheYearValidationMessage() throws {
        let context = try makeInMemoryContext()
        let viewModel = ItemFormViewModel(modelContext: context)
        let nextYear = Calendar.current.component(.year, from: .now) + 1

        #expect(viewModel.maximumYear == nextYear)
        #expect(
            MarketCopy.yearValidationError(nextYear: viewModel.maximumYear)
                == "Year should be four digits, 1900 to \(nextYear)."
        )
    }

    @Test func canonicalizesTheCategoryPathOnSave() throws {
        let context = try makeInMemoryContext()
        context.insert(Item(name: "Existing", categoryPath: "Photography/Cameras"))
        try context.save()

        let viewModel = ItemFormViewModel(modelContext: context)
        viewModel.name = "Leica M6"
        viewModel.categoryPath = "photography/cameras"
        viewModel.purchasePrice = 0

        #expect(viewModel.save())

        let saved = try #require(
            try context.fetch(FetchDescriptor<Item>()).first { $0.name == "Leica M6" }
        )
        #expect(saved.categoryPath == "Photography/Cameras")
    }
}

@Suite("ItemFormViewModel — category suggestions")
struct ItemFormViewModelSuggestionTests {
    @Test func startsWithNoSuggestions() throws {
        let context = try makeInMemoryContext()
        #expect(ItemFormViewModel(modelContext: context).categorySuggestions.isEmpty)
    }

    @Test func loadsPathsAlreadyInUseAcrossBothEntities() throws {
        let context = try makeInMemoryContext()
        context.insert(Item(categoryPath: "Photography/Cameras"))
        context.insert(WishlistItem(categoryPath: "Music/Amps"))
        try context.save()

        let viewModel = ItemFormViewModel(modelContext: context)
        viewModel.loadCategorySuggestions()

        #expect(viewModel.categorySuggestions == ["Music/Amps", "Photography/Cameras"])
    }

    @Test func staysEmptyWhenNothingHasACategoryYet() throws {
        let context = try makeInMemoryContext()
        let viewModel = ItemFormViewModel(modelContext: context)

        viewModel.loadCategorySuggestions()

        #expect(viewModel.categorySuggestions.isEmpty)
    }
}

@Suite("ItemFormViewModel — desire-to-keep clamping")
struct ItemFormViewModelClampingTests {
    @Test func defaultsToNeutral() throws {
        let context = try makeInMemoryContext()
        #expect(ItemFormViewModel(modelContext: context).desireToKeep == 3)
    }

    @Test(arguments: [(0, 1), (-7, 1), (1, 1), (3, 3), (5, 5), (6, 5), (99, 5)])
    func clampsToTheValidRange(input: Int, expected: Int) throws {
        let context = try makeInMemoryContext()
        let viewModel = ItemFormViewModel(modelContext: context)

        viewModel.desireToKeep = input

        #expect(viewModel.desireToKeep == expected)
    }

    @Test func persistsTheClampedValueRatherThanTheRawOne() throws {
        let context = try makeInMemoryContext()
        let viewModel = ItemFormViewModel(modelContext: context)
        viewModel.name = "Fender Telecaster"
        viewModel.categoryPath = "Music/Guitars"
        viewModel.purchasePrice = 0
        viewModel.desireToKeep = 42

        #expect(viewModel.save())

        let item = try #require(try context.fetch(FetchDescriptor<Item>()).first)
        #expect(item.desireToKeep == 5)
    }
}

@Suite("ItemFormViewModel — editing")
struct ItemFormViewModelEditTests {
    private func existingItem(in context: ModelContext) throws -> Item {
        let item = Item(
            name: "Fender Telecaster",
            categoryPath: "Music/Guitars/Electric",
            purchasePriceCents: 129_900,
            purchaseDate: Date(timeIntervalSince1970: 1_000),
            serialNumber: "TL-1952",
            currentValueCents: 145_000,
            desireToKeep: 2,
            condition: .good,
            notes: "Neck needs a shim"
        )
        context.insert(item)
        try context.save()
        return item
    }

    @Test func populatesEveryFieldFromTheItem() throws {
        let context = try makeInMemoryContext()
        let item = try existingItem(in: context)

        let viewModel = ItemFormViewModel(modelContext: context, editing: item)

        #expect(viewModel.isEditing)
        #expect(viewModel.name == "Fender Telecaster")
        #expect(viewModel.categoryPath == "Music/Guitars/Electric")
        #expect(viewModel.purchasePrice == Decimal(string: "1299")!)
        #expect(viewModel.serialNumber == "TL-1952")
        #expect(viewModel.currentValue == Decimal(string: "1450")!)
        #expect(viewModel.desireToKeep == 2)
        #expect(viewModel.condition == .good)
        #expect(viewModel.notes == "Neck needs a shim")
    }

    @Test func createModeIsNotEditing() throws {
        let context = try makeInMemoryContext()
        #expect(ItemFormViewModel(modelContext: context).isEditing == false)
    }

    @Test func updatesInPlaceRatherThanInsertingACopy() throws {
        let context = try makeInMemoryContext()
        let item = try existingItem(in: context)

        let viewModel = ItemFormViewModel(modelContext: context, editing: item)
        viewModel.name = "Fender Telecaster '52 Reissue"
        #expect(viewModel.save())

        let items = try context.fetch(FetchDescriptor<Item>())
        #expect(items.count == 1)
        #expect(items.first?.name == "Fender Telecaster '52 Reissue")
    }

    @Test func bumpsUpdatedAt() throws {
        let context = try makeInMemoryContext()
        let item = try existingItem(in: context)
        item.updatedAt = Date(timeIntervalSince1970: 1_000)
        try context.save()

        let viewModel = ItemFormViewModel(modelContext: context, editing: item)
        viewModel.name = "Renamed"
        #expect(viewModel.save())

        #expect(item.updatedAt > Date(timeIntervalSince1970: 1_000))
    }

    /// Editing must not rewrite when the item was originally acquired.
    @Test func leavesCreatedAtAlone() throws {
        let context = try makeInMemoryContext()
        let item = try existingItem(in: context)
        let originalCreatedAt = item.createdAt

        let viewModel = ItemFormViewModel(modelContext: context, editing: item)
        viewModel.name = "Renamed"
        #expect(viewModel.save())

        #expect(item.createdAt == originalCreatedAt)
    }

    /// The year survives the store, not just the object graph: read back on a
    /// *second* context over the same container, which sees only what `save()`
    /// actually wrote.
    @Test func roundTripsTheYearThroughTheStore() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let item = Item(name: "Martin D-18", categoryPath: "Music/Guitars")
        context.insert(item)
        try context.save()

        let viewModel = ItemFormViewModel(modelContext: context, editing: item)
        viewModel.yearText = "1975"
        #expect(viewModel.save())

        let reader = ModelContext(container)
        let stored = try #require(try reader.fetch(FetchDescriptor<Item>()).first)
        #expect(stored.year == 1975)

        // And back out again: an existing year loads into the field, and
        // blanking it clears the model.
        let reopened = ItemFormViewModel(modelContext: context, editing: item)
        #expect(reopened.yearText == "1975")
        reopened.yearText = ""
        #expect(reopened.save())

        let after = ModelContext(container)
        let cleared = try #require(try after.fetch(FetchDescriptor<Item>()).first)
        #expect(cleared.year == nil)
    }

    // MARK: - Bought, and Very Good (020 G10)

    /// 020 G10 (criterion 2): Used picked on the form reaches the store, and
    /// the item's form reopens with it selected. Both read on a *second*
    /// context over the same container — the stored value there, and the
    /// reopened form built on the item refetched there.
    ///
    /// Mutations: `save()` skipping `bought` → the stored leg fails (and the
    /// reopen with it); `populate` skipping `bought` → the reopen leg alone
    /// fails.
    @Test func savesBoughtAndReopensWithItSelected() throws {
        let container = try makeInMemoryContainer()
        let viewModel = ItemFormViewModel(modelContext: ModelContext(container))
        viewModel.name = "Martin D-18"
        viewModel.categoryPath = "Music/Guitars"
        viewModel.purchasePrice = 1_800
        viewModel.bought = .used
        #expect(viewModel.save())

        let reader = ModelContext(container)
        let stored = try #require(try reader.fetch(FetchDescriptor<Item>()).first)
        #expect(stored.bought == .used)

        let reopened = ItemFormViewModel(modelContext: reader, editing: stored)
        #expect(reopened.bought == .used)
    }

    /// 020 G10 (criterion 3): clearing the field on an item that had one and
    /// saving stores it as not recorded. The item starts as Used, so the nil
    /// read back on a second context is a write, never a default left alone.
    ///
    /// Mutation: `save()` skipping `bought` → the item is still Used.
    @Test func clearingBoughtSavesNotRecorded() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let item = Item(name: "Martin D-18", categoryPath: "Music/Guitars", bought: .used)
        context.insert(item)
        try context.save()

        let viewModel = ItemFormViewModel(modelContext: context, editing: item)
        viewModel.bought = nil
        #expect(viewModel.save())
        #expect(viewModel.validationErrors.isEmpty)

        let stored = try #require(try ModelContext(container).fetch(FetchDescriptor<Item>()).first)
        #expect(stored.bought == nil)
        #expect(stored.boughtRawValue == nil)
    }

    /// 020 G10 (criterion 10): Very Good picked on the form saves and reopens
    /// selected — and what reached the store is the pair an older app reads
    /// as Good, `("good", "very good")`, asserted as literals on a second
    /// context.
    ///
    /// The pair is the leg that matters. A form that wrote
    /// `conditionRawValue = condition.rawValue` directly would store
    /// `("very good", nil)`, which this build still reads back as Very Good
    /// (`Condition(rawValue: "very good")` succeeds) while an older app reads
    /// it as an unknown grade — so the read-back alone stays green under
    /// exactly the mistake this guards.
    ///
    /// Mutation: `save()` writing `item.conditionRawValue = condition.rawValue`
    /// in place of `item.condition = condition` → both pair assertions fail,
    /// the reopen stays green.
    @Test func veryGoodSavesAsGoodPlusARefinementAndReopensSelected() throws {
        let container = try makeInMemoryContainer()
        let viewModel = ItemFormViewModel(modelContext: ModelContext(container))
        viewModel.name = "Martin D-18"
        viewModel.categoryPath = "Music/Guitars"
        viewModel.purchasePrice = 1_800
        viewModel.condition = .veryGood
        #expect(viewModel.save())

        let reader = ModelContext(container)
        let stored = try #require(try reader.fetch(FetchDescriptor<Item>()).first)
        #expect(stored.conditionRawValue == "good")
        #expect(stored.conditionRefinement == "very good")

        let reopened = ItemFormViewModel(modelContext: reader, editing: stored)
        #expect(reopened.condition == .veryGood)
    }

    /// 021 G1 (criterion 17): an edit saved through the form leaves the Trove
    /// ID as it was. Read on a second context, with the new name asserted
    /// beside it so the edit is known to have reached the store.
    ///
    /// Mutation: `item.id = UUID()` in `save()` → the stored code differs.
    @Test func anEditLeavesTheTroveIDAsItWas() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let code = UUID(uuidString: "6F1C2A4E-0B7D-4E21-9C3A-5D8E7F102A11")!
        let item = Item(name: "Martin D-18", categoryPath: "Music/Guitars")
        item.id = code
        context.insert(item)
        try context.save()

        let viewModel = ItemFormViewModel(modelContext: context, editing: item)
        viewModel.name = "Martin D-18 (1975)"
        #expect(viewModel.save())

        let stored = try ModelContext(container).fetch(FetchDescriptor<Item>())
        #expect(stored.map(\.name) == ["Martin D-18 (1975)"])
        #expect(stored.map(\.id) == [code])
    }

    @Test func canClearAnOptionalFieldByBlankingIt() throws {
        let context = try makeInMemoryContext()
        let item = try existingItem(in: context)

        let viewModel = ItemFormViewModel(modelContext: context, editing: item)
        viewModel.serialNumber = ""
        viewModel.currentValue = nil
        #expect(viewModel.save())

        #expect(item.serialNumber == nil)
        #expect(item.currentValueCents == nil)
    }
}

/// 11:00 UTC, this many days after 2026-03-10. The form records the day where
/// the device is, and at this hour that is the same day from UTC-11 to UTC+12.
nonisolated private func at(day: Int) -> Date {
    Date(timeIntervalSince1970: 1_773_140_400 + Double(day * 86_400))
}

/// A history entry as the tests compare it.
nonisolated private struct Recorded: Equatable {
    let cents: Int?
    let day: String

    init(_ cents: Int?, _ day: String) { (self.cents, self.day) = (cents, day) }
}

/// Every entry in the store, read on a context of its own, oldest first. Counts
/// entries that belong to no item too, so one left behind is seen.
private func storedEntries(in container: ModelContainer) throws -> [ValueEntry] {
    try ModelContext(container).fetch(FetchDescriptor<ValueEntry>())
        .sorted { ($0.day, $0.setAt) < ($1.day, $1.setAt) }
}

private func storedHistory(in container: ModelContainer) throws -> [Recorded] {
    try storedEntries(in: container).map { Recorded($0.valueCents, $0.day) }
}

/// Stores an item worth 400 cents, last edited two days before 2026-03-10, and
/// returns it fetched on a context of its own, so nothing on it is loaded: the
/// state an edit in the app starts from.
private func fetchedItem(
    in container: ModelContainer, withHistory: Bool = true, photos: [Photo] = [],
    alsoStoring more: (ModelContext, Item) -> Void = { _, _ in }
) throws -> (context: ModelContext, item: Item) {
    let setup = ModelContext(container)
    let made = Item(name: "Telecaster", categoryPath: "Music/Guitars", currentValueCents: 400)
    setup.insert(made)
    made.updatedAt = at(day: -2)
    made.photos = photos
    try setValueHistory(
        withHistory ? [ValueEntry(valueCents: 400, day: "2026-03-08", setAt: at(day: -2))] : [],
        of: made)
    more(setup, made)
    try setup.save()

    let context = ModelContext(container)
    return (context, try #require(try context.fetch(FetchDescriptor<Item>()).first))
}

/// 016 criteria 1, 4, 5 and 6, through the form.
@Suite("ItemFormViewModel — value history")
struct ItemFormViewModelValueHistoryTests {
    /// Opens the form on `item`, changes the value and saves.
    private func setValue(_ value: Decimal?, of item: Item, in context: ModelContext, at now: Date) {
        let form = ItemFormViewModel(modelContext: context, editing: item, now: { now })
        form.currentValue = value
        #expect(form.save())
    }

    @Test func aNewValueAddsOneEntryAndLeavesTheEarlierOne() throws {
        let container = try makeInMemoryContainer()
        let (context, item) = try fetchedItem(in: container)
        let earlier = try #require(try storedEntries(in: container).first)

        setValue(5, of: item, in: context, at: at(day: 0))

        #expect(try storedHistory(in: container)
            == [Recorded(400, "2026-03-08"), Recorded(500, "2026-03-10")])
        let kept = try #require(try storedEntries(in: container).first)
        #expect(kept.id == earlier.id)
        #expect(kept.setAt == at(day: -2))
    }

    @Test func savingWithTheValueUnchangedAddsNothing() throws {
        let container = try makeInMemoryContainer()
        let (context, item) = try fetchedItem(in: container)

        let form = ItemFormViewModel(modelContext: context, editing: item, now: { at(day: 0) })
        form.name = "Renamed"
        #expect(form.save())

        let stored = try #require(try ModelContext(container).fetch(FetchDescriptor<Item>()).first)
        #expect(stored.name == "Renamed")
        #expect(stored.updatedAt == at(day: 0))
        #expect(try storedHistory(in: container) == [Recorded(400, "2026-03-08")])
    }

    @Test func twoChangesInOneDayLeaveTheLaterValue() throws {
        let container = try makeInMemoryContainer()
        let (context, item) = try fetchedItem(in: container)

        setValue(5, of: item, in: context, at: at(day: 0))
        setValue(6, of: item, in: context, at: at(day: 0).addingTimeInterval(60))

        #expect(try storedHistory(in: container)
            == [Recorded(400, "2026-03-08"), Recorded(600, "2026-03-10")])
    }

    @Test func clearingTheValueIsRecordedAndALaterValueIsANewEntry() throws {
        let container = try makeInMemoryContainer()
        let (context, item) = try fetchedItem(in: container)

        setValue(nil, of: item, in: context, at: at(day: 0))
        #expect(try storedHistory(in: container)
            == [Recorded(400, "2026-03-08"), Recorded(nil, "2026-03-10")])

        setValue(7, of: item, in: context, at: at(day: 3))
        #expect(try storedHistory(in: container)
            == [Recorded(400, "2026-03-08"), Recorded(nil, "2026-03-10"), Recorded(700, "2026-03-13")])
    }

    /// 016 G6: the entry and `updatedAt` come from one reading of the clock,
    /// which moves on 5 s each time it is read. The starting instant has a
    /// fraction, so the rounding is seen too.
    @Test(arguments: [true, false])
    func theEntryIsSetAtTheInstantTheItemIsStamped(editing: Bool) throws {
        let container = try makeInMemoryContainer()
        let existing = editing ? try fetchedItem(in: container) : nil
        var reading = at(day: 0).addingTimeInterval(0.75)
        let form = ItemFormViewModel(
            modelContext: existing?.context ?? ModelContext(container), editing: existing?.item,
            now: { defer { reading += 5 }; return reading })
        form.name = "Telecaster"
        form.categoryPath = "Music/Guitars"
        form.purchasePrice = 1
        form.currentValue = 5
        #expect(form.save())

        let stored = try #require(try ModelContext(container).fetch(FetchDescriptor<Item>()).first)
        let entry = try #require(try storedEntries(in: container).last)
        #expect(entry.valueCents == 500)
        #expect(entry.day == "2026-03-10")
        #expect(stored.updatedAt == at(day: 0).addingTimeInterval(0.75))
        #expect(entry.setAt == at(day: 0))
    }

    /// 016 G6: an item from before the history existed. Its old value is
    /// recorded at its last edit, which `updatedAt` must still hold by then.
    @Test func anItemWithNoHistoryRecordsItsOldValueAtItsLastEdit() throws {
        let container = try makeInMemoryContainer()
        let (context, item) = try fetchedItem(in: container, withHistory: false)

        setValue(5, of: item, in: context, at: at(day: 0))

        #expect(try storedHistory(in: container)
            == [Recorded(400, "2026-03-08"), Recorded(500, "2026-03-10")])
        #expect(try storedEntries(in: container).map(\.setAt) == [at(day: -2), at(day: 0)])
    }
}

/// `025` G44: what a Save refused for its fields leaves for the form to show.
@Suite("ItemFormViewModel — refused fields")
struct ItemFormViewModelRefusedFieldsTests {
    private final class AnnouncerSpy: Announcer {
        private(set) var sentences: [String] = []
        func announce(_ sentence: String) { sentences.append(sentence) }
    }

    private let announcer = AnnouncerSpy()

    private func form(editing item: Item? = nil) throws -> ItemFormViewModel {
        let context = try makeInMemoryContext()
        if let item { context.insert(item) }
        return ItemFormViewModel(modelContext: context, editing: item, announcer: announcer)
    }

    /// Everything that can be refused, refused.
    private func wrongForm() throws -> ItemFormViewModel {
        let form = try form()
        form.purchasePrice = -1
        form.currentValue = -1
        form.yearText = "12"
        #expect(form.refusedFields.isEmpty && form.refusal == nil, "marked before Save")
        #expect(!form.save())
        return form
    }

    /// Its mutations: a mark cleared by any change → red; none cleared → red,
    /// all five; the errors cleared with the marks → red.
    @Test(arguments: ItemFormViewModel.Field.allCases)
    func aChangeClearsTheMarkOfItsOwnFieldAlone(field: ItemFormViewModel.Field) throws {
        let form = try wrongForm()
        let sentence = form.refusalSentence
        #expect(form.refusedFields == Set(ItemFormViewModel.Field.allCases))

        switch field {
        case .name: form.name = "L"
        case .category: form.categoryPath = "P"
        case .price: form.purchasePrice = -12
        case .currentValue: form.currentValue = -12
        case .year: form.yearText = "120"
        }
        #expect(form.refusedFields == Set(ItemFormViewModel.Field.allCases).subtracting([field]))
        #expect(form.refusalSentence == sentence && form.refusal?.first == .name, "the sentence stays while the person types")
    }

    /// Writing back what a field already holds isn't a change: the system does
    /// it when a money field loses the focus. Its mutation: the comparison
    /// dropped from one of them → red.
    @Test func theSameTextAgainChangesNothing() throws {
        let form = try wrongForm()
        form.name += ""
        form.categoryPath += ""
        form.yearText += ""
        form.purchasePrice = -1
        form.currentValue = -1
        #expect(form.refusedFields.count == 5)
    }

    /// Each field is first once the ones above it are right. Its mutations: the
    /// order of any two fields swapped → red; More details opened for every
    /// refusal, or for none → red.
    @Test func theFirstRefusedFieldIsTheOneHighestOnTheForm() throws {
        let form = try wrongForm()
        let fixes: [(ItemFormViewModel.Field, () -> Void)] = [
            (.name, { form.name = "Leica M6" }), (.category, { form.categoryPath = "Photography" }),
            (.price, { form.purchasePrice = 1 }), (.currentValue, { form.currentValue = 1 }), (.year, { form.yearText = "1984" }),
        ]
        for (field, fix) in fixes {
            #expect(form.refusal?.first == field)
            #expect(form.showsMoreDetails, "\(field): More details hides a field that was refused")
            form.showsMoreDetails = false
            fix()
            #expect(form.save() == (field == .year))
        }
        #expect(form.refusal == nil && form.refusedFields.isEmpty && !form.showsMoreDetails)
    }

    @Test func moreDetailsStaysClosedWhenNothingInItIsRefused() throws {
        let form = try form()
        #expect(!form.save())
        #expect(!form.showsMoreDetails)
        #expect(try self.form(editing: Item(name: "Leica M6")).showsMoreDetails, "an item being edited has it open")
    }

    /// G52 (`025` plan §14 D13): a price or a value that can't be read refuses
    /// the Save, and changes nothing that is stored. Corrected, it saves.
    ///
    /// Its mutations: either one's unreadable case not refused → red, that one;
    /// `priceUnreadable` said as "a price" → red.
    @Test(arguments: [ItemFormViewModel.Field.price, .currentValue])
    func anAmountThatCantBeReadRefusesTheSave(field: ItemFormViewModel.Field) throws {
        let item = Item(name: "Leica M6", categoryPath: "Photography", purchasePriceCents: 290_000, currentValueCents: 345_000)
        let form = try form(editing: item)
        func type(_ entry: MoneyEntry) {
            if field == .price { form.priceEntry = entry } else { form.currentValueEntry = entry }
        }

        type(.unreadable("abc"))
        #expect(!form.save())
        #expect(form.refusedFields == [field] && form.refusal?.first == field)
        #expect(form.refusalSentence == (field == .price ? "Needs a price in numbers only" : "Needs a value in numbers only"))
        #expect(announcer.sentences == [form.refusalSentence])
        #expect(item.purchasePriceCents == 290_000 && item.currentValueCents == 345_000)
        #expect((field == .price ? form.priceEntry : form.currentValueEntry) == .unreadable("abc"), "the text is gone")

        type(.unreadable("abcd"))
        #expect(form.refusedFields.isEmpty, "the text changed, and the field is still marked")
        type(.amount(1_200))
        #expect(form.save())
        #expect((field == .price ? item.purchasePriceCents : item.currentValueCents) == 120_000)
        #expect(announcer.sentences.count == 1)
    }

    /// Empty still means no value, and it still takes one away. Its mutation:
    /// nil refused for Current value → red.
    @Test func anEmptyValueSavesAsNone() throws {
        let item = Item(name: "Leica M6", categoryPath: "Photography", purchasePriceCents: 290_000, currentValueCents: 345_000)
        let form = try form(editing: item)
        form.currentValueEntry = nil
        #expect(form.save())
        #expect(item.currentValueCents == nil)
    }

    /// The form scrolls and VoiceOver speaks on every refusal, the same one
    /// twice too. Its mutations: no number in the refusal → red; nothing
    /// announced → red.
    @Test func everyRefusalIsNewsAndIsSaidOnce() throws {
        let form = try form()
        form.name = "Leica M6"
        form.categoryPath = "Photography"
        #expect(!form.save())
        let first = try #require(form.refusal)
        #expect(!form.save())
        #expect(form.refusal != first && form.refusal?.first == .price)
        #expect(announcer.sentences == ["Needs a price", "Needs a price"])

        form.purchasePrice = 1
        #expect(form.save())
        #expect(announcer.sentences.count == 2, "a Save that went through said something")
    }
}

/// 016 G8 (criterion 14): a save the store refuses, and the retry.
@Suite("ItemFormViewModel — a refused save")
struct ItemFormViewModelRefusedSaveTests {
    private struct Refused: LocalizedError {
        var errorDescription: String? { "The store refused" }
    }

    /// Refuses the first save and makes the rest.
    private func refusingOnce() -> (ModelContext) throws -> Void {
        var refused = false
        return { context in
            guard refused else {
                refused = true
                throw Refused()
            }
            try context.save()
        }
    }

    private func photo(_ byte: UInt8, position: Int = 0, id: UUID = UUID()) -> Photo {
        let photo = Photo(imageData: Data([byte]), source: .device, sortOrder: position)
        photo.id = id
        return photo
    }

    /// What an item's photos show, in order.
    private func shown(_ photos: [Photo]?) -> [Data] {
        PhotoSelection.inDisplayOrder(photos ?? []).map(\.imageData)
    }

    /// A single link comes first and is required: one never loaded reads as nil
    /// after a rollback, where a list never loaded stops the process.
    private func expectEveryLink(on item: Item, photos: [UInt8], history: [Recorded]) throws {
        try #require(item.soldTowardWishlistItem?.name == "Sold toward")
        try #require(item.boughtFromWishlistItem?.name == "Bought from")
        #expect(shown(item.photos) == photos.map { Data([$0]) })
        #expect(item.plannedForWishlistItems?.map(\.name) == ["Planned for"])
        #expect((item.valueHistory ?? []).map { Recorded($0.valueCents, $0.day) }
            .sorted { $0.day < $1.day } == history)
    }

    @Test func aNewItemLeavesNothingAndARetryStoresItOnce() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let form = ItemFormViewModel(
            modelContext: context, now: { at(day: 0) }, saveContext: refusingOnce())
        form.name = "Telecaster"
        form.categoryPath = "Music/Guitars"
        form.purchasePrice = 1
        form.currentValue = 5
        form.photos = PhotoSelection.appending([Data([1]), Data([2])], to: form.photos)

        #expect(form.save() == false)
        #expect(form.refusalSentence == "Couldn't save. Nothing was changed. The store refused")
        #expect(!context.hasChanges)
        #expect(form.name == "Telecaster")
        #expect(shown(form.photos) == [Data([1]), Data([2])])
        // Saved, so anything the rollback missed would reach the store.
        try context.save()
        let between = ModelContext(container)
        #expect(try between.fetchCount(FetchDescriptor<Item>()) == 0)
        #expect(try between.fetchCount(FetchDescriptor<ValueEntry>()) == 0)
        #expect(try between.fetchCount(FetchDescriptor<Photo>()) == 0)

        #expect(form.save())
        #expect(form.refusalSentence == nil)
        let after = ModelContext(container)
        let items = try after.fetch(FetchDescriptor<Item>())
        #expect(items.map(\.name) == ["Telecaster"])
        #expect(items.first?.currentValueCents == 500)
        #expect(items.first?.valueHistory?.count == 1)
        #expect(shown(items.first?.photos) == [Data([1]), Data([2])])
        #expect(try storedHistory(in: container) == [Recorded(500, "2026-03-10")])
        #expect(try after.fetchCount(FetchDescriptor<Photo>()) == 2)
    }

    /// The name changes before the value does, on an item just fetched: without
    /// the form's own `loadRelationships()`, the two single links read as nil
    /// after the rollback. (Where the change replaces an entry of the same day,
    /// `rollback()` stops the process instead.)
    @Test func anEditedItemIsAsStoredAndCanBeSavedAgain() throws {
        let container = try makeInMemoryContainer()
        let (context, item) = try fetchedItem(
            in: container, photos: [photo(1, position: 0), photo(2, position: 1)]
        ) { setup, made in
            let planned = WishlistItem(name: "Planned for")
            let toward = WishlistItem(name: "Sold toward")
            let from = WishlistItem(name: "Bought from")
            for wish in [planned, toward, from] { setup.insert(wish) }
            planned.plannedSaleItems = [made]
            made.soldTowardWishlistItem = toward
            from.boughtItem = made
        }
        let form = ItemFormViewModel(
            modelContext: context, editing: item, now: { at(day: 0) }, saveContext: refusingOnce())
        form.name = "Renamed"
        form.currentValue = 5
        form.photos = PhotoSelection.removing(try #require(form.photos.first), from: form.photos)

        #expect(form.save() == false)
        #expect(form.refusalSentence == "Couldn't save. Nothing was changed. The store refused")
        #expect(!context.hasChanges)
        try expectEveryLink(on: item, photos: [1, 2], history: [Recorded(400, "2026-03-08")])
        #expect(item.name == "Telecaster")
        #expect(item.currentValueCents == 400)
        #expect(item.updatedAt == at(day: -2))
        #expect(form.name == "Renamed")
        #expect(form.currentValue == 5)
        #expect(shown(form.photos) == [Data([2])])

        #expect(form.save())
        let after = ModelContext(container)
        let items = try after.fetch(FetchDescriptor<Item>())
        #expect(items.map(\.name) == ["Renamed"])
        let history = [Recorded(400, "2026-03-08"), Recorded(500, "2026-03-10")]
        try expectEveryLink(on: try #require(items.first), photos: [2], history: history)
        #expect(items.first?.currentValueCents == 500)
        #expect(try storedHistory(in: container) == history)
        #expect(try after.fetchCount(FetchDescriptor<Photo>()) == 1)
    }

    /// The rollback puts the kept photo back to its stored position, 1, which is
    /// the added photo's too. The ids make that tie sort the wrong way round.
    @Test func photosKeepTheirOrderThroughARetry() throws {
        let container = try makeInMemoryContainer()
        let last = UUID(uuidString: "FFFFFFFF-0000-4000-8000-000000000000")!
        let first = UUID(uuidString: "00000000-0000-4000-8000-000000000000")!
        let (context, item) = try fetchedItem(
            in: container, photos: [photo(1, position: 0), photo(2, position: 1, id: last)])
        let form = ItemFormViewModel(
            modelContext: context, editing: item, now: { at(day: 0) }, saveContext: refusingOnce())
        form.photos = PhotoSelection.removing(try #require(form.photos.first), from: form.photos)
        form.photos = PhotoSelection.appending([Data([3])], to: form.photos)
        form.photos.last?.id = first
        try #require(shown(form.photos) == [Data([2]), Data([3])])

        #expect(form.save() == false)
        #expect(form.save())

        let after = ModelContext(container)
        let stored = try #require(try after.fetch(FetchDescriptor<Item>()).first)
        #expect(shown(stored.photos) == [Data([2]), Data([3])])
        #expect(stored.photos?.map(\.sortOrder).sorted() == [0, 1])
        #expect(try after.fetchCount(FetchDescriptor<Photo>()) == 2)
    }

    /// The store returns photos in no particular order, and `save()` numbers
    /// them in the order the form holds.
    @Test func anEditOfAnotherFieldLeavesThePhotosInOrder() throws {
        let container = try makeInMemoryContainer()
        let (context, item) = try fetchedItem(
            in: container, photos: (0..<8).reversed().map { photo(UInt8($0), position: $0) })

        let form = ItemFormViewModel(modelContext: context, editing: item)
        form.name = "Renamed"
        #expect(form.save())

        let stored = try #require(try ModelContext(container).fetch(FetchDescriptor<Item>()).first)
        #expect(stored.name == "Renamed")
        #expect(shown(stored.photos) == (0..<8).map { Data([UInt8($0)]) })
    }

    /// A photo saved again is sent to the person's other devices again.
    @Test func anEditOfAnotherFieldDoesNotSaveThePhotosAgain() throws {
        let container = try makeInMemoryContainer()
        let (context, item) = try fetchedItem(
            in: container, photos: [photo(1, position: 0), photo(2, position: 1)])
        var changed: [any PersistentModel] = []
        let form = ItemFormViewModel(modelContext: context, editing: item, saveContext: { context in
            changed = context.changedModelsArray
            try context.save()
        })
        form.name = "Renamed"
        #expect(form.save())

        #expect(changed.contains { $0 is Item }, "the list can't see a change")
        #expect(!changed.contains { $0 is Photo })
    }
}

@Suite("ItemFormViewModel — money conversion")
struct ItemFormViewModelMoneyTests {
    @Test(arguments: [
        ("0", 0),
        ("0.01", 1),
        ("1299", 129_900),
        ("1299.99", 129_999),
        ("0.5", 50),
    ])
    func convertsDecimalAmountsToCents(input: String, expected: Int) {
        #expect(Money.cents(from: Decimal(string: input)!) == expected)
    }

    /// A third decimal place rounds to the nearest cent rather than truncating.
    @Test(arguments: [("1.005", 101), ("1.004", 100), ("1.006", 101)])
    func roundsSubCentAmounts(input: String, expected: Int) {
        #expect(Money.cents(from: Decimal(string: input)!) == expected)
    }

    @Test func centsRoundTripBackToTheSameAmount() {
        let amount = Decimal(string: "1299.99")!
        let cents = Money.cents(from: amount)
        #expect(Money.amount(fromCents: cents) == amount)
    }
}

/// One row of P18's table, shared by the item and wishlist form suites: the
/// two fields validate the year identically, and a second copy of the table
/// is a second thing to keep in step.
/// `nonisolated` because `@Test(arguments:)` evaluates its arguments outside
/// the main actor, and this target's default isolation is `MainActor` — the
/// same reason `MarketCopy` is declared that way.
nonisolated struct YearCase: CustomStringConvertible, Sendable {
    let typed: String
    /// The year expected in the store, or `nil` for "saves with no year".
    let expected: Int?
    let isAccepted: Bool

    static var all: [YearCase] {
        let nextYear = Calendar.current.component(.year, from: .now) + 1
        return [
            YearCase(typed: "", expected: nil, isAccepted: true),
            YearCase(typed: "  ", expected: nil, isAccepted: true),
            YearCase(typed: "1975", expected: 1975, isAccepted: true),
            YearCase(typed: "1900", expected: 1900, isAccepted: true),
            YearCase(typed: String(nextYear), expected: nextYear, isAccepted: true),
            YearCase(typed: "75", expected: nil, isAccepted: false),
            YearCase(typed: "abc", expected: nil, isAccepted: false),
            YearCase(typed: "1899", expected: nil, isAccepted: false),
            // Five digits, and in range once parsed — the row that makes the
            // four-digit rule falsifiable on its own. "75" is caught by the
            // lower bound, so it can't stand in for this.
            YearCase(typed: "01975", expected: nil, isAccepted: false),
            YearCase(typed: String(nextYear + 1), expected: nil, isAccepted: false),
        ]
    }

    var description: String { typed.isEmpty ? "(blank)" : typed }
}
