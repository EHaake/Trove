import Foundation
import SwiftData
import Testing
@testable import Trove

private func insertWanted(
    _ name: String,
    category: String = "Music/Amps",
    costCents: Int = 10_000,
    order: Int = 0,
    desire: Int = 1,
    into context: ModelContext
) {
    let wanted = WishlistItem(
        name: name,
        categoryPath: category,
        estimatedCostCents: costCents,
        sortOrder: order
    )
    wanted.desireToOwn = desire
    context.insert(wanted)
}

@Suite("WishlistViewModel — loading and filtering")
struct WishlistFilterTests {
    @Test func startsEmptyBeforeLoading() throws {
        let viewModel = WishlistViewModel(modelContext: try makeInMemoryContext())
        #expect(viewModel.items.isEmpty)
        #expect(viewModel.isEmpty)
    }

    @Test func loadsEverythingWhenNoFilterIsSet() throws {
        let context = try makeInMemoryContext()
        insertWanted("Summicron", category: "Photography/Lenses", into: context)
        insertWanted("Vox AC15", category: "Music/Amps", into: context)
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context)
        viewModel.load()

        #expect(viewModel.items.count == 2)
    }

    @Test func filtersByCategoryPrefix() throws {
        let context = try makeInMemoryContext()
        insertWanted("Summicron", category: "Photography/Lenses", into: context)
        insertWanted("Hasselblad 80mm", category: "Photography/Lenses", into: context)
        insertWanted("Vox AC15", category: "Music/Amps", into: context)
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context)
        viewModel.categoryFilter = "Photography"
        viewModel.load()

        #expect(viewModel.items.count == 2)
    }

    /// The stricter of the two shared rules, same as the item list.
    @Test func aFilterStopsAtASegmentBoundary() throws {
        let context = try makeInMemoryContext()
        insertWanted("Headphones", category: "Audio/Headphones", into: context)
        insertWanted("Magazine", category: "Audiophile/Magazines", into: context)
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context)
        viewModel.categoryFilter = "Audio"
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["Headphones"])
    }

    @Test func offersEveryCategoryEvenWhileFiltered() throws {
        let context = try makeInMemoryContext()
        insertWanted("Summicron", category: "Photography/Lenses", into: context)
        insertWanted("Vox AC15", category: "Music/Amps", into: context)
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context)
        viewModel.categoryFilter = "Photography"
        viewModel.load()

        #expect(viewModel.categoryOptions == ["Music/Amps", "Photography/Lenses"])
    }

    @Test func totalsOnlyWhatIsOnScreen() throws {
        let context = try makeInMemoryContext()
        insertWanted("Summicron", category: "Photography/Lenses", costCents: 240_000, into: context)
        insertWanted("Vox AC15", category: "Music/Amps", costCents: 105_000, into: context)
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context)
        viewModel.load()
        #expect(viewModel.totalEstimatedCostCents == 345_000)

        viewModel.categoryFilter = "Music"
        viewModel.load()
        #expect(viewModel.totalEstimatedCostCents == 105_000)
    }
}

@Suite("WishlistViewModel — search")
struct WishlistSearchTests {
    @Test func matchesOnName() throws {
        let context = try makeInMemoryContext()
        insertWanted("Leica Summicron 35mm", into: context)
        insertWanted("Vox AC15", into: context)
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context)
        viewModel.searchText = "summicron"
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["Leica Summicron 35mm"])
    }

    @Test(arguments: ["", "  "])
    func aBlankQueryLeavesTheListWhole(query: String) throws {
        let context = try makeInMemoryContext()
        insertWanted("Summicron", into: context)
        insertWanted("Vox AC15", into: context)
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context)
        viewModel.searchText = query
        viewModel.load()

        #expect(viewModel.items.count == 2)
    }

    /// Same contract as the item list: the two controls narrow one set.
    @Test func combinesWithTheCategoryFilterRatherThanReplacingIt() throws {
        let context = try makeInMemoryContext()
        insertWanted("Leica Summicron", category: "Photography/Lenses", into: context)
        insertWanted("Leica-branded strap", category: "Accessories", into: context)
        insertWanted("Voigtlander 40mm", category: "Photography/Lenses", into: context)
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context)
        viewModel.categoryFilter = "Photography"
        viewModel.searchText = "Leica"
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["Leica Summicron"])
    }

    @Test func keepsEveryCategoryChipWhileSearching() throws {
        let context = try makeInMemoryContext()
        insertWanted("Summicron", category: "Photography/Lenses", into: context)
        insertWanted("Vox AC15", category: "Music/Amps", into: context)
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context)
        viewModel.searchText = "summicron"
        viewModel.load()

        #expect(viewModel.items.count == 1)
        #expect(viewModel.categoryOptions == ["Music/Amps", "Photography/Lenses"])
    }
}

@Suite("WishlistViewModel — ordering")
struct WishlistOrderingTests {
    @Test func defaultsToTheUsersOwnOrder() throws {
        let context = try makeInMemoryContext()
        insertWanted("Third", order: 2, into: context)
        insertWanted("First", order: 0, into: context)
        insertWanted("Second", order: 1, into: context)
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context)
        viewModel.load()

        #expect(viewModel.sortOrder == .custom)
        #expect(viewModel.items.map(\.name) == ["First", "Second", "Third"])
    }

    /// T025a's rename, pinned on both lists — and pinned because the rename
    /// itself found nothing guarding the old string: every test stayed green
    /// while "Yours" became "Custom", the same under-pinning T010a found on
    /// the delete copy. A silent revert would now fail here.
    @Test func theManualOptionReadsCustomOnBothLists() {
        #expect(WishlistViewModel.SortOrder.custom.label == "Custom")
        #expect(ItemListViewModel.SortOrder.custom.label == "Custom")
    }

    /// Cheapest first as of `010` — plan.md's recorded direction call
    /// ("what could I realistically buy soon"), deliberately flipping
    /// `001`'s dearest-first. This test flipped with it, in T031's commit.
    @Test func sortsByCostWithTheCheapestFirst() throws {
        let context = try makeInMemoryContext()
        insertWanted("Cheap", costCents: 5_000, order: 0, into: context)
        insertWanted("Dear", costCents: 240_000, order: 1, into: context)
        insertWanted("Middling", costCents: 105_000, order: 2, into: context)
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context)
        viewModel.sortOrder = .cost
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["Cheap", "Middling", "Dear"])
    }

    // MARK: - The 010 sorts (T031/T032)

    /// The descending half of the Cost pair (T033a) — 001's dearest-first,
    /// back as an explicit option rather than the default.
    @Test func costDescendingLeadsWithTheDearest() throws {
        let context = try makeInMemoryContext()
        insertWanted("Cheap", costCents: 5_000, order: 0, into: context)
        insertWanted("Dear", costCents: 240_000, order: 1, into: context)
        insertWanted("Middling", costCents: 105_000, order: 2, into: context)
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context)
        viewModel.sortOrder = .costDescending
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["Dear", "Middling", "Cheap"])
    }

    /// Manual order runs opposite the ratings on purpose, so a sort that
    /// consulted the wrong field — or the right one backwards — shows.
    @Test func sortsByDesireWithTheMostWantedFirst() throws {
        let context = try makeInMemoryContext()
        insertWanted("Someday", order: 0, desire: 1, into: context)
        insertWanted("Next", order: 1, desire: 3, into: context)
        insertWanted("Soon", order: 2, desire: 2, into: context)
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context)
        viewModel.sortOrder = .desire
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["Next", "Soon", "Someday"])
    }

    /// Case runs against the alphabet on purpose — a case-sensitive compare
    /// would put "Bravo" before "alpha".
    @Test func sortsAlphabeticallyIgnoringCase() throws {
        let context = try makeInMemoryContext()
        insertWanted("charlie", order: 0, into: context)
        insertWanted("Bravo", order: 1, into: context)
        insertWanted("alpha", order: 2, into: context)
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context)
        viewModel.sortOrder = .alphabetical
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["alpha", "Bravo", "charlie"])
    }

    /// spec.md's confirmed tie-break, on the sort where ties are the common
    /// case (three tiers). The names run opposite the manual order, so the
    /// old name-first fallback would order this list backwards — the tie
    /// must be the user's own arrangement, not the alphabet.
    @Test func desireTiesResolveByManualOrder() throws {
        let context = try makeInMemoryContext()
        insertWanted("Charlie", order: 0, desire: 2, into: context)
        insertWanted("Bravo", order: 1, desire: 2, into: context)
        insertWanted("Alpha", order: 2, desire: 2, into: context)
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context)
        viewModel.sortOrder = .desire
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["Charlie", "Bravo", "Alpha"])
    }

    /// The same confirmed rule now applies to Cost, which `001` shipped with
    /// a name-first fallback — same opposing construction as above.
    @Test func costTiesResolveByManualOrder() throws {
        let context = try makeInMemoryContext()
        insertWanted("Bravo", costCents: 105_000, order: 0, into: context)
        insertWanted("Alpha", costCents: 105_000, order: 1, into: context)
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context)
        viewModel.sortOrder = .cost
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["Bravo", "Alpha"])
    }

    /// Two identically-named items — spec.md's own example for the
    /// Alphabetical tie — keep the user's relative order. Read back by
    /// position, since the names can't tell the rows apart.
    @Test func identicalNamesUnderAlphabeticalKeepTheManualOrder() throws {
        let context = try makeInMemoryContext()
        insertWanted("Summicron", costCents: 240_000, order: 1, into: context)
        insertWanted("Summicron", costCents: 105_000, order: 0, into: context)
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context)
        viewModel.sortOrder = .alphabetical
        viewModel.load()

        #expect(viewModel.items.map(\.sortOrder) == [0, 1])
    }

    /// Mirrors `ItemListViewModelTests.filteringAndSortingApplyTogether`:
    /// a category filter and either new sort stay active together.
    @Test func filteringAndTheNewSortsApplyTogether() throws {
        let context = try makeInMemoryContext()
        insertWanted("Summicron", category: "Photography/Lenses", order: 0, desire: 1, into: context)
        insertWanted("Xpan", category: "Photography/Cameras", order: 1, desire: 3, into: context)
        insertWanted("Vox AC15", category: "Music/Amps", order: 2, desire: 2, into: context)
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context)
        viewModel.categoryFilter = "Photography"
        viewModel.sortOrder = .desire
        viewModel.load()
        #expect(viewModel.items.map(\.name) == ["Xpan", "Summicron"])

        viewModel.sortOrder = .alphabetical
        viewModel.load()
        #expect(viewModel.items.map(\.name) == ["Summicron", "Xpan"])
    }

    /// Items created before manual ordering existed all sit at 0, so the
    /// fallback has to be deterministic or the list reshuffles per launch.
    @Test func breaksTiesByNameSoOrderIsDeterministic() throws {
        let context = try makeInMemoryContext()
        insertWanted("Charlie", order: 0, into: context)
        insertWanted("alpha", order: 0, into: context)
        insertWanted("Bravo", order: 0, into: context)
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context)
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["alpha", "Bravo", "Charlie"])
    }

    @Test func repeatedLoadsProduceTheSameOrder() throws {
        let context = try makeInMemoryContext()
        for index in 0..<6 {
            insertWanted("Item \(index)", order: 0, into: context)
        }
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context)
        viewModel.load()
        let first = viewModel.items.map(\.name)
        viewModel.load()

        #expect(first == viewModel.items.map(\.name))
    }

    // MARK: - Dragging

    @Test func movingARowRenumbersEveryPositionAndPersists() throws {
        let context = try makeInMemoryContext()
        insertWanted("First", order: 0, into: context)
        insertWanted("Second", order: 1, into: context)
        insertWanted("Third", order: 2, into: context)
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context)
        viewModel.load()
        viewModel.move(fromOffsets: IndexSet(integer: 2), toOffset: 0)

        #expect(viewModel.items.map(\.name) == ["Third", "First", "Second"])
        #expect(viewModel.items.map(\.sortOrder) == [0, 1, 2])

        // A fresh *context* over the same container — the same context
        // reloaded hands back its own unsaved changes, so the original form
        // of this check passed even with the save deleted. Found at T026,
        // when the item-list mirror inherited the shape and its mutation
        // survived; fixed in both places.
        let reloaded = WishlistViewModel(modelContext: ModelContext(context.container))
        reloaded.load()
        #expect(reloaded.items.map(\.name) == ["Third", "First", "Second"])
    }

    /// The invariant, stated the way `PhotoSelection` states its own: a row's
    /// position in the list is its `sortOrder`, with no gaps or collisions.
    @Test func positionsStayDenseAndUniqueAcrossManyMoves() throws {
        let context = try makeInMemoryContext()
        for index in 0..<6 {
            insertWanted("Item \(index)", order: index, into: context)
        }
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context)
        viewModel.load()

        for (from, to) in [(5, 0), (0, 3), (2, 5), (4, 1), (1, 4)] {
            viewModel.move(fromOffsets: IndexSet(integer: from), toOffset: to)
            #expect(viewModel.items.map(\.sortOrder) == Array(0..<viewModel.items.count))
        }
    }

    @Test func reorderingIsOnlyOfferedAgainstTheWholeListInItsOwnOrder() throws {
        let context = try makeInMemoryContext()
        insertWanted("Summicron", category: "Photography/Lenses", order: 0, into: context)
        insertWanted("Vox AC15", category: "Music/Amps", order: 1, into: context)
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context)
        viewModel.load()
        #expect(viewModel.canReorder)

        viewModel.sortOrder = .cost
        #expect(viewModel.canReorder == false)

        viewModel.sortOrder = .custom
        viewModel.categoryFilter = "Photography"
        #expect(viewModel.canReorder == false)

        viewModel.categoryFilter = ""
        viewModel.searchText = "vox"
        #expect(viewModel.canReorder == false)

        viewModel.searchText = "   "
        #expect(viewModel.canReorder)
    }

    /// A drag that slipped through while filtered would renumber the visible
    /// rows only, silently reshuffling the ones off screen.
    @Test func aMoveIsIgnoredWhenReorderingIsNotAvailable() throws {
        let context = try makeInMemoryContext()
        insertWanted("Summicron", category: "Photography/Lenses", costCents: 240_000, order: 0, into: context)
        insertWanted("Vox AC15", category: "Music/Amps", costCents: 105_000, order: 1, into: context)
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context)
        viewModel.sortOrder = .cost
        viewModel.load()
        viewModel.move(fromOffsets: IndexSet(integer: 0), toOffset: 2)

        // Cheapest first, so Vox leads on screen — while the sortOrders,
        // read in that screen order, stay the untouched manual positions.
        #expect(viewModel.items.map(\.name) == ["Vox AC15", "Summicron"])
        #expect(viewModel.items.map(\.sortOrder) == [1, 0])
    }

    // MARK: - VoiceOver moves (T028b)

    /// The wishlist's mirror of `ItemReorderTests`' accessible-move suite —
    /// spot checks per the T020/T022 precedent, since the methods are
    /// duplicated per entity while only the renumbering helper is shared.
    @Test func aVoiceOverMoveStepsOneRowAndPersists() throws {
        let context = try makeInMemoryContext()
        insertWanted("First", order: 0, into: context)
        insertWanted("Second", order: 1, into: context)
        insertWanted("Third", order: 2, into: context)
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context)
        viewModel.load()
        let first = try #require(viewModel.items.first)
        viewModel.moveDown(id: first.id)

        #expect(viewModel.items.map(\.name) == ["Second", "First", "Third"])
        #expect(viewModel.items.map(\.sortOrder) == [0, 1, 2])

        let reloaded = WishlistViewModel(modelContext: ModelContext(context.container))
        reloaded.load()
        #expect(reloaded.items.map(\.name) == ["Second", "First", "Third"])
    }

    /// Ends and gate in one pass: no move offered off the top or bottom, and
    /// none at all while the sort isn't Custom.
    @Test func accessibleMovesStopAtTheEndsAndBehindTheGate() throws {
        let context = try makeInMemoryContext()
        insertWanted("First", order: 0, into: context)
        insertWanted("Second", order: 1, into: context)
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context)
        viewModel.load()
        let first = try #require(viewModel.items.first)
        let last = try #require(viewModel.items.last)

        #expect(viewModel.canMoveUp(id: first.id) == false)
        #expect(viewModel.canMoveDown(id: last.id) == false)
        viewModel.moveUp(id: first.id)
        #expect(viewModel.items.map(\.name) == ["First", "Second"])

        viewModel.sortOrder = .cost
        #expect(viewModel.canMoveDown(id: first.id) == false)
        viewModel.moveDown(id: first.id)
        #expect(viewModel.items.map(\.sortOrder) == [0, 1])
    }
}

