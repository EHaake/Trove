import Foundation
import SwiftData
import Testing
@testable import Trove

private func insertItem(
    _ name: String,
    category: String = "Music/Guitars",
    desire: Int = 3,
    priceCents: Int = 0,
    valueCents: Int? = nil,
    serial: String? = nil,
    purchasedAt seconds: TimeInterval = 0,
    order: Int = 0,
    createdAt: TimeInterval? = nil,
    into context: ModelContext
) {
    let item = Item(
        name: name,
        categoryPath: category,
        purchasePriceCents: priceCents,
        purchaseDate: Date(timeIntervalSince1970: seconds),
        serialNumber: serial,
        currentValueCents: valueCents,
        desireToKeep: desire,
        sortOrder: order
    )
    if let createdAt {
        item.createdAt = Date(timeIntervalSince1970: createdAt)
    }
    context.insert(item)
}

@Suite("ItemListViewModel — loading and filtering")
struct ItemListViewModelFilterTests {
    @Test func startsEmptyBeforeLoading() throws {
        let context = try makeInMemoryContext()
        let viewModel = ItemListViewModel(modelContext: context)

        #expect(viewModel.items.isEmpty)
        #expect(viewModel.isEmpty)
    }

    @Test func staysEmptyWhenThereAreNoItems() throws {
        let context = try makeInMemoryContext()
        let viewModel = ItemListViewModel(modelContext: context)

        viewModel.load()

        #expect(viewModel.items.isEmpty)
        #expect(viewModel.isEmpty)
    }

