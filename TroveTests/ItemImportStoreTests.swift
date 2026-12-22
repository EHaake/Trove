import Foundation
import Observation
import SwiftData
import Synchronization
import Testing
@testable import Trove

/// Every stored value of one item, read at once — so "nothing else changed"
/// is one comparison over all of them, and a field added here is checked by
/// every test that makes it (021 T010).
struct StoredItem: Equatable {
    var id: UUID
    var name, categoryPath, currencyCode: String
    var purchaseLocation, conditionNotes, serialNumber, notes, saleLocation, saleNote: String?
    var purchasePriceCents, desireToKeep, sortOrder: Int
    var currentValueCents, reverbProductID, year, salePriceCents: Int?
    var purchaseDate, createdAt, updatedAt: Date
    var soldDate: Date?
    var conditionRawValue: String
    var conditionRefinement, boughtRawValue: String?
    var photos: [Data]
    var plans: [String]
    var soldToward, boughtFrom: String?

    init(_ item: Item) {
        id = item.id
        name = item.name
        categoryPath = item.categoryPath
        currencyCode = item.currencyCode
        purchaseLocation = item.purchaseLocation
        conditionNotes = item.conditionNotes
        serialNumber = item.serialNumber
        notes = item.notes
        saleLocation = item.saleLocation
        saleNote = item.saleNote
        purchasePriceCents = item.purchasePriceCents
        desireToKeep = item.desireToKeep
        sortOrder = item.sortOrder
        currentValueCents = item.currentValueCents
        reverbProductID = item.reverbProductID
        year = item.year
        salePriceCents = item.salePriceCents
        purchaseDate = item.purchaseDate
        createdAt = item.createdAt
        updatedAt = item.updatedAt
        soldDate = item.soldDate
        conditionRawValue = item.conditionRawValue
        conditionRefinement = item.conditionRefinement
        boughtRawValue = item.boughtRawValue
        photos = PhotoSelection.inDisplayOrder(item.photos ?? []).map(\.imageData)
        plans = (item.plannedForWishlistItems ?? []).map(\.name).sorted()
        soldToward = item.soldTowardWishlistItem?.name
        boughtFrom = item.boughtFromWishlistItem?.name
    }

    /// Every item in the store, in custom order, on a context of its own.
    static func all(in container: ModelContainer) throws -> [StoredItem] {
        try ModelContext(container)
            .fetch(FetchDescriptor<Item>(sortBy: [SortDescriptor(\.sortOrder), SortDescriptor(\.name)]))
            .map(StoredItem.init)
    }
}

/// The device-local market rows filed under one code — one of each kind
/// `MarketLocalStore.clear` removes.
enum StoredMarketRows {
    static func insert(for id: UUID, kind: MarketSubjectKind = .owned, in context: ModelContext) throws {
        let taken = Date(timeIntervalSince1970: 1_600_000_000)
        let figure = MarketFigureRecord(subjectID: id, subjectKind: kind, productID: 160_322, fetchedAt: taken)
        figure.medianCents = 333_000
        context.insert(figure)
        context.insert(MarketHistoryPoint(
            subjectID: id, fetchedAt: taken, medianCents: 333_000, lowCents: 300_000, highCents: 360_000, count: 9
        ))
        context.insert(MarketMatchSnapshot(
            subjectID: id, productID: 160_322, slug: "leica-m6", title: "Leica M6", usedLowCents: 300_000, takenAt: taken
        ))
    }

    /// How many figures, history points and snapshots `context` finds.
    static func counts(for id: UUID, in context: ModelContext) throws -> [Int] {
        [
            try MarketLocalStore.figure(for: id, in: context) == nil ? 0 : 1,
            try MarketLocalStore.history(for: id, in: context).count,
            try MarketLocalStore.snapshot(for: id, in: context) == nil ? 0 : 1,
        ]
    }
}

/// 021 T006 (guard G9 and the summary half of G21) and T010 (G14, G22): the
/// items import through `ItemImportStore` (plan §8, Q11). T012 adds the 450-row
/// file (G19). The store doesn't save — callers do — so every persisted
/// assertion saves and refetches on a **second** `ModelContext`
/// (`makeInMemoryContainer`'s doc). Every row is invented, and every changed
/// cell differs from the field's default **and** from the item's current value.
@Suite("Item import store")
struct ItemImportStoreTests {
    private let now = Date(timeIntervalSince1970: 1_780_000_000)

    // MARK: - G14: the four store-level guards

    /// Criterion 23, and the no-erasing half of 24: every optional field is
    /// filled, the row changes only the notes, and every other stored field
    /// is what it was. Mutation: `item.serialNumber = changes.serialNumber`
    /// outside its `if let` → the serial number is erased → red.
    @Test func aRowChangingOnlyTheNotesLeavesEveryOtherStoredFieldAsItWas() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let item = fullItem(sold: true, in: context)
        let id = item.id
        try context.save()

        let summary = try commit(itemsSheet([cells(of: item, ["Notes": "Sold the grip"])]), in: context)
        #expect(summary.updated == 1)
        #expect(summary.added == 0)

        let stored = try #require(try StoredItem.all(in: container).first)
        #expect(stored.notes == "Sold the grip")
        #expect(stored.updatedAt == now)