/// Filter chips come from the screen's own rows, while autocomplete spans both
/// entities. Same distinction as prefix-versus-scope matching: one rule was
/// serving two jobs that want opposite answers.
/// The Market sort and the row's trend on the wanted list (002/T012, spec
/// criteria 13–14, Decision 21) — the mirror of
/// `ItemListViewModelMarketSortTests`. Written out rather than shared: the
/// two lists have one rule, and the way that rule stays true is that both
/// suites can fail independently.
@Suite("WishlistViewModel — the Market sort")
struct WishlistMarketSortTests {
    private let clock = Date(timeIntervalSince1970: 1_800_000_000)

    private func product(_ id: Int) -> MarketProduct {
        MarketProduct(
            id: id,
            slug: "martin-d-18",
            title: "Martin D-18",
            usedLowCents: 100_000,
            usedTotal: 108,
            listingsURL: URL(string: "https://api.reverb.com/api/listings/all?cp_ids%5B%5D=320855")!
        )
    }

    /// One recorded refresh for a wanted item — the `.wanted` half of the
    /// same writer the owned suite uses.
    private func record(
        _ medianCents: Int?,
        for id: UUID,
        fetchedAt: Date,
        productID: Int = 182_769,
        in context: ModelContext
    ) throws {
        let reading: MarketReading
        if let medianCents {
            reading = .figure(MarketFigure(
                medianCents: medianCents,
                lowCents: medianCents - 10_000,
                highCents: medianCents + 10_000,
                count: 12,
                fetchedAt: fetchedAt,
                isTruncated: false,
                yearScope: .any
            ))
        } else {
            reading = .withheld(count: 2, usedLowCents: 100_000, fetchedAt: fetchedAt, yearScope: .any)
        }
        try MarketLocalStore.record(
            reading,
            product: product(productID),
            for: MarketSubjectKey(subjectID: id, kind: .wanted),
            in: context
        )
    }

    private func viewModel(over context: ModelContext) -> WishlistViewModel {
        WishlistViewModel(modelContext: context, now: { self.clock })
    }

    private func id(of name: String, in context: ModelContext) throws -> UUID {
        let items = try context.fetch(FetchDescriptor<WishlistItem>())
        return try #require(items.first(where: { $0.name == name })?.id, "\(name) wasn't inserted")
    }

    /// See the owned list's twin: a current median leads; withheld, stale
    /// and unmatched fall to the bottom in the person's own order. The stale
    /// figure is the largest number here too.
    @Test func theMarketSortLeadsWithTheDearestCurrentMedianAndSinksTheRest() throws {
        let context = try makeInMemoryContext()
        insertWanted("Cheap", order: 5, into: context)
        insertWanted("Dear", order: 6, into: context)
        insertWanted("Stale", order: 0, into: context)
        insertWanted("Withheld", order: 1, into: context)
        insertWanted("Unmatched", order: 2, into: context)
        try record(50_000, for: try id(of: "Cheap", in: context), fetchedAt: clock, in: context)
        try record(200_000, for: try id(of: "Dear", in: context), fetchedAt: clock, in: context)
        try record(900_000, for: try id(of: "Stale", in: context), fetchedAt: clock.addingTimeInterval(-31 * 24 * 60 * 60), in: context)
        try record(nil, for: try id(of: "Withheld", in: context), fetchedAt: clock, in: context)
        try context.save()

        let viewModel = viewModel(over: context)
        viewModel.sortOrder = .marketFigure
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["Dear", "Cheap", "Stale", "Withheld", "Unmatched"])
    }

    @Test func theAscendingMarketSortLeadsWithTheCheapestAndStillSinksTheRest() throws {
        let context = try makeInMemoryContext()
        insertWanted("Cheap", order: 5, into: context)
        insertWanted("Dear", order: 6, into: context)
        insertWanted("Stale", order: 0, into: context)
        insertWanted("Withheld", order: 1, into: context)
        insertWanted("Unmatched", order: 2, into: context)
        try record(50_000, for: try id(of: "Cheap", in: context), fetchedAt: clock, in: context)
        try record(200_000, for: try id(of: "Dear", in: context), fetchedAt: clock, in: context)
        try record(900_000, for: try id(of: "Stale", in: context), fetchedAt: clock.addingTimeInterval(-31 * 24 * 60 * 60), in: context)
        try record(nil, for: try id(of: "Withheld", in: context), fetchedAt: clock, in: context)
        try context.save()

        let viewModel = viewModel(over: context)
        viewModel.sortOrder = .marketFigureAscending
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["Cheap", "Dear", "Stale", "Withheld", "Unmatched"])
    }

    /// Insertion order, name order and manual order all differ here, so the
    /// tie-break is the only rule that produces this answer.
    @Test func marketFigureTiesResolveByManualOrder() throws {
        let context = try makeInMemoryContext()
        insertWanted("alpha", order: 2, into: context)
        insertWanted("Charlie", order: 0, into: context)
        insertWanted("Bravo", order: 1, into: context)
        for name in ["alpha", "Charlie", "Bravo"] {
            try record(140_000, for: try id(of: name, in: context), fetchedAt: clock, in: context)
        }
        try context.save()

        let viewModel = viewModel(over: context)
        viewModel.sortOrder = .marketFigure
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["Charlie", "Bravo", "alpha"])
    }

    @Test func unmatchedItemsShowNoTrend() throws {
        let context = try makeInMemoryContext()
        insertWanted("Unmatched", into: context)
        insertWanted("Matched", into: context)
        try record(140_000, for: try id(of: "Matched", in: context), fetchedAt: clock, in: context)
        try context.save()

        let viewModel = viewModel(over: context)
        viewModel.load()

        #expect(viewModel.trend(for: try id(of: "Unmatched", in: context)) == nil)
        #expect(viewModel.marketSummaries[try id(of: "Unmatched", in: context)] == nil)
    }

    /// 003 Decision 12, the wishlist's half (see `ItemListViewModelTests`): the figure is older than thirty days,
    /// so the row draws no arrow — the same silence the Sell Plan and the
    /// Market section already keep. The stored classification is still `.up`,
    /// which is exactly what makes this falsifiable: read the stored trend
    /// here instead of the current one and the row asserts a rise beside a
    /// figure the same load withheld.
    @Test func aFigureOlderThanThirtyDaysDrawsNoTrend() throws {
        let context = try makeInMemoryContext()
        insertWanted("Stale", into: context)
        let id = try id(of: "Stale", in: context)
        try record(100_000, for: id, fetchedAt: clock.addingTimeInterval(-40 * 24 * 60 * 60), in: context)
        try record(112_000, for: id, fetchedAt: clock.addingTimeInterval(-31 * 24 * 60 * 60), in: context)
        try context.save()

        let viewModel = viewModel(over: context)
        viewModel.load()

        #expect(viewModel.marketSummaries[id]?.trend == .up, "the classification is still stored")
        #expect(viewModel.marketSummaries[id]?.medianCents == nil, "and the figure itself is already withheld for age")
        #expect(viewModel.trend(for: id) == nil)
    }

    /// The withheld half of the same rule: fetched today, but too thin a
    /// catalog to publish a median, so there is no figure for an arrow to
    /// sit beside and none is drawn.
    @Test func aWithheldFigureDrawsNoTrend() throws {
        let context = try makeInMemoryContext()
        insertWanted("Withheld", into: context)
        let id = try id(of: "Withheld", in: context)
        try record(100_000, for: id, fetchedAt: clock.addingTimeInterval(-8 * 24 * 60 * 60), in: context)
        try record(112_000, for: id, fetchedAt: clock.addingTimeInterval(-1 * 24 * 60 * 60), in: context)
        try record(nil, for: id, fetchedAt: clock, in: context)
        try context.save()

        let viewModel = viewModel(over: context)
        viewModel.load()

        #expect(viewModel.marketSummaries[id]?.trend == .up, "the classification is still stored")
        #expect(viewModel.trend(for: id) == nil)
    }

    @Test func aMatchedItemWithARisingHistoryReadsUp() throws {
        let context = try makeInMemoryContext()
        insertWanted("D-18", into: context)
        let id = try id(of: "D-18", in: context)
        try record(100_000, for: id, fetchedAt: clock.addingTimeInterval(-14 * 24 * 60 * 60), in: context)
        try record(110_000, for: id, fetchedAt: clock, in: context)
        try context.save()

        let viewModel = viewModel(over: context)
        viewModel.load()

        #expect(viewModel.trend(for: id) == .up)
    }

    /// Q11's positions on this list: the Market pair straight after the Cost
    /// pair, descending first — the labels themselves are pinned once, in
    /// `theMarketSortLabelsComeFromMarketCopyOnBothLists`.
    @Test func theMarketPairFollowsTheCostPairInTheMenu() {
        #expect(WishlistViewModel.SortOrder.allCases == [
            .custom, .cost, .costDescending, .marketFigure, .marketFigureAscending, .desire, .alphabetical,
        ])
    }
}