    @Test func loadsEveryItemWhenNoFilterIsSet() throws {
        let context = try makeInMemoryContext()
        insertItem("Telecaster", into: context)
        insertItem("Leica M6", category: "Photography/Cameras", into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.load()

        #expect(viewModel.items.count == 2)
        #expect(viewModel.isEmpty == false)
    }

    /// Prefix matching, per plan.md: filtering by a parent shows its children.
    @Test func filtersByCategoryPrefix() throws {
        let context = try makeInMemoryContext()
        insertItem("Leica M6", category: "Photography/Cameras", into: context)
        insertItem("Summicron 35", category: "Photography/Lenses", into: context)
        insertItem("Telecaster", category: "Music/Guitars", into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.categoryFilter = "Photography"
        viewModel.load()

        #expect(viewModel.items.count == 2)
        #expect(viewModel.items.allSatisfy { $0.categoryPath.hasPrefix("Photography") })
    }

    @Test(arguments: ["PHOTOGRAPHY", "photography", "PHOTOGRAPHY/CAMERAS", "photography/cameras"])
    func filtersCaseInsensitively(filter: String) throws {
        let context = try makeInMemoryContext()
        insertItem("Leica M6", category: "Photography/Cameras", into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.categoryFilter = filter
        viewModel.load()

        #expect(viewModel.items.count == 1, "filter \(filter) matched nothing")
    }

    /// A chip's filter is always a category that exists, never something
    /// half-typed, so a partial segment shouldn't match. This used to: the
    /// filter shared the autocomplete rule, which meant selecting "Music/Amps"
    /// also pulled in "Music/Amplifiers".
    @Test func doesNotMatchAPartialSegment() throws {
        let context = try makeInMemoryContext()
        insertItem("Leica M6", category: "Photography/Cameras", into: context)
        insertItem("Blues Junior", category: "Music/Amplifiers", into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.categoryFilter = "Photography/Cam"
        viewModel.load()
        #expect(viewModel.items.isEmpty)

        viewModel.categoryFilter = "Music/Amps"
        viewModel.load()
        #expect(viewModel.items.isEmpty)
    }

    /// Prefix, not substring — a filter has to match from the start of the path.
    @Test func doesNotMatchMidPathSubstrings() throws {
        let context = try makeInMemoryContext()
        insertItem("Telecaster", category: "Music/Guitars/Electric", into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.categoryFilter = "Guitars"
        viewModel.load()

        #expect(viewModel.items.isEmpty)
    }

    @Test func aFilterMatchingNothingYieldsAnEmptyList() throws {
        let context = try makeInMemoryContext()
        insertItem("Telecaster", category: "Music/Guitars", into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.categoryFilter = "Audio"
        viewModel.load()

        #expect(viewModel.items.isEmpty)
        #expect(viewModel.isEmpty)
    }

    @Test func clearingTheFilterRestoresEverything() throws {
        let context = try makeInMemoryContext()
        insertItem("Telecaster", category: "Music/Guitars", into: context)
        insertItem("Leica M6", category: "Photography/Cameras", into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.categoryFilter = "Music"
        viewModel.load()
        #expect(viewModel.items.count == 1)

        viewModel.categoryFilter = ""
        viewModel.load()
        #expect(viewModel.items.count == 2)
    }

    @Test func reloadingPicksUpNewlyInsertedItems() throws {
        let context = try makeInMemoryContext()
        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.load()
        #expect(viewModel.items.isEmpty)

        insertItem("Telecaster", into: context)
        try context.save()
        viewModel.load()

        #expect(viewModel.items.count == 1)
    }
}

@Suite("ItemListViewModel — search")
struct ItemListViewModelSearchTests {
    @Test func matchesOnName() throws {
        let context = try makeInMemoryContext()
        insertItem("Leica M6", into: context)
        insertItem("Telecaster", into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.searchText = "leica"
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["Leica M6"])
    }

    /// The other field Design's placeholder promises. A serial is the one
    /// thing you'd search for that isn't in the name.
    @Test func matchesOnSerialNumber() throws {
        let context = try makeInMemoryContext()
        insertItem("Leica M6", serial: "2842156", into: context)
        insertItem("Telecaster", serial: "US20114477", into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.searchText = "201144"
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["Telecaster"])
    }

    @Test func ignoresCase() throws {
        let context = try makeInMemoryContext()
        insertItem("Hasselblad 500C/M", into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        for query in ["HASSELBLAD", "hasselblad", "HaSsElBlAd"] {
            viewModel.searchText = query
            viewModel.load()
            #expect(viewModel.items.count == 1, "query \(query) found nothing")
        }
    }

    @Test(arguments: ["", " ", "   "])
    func aBlankQueryLeavesTheListWhole(query: String) throws {
        let context = try makeInMemoryContext()
        insertItem("Leica M6", into: context)
        insertItem("Telecaster", into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.searchText = query
        viewModel.load()

        #expect(viewModel.items.count == 2)
    }

    /// The load-bearing one. spec.md says search and the category filter
    /// combine rather than replace, so this fails in both directions: the
    /// off-category match catches an accidental `||`, and the in-category
    /// non-match catches the search filter being dropped altogether.
    @Test func combinesWithTheCategoryFilterRatherThanReplacingIt() throws {
        let context = try makeInMemoryContext()
        insertItem("Leica M6", category: "Photography/Cameras", into: context)
        insertItem("Leicaphone", category: "Audio/Headphones", into: context)
        insertItem("Nikon FM2", category: "Photography/Cameras", into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.categoryFilter = "Photography"
        viewModel.searchText = "Leica"
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["Leica M6"])
    }

    @Test func searchAndSortApplyTogether() throws {
        let context = try makeInMemoryContext()
        insertItem("Nikon 105mm", desire: 2, into: context)
        insertItem("Nikon FM2", desire: 5, into: context)
        insertItem("Telecaster", desire: 4, into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.searchText = "nikon"
        viewModel.sortOrder = .desireToKeep
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["Nikon FM2", "Nikon 105mm"])
    }

    /// Both controls narrow the same set, so the header figure has to follow
    /// the query too — a total counting rows that aren't on screen is worse
    /// than no total.
    @Test func theHeaderTotalFollowsTheQuery() throws {
        let context = try makeInMemoryContext()
        insertItem("Leica M6", valueCents: 345_000, into: context)
        insertItem("Telecaster", valueCents: 129_900, into: context)
        insertItem("Leica Q3", valueCents: nil, into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.searchText = "leica"
        viewModel.load()

        #expect(viewModel.totalCurrentValueCents == 345_000)
        #expect(viewModel.unvaluedCount == 1)
    }

    /// The chips sit directly under the field. Typing a query that excludes a
    /// whole category must not make its chip vanish mid-keystroke.
    @Test func keepsEveryCategoryChipWhileSearching() throws {
        let context = try makeInMemoryContext()
        insertItem("Leica M6", category: "Photography/Cameras", into: context)
        insertItem("Telecaster", category: "Music/Guitars", into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.searchText = "leica"
        viewModel.load()

        #expect(viewModel.items.count == 1)
        #expect(viewModel.categoryOptions == ["Music/Guitars", "Photography/Cameras"])
    }

    @Test func clearingTheQueryRestoresEverything() throws {
        let context = try makeInMemoryContext()
        insertItem("Leica M6", into: context)
        insertItem("Telecaster", into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.searchText = "leica"
        viewModel.load()
        #expect(viewModel.items.count == 1)

        viewModel.searchText = ""
        viewModel.load()
        #expect(viewModel.items.count == 2)
    }

    @Test func aQueryMatchingNothingYieldsAnEmptyList() throws {
        let context = try makeInMemoryContext()
        insertItem("Leica M6", into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.searchText = "hasselblad"
        viewModel.load()

        #expect(viewModel.items.isEmpty)
        #expect(viewModel.isEmpty)
    }

    /// Most items have no serial recorded. Searching must skip them rather
    /// than treating the absent field as a match for anything.
    @Test func itemsWithoutASerialAreSimplyNotMatchedByIt() throws {
        let context = try makeInMemoryContext()
        insertItem("No serial", serial: nil, into: context)
        insertItem("Has serial", serial: "ABC123", into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.searchText = "ABC123"
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["Has serial"])
    }
}

@Suite("ItemListViewModel — header figures")
struct ItemListViewModelSummaryTests {
    @Test func totalsOnlyTheItemsOnScreen() throws {
        let context = try makeInMemoryContext()
        insertItem("Leica", category: "Photography/Cameras", valueCents: 345_000, into: context)
        insertItem("Telecaster", category: "Music/Guitars", valueCents: 129_900, into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.categoryFilter = "Photography"
        viewModel.load()

        #expect(viewModel.totalCurrentValueCents == 345_000)
    }

    /// Un-valued items aren't worth zero, they're unknown — the same rule the
    /// dashboard uses, so the two screens can't contradict each other.
    @Test func excludesUnvaluedItemsFromTheTotalAndCountsThemInstead() throws {
        let context = try makeInMemoryContext()
        insertItem("Valued", valueCents: 50_000, into: context)
        insertItem("Unvalued", valueCents: nil, into: context)
        insertItem("Also unvalued", valueCents: nil, into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.load()

        #expect(viewModel.totalCurrentValueCents == 50_000)
        #expect(viewModel.unvaluedCount == 2)
    }

    @Test func totalsNothingWhenTheListIsEmpty() throws {
        let context = try makeInMemoryContext()
        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.load()

        #expect(viewModel.totalCurrentValueCents == 0)
        #expect(viewModel.unvaluedCount == 0)
    }

    /// The chips have to keep offering every category, including ones the
    /// current filter excludes — otherwise picking one filter removes the
    /// means of picking another.
    @Test func offersEveryCategoryEvenWhileFiltered() throws {
        let context = try makeInMemoryContext()
        insertItem("Leica", category: "Photography/Cameras", into: context)
        insertItem("Telecaster", category: "Music/Guitars", into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.categoryFilter = "Photography"
        viewModel.load()

        #expect(viewModel.items.count == 1)
        #expect(viewModel.categoryOptions == ["Music/Guitars", "Photography/Cameras"])
    }

    @Test func everySortOrderHasADistinctLabel() {
        let labels = ItemListViewModel.SortOrder.allCases.map(\.label)
        #expect(Set(labels).count == labels.count)
        #expect(labels.allSatisfy { !$0.isEmpty })
    }
}

@Suite("Item value delta")
struct ItemValueDeltaTests {
    @Test func isTheGainOverWhatWasPaid() {
        let item = Item(purchasePriceCents: 290_000, currentValueCents: 345_000)
        #expect(item.valueDeltaCents == 55_000)
    }

    @Test func isNegativeWhenWorthLessThanPaid() {
        let item = Item(purchasePriceCents: 69_000, currentValueCents: 54_000)
        #expect(item.valueDeltaCents == -15_000)
    }

    /// Unvalued is not break-even. A zero here would render as "±$0 vs paid",
    /// which claims something the user never said.
    @Test func isUnknownWhileTheItemIsUnvalued() {
        let item = Item(purchasePriceCents: 69_000, currentValueCents: nil)
        #expect(item.valueDeltaCents == nil)
    }

    @Test func splitsTheCategoryPathIntoSegments() {
        #expect(Item(categoryPath: "Music/Guitars/Electric").categorySegments == ["Music", "Guitars", "Electric"])
        #expect(Item(categoryPath: "Accessories").categorySegments == ["Accessories"])
        #expect(Item(categoryPath: "").categorySegments.isEmpty)
    }
}

@Suite("ItemListViewModel — sorting")
struct ItemListViewModelSortTests {
    @Test func defaultsToNewestPurchaseFirst() throws {
        let context = try makeInMemoryContext()
        insertItem("Older", purchasedAt: 1_000, into: context)
        insertItem("Newer", purchasedAt: 2_000, into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.load()

        #expect(viewModel.sortOrder == .purchaseDate)
        #expect(viewModel.items.map(\.name) == ["Newer", "Older"])
    }

    @Test func sortsByDesireToKeepWithKeepersFirst() throws {
        let context = try makeInMemoryContext()
        insertItem("Ready to sell", desire: 1, into: context)
        insertItem("Treasured", desire: 5, into: context)
        insertItem("Neutral", desire: 3, into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.sortOrder = .desireToKeep
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["Treasured", "Neutral", "Ready to sell"])
    }

    @Test func sortsByCurrentValueWithMostValuableFirst() throws {
        let context = try makeInMemoryContext()
        insertItem("Cheap", valueCents: 5_000, into: context)
        insertItem("Dear", valueCents: 500_000, into: context)
        insertItem("Middling", valueCents: 50_000, into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.sortOrder = .currentValue
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["Dear", "Middling", "Cheap"])
    }

    /// The ascending half of the Value pair (T033a) — and un-valued items
    /// stay last here too, rather than leading as the "cheapest": unknown
    /// isn't a low value any more than it was a zero.
    @Test func valueAscendingLeadsWithTheCheapestAndStillSinksUnvalued() throws {
        let context = try makeInMemoryContext()
        insertItem("Dear", valueCents: 500_000, into: context)
        insertItem("Unvalued", valueCents: nil, into: context)
        insertItem("Cheap", valueCents: 5_000, into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.sortOrder = .currentValueAscending
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["Cheap", "Dear", "Unvalued"])
    }

    /// Un-valued isn't worth zero, it's unknown — so those items go last
    /// rather than sinking below the cheapest valued one.
    @Test func sortsUnvaluedItemsLast() throws {
        let context = try makeInMemoryContext()
        insertItem("Unvalued", valueCents: nil, into: context)
        insertItem("Cheap", valueCents: 1, into: context)
        insertItem("Dear", valueCents: 500_000, into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.sortOrder = .currentValue
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["Dear", "Cheap", "Unvalued"])
    }

    /// Beneath a tied attribute *and* a shared manual position — the real
    /// state of a pre-`010` store, where every legacy item sits at 0 — the
    /// order is the order things were added. This floor is what replaced the
    /// launch-time backfill (close-out decision 1b): the same `createdAt`
    /// order the backfill used to write, read at sort time instead, with no
    /// migration write to race CloudKit sync on a second device. Names
    /// oppose creation order so a name-based floor fails here.
    @Test func unvaluedItemsAtASharedPositionFollowCreationOrder() throws {
        let context = try makeInMemoryContext()
        insertItem("Zither", valueCents: nil, order: 0, createdAt: 100, into: context)
        insertItem("Accordion", valueCents: nil, order: 0, createdAt: 200, into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.sortOrder = .currentValue
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["Zither", "Accordion"])
    }

    /// The legacy store under "Custom" itself: all positions tied at 0, so
    /// the whole list rides the `createdAt` floor until the first drag
    /// renumbers it. Names oppose creation order here too.
    @Test func customSortOnAnUnbackfilledStoreFollowsCreationOrder() throws {
        let context = try makeInMemoryContext()
        insertItem("Charlie", order: 0, createdAt: 100, into: context)
        insertItem("Bravo", order: 0, createdAt: 200, into: context)
        insertItem("alpha", order: 0, createdAt: 300, into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.sortOrder = .custom
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["Charlie", "Bravo", "alpha"])
    }

    /// Equal sort keys resolve by the user's own manual order — spec.md's
    /// confirmed tie-break, shared with the wishlist (2026-08-30 close-out;
    /// this replaced a name fallback and the test that pinned it). Names run
    /// *against* the manual order on purpose, so a name-based fallback fails
    /// here rather than passing by coincidence.
    @Test func desireTiesResolveByManualOrder() throws {
        let context = try makeInMemoryContext()
        insertItem("Charlie", desire: 3, order: 0, into: context)
        insertItem("alpha", desire: 3, order: 2, into: context)
        insertItem("Bravo", desire: 3, order: 1, into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.sortOrder = .desireToKeep
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["Charlie", "Bravo", "alpha"])
    }

    /// The same rule where the tied attribute is *absence* — two un-valued
    /// items are a value tie, and their relative order is the user's
    /// arrangement, not the alphabet. Names oppose the manual order here too.
    @Test func valueTiesAmongUnvaluedItemsResolveByManualOrder() throws {
        let context = try makeInMemoryContext()
        insertItem("Accordion", valueCents: nil, order: 1, into: context)
        insertItem("Zither", valueCents: nil, order: 0, into: context)
        insertItem("Valued", valueCents: 100_00, order: 2, into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.sortOrder = .currentValue
        viewModel.load()

        // The valued item leads regardless of its manual position; the
        // un-valued pair follows in manual order.
        #expect(viewModel.items.map(\.name) == ["Valued", "Zither", "Accordion"])
    }

    @Test func repeatedLoadsProduceTheSameOrder() throws {
        let context = try makeInMemoryContext()
        for index in 0..<8 {
            insertItem("Item \(index)", desire: 3, purchasedAt: 1_000, into: context)
        }
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.load()
        let first = viewModel.items.map(\.name)
        viewModel.load()
        let second = viewModel.items.map(\.name)

        #expect(first == second)
    }

    @Test func changingSortOrderReordersOnTheNextLoad() throws {
        let context = try makeInMemoryContext()
        insertItem("Old favourite", desire: 5, purchasedAt: 1_000, into: context)
        insertItem("New castoff", desire: 1, purchasedAt: 9_000, into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.load()
        #expect(viewModel.items.map(\.name) == ["New castoff", "Old favourite"])

        viewModel.sortOrder = .desireToKeep
        viewModel.load()
        #expect(viewModel.items.map(\.name) == ["Old favourite", "New castoff"])
    }

    @Test func filteringAndSortingApplyTogether() throws {
        let context = try makeInMemoryContext()
        insertItem("Leica M6", category: "Photography/Cameras", desire: 5, into: context)
        insertItem("Nikon FM2", category: "Photography/Cameras", desire: 1, into: context)
        insertItem("Telecaster", category: "Music/Guitars", desire: 4, into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.categoryFilter = "Photography"
        viewModel.sortOrder = .desireToKeep
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["Leica M6", "Nikon FM2"])
    }
}

/// The Market sort and the row's trend (002/T012, spec criteria 13–14,
/// Decision 21) — the mirror of `WishlistMarketSortTests`, which holds the
/// same rules for the other list.
///
/// Every figure here is written through `MarketLocalStore.record`, the app's
/// own writer, rather than by assembling rows by hand: the stale and
/// withheld cases only mean anything if they are the rows a real refresh
/// would have left.
@Suite("ItemListViewModel — the Market sort")
struct ItemListViewModelMarketSortTests {
    /// A fixed clock, so "thirty days old" is a fact about the fixture
    /// rather than about the day the suite runs.
    private let clock = Date(timeIntervalSince1970: 1_800_000_000)

    private func product(_ id: Int) -> MarketProduct {
        MarketProduct(
            id: id,
            slug: "fender-american-professional-ii-telecaster",
            title: "Fender American Professional II Telecaster",
            usedLowCents: 100_000,
            usedTotal: 108,
            listingsURL: URL(string: "https://api.reverb.com/api/listings/all?cp_ids%5B%5D=320855")!
        )
    }

    /// One recorded refresh for an owned item: a figure, or — with no
    /// median — the withheld reading a thin catalog produces.
    private func record(
        _ medianCents: Int?,
        for id: UUID,
        fetchedAt: Date,
        productID: Int = 126_161,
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
            for: MarketSubjectKey(subjectID: id, kind: .owned),
            in: context
        )
    }

    private func viewModel(over context: ModelContext) -> ItemListViewModel {
        ItemListViewModel(modelContext: context, now: { self.clock })
    }

    private func id(of name: String, in context: ModelContext) throws -> UUID {
        let items = try context.fetch(FetchDescriptor<Item>())
        return try #require(items.first(where: { $0.name == name })?.id, "\(name) wasn't inserted")
    }

    /// The four kinds of row, one sort: a current median leads, and
    /// everything without one — withheld, stale past thirty days
    /// (Decision 21), or never matched at all — falls to the bottom in the
    /// person's own order rather than sorting as if it were worth nothing.
    /// The stale figure is the *largest* number in the fixture, so a sort
    /// that ignored freshness would lead with it.
    @Test func theMarketSortLeadsWithTheDearestCurrentMedianAndSinksTheRest() throws {
        let context = try makeInMemoryContext()
        insertItem("Cheap", order: 5, into: context)
        insertItem("Dear", order: 6, into: context)
        insertItem("Stale", order: 0, into: context)
        insertItem("Withheld", order: 1, into: context)
        insertItem("Unmatched", order: 2, into: context)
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

    /// The ascending half: the cheapest current median leads, and the three
    /// figure-less rows stay last — they are unknown, not cheap, so
    /// ascending must not promote them above the cheapest matched item.
    @Test func theAscendingMarketSortLeadsWithTheCheapestAndStillSinksTheRest() throws {
        let context = try makeInMemoryContext()
        insertItem("Cheap", order: 5, into: context)
        insertItem("Dear", order: 6, into: context)
        insertItem("Stale", order: 0, into: context)
        insertItem("Withheld", order: 1, into: context)
        insertItem("Unmatched", order: 2, into: context)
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

    /// Equal medians resolve by the user's own order — the tie-break every
    /// non-Custom sort takes. Insertion order, name order and manual order
    /// are three different orders here, so neither a stable sort over the
    /// fetch nor a name fallback passes this by coincidence.
    @Test func marketFigureTiesResolveByManualOrder() throws {
        let context = try makeInMemoryContext()
        insertItem("alpha", order: 2, into: context)
        insertItem("Charlie", order: 0, into: context)
        insertItem("Bravo", order: 1, into: context)
        for name in ["alpha", "Charlie", "Bravo"] {
            try record(140_000, for: try id(of: name, in: context), fetchedAt: clock, in: context)
        }
        try context.save()

        let viewModel = viewModel(over: context)
        viewModel.sortOrder = .marketFigure
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["Charlie", "Bravo", "alpha"])
    }

    /// The row's arrow, not the sort: an item with no figure row of its own
    /// has no trend to draw, whatever its neighbours have.
    @Test func unmatchedItemsShowNoTrend() throws {
        let context = try makeInMemoryContext()
        insertItem("Unmatched", into: context)
        insertItem("Matched", into: context)
        try record(140_000, for: try id(of: "Matched", in: context), fetchedAt: clock, in: context)
        try context.save()

        let viewModel = viewModel(over: context)
        viewModel.load()

        #expect(viewModel.trend(for: try id(of: "Unmatched", in: context)) == nil)
        #expect(viewModel.marketSummaries[try id(of: "Unmatched", in: context)] == nil)
    }

    /// 003 Decision 12, the list's half: the figure is older than thirty days,
    /// so the row draws no arrow — the same silence the Sell Plan and the
    /// Market section already keep. The stored classification is still `.up`,
    /// which is exactly what makes this falsifiable: read the stored trend
    /// here instead of the current one and the row asserts a rise beside a
    /// figure the same load withheld.
    @Test func aFigureOlderThanThirtyDaysDrawsNoTrend() throws {
        let context = try makeInMemoryContext()
        insertItem("Stale", into: context)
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
        insertItem("Withheld", into: context)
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

    /// The positive half, through the property the row actually reads: two
    /// refreshes a fortnight apart, the second ten per cent higher, and the
    /// row's arrow points up (spec criterion 13). The trend is the figure
    /// row's own stored one, recomputed by `record` over the whole history.
    @Test func aMatchedItemWithARisingHistoryReadsUp() throws {
        let context = try makeInMemoryContext()
        insertItem("Telecaster", into: context)
        let id = try id(of: "Telecaster", in: context)
        try record(100_000, for: id, fetchedAt: clock.addingTimeInterval(-14 * 24 * 60 * 60), in: context)
        try record(110_000, for: id, fetchedAt: clock, in: context)
        try context.save()

        let viewModel = viewModel(over: context)
        viewModel.load()

        #expect(viewModel.trend(for: id) == .up)
    }

    /// Q11's labels, on both lists: read from `MarketCopy`, never retyped —
    /// the source scan is the half that catches a second copy of the string
    /// being typed in beside the first.
    @Test func theMarketSortLabelsComeFromMarketCopyOnBothLists() throws {
        #expect(ItemListViewModel.SortOrder.marketFigure.label == MarketCopy.sortDescending)
        #expect(ItemListViewModel.SortOrder.marketFigureAscending.label == MarketCopy.sortAscending)
        #expect(WishlistViewModel.SortOrder.marketFigure.label == MarketCopy.sortDescending)
        #expect(WishlistViewModel.SortOrder.marketFigureAscending.label == MarketCopy.sortAscending)

        for file in ["Trove/ViewModels/ItemListViewModel.swift", "Trove/ViewModels/WishlistViewModel.swift"] {
            let code = try SourceScan.production(file)
            #expect(code.contains("MarketCopy.sortDescending"), "\(file): the descending label isn't read from MarketCopy")
            #expect(code.contains("MarketCopy.sortAscending"), "\(file): the ascending label isn't read from MarketCopy")
            let retyped = SourceScan.stringLiterals(in: code).filter { $0.contains("Market") }
            #expect(retyped.isEmpty, "\(file): the sort label is typed inline: \(retyped)")
        }
    }

    /// Q11's positions: the Market pair sits straight after the Value pair,
    /// descending before ascending — the order the menu shows, which is
    /// `allCases`.
    @Test func theMarketPairFollowsTheValuePairInTheMenu() {
        #expect(ItemListViewModel.SortOrder.allCases == [
            .custom, .purchaseDate, .currentValue, .currentValueAscending, .marketFigure, .marketFigureAscending, .desireToKeep,
        ])
    }
}

/// The un-valued filter, which arrives from the dashboard rather than from a
/// control on the list itself.
@Suite("ItemListViewModel — the un-valued filter")
struct ItemListUnvaluedFilterTests {
    private func insert(_ name: String, value: Int?, category: String = "Music/Amps", into context: ModelContext) {
        context.insert(Item(name: name, categoryPath: category, currentValueCents: value))
    }

    @Test func offIsTheDefaultAndShowsEverything() throws {
        let context = try makeInMemoryContext()
        insert("Valued", value: 20_000, into: context)
        insert("Not valued", value: nil, into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.load()

        #expect(viewModel.showsOnlyUnvalued == false)
        #expect(viewModel.items.count == 2)
    }

    @Test func onNarrowsToItemsWithNoValue() throws {
        let context = try makeInMemoryContext()
        insert("Valued", value: 20_000, into: context)
        insert("Not valued", value: nil, into: context)
        insert("Also not valued", value: nil, into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.showsOnlyUnvalued = true
        viewModel.load()

        #expect(viewModel.items.map(\.name).sorted() == ["Also not valued", "Not valued"])
    }

    /// A deliberate zero is a value. Only "never entered" is un-valued — the
    /// same distinction the dashboard total draws.
    @Test func aZeroValueIsValued() throws {
        let context = try makeInMemoryContext()
        insert("Free but valued", value: 0, into: context)
        insert("Not valued", value: nil, into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.showsOnlyUnvalued = true
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["Not valued"])
    }

    /// Every narrowing applies to the same set — the rule search and the
    /// category filter already follow.
    @Test func combinesWithTheCategoryFilterRatherThanReplacingIt() throws {
        let context = try makeInMemoryContext()
        insert("Un-valued amp", value: nil, category: "Music/Amps", into: context)
        insert("Un-valued lens", value: nil, category: "Photography/Lenses", into: context)
        insert("Valued amp", value: 20_000, category: "Music/Amps", into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.showsOnlyUnvalued = true
        viewModel.categoryFilter = "Music/Amps"
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["Un-valued amp"])
    }

    @Test func combinesWithSearchToo() throws {
        let context = try makeInMemoryContext()
        insert("Un-valued amp", value: nil, into: context)
        insert("Un-valued lens", value: nil, into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.showsOnlyUnvalued = true
        viewModel.searchText = "lens"
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["Un-valued lens"])
    }

    /// The header total is a floor over what's on screen. Filtered to
    /// un-valued items there is nothing to total, and every row is counted as
    /// missing — the figure has to stay honest rather than read as $0 of value.
    @Test func theHeaderTotalStaysHonestWhileFiltered() throws {
        let context = try makeInMemoryContext()
        insert("Valued", value: 20_000, into: context)
        insert("Not valued", value: nil, into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.showsOnlyUnvalued = true
        viewModel.load()

        #expect(viewModel.totalCurrentValueCents == 0)
        #expect(viewModel.unvaluedCount == 1)
        #expect(viewModel.items.count == 1)
    }

    /// The chips are built from the unfiltered fetch, so turning this on can't
    /// dissolve the row the user needs to get back out of it.
    @Test func theCategoryChipsSurviveTheFilter() throws {
        let context = try makeInMemoryContext()
        insert("Valued amp", value: 20_000, category: "Music/Amps", into: context)
        insert("Un-valued lens", value: nil, category: "Photography/Lenses", into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.showsOnlyUnvalued = true
        viewModel.load()

        #expect(viewModel.categoryOptions == ["Music/Amps", "Photography/Lenses"])
    }
}

@Suite("ItemListViewModel — export")
struct ItemListViewModelExportTests {
    /// Criteria 3: exactly the visible items, in the visible order. The
    /// fixture makes a refetch detectably wrong twice over — the Telecaster
    /// is filtered out, and storage order can't produce ascending-value
    /// order within the filter.
    @Test func exportedRowsAreTheVisibleItemsInVisibleOrder() async throws {
        let context = try makeInMemoryContext()
        insertItem("Telecaster", valueCents: 120_000, into: context)
        insertItem("Leica M6", category: "Photography/Cameras", valueCents: 345_000, into: context)
        insertItem("Summicron 35", category: "Photography/Lenses", valueCents: 240_000, into: context)
        try context.save()

        let spy = ExportServiceSpy()
        let viewModel = ItemListViewModel(modelContext: context, exportService: spy)
        viewModel.categoryFilter = "Photography"
        viewModel.sortOrder = .currentValueAscending
        viewModel.load()

        await viewModel.exportCSV(scope: .both)

        let table = try #require(spy.tables.first)
        #expect(table.headers == ExportSchema.itemHeaderRow)
        #expect(table.rows.map { $0[0] } == ["Summicron 35", "Leica M6"])
    }

    @Test func exportStagesTheFileForTheShareSheet() async throws {
        let context = try makeInMemoryContext()
        insertItem("Telecaster", into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context, exportService: ExportServiceSpy())
        viewModel.load()

        await viewModel.exportCSV(scope: .both)

        let staged = try #require(viewModel.stagedExport)
        #expect(staged.filenames == [ExportFilename.items(fileExtension: "csv")])
        #expect(viewModel.isExporting == false)
        #expect(viewModel.exportFailureMessage == nil)
    }

    /// Criterion 2's actual subject: the *view*, not the store — a filter
    /// matching nothing disables export even though the collection has items.
    @Test func canExportTracksTheVisibleListNotTheStore() throws {
        let context = try makeInMemoryContext()
        let viewModel = ItemListViewModel(modelContext: context, exportService: ExportServiceSpy())
        viewModel.load()
        #expect(!viewModel.canExportCSV)
        #expect(!viewModel.canExportPDF)

        insertItem("Telecaster", into: context)
        try context.save()
        viewModel.load()
        #expect(viewModel.canExportCSV)
        #expect(viewModel.canExportPDF)

        viewModel.categoryFilter = "Photography"
        viewModel.load()
        #expect(!viewModel.canExportCSV)
        #expect(!viewModel.canExportPDF)
    }

    /// The intents' own guard, backing up the disabled menu: an empty view
    /// never reaches the service, so an empty file can't exist.
    @Test func nothingIsExportedWhenTheViewIsEmpty() async throws {
        let context = try makeInMemoryContext()
        let spy = ExportServiceSpy()
        let viewModel = ItemListViewModel(modelContext: context, exportService: spy)
        viewModel.load()

        await viewModel.exportCSV(scope: .both)
        await viewModel.exportPDF(scope: .owned)

        #expect(spy.tables.isEmpty)
        #expect(spy.documents.isEmpty)
        #expect(viewModel.stagedExport == nil)
    }

    /// Criterion 2a: a throw becomes the shared failure copy, nothing is
    /// staged, and the progress state doesn't stick.
    @Test func aThrowingServiceSurfacesTheSharedFailureCopy() async throws {
        let context = try makeInMemoryContext()
        insertItem("Telecaster", into: context)
        try context.save()

        let viewModel = ItemListViewModel(
            modelContext: context,
            exportService: ExportServiceSpy(failsEveryCall: true)
        )
        viewModel.load()

        await viewModel.exportCSV(scope: .both)

        #expect(viewModel.exportFailureMessage == ExportCopy.failureMessage)
        #expect(viewModel.stagedExport == nil)
        #expect(viewModel.isExporting == false)
    }

    /// Criterion 8 by construction: the cover the service receives carries
    /// this view model's own arithmetic — checked against both the live
    /// properties and concrete figures, so a broken property can't vouch
    /// for itself.
    @Test func pdfCoverFiguresAreTheViewModelsOwnArithmetic() async throws {
        let context = try makeInMemoryContext()
        insertItem("Telecaster", priceCents: 50_000, valueCents: 120_000, into: context)
        insertItem("Leica M6", priceCents: 60_000, valueCents: 345_000, into: context)
        insertItem("Blues Junior", priceCents: 70_000, into: context)
        try context.save()

        let spy = ExportServiceSpy()
        let viewModel = ItemListViewModel(modelContext: context, exportService: spy)
        viewModel.load()

        await viewModel.exportPDF(scope: .owned)

        let document = try #require(spy.documents.first)
        #expect(document.entries.count == 3)
        #expect(document.cover.title == "Owned Items")
        #expect(document.cover.coverageLabel == "All items")
        #expect(document.cover.itemCount == viewModel.items.count)

        guard case .items(let value, let paid, let unvalued) = document.cover.totals else {
            Issue.record("items export produced non-items cover totals")
            return
        }
        #expect(value == viewModel.totalCurrentValueCents)
        #expect(paid == viewModel.totalPaidCents)
        #expect(unvalued == viewModel.unvaluedCount)
        #expect(value == 465_000)
        #expect(paid == 180_000)
        #expect(unvalued == 1)
        // Entry order mirrors the visible order, same as the CSV rows
        // (T019 record-only: previously only entry *count* was asserted).
        #expect(document.entries.map(\.name) == viewModel.items.map(\.name))
    }

    /// T019/S1: the progress state observed *mid-flight* — previously no
    /// test could fail if `isExporting = true` were deleted — and the
    /// reentrancy guard, which protects the staged file from a concurrent
    /// export's purge-before-write.
    @Test func isExportingIsObservableMidFlightAndBlocksReentry() async throws {
        let context = try makeInMemoryContext()
        insertItem("Telecaster", into: context)
        try context.save()

        let spy = GatedExportServiceSpy()
        let viewModel = ItemListViewModel(modelContext: context, exportService: spy)
        viewModel.load()

        let inFlight = Task { await viewModel.exportCSV(scope: .both) }
        for _ in 0..<10_000 where spy.csvCalls == 0 { await Task.yield() }
        try #require(spy.csvCalls == 1, "gated export never started")

        #expect(viewModel.isExporting, "progress state must be visible while generating")

        // Reentrant attempts — same format and the other — bounce off the
        // guard without reaching the service.
        await viewModel.exportCSV(scope: .both)
        await viewModel.exportPDF(scope: .owned)
        #expect(spy.csvCalls == 1)
        #expect(spy.fileSetCalls == 0, "a reentrant PDF reached the service")

        spy.release()
        await inFlight.value
        #expect(viewModel.isExporting == false)
        #expect(viewModel.stagedExport != nil)
    }

    @Test func coverageLabelNamesEveryActiveNarrowing() throws {
        let context = try makeInMemoryContext()
        insertItem("Leica M6", category: "Photography/Cameras", into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context, exportService: ExportServiceSpy())
        viewModel.load()
        #expect(viewModel.exportCoverageLabel == "All items")

        viewModel.categoryFilter = "Photography/Cameras"
        viewModel.showsOnlyUnvalued = true
        viewModel.searchText = "M6"
        viewModel.load()

        let categoryLabel = viewModel.categoryLabels["Photography/Cameras"] ?? "Photography/Cameras"
        #expect(viewModel.exportCoverageLabel
            == "Category: \(categoryLabel) · Not yet valued · Search: \u{201C}M6\u{201D}")
    }
}

/// T010's guards: the import surface — mid-flight state and reentry, busy
/// serialization across export and import, failure mapping onto the shared
/// copy, cancel leaving the store untouched, and the accessors the review
/// screen and the failure alert read.
struct ItemListViewModelImportTests {
    private let dummyURL = URL(filePath: "/dev/null/import.csv")

    @Test func isImportingFileIsObservableMidFlightAndBlocksReentry() async throws {
        let context = try makeInMemoryContext()
        let spy = GatedImportServiceSpy()
        let viewModel = ItemListViewModel(modelContext: context, importService: spy)

        let inFlight = Task { await viewModel.importCSV(from: dummyURL) }
        for _ in 0..<10_000 where spy.itemCalls == 0 { await Task.yield() }
        try #require(spy.itemCalls == 1, "gated import never started")

        #expect(viewModel.isImportingFile, "progress state must be visible while parsing")
        #expect(viewModel.isBusy)

        // The reentrant attempt bounces off the guard without reaching the
        // service — the spy gates only the first call, so a wrongly-leaked
        // call would fail this count fast rather than deadlock (T019/S1).
        await viewModel.importCSV(from: dummyURL)
        #expect(spy.itemCalls == 1)

        spy.release()
        await inFlight.value
        #expect(viewModel.isImportingFile == false)
        guard case .confirmation = viewModel.importPresentation else {
            Issue.record("expected a staged confirmation")
            return
        }
    }

    @Test func aBusyImportRefusesExportAndViceVersa() async throws {
        let context = try makeInMemoryContext()
        context.insert(Item(name: "Telecaster"))
        try context.save()

        // Import in flight → export refused.
        let importSpy = GatedImportServiceSpy()
        let exportSpy = ExportServiceSpy()
        let viewModel = ItemListViewModel(
            modelContext: context, exportService: exportSpy, importService: importSpy
        )
        viewModel.load()

        let importing = Task { await viewModel.importCSV(from: dummyURL) }
        for _ in 0..<10_000 where importSpy.itemCalls == 0 { await Task.yield() }
        await viewModel.exportCSV(scope: .both)
        #expect(exportSpy.tables.isEmpty, "export must refuse while an import is in flight")
        importSpy.release()
        await importing.value

        // Export in flight → import refused.
        let gatedExport = GatedExportServiceSpy()
        let secondImportSpy = ImportServiceSpy()
        let second = ItemListViewModel(
            modelContext: context, exportService: gatedExport, importService: secondImportSpy
        )
        second.load()
        let exporting = Task { await second.exportCSV(scope: .both) }
        for _ in 0..<10_000 where gatedExport.csvCalls == 0 { await Task.yield() }
        await second.importCSV(from: dummyURL)
        #expect(secondImportSpy.itemURLs.isEmpty, "import must refuse while an export is in flight")
        gatedExport.release()
        await exporting.value
    }

    @Test func aFailureMapsToTheSharedCopy() async throws {
        let context = try makeInMemoryContext()
        let spy = ImportServiceSpy(items: .failure(.undecodable))
        let viewModel = ItemListViewModel(modelContext: context, importService: spy)

        await viewModel.importCSV(from: dummyURL)

        guard case .failure(let title, let message) = viewModel.importPresentation else {
            Issue.record("expected a failure presentation")
            return
        }
        #expect(title == ImportCopy.failureTitle)
        #expect(message == ImportCopy.failureMessage(for: .undecodable, target: .items))
        #expect(viewModel.importFailureMessage == message)
        #expect(viewModel.importReview == nil)
    }

    @Test func cancelClearsThePresentationWithoutStoreWrites() async throws {
        let context = try makeInMemoryContext()
        let spy = ImportServiceSpy(items: .success(stagedItemsSheet(names: ["Strat"])))
        let viewModel = ItemListViewModel(modelContext: context, importService: spy)

        await viewModel.importCSV(from: dummyURL)
        #expect(viewModel.importPresentation != nil)

        viewModel.cancelImport()
        #expect(viewModel.importPresentation == nil)
        #expect(try context.fetch(FetchDescriptor<Item>()).isEmpty)
    }

    /// Rewritten for 021 (plan §14, T019): the screen reads the staged review
    /// through `ImportCopy`, a part per section — the title asks about the
    /// file — and a review never fills the failure alert. Mutation:
    /// `importFailureMessage` answering for a review too → red.
    @Test func theReviewComposesThroughImportCopy() async throws {
        let context = try makeInMemoryContext()
        let staged = try ImportSchema.itemsSheet(from: [
            CSVRow(number: 1, cells: ["Name", "Purchase Price", "Purchase Date", "Desire to Keep", "Condition"]),
            CSVRow(number: 2, cells: ["Strat", "abc", "2024-01-01", "4", "mint"]),
            CSVRow(number: 7, cells: ["", "100.00", "2024-01-01", "3", "good"]),
        ], timeZone: TimeZone(identifier: "UTC")!, locale: Locale(identifier: "en_US"))
        let viewModel = ItemListViewModel(
            modelContext: context, importService: ImportServiceSpy(items: .success(staged))
        )
        await viewModel.importCSV(from: dummyURL)

        let review = try #require(viewModel.importReview)
        #expect(review.title == "Import this file?")
        #expect(review.counts == ["1 item will be added.", "1 row will be skipped."])
        #expect(review.skipped == ["Row 7 \u{2014} no name"])
        #expect(review.notes == ["2 missing or unreadable cells on new rows will use defaults."])
        #expect(review.offersImport)
        #expect(viewModel.importFailureMessage == nil)

        // A summary that writes nothing is informational only (criterion 36).
        var nothing = ImportSummary()
        nothing.skipped = [SkippedRow(rowNumber: 7, reason: "no name")]
        viewModel.importPresentation = .confirmation(
            sheet: .empty, review: ImportReview(summary: nothing, updates: [], addedNames: []), notice: nil
        )
        let informational = try #require(viewModel.importReview)
        #expect(informational.title == "Nothing to import")
        #expect(informational.offersImport == false)
    }

    /// G28 (criterion 48): the review stays up, busy, from the tap on Import
    /// until the save, and is gone after it. Mutation: `importPresentation`
    /// cleared at the top of `confirmImport()` → red.
    @Test func theReviewStaysUpWhileItsImportRunsAndClosesOnceItIsSaved() async throws {
        let container = try makeInMemoryContainer()
        let viewModel = ItemListViewModel(
            modelContext: ModelContext(container),
            importService: ImportServiceSpy(items: .success(stagedItemsSheet(names: ["One"])))
        )
        await viewModel.importCSV(from: dummyURL)

        let importing = try #require(viewModel.confirmImport())
        #expect(viewModel.importReview?.added == ["One"])
        #expect(viewModel.isImportingFile)

        await importing.value
        #expect(viewModel.importReview == nil)
        #expect(viewModel.isImportingFile == false)
        #expect(try ModelContext(container).fetch(FetchDescriptor<Item>()).map(\.name) == ["One"])
    }

    /// G28: a Cancel that lands between the tap on Import and the write
    /// neither closes the review nor stops the import. Mutation:
    /// `cancelImport()`'s guard dropped → red.
    @Test func aCancelWhileTheImportRunsIsIgnoredAndTheImportFinishes() async throws {
        let container = try makeInMemoryContainer()
        let viewModel = ItemListViewModel(
            modelContext: ModelContext(container),
            importService: ImportServiceSpy(items: .success(stagedItemsSheet(names: ["One"])))
        )
        await viewModel.importCSV(from: dummyURL)

        let importing = try #require(viewModel.confirmImport())
        viewModel.cancelImport()
        #expect(viewModel.importReview != nil)

        await importing.value
        #expect(viewModel.importReview == nil)
        #expect(try ModelContext(container).fetch(FetchDescriptor<Item>()).map(\.name) == ["One"])
    }

    /// G16 (criterion 36): the confirmation is staged before any write, and
    /// Cancel leaves the store as it was — both read on a SECOND context, so
    /// an unsaved insert can't pass for "nothing written".
    @Test func theConfirmationIsStagedBeforeAnyWriteAndCancelWritesNothing() async throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        context.insert(Item(name: "Existing"))
        try context.save()
        let viewModel = ItemListViewModel(
            modelContext: context,
            importService: ImportServiceSpy(items: .success(stagedItemsSheet(names: ["Strat", "Tele"])))
        )

        await viewModel.importCSV(from: dummyURL)
        guard case .confirmation(_, let review, nil) = viewModel.importPresentation else {
            Issue.record("expected a staged confirmation")
            return
        }
        #expect(review.summary.added == 2)
        #expect(try ModelContext(container).fetch(FetchDescriptor<Item>()).map(\.name) == ["Existing"])

        viewModel.cancelImport()
        #expect(viewModel.confirmImport() == nil)
        #expect(try ModelContext(container).fetch(FetchDescriptor<Item>()).map(\.name) == ["Existing"])
    }

    /// G16 (criterion 36): a sheet whose only row is nameless — kept by the
    /// sheet for its code, refused by the store as a new row — writes
    /// nothing, so the review offers no Import and `confirmImport()` returns
    /// nil. Mutation: `offersImport` always true → red.
    @Test func aSummaryThatWritesNothingOffersNoImportAndConfirmReturnsNil() async throws {
        let container = try makeInMemoryContainer()
        let sheet = try ImportSchema.itemsSheet(from: [
            CSVRow(number: 1, cells: ["Name", "Purchase Price", "Purchase Date", "Trove ID"]),
            CSVRow(number: 2, cells: ["", "100.00", "2024-01-01", UUID().uuidString]),
        ])
        try #require(sheet.rows.count == 1)
        let viewModel = ItemListViewModel(
            modelContext: ModelContext(container), importService: ImportServiceSpy(items: .success(sheet))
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
        #expect(try ModelContext(container).fetch(FetchDescriptor<Item>()).isEmpty)
    }

    /// G21 through the view model (criterion 41): a file with only the
    /// required columns says so in one line per missing default column, and
    /// those defaults are not counted.
    @Test func aRequiredColumnsOnlyFileShowsTheTwoMissingColumnLinesAndNoDefaultsLine() async throws {
        let sheet = try ImportSchema.itemsSheet(from: [
            CSVRow(number: 1, cells: ["Name", "Purchase Price", "Purchase Date"]),
            CSVRow(number: 2, cells: ["Strat", "100.00", "2024-01-01"]),
        ])
        let viewModel = ItemListViewModel(
            modelContext: try makeInMemoryContext(), importService: ImportServiceSpy(items: .success(sheet))
        )

        await viewModel.importCSV(from: dummyURL)
        let review = try #require(viewModel.importReview)
        #expect(review.counts == ["1 item will be added."])
        #expect(review.skipped.isEmpty)
        #expect(review.notes == [
            "No Desire to Keep column \u{2014} new items will be 3 of 5.",
            "No Condition column \u{2014} new items will be Excellent.",
        ])
        #expect(!review.notes.contains { $0.contains("use defaults") })
    }
}

/// A sheet of plain rows for staging tests — no store, no file.
func stagedItemsSheet(names: [String]) -> ItemsImportSheet {
    stagedItemsSheet(names.map { stagedItemRecord(name: $0) })
}

/// Rows whose every cell reads, so the store's `asNew` gives each record
/// back as written; `skipped` stands for the sheet's own skips.
func stagedItemsSheet(_ records: [ItemExportRecord], skipped: [SkippedRow] = []) -> ItemsImportSheet {
    ImportSheet(
        rows: records.enumerated().map { stagedRow($0.element, rowNumber: $0.offset + 2) },
        skipped: skipped, unusedColumns: [], totalsRowNumbers: [], regionDateOrder: nil,
        missingDefaultColumns: []
    )
}

func stagedItemRecord(name: String, categoryPath: String = "Music/Guitars") -> ItemExportRecord {
    ItemExportRecord(
        name: name, categoryPath: categoryPath, purchasePriceCents: 100_000,
        currencyCode: "USD", purchaseDate: Date(timeIntervalSince1970: 1_700_000_000),
        purchaseLocation: nil, currentValueCents: nil, desireToKeep: 3,
        conditionRawValue: "good", conditionNotes: nil, serialNumber: nil,
        notes: nil, reverbProductID: nil, year: nil,
        soldDate: nil, salePriceCents: nil, saleLocation: nil, saleNote: nil,
        firstPhotoID: nil,
        firstPhotoAttribution: nil
    )
}

private func stagedRow(_ record: ItemExportRecord, rowNumber: Int) -> ItemImportRow {
    ItemImportRow(
        rowNumber: rowNumber, troveID: .empty,
        name: .value(record.name), category: cell(record.categoryPath.isEmpty ? nil : record.categoryPath),
        purchaseLocation: cell(record.purchaseLocation), conditionNotes: cell(record.conditionNotes),
        serialNumber: cell(record.serialNumber), notes: cell(record.notes),
        saleLocation: cell(record.saleLocation), saleNote: cell(record.saleNote),
        purchasePrice: .value(record.purchasePriceCents), currentValue: cell(record.currentValueCents),
        salePrice: cell(record.salePriceCents), currency: .value(record.currencyCode),
        purchaseDate: .value(record.purchaseDate), soldDate: cell(record.soldDate),
        desireToKeep: .value(record.desireToKeep), reverbProductID: cell(record.reverbProductID),
        year: cell(record.year), condition: cell(Condition(rawValue: record.conditionRawValue)),
        bought: cell(record.bought)
    )
}

private func cell<Value>(_ value: Value?) -> Cell<Value> {
    value.map { .value($0) } ?? .empty
}

/// Where a change made while a review is open is saved from (021 T019). The
/// second is the closest stand-in for how iCloud's changes reach the store: a
/// context of its own, saved under an object the list already holds.
nonisolated enum ChangeSource: CaseIterable {
    case theListsOwnContext
    case anotherContext
}

/// What `importReview` was each time `isImportingFile` was seen to change.
final class ReviewSeen {
    var reviews: [ImportReviewContent?] = []
}

/// T011's guards: the commit path — placement, canonicalization, rollback,
/// view-independence, and criterion 11's stated duplicate behavior.
struct ItemListViewModelCommitTests {
    private let dummyURL = URL(filePath: "/dev/null/import.csv")

    @Test func commitAppendsAtTheEndPreservingFileOrder() async throws {
        // A container, not just a context: the verification fetch below
        // runs on a SECOND context over the same store, because a
        // same-context refetch returns unsaved inserts and passes with
        // `save()` deleted — the recorded false-passing persistence shape,
        // which this suite exhibited until T018's audit ran that exact
        // mutation and stayed green.
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        context.insert(Item(name: "Existing A", sortOrder: 0))
        context.insert(Item(name: "Existing B", sortOrder: 1))
        try context.save()

        let viewModel = ItemListViewModel(
            modelContext: context,
            importService: ImportServiceSpy(items: .success(stagedItemsSheet(names: ["One", "Two", "Three"])))
        )
        await viewModel.importCSV(from: dummyURL)
        await viewModel.confirmImport()?.value

        let ordered = try ModelContext(container).fetch(
            FetchDescriptor<Item>(sortBy: [SortDescriptor(\.sortOrder)])
        )
        #expect(ordered.map(\.name) == ["Existing A", "Existing B", "One", "Two", "Three"])
        #expect(ordered.map(\.sortOrder) == [0, 1, 2, 3, 4])
        #expect(viewModel.importPresentation == nil)
    }

    /// 002/T016a: the commit carries the CSV's two appended columns onto
    /// the model, so a re-imported item asks the market the same question it
    /// asked before it left (criterion 19). Verified on a second context
    /// over the same store — a same-context refetch would pass with
    /// `save()` deleted.
    @Test func commitRestoresTheReverbMatchAndTheYear() async throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let preview = stagedItemsSheet([
            ItemExportRecord(
                name: "Matched", categoryPath: "Music/Guitars",
                purchasePriceCents: 100_000, currencyCode: "USD",
                purchaseDate: Date(timeIntervalSince1970: 1_700_000_000),
                purchaseLocation: nil, currentValueCents: nil, desireToKeep: 3,
                conditionRawValue: "good", conditionNotes: nil, serialNumber: nil,
                notes: nil, reverbProductID: 182_769, year: 1984,
                soldDate: nil, salePriceCents: nil, saleLocation: nil, saleNote: nil,
                firstPhotoID: nil,
                firstPhotoAttribution: nil
            ),
            stagedItemRecord(name: "Unmatched"),
        ])

        let viewModel = ItemListViewModel(
            modelContext: context,
            importService: ImportServiceSpy(items: .success(preview))
        )
        await viewModel.importCSV(from: dummyURL)
        await viewModel.confirmImport()?.value

        let saved = try ModelContext(container).fetch(
            FetchDescriptor<Item>(sortBy: [SortDescriptor(\.sortOrder)])
        )
        #expect(saved.map(\.name) == ["Matched", "Unmatched"])
        #expect(saved[0].reverbProductID == 182_769)
        #expect(saved[0].year == 1984)
        // An unmatched row stays unmatched — no id invented, no year.
        #expect(saved[1].reverbProductID == nil)
        #expect(saved[1].year == nil)
    }

    /// 006/T006: a sold row commits as a sold item, and an owned row beside
    /// it stays owned. The whole loop runs through production code — a live
    /// sale → its export record → CSV bytes → the real parse pipeline → the
    /// commit — so the four columns, the pair rule and the commit are tied
    /// together with none of them as the other's oracle. Verified on a
    /// SECOND context over the same store, the shape a same-context refetch
    /// would fake.
    ///
    /// The link is asserted absent deliberately (P11): an imported sale
    /// funded nothing on this device, and the commit must not invent a plan
    /// for it. Mutation: set `soldTowardWishlistItem` in the commit → red.
    @Test func commitRestoresTheSaleAndPointsAtNoPlan() async throws {
        let zone = TimeZone(identifier: "UTC")!
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let soldOn = try #require(calendar.date(from: DateComponents(year: 2026, month: 7, day: 4)))

        // The source lives in its own store, so nothing but the CSV bytes
        // crosses into the store the commit writes to.
        let sourceContext = try makeInMemoryContext()
        let sold = Item(name: "Blues Junior", categoryPath: "Music/Amps", purchasePriceCents: 69_000)
        sold.sale = Sale(date: soldOn, priceCents: 55_000, location: "Reverb", note: "Shipped")
        let owned = Item(name: "Strat", categoryPath: "Music/Guitars", purchasePriceCents: 120_000)
        sourceContext.insert(sold)
        sourceContext.insert(owned)
        try sourceContext.save()

        let table = ExportSchema.itemsTable(
            [sold, owned].map { ItemExportRecord(item: $0) }, timeZone: zone
        )
        let preview = try ImportSchema.itemsSheet(
            from: try CSVParser.parse(CSVWriter.write(table)), timeZone: zone
        )
        try #require(preview.asAllNew().defaultedFieldCount == 0)

        let container = try makeInMemoryContainer()
        let viewModel = ItemListViewModel(
            modelContext: ModelContext(container),
            importService: ImportServiceSpy(items: .success(preview))
        )
        await viewModel.importCSV(from: dummyURL)
        await viewModel.confirmImport()?.value

        let saved = try ModelContext(container).fetch(
            FetchDescriptor<Item>(sortBy: [SortDescriptor(\.sortOrder)])
        )
        #expect(saved.map(\.name) == ["Blues Junior", "Strat"])
        #expect(saved[0].sale == Sale(
            date: soldOn, priceCents: 55_000, location: "Reverb", note: "Shipped"
        ))
        // An imported sale funded nothing on this device (P11).
        #expect(saved[0].soldTowardWishlistItem == nil)
        // And the owned row stays owned — no phantom sale from a blank pair.
        #expect(saved[1].sale == nil)
    }

    /// 020/G17 (criteria 13–14): live items → export records → CSV bytes →
    /// the real parse pipeline → the commit → a SECOND context, restoring
    /// every Bought value and the Very Good grade. Fixtures carry `.used`,
    /// `.new` and nil, so neither a dropped field (nil everywhere) nor an
    /// invented one can pass. The Very Good row asserts the stored pair as
    /// well as the grade: a raw `"very good"` in `conditionRawValue` would
    /// read back as Very Good while breaking an older app.
    ///
    /// Mutations: drop `bought: record.bought` from the commit → the used
    /// and new rows read nil → red; `init(item:)` writing
    /// `item.conditionRawValue` → the file says `good` → red.
    @Test func commitRestoresBoughtAndVeryGoodThroughTheCSV() async throws {
        let zone = TimeZone(identifier: "UTC")!
        let sourceContext = try makeInMemoryContext()
        let used = Item(name: "Leica M6", categoryPath: "Photography/Cameras", condition: .veryGood, bought: .used)
        let new = Item(name: "Strat", categoryPath: "Music/Guitars", condition: .excellent, bought: .new)
        let unrecorded = Item(name: "Blues Junior", categoryPath: "Music/Amps", condition: .good)
        for item in [used, new, unrecorded] { sourceContext.insert(item) }
        try sourceContext.save()

        let table = ExportSchema.itemsTable(
            [used, new, unrecorded].map { ItemExportRecord(item: $0) }, timeZone: zone
        )
        let preview = try ImportSchema.itemsSheet(
            from: try CSVParser.parse(CSVWriter.write(table)), timeZone: zone
        )
        try #require(preview.asAllNew().defaultedFieldCount == 0)

        let container = try makeInMemoryContainer()
        let viewModel = ItemListViewModel(
            modelContext: ModelContext(container),
            importService: ImportServiceSpy(items: .success(preview))
        )
        await viewModel.importCSV(from: dummyURL)
        await viewModel.confirmImport()?.value

        let saved = try ModelContext(container).fetch(
            FetchDescriptor<Item>(sortBy: [SortDescriptor(\.sortOrder)])
        )
        #expect(saved.map(\.name) == ["Leica M6", "Strat", "Blues Junior"])
        #expect(saved.map(\.bought) == [.used, .new, nil])
        #expect(saved[0].condition == .veryGood)
        #expect(saved[0].conditionRawValue == "good")
        #expect(saved[0].conditionRefinement == "very good")
        #expect(saved[1].condition == .excellent)
        #expect(saved[2].condition == .good)
        #expect(saved[2].conditionRefinement == nil)
    }

    @Test func thePlacementBaseIsComputedAtCommitTimeNotParseTime() async throws {
        let context = try makeInMemoryContext()
        let viewModel = ItemListViewModel(
            modelContext: context,
            importService: ImportServiceSpy(items: .success(stagedItemsSheet(names: ["Imported"])))
        )
        await viewModel.importCSV(from: dummyURL)

        // Something lands between the alert and the confirm — a CloudKit
        // arrival, a hand-add. The batch must still append after it.
        context.insert(Item(name: "Latecomer", sortOrder: 10))
        try context.save()

        await viewModel.confirmImport()?.value
        let imported = try #require(
            try context.fetch(FetchDescriptor<Item>()).first { $0.name == "Imported" }
        )
        #expect(imported.sortOrder == 11)
    }

    @Test func aLegacyAllZeroStoreStillLandsTheBatchAfterTheLegacyBlock() async throws {
        // The real state of a pre-010 store: every item at sortOrder 0,
        // ties falling back to createdAt at sort time.
        let context = try makeInMemoryContext()
        for name in ["Legacy A", "Legacy B", "Legacy C"] {
            context.insert(Item(name: name, sortOrder: 0))
        }
        try context.save()

        let viewModel = ItemListViewModel(
            modelContext: context,
            importService: ImportServiceSpy(items: .success(stagedItemsSheet(names: ["New One", "New Two"])))
        )
        viewModel.sortOrder = .custom
        await viewModel.importCSV(from: dummyURL)
        await viewModel.confirmImport()?.value

        #expect(viewModel.items.count == 5)
        #expect(viewModel.items.suffix(2).map(\.name) == ["New One", "New Two"])
    }

    @Test func importIsViewIndependentOfTheActiveFilter() async throws {
        let context = try makeInMemoryContext()
        context.insert(Item(name: "Mixer", categoryPath: "Audio/Desks"))
        try context.save()

        let viewModel = ItemListViewModel(
            modelContext: context,
            importService: ImportServiceSpy(items: .success(stagedItemsSheet(names: ["Strat", "Tele"])))
        )
        viewModel.categoryFilter = "Audio/Desks"
        viewModel.load()
        try #require(viewModel.totalCount == 1)

        await viewModel.importCSV(from: dummyURL)
        await viewModel.confirmImport()?.value

        // The batch (Music/Guitars) is outside the filter: not visible,
        // but fully imported — criterion 10.
        #expect(viewModel.totalCount == 3)
        #expect(viewModel.items.map(\.name) == ["Mixer"])
    }

    @Test func committingTheSameFileTwiceDuplicatesEveryRow() async throws {
        let context = try makeInMemoryContext()
        let preview = stagedItemsSheet(names: ["Strat"])
        let viewModel = ItemListViewModel(
            modelContext: context,
            importService: ImportServiceSpy(items: .success(preview))
        )
        await viewModel.importCSV(from: dummyURL)
        await viewModel.confirmImport()?.value
        await viewModel.importCSV(from: dummyURL)
        await viewModel.confirmImport()?.value

        // Stated no-dedupe behavior (criterion 11) — two copies, each with
        // its own place in the order.
        let all = try context.fetch(FetchDescriptor<Item>())
        #expect(all.count == 2)
        #expect(Set(all.map(\.sortOrder)).count == 2)
    }

    @Test func canonicalizationPreservesExistingCasingAndBatchFirstWins() async throws {
        let context = try makeInMemoryContext()
        context.insert(Item(name: "M6", categoryPath: "Photography/Cameras"))
        try context.save()

        let preview = stagedItemsSheet(
            zip(["A", "B", "C"], ["photography/cameras", "guitars", "Guitars"])
                .map { stagedItemRecord(name: $0, categoryPath: $1) }
        )
        let viewModel = ItemListViewModel(
            modelContext: context, importService: ImportServiceSpy(items: .success(preview))
        )
        await viewModel.importCSV(from: dummyURL)
        await viewModel.confirmImport()?.value

        let byName = Dictionary(
            uniqueKeysWithValues: try context.fetch(FetchDescriptor<Item>()).map { ($0.name, $0.categoryPath) }
        )
        #expect(byName["A"] == "Photography/Cameras")
        #expect(byName["B"] == "guitars")
        #expect(byName["C"] == "guitars")
    }

    /// Rewritten for 021 (plan §14, T019): with nothing to write, a confirm
    /// changes nothing at all — the review stays up until it is closed.
    @Test func aZeroImportableReviewStaysUntilClosedAndWritesNothing() async throws {
        let context = try makeInMemoryContext()
        let viewModel = ItemListViewModel(
            modelContext: context,
            importService: ImportServiceSpy(
                items: .success(stagedItemsSheet([], skipped: [SkippedRow(rowNumber: 2, reason: "no name")]))
            )
        )
        await viewModel.importCSV(from: dummyURL)
        #expect(viewModel.confirmImport() == nil)
        #expect(viewModel.importReview?.offersImport == false)

        viewModel.cancelImport()
        #expect(viewModel.importPresentation == nil)
        #expect(try context.fetch(FetchDescriptor<Item>()).isEmpty)
    }

    /// The T017 device finding, pinned at the view-model level: the
    /// alert's isPresented binding writes the presentation nil the moment
    /// any button is tapped, and that write can land before an async
    /// intent's body runs. `confirmImport` must capture the preview in its
    /// synchronous prefix, so a dismissal racing the commit cannot lose it.
    @Test func aDismissalWriteRacingTheConfirmCannotLoseTheCommit() async throws {
        let context = try makeInMemoryContext()
        let viewModel = ItemListViewModel(
            modelContext: context,
            importService: ImportServiceSpy(items: .success(stagedItemsSheet(names: ["Strat"])))
        )
        await viewModel.importCSV(from: dummyURL)

        let task = viewModel.confirmImport()
        // The dismissal write, as SwiftUI performs it — immediately after
        // the button action returns, before the commit task's body runs.
        viewModel.importPresentation = nil
        await task?.value

        #expect(try context.fetch(FetchDescriptor<Item>()).count == 1)
    }

    /// The mechanism `confirmImport`'s catch relies on: rollback clears
    /// unsaved inserts from this context — paired with the wiring scan in
    /// `ImportWiringTests`, since a real SwiftData save failure can't be
    /// forced deterministically (plan §The commit path, stated honestly).
    @Test func rollbackClearsUnsavedInsertsFromTheContext() throws {
        let context = try makeInMemoryContext()
        context.insert(Item(name: "Phantom"))
        try #require(try context.fetch(FetchDescriptor<Item>()).count == 1)

        context.rollback()
        #expect(try context.fetch(FetchDescriptor<Item>()).isEmpty)
    }

    /// The same mechanism over an update (021 T010): what `apply` wrote onto
    /// a stored item is gone after a rollback, and the market rows a changed
    /// Reverb product cleared are back, on a second context and on a refetch
    /// of this one. That `confirmImport`'s catch is what calls
    /// `rollback()` stays with `ImportWiringTests`' scan.
    @Test func rollbackRestoresTheItemsAnUpdateWroteOnto() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let item = awkwardItems(in: context)[0]
        try StoredMarketRows.insert(for: item.id, in: context)
        try context.save()
        let before = try StoredItem.all(in: container)

        let sheet = try exported([item], changing: [0: [
            "Name": "Leica M7", "Current Value": "3600.00", "Purchase Date": "2021-05-17",
            "Condition": "good", "Reverb Product ID": "998877",
        ]])
        let plan = try ItemImportStore.plan(for: sheet, in: context, timeZone: .current, now: later)
        try ItemImportStore.apply(plan, in: context, now: later)
        try #require(item.name == "Leica M7")
        try #require(item.reverbProductID == 998_877)
        try #require(try StoredMarketRows.counts(for: item.id, in: context) == [0, 0, 0])
        try #require(context.hasChanges)

        context.rollback()
        #expect(!context.hasChanges)
        #expect(try StoredItem.all(in: container) == before)
        let refetched = try context.fetch(FetchDescriptor<Item>(sortBy: [SortDescriptor(\.sortOrder)]))
        #expect(refetched.map(StoredItem.init) == before)
        #expect(try StoredMarketRows.counts(for: item.id, in: ModelContext(container)) == [1, 1, 1])
        #expect(try StoredMarketRows.counts(for: item.id, in: context) == [1, 1, 1])
    }

    // MARK: - 021 T010: updates (G14)

    /// Criterion 22: a full export, sold item included, re-imported
    /// untouched adds nothing, updates nothing, and leaves every stored value
    /// — the time of day in the dates, `updatedAt` — as it was.
    @Test func anUntouchedExportReimportsAsUnchanged() async throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let items = awkwardItems(in: context)
        try context.save()
        let before = try StoredItem.all(in: container)

        let viewModel = importing(try exported(items), in: context)
        await viewModel.importCSV(from: dummyURL)

        let summary = try #require(stagedSummary(of: viewModel))
        #expect(summary.added == 0)
        #expect(summary.updated == 0)
        #expect(summary.unchanged == items.count)
        #expect(summary.skipped.isEmpty)
        #expect(summary.unreadableOnUpdates == 0)
        let review = try #require(viewModel.importReview)
        #expect(review.title == "Nothing to import")
        #expect(review.counts == ["\(items.count) rows are unchanged."])
        #expect((review.skippedLines + review.notes).isEmpty)
        #expect(viewModel.confirmImport() == nil)
        #expect(try StoredItem.all(in: container) == before)
    }

    /// Criterion 23: the fifteen fields, each to a value that is neither its
    /// default nor the item's, and nothing beside them. Mutation:
    /// `purchaseLocation` and `saleLocation` crossed in `apply` → red.
    @Test func theFifteenFieldsChangedInAFileLandOnTheItem() async throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let item = awkwardItems(in: context)[0]
        try context.save()

        let others = try StoredItem.all(in: container).dropFirst()
        var expected = StoredItem(item)
        expected.name = "Leica M7"
        expected.categoryPath = "Photography/Rangefinders"
        expected.purchasePriceCents = 310_050
        expected.currencyCode = "EUR"
        expected.purchaseDate = localInstant(2021, 5, 17)
        expected.purchaseLocation = "MPB"
        expected.currentValueCents = 360_000
        expected.desireToKeep = 2
        expected.conditionRawValue = "good"
        expected.conditionRefinement = "very good"
        expected.conditionNotes = "New covering"
        expected.serialNumber = "7654321"
        expected.notes = "Sold the grip"
        expected.reverbProductID = 998_877
        expected.year = 1991
        expected.boughtRawValue = "new"
        expected.updatedAt = later
        try #require(item.condition == .fair)

        let viewModel = importing(try exported([item], changing: [0: [
            "Name": "Leica M7", "Category": "Photography/Rangefinders", "Purchase Price": "3100.50",
            "Currency": "EUR", "Purchase Date": "2021-05-17", "Purchase Location": "MPB",
            "Current Value": "3600.00", "Desire to Keep": "2", "Condition": "Very Good",
            "Condition Notes": "New covering", "Serial Number": "7654321", "Notes": "Sold the grip",
            "Reverb Product ID": "998877", "Year": "1991", "Bought": "new",
        ]]), in: context)
        await viewModel.importCSV(from: dummyURL)
        #expect(stagedSummary(of: viewModel)?.updated == 1)
        let review = try #require(viewModel.importReview)
        #expect(review.counts == ["1 item will be updated.", "Updates can't be undone."])
        #expect((review.skippedLines + review.notes).isEmpty)
        await viewModel.confirmImport()?.value

        #expect(viewModel.importPresentation == nil)
        #expect(try StoredItem.all(in: container) == [expected] + others)
    }

    /// Criterion 28 through the intents: the code from the file is the
    /// item's, and the same file again offers nothing.
    @Test func aRowKeepingItsCodeIsNotAddedASecondTime() async throws {
        let container = try makeInMemoryContainer()
        let code = UUID()
        let viewModel = importing(try importSheet([["Name": "Vox AC15", "Trove ID": code.uuidString]]), in: ModelContext(container))
        await viewModel.importCSV(from: dummyURL)
        await viewModel.confirmImport()?.value
        #expect(try StoredItem.all(in: container).map(\.id) == [code])

        await viewModel.importCSV(from: dummyURL)
        let again = try #require(stagedSummary(of: viewModel))
        #expect(again.added == 0)
        #expect(again.updated == 0)
        #expect(again.unchanged == 1)
        #expect(viewModel.confirmImport() == nil)
        #expect(try StoredItem.all(in: container).map(\.id) == [code])
    }

    /// Criterion 33: the bulk edit the feature exists for.
    @Test func fillingInBoughtOnEveryRowOfAnExportSetsEachItem() async throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let items = zip(["A", "B", "C", "D"], [nil, .used, nil, .new] as [NewOrUsed?]).enumerated().map {
            Item(name: $1.0, sortOrder: $0, bought: $1.1)
        }
        items.forEach(context.insert)
        try context.save()

        let viewModel = importing(try exported(items, changing: [
            0: ["Bought": "new"], 1: ["Bought": "new"], 2: ["Bought": "used"], 3: ["Bought": "used"],
        ]), in: context)
        await viewModel.importCSV(from: dummyURL)
        #expect(stagedSummary(of: viewModel)?.updated == 4)
        await viewModel.confirmImport()?.value

        let stored = try ModelContext(container).fetch(FetchDescriptor<Item>(sortBy: [SortDescriptor(\.sortOrder)]))
        #expect(stored.map(\.name) == ["A", "B", "C", "D"])
        #expect(stored.map(\.bought) == [.new, .new, .used, .used])
    }

    // MARK: - 021 T010: the unknown-codes warning (G22, criterion 43)

    @Test func theUnknownCodesWarningCountsTheRowsAddedKeepingACode() async throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let items = ["A", "B"].enumerated().map { Item(name: $1, sortOrder: $0) }
        items.forEach(context.insert)
        try context.save()
        let codes = items.map(\.id.uuidString)
        func staged(_ rows: [[String: String]]) async throws -> (summary: ImportSummary, lines: [String]) {
            let viewModel = importing(try importSheet(rows), in: context)
            await viewModel.importCSV(from: dummyURL)
            let review = try #require(viewModel.importReview)
            return (try #require(stagedSummary(of: viewModel)), review.counts + review.skippedLines + review.notes)
        }

        let mixed = try await staged([
            ["Name": "A", "Trove ID": codes[0]], ["Name": "B", "Trove ID": codes[1]],
            ["Name": "C", "Trove ID": UUID().uuidString], ["Name": "D", "Trove ID": UUID().uuidString],
            ["Name": "E"],
        ])
        #expect(mixed.summary.added == 3)
        #expect(mixed.summary.keptCodeAdds == 2)
        #expect(mixed.lines.contains(
            "2 rows have a Trove ID this iPhone doesn't have yet. If iCloud is still bringing your collection "
                + "down, wait \u{2014} importing now adds them a second time."
        ))

        let matching = try await staged([["Name": "A", "Trove ID": codes[0]], ["Name": "B", "Trove ID": codes[1]]])
        #expect(matching.summary.updated == 2)
        #expect(matching.summary.keptCodeAdds == 0)
        #expect(!matching.lines.contains { $0.contains("this iPhone doesn't have yet") })

        let withoutCodes = try await staged([["Name": "C"], ["Name": "D"]])
        #expect(withoutCodes.summary.added == 2)
        #expect(withoutCodes.summary.keptCodeAdds == 0)
        #expect(!withoutCodes.lines.contains { $0.contains("this iPhone doesn't have yet") })
    }

    // MARK: - 021 T010: the collection changed under the confirmation (G23, criterion 47)

    /// An item carrying the staged row's code arrives, as iCloud would
    /// deliver it: the confirm writes nothing and asks again over the new
    /// numbers, and confirming that one updates the item. Mutations: the
    /// reviews not compared → the first confirm writes → red; the notice left
    /// nil → red; re-presented over the staged review → `updated == 1` → red.
    @Test func anItemArrivingUnderAStagedCodeIsAskedAboutAgainNotUpdated() async throws {
        let container = try makeInMemoryContainer()
        let code = UUID()
        let viewModel = importing(
            try importSheet([["Name": "Vox AC15", "Notes": "From the file", "Trove ID": code.uuidString]]),
            in: ModelContext(container)
        )
        await viewModel.importCSV(from: dummyURL)
        #expect(stagedSummary(of: viewModel)?.added == 1)

        let arrival = ModelContext(container)
        let arrived = Item(name: "Vox AC15", purchasePriceCents: 80_000, notes: "From iCloud", sortOrder: 4)
        arrived.id = code
        arrival.insert(arrived)
        try arrival.save()
        let before = try StoredItem.all(in: container)

        await viewModel.confirmImport()?.value
        #expect(try StoredItem.all(in: container) == before)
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
        let stored = try StoredItem.all(in: container)
        #expect(stored.map(\.id) == [code])
        #expect(stored.map(\.notes) == ["From the file"])
        #expect(stored.map(\.sortOrder) == [4])
    }

    /// The other side: a store nothing touched is written at the first
    /// confirm, updates and adds together.
    @Test func anUntouchedStoreIsWrittenAtTheFirstConfirm() async throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let item = Item(name: "Vox AC15", notes: "Before", sortOrder: 0)
        context.insert(item)
        try context.save()

        let viewModel = importing(try importSheet([
            ["Name": "Vox AC15", "Notes": "From the file", "Trove ID": item.id.uuidString],
            ["Name": "Strat", "Trove ID": UUID().uuidString],
        ]), in: context)
        await viewModel.importCSV(from: dummyURL)
        await viewModel.confirmImport()?.value

        #expect(viewModel.importPresentation == nil)
        let stored = try StoredItem.all(in: container)
        #expect(stored.map(\.name) == ["Vox AC15", "Strat"])
        #expect(stored.map(\.notes) == ["From the file", nil])
    }

    /// A change that moves no count: the same row is skipped for another
    /// reason. The reviews are compared whole, so it asks again. Mutation:
    /// compared on the counts alone → the other row is added → red.
    @Test func aRowSkippedForANewReasonIsAskedAboutAgainThoughNoCountMoved() async throws {
        let container = try makeInMemoryContainer()
        let store = ModelContext(container)
        let wish = WishlistItem(name: "Summicron 35")
        let code = wish.id
        store.insert(wish)
        try store.save()

        let viewModel = importing(
            try importSheet([["Name": "Strat"], ["Name": "Summicron 35", "Trove ID": code.uuidString]]),
            in: ModelContext(container)
        )
        await viewModel.importCSV(from: dummyURL)
        let staged = try #require(stagedSummary(of: viewModel))
        #expect(staged.added == 1)
        #expect(staged.skipped == [SkippedRow(rowNumber: 3, reason: "its Trove ID belongs to the other list")])

        store.delete(wish)
        for name in ["Twin 1", "Twin 2"] {
            let twin = Item(name: name)
            twin.id = code
            store.insert(twin)
        }
        try store.save()

        await viewModel.confirmImport()?.value
        #expect(try StoredItem.all(in: container).map(\.name) == ["Twin 1", "Twin 2"])
        guard case .confirmation(_, let review, .collectionChanged) = viewModel.importPresentation else {
            Issue.record("expected the confirmation again, with the notice")
            return
        }
        #expect(review.summary.added == 1)
        #expect(review.summary.skipped == [SkippedRow(rowNumber: 3, reason: "its Trove ID matches more than one item")])
    }

    /// T012a: what arrived is the row itself, so the review shown again has
    /// nothing left to write and offers no Import. Mutation: `offersImport`
    /// true whenever there is a notice → red.
    @Test func aRecountWithNothingLeftToWriteOffersNoImport() async throws {
        let container = try makeInMemoryContainer()
        let source = Item(name: "Vox AC15", purchasePriceCents: 80_000, notes: "From the file", sortOrder: 4)
        let viewModel = importing(try exported([source]), in: ModelContext(container))
        await viewModel.importCSV(from: dummyURL)
        #expect(stagedSummary(of: viewModel)?.added == 1)
        #expect(viewModel.importReview?.offersImport == true)

        let arrival = ModelContext(container)
        arrival.insert(source)
        try arrival.save()
        let before = try StoredItem.all(in: container)

        await viewModel.confirmImport()?.value
        guard case .confirmation(_, let review, .collectionChanged) = viewModel.importPresentation else {
            Issue.record("expected the confirmation again, with the notice")
            return
        }
        #expect(review.summary.unchanged == 1)
        #expect(!review.summary.writesAnything)
        let shown = try #require(viewModel.importReview)
        #expect(shown.offersImport == false)
        #expect(shown.title == "Nothing to import")
        #expect(viewModel.confirmImport() == nil)
        #expect(try StoredItem.all(in: container) == before)
    }

    // MARK: - 021 T019: what the review shows changed under it (G29, criterion 52)

    /// The item's own value moves on while the review is open, and no count
    /// does: nothing is written over it, the review shows the value it has now,
    /// and Import on that one applies. Mutations: `plan.review.summary` compared
    /// in place of `plan.review` → the first confirm writes → red; the review
    /// shown again built from the staged one → the old value → red.
    @Test(arguments: ChangeSource.allCases)
    func anOldValueChangedUnderTheReviewIsShownAgainNotOverwritten(source: ChangeSource) async throws {
        let (container, viewModel, staged) = try await reviewing(["Current Value": "3050.00"])
        #expect(staged.updates == [ImportReview.Update(name: "Canon EOS R5", fields: [
            ImportReview.Field(label: "Current Value", old: dollars(290_000), new: dollars(305_000)),
        ])])

        try change(from: source, under: viewModel, in: container) { $0.setCurrentValue(299_500, at: $0.updatedAt) }
        let before = try StoredItem.all(in: container)
        try #require(before.map(\.currentValueCents) == [299_500])

        await viewModel.confirmImport()?.value
        #expect(try StoredItem.all(in: container) == before)
        let review = try #require(viewModel.importReview)
        #expect(review.updates == [ImportReview.Update(name: "Canon EOS R5", fields: [
            ImportReview.Field(label: "Current Value", old: dollars(299_500), new: dollars(305_000)),
        ])])
        #expect(review.notice == "Your collection changed while this was open. Check the numbers again.")
        #expect(review.counts == staged.counts)

        await viewModel.confirmImport()?.value
        #expect(viewModel.importPresentation == nil)
        #expect(try StoredItem.all(in: container).map(\.currentValueCents) == [305_000])
    }

