import Foundation
import SwiftData
import Synchronization
import Testing
@testable import Trove

/// 11:00 UTC, this many days after 2026-03-10. The app records the day where the
/// device is, and at this hour that is the same day from UTC-11 to UTC+12.
nonisolated private func at(day: Int) -> Date {
    Date(timeIntervalSince1970: 1_773_140_400 + Double(day * 86_400))
}

/// A history entry as the tests compare it.
nonisolated private struct Recorded: Equatable, CustomStringConvertible {
    let id: UUID
    let cents: Int?
    let day: String
    let setAt: Date

    var description: String {
        "\(cents.map(String.init) ?? "no value") on \(day), set \(setAt.formatted(.iso8601))"
    }
}

/// A clock that moves on 5 s each time it is read, so two readings differ. It
/// starts on a fraction of a second, so rounding down is seen too.
private final class MovingClock {
    private(set) var reading = at(day: 0).addingTimeInterval(0.75)
    func now() -> Date { defer { reading += 5 }; return reading }
}

private func wholeSecond(_ date: Date) -> Date {
    Date(timeIntervalSinceReferenceDate: date.timeIntervalSinceReferenceDate.rounded(.down))
}

/// An item's stored history, on a context of its own, oldest first.
private func storedHistory(of name: String, in container: ModelContainer) throws -> [Recorded] {
    let context = ModelContext(container)
    let items = try context.fetch(FetchDescriptor<Item>(predicate: #Predicate { $0.name == name }))
    try #require(items.count == 1, "one item named \(name)")
    return (items[0].valueHistory ?? [])
        .map { Recorded(id: $0.id, cents: $0.valueCents, day: $0.day, setAt: $0.setAt) }
        .sorted { ($0.day, $0.setAt) < ($1.day, $1.setAt) }
}

private func storedItem(_ name: String, in container: ModelContainer) throws -> Item {
    let found = try ModelContext(container)
        .fetch(FetchDescriptor<Item>(predicate: #Predicate { $0.name == name }))
    try #require(found.count == 1, "one item named \(name)")
    return found[0]
}

/// Counts entries that belong to no item too, so one left behind is seen.
private func entryCount(in container: ModelContainer) throws -> Int {
    try ModelContext(container).fetchCount(FetchDescriptor<ValueEntry>())
}

/// Stores an item worth 400 cents, last edited two days before 2026-03-10.
@discardableResult
private func insertItem(
    _ name: String = "Telecaster", withHistory: Bool = true, in context: ModelContext
) throws -> Item {
    let item = Item(
        name: name, categoryPath: "Music/Guitars", purchasePriceCents: 350, purchaseDate: at(day: -500),
        currentValueCents: 400, reverbProductID: 126_161)
    context.insert(item)
    item.updatedAt = at(day: -2)
    try setValueHistory(
        withHistory
            ? [
                ValueEntry(valueCents: 300, day: "2026-03-01", setAt: at(day: -9)),
                ValueEntry(valueCents: 400, day: "2026-03-08", setAt: at(day: -2)),
            ]
            : [],
        of: item)
    try context.save()
    return item
}

/// 016 G6 (criteria 2, 3, 10 and 11): what each path that isn't the item form
/// leaves in the history. The form's own are in `ItemFormViewModelTests`.
@Suite("Recording a value from each path")
struct ValueRecordingTests {
    // MARK: - The Reverb slider

    /// 016 criterion 2. One reading of the clock for the entry and `updatedAt`;
    /// and with no history yet, the old value is recorded at the last edit, which
    /// `updatedAt` must still hold when the value is written.
    @Test(arguments: [true, false])
    func theSliderRecordsTheValueAtTheInstantTheItemIsStamped(withHistory: Bool) throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let item = try insertItem(withHistory: withHistory, in: context)
        try MarketLocalStore.record(
            .figure(MarketFigure(
                medianCents: 50_000, lowCents: 40_000, highCents: 60_000, count: 12,
                fetchedAt: at(day: 0), isTruncated: false, yearScope: .any)),
            product: MarketProduct(
                id: 126_161, slug: "telecaster", title: "Telecaster", usedLowCents: 40_000, usedTotal: 12,
                listingsURL: URL(string: "https://api.reverb.com/api/listings/all")!),
            for: MarketSubjectKey(subjectID: item.id, kind: .owned), in: context)
        try context.save()
        let before = try storedHistory(of: "Telecaster", in: container)

        let clock = MovingClock()
        let viewModel = ItemDetailViewModel(
            modelContext: ModelContext(container), itemID: item.id, marketService: MarketServiceSpy(),
            now: clock.now)
        viewModel.load()
        #expect(viewModel.adopt(cents: 50_000))

        let stored = try storedItem("Telecaster", in: container)
        #expect(stored.currentValueCents == 50_000)
        try expectAChange(to: 50_000, after: before, stampedAt: stored.updatedAt, in: container)
    }

    // MARK: - Imports

    /// 016 criterion 3, for a row that matches a stored item.
    @Test(arguments: [true, false])
    func anImportThatChangesTheValueRecordsItAtTheInstantTheItemIsStamped(withHistory: Bool) async throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let item = try insertItem(withHistory: withHistory, in: context)
        let before = try storedHistory(of: "Telecaster", in: container)

        let sheet = try sheet([exported(item, changing: ["Current Value": "5.00", "Notes": "Refretted"])])
        try await importSheet(sheet, into: ModelContext(container))

        let stored = try storedItem("Telecaster", in: container)
        #expect(stored.currentValueCents == 500)
        #expect(stored.notes == "Refretted")
        try expectAChange(to: 500, after: before, stampedAt: stored.updatedAt, in: container)
    }

    /// 016 criterion 3's other half. With no history, still nothing: starting one
    /// is the launch catch-up's job, not an import's.
    @Test(arguments: [true, false])
    func anImportThatLeavesTheValueAddsNothing(withHistory: Bool) async throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let item = try insertItem(withHistory: withHistory, in: context)
        let before = try storedHistory(of: "Telecaster", in: container)

        let sheet = try sheet([exported(item, changing: ["Notes": "Refretted"])])
        try await importSheet(sheet, into: ModelContext(container))

        #expect(try storedItem("Telecaster", in: container).notes == "Refretted")
        #expect(try storedHistory(of: "Telecaster", in: container) == before)
        #expect(try entryCount(in: container) == before.count)
    }

    /// 016 criterion 10. A row added already sold starts on the day it is added
    /// too, not on its sale date (plan R5).
    @Test func anItemAnImportAddsStartsOnTheDayItIsAdded() async throws {
        let container = try makeInMemoryContainer()
        let sheet = try sheet([
            ["Name": "Valued", "Current Value": "5.00"],
            ["Name": "Not valued"],
            ["Name": "Sold", "Current Value": "7.00", "Sold Date": "2025-08-02", "Sale Price": "6.00"],
        ])
        try await importSheet(sheet, into: ModelContext(container))

        try expectOneEntry(of: 500, on: "Valued", in: container)
        #expect(try storedHistory(of: "Not valued", in: container).isEmpty)
        #expect(try storedItem("Sold", in: container).soldDate != nil)
        try expectOneEntry(of: 700, on: "Sold", in: container)
    }

    // MARK: - New items, purchases and copies

    /// 016 criterion 10: the price paid, from the purchase date, whether that is
    /// before the day it is recorded or after it. The dates are the device's own,
    /// as the sheet's are, one at each end of a day: read in UTC, one of them
    /// falls on another day wherever the device isn't in UTC.
    @Test(arguments: [(2025, 2, 3, 23, "2025-02-03"), (2096, 3, 30, 0, "2096-03-30")])
    func aPurchaseCountsFromItsPurchaseDate(
        year: Int, month: Int, dayOfMonth: Int, hour: Int, day: String
    ) throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let purchasedOn = try #require(calendar.date(from: DateComponents(
            year: year, month: month, day: dayOfMonth, hour: hour, minute: 30)))
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let wanted = WishlistItem(name: "Vox AC15", categoryPath: "Music/Amps", estimatedCostCents: 90_000)
        context.insert(wanted)
        try context.save()

        try WishlistPurchaseStore.markBought(
            wanted,
            purchase: Purchase(date: purchasedOn, priceCents: 70_000, condition: .good),
            at: at(day: 0), in: context)
        try context.save()

        let bought = try storedItem("Vox AC15", in: container)
        let history = try storedHistory(of: "Vox AC15", in: container)
        #expect(history.map(\.cents) == [70_000])
        #expect(history.first?.day == day)
        // Set when it was recorded, which the day alone doesn't say.
        #expect(history.first?.setAt == wholeSecond(bought.updatedAt))
        #expect(try entryCount(in: container) == 1)
    }

    /// 016 criterion 10: a copy starts its own history, with the value it has now.
    @Test func aCopyStartsAHistoryOfItsOwn() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let original = try insertItem(in: context)
        let before = try storedHistory(of: "Telecaster", in: container)

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.load()
        viewModel.duplicate(id: original.id)
        let copy = try #require(viewModel.items.first { $0.id != original.id })
        copy.name = "The copy"
        try context.save()

        try expectOneEntry(of: 400, on: "The copy", in: container)
        #expect(try storedHistory(of: "Telecaster", in: container) == before)
        #expect(try entryCount(in: container) == before.count + 1)
    }

    // MARK: - Sales

    /// 016 criterion 11. Checked after each step, so one that adds an entry the
    /// next one removes is seen.
    @Test func aSaleAnEditedSaleAndAReturnLeaveTheHistoryAsItWas() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let item = try insertItem(in: context)
        let before = try storedHistory(of: "Telecaster", in: container)
        func expectUnchanged() throws {
            try context.save()
            #expect(try storedHistory(of: "Telecaster", in: container) == before)
            #expect(try storedItem("Telecaster", in: container).currentValueCents == 400)
            #expect(try entryCount(in: container) == before.count)
        }

        try ItemSaleStore.markSold(
            item, sale: Sale(date: at(day: -30), priceCents: 350), toward: nil, at: at(day: 0), in: context)
        try expectUnchanged()
        try #require(try storedItem("Telecaster", in: container).soldDate == at(day: -30))

        ItemSaleStore.editSale(item, sale: Sale(date: at(day: -20), priceCents: 360), at: at(day: 1))
        try expectUnchanged()
        try #require(try storedItem("Telecaster", in: container).soldDate == at(day: -20))

        ItemSaleStore.returnToCollection(item, at: at(day: 2))
        try expectUnchanged()
        try #require(try storedItem("Telecaster", in: container).soldDate == nil)
    }

    // MARK: - Helpers

    /// `Telecaster` has what it had, or its old value at its last edit if it had
    /// nothing, and then `cents` today, set when `updatedAt` says.
    private func expectAChange(
        to cents: Int, after before: [Recorded], stampedAt updatedAt: Date, in container: ModelContainer,
        sourceLocation: SourceLocation = #_sourceLocation
    ) throws {
        let history = try storedHistory(of: "Telecaster", in: container)
        if before.isEmpty {
            let first = try #require(history.first, sourceLocation: sourceLocation)
            #expect(first.cents == 400, sourceLocation: sourceLocation)
            #expect(first.day == "2026-03-08", sourceLocation: sourceLocation)
            #expect(first.setAt == at(day: -2), sourceLocation: sourceLocation)
            #expect(history.count == 2, sourceLocation: sourceLocation)
        } else {
            #expect(Array(history.dropLast()) == before, sourceLocation: sourceLocation)
        }
        #expect(history.last?.cents == cents, sourceLocation: sourceLocation)
        #expect(history.last?.day == "2026-03-10", sourceLocation: sourceLocation)
        #expect(history.last?.setAt == wholeSecond(updatedAt), sourceLocation: sourceLocation)
        // The moving clock's fraction, so the rounding above did something.
        #expect(updatedAt != wholeSecond(updatedAt), sourceLocation: sourceLocation)
        #expect(try entryCount(in: container) == history.count, sourceLocation: sourceLocation)
    }

    /// The item's one entry is its starting one, from the instant it was created.
    private func expectOneEntry(
        of cents: Int, on name: String, in container: ModelContainer,
        sourceLocation: SourceLocation = #_sourceLocation
    ) throws {
        let createdAt = try storedItem(name, in: container).createdAt
        let history = try storedHistory(of: name, in: container)
        #expect(history.map(\.cents) == [cents], sourceLocation: sourceLocation)
        #expect(history.first?.day == ExportSchema.day(from: createdAt), sourceLocation: sourceLocation)
        #expect(history.first?.setAt == wholeSecond(createdAt), sourceLocation: sourceLocation)
    }

    /// The item's own exported row, by header, with some cells changed.
    private func exported(_ item: Item, changing changes: [String: String]) -> [String: String] {
        let row = ExportSchema.itemsTable([ItemExportRecord(item: item)]).rows[0]
        return Dictionary(uniqueKeysWithValues: zip(ExportSchema.itemHeaders, row))
            .merging(changes) { _, new in new }
    }

    /// The rows as a file the importer has read.
    private func sheet(_ rows: [[String: String]]) throws -> ItemsImportSheet {
        let required = [
            "Purchase Price": "5.50", "Purchase Date": "2024-01-01", "Desire to Keep": "4", "Condition": "good",
        ]
        let table = CSVTable(headers: ExportSchema.itemHeaderRow, rows: rows.map { row in
            let filled = required.merging(row) { _, new in new }
            return ExportSchema.itemHeaders.map { filled[$0] ?? "" }
        })
        return try ImportSchema.itemsSheet(from: CSVParser.parse(CSVWriter.write(table)))
    }

    /// Imports the file as the screen does: read, reviewed, confirmed.
    private func importSheet(_ sheet: ItemsImportSheet, into context: ModelContext) async throws {
        let clock = MovingClock()
        let viewModel = ItemListViewModel(
            modelContext: context, importService: ImportServiceSpy(items: .success(sheet)), now: clock.now)
        await viewModel.importCSV(from: URL(filePath: "/tmp/items.csv"))
        await viewModel.confirmImport()?.value
        try #require(viewModel.importPresentation == nil, "the import was not written")
    }
}