@Suite("Category chips are per-screen")
struct CategoryChipScopeTests {
    @Test func theWishlistOffersOnlyCategoriesItsOwnEntriesUse() throws {
        let context = try makeInMemoryContext()
        context.insert(Item(name: "Peak Design bag", categoryPath: "Accessories"))
        context.insert(Item(name: "Leica M6", categoryPath: "Photography/Cameras"))
        insertWanted("Summicron", category: "Photography/Lenses", into: context)
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context)
        viewModel.load()

        #expect(viewModel.categoryOptions == ["Photography/Lenses"])
    }

    @Test func theItemListOffersOnlyCategoriesItsOwnItemsUse() throws {
        let context = try makeInMemoryContext()
        context.insert(Item(name: "Leica M6", categoryPath: "Photography/Cameras"))
        insertWanted("Vox AC15", category: "Music/Amps", into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.load()

        #expect(viewModel.categoryOptions == ["Photography/Cameras"])
    }

    /// The half that has to keep working: a path established on either side is
    /// still suggested while typing, per spec.md's acceptance criteria.
    @Test func autocompleteStillSpansBothEntities() throws {
        let context = try makeInMemoryContext()
        context.insert(Item(name: "Leica M6", categoryPath: "Photography/Cameras"))
        insertWanted("Vox AC15", category: "Music/Amps", into: context)
        try context.save()

        let form = WishlistFormViewModel(modelContext: context)
        form.loadCategorySuggestions()

        #expect(form.categorySuggestions == ["Music/Amps", "Photography/Cameras"])
    }
}

/// `001` shipped desire-to-own as display-only — no sort consulted it — and
/// this suite pinned that rule. `010` deliberately reverses half of it: the
/// rating now orders the list through its own explicit "How soon" option (see
/// spec.md's Resolved decisions for why the original "competing orderings"
/// concern no longer applies — every sort is an explicit picker choice now).
/// What survives, and what this suite still pins: the rating reorders
/// *nothing else*. Manual order stays the default and ignores it; Cost
/// ignores it; changing a rating never moves a row in any sort that isn't
/// "How soon".
@Suite("Desire to own reorders nothing but its own sort")
struct DesireToOwnOrderingTests {
    private func insertRated(
        _ name: String,
        desire: Int,
        order: Int,
        into context: ModelContext
    ) {
        let wanted = WishlistItem(name: name, categoryPath: "Music/Amps", sortOrder: order)
        wanted.desireToOwn = desire
        context.insert(wanted)
    }

    /// The rating runs opposite the manual order here, so anything sorting by
    /// it — ascending or descending — reverses the list.
    @Test func theManualOrderWinsOverTheRating() throws {
        let context = try makeInMemoryContext()
        insertRated("First", desire: 1, order: 0, into: context)
        insertRated("Second", desire: 2, order: 1, into: context)
        insertRated("Third", desire: 3, order: 2, into: context)
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context)
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["First", "Second", "Third"])
    }

    /// The ratings run opposite the cost order — the dear item is the wanted
    /// one — so a cost sort that consulted desire would flip this list.
    /// (The fixture inverted when `010` flipped cost to cheapest-first: the
    /// old wanted-and-cheap pairing would have *agreed* with a desire sort,
    /// leaving the test unable to detect the very leak it pins.)
    @Test func theCostOrderIsUnaffectedByTheRatingToo() throws {
        let context = try makeInMemoryContext()
        let cheapButNot = WishlistItem(
            name: "Cheap", categoryPath: "Music/Amps", estimatedCostCents: 5_000, sortOrder: 0
        )
        cheapButNot.desireToOwn = 1
        let dearButWanted = WishlistItem(
            name: "Dear", categoryPath: "Music/Amps", estimatedCostCents: 240_000, sortOrder: 1
        )
        dearButWanted.desireToOwn = 3
        context.insert(cheapButNot)
        context.insert(dearButWanted)
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context)
        viewModel.sortOrder = .cost
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["Cheap", "Dear"])
    }

    /// Changing a rating must not move a row. Same list, same items, ratings
    /// rewritten between two loads.
    @Test func rewritingEveryRatingLeavesTheOrderWhereItWas() throws {
        let context = try makeInMemoryContext()
        insertRated("Alpha", desire: 2, order: 0, into: context)
        insertRated("Bravo", desire: 2, order: 1, into: context)
        insertRated("Charlie", desire: 2, order: 2, into: context)
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context)
        viewModel.load()
        let before = viewModel.items.map(\.name)

        for (item, desire) in zip(viewModel.items, [3, 1, 2]) {
            item.desireToOwn = desire
        }
        try context.save()
        viewModel.load()

        #expect(viewModel.items.map(\.name) == before)
    }
}

@Suite("WishlistViewModel — export")
struct WishlistViewModelExportTests {
    /// Criterion 4: exactly the visible wanted items, in visible order. The
    /// fixture makes a refetch detectably wrong twice over — the Vox is
    /// filtered out, and cheapest-first order isn't storage order.
    @Test func exportedRowsAreTheVisibleItemsInVisibleOrder() async throws {
        let context = try makeInMemoryContext()
        insertWanted("Vox AC15", costCents: 105_000, into: context)
        insertWanted("Summicron 35", category: "Photography/Lenses", costCents: 240_000, into: context)
        insertWanted("Hasselblad 80mm", category: "Photography/Lenses", costCents: 95_000, into: context)
        try context.save()

        let spy = ExportServiceSpy()
        let viewModel = WishlistViewModel(modelContext: context, exportService: spy)
        viewModel.categoryFilter = "Photography"
        viewModel.sortOrder = .cost
        viewModel.load()

        await viewModel.exportCSV()

        let table = try #require(spy.tables.first)
        #expect(table.headers == ExportSchema.wishlistHeaderRow)
        #expect(table.rows.map { $0[0] } == ["Hasselblad 80mm", "Summicron 35"])
        // 021/G11 (criterion 18): each row ends in its own entry's code.
        // Mutation: `init(item:)` dropping `troveID` → red.
        let ids = Dictionary(uniqueKeysWithValues: try context.fetch(FetchDescriptor<WishlistItem>()).map {
            ($0.name, $0.id.uuidString)
        })
        #expect(Set(ids.values).count == 3)
        #expect(table.rows.map(\.last) == table.rows.map { ids[$0[0]] })
    }

    @Test func exportStagesTheWishlistFilename() async throws {
        let context = try makeInMemoryContext()
        insertWanted("Vox AC15", into: context)
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context, exportService: ExportServiceSpy())
        viewModel.load()

        await viewModel.exportCSV()