    /// The same for the name the change is listed under, by a row that leaves
    /// the name alone. Mutation: `plan.review.summary` compared → red.
    @Test(arguments: ChangeSource.allCases)
    func aNameChangedUnderTheReviewIsShownAgainBeforeAnythingIsWritten(source: ChangeSource) async throws {
        let (container, viewModel, staged) = try await reviewing(["Name": "", "Current Value": "3050.00"])
        #expect(staged.updates.map(\.name) == ["Canon EOS R5"])

        try change(from: source, under: viewModel, in: container) { $0.name = "Canon R5 (boxed)" }
        let before = try StoredItem.all(in: container)
        try #require(before.map(\.name) == ["Canon R5 (boxed)"])

        await viewModel.confirmImport()?.value
        #expect(try StoredItem.all(in: container) == before)
        let review = try #require(viewModel.importReview)
        #expect(review.updates == [
            ImportReview.Update(name: "Canon R5 (boxed)", fields: staged.updates[0].fields),
        ])
        #expect(review.notice == "Your collection changed while this was open. Check the numbers again.")
        #expect(review.counts == staged.counts)

        await viewModel.confirmImport()?.value
        #expect(viewModel.importPresentation == nil)
        let stored = try StoredItem.all(in: container)
        #expect(stored.map(\.name) == ["Canon R5 (boxed)"])
        #expect(stored.map(\.currentValueCents) == [305_000])
    }

    /// The same for one of two changed fields the store has already taken: the
    /// item is still one update, with one field fewer. Mutation:
    /// `plan.review.summary` compared → red.
    @Test(arguments: ChangeSource.allCases)
    func aFieldTheStoreAlreadyTookLeavesTheReviewBeforeAnythingIsWritten(source: ChangeSource) async throws {
        let (container, viewModel, staged) = try await reviewing(["Current Value": "3050.00", "Notes": "Boxed"])
        #expect(staged.updates.map { $0.fields.map(\.label) } == [["Current Value", "Notes"]])

        try change(from: source, under: viewModel, in: container) { $0.notes = "Boxed" }
        let before = try StoredItem.all(in: container)
        try #require(before.map(\.notes) == ["Boxed"])

        await viewModel.confirmImport()?.value
        #expect(try StoredItem.all(in: container) == before)
        let review = try #require(viewModel.importReview)
        #expect(review.updates.map { $0.fields.map(\.label) } == [["Current Value"]])
        #expect(review.notice == "Your collection changed while this was open. Check the numbers again.")
        #expect(review.counts == staged.counts)

        await viewModel.confirmImport()?.value
        #expect(viewModel.importPresentation == nil)
        let stored = try StoredItem.all(in: container)
        #expect(stored.map(\.currentValueCents) == [305_000])
        #expect(stored.map(\.notes) == ["Boxed"])
    }

    /// What VoiceOver's announcement relies on, read at the moment
    /// `isImportingFile` turns false: a review shown again has its notice, the
    /// same one twice running included, and an import that went through has no
    /// review, so no older notice can be spoken over a success. Mutation: the
    /// flag lowered and a yield taken before the review is cleared → red.
    @Test func theReviewIsSettledWhenTheImportFlagFalls() async throws {
        let (container, viewModel, _) = try await reviewing(["Current Value": "3050.00"])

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
            try change(from: .anotherContext, under: viewModel, in: container) { $0.setCurrentValue(cents, at: $0.updatedAt) }
            #expect(try await reviewAsTheFlagFalls()?.notice == notice)
        }
        #expect(try await reviewAsTheFlagFalls() == nil)
        #expect(try StoredItem.all(in: container).map(\.currentValueCents) == [305_000])
    }

    /// One stored item, on the loaded list, with its own exported row changed
    /// by `cells` and up for review.
    private func reviewing(_ cells: [String: String]) async throws -> (
        container: ModelContainer, viewModel: ItemListViewModel, staged: ImportReviewContent
    ) {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let item = Item(name: "Canon EOS R5", categoryPath: "Photography/Cameras", currentValueCents: 290_000, notes: "Loose")
        context.insert(item)
        try context.save()
        let viewModel = importing(try exported([item], changing: [0: cells]), in: context)
        viewModel.load()
        await viewModel.importCSV(from: dummyURL)
        return (container, viewModel, try #require(viewModel.importReview))
    }

    /// Changes and saves the item the view model is holding, from its own
    /// context or from another one.
    private func change(
        from source: ChangeSource, under viewModel: ItemListViewModel, in container: ModelContainer,
        _ edit: (Item) -> Void
    ) throws {
        let held = try #require(viewModel.items.first)
        switch source {
        case .theListsOwnContext:
            edit(held)
            try held.modelContext?.save()
        case .anotherContext:
            let other = ModelContext(container)
            edit(try #require(try other.fetch(FetchDescriptor<Item>()).first))
            try other.save()
        }
    }

    private func dollars(_ cents: Int) -> String { cents.formattedAsExactCurrency(currencyCode: "USD") }

    // MARK: - 021 T010: helpers

    /// The clock `importing(_:in:)` gives the view model — what `updatedAt`
    /// reads on an updated item.
    private var later: Date { Date(timeIntervalSince1970: 1_780_000_000) }

    private func importing(_ sheet: ItemsImportSheet, in context: ModelContext) -> ItemListViewModel {
        let later = later
        return ItemListViewModel(
            modelContext: context, importService: ImportServiceSpy(items: .success(sheet)), now: { later }
        )
    }

    private func stagedSummary(of viewModel: ItemListViewModel) -> ImportSummary? {
        guard case .confirmation(_, let review, nil) = viewModel.importPresentation else { return nil }
        return review.summary
    }

    /// The items' export as the app writes and reads it — records, CSV text,
    /// parser, sheet, in the device's own time zone — with cells replaced by
    /// row and header.
    private func exported(_ items: [Item], changing changes: [Int: [String: String]] = [:]) throws -> ItemsImportSheet {
        let table = ExportSchema.itemsTable(items.map { ItemExportRecord(item: $0) })
        let rows = table.rows.enumerated().map { index, row in
            zip(ExportSchema.itemHeaders, row).map { changes[index]?[$0] ?? $1 }
        }
        return try ImportSchema.itemsSheet(
            from: CSVParser.parse(CSVWriter.write(CSVTable(headers: table.headers, rows: rows)))
        )
    }

    /// A sheet read from rows given by header, the required cells filled in.
    private func importSheet(_ rows: [[String: String]]) throws -> ItemsImportSheet {
        let table = CSVTable(headers: ExportSchema.itemHeaderRow, rows: rows.map { row in
            let filled = ["Purchase Price": "550.00", "Purchase Date": "2024-01-01", "Desire to Keep": "4", "Condition": "good"]
                .merging(row) { _, new in new }
            return ExportSchema.itemHeaders.map { filled[$0] ?? "" }
        })
        return try ImportSchema.itemsSheet(from: CSVParser.parse(CSVWriter.write(table)))
    }

    /// Values an export can lose or a careless comparison can call changed:
    /// dates with a time of day, a sold item, Very Good, no current value,
    /// padded and multi-line notes, a name that needs quoting. The first has
    /// every field but the sale filled. Inserted, not saved.
    private func awkwardItems(in context: ModelContext) -> [Item] {
        let items = [
            Item(
                name: "Leica M6", categoryPath: "Photography/Cameras", purchasePriceCents: 290_000,
                purchaseDate: localInstant(2019, 3, 9, hour: 15), currencyCode: "GBP", serialNumber: "1234567",
                purchaseLocation: "KEH", currentValueCents: 345_000, desireToKeep: 5, condition: .fair,
                conditionNotes: "Brassing", notes: "Line one\nLine two\r\n\r\nLine four", sortOrder: 0,
                reverbProductID: 160_322, year: 1984, bought: .used
            ),
            Item(
                name: "Strat, \"sunburst\"", categoryPath: "Music/Guitars", purchasePriceCents: 120_000,
                purchaseDate: localInstant(2022, 11, 30, hour: 23), condition: .veryGood,
                notes: "  padded on both sides \n", sortOrder: 1
            ),
            Item(
                name: "Blues Junior", categoryPath: "Music/Amps", purchasePriceCents: 69_099,
                purchaseDate: localInstant(2020, 1, 1, hour: 14), currentValueCents: 0, condition: .good, sortOrder: 2
            ),
        ]
        items[2].sale = Sale(
            date: localInstant(2025, 8, 2, hour: 16), priceCents: 55_000, location: "Reverb", note: "Shipped, insured"
        )
        for item in items {
            item.createdAt = Date(timeIntervalSince1970: 1_600_000_000)
            item.updatedAt = Date(timeIntervalSince1970: 1_600_000_000)
            context.insert(item)
        }
        return items
    }

    /// In the device's time zone, which is the one the view model imports in.
    private func localInstant(_ year: Int, _ month: Int, _ day: Int, hour: Int = 0) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }
}

