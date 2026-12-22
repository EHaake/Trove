import Foundation
import Observation
import SwiftData
import Synchronization
import Testing
@testable import Trove

/// Every stored value of one wishlist entry, read at once — `StoredItem`'s
/// twin (021 T011).
struct StoredWish: Equatable {
    var id: UUID
    var name, categoryPath, currencyCode: String
    var notes, lookingForRawValue: String?
    var estimatedCostCents, desireToOwn, sortOrder: Int
    var reverbProductID, year: Int?
    var createdAt: Date
    var boughtDate, sellPlanCreatedAt, sellPlanCheckedAt: Date?
    var photos: [Data]
    var plannedSales, soldToward: [String]
    var boughtItem: String?

    init(_ wish: WishlistItem) {
        id = wish.id
        name = wish.name
        categoryPath = wish.categoryPath
        currencyCode = wish.currencyCode
        notes = wish.notes
        lookingForRawValue = wish.lookingForRawValue
        estimatedCostCents = wish.estimatedCostCents
        desireToOwn = wish.desireToOwn
        sortOrder = wish.sortOrder
        reverbProductID = wish.reverbProductID
        year = wish.year
        createdAt = wish.createdAt
        boughtDate = wish.boughtDate
        sellPlanCreatedAt = wish.sellPlanCreatedAt
        sellPlanCheckedAt = wish.sellPlanCheckedAt
        photos = PhotoSelection.inDisplayOrder(wish.photos ?? []).map(\.imageData)
        plannedSales = (wish.plannedSaleItems ?? []).map(\.name).sorted()
        soldToward = (wish.itemsSoldToward ?? []).map(\.name).sorted()
        boughtItem = wish.boughtItem?.name
    }

    /// Every entry in the store, bought ones included, in custom order, on a
    /// context of its own.
    static func all(in container: ModelContainer) throws -> [StoredWish] {
        try ModelContext(container)
            .fetch(FetchDescriptor<WishlistItem>(sortBy: [SortDescriptor(\.sortOrder), SortDescriptor(\.name)]))
            .map(StoredWish.init)
    }
}

/// 021 T006 (guard G9 and the summary half of G21) and T011 (G15, G22): the
/// wishlist import through `WishlistImportStore` (plan §8, Q11). Callers
/// save, so every persisted assertion saves and refetches on a **second**
/// `ModelContext`. Every row is invented, and every changed cell differs from
/// the field's default **and** from the entry's current value.
@Suite("Wishlist import store")
struct WishlistImportStoreTests {
    private let now = Date(timeIntervalSince1970: 1_780_000_000)

    // MARK: - G15: the four store-level guards

    /// Criterion 35 over 23 and 24: every optional field is filled, the row
    /// changes only the name, and every other stored field is what it was.
    /// Mutation: `wish.notes = changes.notes` outside its `if let` → the
    /// notes are erased → red.
    @Test func aRowChangingOnlyTheNameLeavesEveryOtherStoredFieldAsItWas() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let wish = fullWish(in: context)
        let id = wish.id
        try context.save()

        let summary = try commit(wishSheet([cells(of: wish, ["Name": "Summilux 35"])]), in: context)
        #expect(summary.updated == 1)
        #expect(summary.added == 0)

        let stored = try #require(try StoredWish.all(in: container).first)
        #expect(stored.name == "Summilux 35")