        let staged = try #require(viewModel.stagedExport)
        #expect(staged.filenames == [ExportFilename.wishlist(fileExtension: "csv")])
        #expect(viewModel.isExporting == false)
    }

    @Test func canExportTracksTheVisibleListNotTheStore() throws {
        let context = try makeInMemoryContext()
        let viewModel = WishlistViewModel(modelContext: context, exportService: ExportServiceSpy())
        viewModel.load()
        #expect(!viewModel.canExport)

        insertWanted("Vox AC15", into: context)
        try context.save()
        viewModel.load()
        #expect(viewModel.canExport)

        viewModel.categoryFilter = "Photography"
        viewModel.load()
        #expect(!viewModel.canExport)
    }

    @Test func nothingIsExportedWhenTheViewIsEmpty() async throws {
        let context = try makeInMemoryContext()
        let spy = ExportServiceSpy()
        let viewModel = WishlistViewModel(modelContext: context, exportService: spy)
        viewModel.load()

        await viewModel.exportCSV()
        await viewModel.exportPDF()

        #expect(spy.tables.isEmpty)
        #expect(spy.documents.isEmpty)
        #expect(viewModel.stagedExport == nil)
    }

    @Test func aThrowingServiceSurfacesTheSharedFailureCopy() async throws {
        let context = try makeInMemoryContext()
        insertWanted("Vox AC15", into: context)
        try context.save()

        let viewModel = WishlistViewModel(
            modelContext: context,
            exportService: ExportServiceSpy(failsEveryCall: true)
        )
        viewModel.load()

        await viewModel.exportPDF()

        #expect(viewModel.exportFailureMessage == ExportCopy.failureMessage)
        #expect(viewModel.stagedExport == nil)
        #expect(viewModel.isExporting == false)
    }

    /// Criterion 8, wishlist side: the cover totals this view model's own
    /// estimated-cost arithmetic — live property and concrete figure both.
    @Test func pdfCoverTotalsTheViewModelsOwnEstimatedCost() async throws {
        let context = try makeInMemoryContext()
        insertWanted("Vox AC15", costCents: 105_000, into: context)
        insertWanted("Summicron 35", category: "Photography/Lenses", costCents: 240_000, into: context)
        try context.save()

        let spy = ExportServiceSpy()
        let viewModel = WishlistViewModel(modelContext: context, exportService: spy)
        viewModel.load()

        await viewModel.exportPDF()

        let document = try #require(spy.documents.first)
        #expect(document.entries.count == 2)
        #expect(document.cover.title == "Wishlist")
        #expect(document.cover.coverageLabel == "Whole wishlist")
        #expect(document.cover.itemCount == viewModel.items.count)

        guard case .wishlist(let estimated) = document.cover.totals else {
            Issue.record("wishlist export produced non-wishlist cover totals")
            return
        }
        #expect(estimated == viewModel.totalEstimatedCostCents)
        #expect(estimated == 345_000)
        // Entry order mirrors the visible order, same as the CSV rows.
        #expect(document.entries.map(\.name) == viewModel.items.map(\.name))
    }

    /// T019/S1 — see the items twin.
    @Test func isExportingIsObservableMidFlightAndBlocksReentry() async throws {
        let context = try makeInMemoryContext()
        insertWanted("Vox AC15", into: context)
        try context.save()

        let spy = GatedExportServiceSpy()
        let viewModel = WishlistViewModel(modelContext: context, exportService: spy)
        viewModel.load()

        let inFlight = Task { await viewModel.exportCSV() }
        for _ in 0..<10_000 where spy.csvCalls == 0 { await Task.yield() }
        try #require(spy.csvCalls == 1, "gated export never started")

        #expect(viewModel.isExporting, "progress state must be visible while generating")

        await viewModel.exportCSV()
        await viewModel.exportPDF()
        #expect(spy.csvCalls == 1)
        #expect(spy.pdfCalls == 0)

        spy.release()
        await inFlight.value
        #expect(viewModel.isExporting == false)
        #expect(viewModel.stagedExport != nil)
    }

    @Test func coverageLabelNamesTheActiveNarrowing() throws {
        let context = try makeInMemoryContext()
        insertWanted("Summicron 35", category: "Photography/Lenses", into: context)
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context, exportService: ExportServiceSpy())
        viewModel.load()
        #expect(viewModel.exportCoverageLabel == "Whole wishlist")

        viewModel.categoryFilter = "Photography/Lenses"
        viewModel.searchText = "Summicron"
        viewModel.load()

        let categoryLabel = viewModel.categoryLabels["Photography/Lenses"] ?? "Photography/Lenses"
        #expect(viewModel.exportCoverageLabel
            == "Category: \(categoryLabel) · Search: \u{201C}Summicron\u{201D}")
    }
}

/// T010's wishlist twin — see `ItemListViewModelImportTests`; one pattern,
/// both lists, with the wishlist's own target copy.
struct WishlistViewModelImportTests {
    private let dummyURL = URL(filePath: "/dev/null/import.csv")

    @Test func isImportingFileIsObservableMidFlightAndBlocksReentry() async throws {
        let context = try makeInMemoryContext()
        let spy = GatedImportServiceSpy()
        let viewModel = WishlistViewModel(modelContext: context, importService: spy)

        let inFlight = Task { await viewModel.importCSV(from: dummyURL) }
        for _ in 0..<10_000 where spy.wishlistCalls == 0 { await Task.yield() }
        try #require(spy.wishlistCalls == 1, "gated import never started")

        #expect(viewModel.isImportingFile, "progress state must be visible while parsing")

        await viewModel.importCSV(from: dummyURL)
        #expect(spy.wishlistCalls == 1)

        spy.release()
        await inFlight.value
        #expect(viewModel.isImportingFile == false)
        guard case .confirmation = viewModel.importPresentation else {
            Issue.record("expected a staged confirmation")
            return
        }
    }

    @Test func aFailureMapsToTheSharedCopyWithTheWishlistTarget() async throws {
        let context = try makeInMemoryContext()
        let spy = ImportServiceSpy(wishlist: .failure(.wrongList))
        let viewModel = WishlistViewModel(modelContext: context, importService: spy)

        await viewModel.importCSV(from: dummyURL)

        guard case .failure(let title, let message) = viewModel.importPresentation else {
            Issue.record("expected a failure presentation")
            return
        }
        #expect(title == ImportCopy.failureTitle)
        #expect(
            message
                == ImportCopy.failureMessage(for: .wrongList, target: .wishlist)
        )
        #expect(message.contains("Items export"))
        #expect(viewModel.importFailureMessage == message)
        #expect(viewModel.importReview == nil)
    }

    @Test func cancelClearsThePresentationWithoutStoreWrites() async throws {
        let context = try makeInMemoryContext()
        let spy = ImportServiceSpy(wishlist: .success(stagedWishlistSheet(names: ["OM-1"])))
        let viewModel = WishlistViewModel(modelContext: context, importService: spy)

        await viewModel.importCSV(from: dummyURL)
        #expect(viewModel.importPresentation != nil)

        viewModel.cancelImport()
        #expect(viewModel.importPresentation == nil)
        #expect(try context.fetch(FetchDescriptor<WishlistItem>()).isEmpty)
    }

    /// Rewritten for 021 (plan §14, T019): the title asks about the file; the
    /// wishlist's nouns are in the counts line; and a review never fills the
    /// failure alert.
    @Test func theReviewUsesTheWishlistNouns() async throws {
        let context = try makeInMemoryContext()
        let viewModel = WishlistViewModel(
            modelContext: context,
            importService: ImportServiceSpy(wishlist: .success(stagedWishlistSheet(names: ["OM-1"])))
        )
        await viewModel.importCSV(from: dummyURL)

        let review = try #require(viewModel.importReview)
        #expect(review.title == "Import this file?")
        #expect(review.counts == ["1 wishlist item will be added."])
        #expect((review.skippedLines + review.notes).isEmpty)
        #expect(review.offersImport)
        #expect(viewModel.importFailureMessage == nil)
    }

    /// G28 (criterion 48): the review stays up, busy, from the tap on Import
    /// until the save, and is gone after it. Mutation: `importPresentation`
    /// cleared at the top of `confirmImport()` → red.
    @Test func theReviewStaysUpWhileItsImportRunsAndClosesOnceItIsSaved() async throws {
        let container = try makeInMemoryContainer()
        let viewModel = WishlistViewModel(
            modelContext: ModelContext(container),
            importService: ImportServiceSpy(wishlist: .success(stagedWishlistSheet(names: ["One"])))
        )
        await viewModel.importCSV(from: dummyURL)

        let importing = try #require(viewModel.confirmImport())
        #expect(viewModel.importReview?.added == ["One"])
        #expect(viewModel.isImportingFile)

        await importing.value
        #expect(viewModel.importReview == nil)
        #expect(viewModel.isImportingFile == false)
        #expect(try ModelContext(container).fetch(FetchDescriptor<WishlistItem>()).map(\.name) == ["One"])
    }

    /// G28: a Cancel that lands between the tap on Import and the write
    /// neither closes the review nor stops the import. Mutation:
    /// `cancelImport()`'s guard dropped → red.
    @Test func aCancelWhileTheImportRunsIsIgnoredAndTheImportFinishes() async throws {
        let container = try makeInMemoryContainer()
        let viewModel = WishlistViewModel(
            modelContext: ModelContext(container),
            importService: ImportServiceSpy(wishlist: .success(stagedWishlistSheet(names: ["One"])))
        )
        await viewModel.importCSV(from: dummyURL)

        let importing = try #require(viewModel.confirmImport())
        viewModel.cancelImport()
        #expect(viewModel.importReview != nil)

        await importing.value
        #expect(viewModel.importReview == nil)
        #expect(try ModelContext(container).fetch(FetchDescriptor<WishlistItem>()).map(\.name) == ["One"])
    }

    /// G16 (criterion 36), the items twin's: staged before any write, and
    /// Cancel leaves a SECOND context's fetch as it was.
    @Test func theConfirmationIsStagedBeforeAnyWriteAndCancelWritesNothing() async throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        context.insert(WishlistItem(name: "Existing"))
        try context.save()
        let viewModel = WishlistViewModel(
            modelContext: context,
            importService: ImportServiceSpy(wishlist: .success(stagedWishlistSheet(names: ["OM-1", "GFX"])))
        )

        await viewModel.importCSV(from: dummyURL)
        guard case .confirmation(_, let review, nil) = viewModel.importPresentation else {
            Issue.record("expected a staged confirmation")
            return
        }
        #expect(review.summary.added == 2)
        #expect(try ModelContext(container).fetch(FetchDescriptor<WishlistItem>()).map(\.name) == ["Existing"])

        viewModel.cancelImport()
        #expect(viewModel.confirmImport() == nil)
        #expect(try ModelContext(container).fetch(FetchDescriptor<WishlistItem>()).map(\.name) == ["Existing"])
    }

    /// G16, the items twin's: a sheet whose only row is nameless writes
    /// nothing — no Import offered, `confirmImport()` nil. Mutation:
    /// `offersImport` always true → red.
    @Test func aSummaryThatWritesNothingOffersNoImportAndConfirmReturnsNil() async throws {
        let container = try makeInMemoryContainer()
        let sheet = try ImportSchema.wishlistSheet(from: [
            CSVRow(number: 1, cells: ["Name", "Estimated Cost", "Trove ID"]),
            CSVRow(number: 2, cells: ["", "450.00", UUID().uuidString]),
        ])
        try #require(sheet.rows.count == 1)
        let viewModel = WishlistViewModel(
            modelContext: ModelContext(container), importService: ImportServiceSpy(wishlist: .success(sheet))
        )

        await viewModel.importCSV(from: dummyURL)
        guard case .confirmation = viewModel.importPresentation else {
            Issue.record("expected a staged confirmation")
            return
        }
        let review = try #require(viewModel.importReview)
        #expect(review.offersImport == false)
        #expect(review.title == "Nothing to import")
        #expect(viewModel.confirmImport() == nil)
        #expect(try ModelContext(container).fetch(FetchDescriptor<WishlistItem>()).isEmpty)
    }

    /// G21 through the view model (criterion 41), wishlist side.
    @Test func aRequiredColumnsOnlyFileShowsTheTwoMissingColumnLinesAndNoDefaultsLine() async throws {
        let sheet = try ImportSchema.wishlistSheet(from: [
            CSVRow(number: 1, cells: ["Name", "Estimated Cost"]),
            CSVRow(number: 2, cells: ["OM-1", "450.00"]),
        ])
        let viewModel = WishlistViewModel(
            modelContext: try makeInMemoryContext(), importService: ImportServiceSpy(wishlist: .success(sheet))
        )

        await viewModel.importCSV(from: dummyURL)
        let review = try #require(viewModel.importReview)
        #expect(review.counts == ["1 wishlist item will be added."])
        #expect(review.skipped.isEmpty)
        #expect(review.notes == [
            "No Desire to Own column \u{2014} new items will be 2 of 3.",
            "No Added column \u{2014} new items will be dated today.",
        ])
        #expect(!review.notes.contains { $0.contains("use defaults") })
    }
}

