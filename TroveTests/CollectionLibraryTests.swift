import Foundation
import SwiftData
import Testing
@testable import Trove

/// Noon in UTC on 2026-12-22. Never `.now`.
private let noon = Date(timeIntervalSince1970: 1_797_940_800)
private let day: TimeInterval = 86_400

@discardableResult
private func piece(
    _ name: String, _ path: String = "Photo/Lenses", paid: Int = 100, value: Int? = nil,
    soldFor: Int? = nil, soldDaysAgo: Double = 1, createdDaysAgo: Double = 0, id: UUID = UUID(),
    into context: ModelContext
) -> Item {
    let item = Item(
        name: name, categoryPath: path, purchasePriceCents: paid,
        purchaseDate: noon - 400 * day, currentValueCents: value, valueCountsFrom: noon - 200 * day
    )
    item.id = id
    item.createdAt = noon - createdDaysAgo * day
    if let soldFor {
        item.sale = Sale(date: noon - soldDaysAgo * day, priceCents: soldFor, location: nil, note: nil)
    }
    context.insert(item)
    return item
}

@discardableResult
private func wish(
    _ name: String, _ path: String = "Photo/Lenses", howSoon: Int = 2, sortOrder: Int = 0,
    into context: ModelContext
) -> WishlistItem {
    let wish = WishlistItem(
        name: name, categoryPath: path, estimatedCostCents: 5_000, desireToOwn: howSoon, sortOrder: sortOrder)
    context.insert(wish)
    return wish
}

private func library(_ context: ModelContext, syncMonitor: SyncMonitor = .notSyncing) -> CollectionLibrary {
    CollectionLibrary(modelContext: context, syncMonitor: syncMonitor, now: { noon }, timeZone: .gmt)
}

private func loaded(_ context: ModelContext) -> CollectionLibrary {
    let library = library(context)
    library.load()
    return library
}

/// `026` plan §4 (G1, G6): what the library makes of the stored rows.
@Suite("Collection library, its figures")
struct CollectionLibraryTests {
    enum Seed: CaseIterable {
        case sellPlan, sold, plans, sharedID, look, collection

        func write(into context: ModelContext) throws {
            switch self {
            case .sellPlan: try UITestSeed.sellPlan(into: context, now: noon)
            case .sold: try UITestSeed.sold(into: context, now: noon)
            case .plans: try UITestSeed.plans(into: context, now: noon)
            case .sharedID: try UITestSeed.sharedID(into: context, now: noon)
            case .look: try UITestSeed.look(into: context, now: noon)
            case .collection: try UITestSeed.collection(into: context, now: noon)
            }
        }

        /// Added up by hand from the seeds.
        var expected: (count: Int, unvalued: Int, value: Int, paid: Int, gain: Int, sales: SaleTotals) {
            switch self {
            case .sellPlan:
                (4, 0, 202_000, 235_000, -33_000, .init(count: 0, proceedsCents: 0, realisedDeltaCents: 0))
            case .sold:
                (1, 0, 260_000, 220_000, 40_000, .init(count: 2, proceedsCents: 180_000, realisedDeltaCents: 20_000))
            case .plans:
                (4, 0, 448_000, 438_000, 10_000, .init(count: 2, proceedsCents: 140_000, realisedDeltaCents: 40_000))
            case .sharedID:
                (3, 0, 585_000, 510_000, 75_000, .init(count: 4, proceedsCents: 950_000, realisedDeltaCents: 160_000))
            case .look:
                (8, 1, 2_168_000, 1_974_800, 193_200, .init(count: 2, proceedsCents: 205_000, realisedDeltaCents: -89_900))
            case .collection:
                (90, 6, 11_726_500, 13_035_600, -1_309_100, .init(count: 12, proceedsCents: 1_663_000, realisedDeltaCents: -326_300))
            }
        }
    }