        #expect(stored.id == id)
        #expect(stored.name == "Leica M6")
        #expect(stored.categoryPath == "Photography/Cameras")
        #expect(stored.purchasePriceCents == 290_000)
        #expect(stored.currencyCode == "GBP")
        #expect(stored.purchaseDate == instant(2019, 3, 9, hour: 15))
        #expect(stored.purchaseLocation == "KEH")
        #expect(stored.currentValueCents == 345_000)
        #expect(stored.desireToKeep == 5)
        #expect(stored.conditionRawValue == "good")
        #expect(stored.conditionRefinement == "very good")
        #expect(stored.conditionNotes == "Brassing on the top plate")
        #expect(stored.serialNumber == "1234567")
        #expect(stored.reverbProductID == 160_322)
        #expect(stored.year == 1984)
        #expect(stored.boughtRawValue == "used")
        #expect(stored.soldDate == instant(2025, 8, 2, hour: 15))
        #expect(stored.salePriceCents == 310_000)
        #expect(stored.saleLocation == "Reverb")
        #expect(stored.saleNote == "Shipped Tuesday")
        #expect(stored.sortOrder == 7)
        #expect(stored.createdAt == longAgo)
    }

    /// Criteria 24 and 25: an empty price, an unreadable date and an `N/A`
    /// serial each leave the stored value, the unreadable one counted. The
    /// row changes the notes too, so it reaches `apply`.
    @Test func emptyUnreadableAndNACellsLeaveTheStoredValues() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let item = fullItem(in: context)
        try context.save()

        let summary = try commit(itemsSheet([cells(of: item, [
            "Purchase Price": "", "Purchase Date": "abc", "Serial Number": "N/A", "Notes": "Sold the grip",
        ])]), in: context)
        #expect(summary.updated == 1)
        #expect(summary.unreadableOnUpdates == 1)
        #expect(summary.defaultedOnNew == 0)

        let stored = try #require(try StoredItem.all(in: container).first)
        #expect(stored.notes == "Sold the grip")
        #expect(stored.purchasePriceCents == 290_000)
        #expect(stored.purchaseDate == instant(2019, 3, 9, hour: 15))
        #expect(stored.serialNumber == "1234567")
    }

    /// Criterion 24: columns the file does not have.
    @Test func columnsMissingFromTheFileLeaveTheStoredValues() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let item = fullItem(in: context)
        try context.save()

        let absent = ["Serial Number", "Current Value"]
        let own = Dictionary(uniqueKeysWithValues: zip(
            ExportSchema.itemHeaders, try cells(of: item, ["Notes": "Sold the grip"])
        ))
        let header = ExportSchema.itemHeaders.filter { !absent.contains($0) }
        let sheet = try ImportSchema.itemsSheet(
            from: file(header, [header.map { own[$0]! }]), timeZone: utc(), locale: Locale(identifier: "en_US")
        )
        let summary = try commit(sheet, in: context)
        #expect(summary.updated == 1)
        #expect(summary.unreadableOnUpdates == 0)

        let stored = try #require(try StoredItem.all(in: container).first)
        #expect(stored.notes == "Sold the grip")
        #expect(stored.serialNumber == "1234567")
        #expect(stored.currentValueCents == 345_000)
    }

    /// Criterion 26: no name is a skip for a new row, never for a match.
    @Test func aMatchedRowWithNoNameUpdatesTheRestAndKeepsTheName() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let item = fullItem(in: context)
        try context.save()

        let summary = try commit(itemsSheet([cells(of: item, ["Name": "", "Serial Number": "7654321"])]), in: context)
        #expect(summary.updated == 1)
        #expect(summary.skipped.isEmpty)

        let stored = try #require(try StoredItem.all(in: container).first)
        #expect(stored.name == "Leica M6")
        #expect(stored.serialNumber == "7654321")
    }

    // MARK: - G14: what an unchanged row does

    /// Criterion 22's quiet half: beside a row that changes something, an
    /// unchanged one keeps even its `updatedAt`, and its unreadable cell is
    /// still counted. Mutation: `updatedAt` stamped on unchanged rows → red.
    @Test func anUnchangedRowWritesNothingAtAll() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let changed = fullItem(in: context)
        let untouched = fullItem(name: "Rolleiflex", sortOrder: 8, in: context)
        try context.save()
        let before = StoredItem(untouched)

        let both = try itemsSheet([
            cells(of: changed, ["Year": "1991"]),
            cells(of: untouched, ["Current Value": "about 500"]),
        ])
        let summary = try commit(both, in: context)
        #expect(summary.updated == 1)
        #expect(summary.unchanged == 1)
        #expect(summary.unreadableOnUpdates == 1)

        let stored = try StoredItem.all(in: container)
        #expect(stored.map(\.year) == [1991, 1984])
        #expect(stored[0].updatedAt == now)
        #expect(stored[1] == before)

        // The same file again: nothing changes, so nothing is written.
        let again = try ItemImportStore.plan(for: both, in: context, timeZone: utc(), now: now)
        #expect(again.summary.unchanged == 2)
        #expect(!again.summary.writesAnything)
        try ItemImportStore.apply(again, in: context, now: now.addingTimeInterval(60))
        #expect(!context.hasChanges)
    }

    /// Criterion 22, plan §8's category rule: a store already holding two
    /// casings of one category reads its own export back as unchanged.
    /// Mutation: canonicalise before comparing with the item's own → red.
    @Test func twoStoredCasingsOfOneCategoryAreBothUnchanged() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let first = fullItem(name: "Telecaster", category: "Music/Guitars", in: context)
        let second = fullItem(name: "Stratocaster", category: "music/guitars", sortOrder: 8, in: context)
        second.createdAt = longAgo.addingTimeInterval(86_400)
        try context.save()

        let summary = try commit(itemsSheet([cells(of: first), cells(of: second)]), in: context)
        #expect(summary.unchanged == 2)
        #expect(summary.updated == 0)
        #expect(try StoredItem.all(in: container).map(\.categoryPath) == ["Music/Guitars", "music/guitars"])
    }

    /// Criterion 23's category: a stored casing wins over the typed one, and
    /// a path new to the store takes the file's first casing, whichever of an
    /// add and an update comes first. Mutation: `apply` writing an add's
    /// category as typed → red.
    @Test func anUpdatesCategoryTakesTheCasingAlreadyInUse() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        context.insert(Item(name: "Telecaster", categoryPath: "Music/Guitars", sortOrder: 0))
        let a = fullItem(name: "A", sortOrder: 1, in: context)
        let b = fullItem(name: "B", sortOrder: 2, in: context)
        let c = fullItem(name: "C", sortOrder: 3, in: context)
        try context.save()

        try commit(itemsSheet([
            cells(of: a, ["Category": "music/GUITARS"]),
            cells(["Name": "New 1", "Category": "Audio/Desks"]),
            cells(of: b, ["Category": "audio/desks"]),
            cells(of: c, ["Category": "Home/Lamps"]),
            cells(["Name": "New 2", "Category": "home/lamps"]),
        ]), in: context)

        let paths = Dictionary(uniqueKeysWithValues: try StoredItem.all(in: container).map { ($0.name, $0.categoryPath) })
        #expect(paths == [
            "Telecaster": "Music/Guitars", "A": "Music/Guitars",
            "New 1": "Audio/Desks", "B": "Audio/Desks",
            "C": "Home/Lamps", "New 2": "Home/Lamps",
        ])
    }

    // MARK: - G14: which rows match

    /// Criterion 27: no Trove ID is a new row, whatever the name.
    @Test func aRowWithNoTroveIDIsAddedBesideAnItemOfTheSameName() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let item = fullItem(in: context)
        try context.save()
        let before = StoredItem(item)

        let sheet = try itemsSheet([cells(of: item, ["Trove ID": "", "Notes": "Sold the grip"])])
        #expect(try commit(sheet, in: context).added == 1)
        #expect(try commit(sheet, in: context).added == 1)

        let stored = try StoredItem.all(in: container)
        #expect(stored.map(\.name) == ["Leica M6", "Leica M6", "Leica M6"])
        #expect(stored[0] == before)
        #expect(Set(stored.map(\.id)).count == 3)
    }

    /// Criterion 28: the code is kept, the market rows a deleted item left
    /// under it are gone, another item's are not, and the same file again
    /// changes nothing. Mutations: `id` not assigned → red; the kept-code
    /// clear skipped → red. (Assigned after `insert` but before the save it
    /// stays green: the order is a precaution, not something this can see.)
    @Test func anUnmatchedCodeIsKeptAndInheritsNoMarketRows() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let neighbour = fullItem(name: "Rolleiflex", in: context)
        let code = UUID()
        try StoredMarketRows.insert(for: code, in: context)
        try StoredMarketRows.insert(for: neighbour.id, in: context)
        try context.save()
        try #require(try StoredMarketRows.counts(for: code, in: ModelContext(container)) == [1, 1, 1])

        let sheet = try itemsSheet([cells(["Name": "Vox AC15", "Trove ID": code.uuidString])])
        let summary = try commit(sheet, in: context)
        #expect(summary.added == 1)
        #expect(summary.keptCodeAdds == 1)
        #expect(try StoredItem.all(in: container).map(\.id) == [neighbour.id, code])
        #expect(try StoredMarketRows.counts(for: code, in: ModelContext(container)) == [0, 0, 0])
        #expect(try StoredMarketRows.counts(for: neighbour.id, in: ModelContext(container)) == [1, 1, 1])

        let before = try StoredItem.all(in: container)
        let again = try commit(sheet, in: context)
        #expect(again.added == 0)
        #expect(again.updated == 0)
        #expect(again.unchanged == 1)
        #expect(try StoredItem.all(in: container) == before)
    }

    /// Criterion 29.
    @Test func twoRowsSharingAStoredCodeAreBothListedAndTheItemIsUntouched() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let item = fullItem(in: context)
        try context.save()
        let before = StoredItem(item)

        let summary = try commit(itemsSheet([
            cells(of: item, ["Notes": "Sold the grip"]),
            cells(["Name": "Vox AC15"]),
            cells(of: item, ["Name": "Leica M6 copy"]),
        ]), in: context)
        #expect(summary.added == 1)
        #expect(summary.updated == 0)
        #expect(summary.skipped == [
            SkippedRow(rowNumber: 2, reason: "same Trove ID as row 4"),
            SkippedRow(rowNumber: 4, reason: "same Trove ID as row 2"),
        ])
        #expect(ImportCopy.confirmationLines(summary: summary, target: .items, recounted: false)
            .contains("Clear the Trove ID on the row that's a new item."))

        let stored = try StoredItem.all(in: container)
        #expect(stored.map(\.name) == ["Leica M6", "Vox AC15"])
        #expect(stored[0] == before)
    }

    /// Criterion 29, T012a: a row wider than the header is left out for its
    /// width, and its code still counts as shared, so the ordinary row
    /// carrying it isn't applied either. Mutation: the store not passing
    /// `overWideCodes` to `outcomes` → red.
    @Test func aCodeAlsoOnARowWiderThanTheHeaderIsNotAppliedToTheItem() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let original = fullItem(in: context)
        try context.save()
        let before = StoredItem(original)

        let summary = try commit(itemsSheet([
            cells(of: original, ["Notes": "Sold the grip"]),
            cells(of: original, ["Name": "Leica M6 copy"]) + ["stray"],
        ]), in: context)
        #expect(summary.updated == 0)
        #expect(!summary.writesAnything)
        #expect(summary.skipped == [
            SkippedRow(rowNumber: 2, reason: "same Trove ID as row 3"),
            SkippedRow(rowNumber: 3, reason: "more columns than the header"),
        ])
        #expect(ImportCopy.confirmationLines(summary: summary, target: .items, recounted: false)
            .contains("Clear the Trove ID on the row that's a new item."))
        #expect(try StoredItem.all(in: container) == [before])
    }

    /// The other side of the rule: over-wide rows whose code no ordinary row
    /// carries, two of them sharing one, change nothing for the rows around
    /// them, and each row still gets its own outcome. Mutation: the over-wide
    /// codes passed ahead of the rows' → every outcome shifts → red.
    @Test func overWideRowsLeaveTheRowsAroundThemAlone() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let first = fullItem(name: "First", sortOrder: 1, in: context)
        let second = fullItem(name: "Second", sortOrder: 2, in: context)
        let wideOnly = fullItem(name: "Third", sortOrder: 3, in: context)
        try context.save()
        let before = StoredItem(wideOnly)

        let summary = try commit(itemsSheet([
            cells(of: wideOnly, ["Notes": "Sold the grip"]) + ["stray"],
            cells(of: first, ["Notes": "First from the file"]),
            cells(["Name": "Vox AC15"]),
            cells(of: wideOnly, ["Year": "1991"]) + ["stray"],
            cells(["Name": "Strat", "Trove ID": UUID().uuidString]) + ["stray"],
            cells(of: second, ["Notes": "Second from the file"]),
        ]), in: context)
        #expect(summary.updated == 2)
        #expect(summary.added == 1)
        #expect(summary.keptCodeAdds == 0)
        #expect(summary.skipped == [2, 5, 6].map {
            SkippedRow(rowNumber: $0, reason: "more columns than the header")
        })

        let stored = try StoredItem.all(in: container)
        #expect(stored.map(\.name) == ["First", "Second", "Third", "Vox AC15"])
        #expect(stored.prefix(2).map(\.notes) == ["First from the file", "Second from the file"])
        #expect(stored[2] == before)
    }

    /// A stray comma mid-row moves the code out from under its column, so that
    /// row has no readable code to share.
    @Test func anOverWideRowWhoseCodeHasMovedSharesNothing() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let item = fullItem(in: context)
        try context.save()

        var moved = try cells(of: item, ["Name": "Leica M6 copy"])
        moved.insert("stray", at: 1)
        let summary = try commit(itemsSheet([cells(of: item, ["Notes": "Sold the grip"]), moved]), in: context)
        #expect(summary.updated == 1)
        #expect(summary.skipped == [SkippedRow(rowNumber: 3, reason: "more columns than the header")])
        #expect(try StoredItem.all(in: container).map(\.notes) == ["Sold the grip"])
    }

    /// Criterion 30.
    @Test func textThatIsNotACodeAddsTheRowWithAFreshCodeAndIsCounted() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let item = fullItem(in: context)
        try context.save()

        let summary = try commit(itemsSheet([cells(["Name": "Vox AC15", "Trove ID": "abc"])]), in: context)
        #expect(summary.added == 1)
        #expect(summary.defaultedOnNew == 1)
        #expect(summary.keptCodeAdds == 0)

        let stored = try StoredItem.all(in: container)
        #expect(stored.map(\.name) == ["Leica M6", "Vox AC15"])
        #expect(stored[1].id != item.id)
    }

    /// Criterion 42's import half (spec Decision 18).
    @Test func aCodeTwoStoredItemsShareTouchesNeither() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let first = fullItem(in: context)
        let second = fullItem(name: "Leica M6 again", sortOrder: 8, in: context)
        second.id = first.id
        try context.save()
        let before = [StoredItem(first), StoredItem(second)]

        let summary = try commit(itemsSheet([cells(of: first, ["Notes": "Sold the grip"])]), in: context)
        #expect(!summary.writesAnything)
        #expect(summary.skipped == [SkippedRow(rowNumber: 2, reason: "its Trove ID matches more than one item")])
        #expect(try StoredItem.all(in: container) == before)
    }

    /// Criterion 44 (spec Decision 20).
    @Test func aWishlistEntrysCodeInAnItemsFileIsLeftOut() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let wish = WishlistItem(name: "Summicron 35", estimatedCostCents: 210_000, notes: "Version IV")
        context.insert(wish)
        try context.save()
        let code = wish.id

        let summary = try commit(itemsSheet([
            cells(["Name": "Summicron 50", "Purchase Price": "1500.00", "Trove ID": code.uuidString]),
        ]), in: context)
        #expect(!summary.writesAnything)
        #expect(summary.skipped == [SkippedRow(rowNumber: 2, reason: "its Trove ID belongs to the other list")])
        #expect(try StoredItem.all(in: container).isEmpty)

        let wishes = try ModelContext(container).fetch(FetchDescriptor<WishlistItem>())
        #expect(wishes.map(\.id) == [code])
        #expect(wishes.map(\.name) == ["Summicron 35"])
        #expect(wishes.map(\.estimatedCostCents) == [210_000])
        #expect(wishes.map(\.notes) == ["Version IV"])
    }

    /// Criterion 31.
    @Test func itemsAbsentFromTheFileAreAsTheyWere() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let items = (0..<5).map { fullItem(name: "Item \($0)", sortOrder: $0, in: context) }
        try context.save()
        var expected = items.map(StoredItem.init)
        expected[2].year = 1991
        expected[2].updatedAt = now

        try commit(itemsSheet([cells(of: items[2], ["Year": "1991"])]), in: context)
        #expect(try StoredItem.all(in: container) == expected)
    }

    // MARK: - G14: what an update never touches

    /// Criterion 32: photos, sell plans, the entry it was bought from, custom
    /// order and the market rows survive an update; new rows append in file order. Mutations:
    /// `sortOrder` rewritten on update → red; the product clear run on every
    /// update → red.
    @Test func anUpdateKeepsPhotosPlansOrderAndMarketRows() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let item = fullItem(sortOrder: 3, in: context)
        item.photos = [Photo(imageData: Data([1]), sortOrder: 0), Photo(imageData: Data([2]), sortOrder: 1)]
        context.insert(WishlistItem(name: "Summicron 35", plannedSaleItems: [item]))
        let wanted = WishlistItem(name: "A film body")
        context.insert(wanted)
        item.boughtFromWishlistItem = wanted
        context.insert(Item(name: "Telecaster", sortOrder: 9))
        try StoredMarketRows.insert(for: item.id, in: context)
        try context.save()
        let id = item.id
        var expected = StoredItem(item)
        try #require(expected.photos.count == 2)
        try #require(expected.plans == ["Summicron 35"])
        try #require(expected.boughtFrom == "A film body")
        expected.serialNumber = "7654321"
        expected.updatedAt = now

        try commit(itemsSheet([
            cells(["Name": "New 1"]),
            cells(of: item, ["Serial Number": "7654321"]),
            cells(["Name": "New 2"]),
        ]), in: context)

        let stored = try StoredItem.all(in: container)
        #expect(stored[0] == expected)
        #expect(stored.map(\.name) == ["Leica M6", "Telecaster", "New 1", "New 2"])
        #expect(stored.map(\.sortOrder) == [3, 9, 10, 11])
        #expect(try StoredMarketRows.counts(for: id, in: ModelContext(container)) == [1, 1, 1])
    }

    /// Criterion 32's exception (P11): another product's figure is not this
    /// item's. Mutation: the product clear skipped → red.
    @Test func aChangedReverbProductClearsThatItemsMarketRowsAndNobodyElses() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let item = fullItem(in: context)
        let neighbour = fullItem(name: "Rolleiflex", sortOrder: 8, in: context)
        try StoredMarketRows.insert(for: item.id, in: context)
        try StoredMarketRows.insert(for: neighbour.id, in: context)
        try context.save()

        try commit(itemsSheet([
            cells(of: item, ["Reverb Product ID": "998877"]),
            cells(of: neighbour, ["Year": "1991"]),
        ]), in: context)

        #expect(try StoredItem.all(in: container).map(\.reverbProductID) == [998_877, 160_322])
        #expect(try StoredMarketRows.counts(for: item.id, in: ModelContext(container)) == [0, 0, 0])
        #expect(try StoredMarketRows.counts(for: neighbour.id, in: ModelContext(container)) == [1, 1, 1])
    }

    // MARK: - G14: the sale

    /// Criterion 34, all four rules in one file; a corrected sale keeps the
    /// plan it was recorded toward. Mutations: `purchaseLocation` and
    /// `saleLocation` crossed in `apply` → red; the plan link dropped on a
    /// correction → red.
    @Test func theSaleRules() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let owned = fullItem(name: "Owned", sortOrder: 0, in: context)
        let corrected = fullItem(name: "Corrected", sold: true, sortOrder: 1, in: context)
        let emptied = fullItem(name: "Emptied", sold: true, sortOrder: 2, in: context)
        let plan = WishlistItem(name: "Summicron 35")
        context.insert(plan)
        corrected.soldTowardWishlistItem = plan
        try context.save()
        var expected = [owned, corrected, emptied].map(StoredItem.init)
        try #require(expected[1].soldToward == "Summicron 35")
        expected[0].year = 1991
        expected[1].soldDate = instant(2025, 9, 14)
        expected[1].salePriceCents = 299_900
        expected[1].saleLocation = "eBay"
        expected[1].saleNote = "Local pickup"
        expected[2].year = 1992
        for index in expected.indices { expected[index].updatedAt = now }

        let sale = ["Sold Date": "2025-09-14", "Sale Price": "2999.00", "Sold At": "eBay", "Sale Note": "Local pickup"]
        let summary = try commit(itemsSheet([
            cells(of: owned, sale.merging(["Year": "1991"]) { _, new in new }),
            cells(of: corrected, sale),
            cells(of: emptied, ["Sold Date": "", "Sale Price": "", "Sold At": "", "Sale Note": "", "Year": "1992"]),
            cells(sale.merging(["Name": "Arrives sold"]) { _, new in new }),
        ]), in: context)
        #expect(summary.updated == 3)
        #expect(summary.added == 1)
        #expect(summary.unusedSaleRows == 1)
        #expect(summary.unreadableOnUpdates == 0)

        let stored = try StoredItem.all(in: container)
        #expect(Array(stored.prefix(3)) == expected)
        #expect(stored[0].soldDate == nil)
        #expect(stored[3].name == "Arrives sold")
        #expect(stored[3].soldDate == instant(2025, 9, 14))
        #expect(stored[3].salePriceCents == 299_900)
    }

    /// Criterion 34: the unused sale cells are counted when they are all the
    /// row holds that is new, so the row itself is unchanged. Mutation: the
    /// count moved into the updates branch → red.
    @Test func anOwnedItemsUnusedSaleCellsAreCountedOnAnUnchangedRow() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let item = fullItem(in: context)
        try context.save()
        let before = StoredItem(item)

        let summary = try commit(itemsSheet([cells(of: item, [
            "Sold Date": "2025-09-14", "Sale Price": "2999.00", "Sold At": "eBay", "Sale Note": "Local pickup",
        ])]), in: context)
        #expect(summary.unchanged == 1)
        #expect(summary.unusedSaleRows == 1)
        #expect(summary.updated == 0)
        #expect(try StoredItem.all(in: container) == [before])
    }

    // MARK: - G22: the kept codes

    /// Criterion 43: only the rows **added keeping a code** are counted.
    /// Mutations: every code-carrying row counted → 4; every add counted →
    /// 3; a skipped kept-code row counted → the nameless leg.
    @Test func keptCodeAddsCountsOnlyTheRowsAddedKeepingACode() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let a = fullItem(name: "A", sortOrder: 0, in: context)
        let b = fullItem(name: "B", sortOrder: 1, in: context)
        try context.save()
        func summary(_ rows: [[String]]) throws -> ImportSummary {
            try ItemImportStore.plan(for: itemsSheet(rows), in: context, timeZone: utc(), now: now).summary
        }

        let mixed = try summary([
            cells(of: a, ["Year": "1991"]), cells(of: b),
            cells(["Name": "C", "Trove ID": UUID().uuidString]),
            cells(["Name": "D", "Trove ID": UUID().uuidString]),
            cells(["Name": "E"]),
        ])
        #expect(mixed.added == 3)
        #expect(mixed.updated == 1)
        #expect(mixed.unchanged == 1)
        #expect(mixed.keptCodeAdds == 2)

        #expect(try summary([cells(of: a), cells(of: b)]).keptCodeAdds == 0)

        let withoutCodes = try summary([cells(["Name": "C"]), cells(["Name": "D"])])
        #expect(withoutCodes.added == 2)
        #expect(withoutCodes.keptCodeAdds == 0)

        let nameless = try summary([
            cells(["Name": "", "Trove ID": UUID().uuidString]),
            cells(["Name": "C", "Trove ID": UUID().uuidString]),
        ])
        #expect(nameless.skipped == [SkippedRow(rowNumber: 2, reason: "no name")])
        #expect(nameless.added == 1)
        #expect(nameless.keptCodeAdds == 1)
        #expect(!context.hasChanges)
    }

    // MARK: - The comparison snapshot (Q5)

    /// `includingPhoto: false` leaves both photo fields nil **without
    /// reading** `item.photos` — observed, not inferred: the observation
    /// fires on a later write only if the relationship was read. The default
    /// is the control, and what every export relies on.
    @Test func theComparisonSnapshotReadsNoPhoto() throws {
        let context = try makeInMemoryContext()
        let item = fullItem(in: context)
        let attribution = StockPhotoAttribution(
            author: "A. Author", licenseName: "CC BY-SA 4.0", sourceURL: URL(string: "https://example.com/a")!
        )
        item.photos = [Photo.fetched(imageData: Data([1]), attribution: attribution, sortOrder: 0)]
        try context.save()

        func record(includingPhoto: Bool) -> (record: ItemExportRecord, readPhotos: Bool) {
            let fired = Mutex(false)
            let record = withObservationTracking {
                ItemExportRecord(item: item, includingPhoto: includingPhoto)
            } onChange: {
                fired.withLock { $0 = true }
            }
            let photos = item.photos
            item.photos = photos
            return (record, fired.withLock { $0 })
        }

        let exported = record(includingPhoto: true)
        #expect(exported.record.firstPhotoID != nil)
        #expect(exported.record.firstPhotoAttribution == attribution)
        #expect(exported.readPhotos)
        #expect(ItemExportRecord(item: item).firstPhotoID == exported.record.firstPhotoID)

        let compared = record(includingPhoto: false)
        #expect(compared.record.firstPhotoID == nil)
        #expect(compared.record.firstPhotoAttribution == nil)
        #expect(!compared.readPhotos)
        #expect(compared.record.serialNumber == "1234567")
    }

    // MARK: - The add path (T006)

    /// Placement after every stored position — the max, not the count — in
    /// file order.
    @Test func rowsLandAfterTheExistingCollectionInFileOrder() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        context.insert(Item(name: "Telecaster", purchasePriceCents: 100_000, sortOrder: 3))
        context.insert(Item(name: "Blues Junior", purchasePriceCents: 60_000, sortOrder: 7))
        try context.save()

        let sheet = try itemsSheet([
            cells(["Name": "Leica M6"]),
            cells(["Name": "Rolleiflex"]),
            cells(["Name": "Hasselblad 500C"]),
        ])
        try commit(sheet, in: context)

        let stored = try ModelContext(container).fetch(FetchDescriptor<Item>())
        let order = Dictionary(uniqueKeysWithValues: stored.map { ($0.name, $0.sortOrder) })
        #expect(order["Telecaster"] == 3)
        #expect(order["Blues Junior"] == 7)
        #expect(order["Leica M6"] == 8)
        #expect(order["Rolleiflex"] == 9)
        #expect(order["Hasselblad 500C"] == 10)
    }

    @Test func aSalePairArrivesSoldWithAllFourFieldsAndNoPlan() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let sheet = try itemsSheet([
            cells([
                "Name": "Blues Junior", "Sold Date": "2026-07-04", "Sale Price": "550.00",
                "Sold At": "Reverb", "Sale Note": "Shipped Tuesday",
            ]),
        ])
        try commit(sheet, in: context)

        let item = try #require(try ModelContext(container).fetch(FetchDescriptor<Item>()).first)
        #expect(item.soldDate == day(2026, 7, 4))
        #expect(item.salePriceCents == 55_000)
        #expect(item.saleLocation == "Reverb")
        #expect(item.saleNote == "Shipped Tuesday")
        #expect(item.soldTowardWishlistItem == nil)
    }

    /// A stored path's casing wins, and within the file the first
    /// occurrence's casing does.
    @Test func aCasingVariantTakesTheExistingPathsCasing() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        context.insert(Item(name: "Telecaster", categoryPath: "Music/Guitars", purchasePriceCents: 100_000))
        try context.save()

        let sheet = try itemsSheet([
            cells(["Name": "Stratocaster", "Category": "music/GUITARS"]),
            cells(["Name": "Leica M6", "Category": "Photo/Film Bodies"]),
            cells(["Name": "Rolleiflex", "Category": "photo/film bodies"]),
        ])
        try commit(sheet, in: context)

        let stored = try ModelContext(container).fetch(FetchDescriptor<Item>())
        let paths = Dictionary(uniqueKeysWithValues: stored.map { ($0.name, $0.categoryPath) })
        #expect(paths["Stratocaster"] == "Music/Guitars")
        #expect(paths["Leica M6"] == "Photo/Film Bodies")
        #expect(paths["Rolleiflex"] == "Photo/Film Bodies")
    }

    /// The summary of the add path is the sheet's, plus the store's own
    /// "no name" skip for a nameless row the sheet kept for its code — and
    /// planning writes nothing.
    @Test func theSummaryCarriesTheSheetsCounts() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        // No `Desire to Keep` column; `Mount` is not one of Trove's.
        let header = ["Trove ID", "Name", "Purchase Price", "Purchase Date", "Condition", "Mount"]
        let sheet = try ImportSchema.itemsSheet(from: file(header, [
            ["", "Leica M6", "2900.00", "03/04/2026", "excellent", "M"],
            ["", "Blues Junior", "abc", "05/06/2026", "good", ""],
            [UUID().uuidString, "", "", "", "", ""],
            ["", "Total", "2900.00", "", "", ""],
            ["", "Strat", "1200", "07/08/2026", "good", "", "extra"],
            ["", "", "100", "07/08/2026", "good", ""],
            ["", "Vox AC15", "", "", "", ""],
        ]), timeZone: utc(), locale: Locale(identifier: "en_US"))

        let plan = try ItemImportStore.plan(for: sheet, in: context, timeZone: utc(), now: now)
        #expect(!context.hasChanges)

        let summary = plan.summary
        #expect(plan.adds.map(\.row.record.name) == ["Leica M6", "Blues Junior", "Vox AC15"])
        #expect(summary.added == 3)
        #expect(summary.skipped == [
            SkippedRow(rowNumber: 4, reason: "no name"),
            SkippedRow(rowNumber: 6, reason: "more columns than the header"),
            SkippedRow(rowNumber: 7, reason: "no name"),
        ])
        // One unreadable price; then an empty price, date and condition. The
        // missing `Desire to Keep` column counts nothing.
        #expect(summary.defaultedOnNew == 4)
        #expect(summary.unusedColumns == ["Mount"])
        #expect(summary.unusedColumns == sheet.unusedColumns)
        #expect(summary.totalsRows == [5])
        #expect(summary.regionDateOrder == .monthFirst)
        #expect(summary.regionDateOrder == sheet.regionDateOrder)
        #expect(summary.missingDefaultColumns == ["Desire to Keep"])
        #expect(summary.updated == 0)
        #expect(summary.unchanged == 0)
        #expect(summary.keptCodeAdds == 0)
    }

    // MARK: - G25: what the review shows

    /// Criteria 49 and 50: each updated item once, by the name it has now, in
    /// the file's order, which is neither the names' nor the stored one; the
    /// unchanged and the skipped row are nowhere. Mutations: the file's name
    /// shown for the renamed item → red; the updates sorted by name → red.
    @Test func theReviewListsUpdatesByStoredNameAndAddsInFileOrder() throws {
        let context = ModelContext(try makeInMemoryContainer())
        let leica = fullItem(name: "Leica M6", sortOrder: 0, in: context)
        let canon = fullItem(name: "Canon P", sortOrder: 1, in: context)
        let rollei = fullItem(name: "Rolleiflex", sortOrder: 2, in: context)
        let nikon = fullItem(name: "Nikon F2", sortOrder: 3, in: context)
        try context.save()

        let review = try ItemImportStore.plan(for: itemsSheet([
            cells(["Name": "Vox AC15"]),
            cells(of: rollei, ["Year": "1991"]),
            cells(of: nikon),
            cells(of: leica, ["Name": "Leica M7", "Current Value": "3600.50"]),
            cells(["Name": "Ampeg B-15"]),
            cells(["Name": ""]),
            cells(of: canon, ["Notes": "Sold the grip"]),
        ]), in: context, timeZone: utc(), now: now).review

        #expect(review.updates == [
            ImportReview.Update(name: "Rolleiflex", fields: [
                ImportReview.Field(label: "Year", old: "1984", new: "1991"),
            ]),
            ImportReview.Update(name: "Leica M6", fields: [
                ImportReview.Field(label: "Name", old: "Leica M6", new: "Leica M7"),
                ImportReview.Field(label: "Current Value", old: "£3,450", new: "£3,600.50"),
            ]),
            ImportReview.Update(name: "Canon P", fields: [
                ImportReview.Field(label: "Notes", old: "Bought from the first owner", new: "Sold the grip"),
            ]),
        ])
        #expect(review.addedNames == ["Vox AC15", "Ampeg B-15"])
        #expect(review.summary == ImportSummary(
            added: 2, updated: 3, unchanged: 1, skipped: [SkippedRow(rowNumber: 7, reason: "no name")]
        ))
    }

    /// **Shown equals written**: a sold item changed in every field, applied,
    /// then its first row planned back over it on a second context. What the
    /// second review calls old is what the store holds, and it is what the
    /// first review called new. The first is read after `apply`, so it must be
    /// what was staged and not the item as it has become. Mutations: two
    /// assignments crossed in `apply` → red; the fields computed when read →
    /// red.
    @Test func whatTheReviewShowedIsWhatIsStored() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let item = fullItem(sold: true, in: context)
        try context.save()
        let original = try cells(of: item)

        let first = try ItemImportStore.plan(for: itemsSheet([cells(of: item, [
            "Name": "Leica M7", "Category": "Photography/Rangefinders", "Purchase Price": "3100.50",
            "Currency": "EUR", "Purchase Date": "2021-05-17", "Purchase Location": "MPB",
            "Current Value": "3600.00", "Desire to Keep": "2", "Condition": "fair",
            "Condition Notes": "New covering", "Serial Number": "7654321", "Notes": "Sold the grip",
            "Reverb Product ID": "998877", "Year": "1991", "Sold Date": "2025-09-14",
            "Sale Price": "2999.25", "Sold At": "eBay", "Sale Note": "Local pickup", "Bought": "new",
        ])]), in: context, timeZone: utc(), now: now)
        try ItemImportStore.apply(first, in: context, now: now)
        try context.save()
        let shown = try #require(first.review.updates.first)
        #expect(shown.name == "Leica M6")
        #expect(shown.fields.map(\.label) == ExportSchema.itemHeaders.filter { $0 != ExportSchema.troveIDHeader })

        let second = try ItemImportStore.plan(
            for: itemsSheet([original]), in: ModelContext(container), timeZone: utc(), now: now
        )
        let back = try #require(second.review.updates.first)
        #expect(back.name == "Leica M7")
        #expect(back.fields.map(\.label) == shown.fields.map(\.label))
        #expect(back.fields.map(\.old) == shown.fields.map(\.new))
        #expect(back.fields.map(\.new) == shown.fields.map(\.old))
    }

    /// The review's dates are read in the zone `plan` was given. Both days
    /// start at midnight in Kiritimati, the zone furthest ahead, so they are
    /// the day before everywhere else. Mutation: `plan` passing `.current` to
    /// the review → red.
    @Test func theReviewsDatesAreInTheImportsTimeZone() throws {
        let context = ModelContext(try makeInMemoryContainer())
        let kiritimati = try #require(TimeZone(identifier: "Pacific/Kiritimati"))
        let oldDay = instant(2019, 3, 8, hour: 10)
        let newDay = instant(2021, 5, 16, hour: 10)
        let item = fullItem(in: context)
        item.purchaseDate = oldDay
        try context.save()

        let sheet = try ImportSchema.itemsSheet(
            from: file(ExportSchema.itemHeaders, [cells(of: item, ["Purchase Date": "2021-05-17"])]),
            timeZone: kiritimati, locale: Locale(identifier: "en_US")
        )
        let review = try ItemImportStore.plan(for: sheet, in: context, timeZone: kiritimati, now: now).review

        let style = Date.FormatStyle(date: .abbreviated, time: .omitted, locale: .current, timeZone: kiritimati)
        #expect(review.updates.map(\.fields) == [[
            ImportReview.Field(label: "Purchase Date", old: oldDay.formatted(style), new: newDay.formatted(style)),
        ]])
    }

    /// Criterion 34 on the review: an owned item's filled sale cells are not
    /// among what will change. Mutation: the sale cells compared on an owned
    /// item too → red.
    @Test func anOwnedItemsUnusedSaleCellsAreNotListedAsChanges() throws {
        let context = ModelContext(try makeInMemoryContainer())
        let item = fullItem(in: context)
        try context.save()

        let review = try ItemImportStore.plan(for: itemsSheet([cells(of: item, [
            "Notes": "Sold the grip", "Sold Date": "2025-09-14", "Sale Price": "2999.00", "Sold At": "eBay",
            "Sale Note": "Local pickup",
        ])]), in: context, timeZone: utc(), now: now).review
        #expect(review.updates.map(\.fields) == [[
            ImportReview.Field(label: "Notes", old: "Bought from the first owner", new: "Sold the grip"),
        ]])
        #expect(review.summary.unusedSaleRows == 1)
    }

    // MARK: - G19: a real-sized file (criterion 38)

    /// 450 rows over 300 items: 150 edit an item, 150 are identical to one,
    /// 150 are new, interleaved. The counts are the check; the elapsed time
    /// is printed as evidence and never asserted. Reading the file is off the
    /// main actor (`ImportConcurrencyTests`), so it is outside the timing.
    /// Mutation: the generator's edit dropped → the 150 updated red.
    @Test func aFourHundredAndFiftyRowFileOverThreeHundredItems() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let items = (0..<300).map { index in
            fullItem(name: "Item \(index)", category: "Gear/Shelf \(index % 12)", sortOrder: index, in: context)
        }
        try context.save()
        let before = try StoredItem.all(in: container)

        var rows: [[String]] = []
        for (index, item) in items.enumerated() {
            if index.isMultiple(of: 2) {
                rows.append(try cells(of: item, ["Notes": "Edited \(index)"]))
                rows.append(cells(["Name": "New \(index)", "Category": "Gear/Shelf \(index % 12)"]))
            } else {
                rows.append(try cells(of: item))
            }
        }
        try #require(rows.count == 450)
        let text = CSVWriter.write(CSVTable(headers: ExportSchema.itemHeaderRow, rows: rows))
        let sheet = try ImportSchema.itemsSheet(
            from: try CSVParser.parse(text), timeZone: utc(), locale: Locale(identifier: "en_US")
        )

        var summary = ImportSummary()
        let elapsed = try ContinuousClock().measure { summary = try commit(sheet, in: context) }
        print("450 rows over 300 items: matched, applied and saved in \(elapsed)")
        #expect(summary == ImportSummary(added: 150, updated: 150, unchanged: 150))

        let stored = try StoredItem.all(in: container)
        #expect(stored.count == 450)
        for index in 0..<300 {
            if index.isMultiple(of: 2) {
                #expect(stored[index].notes == "Edited \(index)")
            } else {
                #expect(stored[index] == before[index])
            }
        }
        #expect(stored.suffix(150).map(\.name) == (0..<150).map { "New \($0 * 2)" })
    }

    // MARK: - Helpers

    /// Plan, apply, then the caller's save.
    @discardableResult
    private func commit(_ sheet: ItemsImportSheet, in context: ModelContext) throws -> ImportSummary {
        let plan = try ItemImportStore.plan(for: sheet, in: context, timeZone: utc(), now: now)
        try ItemImportStore.apply(plan, in: context, now: now)
        try context.save()
        return plan.summary
    }

    private var longAgo: Date { Date(timeIntervalSince1970: 1_600_000_000) }

    /// An item with every field filled, none at its default, its dates
    /// carrying a time of day. Inserted, not saved.
    private func fullItem(
        name: String = "Leica M6", category: String = "Photography/Cameras",
        sold: Bool = false, sortOrder: Int = 7, in context: ModelContext
    ) -> Item {
        let item = Item(
            name: name, categoryPath: category, purchasePriceCents: 290_000,
            purchaseDate: instant(2019, 3, 9, hour: 15), currencyCode: "GBP", serialNumber: "1234567",
            purchaseLocation: "KEH", currentValueCents: 345_000, desireToKeep: 5, condition: .veryGood,
            conditionNotes: "Brassing on the top plate", notes: "Bought from the first owner",
            sortOrder: sortOrder, reverbProductID: 160_322, year: 1984, bought: .used
        )
        if sold {
            item.sale = Sale(
                date: instant(2025, 8, 2, hour: 15), priceCents: 310_000, location: "Reverb", note: "Shipped Tuesday"
            )
        }
        item.createdAt = longAgo
        item.updatedAt = longAgo
        context.insert(item)
        return item
    }

    /// The item's own exported row, with `changes` laid over it by header.
    private func cells(of item: Item, _ changes: [String: String] = [:]) throws -> [String] {
        try #require(changes.keys.allSatisfy(ExportSchema.itemHeaders.contains))
        let own = ExportSchema.row(from: ItemExportRecord(item: item), timeZone: utc())
        return zip(ExportSchema.itemHeaders, own).map { changes[$0] ?? $1 }
    }

    private func instant(_ year: Int, _ month: Int, _ day: Int, hour: Int = 0) -> Date {
        self.day(year, month, day).addingTimeInterval(TimeInterval(hour * 3600))
    }

    private func utc() -> TimeZone { TimeZone(identifier: "UTC")! }

    private func day(_ year: Int, _ month: Int, _ day: Int) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = utc()
        return calendar.date(from: DateComponents(year: year, month: month, day: day))!
    }

    private func file(_ header: [String], _ dataRows: [[String]]) -> [CSVRow] {
        [CSVRow(number: 1, cells: header)]
            + dataRows.enumerated().map { CSVRow(number: $0.offset + 2, cells: $0.element) }
    }

    private func itemsSheet(_ dataRows: [[String]]) throws -> ItemsImportSheet {
        try ImportSchema.itemsSheet(
            from: file(ExportSchema.itemHeaders, dataRows), timeZone: utc(), locale: Locale(identifier: "en_US")
        )
    }

    /// One valid row in `ExportSchema.itemHeaders` order, keyed by header.
    private func cells(_ changes: [String: String]) -> [String] {
        var byHeader = [
            "Name": "Leica M6",
            "Category": "",
            "Purchase Price": "2900.00",
            "Currency": "USD",
            "Purchase Date": "2026-03-09",
            "Purchase Location": "",
            "Current Value": "",
            "Desire to Keep": "4",
            "Condition": "good",
            "Condition Notes": "",
            "Serial Number": "",
            "Notes": "",
            "Reverb Product ID": "",
            "Year": "",
            "Sold Date": "",
            "Sale Price": "",
            "Sold At": "",
            "Sale Note": "",
            "Bought": "",
            "Trove ID": "",
        ]
        byHeader.merge(changes) { _, new in new }
        return ExportSchema.itemHeaders.map { byHeader[$0]! }
    }
}