/// A sheet of plain wishlist rows for staging tests — no store, no file.
func stagedWishlistSheet(
    names: [String],
    categoryPath: String = "Photography/Cameras"
) -> WishlistImportSheet {
    stagedWishlistSheet(names.map { name in
        WishlistExportRecord(
            name: name, categoryPath: categoryPath,
            estimatedCostCents: 45_000, currencyCode: "USD", desireToOwn: 2,
            createdAt: Date(timeIntervalSince1970: 1_500_000_000),
            notes: nil, reverbProductID: nil, year: nil, firstPhotoID: nil,
            firstPhotoAttribution: nil
        )
    })
}

/// Rows whose every cell reads, so the store's `asNew` gives each record
/// back as written — `Added` included, to the instant.
func stagedWishlistSheet(_ records: [WishlistExportRecord]) -> WishlistImportSheet {
    ImportSheet(
        rows: records.enumerated().map { offset, record in
            WishlistImportRow(
                rowNumber: offset + 2, troveID: .empty,
                name: .value(record.name),
                category: cell(record.categoryPath.isEmpty ? nil : record.categoryPath),
                notes: cell(record.notes),
                estimatedCost: .value(record.estimatedCostCents), currency: .value(record.currencyCode),
                desireToOwn: .value(record.desireToOwn), reverbProductID: cell(record.reverbProductID),
                year: cell(record.year), added: .value(record.createdAt), lookingFor: cell(record.lookingFor)
            )
        },
        skipped: [], unusedColumns: [], totalsRowNumbers: [], regionDateOrder: nil, missingDefaultColumns: []
    )
}

private func cell<Value>(_ value: Value?) -> Cell<Value> {
    value.map { .value($0) } ?? .empty
}

/// T011's wishlist twin: the commit path with the wishlist's one extra
/// move — `Added` restoring `createdAt` — and the casing-priority theft
/// that canonicalization prevents.
struct WishlistViewModelCommitTests {
    private let dummyURL = URL(filePath: "/dev/null/import.csv")

    /// 002/T016a: the items twin's guard, wishlist side — the match and the
    /// year come back with the row (criterion 19).
    @Test func commitRestoresTheReverbMatchAndTheYear() async throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let preview = stagedWishlistSheet([
            WishlistExportRecord(
                name: "Deluxe Reverb", categoryPath: "Music/Amps",
                estimatedCostCents: 124_999, currencyCode: "USD", desireToOwn: 3,
                createdAt: Date(timeIntervalSince1970: 1_500_000_000),
                notes: nil, reverbProductID: 232, year: 1966, firstPhotoID: nil,
                firstPhotoAttribution: nil
            ),
            WishlistExportRecord(
                name: "Unmatched", categoryPath: "Music/Amps",
                estimatedCostCents: 45_000, currencyCode: "USD", desireToOwn: 2,
                createdAt: Date(timeIntervalSince1970: 1_500_000_000),
                notes: nil, reverbProductID: nil, year: nil, firstPhotoID: nil,
                firstPhotoAttribution: nil
            ),
        ])

        let viewModel = WishlistViewModel(
            modelContext: context,
            importService: ImportServiceSpy(wishlist: .success(preview))
        )
        await viewModel.importCSV(from: dummyURL)
        await viewModel.confirmImport()?.value