    /// Criterion 3. The Overview's view model is asked while it still exists.
    @Test(arguments: Seed.allCases)
    func theFiguresAreTheOverviews(seed: Seed) throws {
        let context = try makeInMemoryContext()
        try seed.write(into: context)
        let library = loaded(context)
        let overview = DashboardViewModel(modelContext: context, now: { noon })
        overview.load()

        let total = library.total
        let expected = seed.expected
        #expect(total.count == expected.count)
        #expect(total.unvaluedCount == expected.unvalued)
        #expect(total.valueCents == expected.value)
        #expect(total.paidCents == expected.paid)
        #expect(total.gainCents == expected.gain)
        #expect(total.sales == expected.sales)

        #expect(total.count == overview.totalItemCount)
        #expect(total.unvaluedCount == overview.unvaluedCount)
        #expect(total.valueCents == overview.totalCurrentValueCents)
        #expect(total.paidCents == overview.totalSpentCents)
        #expect(total.gainCents == overview.valueDeltaCents)
        #expect(total.sales == overview.soldTotals)

        let owned = library.categories.filter { $0.figures.count > 0 }
        #expect(owned.map(\.name) == overview.breakdown.map(\.label))
        #expect(owned.map(\.figures.count) == overview.breakdown.map(\.itemCount))
        #expect(owned.map(\.figures.valueCents) == overview.breakdown.map(\.currentValueCents))
        #expect(owned.map(\.figures.paidCents) == overview.breakdown.map(\.spentCents))
        #expect(owned.map(\.share) == overview.breakdown.map { overview.valueShare(of: $0) })
    }

    /// The line's end is the total above it, whichever way each is added up.
    @Test(arguments: Seed.allCases)
    func theLineEndsAtTheTotal(seed: Seed) throws {
        let context = try makeInMemoryContext()
        try seed.write(into: context)
        let library = loaded(context)
        let worths = (library.owned + library.sold).compactMap(\.worth)
        let line = try #require(ValueLine(worths, from: nil, today: library.today))
        #expect(line.endCents == library.total.valueCents)
    }

    /// Criterion 7. Each path is owned once and sold once.
    @Test func fortyPathsAreEachInExactlyOneCategory() throws {
        let paths: [String: [String]] = [
            "photo": [
                "Photo", "photo", "PHOTO", "Photo/", "/Photo", "Photo/Lenses", "photo/lenses", "PHOTO/LENSES",
                "Photo//Lenses", "//Photo/Lenses", " Photo / Lenses ", "Photo/Lenses/Sony E", "Photo/Lenses/Sony E/Zoom",
                "Photo/Cameras", "Photo/ /Cameras", "\tPhoto\n/Cameras/Film",
            ],
            "photography": ["Photography", "Photography/Lenses", "photography/lenses"],
            "pc components": ["PC Components", "PC  Components/RAM", "pc components", "PC\u{A0}Components"],
            "caf\u{E9}": ["Caf\u{E9}", "Cafe\u{301}/Cups"],
            "music": ["Music", "Music/Guitars/Electric", "music/Amps", "MUSIC"],
            "no category": ["No category", "no category/No type"],
            "カメラ": ["カメラ/レンズ"],
            "hi-fi & audio": ["Hi-Fi & Audio/Amps (tube)"],
            "": ["", "/", "//", "  ", " / / ", "\t", "\n/"],
        ]
        #expect(paths.values.map(\.count).reduce(0, +) == 40)

        let context = try makeInMemoryContext()
        for path in paths.values.joined() {
            piece("Owned", path, paid: 60, value: 100, into: context)
            piece("Sold", path, paid: 60, soldFor: 70, into: context)
        }
        let library = loaded(context)

        #expect(library.categories.count == paths.count)
        for (key, expected) in paths {
            let categories = library.categories.filter { $0.key == key }
            try #require(categories.count == 1, "\(key)")
            #expect(categories[0].figures.count == expected.count, "\(key)")
            #expect(categories[0].figures.sales.count == expected.count, "\(key)")
            #expect(Set(library.owned.filter { $0.place.categoryKey == key }.map(\.path)) == Set(expected))
            #expect(Set(library.sold.filter { $0.place.categoryKey == key }.map(\.path)) == Set(expected))
        }
        #expect(library.categories.map(\.figures.valueCents).reduce(0, +) == 4_000)
        #expect(library.total.valueCents == 4_000)
        #expect(library.categories.map(\.figures.sales.realisedDeltaCents).reduce(0, +) == 400)
        #expect(library.total.sales.realisedDeltaCents == 400)
    }