// 012's `ItemListViewModelTemplateTests` moved to
// `SettingsViewModelTemplateTests` with the intent (013/T010, T013).

// MARK: - 006: the Items tab's two sides

/// A sold item, built here rather than through `insertItem` so the four sale
/// fields land through `Item.sale` — the one writer that keeps a date and a
/// price together.
@discardableResult
private func insertSold(
    _ name: String,
    category: String = "Music/Guitars",
    priceCents: Int = 0,
    valueCents: Int? = nil,
    order: Int = 0,
    soldAt seconds: TimeInterval,
    forCents salePriceCents: Int,
    into context: ModelContext
) -> Item {
    let item = Item(
        name: name,
        categoryPath: category,
        purchasePriceCents: priceCents,
        purchaseDate: Date(timeIntervalSince1970: 0),
        currentValueCents: valueCents,
        sortOrder: order
    )
    item.sale = Sale(
        date: Date(timeIntervalSince1970: seconds),
        priceCents: salePriceCents,
        location: nil,
        note: nil
    )
    context.insert(item)
    return item
}

/// A monitor mid-first-import, the `StillSyncingTests` shape.
private func importingMonitor() -> SyncMonitor {
    let monitor = SyncMonitor(mode: .cloudKit)
    monitor.record(SyncEvent(kind: .importChanges, isFinished: false, succeeded: false))
    return monitor
}