        let saved = try ModelContext(container).fetch(
            FetchDescriptor<WishlistItem>(sortBy: [SortDescriptor(\.sortOrder)])
        )
        #expect(saved.map(\.name) == ["Deluxe Reverb", "Unmatched"])
        #expect(saved[0].reverbProductID == 232)
        #expect(saved[0].year == 1966)
        #expect(saved[1].reverbProductID == nil)
        #expect(saved[1].year == nil)
    }

    /// 020/G17 (criterion 25): live wanted entries → export records → CSV
    /// bytes → the real parse pipeline → the commit → a SECOND context,
    /// restoring every Looking for preference — `.used`, `.new` and nil, so
    /// a dropped field cannot pass. Mutation: drop `lookingFor:` from the
    /// commit → the used and new entries read nil → red.
    @Test func commitRestoresLookingForThroughTheCSV() async throws {
        let zone = TimeZone(identifier: "UTC")!
        let sourceContext = try makeInMemoryContext()
        let used = WishlistItem(name: "OM-1", categoryPath: "Photography/Cameras", lookingFor: .used)
        let new = WishlistItem(name: "Deluxe Reverb", categoryPath: "Music/Amps", lookingFor: .new)
        let unrecorded = WishlistItem(name: "Big Muff", categoryPath: "Music/Pedals")
        for wish in [used, new, unrecorded] { sourceContext.insert(wish) }
        try sourceContext.save()

        let table = ExportSchema.wishlistTable(
            [used, new, unrecorded].map { WishlistExportRecord(item: $0) }, timeZone: zone
        )
        let preview = try ImportSchema.wishlistSheet(
            from: try CSVParser.parse(CSVWriter.write(table)), timeZone: zone
        )
        try #require(preview.asAllNew().defaultedFieldCount == 0)

        let container = try makeInMemoryContainer()
        let viewModel = WishlistViewModel(
            modelContext: ModelContext(container),
            importService: ImportServiceSpy(wishlist: .success(preview))
        )
        await viewModel.importCSV(from: dummyURL)
        await viewModel.confirmImport()?.value

        let saved = try ModelContext(container).fetch(
            FetchDescriptor<WishlistItem>(sortBy: [SortDescriptor(\.sortOrder)])
        )
        #expect(saved.map(\.name) == ["OM-1", "Deluxe Reverb", "Big Muff"])
        #expect(saved.map(\.lookingFor) == [.used, .new, nil])
    }

    @Test func commitAppendsAndRestoresCreatedAtFromAdded() async throws {
        // Second-context verification — see the items twin's note (T018's
        // audit: a same-context refetch passes with `save()` deleted).
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        context.insert(WishlistItem(name: "Existing", sortOrder: 0))
        try context.save()

        let added = Date(timeIntervalSince1970: 1_500_000_000)
        let viewModel = WishlistViewModel(
            modelContext: context,
            importService: ImportServiceSpy(wishlist: .success(stagedWishlistSheet(names: ["OM-1"])))
        )
        await viewModel.importCSV(from: dummyURL)
        await viewModel.confirmImport()?.value

        let imported = try #require(
            try ModelContext(container).fetch(FetchDescriptor<WishlistItem>()).first { $0.name == "OM-1" }
        )
        #expect(imported.sortOrder == 1)
        // The fixture's record carries this instant; the init hard-sets
        // `.now`, so equality here proves the post-construction restore.
        #expect(imported.createdAt == added)
        #expect(viewModel.importPresentation == nil)
    }

    @Test func oldAddedDatesCannotStealAnExistingPathsCasing() async throws {
        let context = try makeInMemoryContext()
        context.insert(Item(name: "M6", categoryPath: "Photography/Cameras"))
        try context.save()

        // A 2015-dated wish in lowercase: without canonicalization its old
        // createdAt would outrank the existing item in the chips' earliest-
        // casing rule across both entities.
        let viewModel = WishlistViewModel(
            modelContext: context,
            importService: ImportServiceSpy(wishlist: .success(stagedWishlistSheet(
                names: ["Old Wish"], categoryPath: "photography/cameras"
            )))
        )
        await viewModel.importCSV(from: dummyURL)
        await viewModel.confirmImport()?.value

        let imported = try #require(
            try context.fetch(FetchDescriptor<WishlistItem>()).first { $0.name == "Old Wish" }
        )
        #expect(imported.categoryPath == "Photography/Cameras")
        // The chips agree: earliest casing across both entities is still
        // the existing one, because no lowercase copy ever landed.
        let helper = CategoryPathHelper(modelContext: context)
        #expect(try helper.allCategoryPaths() == ["Photography/Cameras"])
    }

    /// The items twin's (021): what `apply` wrote onto a stored entry is gone
    /// after a rollback, and the market rows a changed Reverb product cleared
    /// are back.
    @Test func rollbackRestoresTheEntriesAnUpdateWroteOnto() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let wish = awkwardWishes(in: context)[0]
        try StoredMarketRows.insert(for: wish.id, kind: .wanted, in: context)
        try context.save()
        let before = try StoredWish.all(in: container)

        let sheet = try exported([wish], changing: [0: [
            "Name": "Summilux 35", "Estimated Cost": "1950.00", "Added": "2021-05-17", "Reverb Product ID": "998877",
        ]])
        let now = Date(timeIntervalSince1970: 1_780_000_000)
        let plan = try WishlistImportStore.plan(for: sheet, in: context, timeZone: .current, now: now)
        try WishlistImportStore.apply(plan, in: context, now: now)
        try #require(wish.name == "Summilux 35")
        try #require(wish.reverbProductID == 998_877)
        try #require(try StoredMarketRows.counts(for: wish.id, in: context) == [0, 0, 0])
        try #require(context.hasChanges)

        context.rollback()
        #expect(!context.hasChanges)
        #expect(try StoredWish.all(in: container) == before)
        let refetched = try context.fetch(FetchDescriptor<WishlistItem>(sortBy: [SortDescriptor(\.sortOrder)]))
        #expect(refetched.map(StoredWish.init) == before)
        #expect(try StoredMarketRows.counts(for: wish.id, in: ModelContext(container)) == [1, 1, 1])
        #expect(try StoredMarketRows.counts(for: wish.id, in: context) == [1, 1, 1])
    }

    // MARK: - 021 T011: updates (G15, criterion 35)

    /// Criterion 35 over 22: an untouched export adds nothing, updates
    /// nothing, and leaves every stored value — `createdAt`'s time of day
    /// included — as it was. Mutation: `Added` compared by instant → red.
    @Test func anUntouchedExportReimportsAsUnchanged() async throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let wishes = awkwardWishes(in: context)
        try context.save()
        let before = try StoredWish.all(in: container)

        let viewModel = importing(try exported(wishes), in: context)
        await viewModel.importCSV(from: dummyURL)

        let summary = try #require(stagedSummary(of: viewModel))
        #expect(summary.added == 0)
        #expect(summary.updated == 0)
        #expect(summary.unchanged == wishes.count)
        #expect(summary.skipped.isEmpty)
        #expect(summary.unreadableOnUpdates == 0)
        let review = try #require(viewModel.importReview)
        #expect(review.title == "Nothing to import")
        #expect(review.counts == ["\(wishes.count) rows are unchanged."])
        #expect((review.skippedLines + review.notes).isEmpty)
        #expect(viewModel.confirmImport() == nil)
        #expect(try StoredWish.all(in: container) == before)
    }

    /// Criterion 35 over 23: the ten fields, each to a value that is neither
    /// its default nor the entry's, and nothing beside them.
    @Test func theTenFieldsChangedInAFileLandOnTheEntry() async throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let wish = awkwardWishes(in: context)[0]
        try context.save()

        let others = try StoredWish.all(in: container).dropFirst()
        var expected = StoredWish(wish)
        expected.name = "Summilux 35"
        expected.categoryPath = "Photography/Fast Lenses"
        expected.estimatedCostCents = 310_050
        expected.currencyCode = "EUR"
        expected.desireToOwn = 1
        expected.createdAt = localInstant(2021, 5, 17)
        expected.notes = "Any version"
        expected.reverbProductID = 998_877
        expected.year = 1991
        expected.lookingForRawValue = "new"

        let viewModel = importing(try exported([wish], changing: [0: [
            "Name": "Summilux 35", "Category": "Photography/Fast Lenses", "Estimated Cost": "3100.50",
            "Currency": "EUR", "Desire to Own": "1", "Added": "2021-05-17", "Notes": "Any version",
            "Reverb Product ID": "998877", "Year": "1991", "Looking For": "new",
        ]]), in: context)
        await viewModel.importCSV(from: dummyURL)
        #expect(stagedSummary(of: viewModel)?.updated == 1)
        let review = try #require(viewModel.importReview)
        #expect(review.counts == ["1 wishlist item will be updated.", "Updates can't be undone."])
        #expect((review.skippedLines + review.notes).isEmpty)
        await viewModel.confirmImport()?.value

        #expect(viewModel.importPresentation == nil)
        #expect(try StoredWish.all(in: container) == [expected] + others)
    }

    /// Criterion 45 through the intents: the reason is on the confirmation,
    /// which offers no Import.
    @Test func aBoughtEntrysRowIsListedAsAlreadyBought() async throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let wish = awkwardWishes(in: context)[0]
        try boughtThroughTheStore(wish, in: context)
        let before = try StoredWish.all(in: container)

        let viewModel = importing(try exported([wish], changing: [0: ["Estimated Cost": "1950.00"]]), in: context)
        await viewModel.importCSV(from: dummyURL)
        let review = try #require(viewModel.importReview)
        #expect(review.counts == ["1 row will be skipped."])
        #expect(review.skipped == ["Row 2 \u{2014} already bought"])
        #expect(review.notes.isEmpty)
        #expect(!review.offersImport)
        #expect(viewModel.confirmImport() == nil)
        #expect(try StoredWish.all(in: container) == before)
    }

    // MARK: - 021 T011: the unknown-codes warning (G22, criterion 43)

    @Test func theUnknownCodesWarningCountsTheRowsAddedKeepingACode() async throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let wanted = WishlistItem(name: "A", sortOrder: 0)
        let bought = WishlistItem(name: "B", sortOrder: 1)
        context.insert(wanted)
        context.insert(bought)
        try boughtThroughTheStore(bought, in: context)
        func staged(_ rows: [[String: String]]) async throws -> (summary: ImportSummary, lines: [String]) {
            let viewModel = importing(try importSheet(rows), in: context)
            await viewModel.importCSV(from: dummyURL)
            let review = try #require(viewModel.importReview)
            return (try #require(stagedSummary(of: viewModel)), review.counts + review.skippedLines + review.notes)
        }

        let mixed = try await staged([
            ["Name": "A", "Trove ID": wanted.id.uuidString],
            ["Name": "C", "Trove ID": UUID().uuidString],
            ["Name": "D"],
        ])
        #expect(mixed.summary.added == 2)
        #expect(mixed.summary.keptCodeAdds == 1)
        #expect(mixed.lines.contains(
            "1 row has a Trove ID this iPhone doesn't have yet. If iCloud is still bringing your collection "
                + "down, wait \u{2014} importing now adds it a second time."
        ))

        let matching = try await staged([["Name": "A", "Trove ID": wanted.id.uuidString]])
        #expect(matching.summary.updated == 1)
        #expect(matching.summary.keptCodeAdds == 0)
        #expect(!matching.lines.contains { $0.contains("this iPhone doesn't have yet") })

        let alreadyBought = try await staged([["Name": "B", "Trove ID": bought.id.uuidString], ["Name": "D"]])
        #expect(alreadyBought.summary.added == 1)
        #expect(alreadyBought.summary.keptCodeAdds == 0)
        #expect(!alreadyBought.lines.contains { $0.contains("this iPhone doesn't have yet") })
    }

    // MARK: - 021 T011: the wishlist changed under the confirmation (G23, criterion 47)

    /// An entry carrying the staged row's code arrives, as iCloud would
    /// deliver it: the confirm writes nothing and asks again over the new
    /// numbers, and confirming that one updates the entry. Mutations: the
    /// reviews not compared → the first confirm writes → red; the notice left
    /// nil → red.
    @Test func anEntryArrivingUnderAStagedCodeIsAskedAboutAgainNotUpdated() async throws {
        let container = try makeInMemoryContainer()
        let code = UUID()
        let viewModel = importing(
            try importSheet([["Name": "Vox AC15", "Notes": "From the file", "Trove ID": code.uuidString]]),
            in: ModelContext(container)
        )
        await viewModel.importCSV(from: dummyURL)
        #expect(stagedSummary(of: viewModel)?.added == 1)

        let arrival = ModelContext(container)
        let arrived = WishlistItem(name: "Vox AC15", estimatedCostCents: 80_000, notes: "From iCloud", sortOrder: 4)
        arrived.id = code
        arrival.insert(arrived)
        try arrival.save()
        let before = try StoredWish.all(in: container)

        await viewModel.confirmImport()?.value
        #expect(try StoredWish.all(in: container) == before)
        guard case .confirmation(_, let review, let notice) = viewModel.importPresentation else {
            Issue.record("expected the confirmation again")
            return
        }
        #expect(notice == .collectionChanged)
        #expect(review.summary.updated == 1)
        #expect(review.summary.added == 0)
        let shown = try #require(viewModel.importReview)
        #expect(shown.notice == "Your collection changed while this was open. Check the numbers again.")
        #expect(shown.counts.contains("Updates can't be undone."))
        #expect(shown.offersImport)

        await viewModel.confirmImport()?.value
        #expect(viewModel.importPresentation == nil)
        let stored = try StoredWish.all(in: container)
        #expect(stored.map(\.id) == [code])
        #expect(stored.map(\.notes) == ["From the file"])
        #expect(stored.map(\.sortOrder) == [4])
    }

    /// The other side: a store nothing touched is written at the first
    /// confirm, updates and adds together.
    @Test func anUntouchedStoreIsWrittenAtTheFirstConfirm() async throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let wish = WishlistItem(name: "Vox AC15", notes: "Before", sortOrder: 0)
        context.insert(wish)
        try context.save()

        let viewModel = importing(try importSheet([
            ["Name": "Vox AC15", "Notes": "From the file", "Trove ID": wish.id.uuidString],
            ["Name": "Strat", "Trove ID": UUID().uuidString],
        ]), in: context)
        await viewModel.importCSV(from: dummyURL)
        await viewModel.confirmImport()?.value

        #expect(viewModel.importPresentation == nil)
        let stored = try StoredWish.all(in: container)
        #expect(stored.map(\.name) == ["Vox AC15", "Strat"])
        #expect(stored.map(\.notes) == ["From the file", nil])
    }

    /// A change that moves no count: the same row is skipped for another
    /// reason. Mutation: compared on the counts alone → the other row is
    /// added → red.
    @Test func aRowSkippedForANewReasonIsAskedAboutAgainThoughNoCountMoved() async throws {
        let container = try makeInMemoryContainer()
        let store = ModelContext(container)
        let item = Item(name: "Summicron 35")
        let code = item.id
        store.insert(item)
        try store.save()

        let viewModel = importing(
            try importSheet([["Name": "Strat"], ["Name": "Summicron 35", "Trove ID": code.uuidString]]),
            in: ModelContext(container)
        )
        await viewModel.importCSV(from: dummyURL)
        let staged = try #require(stagedSummary(of: viewModel))
        #expect(staged.added == 1)
        #expect(staged.skipped == [SkippedRow(rowNumber: 3, reason: "its Trove ID belongs to the other list")])

        store.delete(item)
        for name in ["Twin 1", "Twin 2"] {
            let twin = WishlistItem(name: name)
            twin.id = code
            store.insert(twin)
        }
        try store.save()

        await viewModel.confirmImport()?.value
        #expect(try StoredWish.all(in: container).map(\.name) == ["Twin 1", "Twin 2"])
        guard case .confirmation(_, let review, .collectionChanged) = viewModel.importPresentation else {
            Issue.record("expected the confirmation again, with the notice")
            return
        }
        #expect(review.summary.added == 1)
        #expect(review.summary.skipped == [SkippedRow(rowNumber: 3, reason: "its Trove ID matches more than one item")])
    }

    // MARK: - 021 T019: what the review shows changed under it (G29, criterion 52)

    /// The entry's own value moves on while the review is open, and no count
    /// does: nothing is written over it, the review shows the value it has now,
    /// and Import on that one applies. Mutations: `plan.review.summary` compared
    /// in place of `plan.review` → the first confirm writes → red; the review
    /// shown again built from the staged one → the old value → red.
    @Test(arguments: ChangeSource.allCases)
    func anOldValueChangedUnderTheReviewIsShownAgainNotOverwritten(source: ChangeSource) async throws {
        let (container, viewModel, staged) = try await reviewing(["Estimated Cost": "3050.00"])
        #expect(staged.updates == [ImportReview.Update(name: "Canon EOS R5", fields: [
            ImportReview.Field(label: "Estimated Cost", old: dollars(290_000), new: dollars(305_000)),
        ])])

        try change(from: source, under: viewModel, in: container) { $0.estimatedCostCents = 299_500 }
        let before = try StoredWish.all(in: container)
        try #require(before.map(\.estimatedCostCents) == [299_500])

        await viewModel.confirmImport()?.value
        #expect(try StoredWish.all(in: container) == before)
        let review = try #require(viewModel.importReview)
        #expect(review.updates == [ImportReview.Update(name: "Canon EOS R5", fields: [
            ImportReview.Field(label: "Estimated Cost", old: dollars(299_500), new: dollars(305_000)),
        ])])
        #expect(review.notice == "Your collection changed while this was open. Check the numbers again.")
        #expect(review.counts == staged.counts)

        await viewModel.confirmImport()?.value
        #expect(viewModel.importPresentation == nil)
        #expect(try StoredWish.all(in: container).map(\.estimatedCostCents) == [305_000])
    }

    /// The same for the name the change is listed under, by a row that leaves
    /// the name alone. Mutation: `plan.review.summary` compared → red.
    @Test(arguments: ChangeSource.allCases)
    func aNameChangedUnderTheReviewIsShownAgainBeforeAnythingIsWritten(source: ChangeSource) async throws {
        let (container, viewModel, staged) = try await reviewing(["Name": "", "Estimated Cost": "3050.00"])
        #expect(staged.updates.map(\.name) == ["Canon EOS R5"])

        try change(from: source, under: viewModel, in: container) { $0.name = "Canon R5 (boxed)" }
        let before = try StoredWish.all(in: container)
        try #require(before.map(\.name) == ["Canon R5 (boxed)"])

        await viewModel.confirmImport()?.value
        #expect(try StoredWish.all(in: container) == before)
        let review = try #require(viewModel.importReview)
        #expect(review.updates == [
            ImportReview.Update(name: "Canon R5 (boxed)", fields: staged.updates[0].fields),
        ])
        #expect(review.notice == "Your collection changed while this was open. Check the numbers again.")
        #expect(review.counts == staged.counts)

        await viewModel.confirmImport()?.value
        #expect(viewModel.importPresentation == nil)
        let stored = try StoredWish.all(in: container)
        #expect(stored.map(\.name) == ["Canon R5 (boxed)"])
        #expect(stored.map(\.estimatedCostCents) == [305_000])
    }

    /// The same for one of two changed fields the store has already taken: the
    /// entry is still one update, with one field fewer. Mutation:
    /// `plan.review.summary` compared → red.
    @Test(arguments: ChangeSource.allCases)
    func aFieldTheStoreAlreadyTookLeavesTheReviewBeforeAnythingIsWritten(source: ChangeSource) async throws {
        let (container, viewModel, staged) = try await reviewing(["Estimated Cost": "3050.00", "Notes": "Boxed"])
        #expect(staged.updates.map { $0.fields.map(\.label) } == [["Estimated Cost", "Notes"]])

        try change(from: source, under: viewModel, in: container) { $0.notes = "Boxed" }
        let before = try StoredWish.all(in: container)
        try #require(before.map(\.notes) == ["Boxed"])

        await viewModel.confirmImport()?.value
        #expect(try StoredWish.all(in: container) == before)
        let review = try #require(viewModel.importReview)
        #expect(review.updates.map { $0.fields.map(\.label) } == [["Estimated Cost"]])
        #expect(review.notice == "Your collection changed while this was open. Check the numbers again.")
        #expect(review.counts == staged.counts)

        await viewModel.confirmImport()?.value
        #expect(viewModel.importPresentation == nil)
        let stored = try StoredWish.all(in: container)
        #expect(stored.map(\.estimatedCostCents) == [305_000])
        #expect(stored.map(\.notes) == ["Boxed"])
    }

    /// What VoiceOver's announcement relies on, read at the moment
    /// `isImportingFile` turns false: a review shown again has its notice, the
    /// same one twice running included, and an import that went through has no
    /// review, so no older notice can be spoken over a success. Mutation: the
    /// flag lowered and a yield taken before the review is cleared → red.
    @Test func theReviewIsSettledWhenTheImportFlagFalls() async throws {
        let (container, viewModel, _) = try await reviewing(["Estimated Cost": "3050.00"])

        func reviewAsTheFlagFalls() async throws -> ImportReviewContent? {
            let seen = ReviewSeen()
            let commit = try #require(viewModel.confirmImport())
            withObservationTracking {
                _ = viewModel.isImportingFile
            } onChange: {
                MainActor.assumeIsolated { seen.reviews.append(viewModel.importReview) }
            }
            await commit.value
            try #require(seen.reviews.count == 1)
            return seen.reviews[0]
        }

        let notice = "Your collection changed while this was open. Check the numbers again."
        for cents in [299_500, 299_600] {
            try change(from: .anotherContext, under: viewModel, in: container) { $0.estimatedCostCents = cents }
            #expect(try await reviewAsTheFlagFalls()?.notice == notice)
        }
        #expect(try await reviewAsTheFlagFalls() == nil)
        #expect(try StoredWish.all(in: container).map(\.estimatedCostCents) == [305_000])
    }

    /// One stored entry, on the loaded list, with its own exported row changed
    /// by `cells` and up for review.
    private func reviewing(_ cells: [String: String]) async throws -> (
        container: ModelContainer, viewModel: WishlistViewModel, staged: ImportReviewContent
    ) {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let wish = WishlistItem(name: "Canon EOS R5", categoryPath: "Photography/Cameras", estimatedCostCents: 290_000, notes: "Loose")
        context.insert(wish)
        try context.save()
        let viewModel = importing(try exported([wish], changing: [0: cells]), in: context)
        viewModel.load()
        await viewModel.importCSV(from: dummyURL)
        return (container, viewModel, try #require(viewModel.importReview))
    }

    /// Changes and saves the entry the view model is holding, from its own
    /// context or from another one.
    private func change(
        from source: ChangeSource, under viewModel: WishlistViewModel, in container: ModelContainer,
        _ edit: (WishlistItem) -> Void
    ) throws {
        let held = try #require(viewModel.items.first)
        switch source {
        case .theListsOwnContext:
            edit(held)
            try held.modelContext?.save()
        case .anotherContext:
            let other = ModelContext(container)
            edit(try #require(try other.fetch(FetchDescriptor<WishlistItem>()).first))
            try other.save()
        }
    }

    private func dollars(_ cents: Int) -> String { cents.formattedAsExactCurrency(currencyCode: "USD") }

    // MARK: - 021 T011: helpers

    private func importing(_ sheet: WishlistImportSheet, in context: ModelContext) -> WishlistViewModel {
        WishlistViewModel(modelContext: context, importService: ImportServiceSpy(wishlist: .success(sheet)))
    }

    private func stagedSummary(of viewModel: WishlistViewModel) -> ImportSummary? {
        guard case .confirmation(_, let review, nil) = viewModel.importPresentation else { return nil }
        return review.summary
    }

    /// Marked as bought the way the app does it, and saved.
    private func boughtThroughTheStore(_ wish: WishlistItem, in context: ModelContext) throws {
        let date = Date(timeIntervalSince1970: 1_780_000_000)
        try WishlistPurchaseStore.markBought(
            wish, purchase: Purchase(date: date, priceCents: 250_000, location: nil, condition: .good),
            at: date, in: context
        )
        try context.save()
    }

    /// The entries' export as the app writes and reads it — records, CSV
    /// text, parser, sheet, in the device's own time zone — with cells
    /// replaced by row and header.
    private func exported(
        _ wishes: [WishlistItem], changing changes: [Int: [String: String]] = [:]
    ) throws -> WishlistImportSheet {
        let table = ExportSchema.wishlistTable(wishes.map { WishlistExportRecord(item: $0) })
        let rows = table.rows.enumerated().map { index, row in
            zip(ExportSchema.wishlistHeaders, row).map { changes[index]?[$0] ?? $1 }
        }
        return try ImportSchema.wishlistSheet(
            from: CSVParser.parse(CSVWriter.write(CSVTable(headers: table.headers, rows: rows)))
        )
    }

    /// A sheet read from rows given by header, the cells that would count a
    /// default filled in.
    private func importSheet(_ rows: [[String: String]]) throws -> WishlistImportSheet {
        let table = CSVTable(headers: ExportSchema.wishlistHeaderRow, rows: rows.map { row in
            let filled = ["Estimated Cost": "550.00", "Desire to Own": "3", "Added": "2024-01-01"]
                .merging(row) { _, new in new }
            return ExportSchema.wishlistHeaders.map { filled[$0] ?? "" }
        })
        return try ImportSchema.wishlistSheet(from: CSVParser.parse(CSVWriter.write(table)))
    }

    /// Values an export can lose or a careless comparison can call changed:
    /// `createdAt` with a time of day, padded and multi-line notes, a name
    /// that needs quoting, a cost of nothing. The first has every field
    /// filled. Inserted, not saved.
    private func awkwardWishes(in context: ModelContext) -> [WishlistItem] {
        let wishes = [
            WishlistItem(
                name: "Summicron 35", categoryPath: "Photography/Lenses", estimatedCostCents: 210_000,
                currencyCode: "GBP", notes: "Line one\nLine two\r\n\r\nLine four", desireToOwn: 3, sortOrder: 0,
                reverbProductID: 160_322, year: 1984, lookingFor: .used
            ),
            WishlistItem(
                name: "Strat, \"sunburst\"", categoryPath: "Music/Guitars", estimatedCostCents: 120_099,
                notes: "  padded on both sides \n", desireToOwn: 1, sortOrder: 1, lookingFor: .new
            ),
            WishlistItem(name: "Blues Junior", categoryPath: "Music/Amps", sortOrder: 2),
        ]
        let added = [
            localInstant(2019, 3, 9, hour: 15), localInstant(2022, 11, 30, hour: 23), localInstant(2020, 1, 1, hour: 14),
        ]
        for (wish, createdAt) in zip(wishes, added) {
            wish.createdAt = createdAt
            context.insert(wish)
        }
        return wishes
    }

    /// In the device's time zone, which is the one the view model imports in.
    private func localInstant(_ year: Int, _ month: Int, _ day: Int, hour: Int = 0) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }
}