    // MARK: - Categories

    @Test func categoriesGoByValueThenNameAndThoseAllSoldComeLast() throws {
        let context = try makeInMemoryContext()
        piece("Sold", "Zithers", value: 9_000, soldFor: 9_000, into: context)
        piece("Sold", "Bikes", value: 100, soldFor: 100, into: context)
        piece("No value", "Watches", into: context)
        piece("No value", "Displays", into: context)
        piece("A", "Photo", value: 300, into: context)
        piece("B", "music", value: 500, into: context)
        piece("C", "Audio", value: 300, into: context)
        #expect(loaded(context).categories.map(\.name) == [
            "music", "Audio", "Photo", "Displays", "Watches", "Bikes", "Zithers",
        ])
    }

    /// And the one a person called that is another.
    @Test func piecesWithNoCategoryAreInOneOfTheirOwn() throws {
        let context = try makeInMemoryContext()
        piece("A", "", value: 200, into: context)
        piece("B", " / ", value: 200, into: context)
        piece("C", "No category/Odds", value: 100, into: context)
        let categories = loaded(context).categories
        #expect(categories.map(\.key) == ["", "no category"])
        #expect(categories.map(\.name) == ["No category", "No category"])
        #expect(categories.map(\.figures.count) == [2, 1])
        #expect(categories[0].typeNames == ["": "No type"])
        #expect(categories[0].mainTypes.isEmpty)
    }

    /// Owned or sold, and never a wish's.
    @Test func aNameIsSpelledAsItsEarliestPieceSpellsIt() throws {
        let context = try makeInMemoryContext()
        piece("A", "PHOTO/lenses", value: 100, createdDaysAgo: 5, into: context)
        piece("B", "Photo/Lenses", soldFor: 100, createdDaysAgo: 20, into: context)
        piece("C", "photo/LENSES", value: 100, createdDaysAgo: 10, into: context)
        piece("D", "photo/cameras", value: 50, createdDaysAgo: 1, into: context)
        wish("E", "pHOTO/lENSES", into: context).createdAt = noon - 90 * day
        let category = try #require(loaded(context).categories.first)
        #expect(category.name == "Photo")
        #expect(category.typeNames == ["lenses": "Lenses", "cameras": "cameras"])
        #expect(category.mainTypes == ["Lenses", "cameras"])
    }

    @Test func twoPiecesCreatedAtOnceAreToldApartByID() throws {
        let ids = (0..<6).map { UUID(uuidString: "00000000-0000-0000-0000-00000000000\($0)")! }
        let spellings = ["PHoto", "PhOto", "PhoTo", "PhotO", "pHOTO", "photo"]
        let context = try makeInMemoryContext()
        for (id, spelling) in zip(ids, spellings).reversed() {
            piece("Same", spelling, value: 100, id: id, into: context)
        }
        let library = loaded(context)
        #expect(library.categories.map(\.name) == ["PHoto"])
        #expect(library.owned.map(\.itemID) == ids)
    }

    @Test func aCategoryShowsItsFourMostValuableAndThreeMainTypes() throws {
        let context = try makeInMemoryContext()
        piece("Lens A", "Photo/Lenses", value: 400, into: context)
        piece("Lens B", "Photo/Lenses", value: 300, into: context)
        piece("Camera", "Photo/Cameras", value: 600, into: context)
        piece("Bag", "Photo/Bags", value: 50, into: context)
        piece("Tripod", "Photo/Tripods", value: 40, into: context)
        piece("Loose", "Photo", value: 2_000, into: context)
        piece("Sold", "Photo/Film", value: 9_000, soldFor: 9_000, into: context)
        piece("Amp", "Music/Amps", value: 27, into: context)
        let library = loaded(context)
        let photo = try #require(library.categories.first)
        #expect(photo.topPieces.map(\.name) == ["Loose", "Camera", "Lens A", "Lens B"])
        #expect(photo.mainTypes == ["Lenses", "Cameras", "Bags"])
        #expect(library.categories.map { CollectionCopy.share($0.share) } == ["99%", "under 1%"])
    }

    @Test func aCategoryAllSoldHasNoPiecesToShow() throws {
        let context = try makeInMemoryContext()
        piece("Sold", "Film/Rolls", paid: 100, value: 80, soldFor: 150, into: context)
        let film = try #require(loaded(context).categories.first)
        #expect(film.figures == .init(count: 0, unvaluedCount: 0, valueCents: 0, paidCents: 0,
                                      sales: .init(count: 1, proceedsCents: 150, realisedDeltaCents: 50)))
        #expect(film.share == 0)
        #expect(film.topPieces.isEmpty)
        #expect(film.mainTypes.isEmpty)
    }

    @Test(arguments: [
        (0.0, "0%"), (0.0001, "under 1%"), (0.0099, "under 1%"), (0.01, "1%"), (0.704, "70%"), (0.705, "71%"), (1, "100%"),
    ])
    func aShareIsAWholePercent(share: Double, text: String) {
        #expect(CollectionCopy.share(share) == text)
    }

    // MARK: - The lists

    @Test func ownedGoByValueWithTheUnvaluedLastAndSalesByDate() throws {
        let context = try makeInMemoryContext()
        piece("beta", into: context)
        piece("Alpha", into: context)
        piece("Free", value: 0, into: context)
        piece("delta", value: 500, into: context)
        piece("Charlie", value: 500, into: context)
        piece("Echo", value: 900, into: context)
        piece("Old", soldFor: 900, soldDaysAgo: 30, into: context)
        piece("New", soldFor: 100, soldDaysAgo: 2, into: context)
        piece("Mid", soldFor: 500, soldDaysAgo: 9, into: context)
        let library = loaded(context)
        #expect(library.owned.map(\.name) == ["Echo", "Charlie", "delta", "Free", "Alpha", "beta"])
        #expect(library.sold.map(\.name) == ["New", "Mid", "Old"])
    }

    @Test func aPieceIsCopiedWhole() throws {
        let context = try makeInMemoryContext()
        let item = piece("50mm", "Photo/Lenses/Sony E", paid: 700, value: 800, soldFor: 900, into: context)
        item.serialNumber = "123"
        item.desireToKeep = 4
        let library = loaded(context)
        let copy = try #require(library.sold.first)
        #expect(copy.id == item.persistentModelID)
        #expect(copy.itemID == item.id)
        #expect(copy.path == "Photo/Lenses/Sony E")
        #expect(copy.place == CategoryPlace(path: "Photo/Lenses"))
        #expect(copy.serial == "123")
        #expect(copy.keep == 4)
        #expect(copy.valueCents == 800)
        #expect(copy.paidCents == 700)
        #expect(copy.sale == item.sale)
        #expect(copy.worth == PieceWorth(ItemFacts(item, timeZone: .gmt), today: Day("2026-12-22")!))
        #expect(library.item(copy.id) === item)
    }

    @Test func wishesGoSoonestFirstWithoutTheBoughtOnes() throws {
        let context = try makeInMemoryContext()
        wish("Someday", howSoon: 1, into: context)
        wish("Second", howSoon: 3, sortOrder: 2, into: context)
        SellPlanStore.create(for: wish("First", howSoon: 3, sortOrder: 1, into: context), at: noon)
        wish("Soon", howSoon: 2, into: context)
        wish("Bought", howSoon: 3, into: context).boughtDate = noon
        let library = loaded(context)
        #expect(library.wishes.map(\.name) == ["First", "Second", "Soon", "Someday"])
        #expect(library.wishes.map(\.hasPlan) == [true, false, false, false])
        #expect(library.wishes.map(\.howSoon) == [3, 3, 2, 1])
        #expect(library.wishes.map(\.costCents) == [5_000, 5_000, 5_000, 5_000])
    }

    @Test func tintsCountWhatIsOwnedSoldAndWishedFor() throws {
        let context = try makeInMemoryContext()
        piece("A", "Bikes", into: context)
        piece("B", "Watches", soldFor: 100, into: context)
        wish("C", "Knives", into: context)
        #expect(loaded(context).tints == CategoryTints(keys: ["bikes", "watches", "knives"]))
    }
}