@Suite("ItemListViewModel — the Sold side")
struct ItemListViewModelSoldSideTests {
    /// G13: one fetch, split once. A sold item is absent from *every* Owned
    /// figure — the rows, the count behind the empty states, the header's two
    /// totals, and the chips — and present in `soldItems`.
    ///
    /// Mutation: drop the split in `load()` (`let owned = all`) → the names,
    /// the count, both totals and the chips all read the sold pair → red.
    @Test func aSoldItemLeavesEveryOwnedFigureAndAppearsOnTheSoldSide() throws {
        let context = try makeInMemoryContext()
        insertItem("Kept", valueCents: 150_00, purchasedAt: 200, into: context)
        insertItem("Unpriced", valueCents: nil, purchasedAt: 100, into: context)
        insertSold(
            "Gone", category: "Photography/Cameras", valueCents: 900_00,
            soldAt: 1_000, forCents: 800_00, into: context
        )
        insertSold(
            "Also gone", category: "Photography/Lenses", valueCents: nil,
            soldAt: 2_000, forCents: 100_00, into: context
        )
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.load()

        #expect(viewModel.items.map(\.name) == ["Kept", "Unpriced"])
        #expect(viewModel.totalCount == 2)
        #expect(viewModel.totalCurrentValueCents == 150_00)
        #expect(viewModel.unvaluedCount == 1)
        #expect(viewModel.categoryOptions == ["Music/Guitars"])
        #expect(viewModel.soldItems.map(\.name) == ["Also gone", "Gone"])
    }