/// 016 G11 (criterion 12): what each way of deleting an item does to histories.
@Suite("Deleting a value history")
struct ValueHistoryDeletionTests {
    /// `direct` is the delete with nothing before it, so the rule itself is
    /// tested and not something a screen does first.
    nonisolated enum Path: CaseIterable {
        case list, detail, direct
    }

    /// Two of the three items share an `id`, as a synced store allows.
    @Test(arguments: Path.allCases)
    func deletingAnItemTakesItsHistoryAndNoOthers(path: Path) throws {
        let container = try makeInMemoryContainer()
        let setup = ModelContext(container)
        let twin = try insertItem("First twin", in: setup)
        try insertItem("Second twin", in: setup).id = twin.id
        try insertItem("Another", in: setup)
        try setup.save()
        var expected: [String: [Recorded]] = [:]
        for name in ["First twin", "Second twin", "Another"] {
            expected[name] = try storedHistory(of: name, in: container)
            try #require(expected[name]?.count == 2)
        }

        let context = ModelContext(container)
        let deleted: String
        switch path {
        case .list:
            let viewModel = ItemListViewModel(modelContext: context)
            viewModel.load()
            let item = try #require(viewModel.items.first { $0.name == "Second twin" })
            deleted = item.name
            viewModel.delete(id: item.id, row: item.persistentModelID)
        case .detail:
            let viewModel = ItemDetailViewModel(
                modelContext: context, itemID: twin.id, marketService: MarketServiceSpy())
            viewModel.load()
            deleted = try #require(viewModel.item).name
            #expect(viewModel.delete())
        case .direct:
            let item = try #require(
                try context.fetch(FetchDescriptor<Item>()).first { $0.name == "Second twin" })
            deleted = item.name
            context.delete(item)
            try context.save()
        }