        #expect(stored.id == id)
        #expect(stored.categoryPath == "Photography/Lenses")
        #expect(stored.estimatedCostCents == 210_000)
        #expect(stored.currencyCode == "GBP")
        #expect(stored.desireToOwn == 3)
        #expect(stored.createdAt == instant(2019, 3, 9, hour: 15))
        #expect(stored.notes == "Version IV only")
        #expect(stored.reverbProductID == 160_322)
        #expect(stored.year == 1984)
        #expect(stored.lookingForRawValue == "used")
        #expect(stored.sortOrder == 7)
        #expect(stored.sellPlanCheckedAt == longAgo)
    }

    /// Criterion 35 over 24 and 25: an empty cost, an unreadable `Added` and
    /// an `N/A` for the notes each leave the stored value, the unreadable one
    /// counted. The row changes the year too, so it reaches `apply`.
    @Test func emptyUnreadableAndNACellsLeaveTheStoredValues() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let wish = fullWish(in: context)
        try context.save()

        let summary = try commit(wishSheet([cells(of: wish, [
            "Estimated Cost": "", "Added": "abc", "Notes": "N/A", "Year": "1991",
        ])]), in: context)
        #expect(summary.updated == 1)
        #expect(summary.unreadableOnUpdates == 1)
        #expect(summary.defaultedOnNew == 0)

        let stored = try #require(try StoredWish.all(in: container).first)
        #expect(stored.year == 1991)
        #expect(stored.estimatedCostCents == 210_000)
        #expect(stored.createdAt == instant(2019, 3, 9, hour: 15))
        #expect(stored.notes == "Version IV only")
    }

    /// Criterion 35 over 24: columns the file does not have.
    @Test func columnsMissingFromTheFileLeaveTheStoredValues() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let wish = fullWish(in: context)
        try context.save()

        let absent = ["Notes", "Year"]
        let own = Dictionary(uniqueKeysWithValues: zip(
            ExportSchema.wishlistHeaders, try cells(of: wish, ["Estimated Cost": "1950.00"])
        ))
        let header = ExportSchema.wishlistHeaders.filter { !absent.contains($0) }
        let sheet = try ImportSchema.wishlistSheet(
            from: file(header, [header.map { own[$0]! }]), timeZone: utc(), locale: Locale(identifier: "en_US")
        )
        let summary = try commit(sheet, in: context)
        #expect(summary.updated == 1)
        #expect(summary.unreadableOnUpdates == 0)

        let stored = try #require(try StoredWish.all(in: container).first)
        #expect(stored.estimatedCostCents == 195_000)
        #expect(stored.notes == "Version IV only")
        #expect(stored.year == 1984)
    }

    /// Criterion 35 over 26: no name is a skip for a new row, never for a
    /// match.
    @Test func aMatchedRowWithNoNameUpdatesTheRestAndKeepsTheName() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let wish = fullWish(in: context)
        try context.save()

        let summary = try commit(wishSheet([cells(of: wish, ["Name": "", "Notes": "Any version"])]), in: context)
        #expect(summary.updated == 1)
        #expect(summary.skipped.isEmpty)

        let stored = try #require(try StoredWish.all(in: container).first)
        #expect(stored.name == "Summicron 35")
        #expect(stored.notes == "Any version")
    }

    // MARK: - G15: what an unchanged row does

    /// Criterion 35 over 22: beside a row that changes something, an
    /// unchanged one writes nothing, and its unreadable cell is still
    /// counted; the same file again dirties no record.
    @Test func anUnchangedRowWritesNothingAtAll() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let changed = fullWish(in: context)
        let untouched = fullWish(name: "Rolleiflex", sortOrder: 8, in: context)
        try context.save()
        let before = StoredWish(untouched)

        let both = try wishSheet([
            cells(of: changed, ["Year": "1991"]),
            cells(of: untouched, ["Estimated Cost": "about 500"]),
        ])
        let summary = try commit(both, in: context)
        #expect(summary.updated == 1)
        #expect(summary.unchanged == 1)
        #expect(summary.unreadableOnUpdates == 1)

        let stored = try StoredWish.all(in: container)
        #expect(stored.map(\.year) == [1991, 1984])
        #expect(stored[1] == before)

        let again = try WishlistImportStore.plan(for: both, in: context, timeZone: utc(), now: now)
        #expect(again.summary.unchanged == 2)
        #expect(!again.summary.writesAnything)
        try WishlistImportStore.apply(again, in: context, now: now.addingTimeInterval(60))
        #expect(!context.hasChanges)
    }

    /// Criterion 35 over 22, plan §8's category rule. Mutation: canonicalise
    /// before comparing with the entry's own → red.
    @Test func twoStoredCasingsOfOneCategoryAreBothUnchanged() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let first = fullWish(name: "Telecaster", category: "Music/Guitars", in: context)
        let second = fullWish(name: "Stratocaster", category: "music/guitars", sortOrder: 8, in: context)
        second.createdAt = first.createdAt.addingTimeInterval(86_400)
        try context.save()

        let summary = try commit(wishSheet([cells(of: first), cells(of: second)]), in: context)
        #expect(summary.unchanged == 2)
        #expect(summary.updated == 0)
        #expect(try StoredWish.all(in: container).map(\.categoryPath) == ["Music/Guitars", "music/guitars"])
    }

    /// Criterion 35 over 23's category: a stored casing wins over the typed
    /// one — an item's too — and a path new to the store takes the file's
    /// first casing, whichever of an add and an update comes first. Mutation:
    /// `apply` writing an add's category as typed → red.
    @Test func anUpdatesCategoryTakesTheCasingAlreadyInUse() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        context.insert(Item(name: "Telecaster", categoryPath: "Music/Guitars"))
        let a = fullWish(name: "A", sortOrder: 1, in: context)
        let b = fullWish(name: "B", sortOrder: 2, in: context)
        let c = fullWish(name: "C", sortOrder: 3, in: context)
        try context.save()

        try commit(wishSheet([
            cells(of: a, ["Category": "music/GUITARS"]),
            cells(["Name": "New 1", "Category": "Audio/Desks"]),
            cells(of: b, ["Category": "audio/desks"]),
            cells(of: c, ["Category": "Home/Lamps"]),
            cells(["Name": "New 2", "Category": "home/lamps"]),
        ]), in: context)

        let paths = Dictionary(uniqueKeysWithValues: try StoredWish.all(in: container).map { ($0.name, $0.categoryPath) })
        #expect(paths == [
            "A": "Music/Guitars",
            "New 1": "Audio/Desks", "B": "Audio/Desks",
            "C": "Home/Lamps", "New 2": "Home/Lamps",
        ])
    }

    // MARK: - G15: which rows match

    /// Criterion 35 over 27: no Trove ID is a new row, whatever the name.
    @Test func aRowWithNoTroveIDIsAddedBesideAnEntryOfTheSameName() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let wish = fullWish(in: context)
        try context.save()
        let before = StoredWish(wish)

        let sheet = try wishSheet([cells(of: wish, ["Trove ID": "", "Notes": "Any version"])])
        #expect(try commit(sheet, in: context).added == 1)
        #expect(try commit(sheet, in: context).added == 1)

        let stored = try StoredWish.all(in: container)
        #expect(stored.map(\.name) == ["Summicron 35", "Summicron 35", "Summicron 35"])
        #expect(stored[0] == before)
        #expect(Set(stored.map(\.id)).count == 3)
    }

    /// Criterion 35 over 28: the code is kept, the market rows a deleted
    /// entry left under it are gone, another entry's are not, the same file
    /// again changes nothing and an edited one updates. Mutations: `id` not
    /// assigned → red; the kept-code clear skipped → red.
    @Test func anUnmatchedCodeIsKeptAndInheritsNoMarketRows() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let neighbour = fullWish(name: "Rolleiflex", in: context)
        let code = UUID()
        try StoredMarketRows.insert(for: code, kind: .wanted, in: context)
        try StoredMarketRows.insert(for: neighbour.id, kind: .wanted, in: context)
        try context.save()
        try #require(try StoredMarketRows.counts(for: code, in: ModelContext(container)) == [1, 1, 1])

        let sheet = try wishSheet([cells(["Name": "Vox AC15", "Trove ID": code.uuidString])])
        let summary = try commit(sheet, in: context)
        #expect(summary.added == 1)
        #expect(summary.keptCodeAdds == 1)
        #expect(try StoredWish.all(in: container).map(\.id) == [neighbour.id, code])
        #expect(try StoredMarketRows.counts(for: code, in: ModelContext(container)) == [0, 0, 0])
        #expect(try StoredMarketRows.counts(for: neighbour.id, in: ModelContext(container)) == [1, 1, 1])

        let before = try StoredWish.all(in: container)
        let again = try commit(sheet, in: context)
        #expect(again.added == 0)
        #expect(again.updated == 0)
        #expect(again.unchanged == 1)
        #expect(try StoredWish.all(in: container) == before)

        let edited = try commit(
            wishSheet([cells(["Name": "Vox AC15", "Trove ID": code.uuidString, "Year": "1963"])]), in: context
        )
        #expect(edited.added == 0)
        #expect(edited.updated == 1)
        #expect(try StoredWish.all(in: container).map(\.year) == [1984, 1963])
    }

    /// Criterion 35 over 29.
    @Test func twoRowsSharingAStoredCodeAreBothListedAndTheEntryIsUntouched() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let wish = fullWish(in: context)
        try context.save()
        let before = StoredWish(wish)

        let summary = try commit(wishSheet([
            cells(of: wish, ["Notes": "Any version"]),
            cells(["Name": "Vox AC15"]),
            cells(of: wish, ["Name": "Summicron 35 copy"]),
        ]), in: context)
        #expect(summary.added == 1)
        #expect(summary.updated == 0)
        #expect(summary.skipped == [
            SkippedRow(rowNumber: 2, reason: "same Trove ID as row 4"),
            SkippedRow(rowNumber: 4, reason: "same Trove ID as row 2"),
        ])

        let stored = try StoredWish.all(in: container)
        #expect(stored.map(\.name) == ["Summicron 35", "Vox AC15"])
        #expect(stored[0] == before)
    }

    /// Criterion 35 over 29, T012a: a row wider than the header is left out for its
    /// width, and its code still counts as shared, so the ordinary row
    /// carrying it isn't applied either. Mutation: the store not passing
    /// `overWideCodes` to `outcomes` → red.
    @Test func aCodeAlsoOnARowWiderThanTheHeaderIsNotAppliedToTheEntry() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let original = fullWish(in: context)
        try context.save()
        let before = StoredWish(original)

        let summary = try commit(wishSheet([
            cells(of: original, ["Notes": "Any version"]),
            cells(of: original, ["Name": "Summicron 35 copy"]) + ["stray"],
        ]), in: context)
        #expect(summary.updated == 0)
        #expect(!summary.writesAnything)
        #expect(summary.skipped == [
            SkippedRow(rowNumber: 2, reason: "same Trove ID as row 3"),
            SkippedRow(rowNumber: 3, reason: "more columns than the header"),
        ])
        #expect(ImportCopy.confirmationLines(summary: summary, target: .wishlist, recounted: false)
            .contains("Clear the Trove ID on the row that's a new item."))
        #expect(try StoredWish.all(in: container) == [before])
    }

    /// The other side of the rule: over-wide rows whose code no ordinary row
    /// carries, two of them sharing one, change nothing for the rows around
    /// them, and each row still gets its own outcome. Mutation: the over-wide
    /// codes passed ahead of the rows' → every outcome shifts → red.
    @Test func overWideRowsLeaveTheRowsAroundThemAlone() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let first = fullWish(name: "First", sortOrder: 1, in: context)
        let second = fullWish(name: "Second", sortOrder: 2, in: context)
        let wideOnly = fullWish(name: "Third", sortOrder: 3, in: context)
        try context.save()
        let before = StoredWish(wideOnly)

        let summary = try commit(wishSheet([
            cells(of: wideOnly, ["Notes": "Any version"]) + ["stray"],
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

        let stored = try StoredWish.all(in: container)
        #expect(stored.map(\.name) == ["First", "Second", "Third", "Vox AC15"])
        #expect(stored.prefix(2).map(\.notes) == ["First from the file", "Second from the file"])
        #expect(stored[2] == before)
    }

    /// A stray comma mid-row moves the code out from under its column, so that
    /// row has no readable code to share. Mutation: `wishlistSheet` taking the
    /// code from any cell → red.
    @Test func anOverWideRowWhoseCodeHasMovedSharesNothing() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let wish = fullWish(in: context)
        try context.save()

        var moved = try cells(of: wish, ["Name": "Summicron 35 copy"])
        moved.insert("stray", at: 1)
        let summary = try commit(wishSheet([cells(of: wish, ["Notes": "Any version"]), moved]), in: context)
        #expect(summary.updated == 1)
        #expect(summary.skipped == [SkippedRow(rowNumber: 3, reason: "more columns than the header")])
        #expect(try StoredWish.all(in: container).map(\.notes) == ["Any version"])
    }

    /// Criterion 35 over 30.
    @Test func textThatIsNotACodeAddsTheRowWithAFreshCodeAndIsCounted() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let wish = fullWish(in: context)
        try context.save()

        let summary = try commit(wishSheet([cells(["Name": "Vox AC15", "Trove ID": "abc"])]), in: context)
        #expect(summary.added == 1)
        #expect(summary.defaultedOnNew == 1)
        #expect(summary.keptCodeAdds == 0)

        let stored = try StoredWish.all(in: container)
        #expect(stored.map(\.name) == ["Summicron 35", "Vox AC15"])
        #expect(stored[1].id != wish.id)
    }

    /// Criterion 42's import half, on the wishlist (spec Decision 18): two
    /// entries still wanted share a code.
    @Test func aCodeTwoWantedEntriesShareTouchesNeither() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let first = fullWish(in: context)
        let second = fullWish(name: "Summicron 35 again", sortOrder: 8, in: context)
        second.id = first.id
        try context.save()
        let before = [StoredWish(first), StoredWish(second)]

        let summary = try commit(wishSheet([cells(of: first, ["Notes": "Any version"])]), in: context)
        #expect(!summary.writesAnything)
        #expect(summary.skipped == [SkippedRow(rowNumber: 2, reason: "its Trove ID matches more than one item")])
        #expect(try StoredWish.all(in: container) == before)
    }

    /// Criterion 44 (spec Decision 20). Mutation: item ids left out of
    /// `refused` → the row is added → red.
    @Test func anItemsCodeInAWishlistFileIsLeftOut() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let item = Item(name: "Leica M6", purchasePriceCents: 290_000, serialNumber: "1234567", notes: "First owner")
        context.insert(item)
        fullWish(in: context)
        try context.save()
        let items = try StoredItem.all(in: container)
        let wishes = try StoredWish.all(in: container)

        let summary = try commit(wishSheet([
            cells(["Name": "Leica M7", "Estimated Cost": "3100.00", "Trove ID": item.id.uuidString]),
        ]), in: context)
        #expect(!summary.writesAnything)
        #expect(summary.keptCodeAdds == 0)
        #expect(summary.skipped == [SkippedRow(rowNumber: 2, reason: "its Trove ID belongs to the other list")])
        #expect(try StoredItem.all(in: container) == items)
        #expect(try StoredWish.all(in: container) == wishes)
    }

    /// Criterion 45 (spec Decision 21): the row changes the cost and is still
    /// left out, beside a wanted entry's row that applies. Mutations: bought
    /// ids left out of `refused` → the row is added as a second entry → red;
    /// a bought entry matched and updated → red.
    @Test func aBoughtEntrysRowIsLeftOutAndTheEntryIsUntouched() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let wanted = fullWish(name: "Rolleiflex", sortOrder: 3, in: context)
        let bought = fullWish(in: context)
        try context.save()
        try WishlistPurchaseStore.markBought(
            bought, purchase: Purchase(date: now, priceCents: 250_000, location: nil, condition: .good),
            at: now, in: context
        )
        try context.save()
        let items = try StoredItem.all(in: container)
        let before = try StoredWish.all(in: container)
        try #require(before.map(\.boughtItem) == [nil, "Summicron 35"])
        try #require(before[1].boughtDate == now)

        let summary = try commit(wishSheet([
            cells(of: bought, ["Estimated Cost": "1950.00"]),
            cells(of: wanted, ["Year": "1991"]),
        ]), in: context)
        #expect(summary.added == 0)
        #expect(summary.updated == 1)
        #expect(summary.skipped == [SkippedRow(rowNumber: 2, reason: "already bought")])

        let stored = try StoredWish.all(in: container)
        #expect(stored.count == 2)
        #expect(stored[0].year == 1991)
        #expect(stored[1] == before[1])
        #expect(try StoredItem.all(in: container) == items)
    }

    /// Criterion 35 over 31.
    @Test func entriesAbsentFromTheFileAreAsTheyWere() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let wishes = (0..<5).map { fullWish(name: "Wish \($0)", sortOrder: $0, in: context) }
        try context.save()
        var expected = wishes.map(StoredWish.init)
        expected[2].year = 1991

        try commit(wishSheet([cells(of: wishes[2], ["Year": "1991"])]), in: context)
        #expect(try StoredWish.all(in: container) == expected)
    }

    // MARK: - G15: what an update never touches

    /// Criterion 35 over 32: photos, the sell plan and its selection, the
    /// sales made toward it, custom order and the market rows survive an
    /// update; new rows append in file order. Mutations: `sortOrder`
    /// rewritten on update → red; the product clear run on every update →
    /// red.
    @Test func anUpdateKeepsPhotosTheSellPlanOrderAndMarketRows() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let wish = fullWish(sortOrder: 3, in: context)
        wish.photos = [Photo(imageData: Data([1]), sortOrder: 0), Photo(imageData: Data([2]), sortOrder: 1)]
        SellPlanStore.create(for: wish, at: longAgo)
        let candidate = Item(name: "Telecaster")
        let sold = Item(name: "Blues Junior")
        context.insert(candidate)
        context.insert(sold)
        wish.plannedSaleItems = [candidate]
        sold.sale = Sale(date: longAgo, priceCents: 55_000, location: nil, note: nil)
        sold.soldTowardWishlistItem = wish
        context.insert(WishlistItem(name: "A film body", sortOrder: 9))
        try StoredMarketRows.insert(for: wish.id, kind: .wanted, in: context)
        try context.save()
        let id = wish.id
        var expected = StoredWish(wish)
        try #require(expected.photos.count == 2)
        try #require(expected.plannedSales == ["Telecaster"])
        try #require(expected.soldToward == ["Blues Junior"])
        try #require(expected.sellPlanCreatedAt == longAgo)
        expected.notes = "Any version"

        try commit(wishSheet([
            cells(["Name": "New 1"]),
            cells(of: wish, ["Notes": "Any version"]),
            cells(["Name": "New 2"]),
        ]), in: context)

        let stored = try StoredWish.all(in: container)
        #expect(stored[0] == expected)
        #expect(stored.map(\.name) == ["Summicron 35", "A film body", "New 1", "New 2"])
        #expect(stored.map(\.sortOrder) == [3, 9, 10, 11])
        #expect(try StoredMarketRows.counts(for: id, in: ModelContext(container)) == [1, 1, 1])
    }

    /// Criterion 35 over 32's exception (P11). Mutation: the product clear
    /// skipped → red.
    @Test func aChangedReverbProductClearsThatEntrysMarketRowsAndNobodyElses() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let wish = fullWish(in: context)
        let neighbour = fullWish(name: "Rolleiflex", sortOrder: 8, in: context)
        try StoredMarketRows.insert(for: wish.id, kind: .wanted, in: context)
        try StoredMarketRows.insert(for: neighbour.id, kind: .wanted, in: context)
        try context.save()

        try commit(wishSheet([
            cells(of: wish, ["Reverb Product ID": "998877"]),
            cells(of: neighbour, ["Year": "1991"]),
        ]), in: context)

        #expect(try StoredWish.all(in: container).map(\.reverbProductID) == [998_877, 160_322])
        #expect(try StoredMarketRows.counts(for: wish.id, in: ModelContext(container)) == [0, 0, 0])
        #expect(try StoredMarketRows.counts(for: neighbour.id, in: ModelContext(container)) == [1, 1, 1])
    }

    // MARK: - G22: the kept codes

    /// Criterion 43: only the rows **added keeping a code** are counted.
    /// Mutations: every code-carrying row counted, every add counted, or a
    /// skipped row counted — the bought entry's or the nameless one → red.
    @Test func keptCodeAddsCountsOnlyTheRowsAddedKeepingACode() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let wanted = fullWish(name: "A", sortOrder: 0, in: context)
        let bought = fullWish(name: "B", sortOrder: 1, in: context)
        try WishlistPurchaseStore.markBought(
            bought, purchase: Purchase(date: now, priceCents: 250_000, location: nil, condition: .good),
            at: now, in: context
        )
        try context.save()
        func summary(_ rows: [[String]]) throws -> ImportSummary {
            try WishlistImportStore.plan(for: wishSheet(rows), in: context, timeZone: utc(), now: now).summary
        }

        let mixed = try summary([
            cells(of: wanted), cells(["Name": "C", "Trove ID": UUID().uuidString]), cells(["Name": "D"]),
        ])
        #expect(mixed.added == 2)
        #expect(mixed.unchanged == 1)
        #expect(mixed.keptCodeAdds == 1)

        let matching = try summary([cells(of: wanted, ["Year": "1991"])])
        #expect(matching.updated == 1)
        #expect(matching.keptCodeAdds == 0)

        let withoutCodes = try summary([cells(["Name": "C"]), cells(["Name": "D"])])
        #expect(withoutCodes.added == 2)
        #expect(withoutCodes.keptCodeAdds == 0)

        let alreadyBought = try summary([cells(of: bought), cells(["Name": "C"])])
        #expect(alreadyBought.skipped == [SkippedRow(rowNumber: 2, reason: "already bought")])
        #expect(alreadyBought.added == 1)
        #expect(alreadyBought.keptCodeAdds == 0)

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

    /// As on the items side: `includingPhoto: false` does not read
    /// `item.photos` — observed, with the default as the control.
    @Test func theComparisonSnapshotReadsNoPhoto() throws {
        let context = try makeInMemoryContext()
        let wish = fullWish(in: context)
        let attribution = StockPhotoAttribution(
            author: "A. Author", licenseName: "CC BY-SA 4.0", sourceURL: URL(string: "https://example.com/a")!
        )
        wish.photos = [Photo.fetched(imageData: Data([1]), attribution: attribution, sortOrder: 0)]
        try context.save()

        func record(includingPhoto: Bool) -> (record: WishlistExportRecord, readPhotos: Bool) {
            let fired = Mutex(false)
            let record = withObservationTracking {
                WishlistExportRecord(item: wish, includingPhoto: includingPhoto)
            } onChange: {
                fired.withLock { $0 = true }
            }
            let photos = wish.photos
            wish.photos = photos
            return (record, fired.withLock { $0 })
        }

        let exported = record(includingPhoto: true)
        #expect(exported.record.firstPhotoID != nil)
        #expect(exported.record.firstPhotoAttribution == attribution)
        #expect(exported.readPhotos)
        #expect(WishlistExportRecord(item: wish).firstPhotoID == exported.record.firstPhotoID)

        let compared = record(includingPhoto: false)
        #expect(compared.record.firstPhotoID == nil)
        #expect(compared.record.firstPhotoAttribution == nil)
        #expect(!compared.readPhotos)
        #expect(compared.record.notes == "Version IV only")
    }

    // MARK: - The add path (T006)

    /// After every stored position — a bought entry's included (015 plan
    /// §4) — in file order.
    @Test func rowsLandAfterTheExistingWishlistInFileOrder() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        context.insert(WishlistItem(name: "Vox AC15", sortOrder: 3))
        let bought = WishlistItem(name: "Rickenbacker 330", sortOrder: 7)
        context.insert(bought)
        try WishlistPurchaseStore.markBought(
            bought, purchase: Purchase(date: now, priceCents: 250_000, location: nil, condition: .good),
            at: now, in: context
        )
        try context.save()

        let sheet = try wishSheet([
            cells(["Name": "Leica Q2"]),
            cells(["Name": "Fuji X100V"]),
            cells(["Name": "Ricoh GR III"]),
        ])
        try commit(sheet, in: context)

        let stored = try ModelContext(container).fetch(FetchDescriptor<WishlistItem>())
        let order = Dictionary(uniqueKeysWithValues: stored.map { ($0.name, $0.sortOrder) })
        #expect(order["Vox AC15"] == 3)
        #expect(order["Rickenbacker 330"] == 7)
        #expect(order["Leica Q2"] == 8)
        #expect(order["Fuji X100V"] == 9)
        #expect(order["Ricoh GR III"] == 10)
    }

    /// `Added` restores `createdAt` — a date far from `now` and from the
    /// moment the test runs.
    @Test func addedIsTheRowsDate() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let sheet = try wishSheet([cells(["Name": "Leica Q2", "Added": "2019-11-04"])])
        try commit(sheet, in: context)

        let wish = try #require(try ModelContext(container).fetch(FetchDescriptor<WishlistItem>()).first)
        #expect(wish.createdAt == day(2019, 11, 4))
    }

    @Test func aCasingVariantTakesTheExistingPathsCasing() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        context.insert(WishlistItem(name: "Vox AC15", categoryPath: "Music/Amps"))
        try context.save()

        let sheet = try wishSheet([
            cells(["Name": "Fender Princeton", "Category": "music/AMPS"]),
            cells(["Name": "Leica Q2", "Category": "Photo/Compacts"]),
            cells(["Name": "Ricoh GR III", "Category": "photo/compacts"]),
        ])
        try commit(sheet, in: context)

        let stored = try ModelContext(container).fetch(FetchDescriptor<WishlistItem>())
        let paths = Dictionary(uniqueKeysWithValues: stored.map { ($0.name, $0.categoryPath) })
        #expect(paths["Fender Princeton"] == "Music/Amps")
        #expect(paths["Leica Q2"] == "Photo/Compacts")
        #expect(paths["Ricoh GR III"] == "Photo/Compacts")
    }

    @Test func theSummaryCarriesTheSheetsCounts() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        // No `Desire to Own` column; `Mount` is not one of Trove's.
        let header = ["Trove ID", "Name", "Estimated Cost", "Added", "Mount"]
        let sheet = try ImportSchema.wishlistSheet(from: file(header, [
            ["", "Leica Q2", "4250.00", "03/04/2025", "L"],
            ["", "Fuji X100V", "abc", "05/06/2025", ""],
            [UUID().uuidString, "", "", "", ""],
            ["", "Total", "4250.00", "", ""],
            ["", "Ricoh GR III", "900", "07/08/2025", "", "extra"],
            ["", "", "100", "07/08/2025", ""],
            ["", "Pentax 17", "", "", ""],
        ]), timeZone: utc(), locale: Locale(identifier: "en_US"))

        let plan = try WishlistImportStore.plan(for: sheet, in: context, timeZone: utc(), now: now)
        #expect(!context.hasChanges)

        let summary = plan.summary
        #expect(plan.adds.map(\.row.record.name) == ["Leica Q2", "Fuji X100V", "Pentax 17"])
        #expect(summary.added == 3)
        #expect(summary.skipped == [
            SkippedRow(rowNumber: 4, reason: "no name"),
            SkippedRow(rowNumber: 6, reason: "more columns than the header"),
            SkippedRow(rowNumber: 7, reason: "no name"),
        ])
        // One unreadable cost; then an empty cost and an empty `Added`. The
        // missing `Desire to Own` column counts nothing.
        #expect(summary.defaultedOnNew == 3)
        #expect(summary.unusedColumns == ["Mount"])
        #expect(summary.unusedColumns == sheet.unusedColumns)
        #expect(summary.totalsRows == [5])
        #expect(summary.regionDateOrder == .monthFirst)
        #expect(summary.regionDateOrder == sheet.regionDateOrder)
        #expect(summary.missingDefaultColumns == ["Desire to Own"])
        #expect(summary.updated == 0)
        #expect(summary.unchanged == 0)
        #expect(summary.keptCodeAdds == 0)
    }

    // MARK: - G25: what the review shows

    /// As on the items side, a bought entry's skipped row included.
    /// Mutations: the file's name shown for the renamed entry → red; the
    /// updates sorted by name → red.
    @Test func theReviewListsUpdatesByStoredNameAndAddsInFileOrder() throws {
        let context = ModelContext(try makeInMemoryContainer())
        let leica = fullWish(name: "Leica Q2", sortOrder: 0, in: context)
        let canon = fullWish(name: "Canon P", sortOrder: 1, in: context)
        let rollei = fullWish(name: "Rolleiflex", sortOrder: 2, in: context)
        let nikon = fullWish(name: "Nikon F2", sortOrder: 3, in: context)
        let bought = fullWish(name: "Pentax 17", sortOrder: 4, in: context)
        try WishlistPurchaseStore.markBought(
            bought, purchase: Purchase(date: now, priceCents: 250_000, location: nil, condition: .good),
            at: now, in: context
        )
        try context.save()

        let review = try WishlistImportStore.plan(for: wishSheet([
            cells(["Name": "Vox AC15"]),
            cells(of: rollei, ["Year": "1991"]),
            cells(of: nikon),
            cells(of: leica, ["Name": "Leica Q3", "Estimated Cost": "2200.50"]),
            cells(["Name": "Ampeg B-15"]),
            cells(of: bought, ["Year": "1991"]),
            cells(of: canon, ["Notes": "Any version"]),
        ]), in: context, timeZone: utc(), now: now).review

        #expect(review.updates == [
            ImportReview.Update(name: "Rolleiflex", fields: [
                ImportReview.Field(label: "Year", old: "1984", new: "1991"),
            ]),
            ImportReview.Update(name: "Leica Q2", fields: [
                ImportReview.Field(label: "Name", old: "Leica Q2", new: "Leica Q3"),
                ImportReview.Field(label: "Estimated Cost", old: "£2,100", new: "£2,200.50"),
            ]),
            ImportReview.Update(name: "Canon P", fields: [
                ImportReview.Field(label: "Notes", old: "Version IV only", new: "Any version"),
            ]),
        ])
        #expect(review.addedNames == ["Vox AC15", "Ampeg B-15"])
        #expect(review.summary == ImportSummary(
            added: 2, updated: 3, unchanged: 1, skipped: [SkippedRow(rowNumber: 7, reason: "already bought")]
        ))
    }

    /// **Shown equals written**, as on the items side. Mutations: two
    /// assignments crossed in `apply` → red; the fields computed when read →
    /// red.
    @Test func whatTheReviewShowedIsWhatIsStored() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let wish = fullWish(in: context)
        try context.save()
        let original = try cells(of: wish)

        let first = try WishlistImportStore.plan(for: wishSheet([cells(of: wish, [
            "Name": "Summilux 35", "Category": "Photography/Primes", "Estimated Cost": "3200.25",
            "Currency": "EUR", "Desire to Own": "1", "Added": "2024-01-20", "Notes": "Any version",
            "Reverb Product ID": "998877", "Year": "1991", "Looking For": "new",
        ])]), in: context, timeZone: utc(), now: now)
        try WishlistImportStore.apply(first, in: context, now: now)
        try context.save()
        let shown = try #require(first.review.updates.first)
        #expect(shown.name == "Summicron 35")
        #expect(shown.fields.map(\.label) == ExportSchema.wishlistHeaders.filter { $0 != ExportSchema.troveIDHeader })

        let second = try WishlistImportStore.plan(
            for: wishSheet([original]), in: ModelContext(container), timeZone: utc(), now: now
        )
        let back = try #require(second.review.updates.first)
        #expect(back.name == "Summilux 35")
        #expect(back.fields.map(\.label) == shown.fields.map(\.label))
        #expect(back.fields.map(\.old) == shown.fields.map(\.new))
        #expect(back.fields.map(\.new) == shown.fields.map(\.old))
    }

    // MARK: - Helpers

    /// Plan, apply, then the caller's save.
    @discardableResult
    private func commit(_ sheet: WishlistImportSheet, in context: ModelContext) throws -> ImportSummary {
        let plan = try WishlistImportStore.plan(for: sheet, in: context, timeZone: utc(), now: now)
        try WishlistImportStore.apply(plan, in: context, now: now)
        try context.save()
        return plan.summary
    }

    private var longAgo: Date { Date(timeIntervalSince1970: 1_600_000_000) }

    /// An entry with every field filled, none at its default, `createdAt`
    /// carrying a time of day. Inserted, not saved.
    @discardableResult
    private func fullWish(
        name: String = "Summicron 35", category: String = "Photography/Lenses",
        sortOrder: Int = 7, in context: ModelContext
    ) -> WishlistItem {
        let wish = WishlistItem(
            name: name, categoryPath: category, estimatedCostCents: 210_000, currencyCode: "GBP",
            notes: "Version IV only", desireToOwn: 3, sortOrder: sortOrder,
            reverbProductID: 160_322, year: 1984, lookingFor: .used
        )
        wish.createdAt = instant(2019, 3, 9, hour: 15)
        wish.sellPlanCheckedAt = longAgo
        context.insert(wish)
        return wish
    }

    /// The entry's own exported row, with `changes` laid over it by header.
    private func cells(of wish: WishlistItem, _ changes: [String: String] = [:]) throws -> [String] {
        try #require(changes.keys.allSatisfy(ExportSchema.wishlistHeaders.contains))
        let own = ExportSchema.row(from: WishlistExportRecord(item: wish), timeZone: utc())
        return zip(ExportSchema.wishlistHeaders, own).map { changes[$0] ?? $1 }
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

    private func wishSheet(_ dataRows: [[String]]) throws -> WishlistImportSheet {
        try ImportSchema.wishlistSheet(
            from: file(ExportSchema.wishlistHeaders, dataRows), timeZone: utc(), locale: Locale(identifier: "en_US")
        )
    }

    /// One valid row in `ExportSchema.wishlistHeaders` order, keyed by header.
    private func cells(_ changes: [String: String]) -> [String] {
        var byHeader = [
            "Name": "Leica Q2",
            "Category": "",
            "Estimated Cost": "4250.00",
            "Currency": "USD",
            "Desire to Own": "3",
            "Added": "2025-11-04",
            "Notes": "",
            "Reverb Product ID": "",
            "Year": "",
            "Looking For": "",
            "Trove ID": "",
        ]
        byHeader.merge(changes) { _, new in new }
        return ExportSchema.wishlistHeaders.map { byHeader[$0]! }
    }
}