    /// G14: most recent sale first, then name case-insensitively, then id —
    /// fully determined by the data, so two sales on one day can't reshuffle
    /// between visits.
    ///
    /// Mutation: reverse the date comparison in `areInSoldOrder`
    /// (`left < right`) → the newest sinks to the bottom → red. Reverse the
    /// name comparison → `beta` leads `Alpha` → red.
    @Test func theSoldSideLeadsWithTheMostRecentSaleThenNameThenID() throws {
        let context = try makeInMemoryContext()
        insertSold("Newest", soldAt: 9_000, forCents: 100, into: context)
        insertSold("beta", soldAt: 1_000, forCents: 100, into: context)
        insertSold("Alpha", soldAt: 1_000, forCents: 100, into: context)
        let twinA = insertSold("Twin", soldAt: 500, forCents: 100, into: context)
        let twinB = insertSold("Twin", soldAt: 500, forCents: 100, into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.load()

        #expect(viewModel.soldItems.map(\.name) == ["Newest", "Alpha", "beta", "Twin", "Twin"])
        // The id tie-break, read off the pair that shares a date and a name.
        let twins = viewModel.soldItems.suffix(2).map(\.id)
        let expected = [twinA.id, twinB.id].sorted { $0.uuidString < $1.uuidString }
        #expect(Array(twins) == expected)
    }

    /// The summary line is `SaleCopy`'s, over the totals `SaleOutcome` summed
    /// — including at zero sales, which is spec Decision 13 replacing
    /// Decision 11: the line is always there, reading `SaleCopy`'s zero form,
    /// so the Sold side's header keeps the slot the Owned side's stats
    /// occupy and the switch above it never jumps.
    ///
    /// Mutation: hide it again (`soldItems.isEmpty ? "" : …`, the nearest
    /// compiling form of the old `isEmpty ? nil`) → the first expectation
    /// fails. Restoring the optional itself no longer compiles, which is the
    /// stronger half of the guarantee.
    @Test func theSummaryLineIsTheSharedCopyOverTheSharedTotals() throws {
        let context = try makeInMemoryContext()
        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.load()
        #expect(viewModel.soldSummaryLine == SaleCopy.soldSideSummary(viewModel.soldTotals))
        #expect(viewModel.soldSummaryLine == "0 sold · $0")
        #expect(viewModel.soldTotals == SaleTotals(count: 0, proceedsCents: 0, realisedDeltaCents: 0))

        insertSold("Gone", priceCents: 500_00, soldAt: 1_000, forCents: 800_00, into: context)
        insertSold("Also gone", priceCents: 300_00, soldAt: 2_000, forCents: 150_00, into: context)
        try context.save()
        viewModel.load()

        #expect(viewModel.soldTotals == SaleTotals(
            count: 2,
            proceedsCents: 950_00,
            realisedDeltaCents: 150_00
        ))
        #expect(viewModel.soldSummaryLine == SaleCopy.soldSideSummary(viewModel.soldTotals))
    }

    /// G32's scan half, this file: the sold totals come from
    /// `SaleOutcome.totals` and this view model does no sale arithmetic of
    /// its own, so the Sold side's summary and the Dashboard's card can't
    /// drift into two sums that agree today. `DashboardViewModel` joins this
    /// scan at T010, which is what wires it to the same function.
    @Test func theSoldTotalsComeFromSaleOutcomeAndNotFromArithmeticHere() throws {
        // Both readers of the sum, not just this one: AC7's "the summary
        // matches the card" holds because the Sold side and the Dashboard
        // card run the same arithmetic, and a hand-rolled sum in either of
        // them is the way that stops being true (G32).
        for path in [
            "Trove/ViewModels/ItemListViewModel.swift",
            "Trove/ViewModels/DashboardViewModel.swift",
        ] {
            let code = try SourceScan.production(path)
            try #require(
                code.contains("private(set) var soldTotals"),
                "the scan didn't find the sold totals it guards in \(path) — wrong file?"
            )
            #expect(code.contains("SaleOutcome.totals("), "\(path): the sold totals must come from SaleOutcome")
            #expect(!code.contains("salePriceCents -"), "\(path) must not compute a gain or loss itself")
        }
    }

    /// G7, plan Q5: the Sold side's chips are the categories of *sold* items
    /// only — it never offers one nothing sold sits in — the Owned side's are
    /// unchanged, and `categoryOptions` follows the side on screen under the
    /// one name the chip row reads.
    ///
    /// Mutation: build both pairs from `all` → each side offers all four paths
    /// → red. Make the getter ignore the side (always Owned's) → the Sold
    /// expectation reads the owned pair → red.
    @Test func theSoldSidesChipsAreTheSoldCategoriesOnly() throws {
        let context = try makeInMemoryContext()
        insertItem("Telecaster", category: "Music/Guitars", into: context)
        insertItem("Leica M6", category: "Photography/Cameras", into: context)
        insertSold("Jazzmaster", category: "Music/Amps", soldAt: 1_000, forCents: 100, into: context)
        insertSold("Summicron 35", category: "Photography/Lenses", soldAt: 2_000, forCents: 100, into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.load()
        #expect(viewModel.categoryOptions == ["Music/Guitars", "Photography/Cameras"])
        #expect(viewModel.categoryLabels["Music/Guitars"] == "Guitars")

        viewModel.show(.sold)
        #expect(viewModel.categoryOptions == ["Music/Amps", "Photography/Lenses"])
        #expect(viewModel.categoryLabels["Music/Amps"] == "Amps")
        #expect(viewModel.categoryLabels["Music/Guitars"] == nil, "an owned-only category has no chip here")

        viewModel.show(.owned)
        #expect(viewModel.categoryOptions == ["Music/Guitars", "Photography/Cameras"], "Owned's row is unchanged")
    }

    /// G8, plan Q6: one gate, both sides — "controls need a list to narrow."
    /// The side on screen's own count decides, so an all-sold collection
    /// offers the controls on Sold and not on Owned, and a never-sold one the
    /// other way round.
    ///
    /// Mutation: have the gate read the other side's count → both pairs
    /// invert → red.
    @Test func theNarrowingControlsGateFollowsTheSideOnScreen() throws {
        let allSold = try makeInMemoryContext()
        insertSold("Gone", soldAt: 1_000, forCents: 100, into: allSold)
        try allSold.save()

        let seller = ItemListViewModel(modelContext: allSold)
        seller.load()
        #expect(!seller.offersNarrowingControls, "nothing owned is left to narrow")
        seller.show(.sold)
        #expect(seller.offersNarrowingControls, "one sale is a list to narrow")

        let neverSold = try makeInMemoryContext()
        insertItem("Kept", into: neverSold)
        try neverSold.save()

        let keeper = ItemListViewModel(modelContext: neverSold)
        keeper.load()
        #expect(keeper.offersNarrowingControls)
        keeper.show(.sold)
        #expect(!keeper.offersNarrowingControls, "nothing sold: no controls, the Owned side's rule at zero")
    }

    /// G10, plan Q6/P4: the Sold side's summary follows its narrowing the way
    /// the Owned side's header total follows its filter — "1 sold · …" over a
    /// query matching one sale, and `SaleCopy`'s zero form over one matching
    /// none. The line is still always present, so the switch above it cannot
    /// move.
    ///
    /// Mutation: sum the totals over the unnarrowed `sold` half → both
    /// narrowed readings stay at the whole side's two sales → red.
    @Test func theSoldSummaryFollowsTheSoldSidesNarrowing() throws {
        let context = try makeInMemoryContext()
        insertSold("Gone", priceCents: 500_00, soldAt: 1_000, forCents: 800_00, into: context)
        insertSold("Also gone", priceCents: 300_00, soldAt: 2_000, forCents: 150_00, into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.show(.sold)
        try #require(viewModel.soldTotals == SaleTotals(count: 2, proceedsCents: 950_00, realisedDeltaCents: 150_00))

        viewModel.searchText = "also"
        viewModel.load()
        #expect(viewModel.soldItems.map(\.name) == ["Also gone"])
        #expect(viewModel.soldTotals == SaleTotals(count: 1, proceedsCents: 150_00, realisedDeltaCents: -150_00))
        #expect(viewModel.soldSummaryLine == SaleCopy.soldSideSummary(viewModel.soldTotals))
        #expect(viewModel.soldSummaryLine.hasPrefix("1 sold · "))

        viewModel.searchText = "zzz"
        viewModel.load()
        #expect(viewModel.soldItems.isEmpty)
        #expect(viewModel.soldTotals == SaleTotals(count: 0, proceedsCents: 0, realisedDeltaCents: 0))
        #expect(viewModel.soldSummaryLine == "0 sold · $0")
    }

    /// G9, plan Q7: the Sold side goes through `ListEmptyReason.reason` now
    /// that it carries a narrowing of its own — the same five cases and the
    /// same precedence the Owned side has always had, with the `.nothingAdded`
    /// the shared rule hands back mapped to `.nothingSold` afterwards. A Sold
    /// side narrowed to nothing says so rather than claiming nothing was ever
    /// sold (P5).
    ///
    /// Mutation: pick the case directly again (the 006 shape —
    /// `soldItems.isEmpty ? … : .nothingSold`, no `reason(...)`) → the query
    /// and chip cases read `.nothingSold` → red.
    @Test func theSoldSidesEmptyStateIsNothingSoldOrStillSyncing() throws {
        let context = try makeInMemoryContext()
        insertItem("Kept", into: context)
        try context.save()

        let settled = ItemListViewModel(modelContext: context)
        settled.show(.sold)
        #expect(settled.emptyReason == .nothingSold)

        let syncing = ItemListViewModel(modelContext: context, syncMonitor: importingMonitor())
        syncing.show(.sold)
        #expect(syncing.emptyReason == .stillSyncing)

        // A stale query over a side with nothing sold at all is still
        // `.nothingSold`: `reason(...)`'s `totalCount` guard outranks it, so
        // "no matches for that" is never said of an empty side.
        let stale = ItemListViewModel(modelContext: context)
        stale.show(.sold)
        stale.searchText = "zzz"
        stale.load()
        #expect(stale.emptyReason == .nothingSold)

        insertSold("Gone", category: "Music/Guitars", soldAt: 1_000, forCents: 100, into: context)
        try context.save()
        settled.load()
        syncing.load()
        #expect(settled.emptyReason == nil)
        #expect(syncing.emptyReason == nil, "a side with rows on it is not an empty state")

        settled.searchText = "zzz"
        settled.load()
        #expect(settled.emptyReason == .searchMatchedNothing(query: "zzz"))

        settled.searchText = ""
        settled.categoryFilter = "Photography"
        settled.load()
        #expect(settled.emptyReason == .categoryMatchedNothing)

        // The query the person typed a second ago keeps its answer mid-import,
        // exactly as it does on the Owned side.
        syncing.searchText = "zzz"
        syncing.load()
        #expect(syncing.emptyReason == .searchMatchedNothing(query: "zzz"))
    }

    /// Spec Decision 12, and the Owned side's own precedence around it: an
    /// Owned side emptied by *selling* says so, an app that has never held
    /// anything still gets the first-launch case, and mid-import neither
    /// claim is made at all.
    ///
    /// Mutations: drop the `!soldItems.isEmpty` check in `ownedEmptyReason`
    /// → the first expectation reads `.nothingAdded` → red; map to
    /// `.everythingSold` before `reason(...)` weighs `stillSyncing` → the
    /// third reads `.everythingSold` → red.
    @Test func theEmptiedOwnedSideSaysEverythingSold() throws {
        let context = try makeInMemoryContext()
        insertSold("Gone", soldAt: 1_000, forCents: 100, into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.load()
        #expect(
            viewModel.emptyReason == .everythingSold,
            "an Owned side emptied by selling still reads as a first launch"
        )
        #expect(viewModel.emptyReason != .nothingSold, "the Sold side's case leaked across")

        let empty = ItemListViewModel(modelContext: try makeInMemoryContext())
        empty.load()
        #expect(
            empty.emptyReason == .nothingAdded,
            "a collection that has never held anything is still a first launch"
        )

        let syncing = ItemListViewModel(modelContext: context, syncMonitor: importingMonitor())
        syncing.load()
        #expect(
            syncing.emptyReason == .stillSyncing,
            "the sold half is here but the owned half may still be arriving — `stillSyncing` still wins"
        )
    }

    /// G25: the Everything-sold guard weighs `soldTotalCount`, not
    /// `soldItems.count` — which since 014 is the *narrowed* sold half. A
    /// no-match query left behind on the Sold side must not turn an emptied
    /// Owned side back into a first launch; that is the hidden side leaking
    /// into the visible one that Decision 4 forbids.
    ///
    /// Mutation: have the guard read `!soldItems.isEmpty` again → the first
    /// expectation reads `.nothingAdded` → red.
    @Test func theEmptiedOwnedSideStillSaysEverythingSoldWithANoMatchQueryLeftOnSold() throws {
        let context = try makeInMemoryContext()
        insertSold("Gone", soldAt: 1_000, forCents: 100, into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.show(.sold)
        viewModel.searchText = "zzz"
        viewModel.load()
        try #require(viewModel.soldItems.isEmpty, "the Sold side is narrowed to nothing")

        viewModel.show(.owned)
        #expect(
            viewModel.emptyReason == .everythingSold,
            "a query left on the hidden side changed what the visible one says"
        )

        let neverSold = ItemListViewModel(modelContext: try makeInMemoryContext())
        neverSold.load()
        #expect(neverSold.emptyReason == .nothingAdded, "and nothing ever sold is still a first launch")
    }

    /// The mapping is the `.nothingAdded` case's alone: a narrowed-to-nothing
    /// Owned side keeps its filter copy even with sales on the other side
    /// (plan §4).
    @Test func aNarrowedOwnedSideKeepsItsFilterCopyWithSalesPresent() throws {
        let context = try makeInMemoryContext()
        insertItem("Kept", category: "Music/Guitars", into: context)
        insertSold("Gone", soldAt: 1_000, forCents: 100, into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.searchText = "hasselblad"
        viewModel.load()

        #expect(viewModel.emptyReason == .searchMatchedNothing(query: "hasselblad"))
    }

    /// Dragging is the Owned side's alone: the Sold side is ordered by the
    /// data (plan Q9) and has no manual order to rearrange.
    @Test func reorderingIsRefusedOnTheSoldSide() throws {
        let context = try makeInMemoryContext()
        insertItem("Kept", into: context)
        insertSold("Gone", soldAt: 1_000, forCents: 100, into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.sortOrder = .custom
        viewModel.load()
        try #require(viewModel.canReorder)

        viewModel.show(.sold)
        #expect(!viewModel.canReorder)

        viewModel.show(.owned)
        #expect(viewModel.canReorder, "coming back restores it — the sort survives the trip")
    }

    /// The Sold side's swipe deletes through the same one path (P16), which
    /// is what keeps `DeletionGuardTests`' structural rule true of it.
    /// Refetched on a second context, so an unsaved delete can't pass.
    @Test func deletingWorksOnASoldItemToo() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        insertItem("Kept", into: context)
        let gone = insertSold("Gone", soldAt: 1_000, forCents: 100, into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.show(.sold)
        try #require(viewModel.soldItems.map(\.name) == ["Gone"])

        viewModel.delete(id: gone.id)

        #expect(viewModel.soldItems.isEmpty)
        #expect(viewModel.items.map(\.name) == ["Kept"], "the Owned side reloaded with it")
        let fresh = ModelContext(container)
        #expect(try fresh.fetch(FetchDescriptor<Item>()).map(\.name) == ["Kept"])
    }
}

@Suite("ItemListViewModel — changing side")
struct ItemListViewModelShowSideTests {
    /// G4, Owned → Sold → Owned: the Owned side's four values — chip, query,
    /// un-valued and a non-default sort — survive a visit to the Sold side and
    /// are still in force on the rows when it comes back (014 Decision 4,
    /// replacing 006 Q15's clearing). While Sold is up, none of them is
    /// readable through the controls' own property names: the hidden side
    /// never leaks into the visible one.
    ///
    /// Mutations, both run: restore the three clears in `show(_:)` → the four
    /// values read back empty → red; give both sides one shared `Narrowing`
    /// → the Sold side opens under "Leica"/"Photography" and `soldItems`
    /// empties → red.
    @Test func theOwnedSideKeepsItsNarrowingWhileTheSoldSideIsVisited() throws {
        let context = try makeInMemoryContext()
        insertItem("Leica M6", category: "Photography/Cameras", valueCents: nil, purchasedAt: 200, into: context)
        insertItem("Telecaster", category: "Music/Guitars", valueCents: 120_00, purchasedAt: 100, into: context)
        insertSold("Summicron 35", category: "Photography/Lenses", soldAt: 2_000, forCents: 100, into: context)
        insertSold("Jazzmaster", category: "Music/Guitars", soldAt: 1_000, forCents: 100, into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.categoryFilter = "Photography"
        viewModel.searchText = "Leica"
        viewModel.showsOnlyUnvalued = true
        viewModel.sortOrder = .currentValueAscending
        viewModel.load()
        try #require(viewModel.items.map(\.name) == ["Leica M6"])

        viewModel.show(.sold)

        #expect(viewModel.side == .sold)
        #expect(viewModel.categoryFilter.isEmpty, "Owned's chip is visible on the Sold side")
        #expect(viewModel.searchText.isEmpty, "Owned's query is visible on the Sold side")
        #expect(!viewModel.showsOnlyUnvalued)
        #expect(viewModel.soldSortOrder == .soldDate, "the Sold side opens on its own default")
        #expect(
            viewModel.soldItems.map(\.name) == ["Summicron 35", "Jazzmaster"],
            "the Sold side is narrowed by its own (clean) narrowing, not by Owned's"
        )

        viewModel.show(.owned)

        #expect(viewModel.categoryFilter == "Photography")
        #expect(viewModel.searchText == "Leica")
        #expect(viewModel.showsOnlyUnvalued)
        #expect(viewModel.sortOrder == .currentValueAscending)
        #expect(viewModel.items.map(\.name) == ["Leica M6"], "and the rows are narrowed by them again")
    }

    /// G4, the other direction: the Sold side's three values — chip, query and
    /// its own sort — survive a visit to the Owned side, and while Owned is up
    /// none of them narrows anything there.
    ///
    /// Mutations, both run: restore the three clears in `show(_:)` → the Sold
    /// values read back empty → red; one shared `Narrowing` → the Owned side
    /// opens under "Music"/"jazz" and `items` empties → red.
    @Test func theSoldSideKeepsItsNarrowingWhileTheOwnedSideIsVisited() throws {
        let context = try makeInMemoryContext()
        insertItem("Leica M6", category: "Photography/Cameras", purchasedAt: 200, into: context)
        insertItem("Telecaster", category: "Music/Guitars", purchasedAt: 100, into: context)
        insertSold("Summicron 35", category: "Photography/Lenses", soldAt: 2_000, forCents: 100, into: context)
        insertSold("Jazzmaster", category: "Music/Guitars", soldAt: 1_000, forCents: 100, into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.show(.sold)
        viewModel.categoryFilter = "Music"
        viewModel.searchText = "jazz"
        viewModel.soldSortOrder = .salePriceAscending
        viewModel.load()
        try #require(viewModel.soldItems.map(\.name) == ["Jazzmaster"])

        viewModel.show(.owned)

        #expect(viewModel.categoryFilter.isEmpty, "the Sold side's chip is visible on Owned")
        #expect(viewModel.searchText.isEmpty, "the Sold side's query is visible on Owned")
        #expect(viewModel.sortOrder == .purchaseDate, "Owned's own Sort By is untouched")
        #expect(
            viewModel.items.map(\.name) == ["Leica M6", "Telecaster"],
            "the Owned rows are narrowed by Owned's (clean) narrowing"
        )

        viewModel.show(.sold)

        #expect(viewModel.categoryFilter == "Music")
        #expect(viewModel.searchText == "jazz")
        #expect(viewModel.soldSortOrder == .salePriceAscending)
        #expect(viewModel.soldItems.map(\.name) == ["Jazzmaster"], "and the sold rows are narrowed by them again")
    }

    /// G6, plan Q2: un-valued is Owned-only *structurally*. A write while the
    /// Sold side is on screen is refused — the Sold copy can never hold
    /// `true`, so the shared chip row never renders the chip there — and
    /// Owned's own copy is untouched by the attempt.
    ///
    /// Mutations, both run: drop the guard so the setter writes through
    /// `narrowing` → the read after the write on Sold is `true` → red; drop
    /// the guard leaving the write on `ownedNarrowing` → the `false` written
    /// on Sold lands on Owned and the last expectation → red.
    @Test func theUnvaluedFilterIsRefusedWhileTheSoldSideIsOnScreen() throws {
        let context = try makeInMemoryContext()
        insertItem("Leica M6", valueCents: nil, into: context)
        insertItem("Telecaster", valueCents: 120_00, into: context)
        insertSold("Jazzmaster", valueCents: nil, soldAt: 1_000, forCents: 100, into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.showsOnlyUnvalued = true
        viewModel.load()
        try #require(viewModel.items.map(\.name) == ["Leica M6"])

        viewModel.show(.sold)
        viewModel.showsOnlyUnvalued = true
        #expect(!viewModel.showsOnlyUnvalued, "the Sold side has no un-valued filter to turn on")

        viewModel.showsOnlyUnvalued = false
        viewModel.load()
        #expect(viewModel.soldItems.map(\.name) == ["Jazzmaster"], "neither write narrowed the sold rows")

        viewModel.show(.owned)
        #expect(viewModel.showsOnlyUnvalued, "Owned's own copy survived both attempts")
        #expect(viewModel.items.map(\.name) == ["Leica M6"])
    }

    /// G33's third case: asking for the side already on screen is not a
    /// change, so it leaves the narrowing alone — which is what lets the
    /// router's `.category` request call `show(.owned)` first and then write
    /// the filter it came to set.
    @Test func askingForTheSideAlreadyOnScreenLeavesTheFilterAlone() throws {
        let context = try makeInMemoryContext()
        insertItem("Leica M6", category: "Photography/Cameras", into: context)
        insertItem("Telecaster", category: "Music/Guitars", into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.categoryFilter = "Photography"
        viewModel.searchText = "Leica"
        viewModel.showsOnlyUnvalued = false

        viewModel.show(.owned)

        #expect(viewModel.categoryFilter == "Photography")
        #expect(viewModel.searchText == "Leica")
        #expect(viewModel.items.map(\.name) == ["Leica M6"], "and it reloaded under that filter")
    }

    /// The side is a plain launch-time default (006 plan Q4): the tab opens on
    /// Owned however the last visit ended, because nothing stores it.
    ///
    /// G5 extends that to the per-side state 014 adds: nothing about either
    /// side's narrowing or sort is stored either, so a fresh view model starts
    /// clean on *both* sides — Owned on "Date", Sold on "Date sold" (P8).
    @Test func aFreshViewModelOpensOnOwned() throws {
        let context = try makeInMemoryContext()
        insertSold("Gone", category: "Music/Guitars", soldAt: 1_000, forCents: 100, into: context)
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context)
        viewModel.show(.sold)
        viewModel.categoryFilter = "Music"
        viewModel.searchText = "gone"
        viewModel.soldSortOrder = .name
        viewModel.sortOrder = .currentValue
        try #require(viewModel.side == .sold)

        let fresh = ItemListViewModel(modelContext: context)
        #expect(fresh.side == .owned)
        #expect(fresh.categoryFilter.isEmpty)
        #expect(fresh.searchText.isEmpty)
        #expect(!fresh.showsOnlyUnvalued)
        #expect(fresh.sortOrder == .purchaseDate)
        #expect(fresh.visibleSortLabel == "Date")

        fresh.show(.sold)
        #expect(fresh.categoryFilter.isEmpty, "the Sold side starts clean too")
        #expect(fresh.searchText.isEmpty)
        #expect(!fresh.showsOnlyUnvalued)
        #expect(fresh.soldSortOrder == .soldDate)
        #expect(fresh.visibleSortLabel == "Date sold")
    }
}

@Suite("ItemListViewModel — the CSV's two halves")
struct ItemListViewModelSoldExportTests {
    /// G15: the CSV is the Owned side's visible rows, in visible order, then
    /// the sold rows that pass the *same* narrowing, in Sold-side order — so
    /// a visible chip narrows both halves and the coverage label stays true.
    ///
    /// Mutation: skip the narrowing on the sold half (`soldItems` in place of
    /// `exportableSoldItems`) → the filtered CSV grows the Jazzmaster → red.
    @Test func aVisibleFilterNarrowsTheSoldHalfOfTheCSVToo() async throws {
        let context = try makeInMemoryContext()
        insertItem("Leica M6", category: "Photography/Cameras", purchasedAt: 200, into: context)
        insertItem("Telecaster", category: "Music/Guitars", purchasedAt: 100, into: context)
        insertSold("Summicron 35", category: "Photography/Lenses", soldAt: 2_000, forCents: 100, into: context)
        insertSold("Jazzmaster", category: "Music/Guitars", soldAt: 1_000, forCents: 100, into: context)
        try context.save()

        let spy = ExportServiceSpy()
        let viewModel = ItemListViewModel(modelContext: context, exportService: spy)
        viewModel.categoryFilter = "Photography"
        viewModel.load()
        await viewModel.exportCSV(scope: .both)

        let filtered = try #require(spy.tables.first)
        #expect(filtered.headers == ExportSchema.itemHeaderRow)
        #expect(filtered.rows.map { $0[0] } == ["Leica M6", "Summicron 35"])
        #expect(viewModel.exportCoverageLabel == "Category: Photography")

        // Unfiltered: every owned row in visible order, then every sold row.
        viewModel.categoryFilter = ""
        viewModel.load()
        await viewModel.exportCSV(scope: .both)
        let whole = try #require(spy.tables.last)
        #expect(whole.rows.map { $0[0] } == ["Leica M6", "Telecaster", "Summicron 35", "Jazzmaster"])
    }

    /// A search narrows both halves the same way a chip does — the second of
    /// the three filters `narrowed(_:)` shares between the sides.
    @Test func aQueryNarrowsBothHalvesToo() async throws {
        let context = try makeInMemoryContext()
        insertItem("Leica M6", into: context)
        insertItem("Telecaster", into: context)
        insertSold("Leica Summicron", soldAt: 2_000, forCents: 100, into: context)
        insertSold("Jazzmaster", soldAt: 1_000, forCents: 100, into: context)
        try context.save()

        let spy = ExportServiceSpy()
        let viewModel = ItemListViewModel(modelContext: context, exportService: spy)
        viewModel.searchText = "leica"
        viewModel.load()
        await viewModel.exportCSV(scope: .both)

        let table = try #require(spy.tables.first)
        #expect(table.rows.map { $0[0] } == ["Leica M6", "Leica Summicron"])
    }

    /// G16's list half: the PDF is the owned collection only, entries and
    /// cover alike, so its figures are the Dashboard's collection figures
    /// (criterion 14) rather than a mix of what is owned and what was sold.
    ///
    /// Mutations, both run: build the entries from `items +
    /// exportableSoldItems` → the entries read the sold item → red; count the
    /// sold half into the cover → `itemCount` reads 2 and paid grows → red.
    @Test func thePDFLeavesSoldItemsOutOfItsEntriesAndItsCover() async throws {
        let context = try makeInMemoryContext()
        insertItem("Kept", priceCents: 100_00, valueCents: 150_00, into: context)
        insertSold("Gone", priceCents: 50_00, valueCents: nil, soldAt: 1_000, forCents: 75_00, into: context)
        try context.save()

        let spy = ExportServiceSpy()
        let viewModel = ItemListViewModel(modelContext: context, exportService: spy)
        viewModel.load()
        await viewModel.exportPDF(scope: .owned)

        let document = try #require(spy.documents.first)
        #expect(document.entries.map(\.name) == ["Kept"])
        #expect(document.cover.itemCount == 1)
        switch document.cover.totals {
        case let .items(value, paid, unvalued):
            #expect((value, paid, unvalued) == (150_00, 100_00, 0))
        case .wishlist, .sold:
            Issue.record("the items document carries another document's totals")
        }
    }

    /// G36, rewritten at 014/T009d from `anAllSoldCollectionCanExportACSVButNotAPDF`:
    /// the split gate 006's plan Q5 pinned is gone, because the PDF is no
    /// longer the owned collection alone (014 P13/P14). An all-sold
    /// collection has both menu rows enabled — each opens the chooser, and
    /// two of its three scopes have a file — and it is the **Owned scope
    /// alone** that is disabled and stages nothing.
    ///
    /// Mutations, both run: `canExportPDF` reading the owned half → the menu
    /// row hides a sold document worth writing → red; the `.owned` PDF
    /// staging anyway → the empty document arrives → red.
    @Test func anAllSoldCollectionOffersBothFormatsWithTheOwnedScopeDisabled() async throws {
        let context = try makeInMemoryContext()
        insertSold("Gone", priceCents: 40_00, soldAt: 1_000, forCents: 100_00, into: context)
        try context.save()

        let spy = ExportServiceSpy()
        let viewModel = ItemListViewModel(modelContext: context, exportService: spy)
        viewModel.load()

        #expect(viewModel.canExportCSV)
        #expect(viewModel.canExportPDF, "the sold half is a PDF worth writing")
        #expect(!viewModel.canExport(.owned), "nothing is owned")
        #expect(viewModel.canExport(.sold))
        #expect(viewModel.canExport(.both))

        await viewModel.exportCSV(scope: .both)
        await viewModel.exportPDF(scope: .owned)

        #expect(spy.tables.map { $0.rows.map { $0[0] } } == [["Gone"]])
        #expect(spy.documents.isEmpty, "the disabled scope's intent stages nothing")

        // And the scope that does have rows produces the sold document.
        await viewModel.exportPDF(scope: .sold)
        let document = try #require(spy.documents.first)
        #expect(document.cover.title == ItemListViewModel.soldDocumentTitle)
        #expect(document.entries.map(\.name) == ["Gone"])
    }

    /// The other end of the gate: a narrowing that excludes both halves
    /// disables the CSV row, so an empty file is still never produced
    /// (criterion 2).
    @Test func aFilterThatExcludesBothHalvesDisablesTheCSVToo() async throws {
        let context = try makeInMemoryContext()
        insertItem("Telecaster", category: "Music/Guitars", into: context)
        insertSold("Jazzmaster", category: "Music/Guitars", soldAt: 1_000, forCents: 100, into: context)
        try context.save()

        let spy = ExportServiceSpy()
        let viewModel = ItemListViewModel(modelContext: context, exportService: spy)
        viewModel.categoryFilter = "Photography"
        viewModel.load()

        #expect(!viewModel.canExportCSV)
        #expect(!viewModel.canExportPDF)

        await viewModel.exportCSV(scope: .both)
        #expect(spy.tables.isEmpty)
    }

    // MARK: - 014/T004: the file follows the side on screen

    /// G11: a CSV exported from the Sold side carries the owned *and* the
    /// sold rows that pass the **Sold** side's chip, and the Owned side's own
    /// kept chip and query play no part (P11) — a file is never narrowed by
    /// something not on screen. The owned half arrives in Custom order, where
    /// no owned row is visible to have a visible order (plan R1).
    ///
    /// Mutation: narrow the owned half by `ownedNarrowing` (or hand the
    /// export `items`, which is that same narrowing) → the file reads
    /// ["Telecaster"] instead → red.
    @Test func aCSVFromTheSoldSideFollowsTheSoldChipAndNotTheOwnedOne() async throws {
        let context = try makeInMemoryContext()
        // Manual positions run against the names and the purchase dates, so a
        // name sort or the Owned side's Date sort fails the owned half.
        insertItem("Leica M6", category: "Photography/Cameras", purchasedAt: 300, order: 1, into: context)
        insertItem("Summilux", category: "Photography/Lenses", purchasedAt: 100, order: 0, into: context)
        insertItem("Telecaster", category: "Music/Guitars", purchasedAt: 200, order: 2, into: context)
        insertSold("Summicron 35", category: "Photography/Lenses", soldAt: 2_000, forCents: 100, into: context)
        insertSold("Noctilux", category: "Photography/Lenses", soldAt: 3_000, forCents: 100, into: context)
        insertSold("Jazzmaster", category: "Music/Guitars", soldAt: 1_000, forCents: 100, into: context)
        try context.save()

        let spy = ExportServiceSpy()
        let viewModel = ItemListViewModel(modelContext: context, exportService: spy)
        // The Owned side keeps a narrowing of its own while the Sold side is
        // on screen (014 Decision 4) — this is the one the file must ignore.
        viewModel.categoryFilter = "Music"
        viewModel.searchText = "tele"
        viewModel.show(.sold)
        viewModel.categoryFilter = "Photography"
        viewModel.load()
        await viewModel.exportCSV(scope: .both)

        let table = try #require(spy.tables.first)
        #expect(table.headers == ExportSchema.itemHeaderRow)
        #expect(table.rows.map { $0[0] } == ["Summilux", "Leica M6", "Noctilux", "Summicron 35"])
        #expect(viewModel.exportCoverageLabel == "Category: Photography")
    }

    /// G12: the mirror image — from the Owned side, a query the Sold side is
    /// still holding narrows nothing. `006`'s guards fix the Owned side's own
    /// behaviour; this one fixes that 014's second narrowing didn't leak into
    /// it.
    ///
    /// Mutation: narrow either half by `soldNarrowing` → the sold half loses
    /// the Jazzmaster (and the owned half the Telecaster) → red.
    @Test func aCSVFromTheOwnedSideIgnoresTheSoldSidesKeptQuery() async throws {
        let context = try makeInMemoryContext()
        insertItem("Leica M6", purchasedAt: 200, into: context)
        insertItem("Telecaster", purchasedAt: 100, into: context)
        insertSold("Leica Summicron", soldAt: 2_000, forCents: 100, into: context)
        insertSold("Jazzmaster", soldAt: 1_000, forCents: 100, into: context)
        try context.save()

        let spy = ExportServiceSpy()
        let viewModel = ItemListViewModel(modelContext: context, exportService: spy)
        viewModel.show(.sold)
        viewModel.searchText = "leica"
        viewModel.show(.owned)
        viewModel.load()
        await viewModel.exportCSV(scope: .both)

        let table = try #require(spy.tables.first)
        #expect(table.rows.map { $0[0] } == ["Leica M6", "Telecaster", "Leica Summicron", "Jazzmaster"])
        #expect(viewModel.exportCoverageLabel == "All items")
    }

    /// G13: the Sold side's *sort* is a reading aid, not the record's order
    /// (P10). Whatever the side is showing, the file's sold rows are in
    /// Date-sold order — which is what keeps `013`'s byte-identity with
    /// Settings' CSV true.
    ///
    /// Mutation: write `soldItems` into the file, or sort the sold half with
    /// `isInSoldOrder` (the side's current selection) instead of
    /// `areInSoldOrder` → the file reads price-ascending → red.
    @Test func theCSVsSoldHalfIsDateSoldOrderWhateverTheSideIsShowing() async throws {
        let context = try makeInMemoryContext()
        insertItem("Kept", into: context)
        insertSold("Amp", soldAt: 1_000, forCents: 900_00, into: context)
        insertSold("Cab", soldAt: 2_000, forCents: 100_00, into: context)
        insertSold("Pedal", soldAt: 3_000, forCents: 500_00, into: context)
        try context.save()

        let spy = ExportServiceSpy()
        let viewModel = ItemListViewModel(modelContext: context, exportService: spy)
        viewModel.show(.sold)
        viewModel.soldSortOrder = .salePriceAscending
        viewModel.load()

        // The side really is showing the other order — without this the
        // equality below could be two orders that happen to agree.
        try #require(viewModel.soldItems.map(\.name) == ["Cab", "Pedal", "Amp"])

        await viewModel.exportCSV(scope: .both)
        let table = try #require(spy.tables.first)
        #expect(table.rows.map { $0[0] } == ["Kept", "Pedal", "Cab", "Amp"])
    }

    /// G15: the PDF follows the on-screen side's narrowing too (plan R2) —
    /// the owned rows that pass the **Sold** side's chip, a cover counted and
    /// totalled over those same rows, and a coverage label that names the chip
    /// actually on screen. The alternative would be a cover that lies.
    ///
    /// Mutation: build the entries or the cover from `items` → the document
    /// lists the Telecaster and counts 1 → red; read the label from the side
    /// that isn't on screen → "Category: Music" → red.
    @Test func thePDFFromANarrowedSoldSideCoversTheOwnedRowsThatPassIt() async throws {
        let context = try makeInMemoryContext()
        insertItem(
            "Leica M6", category: "Photography/Cameras",
            priceCents: 100_00, valueCents: 150_00, purchasedAt: 300, order: 1, into: context
        )
        insertItem(
            "Summilux", category: "Photography/Lenses",
            priceCents: 40_00, valueCents: nil, purchasedAt: 100, order: 0, into: context
        )
        insertItem(
            "Telecaster", category: "Music/Guitars",
            priceCents: 20_00, valueCents: 30_00, purchasedAt: 200, order: 2, into: context
        )
        insertSold("Jazzmaster", category: "Music/Guitars", soldAt: 1_000, forCents: 100, into: context)
        try context.save()

        let spy = ExportServiceSpy()
        let viewModel = ItemListViewModel(modelContext: context, exportService: spy)
        viewModel.categoryFilter = "Music"
        viewModel.show(.sold)
        viewModel.categoryFilter = "Photography"
        viewModel.load()
        await viewModel.exportPDF(scope: .owned)

        let document = try #require(spy.documents.first)
        #expect(document.entries.map(\.name) == ["Summilux", "Leica M6"])
        #expect(document.cover.itemCount == 2)
        #expect(document.cover.coverageLabel == "Category: Photography")
        switch document.cover.totals {
        case let .items(value, paid, unvalued):
            #expect((value, paid, unvalued) == (150_00, 140_00, 1))
        case .wishlist, .sold:
            Issue.record("the items document carries another document's totals")
        }
    }

    /// G16, rewritten at 014/T009d from
    /// `aSoldChipNoOwnedRowIsInKeepsTheCSVAndDisablesThePDF`: the gates still
    /// read the rows the file would carry rather than the rows on screen, but
    /// what a Sold-side chip no owned row is in now disables is the **Owned
    /// scope alone** — both menu rows stay enabled, because the sold rows in
    /// that chip are a CSV *and* a PDF worth writing (014 P13/P14).
    ///
    /// Mutation: gate `canExport(.owned)` on `!items.isEmpty` → the owned half
    /// the screen isn't showing enables a document with no rows in it → red.
    @Test func aSoldChipNoOwnedRowIsInDisablesTheOwnedScopeAlone() async throws {
        let context = try makeInMemoryContext()
        insertItem("Telecaster", category: "Music/Guitars", into: context)
        insertSold("Leica M6", category: "Photography/Cameras", soldAt: 1_000, forCents: 100, into: context)
        try context.save()

        let spy = ExportServiceSpy()
        let viewModel = ItemListViewModel(modelContext: context, exportService: spy)
        viewModel.show(.sold)
        viewModel.categoryFilter = "Photography"
        viewModel.load()

        // The Owned side really does hold a row the Owned scope must not
        // count — it is the chip, not an empty collection, that empties it.
        try #require(viewModel.items.map(\.name) == ["Telecaster"])

        #expect(viewModel.canExportCSV)
        #expect(viewModel.canExportPDF, "the sold rows in the chip are a PDF worth writing")
        #expect(!viewModel.canExport(.owned), "no owned row is in the chip")
        #expect(viewModel.canExport(.sold))

        await viewModel.exportCSV(scope: .both)
        await viewModel.exportPDF(scope: .owned)

        #expect(spy.tables.map { $0.rows.map { $0[0] } } == [["Leica M6"]])
        #expect(spy.documents.isEmpty, "the disabled scope's intent stages nothing")
    }

    /// G16's other term: a Sold-side chip that matches nothing on *either*
    /// half disables the CSV too — even though the hidden Owned side is
    /// unnarrowed and has rows of its own. `006`'s
    /// `aFilterThatExcludesBothHalvesDisablesTheCSVToo` only ever asked this
    /// of the Owned side, where the gate's owned term and `items` are the
    /// same thing; from the Sold side they are not, and an empty file would
    /// be produced (criterion 2).
    ///
    /// Mutation: gate the CSV on `!items.isEmpty` → the Owned side's hidden
    /// rows enable a file the chip excludes → red.
    @Test func aSoldChipMatchingNeitherHalfDisablesTheCSVFromTheSoldSide() async throws {
        let context = try makeInMemoryContext()
        insertItem("Telecaster", category: "Music/Guitars", into: context)
        insertSold("Leica M6", category: "Photography/Cameras", soldAt: 1_000, forCents: 100, into: context)
        try context.save()

        let spy = ExportServiceSpy()
        let viewModel = ItemListViewModel(modelContext: context, exportService: spy)
        viewModel.show(.sold)
        viewModel.categoryFilter = "Audio"
        viewModel.load()

        // The Owned side really does have a row the gate must not count.
        try #require(viewModel.items.map(\.name) == ["Telecaster"])

        #expect(!viewModel.canExportCSV)
        #expect(!viewModel.canExportPDF)
        // G28: and no scope under the chooser has rows either — the menu row
        // that opens it is disabled precisely because all three are. The
        // Owned scope is the one `items` would get wrong here.
        #expect(!viewModel.canExport(.owned))
        #expect(!viewModel.canExport(.sold))
        #expect(!viewModel.canExport(.both))

        await viewModel.exportCSV(scope: .both)
        await viewModel.exportPDF(scope: .owned)
        #expect(spy.tables.isEmpty)
        #expect(spy.documents.isEmpty)
    }

    // MARK: - 014/T009b: the export scope (Decision 7)

    /// G26: the chooser's three scopes and the words on them, pinned by
    /// literal and in menu order (014 P12, plan Q14) — `allCases` *is* the
    /// menu, so a reordered enum is a reordered surface and a reworded label
    /// is a reworded row.
    @Test func theExportScopesReadOwnedSoldBothInMenuOrder() {
        #expect(ItemListViewModel.ExportScope.allCases == [.owned, .sold, .both])
        #expect(
            ItemListViewModel.ExportScope.allCases.map(\.label)
                == ["Owned items", "Sold items", "Owned and sold"]
        )
    }

    /// G27: the three scopes partition the record the side on screen covers.
    /// From a Sold side under a chip: `.owned` is the owned rows that pass, in
    /// Custom order (plan R1); `.sold` is the sold rows that pass, in
    /// Date-sold order whatever the side is sorted by (P10); `.both` is the
    /// first then the second, which is the file 011 and 013 already pinned.
    ///
    /// The fixture makes each wrong answer visibly wrong: the Owned side
    /// holds a chip and query of its own (so `items` is one different row),
    /// and the Sold side is showing `Price ↑` (so `soldItems` is the other
    /// order).
    ///
    /// Mutations, all three run: `.owned` reading `items` → the file reads
    /// ["Telecaster"] → red; `.sold` reading `soldItems` → price-ascending →
    /// red; `.both` sold-first → red.
    @Test func theThreeScopesPartitionTheRecordFromANarrowedSoldSide() async throws {
        let context = try makeInMemoryContext()
        // Manual positions run against the names and the purchase dates, so a
        // name sort or the Owned side's Date sort fails the owned half.
        insertItem("Leica M6", category: "Photography/Cameras", purchasedAt: 300, order: 1, into: context)
        insertItem("Summilux", category: "Photography/Lenses", purchasedAt: 100, order: 0, into: context)
        insertItem("Telecaster", category: "Music/Guitars", purchasedAt: 200, order: 2, into: context)
        insertSold(
            "Summicron 35", category: "Photography/Lenses",
            soldAt: 2_000, forCents: 100_00, into: context
        )
        insertSold(
            "Noctilux", category: "Photography/Lenses",
            soldAt: 3_000, forCents: 900_00, into: context
        )
        insertSold("Jazzmaster", category: "Music/Guitars", soldAt: 1_000, forCents: 500_00, into: context)
        try context.save()

        let spy = ExportServiceSpy()
        let viewModel = ItemListViewModel(modelContext: context, exportService: spy)
        // The Owned side keeps a narrowing of its own while the Sold side is
        // on screen (014 Decision 4) — the one no scope may follow.
        viewModel.categoryFilter = "Music"
        viewModel.searchText = "tele"
        viewModel.show(.sold)
        viewModel.categoryFilter = "Photography"
        viewModel.soldSortOrder = .salePriceAscending
        viewModel.load()

        // Both wrong sources really are on screen holding something else —
        // without these the equalities below could be orders that agree.
        try #require(viewModel.items.map(\.name) == ["Telecaster"])
        try #require(viewModel.soldItems.map(\.name) == ["Summicron 35", "Noctilux"])

        await viewModel.exportCSV(scope: .owned)
        await viewModel.exportCSV(scope: .sold)
        await viewModel.exportCSV(scope: .both)

        let owned = ["Summilux", "Leica M6"]
        let sold = ["Noctilux", "Summicron 35"]
        #expect(spy.tables.map { $0.rows.map { $0[0] } } == [owned, sold, owned + sold])
        // 021/G11 (criterion 18): every scope's file is headed by the starred
        // row, and each row ends in its own item's code. Mutations:
        // `init(item:)` dropping `troveID` → every scope's codes red;
        // `itemsTable` on `itemHeaders` → every scope's header red.
        let ids = Dictionary(uniqueKeysWithValues: try context.fetch(FetchDescriptor<Item>()).map {
            ($0.name, $0.id.uuidString)
        })
        #expect(Set(ids.values).count == 6)
        for (scope, table) in zip(["owned", "sold", "both"], spy.tables) {
            #expect(table.headers == ExportSchema.itemHeaderRow, "\(scope)")
            #expect(table.rows.map(\.last) == table.rows.map { ids[$0[0]] }, "\(scope)")
        }
        #expect(viewModel.exportCoverageLabel == "Category: Photography")
    }

    /// G28: each scope is gated on the rows it would actually carry, so a
    /// chooser row is offered only when there is a file behind it (criterion
    /// 2: an empty file is never produced) — and the intent behind a
    /// disabled row guards itself, the way `exportPDF` always has.
    @Test func eachScopeIsGatedOnTheRowsItWouldCarry() async throws {
        let soldOnly = try makeInMemoryContext()
        insertSold("Gone", soldAt: 1_000, forCents: 100, into: soldOnly)
        try soldOnly.save()

        let soldSpy = ExportServiceSpy()
        let allSold = ItemListViewModel(modelContext: soldOnly, exportService: soldSpy)
        allSold.load()
        #expect(!allSold.canExport(.owned), "nothing is owned")
        #expect(allSold.canExport(.sold))
        #expect(allSold.canExport(.both))
        #expect(allSold.canExportCSV, "the menu row opens a chooser two of whose rows have files")

        await allSold.exportCSV(scope: .owned)
        #expect(soldSpy.tables.isEmpty, "the disabled scope's intent stages nothing")
        #expect(allSold.stagedExport == nil)

        let ownedOnly = try makeInMemoryContext()
        insertItem("Kept", into: ownedOnly)
        try ownedOnly.save()

        let ownedSpy = ExportServiceSpy()
        let allOwned = ItemListViewModel(modelContext: ownedOnly, exportService: ownedSpy)
        allOwned.load()
        #expect(allOwned.canExport(.owned))
        #expect(!allOwned.canExport(.sold), "nothing has been sold")
        #expect(allOwned.canExport(.both))

        await allOwned.exportCSV(scope: .sold)
        #expect(ownedSpy.tables.isEmpty)
        #expect(allOwned.stagedExport == nil)
    }

    /// G29: a sold-only file carries its own name (014 P15) — `exportFiles`
    /// writes one directory keyed by filename, so the sold document and the
    /// owned one cannot share `Trove-Items` — while `.owned` and `.both` keep
    /// the name Settings ships the very same document under.
    ///
    /// Mutation: swap the two arms of the filename choice → red on both ends.
    ///
    /// The *format* of the sold name is not re-asserted here against a
    /// `.now` of this test's own: `ExportTempFileTests.filenamesCarryTheLocalDay`
    /// already pins `Trove-Sold-Items-YYYY-MM-DD` for both extensions under a
    /// fixed date and zone, and a literal comparison built from a second
    /// clock reading fails on a midnight rollover between the two (T011
    /// sweep, S6). What is left is the claim this test is for — which scope
    /// gets which name — in the shape every other filename assertion in the
    /// suite uses: the view model's staged name against `ExportFilename`'s.
    @Test func onlyTheSoldOnlyCSVTakesTheSoldFilename() async throws {
        let context = try makeInMemoryContext()
        insertItem("Kept", into: context)
        insertSold("Gone", soldAt: 1_000, forCents: 100, into: context)
        try context.save()

        let spy = ExportServiceSpy()
        let viewModel = ItemListViewModel(modelContext: context, exportService: spy)
        viewModel.load()

        await viewModel.exportCSV(scope: .sold)
        let soldName = ExportFilename.soldItems(fileExtension: "csv")
        #expect(spy.filenames == [soldName])
        #expect(viewModel.stagedExport?.filenames == [soldName])

        await viewModel.exportCSV(scope: .owned)
        await viewModel.exportCSV(scope: .both)
        let itemsName = ExportFilename.items(fileExtension: "csv")
        #expect(Array(spy.filenames.dropFirst()) == [itemsName, itemsName])
        #expect(itemsName != soldName)
    }

    // MARK: - 014/T009d: the sold PDF (Decision 7, plan Q15/Q16)

    /// G33: the sold document from a narrowed Sold side — its entries are the
    /// sold rows that pass the chip, in Date-sold order whatever the side is
    /// sorted by (P10), and its cover is titled, labelled, counted and
    /// totalled over exactly those rows (P14). The fixture shows `Price ↑`,
    /// so the side on screen really is holding the other order.
    ///
    /// Mutations, all four run: entries from `soldItems` → price-ascending →
    /// red; cover over the unnarrowed `sold` half → count 3 and the
    /// Jazzmaster's figures → red; paid summed from `salePriceCents` →
    /// $1,000 in the TOTAL PAID slot → red, on the concrete cents *and* on
    /// the realised-less-paid relationship below, which is the one that still
    /// holds if the fixture's figures are ever rewritten (T010b/S4).
    @Test func theSoldPDFCoversTheSoldRowsThatPassTheChipInDateSoldOrder() async throws {
        let context = try makeInMemoryContext()
        insertItem("Telecaster", category: "Music/Guitars", into: context)
        let summicron = insertSold(
            "Summicron 35", category: "Photography/Lenses",
            priceCents: 300_00, soldAt: 2_000, forCents: 100_00, into: context
        )
        let noctilux = insertSold(
            "Noctilux", category: "Photography/Lenses",
            priceCents: 400_00, soldAt: 3_000, forCents: 900_00, into: context
        )
        insertSold(
            "Jazzmaster", category: "Music/Guitars",
            priceCents: 700_00, soldAt: 1_000, forCents: 500_00, into: context
        )
        try context.save()

        let spy = ExportServiceSpy()
        let viewModel = ItemListViewModel(modelContext: context, exportService: spy)
        viewModel.show(.sold)
        viewModel.categoryFilter = "Photography"
        viewModel.soldSortOrder = .salePriceAscending
        viewModel.load()

        // The side really is showing the other order — without this the
        // equality below could be two orders that happen to agree.
        try #require(viewModel.soldItems.map(\.name) == ["Summicron 35", "Noctilux"])

        await viewModel.exportPDF(scope: .sold)

        let document = try #require(spy.documents.first)
        #expect(document.entries.map(\.name) == ["Noctilux", "Summicron 35"])
        #expect(document.cover.title == "Sold Items")
        #expect(document.cover.title == ItemListViewModel.soldDocumentTitle)
        #expect(document.cover.coverageLabel == "Category: Photography")
        #expect(document.cover.itemCount == document.entries.count)
        #expect(document.cover.itemCount == 2)

        // The figures the app itself would sum over exactly those rows, and
        // the concrete cents — so a broken sum can't vouch for itself.
        let expected = SaleOutcome.totals(over: [noctilux, summicron])
        guard case .sold(let proceeds, let paid, let realised) = document.cover.totals else {
            Issue.record("the sold document carries another document's totals")
            return
        }
        #expect(proceeds == expected.proceedsCents)
        #expect(realised == expected.realisedDeltaCents)
        #expect((proceeds, paid, realised) == (1_000_00, 700_00, 300_00))
        // The cover's three figures come from two arithmetic sources —
        // proceeds and realised off `SaleOutcome.totals`, paid off
        // `figures(over:)` — so they agreeing is a claim, not a given. Pinned
        // as the relationship rather than left to the fixture's cents, which
        // satisfy it by coincidence: a paid summed over some other set of
        // rows fails here whatever the fixture's figures are.
        #expect(realised == proceeds - paid, "the cover's realised isn't its own proceeds less its own paid")
    }

    /// G34: over an unnarrowed Sold side the cover's three figures are the
    /// summary line's own — count, proceeds and realised straight off
    /// `soldTotals`, which is `SaleOutcome.totals` and the Dashboard card's
    /// sum (P14: "the Dashboard card's words for a sum").
    ///
    /// Mutation: sum the proceeds over `purchasePriceCents` → $1,050 against
    /// the card's $1,400 → red.
    @Test func theSoldCoverIsTheSoldSidesOwnTotals() async throws {
        let context = try makeInMemoryContext()
        insertItem("Kept", priceCents: 90_00, into: context)
        insertSold("Amp", priceCents: 600_00, soldAt: 1_000, forCents: 900_00, into: context)
        insertSold("Cab", priceCents: 450_00, soldAt: 2_000, forCents: 500_00, into: context)
        try context.save()

        let spy = ExportServiceSpy()
        let viewModel = ItemListViewModel(modelContext: context, exportService: spy)
        viewModel.show(.sold)
        viewModel.load()

        await viewModel.exportPDF(scope: .sold)

        let document = try #require(spy.documents.first)
        guard case .sold(let proceeds, let paid, let realised) = document.cover.totals else {
            Issue.record("the sold document carries another document's totals")
            return
        }
        #expect(document.cover.itemCount == viewModel.soldTotals.count)
        #expect(proceeds == viewModel.soldTotals.proceedsCents)
        #expect(realised == viewModel.soldTotals.realisedDeltaCents)
        #expect((document.cover.itemCount, proceeds, paid, realised) == (2, 1_400_00, 1_050_00, 350_00))
    }

    /// G35: "Owned and sold" as a PDF is the two documents in **one** share
    /// sheet, owned then sold (P13) — one `exportFiles` call, because two
    /// single calls would purge each other on the live service — under their
    /// two names, which is what stops one overwriting the other in the
    /// staging directory (P15). A half with no rows is left out, so the file
    /// set is never padded with an empty document (011 criterion 2).
    ///
    /// Mutations, all three run: stage each document in its own `exportFiles`
    /// call → `fileSets.count == 2` → red; keep the empty half → the
    /// nothing-sold and nothing-owned ends read two documents → red; append
    /// the sold document first → the order and the filenames → red.
    @Test func theBothPDFStagesOwnedThenSoldInOneFileSet() async throws {
        let context = try makeInMemoryContext()
        insertItem("Kept", priceCents: 100_00, valueCents: 150_00, into: context)
        insertSold("Gone", priceCents: 40_00, soldAt: 1_000, forCents: 100_00, into: context)
        try context.save()

        let spy = ExportServiceSpy()
        let viewModel = ItemListViewModel(modelContext: context, exportService: spy)
        viewModel.load()

        await viewModel.exportPDF(scope: .both)

        let ownedName = ExportFilename.items(fileExtension: "pdf")
        let soldName = ExportFilename.soldItems(fileExtension: "pdf")
        #expect(spy.fileSets.count == 1, "the pair must arrive in one call, or it purges itself")
        #expect(spy.fileSets.first?.count == 2)
        #expect(spy.documents.map(\.cover.title) == ["Owned Items", "Sold Items"])
        #expect(spy.documents.map { $0.entries.map(\.name) } == [["Kept"], ["Gone"]])
        #expect(spy.filenames == [ownedName, soldName])
        #expect(viewModel.stagedExport?.filenames == [ownedName, soldName])

        // Nothing sold: today's single owned document, under today's name.
        let ownedOnly = try makeInMemoryContext()
        insertItem("Kept", into: ownedOnly)
        try ownedOnly.save()

        let ownedSpy = ExportServiceSpy()
        let allOwned = ItemListViewModel(modelContext: ownedOnly, exportService: ownedSpy)
        allOwned.load()
        await allOwned.exportPDF(scope: .both)

        #expect(ownedSpy.fileSets.count == 1)
        #expect(ownedSpy.documents.map(\.cover.title) == ["Owned Items"])
        #expect(ownedSpy.filenames == [ownedName])
        #expect(allOwned.stagedExport?.filenames == [ownedName])

        // Nothing owned: the sold document alone, under the sold name.
        let soldOnly = try makeInMemoryContext()
        insertSold("Gone", soldAt: 1_000, forCents: 100_00, into: soldOnly)
        try soldOnly.save()

        let soldSpy = ExportServiceSpy()
        let allSold = ItemListViewModel(modelContext: soldOnly, exportService: soldSpy)
        allSold.load()
        await allSold.exportPDF(scope: .both)

        #expect(soldSpy.fileSets.count == 1)
        #expect(soldSpy.documents.map(\.cover.title) == ["Sold Items"])
        #expect(soldSpy.filenames == [soldName])
        #expect(allSold.stagedExport?.filenames == [soldName])
    }
}

// MARK: - 014: Mark as sold from the Owned side's swipe

@Suite("ItemListViewModel — Mark as sold from the swipe")
struct ItemListViewModelSwipeSaleTests {
    private let soldOn = Date(timeIntervalSince1970: 1_770_000_000)
    private let now = Date(timeIntervalSince1970: 1_780_000_000)

    /// G18: confirming the swipe's sheet records the four sale fields, points
    /// the sale at **no** plan (006 P5), empties the item's plan *selections*
    /// (006 P6), and moves the row from the Owned side to the Sold one.
    ///
    /// The stored half is refetched on a second `ModelContext` — the T003
    /// rule: a same-context refetch hands back the object carrying unsaved
    /// changes and would pass whether or not `markSold` saved.
    ///
    /// Mutations: `toward: nil` → a plan → the link assertion red; the
    /// selection line dropped from `ItemSaleStore` → the selection assertions
    /// red. The refusal path is structural, in
    /// `ItemDetailViewModelTests.aRefusedSaveRollsBackAndReReadsWhatIsStored`.
    @Test func aSaleFromTheSwipeRecordsTheFourFieldsAndMovesTheRow() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let item = Item(
            name: "Telecaster",
            purchasePriceCents: 100_000,
            purchaseDate: Date(timeIntervalSince1970: 100),
            currentValueCents: 130_000
        )
        context.insert(item)
        insertItem("Blues Junior", purchasedAt: 50, into: context)
        let plan = WishlistItem(name: "Rickenbacker 330", estimatedCostCents: 240_000)
        context.insert(plan)
        // The row is on a Sell Plan's selection when it is sold from the list,
        // which is the state P6 is about.
        item.plannedForWishlistItems = [plan]
        try context.save()

        let viewModel = ItemListViewModel(modelContext: context, now: { self.now })
        viewModel.load()
        try #require(viewModel.items.map(\.name) == ["Telecaster", "Blues Junior"])

        let recorded = viewModel.markSold(
            item,
            sale: Sale(date: soldOn, priceCents: 95_000, location: "Reverb", note: "Shipped Tuesday")
        )

        #expect(recorded)
        #expect(viewModel.loadFailureMessage == nil)
        #expect(viewModel.items.map(\.name) == ["Blues Junior"], "the sold row leaves the Owned side")
        #expect(viewModel.soldItems.map(\.name) == ["Telecaster"], "and arrives on the Sold one")

        let elsewhere = ModelContext(container)
        let stored = try #require(try elsewhere.fetch(FetchDescriptor<Item>()).first { $0.name == "Telecaster" })
        #expect(stored.sale?.date == soldOn)
        #expect(stored.sale?.priceCents == 95_000)
        #expect(stored.sale?.location == "Reverb")
        #expect(stored.sale?.note == "Shipped Tuesday")
        #expect(stored.updatedAt == now, "stamped by this screen's injected clock")
        #expect(stored.soldTowardWishlistItem == nil, "the swipe sells toward no plan (006 P5)")
        #expect(stored.plannedForWishlistItems?.isEmpty ?? true, "the sale drops every plan selection (006 P6)")

        let storedPlan = try #require(try elsewhere.fetch(FetchDescriptor<WishlistItem>()).first)
        #expect(storedPlan.plannedSaleItems?.isEmpty ?? true, "seen from the plan's side too")
        #expect(storedPlan.itemsSoldToward?.isEmpty ?? true, "the sale was not recorded toward it")
    }
}