        expected[deleted] = nil
        #expect(expected.count == 2)
        let left = try ModelContext(container).fetch(FetchDescriptor<Item>())
        #expect(Set(left.map(\.name)) == Set(expected.keys))
        for (name, history) in expected {
            #expect(try storedHistory(of: name, in: container) == history)
        }
        #expect(try entryCount(in: container) == 4)
    }

    @Test func deleteAllItemsLeavesNoHistory() async throws {
        let container = try makeInMemoryContainer()
        let setup = ModelContext(container)
        for name in ["Telecaster", "Blues Junior", "Leica M6"] { try insertItem(name, in: setup) }
        try #require(try entryCount(in: container) == 6)

        let viewModel = SettingsViewModel(modelContext: ModelContext(container))
        viewModel.load()
        await viewModel.confirmDeleteAll(.items)?.value

        #expect(try ModelContext(container).fetchCount(FetchDescriptor<Item>()) == 0)
        #expect(try entryCount(in: container) == 0)
    }

    /// 016 criterion 14: a delete undone before it was saved. The test makes the
    /// app's calls and rolls back itself. Without `loadForDeletion()`,
    /// `rollback()` stops the process.
    @Test func aDeleteRolledBackLeavesTheItemAsStoredAndCanBeMadeAgain() throws {
        let container = try makeInMemoryContainer()
        let setup = ModelContext(container)
        let made = try insertItem(in: setup)
        made.photos = [Photo(imageData: Data([0x01]), source: .device)]
        let planned = WishlistItem(name: "Planned for")
        let toward = WishlistItem(name: "Sold toward")
        let from = WishlistItem(name: "Bought from")
        for wish in [planned, toward, from] { setup.insert(wish) }
        planned.plannedSaleItems = [made]
        made.soldTowardWishlistItem = toward
        from.boughtItem = made
        try setup.save()

        // Fetched, so nothing is loaded: the state a delete in the app starts from.
        let context = ModelContext(container)
        let item = try #require(try context.fetch(FetchDescriptor<Item>()).first)
        item.loadForDeletion()
        context.delete(item)
        context.rollback()

        #expect(!context.hasChanges)
        // Saved, so anything the rollback missed would reach the store.
        try context.save()
        let elsewhere = ModelContext(container)
        for item in [item, try #require(try elsewhere.fetch(FetchDescriptor<Item>()).first)] {
            #expect(item.soldTowardWishlistItem?.name == "Sold toward")
            #expect(item.boughtFromWishlistItem?.name == "Bought from")
            #expect(item.plannedForWishlistItems?.map(\.name) == ["Planned for"])
            #expect(item.photos?.map(\.imageData) == [Data([0x01])])
            #expect((item.valueHistory ?? []).map(\.valueCents).sorted { ($0 ?? 0) < ($1 ?? 0) } == [300, 400])
            #expect(item.currentValueCents == 400)
        }

        item.loadForDeletion()
        context.delete(item)
        try context.save()
        let after = ModelContext(container)
        #expect(try after.fetchCount(FetchDescriptor<Item>()) == 0)
        #expect(try after.fetchCount(FetchDescriptor<ValueEntry>()) == 0)
        #expect(try after.fetchCount(FetchDescriptor<Photo>()) == 0)
        #expect(try after.fetchCount(FetchDescriptor<WishlistItem>()) == 3)
    }

    nonisolated enum RefusedPath: CaseIterable {
        case list, detail, pieces, deleteAll
    }

    /// 016 criterion 14, through the app's own deletes: each has to load what
    /// the delete takes with it. The rollback comes just as the save starts,
    /// since the test store never refuses one. Without `loadForDeletion()` in
    /// the path, `rollback()` stops the process.
    @Test(arguments: RefusedPath.allCases)
    func aDeleteUndoneAsItSavesLeavesTheItemAsStored(path: RefusedPath) async throws {
        let container = try makeInMemoryContainer()
        let made = try insertItem(in: ModelContext(container))
        made.photos = [Photo(imageData: Data([0x01]), source: .device)]
        try made.modelContext?.save()
        let history = try storedHistory(of: "Telecaster", in: container)
        try #require(history.count == 2)

        // Unsafe only to the compiler: a save tells its observers on its own thread.
        nonisolated(unsafe) let context = ModelContext(container)
        let pendingDeletes = Mutex<[Int]>([])
        let observer = NotificationCenter.default.addObserver(
            forName: ModelContext.willSave, object: context, queue: nil
        ) { _ in
            let count = context.deletedModelsArray.count { $0 is Item }
            pendingDeletes.withLock { $0.append(count) }
            context.rollback()
        }
        defer { NotificationCenter.default.removeObserver(observer) }

        switch path {
        case .list:
            let viewModel = ItemListViewModel(modelContext: context)
            viewModel.load()
            let item = try #require(viewModel.items.first)
            viewModel.delete(id: item.id, row: item.persistentModelID)
        case .detail:
            let viewModel = ItemDetailViewModel(
                modelContext: context, itemID: made.id, marketService: MarketServiceSpy())
            viewModel.load()
            viewModel.delete()
        case .pieces:
            let library = CollectionLibrary(modelContext: context)
            library.load()
            PieceActionsViewModel(library: library, modelContext: context).delete(try #require(library.owned.first).id)
        case .deleteAll:
            let viewModel = SettingsViewModel(modelContext: context)
            viewModel.load()
            await viewModel.confirmDeleteAll(.items)?.value
        }

        #expect(pendingDeletes.withLock { $0 } == [1], "one delete has to have been undone")
        #expect(!context.hasChanges)
        #expect(try storedHistory(of: "Telecaster", in: container) == history)
        #expect(try entryCount(in: container) == 2)
        #expect(try storedItem("Telecaster", in: container).photos?.map(\.imageData) == [Data([0x01])])
    }
}