// 012's `WishlistViewModelTemplateTests` moved to
// `SettingsViewModelTemplateTests` with the intent (013/T010, T013).

// MARK: - 015/G9: what leaves the Wishlist

/// G9 (015, plan §4 and Q11, criteria 8 and 11). A bought entry is off the
/// Wishlist entirely: out of the list, the count, the chips and the header's
/// total, and still out after a reorder.
///
/// Every fixture here makes the bought entry differ from the live ones in
/// *each* dimension asserted — a different name, a different category, a
/// different estimated cost — so each assertion fails for its own reason
/// rather than sharing one. A bought entry indistinguishable from a live one
/// would prove nothing.
@Suite("A bought entry leaves the Wishlist")
struct WishlistBoughtExclusionTests {
    private let boughtAt = Date(timeIntervalSince1970: 1_780_000_000)

    @discardableResult
    private func insert(
        _ name: String,
        category: String,
        costCents: Int,
        order: Int,
        into context: ModelContext
    ) -> WishlistItem {
        let wanted = WishlistItem(
            name: name,
            categoryPath: category,
            estimatedCostCents: costCents,
            sortOrder: order
        )
        context.insert(wanted)
        return wanted
    }

    /// Through `WishlistPurchaseStore` — the app's only writer of the marker,
    /// so these fixtures are bought the way the app buys.
    @discardableResult
    private func buy(_ wanted: WishlistItem, priceCents: Int, in context: ModelContext) throws -> Item {
        let item = try WishlistPurchaseStore.markBought(
            wanted,
            purchase: Purchase(date: boughtAt, priceCents: priceCents, location: "Reverb", condition: .excellent),
            at: boughtAt,
            in: context
        )
        try context.save()
        return item
    }

    /// A figure row for a subject, written through the store's own writer.
    private func seedFigure(for id: UUID, medianCents: Int, in context: ModelContext) throws {
        let product = MarketProduct(
            id: 42,
            slug: "product-42",
            title: "Product 42",
            usedLowCents: 100_000,
            usedTotal: 12,
            listingsURL: URL(string: "https://api.reverb.com/api/listings/all?cp_ids%5B%5D=42")!
        )
        let figure = MarketFigure(
            medianCents: medianCents, lowCents: 100_000, highCents: 400_000,
            count: 12, fetchedAt: boughtAt, isTruncated: false, yearScope: .any
        )
        try MarketLocalStore.record(
            .figure(figure), product: product,
            for: MarketSubjectKey(subjectID: id, kind: .wanted), in: context
        )
        try context.save()
    }