@Suite("ItemListViewModel — a refused save on the list's own intents")
struct ItemListViewModelRefusalTests {
    /// Structural, for the reason `aRefusedSaveRollsBackAndReReadsWhatIsStored`
    /// gives: an in-memory `save()` can't be made to throw on demand.
    ///
    /// The bug this guards (found during 014's T005): the catch block set
    /// `loadFailureMessage` and then fell through to a `load()` that begins
    /// by clearing it, so a refused duplicate reported nothing. The rule is
    /// the one `SellPlanViewModel.markSold(_:sale:)` follows — re-read what
    /// is stored first, then set the message — so the catch must contain
    /// both, with `load()` before the assignment. Both list view models and
    /// both of their save-and-reload intents are scanned, so one can't drift
    /// back from the other.
    ///
    /// The second round adds the `rollback()` these four were missing, which
    /// every other refusal path in the app already had
    /// (`aRefusedSaveRollsBackAndReReadsWhatIsStored`). It has to come before
    /// the `load()`, and it matters here for a measured reason rather than
    /// symmetry: a fetch sees the context's pending insert and pending
    /// delete, so without it the reload shows the copy that was never saved
    /// or hides the row that still exists, under a message saying the save
    /// failed — see
    /// `PersistenceTests.aFetchSeesTheContextsPendingInsertsAndDeletesUntilRollback`,
    /// which is the evidence. As in the detail screen's scan, `rollback()`
    /// belongs to the failure path only.
    @Test func aRefusedSaveReportsItselfAfterTheReload() throws {
        let intents: [(String, String)] = [
            ("Trove/ViewModels/ItemListViewModel.swift", "func duplicate(id: UUID)"),
            ("Trove/ViewModels/ItemListViewModel.swift", "func delete(id: UUID, row: PersistentIdentifier? = nil)"),
            ("Trove/ViewModels/WishlistViewModel.swift", "func duplicate(id: UUID)"),
            ("Trove/ViewModels/WishlistViewModel.swift", "func delete(id: UUID, row: PersistentIdentifier? = nil)"),
        ]
        var sources: [String: String] = [:]
        for path in Set(intents.map(\.0)) {
            sources[path] = try SourceScan.production(path)
        }
        for (path, signature) in intents {
            let code = try #require(sources[path])
            let bodies = SourceScan.closureBodies(after: signature, in: code)
            try #require(bodies.count == 1, "expected exactly one \(signature) in \(path)")
            let catches = SourceScan.closureBodies(after: "} catch", in: bodies[0])
            try #require(catches.count == 1, "expected exactly one catch block in \(signature) in \(path)")
            let body = catches[0]

            let rollback = try #require(body.range(of: "modelContext.rollback()"), "\(path) \(signature): the refused save must roll the context back — a fetch sees the pending insert or delete")
            let reload = try #require(body.range(of: "load()"), "\(path) \(signature): the refused save must re-read what is stored inside the catch")
            let message = try #require(body.range(of: "loadFailureMessage ="), "\(path) \(signature): the refused save must report itself")
            #expect(rollback.lowerBound < reload.lowerBound, "\(path) \(signature): the rollback must run before the reload, or the reload re-reads the pending change")
            #expect(reload.lowerBound < message.lowerBound, "\(path) \(signature): load() clears the message, so it must run before the message is set")

            let outsideCatch = bodies[0].replacingOccurrences(of: body, with: "")
            #expect(!outsideCatch.contains("rollback()"), "\(path) \(signature): rollback belongs to the failure path only")
        }
    }
}