/// `026` plan §4 (G15, G16): when it reads again, that it never writes, and that
/// no deleted row gets out.
@Suite("Collection library, loading and deleted rows")
struct CollectionLibraryLoadingTests {
    /// What a library is given, with the time and the fetch in the test's hands.
    private final class Setup {
        let container: ModelContainer
        /// Told of events by hand. One in the synced mode would also hear the test
        /// host's own.
        let monitor = SyncMonitor(mode: .localOnly)
        var now = noon
        var fetches = 0
        var refusesToFetch = false

        var context: ModelContext { container.mainContext }

        init(_ container: ModelContainer) { self.container = container }

        func library() -> CollectionLibrary {
            CollectionLibrary(
                modelContext: context, syncMonitor: monitor, now: { [unowned self] in now }, timeZone: .gmt
            ) { [unowned self] context in
                fetches += 1
                if refusesToFetch { throw CocoaError(.fileReadUnknown) }
                return try CollectionLibrary.fetchRows(in: context)
            }
        }
    }

    enum Store: CaseIterable {
        case inMemory, onDisk

        func container() throws -> ModelContainer {
            switch self {
            case .inMemory: return try makeInMemoryContainer()
            case .onDisk:
                let schema = Schema([Item.self, WishlistItem.self, Photo.self, ValueEntry.self])
                let url = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).store")
                return try ModelContainer(
                    for: schema, configurations: ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none))
            }
        }
    }

    /// The import is heard of a moment later, so this waits for it.
    private func waitForAChange(in library: CollectionLibrary, after changes: Int) async {
        for _ in 0..<1_000 where library.changes == changes { await Task.yield() }
    }

    // MARK: - Stale

    /// The main context's own saves are heard of, in memory and on disk.
    @Test(arguments: Store.allCases)
    func aSaveMakesItStale(store: Store) throws {
        let setup = Setup(try store.container())
        let item = piece("A", value: 100, into: setup.context)
        try setup.context.save()
        let library = setup.library()
        library.loadIfStale()
        #expect(setup.fetches == 1)

        item.name = "B"
        #expect(library.changes == 0)
        try setup.context.save()
        #expect(library.changes == 1)
        #expect(library.owned.map(\.name) == ["A"], "it waits to be asked")
        library.loadIfStale()
        #expect(library.owned.map(\.name) == ["B"])
        #expect(setup.fetches == 2)
    }

    @Test func nothingChangedIsNotStale() throws {
        let setup = Setup(try makeInMemoryContainer())
        piece("A", into: setup.context)
        try setup.context.save()
        let library = setup.library()
        library.loadIfStale()

        library.loadIfStale()
        setup.now = noon + day / 2 - 1
        library.loadIfStale()
        try setup.context.save()
        library.loadIfStale()
        // Another collection's.
        let other = try makeInMemoryContext()
        piece("Elsewhere", into: other)
        try other.save()
        library.loadIfStale()
        setup.monitor.record(SyncEvent(kind: .exportChanges, isFinished: true, succeeded: true))
        library.loadIfStale()

        #expect(setup.fetches == 1)
        #expect(library.changes == 0)
        library.load()
        #expect(setup.fetches == 2, "asked for, it reads whatever happened")
    }

    /// The pieces' worth is worked out for a day, so the day is part of it.
    @Test func aNewDayMakesItStale() throws {
        let setup = Setup(try makeInMemoryContainer())
        let library = setup.library()
        library.loadIfStale()
        #expect(library.today == Day("2026-12-22"))
        setup.now = noon + day / 2
        library.loadIfStale()
        #expect(setup.fetches == 2)
        #expect(library.today == Day("2026-12-23"))
        library.loadIfStale()
        #expect(setup.fetches == 2)
    }

    /// An import, and a setup that failed because no one is signed in, each time
    /// one happens.
    @Test(arguments: [
        SyncEvent(kind: .importChanges, isFinished: true, succeeded: true),
        SyncEvent(kind: .setup, isFinished: true, succeeded: false),
    ])
    func whatTheMonitorSaysMakesItStale(event: SyncEvent) async throws {
        let setup = Setup(try makeInMemoryContainer())
        let library = setup.library()
        library.loadIfStale()
        for round in 1...2 {
            let changes = library.changes
            setup.monitor.record(event)
            await waitForAChange(in: library, after: changes)
            #expect(library.changes == changes + 1)
            library.loadIfStale()
            #expect(setup.fetches == 1 + round)
        }
    }

    @Test func aFailedFetchSaysSoAndIsTriedAgain() throws {
        let setup = Setup(try makeInMemoryContainer())
        piece("A", value: 100, into: setup.context)
        wish("B", into: setup.context)
        try setup.context.save()
        let library = setup.library()
        library.load()
        #expect(!library.hasFailed)

        setup.refusesToFetch = true
        library.load()
        #expect(library.hasFailed)
        #expect(library.owned.isEmpty)
        #expect(library.wishes.isEmpty)
        #expect(library.categories.isEmpty)
        #expect(library.total == .init([]))

        setup.refusesToFetch = false
        library.loadIfStale()
        #expect(!library.hasFailed)
        #expect(library.owned.map(\.name) == ["A"])
        #expect(library.total.valueCents == 100)
    }

    /// A refused delete stays pending, and rolling it back sends no save.
    @Test func aChangeNotSavedYetKeepsItStale() throws {
        let setup = Setup(try makeInMemoryContainer())
        let item = piece("A", value: 100, into: setup.context)
        try setup.context.save()
        let library = setup.library()
        item.loadForDeletion()
        setup.context.delete(item)
        library.load()
        #expect(library.owned.isEmpty)
        #expect(library.total.valueCents == 0)

        setup.context.rollback()
        library.loadIfStale()
        #expect(library.owned.map(\.name) == ["A"])
        #expect(library.total.valueCents == 100)
        library.loadIfStale()
        #expect(setup.fetches == 2, "nothing is pending any more")
    }

    // MARK: - Reading

    /// Criterion 17, on an item whose history an older version of the app left
    /// behind: a catch-up would write to it.
    @Test func readingWritesNothing() throws {
        let setup = Setup(try makeInMemoryContainer())
        let item = piece("A", value: 100, into: setup.context)
        try setValueHistory([], of: item)
        piece("B", value: 200, soldFor: 300, into: setup.context)
        wish("C", into: setup.context)
        try setup.context.save()

        let library = setup.library()
        library.load()
        #expect(library.owned.count == 1)
        #expect(!setup.context.hasChanges)
        let stored = try ModelContext(setup.container).fetch(FetchDescriptor<ValueEntry>())
        #expect(stored.map(\.valueCents) == [200])
    }

    // MARK: - Deleted rows

    @Test(arguments: Store.allCases)
    func aSavedDeleteTakesTheCopiesAtOnce(store: Store) throws {
        let setup = Setup(try store.container())
        let context = setup.context
        let gone = piece("Gone", value: 900, into: context)
        piece("Stays", value: 100, into: context)
        let goneSale = piece("Gone sale", soldFor: 50, into: context)
        piece("Staying sale", soldFor: 50, into: context)
        let goneWish = wish("Gone wish", into: context)
        wish("Staying wish", into: context)
        try context.save()
        let library = setup.library()
        library.load()
        let ids = [gone.persistentModelID, goneSale.persistentModelID]
        let wishID = goneWish.persistentModelID

        context.delete(gone)
        context.delete(goneSale)
        context.delete(goneWish)
        try context.save()

        #expect(library.owned.map(\.name) == ["Stays"])
        #expect(library.sold.map(\.name) == ["Staying sale"])
        #expect(library.wishes.map(\.name) == ["Staying wish"])
        #expect(library.categories.map { $0.topPieces.map(\.name) } == [["Stays"]])
        for id in ids { #expect(library.item(id) == nil) }
        #expect(library.wish(wishID) == nil)
        #expect(setup.fetches == 1)
        #expect(library.total.valueCents == 1_000, "the figures wait for the load")

        library.loadIfStale()
        #expect(library.total.valueCents == 100)
    }

    @Test func aDeleteNotSavedYetHandsOutNothingUntilItIsUndone() throws {
        let setup = Setup(try makeInMemoryContainer())
        let item = piece("A", value: 100, into: setup.context)
        let wanted = wish("B", into: setup.context)
        try setup.context.save()
        let library = setup.library()
        library.load()
        let id = item.persistentModelID
        let wishID = wanted.persistentModelID
        #expect(library.item(id) != nil)
        #expect(library.wish(wishID) != nil)

        item.loadForDeletion()
        wanted.loadForDeletion()
        setup.context.delete(item)
        setup.context.delete(wanted)
        #expect(library.item(id) == nil)
        #expect(library.wish(wishID) == nil)

        setup.context.rollback()
        #expect(library.item(id) != nil)
        #expect(library.wish(wishID) != nil)
    }

    /// Deleted on another device: the row here never says so.
    @Test(arguments: Store.allCases)
    func anImportTakesTheCopiesOfWhatItDeleted(store: Store) async throws {
        let setup = Setup(try store.container())
        let gone = piece("Gone", value: 900, into: setup.context)
        piece("Stays", value: 100, into: setup.context)
        let goneWish = wish("Gone wish", into: setup.context)
        try setup.context.save()
        let library = setup.library()
        library.load()

        let other = ModelContext(setup.container)
        for item in try other.fetch(FetchDescriptor<Item>()) where item.name == "Gone" { other.delete(item) }
        for wish in try other.fetch(FetchDescriptor<WishlistItem>()) { other.delete(wish) }
        try other.save()
        setup.monitor.record(SyncEvent(kind: .importChanges, isFinished: true, succeeded: true))
        await waitForAChange(in: library, after: 0)

        #expect(library.owned.map(\.name) == ["Stays"])
        #expect(library.categories.map { $0.topPieces.map(\.name) } == [["Stays"]])
        #expect(library.wishes.isEmpty)
        #expect(library.item(gone.persistentModelID) == nil)
        #expect(library.wish(goneWish.persistentModelID) == nil)
        #expect(setup.fetches == 1)
    }

    /// A row's identifier changes the first time it is saved.
    @Test func aRowLoadedBeforeItsFirstSaveIsNotTakenForADeletedOne() async throws {
        let setup = Setup(try makeInMemoryContainer())
        let item = piece("A", value: 100, into: setup.context)
        let library = setup.library()
        library.load()
        let id = try #require(library.owned.first).id
        try setup.context.save()
        #expect(library.item(id) === item)
        setup.monitor.record(SyncEvent(kind: .importChanges, isFinished: true, succeeded: true))
        await waitForAChange(in: library, after: 1)
        #expect(library.owned.count == 1)
        #expect(library.item(id) === item)
    }

    @Test func theLibraryIsNotKeptAliveByWhatItListensTo() throws {
        let setup = Setup(try makeInMemoryContainer())
        weak var library: CollectionLibrary?
        do {
            let made = setup.library()
            made.load()
            library = made
        }
        #expect(library == nil)
    }
}