    /// The list, the chips, the header total and the market summaries.
    /// `totalCount` is asserted in
    /// `buyingTheOnlyWantedEntryLandsOnTodaysNothingAddedState` below and
    /// deliberately not here, so a count left deriving from the whole fetch
    /// reddens that one leg and names itself.
    ///
    /// The bought entry's figure row is seeded *after* the purchase on
    /// purpose. `markBought` clears this device's rows first (Q12), so a
    /// locally-made purchase leaves none — but the rows live in the
    /// device-local store while the marker syncs through CloudKit
    /// (`TwoStoreContainerTests`), so an entry bought on another device
    /// arrives here marked, with this device's figure row still sitting
    /// beside it. That is the state this leg guards, and it is why the leg
    /// can fail at all.
    @Test func aBoughtEntryIsOutOfTheListTheChipsTheTotalAndTheMarketSummaries() throws {
        let context = try makeInMemoryContext()
        let amp = insert("Vox AC15", category: "Music/Amps", costCents: 10_000, order: 0, into: context)
        let gibson = insert("Gibson ES-335", category: "Music/Guitars", costCents: 250_000, order: 1, into: context)
        try context.save()
        try buy(gibson, priceCents: 300_000, in: context)
        try seedFigure(for: amp.id, medianCents: 140_000, in: context)
        try seedFigure(for: gibson.id, medianCents: 390_000, in: context)

        let viewModel = WishlistViewModel(modelContext: context, now: { self.boughtAt })
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["Vox AC15"])
        #expect(viewModel.categoryOptions == ["Music/Amps"], "the bought entry's category still offers a chip")
        #expect(viewModel.categoryLabels == ["Music/Amps": "Amps"])
        #expect(viewModel.totalEstimatedCostCents == 10_000, "the bought entry's estimate is still in the header total")
        #expect(viewModel.emptyReason == nil)
        // The live entry's summary proves the derivation still works, so the
        // bought entry's absence can't be "no summaries at all".
        #expect(viewModel.marketSummaries[amp.id]?.medianCents == 140_000)
        #expect(viewModel.marketSummaries[gibson.id] == nil, "the bought entry still has a market summary")
    }

    /// Criterion 11, and Q11's reason for splitting the count as well as the
    /// list: today's `.nothingAdded` state, no new case. The second half is
    /// the hazard a stale `totalCount` would cause — a chip the person chose
    /// before the purchase is still selected, and a count that still holds
    /// the bought row turns "nothing here yet" into "your filter matched
    /// nothing".
    @Test func buyingTheOnlyWantedEntryLandsOnTodaysNothingAddedState() throws {
        let context = try makeInMemoryContext()
        let amp = insert("Vox AC15", category: "Music/Amps", costCents: 10_000, order: 0, into: context)
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context)
        viewModel.load()
        try #require(viewModel.items.count == 1)
        try #require(viewModel.totalCount == 1)
        try #require(viewModel.emptyReason == nil)

        try buy(amp, priceCents: 120_000, in: context)
        viewModel.load()

        #expect(viewModel.items.isEmpty)
        #expect(viewModel.totalCount == 0, "a bought entry is still in the count the empty state is decided by")
        #expect(viewModel.emptyReason == .nothingAdded)

        viewModel.categoryFilter = "Music/Amps"
        viewModel.load()

        #expect(
            viewModel.emptyReason == .nothingAdded,
            "with the chip still selected, a stale count reads as a filter's empty state instead"
        )
    }

    /// A reorder renumbers the visible rows from zero (plan §4), so a bought
    /// entry's stale position collides with a live one. The bought entry sits
    /// at position 0 and the live rows at 1 and 2 for exactly that reason:
    /// the drag renumbers them to 0 and 1, so one live row lands on the
    /// bought row's stored position. It must still be absent on the next
    /// load, and still be in the store.
    @Test func aBoughtEntryNeverReappearsAfterAReorder() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let gibson = insert("Gibson ES-335", category: "Music/Guitars", costCents: 250_000, order: 0, into: context)
        insert("Vox AC15", category: "Music/Amps", costCents: 10_000, order: 1, into: context)
        insert("Fender Twin", category: "Music/Amps", costCents: 180_000, order: 2, into: context)
        try context.save()
        try buy(gibson, priceCents: 300_000, in: context)

        let viewModel = WishlistViewModel(modelContext: context)
        viewModel.load()
        try #require(viewModel.items.map(\.name) == ["Vox AC15", "Fender Twin"])

        viewModel.moveDown(id: try #require(viewModel.items.first).id)
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["Fender Twin", "Vox AC15"])
        #expect(viewModel.categoryOptions == ["Music/Amps"])
        #expect(viewModel.loadFailureMessage == nil)

        let elsewhere = ModelContext(container)
        let stored = try elsewhere.fetch(FetchDescriptor<WishlistItem>())
        #expect(stored.count == 3, "the bought entry was deleted, not just hidden")
        let bought = try #require(stored.first { $0.name == "Gibson ES-335" })
        #expect(bought.isBought)
        #expect(
            stored.contains { !$0.isBought && $0.sortOrder == bought.sortOrder },
            "the collision this test exists for never happened — the fixture's positions drifted"
        )
    }
}

// MARK: - 015/T006: the Wishlist row's purchase intent

/// The host-specific half of T006's guards — the cross-host ones
/// (`everyHostSeedsThePurchaseSheetIdentically`, the landing comparison and
/// the refusal scan) live in `WishlistDetailViewModelTests`, where a claim
/// about three screens agreeing can be stated once.
@Suite("Marking bought from a Wishlist row")
struct WishlistRowPurchaseTests {
    private let now = Date(timeIntervalSince1970: 1_783_000_000)

    private func purchase(priceCents: Int = 219_500) -> Purchase {
        Purchase(date: Date(timeIntervalSince1970: 1_781_234_567), priceCents: priceCents, location: "Kerrisdale Cameras", condition: .good)
    }

    /// A successful purchase reloads, so the row is gone from the list, the
    /// count behind the screen's chrome drops, and the header's total drops
    /// with it — the three things `load()` is what supplies here.
    @Test func aPurchaseTakesTheRowOffTheListImmediately() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        insertWanted("Summicron", category: "Photography/Lenses", costCents: 240_000, order: 0, into: context)
        insertWanted("Vox AC15", category: "Music/Amps", costCents: 90_000, order: 1, into: context)
        try context.save()

        let viewModel = WishlistViewModel(modelContext: context, now: { self.now })
        viewModel.load()
        #expect(viewModel.items.count == 2)
        #expect(viewModel.totalCount == 2)
        #expect(viewModel.totalEstimatedCostCents == 330_000)

        let row = try #require(viewModel.items.first { $0.name == "Summicron" })
        #expect(viewModel.markBought(row, purchase: purchase()))

        #expect(viewModel.items.map(\.name) == ["Vox AC15"], "the bought entry leaves the list without a second load()")
        #expect(viewModel.totalCount == 1, "and leaves the count the screen's chrome is gated on")
        #expect(viewModel.totalEstimatedCostCents == 90_000, "and leaves the header's total")
        #expect(viewModel.categoryOptions == ["Music/Amps"], "and leaves the chip row")
        #expect(viewModel.loadFailureMessage == nil)

        // A second context, so this is what actually reached the store rather
        // than what the shared context is still holding unsaved.
        let elsewhere = ModelContext(container)
        let stored = try elsewhere.fetch(FetchDescriptor<Item>())
        #expect(stored.map(\.name) == ["Summicron"], "the owned item is saved, not merely pending")
        #expect(stored.first?.purchasePriceCents == 219_500, "at what was paid, not the 240,000 estimate")
        let entries = try elsewhere.fetch(FetchDescriptor<WishlistItem>())
        #expect(entries.count == 2, "the entry itself is kept, marked rather than deleted (Decision 3)")
        #expect(entries.first { $0.name == "Summicron" }?.boughtDate == now)
        #expect(entries.first { $0.name == "Vox AC15" }?.boughtDate == nil)
    }
}

/// 021 G20 (criterion 42): two stored wishlist entries sharing one `id`,
/// one figure row filed under it and a sell plan on each. The list loads
/// both, and a delete removes the copy the person acted on.
@Suite("WishlistViewModel — two entries sharing one id")
struct WishlistViewModelSharedIDTests {
    private let clock = Date(timeIntervalSince1970: 1_800_000_000)
    private let shared = UUID()

    /// Different names and wishlist positions, so the load order is fixed and
    /// each survivor is identifiable.
    private func twins() throws -> (ModelContainer, ModelContext) {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        for (name, order) in [("Martin D-18 (synced)", 0), ("Martin D-18 (imported)", 1)] {
            let wanted = WishlistItem(
                name: name,
                categoryPath: "Music/Guitars",
                estimatedCostCents: 240_000,
                sortOrder: order
            )
            wanted.id = shared
            context.insert(wanted)
            SellPlanStore.create(for: wanted, at: clock.addingTimeInterval(-86_400))
        }
        try MarketLocalStore.record(
            .figure(MarketFigure(
                medianCents: 230_000, lowCents: 220_000, highCents: 240_000,
                count: 12, fetchedAt: clock, isTruncated: false, yearScope: .any
            )),
            product: MarketProduct(
                id: 182_769,
                slug: "martin-d-18",
                title: "Martin D-18",
                usedLowCents: 100_000,
                usedTotal: 108,
                listingsURL: URL(string: "https://api.reverb.com/api/listings/all?cp_ids%5B%5D=320855")!
            ),
            for: MarketSubjectKey(subjectID: shared, kind: .wanted),
            in: context
        )
        try context.save()
        return (container, context)
    }

    private func remainingNames(in container: ModelContainer) throws -> [String] {
        let id = shared
        return try ModelContext(container)
            .fetch(FetchDescriptor<WishlistItem>(predicate: #Predicate { $0.id == id }))
            .map(\.name)
    }

    @Test func loadReturnsAndListsBothTwins() throws {
        let (_, context) = try twins()
        let viewModel = WishlistViewModel(modelContext: context, now: { self.clock })

        viewModel.load()

        #expect(viewModel.items.count == 2)
        #expect(Set(viewModel.items.map(\.name)) == ["Martin D-18 (synced)", "Martin D-18 (imported)"])
    }

    @Test func deletingTheTwinLoadedSecondLeavesTheFirst() throws {
        let (container, context) = try twins()
        let viewModel = WishlistViewModel(modelContext: context, now: { self.clock })
        viewModel.load()
        let first = try #require(viewModel.items.first)
        let second = try #require(viewModel.items.last)
        let keptName = first.name

        viewModel.delete(id: second.id, row: second.persistentModelID)

        #expect(try remainingNames(in: container) == [keptName])
    }

    @Test func deletingTheTwinLoadedFirstLeavesTheSecond() throws {
        let (container, context) = try twins()
        let viewModel = WishlistViewModel(modelContext: context, now: { self.clock })
        viewModel.load()
        let first = try #require(viewModel.items.first)
        let second = try #require(viewModel.items.last)
        let keptName = second.name

        viewModel.delete(id: first.id, row: first.persistentModelID)

        #expect(try remainingNames(in: container) == [keptName])
    }
}