/// 021 G20 (criterion 42): two stored items sharing one `id`, with one
/// figure row filed under it. Nothing in a CloudKit schema enforces a unique
/// `id`, so the list must load both, and a delete must remove the copy the
/// person acted on — the twins differ (an imported copy has no photos or
/// plan links), so removing the other one would lose data.
@Suite("ItemListViewModel — two items sharing one id")
struct ItemListViewModelSharedIDTests {
    private let clock = Date(timeIntervalSince1970: 1_800_000_000)
    private let shared = UUID()

    /// The twins have different names and purchase dates, so the order the
    /// list loads them in is fixed and each survivor is identifiable.
    private func twins() throws -> (ModelContainer, ModelContext) {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        for (name, seconds) in [("Telecaster (synced)", 1_000.0), ("Telecaster (imported)", 2_000.0)] {
            let item = Item(
                name: name,
                categoryPath: "Music/Guitars",
                purchasePriceCents: 150_000,
                purchaseDate: Date(timeIntervalSince1970: seconds)
            )
            item.id = shared
            context.insert(item)
        }
        try MarketLocalStore.record(
            .figure(MarketFigure(
                medianCents: 140_000, lowCents: 130_000, highCents: 150_000,
                count: 12, fetchedAt: clock, isTruncated: false, yearScope: .any
            )),
            product: MarketProduct(
                id: 126_161,
                slug: "fender-american-professional-ii-telecaster",
                title: "Fender American Professional II Telecaster",
                usedLowCents: 100_000,
                usedTotal: 108,
                listingsURL: URL(string: "https://api.reverb.com/api/listings/all?cp_ids%5B%5D=320855")!
            ),
            for: MarketSubjectKey(subjectID: shared, kind: .owned),
            in: context
        )
        try context.save()
        return (container, context)
    }

    private func remainingNames(in container: ModelContainer) throws -> [String] {
        let id = shared
        return try ModelContext(container)
            .fetch(FetchDescriptor<Item>(predicate: #Predicate { $0.id == id }))
            .map(\.name)
    }

    @Test func loadReturnsAndListsBothTwins() throws {
        let (_, context) = try twins()
        let viewModel = ItemListViewModel(modelContext: context, now: { self.clock })

        viewModel.load()

        #expect(viewModel.items.count == 2)
        #expect(Set(viewModel.items.map(\.name)) == ["Telecaster (synced)", "Telecaster (imported)"])
    }

    @Test func deletingTheTwinLoadedSecondLeavesTheFirst() throws {
        let (container, context) = try twins()
        let viewModel = ItemListViewModel(modelContext: context, now: { self.clock })
        viewModel.load()
        let first = try #require(viewModel.items.first)
        let second = try #require(viewModel.items.last)
        let keptName = first.name

        viewModel.delete(id: second.id, row: second.persistentModelID)

        #expect(try remainingNames(in: container) == [keptName])
    }

    @Test func deletingTheTwinLoadedFirstLeavesTheSecond() throws {
        let (container, context) = try twins()
        let viewModel = ItemListViewModel(modelContext: context, now: { self.clock })
        viewModel.load()
        let first = try #require(viewModel.items.first)
        let second = try #require(viewModel.items.last)
        let keptName = second.name

        viewModel.delete(id: first.id, row: first.persistentModelID)

        #expect(try remainingNames(in: container) == [keptName])
    }
}
