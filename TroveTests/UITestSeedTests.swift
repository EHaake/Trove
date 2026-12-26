import CoreGraphics
import Foundation
import ImageIO
import SwiftData
import SwiftUI
import Testing
@testable import Trove

/// Spec 003, Decision 9 and criterion 12: the seeded Sell Plan the UI test
/// and the device pass are verified against, and the two conditions the
/// constitution puts on a test-only branch that *adds* rows — the in-memory
/// bound is structural, and the seed takes its own second argument.
///
/// Each test is named for the mutation that turns it red (plan §7, G8–G11).
@Suite("UITestSeed")
struct UITestSeedTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let day: TimeInterval = 24 * 60 * 60

    private struct Seeded {
        let context: ModelContext
        let items: [String: Item]
        let wishlistItem: WishlistItem
    }

    // MARK: - G8, the gate

    /// The flag alone seeds nothing, and — the structural half — neither
    /// does every flag set against a store that is on disk. Mutation: gate on
    /// the arguments alone, and the two persistent modes go red.
    @Test func seedsOnlyTheInMemoryStoreAndOnlyWithItsOwnArgument() {
        let both = ["-uiTesting", UITestSeed.argument]

        #expect(UITestSeed.shouldSeed(mode: .ephemeral, arguments: both))

        #expect(
            !UITestSeed.shouldSeed(mode: .ephemeral, arguments: []),
            "an in-memory store with no arguments at all still needs the seed's own flag"
        )
        #expect(
            !UITestSeed.shouldSeed(mode: .ephemeral, arguments: ["-uiTesting"]),
            "-uiTesting alone must keep starting from an empty collection"
        )
        #expect(
            !UITestSeed.shouldSeed(mode: .cloudKit, arguments: both),
            "a synced store would be seeded with test data"
        )
        #expect(
            !UITestSeed.shouldSeed(mode: .localOnly, arguments: both),
            "an on-disk store would be seeded with test data"
        )
    }

    /// The app calls the seed once, under the guard, and still reads
    /// `-uiTesting` in exactly one place. Mutations: a second call outside the
    /// block; a second `-uiTesting` literal.
    @Test func theAppCallsTheSeedOnceUnderTheGuardAndReadsTheFlagOnce() throws {
        let code = try SourceScan.production("Trove/App/TroveApp.swift")

        #expect(code.ranges(of: "UITestSeed.sellPlan(").count == 1, "the seed is called more than once, or not at all")

        let guarded = SourceScan.closureBodies(after: "if UITestSeed.shouldSeed(mode: store.mode", in: code)
        try #require(guarded.count == 1, "TroveApp should gate the seed on shouldSeed(mode: store.mode …) exactly once")
        #expect(guarded[0].contains("UITestSeed.sellPlan("), "the seed call sits outside its guard")

        let literals = SourceScan.stringLiterals(in: code)
        #expect(literals.filter { $0 == "-uiTesting" }.count == 1, "-uiTesting is read in more than one place")
        #expect(!literals.contains(UITestSeed.argument), "the seed's argument is spelled in TroveApp — it lives in UITestSeed.argument alone")
    }

    // MARK: - G9, what the seed writes

    /// Through the production container pairing, so the local rows are proven
    /// to insert beside the collection's under the real configurations.
    @Test func theSeedFillsBothStoresThroughTheProductionContainer() throws {
        let seeded = try seed()

        #expect(try seeded.context.fetch(FetchDescriptor<Item>()).count == 4)
        #expect(try seeded.context.fetch(FetchDescriptor<WishlistItem>()).count == 1)
        #expect(seeded.wishlistItem.estimatedCostCents == 240_000)
        #expect(try seeded.context.fetch(FetchDescriptor<Item>()).filter { $0.reverbProductID != nil }.count == 3)
        #expect(seeded.items["Telecaster"]?.reverbProductID == 126_161)
        #expect(seeded.items["Squier Classic Vibe"]?.reverbProductID == nil, "the neutral candidate is unmatched")
        #expect(try seeded.context.fetch(FetchDescriptor<MarketMatchSnapshot>()).count == 3)
        #expect(try seeded.context.fetch(FetchDescriptor<MarketHistoryPoint>()).count == 6, "two readings per matched item")

        let figures = try seeded.context.fetch(FetchDescriptor<MarketFigureRecord>())
        #expect(figures.count == 3)
        #expect(figures.allSatisfy { $0.fetchedAt == now }, "the current reading is the one the row carries")
    }

    /// The stored trend is the one two refreshes would have left behind —
    /// equal to `compute` over the same history, and equal to what the seed
    /// set out to produce. Mutation: replace the Telecaster's second `record`
    /// call with a direct `MarketFigureRecord` insert carrying `"flat"`.
    @Test func everyStoredTrendIsTheComputedOneAndTheThreeAreUpFlatDown() throws {
        let seeded = try seed()
        let expected: [String: MarketTrend] = ["Telecaster": .up, "Blues Junior": .flat, "NT1-A": .down]

        for (name, trend) in expected {
            let item = try #require(seeded.items[name])
            let record = try #require(try MarketLocalStore.figure(for: item.id, in: seeded.context), "\(name) has no figure row")
            let history = try MarketLocalStore.historyEntries(for: item.id, in: seeded.context)
            #expect(history.count == 2, "\(name) should carry two readings")
            #expect(record.trendRawValue == MarketTrend.compute(history: history)?.rawValue, "\(name)'s stored trend disagrees with its history")
            #expect(record.trendRawValue == trend.rawValue, "\(name) was seeded as \(trend.rawValue)")
        }

        let squier = try #require(seeded.items["Squier Classic Vibe"])
        #expect(try MarketLocalStore.figure(for: squier.id, in: seeded.context) == nil, "the unmatched candidate has no market line")
    }

    /// The seed writes market rows only through the writer, so the figure,
    /// the history and the snapshot can't drift out of the shape a refresh
    /// leaves behind.
    @Test func theSeedConstructsNoLocalRowItself() throws {
        let code = try SourceScan.production("Trove/App/UITestSeed.swift")

        #expect(code.contains("MarketLocalStore.record("), "the seed writes no market rows at all")
        for constructor in ["MarketFigureRecord(", "MarketHistoryPoint(", "MarketMatchSnapshot("] {
            #expect(!code.contains(constructor), "the seed builds a \(constructor.dropLast()) directly instead of writing through MarketLocalStore.record")
        }
    }

    // MARK: - G11, the order the UI test reads

    /// The whole point of the values: the trend key disagrees with the value
    /// order at both ends. Mutation: drop the group key from `rank`, and this
    /// becomes Blues Junior, Telecaster, NT1-A, Squier.
    @Test func theSeededPlanRanksTheRisingCandidateFirstAndTheFallingOneLast() throws {
        let seeded = try seed()
        let viewModel = SellPlanViewModel(modelContext: seeded.context, wishlistItemID: seeded.wishlistItem.id, now: { self.now })

        viewModel.load()

        #expect(viewModel.candidates.map(\.name) == ["Telecaster", "Blues Junior", "Squier Classic Vibe", "NT1-A"])
        #expect(
            viewModel.candidates.map(\.currentValueCents) == [60_000, 64_000, 38_000, 40_000],
            "value alone would order these Blues Junior, Telecaster, NT1-A, Squier — the seed proves nothing if it doesn't"
        )

        let telecaster = try #require(seeded.items["Telecaster"])
        let rise = try #require(viewModel.rise(for: telecaster.id))
        #expect(rise.percent == 12)
        #expect(rise.since == now - 14 * day)
        for candidate in viewModel.candidates where candidate.id != telecaster.id {
            #expect(viewModel.rise(for: candidate.id) == nil, "\(candidate.name) draws a reason line it has no rise for")
        }
    }

    // MARK: - 006, the sold seed

    /// The sold seed's own gate, mirrored from the Sell Plan's: its own
    /// argument alone isn't enough against a store on disk, and neither
    /// `-uiTesting` nor the *other* seed's argument fires it. Mutation: gate
    /// on the arguments alone, and the two persistent modes go red; gate on
    /// `argument` instead of `soldArgument`, and the last two go red.
    @Test func theSoldSeedTakesTheInMemoryStoreAndItsOwnArgumentToo() {
        let both = ["-uiTesting", UITestSeed.soldArgument]

        #expect(UITestSeed.shouldSeedSold(mode: .ephemeral, arguments: both))

        #expect(
            !UITestSeed.shouldSeedSold(mode: .ephemeral, arguments: []),
            "an in-memory store with no arguments at all still needs the seed's own flag"
        )
        #expect(
            !UITestSeed.shouldSeedSold(mode: .ephemeral, arguments: ["-uiTesting"]),
            "-uiTesting alone must keep starting from an empty collection"
        )
        #expect(
            !UITestSeed.shouldSeedSold(mode: .cloudKit, arguments: both),
            "a synced store would be seeded with test data"
        )
        #expect(
            !UITestSeed.shouldSeedSold(mode: .localOnly, arguments: both),
            "an on-disk store would be seeded with test data"
        )

        // The two seeds are deaf to each other's flag, which is what lets
        // `testTheSeededSellPlanRanksRisingFirstAndSaysWhy` keep the
        // collection it was written against (plan Q10).
        #expect(
            !UITestSeed.shouldSeedSold(mode: .ephemeral, arguments: ["-uiTesting", UITestSeed.argument]),
            "the Sell Plan's argument must not also seed the sold collection"
        )
        #expect(
            !UITestSeed.shouldSeed(mode: .ephemeral, arguments: both),
            "the sold argument must not also seed the Sell Plan"
        )
    }

    /// The app calls the sold seed once, under its *own* guard, and still
    /// names neither argument itself. Mutations: a second call outside the
    /// block; folding it under `shouldSeed`'s guard; spelling `-seedSold` in
    /// `TroveApp`.
    @Test func theAppCallsTheSoldSeedOnceUnderItsOwnGuard() throws {
        let code = try SourceScan.production("Trove/App/TroveApp.swift")

        #expect(code.ranges(of: "UITestSeed.sold(").count == 1, "the sold seed is called more than once, or not at all")

        let guarded = SourceScan.closureBodies(after: "if UITestSeed.shouldSeedSold(mode: store.mode", in: code)
        try #require(guarded.count == 1, "TroveApp should gate the sold seed on shouldSeedSold(mode: store.mode …) exactly once")
        #expect(guarded[0].contains("UITestSeed.sold("), "the sold seed's call sits outside its guard")

        let literals = SourceScan.stringLiterals(in: code)
        #expect(
            !literals.contains(UITestSeed.soldArgument),
            "the sold seed's argument is spelled in TroveApp — it lives in UITestSeed.soldArgument alone"
        )
    }

    /// What the sold seed actually leaves in the store, read back on a second
    /// context: two sales, the third item still owned, the Telecaster's sale
    /// pointing at the plan and the Blues Junior's at nothing.
    ///
    /// The figures the UI test reads off the screen are taken from
    /// `SaleOutcome.totals` — the same sum the card and the Sold side's
    /// summary read — rather than hand-written a third time here, so a seed
    /// whose numbers drifted would move this line and the screen's together.
    @Test func theSoldSeedLeavesTwoSalesWorthEighteenHundredAndTwoHundredAhead() throws {
        let seeded = try seedSold()

        #expect(seeded.items.count == 3)
        let sold = seeded.items.values.filter(\.isSold).sorted(by: SaleOrder.newestFirst)
        #expect(sold.map(\.name) == ["Telecaster", "Blues Junior"], "the Sold side's order is most recent first")
        #expect(seeded.items["Leica M6"]?.sale == nil, "the owned item must not be sold")

        let totals = SaleOutcome.totals(over: Array(seeded.items.values))
        #expect(totals == SaleTotals(count: 2, proceedsCents: 180_000, realisedDeltaCents: 20_000))
        #expect(
            SaleCopy.soldSideSummary(totals) == "2 sold \u{00B7} $1,800 \u{00B7} +$200 vs paid",
            "the summary line the UI test reads is this seed's own arithmetic"
        )

        // The two outcomes the rows say out loud, each the seed's own
        // subtraction rather than a figure written twice.
        #expect(seeded.items["Telecaster"]?.saleOutcome?.deltaCents == 35_000)
        #expect(seeded.items["Blues Junior"]?.saleOutcome?.deltaCents == -15_000)
        #expect(SaleCopy.rowOutcome(deltaCents: 35_000) == "Gain $350 vs paid")
        #expect(SaleCopy.rowOutcome(deltaCents: -15_000) == "Loss $150 vs paid")

        // Sold toward the plan, and sold toward nothing — the Sell Plan's
        // Sold figure is one sale, not two (plan §8).
        #expect(seeded.items["Telecaster"]?.soldTowardWishlistItem?.id == seeded.wishlistItem.id)
        #expect(seeded.items["Blues Junior"]?.soldTowardWishlistItem == nil)
        #expect(seeded.wishlistItem.itemsSoldToward?.count == 1)
    }

    // MARK: - 009, the carry-over at a seeded launch

    /// An in-memory launch now runs the sell plan's carry-over the moment its
    /// monitor is built, after the seeds. Every row the existing seeds write
    /// goes through `WishlistItem.init`, which stamps it checked, so the
    /// carry-over must find nothing to do — the starting states every earlier
    /// UI test was written against stay as they were. The sold seed's wanted
    /// item has a sold-toward history, so an unchecked one would be carried.
    @Test func theExistingSeedsLeaveTheCarryOverNothingToDo() throws {
        let store = try TroveStore.make(isUITesting: true)
        try #require(store.mode == .ephemeral)

        let seeding = ModelContext(store.container)
        try UITestSeed.sellPlan(into: seeding, now: now)
        try UITestSeed.sold(into: seeding, now: now)

        let context = ModelContext(store.container)
        let wanted = try context.fetch(FetchDescriptor<WishlistItem>())
        try #require(wanted.count == 2)
        try #require(wanted.contains { !($0.itemsSoldToward ?? []).isEmpty }, "a row the carry-over would take if it were unchecked")

        #expect(try SellPlanStore.carryOver(in: context, at: now) == 0)
    }

    // MARK: - 009, the Plans seed (G9)

    /// The Plans seed's own gate, mirrored from the other two: its argument
    /// alone isn't enough against a store on disk, and neither `-uiTesting`
    /// nor either other seed's argument fires it. Mutation: gate on the
    /// arguments alone, and the two persistent modes go red.
    @Test func thePlansSeedTakesTheInMemoryStoreAndItsOwnArgument() {
        let every = ["-uiTesting", UITestSeed.argument, UITestSeed.soldArgument, UITestSeed.plansArgument]

        #expect(UITestSeed.shouldSeedPlans(mode: .ephemeral, arguments: ["-uiTesting", UITestSeed.plansArgument]))

        #expect(
            !UITestSeed.shouldSeedPlans(mode: .cloudKit, arguments: every),
            "a synced store would be seeded with test data"
        )
        #expect(
            !UITestSeed.shouldSeedPlans(mode: .localOnly, arguments: every),
            "an on-disk store would be seeded with test data"
        )
        #expect(
            !UITestSeed.shouldSeedPlans(mode: .ephemeral, arguments: ["-uiTesting"]),
            "-uiTesting alone must keep starting from an empty collection"
        )
        #expect(
            !UITestSeed.shouldSeedPlans(mode: .ephemeral, arguments: ["-uiTesting", UITestSeed.argument, UITestSeed.soldArgument]),
            "the other seeds' arguments must not also seed the Plans collection"
        )
        #expect(
            !UITestSeed.shouldSeed(mode: .ephemeral, arguments: ["-uiTesting", UITestSeed.plansArgument]),
            "the Plans argument must not also seed the Sell Plan collection"
        )
        #expect(
            !UITestSeed.shouldSeedSold(mode: .ephemeral, arguments: ["-uiTesting", UITestSeed.plansArgument]),
            "the Plans argument must not also seed the sold collection"
        )
    }

    /// What the Plans seed leaves in the store, read back on a second
    /// context: the six wanted items in the shapes plan §13 names, and the
    /// Fuji row the one left unchecked. Mutation: drop any row, or the Fuji
    /// row's cleared stamp, and this goes red.
    @Test func thePlansSeedWritesSixWantedItemsInTheirShapes() throws {
        let context = try seedPlans()
        let wanted = try context.fetch(FetchDescriptor<WishlistItem>())
        let byName = Dictionary(uniqueKeysWithValues: wanted.map { ($0.name, $0) })
        try #require(
            Set(byName.keys) == ["Summicron 35mm f/2", "Vox AC15", "Hasselblad 80mm", "Rode NT5", "Nikon FM2", "Fuji X100V"],
            "the seed's wanted items are \(byName.keys.sorted())"
        )
        let summicron = try #require(byName["Summicron 35mm f/2"])
        let vox = try #require(byName["Vox AC15"])
        let hasselblad = try #require(byName["Hasselblad 80mm"])
        let rode = try #require(byName["Rode NT5"])
        let nikon = try #require(byName["Nikon FM2"])
        let fuji = try #require(byName["Fuji X100V"])

        // Summicron: planned three days back, the Telecaster set aside.
        #expect(summicron.sellPlanCreatedAt == now - 3 * day)
        #expect((summicron.plannedSaleItems ?? []).map(\.name) == ["Telecaster"])
        #expect(!summicron.isBought)

        // Vox: planned two days back, its one candidate sold toward it for
        // more than the estimate — so the selection is empty and it is
        // covered.
        #expect(vox.sellPlanCreatedAt == now - 2 * day)
        #expect((vox.plannedSaleItems ?? []).isEmpty, "the sale must have emptied the Vox's selection")
        #expect((vox.itemsSoldToward ?? []).map(\.name) == ["Blues Junior"])
        #expect(vox.itemsSoldToward?.first?.sale?.priceCents == 110_000)
        #expect(SellPlanSummary.isCovered(soldCents: 110_000, estimatedCostCents: vox.estimatedCostCents))

        // Hasselblad: planned, sold toward, bought — and not covered.
        #expect(hasselblad.sellPlanCreatedAt == now - 5 * day)
        #expect(hasselblad.boughtDate == now - 1 * day)
        #expect((hasselblad.itemsSoldToward ?? []).map(\.name) == ["NT1-A"])
        #expect(!SellPlanSummary.isCovered(soldCents: 30_000, estimatedCostCents: hasselblad.estimatedCostCents))

        // Rode and Nikon: no plan, one wanted and one bought.
        #expect(!rode.hasSellPlan && !rode.isBought)
        #expect(!nikon.hasSellPlan && nikon.isBought)

        // Fuji: the legacy shape — a selection, no plan, never checked.
        #expect(fuji.sellPlanCheckedAt == nil, "the Fuji row must be the one no 009 writer checked")
        #expect(!fuji.hasSellPlan)
        #expect(fuji.awaitsCarryOver)
        #expect(
            wanted.filter { $0.sellPlanCheckedAt == nil }.map(\.name) == ["Fuji X100V"],
            "every other row went through a writer, which checks it"
        )

        // What is owned: the Telecaster at $600 and desire 2, the Leica at
        // desire 5, and the two purchases.
        let owned = try context.fetch(FetchDescriptor<Item>()).filter { !$0.isSold }
        #expect(Set(owned.map(\.name)) == ["Telecaster", "Leica M6", "Hasselblad 80mm", "Nikon FM2"])
        // 009 Amendment A (G29): the Hasselblad's purchase records the item it
        // became, so its completed row has a picture source.
        let hasselbladItem = try #require(owned.first { $0.name == "Hasselblad 80mm" })
        #expect(hasselblad.boughtItem?.id == hasselbladItem.id, "the seeded purchase records the seeded Hasselblad 80mm item")
        let telecaster = try #require(owned.first { $0.name == "Telecaster" })
        #expect(telecaster.currentValueCents == 60_000)
        #expect(telecaster.desireToKeep == 2)
        #expect(owned.first { $0.name == "Leica M6" }?.desireToKeep == 5)
    }

    /// One carry-over over the seed — what the launch runs — leaves three
    /// plans Active, one Completed and two wanted items on neither side,
    /// read back on a third context after the save. Mutations: the gate
    /// reading the flag alone is the test above's; a seed row missing, or
    /// the Fuji row left checked, moves these counts.
    @Test func oneCarryOverOverThePlansSeedLeavesThreeActiveOneCompletedTwoPlanless() throws {
        let store = try TroveStore.make(isUITesting: true)
        try #require(store.mode == .ephemeral)
        try UITestSeed.plans(into: ModelContext(store.container), now: now)

        let carrying = ModelContext(store.container)
        #expect(try SellPlanStore.carryOver(in: carrying, at: now) == 1, "the Fuji row is the one the carry-over plans")
        try carrying.save()

        let wanted = try ModelContext(store.container).fetch(FetchDescriptor<WishlistItem>())
        let active = wanted.filter { $0.hasSellPlan && !$0.isBought }.map(\.name).sorted()
        let completed = wanted.filter { $0.hasSellPlan && $0.isBought }.map(\.name)
        let planless = wanted.filter { !$0.hasSellPlan }.map(\.name).sorted()
        #expect(active == ["Fuji X100V", "Summicron 35mm f/2", "Vox AC15"])
        #expect(completed == ["Hasselblad 80mm"])
        #expect(planless == ["Nikon FM2", "Rode NT5"])
        #expect(wanted.first { $0.name == "Fuji X100V" }?.sellPlanCreatedAt == now, "the carried plan is dated at the carry-over")
    }

    // MARK: - 021, the shared-ID seed (G20)

    /// The twins seed's own gate, mirrored from the others: with every flag
    /// set, a store on disk refuses it; `-uiTesting` alone seeds nothing; and
    /// no other seed's argument fires it, nor it theirs. Mutation: gate on
    /// the arguments alone, and the two persistent modes go red.
    @Test func theSharedIDSeedTakesTheInMemoryStoreAndItsOwnArgument() {
        let every = ["-uiTesting", UITestSeed.argument, UITestSeed.soldArgument, UITestSeed.plansArgument, UITestSeed.sharedIDArgument]
        let own = ["-uiTesting", UITestSeed.sharedIDArgument]

        #expect(UITestSeed.shouldSeedSharedID(mode: .ephemeral, arguments: own))

        #expect(
            !UITestSeed.shouldSeedSharedID(mode: .cloudKit, arguments: every),
            "a synced store would be seeded with test data"
        )
        #expect(
            !UITestSeed.shouldSeedSharedID(mode: .localOnly, arguments: every),
            "an on-disk store would be seeded with test data"
        )
        #expect(
            !UITestSeed.shouldSeedSharedID(mode: .ephemeral, arguments: ["-uiTesting"]),
            "-uiTesting alone must keep starting from an empty collection"
        )
        #expect(
            !UITestSeed.shouldSeedSharedID(mode: .ephemeral, arguments: ["-uiTesting", UITestSeed.argument, UITestSeed.soldArgument, UITestSeed.plansArgument]),
            "the other seeds' arguments must not also seed the twins"
        )
        #expect(!UITestSeed.shouldSeed(mode: .ephemeral, arguments: own), "the twins' argument must not also seed the Sell Plan collection")
        #expect(!UITestSeed.shouldSeedSold(mode: .ephemeral, arguments: own), "the twins' argument must not also seed the sold collection")
        #expect(!UITestSeed.shouldSeedPlans(mode: .ephemeral, arguments: own), "the twins' argument must not also seed the Plans collection")
    }

    /// What the twins seed leaves in the store, read back on a second
    /// context: two owned items with different names and one `id`, one
    /// figure row under it; two wanted entries with different names sharing
    /// another `id`, both planned — the first's plan holding both owned
    /// twins, the second's a candidate of its own; and two pairs of sold
    /// twins, each pair under an `id` of its own and sold toward one wanted
    /// twin. Mutation: drop either twin, or let one keep its own fresh `id`,
    /// and this goes red.
    @Test func theSharedIDSeedWritesTwoPairsOfTwins() throws {
        let store = try TroveStore.make(isUITesting: true)
        try #require(store.mode == .ephemeral)
        try UITestSeed.sharedID(into: ModelContext(store.container), now: now)
        let context = ModelContext(store.container)

        let items = try context.fetch(FetchDescriptor<Item>())
        let owned = items.filter { !$0.isSold && $0.name != "Hasselblad 500C/M" }
        #expect(Set(owned.map(\.name)) == ["Rickenbacker 330", "Rick 330 Jetglo"])
        try #require(owned.count == 2)
        #expect(owned[0].id == owned[1].id, "the owned twins must share one id")
        #expect(owned.allSatisfy { DesireLevel(clamping: $0.desireToKeep).isSellCandidate }, "both twins sit in the Sell Plan's pool")

        let figures = try context.fetch(FetchDescriptor<MarketFigureRecord>())
        #expect(figures.count == 1, "one figure row, filed under the shared id")
        #expect(try MarketLocalStore.figure(for: owned[0].id, in: context) != nil)

        let wanted = try context.fetch(FetchDescriptor<WishlistItem>())
        #expect(Set(wanted.map(\.name)) == ["Mamiya 7 II", "Mamiya Seven"])
        try #require(wanted.count == 2)
        #expect(wanted[0].id == wanted[1].id, "the wanted twins must share one id")
        #expect(wanted[0].id != owned[0].id, "the two pairs share different ids")
        #expect(wanted.allSatisfy { $0.hasSellPlan }, "both wanted twins are planned")

        let holding = try #require(wanted.first { $0.name == "Mamiya 7 II" })
        #expect(Set((holding.plannedSaleItems ?? []).map(\.name)) == ["Rickenbacker 330", "Rick 330 Jetglo"], "the first plan holds both owned twins")
        let second = try #require(wanted.first { $0.name == "Mamiya Seven" })
        #expect((second.plannedSaleItems ?? []).map(\.name) == ["Hasselblad 500C/M"], "the second plan holds a candidate of its own")

        let sold = items.filter(\.isSold)
        #expect(Set(sold.map(\.name)) == ["Leica M6", "M6 Classic", "Gibson ES-335", "ES-335 Dot"])
        for (plan, pair) in [(holding, ["Leica M6", "M6 Classic"]), (second, ["Gibson ES-335", "ES-335 Dot"])] {
            let towardIt = sold.filter { $0.soldTowardWishlistItem?.persistentModelID == plan.persistentModelID }
            #expect(Set(towardIt.map(\.name)) == Set(pair), "\(plan.name)'s Sold section holds \(pair)")
            try #require(towardIt.count == 2)
            #expect(towardIt[0].id == towardIt[1].id, "the sold pair toward \(plan.name) must share one id")
            #expect(towardIt[0].id != owned[0].id && towardIt[0].id != wanted[0].id, "each pair has an id of its own")
        }
        #expect(Set(sold.map(\.id)).count == 2, "the two sold pairs share different ids")
    }

    // MARK: - 021, the import seed (G30)

    /// The import seed's own gate, mirrored from the others: with every flag
    /// set, a store on disk refuses it; `-uiTesting` alone seeds nothing; and
    /// no other seed's argument fires it, nor it theirs. Mutation: gate on
    /// the arguments alone, and the two persistent modes go red.
    @Test func theImportSeedTakesTheInMemoryStoreAndItsOwnArgument() {
        let others = [UITestSeed.argument, UITestSeed.soldArgument, UITestSeed.plansArgument, UITestSeed.sharedIDArgument]
        let every = ["-uiTesting", UITestSeed.importArgument] + others
        let own = ["-uiTesting", UITestSeed.importArgument]

        #expect(UITestSeed.shouldSeedImport(mode: .ephemeral, arguments: own))

        #expect(
            !UITestSeed.shouldSeedImport(mode: .cloudKit, arguments: every),
            "a synced store would be seeded with test data"
        )
        #expect(
            !UITestSeed.shouldSeedImport(mode: .localOnly, arguments: every),
            "an on-disk store would be seeded with test data"
        )
        #expect(
            !UITestSeed.shouldSeedImport(mode: .ephemeral, arguments: ["-uiTesting"]),
            "-uiTesting alone must keep starting from an empty collection"
        )
        #expect(
            !UITestSeed.shouldSeedImport(mode: .ephemeral, arguments: ["-uiTesting"] + others),
            "the other seeds' arguments must not also seed the import"
        )
        #expect(!UITestSeed.shouldSeed(mode: .ephemeral, arguments: own), "the import argument must not also seed the Sell Plan collection")
        #expect(!UITestSeed.shouldSeedSold(mode: .ephemeral, arguments: own), "the import argument must not also seed the sold collection")
        #expect(!UITestSeed.shouldSeedPlans(mode: .ephemeral, arguments: own), "the import argument must not also seed the Plans collection")
        #expect(!UITestSeed.shouldSeedSharedID(mode: .ephemeral, arguments: own), "the import argument must not also seed the twins")
    }

    /// The app calls the import seed once, under its *own* guard, and never
    /// names its argument. On any other launch the call would add rows and
    /// put a file in the picker's place. Mutations: the call moved outside
    /// the block; the guard dropped.
    @Test func theAppCallsTheImportSeedOnceUnderItsOwnGuard() throws {
        let code = try SourceScan.production("Trove/App/TroveApp.swift")

        #expect(code.ranges(of: "UITestSeed.importFiles(").count == 1, "the import seed is called more than once, or not at all")

        let guarded = SourceScan.closureBodies(after: "if UITestSeed.shouldSeedImport(mode: store.mode", in: code)
        try #require(guarded.count == 1, "TroveApp should gate the import seed on shouldSeedImport(mode: store.mode …) exactly once")
        #expect(guarded[0].contains("UITestSeed.importFiles("), "the import seed's call sits outside its guard")

        #expect(
            !SourceScan.stringLiterals(in: code).contains(UITestSeed.importArgument),
            "the import seed's argument is spelled in TroveApp — it lives in UITestSeed.importArgument alone"
        )
    }

    /// The two files, read by the importer the app uses and planned against
    /// the rows the seed saved: on each list one update, one add and forty
    /// skips — and nothing at all the second time, once the first is applied.
    /// Mutations: the new row's Trove ID dropped → the second import adds it
    /// again; the edited row's → no update.
    @Test func theImportSeedsFilesPlanToOneUpdateOneAddAndFortySkips() async throws {
        let store = try TroveStore.make(isUITesting: true)
        try #require(store.mode == .ephemeral)
        let files = try UITestSeed.importFiles(into: ModelContext(store.container), now: now)
        let service = FileImportService()
        let skipped = (4...43).map { SkippedRow(rowNumber: $0, reason: ImportSchema.SkipReason.noName) }

        // Items. On a second context, so only what the seed saved is matched.
        let context = ModelContext(store.container)
        let items = try await service.parseItems(at: #require(files[.items]), timeZone: .current, locale: .current)
        let itemsPlan = try ItemImportStore.plan(for: items, in: context, timeZone: .current, now: now)
        #expect(itemsPlan.review.updates == [ImportReview.Update(name: "Rolleiflex 2.8F", fields: [
            ImportReview.Field(label: "Current Value", old: "$1,200", new: "$1,450"),
            ImportReview.Field(label: "Notes", old: nil, new: "Serviced in May"),
        ])])
        #expect(itemsPlan.review.addedNames == ["Minolta CLE"])
        #expect(itemsPlan.summary.skipped == skipped)
        #expect(itemsPlan.summary.unusedColumns == ["Shelf"])

        // The wishlist.
        let wishes = try await service.parseWishlist(at: #require(files[.wishlist]), timeZone: .current, locale: .current)
        let wishesPlan = try WishlistImportStore.plan(for: wishes, in: context, timeZone: .current, now: now)
        #expect(wishesPlan.review.updates == [ImportReview.Update(name: "Vox AC15", fields: [
            ImportReview.Field(label: "Estimated Cost", old: "$1,050", new: "$980"),
            ImportReview.Field(label: "Notes", old: nil, new: "Hand-wired model only"),
        ])])
        #expect(wishesPlan.review.addedNames == ["Roland JC-120"])
        #expect(wishesPlan.summary.skipped == skipped)
        #expect(wishesPlan.summary.unusedColumns == ["Shelf"])

        // Applied, then read again: both rows of each file are now there and
        // the same, so the review offers no Import.
        try ItemImportStore.apply(itemsPlan, in: context, now: now)
        try WishlistImportStore.apply(wishesPlan, in: context, now: now)
        try context.save()
        let after = ModelContext(store.container)
        let itemsAgain = try ItemImportStore.plan(for: items, in: after, timeZone: .current, now: now).summary
        let wishesAgain = try WishlistImportStore.plan(for: wishes, in: after, timeZone: .current, now: now).summary
        #expect(!itemsAgain.writesAnything)
        #expect(itemsAgain.unchanged == 2)
        #expect(!wishesAgain.writesAnything)
        #expect(wishesAgain.unchanged == 2)
    }

    // MARK: - 025, the example collection (G18)

    /// The example collection's own gate, mirrored from the others: with every
    /// flag set, a store on disk refuses it; `-uiTesting` alone seeds nothing;
    /// and no other seed's argument fires it, nor it theirs. Mutation: gate on
    /// the arguments alone, and the two persistent modes go red.
    @Test func theLookSeedTakesTheInMemoryStoreAndItsOwnArgument() {
        let others = ["-uiTesting", UITestSeed.argument, UITestSeed.soldArgument, UITestSeed.plansArgument, UITestSeed.sharedIDArgument, UITestSeed.importArgument]
        let own = ["-uiTesting", UITestSeed.lookArgument]

        #expect(UITestSeed.shouldSeedLook(mode: .ephemeral, arguments: own))

        #expect(
            !UITestSeed.shouldSeedLook(mode: .cloudKit, arguments: others + own),
            "a synced store would be seeded with example data"
        )
        #expect(
            !UITestSeed.shouldSeedLook(mode: .localOnly, arguments: others + own),
            "an on-disk store would be seeded with example data"
        )
        #expect(
            !UITestSeed.shouldSeedLook(mode: .ephemeral, arguments: others),
            "neither -uiTesting nor another seed's argument may seed the example collection"
        )
        #expect(!UITestSeed.shouldSeed(mode: .ephemeral, arguments: own), "the look argument must not also seed the Sell Plan collection")
        #expect(!UITestSeed.shouldSeedSold(mode: .ephemeral, arguments: own), "the look argument must not also seed the sold collection")
        #expect(!UITestSeed.shouldSeedPlans(mode: .ephemeral, arguments: own), "the look argument must not also seed the Plans collection")
        #expect(!UITestSeed.shouldSeedSharedID(mode: .ephemeral, arguments: own), "the look argument must not also seed the twins")
        #expect(!UITestSeed.shouldSeedImport(mode: .ephemeral, arguments: own), "the look argument must not also seed the import collection")
    }

    /// The rows plan §10 asks for, read back on a second context. The
    /// screenshots and the screen measurements rest on each being there.
    /// Mutations: the Hasselblad's year dropped, the Rega left out of the plan
    /// (the rest falls short of the cost), or the loss sold for more than it
    /// cost → red.
    @Test func theLookSeedHoldsOneOfEverythingAScreenDraws() throws {
        let store = try TroveStore.make(isUITesting: true)
        try #require(store.mode == .ephemeral)
        try UITestSeed.look(into: ModelContext(store.container), now: now)
        let context = ModelContext(store.container)

        let items = try context.fetch(FetchDescriptor<Item>())
        let owned = items.filter { !$0.isSold }
        #expect(owned.count == 8)
        #expect(UITestSeed.lookLongName.count == 52)
        #expect(owned.contains { $0.name == UITestSeed.lookLongName })
        #expect(owned.filter { $0.currentValueCents == nil }.count == 1, "one un-valued")
        #expect(owned.filter { ($0.valueDeltaCents ?? 0) < 0 }.count == 1, "one worth less than it cost")
        #expect(Set(owned.map(\.desireToKeep)) == Set(1...5), "every keep level")
        #expect(Set(owned.map(\.conditionRawValue)).count >= 5)
        #expect(owned.contains { ($0.photos ?? []).isEmpty }, "one with no photo")
        #expect(owned.contains { ($0.photos ?? []).contains { $0.source == .fetched } }, "one with a stock photo")
        #expect(items.allSatisfy { $0.reverbProductID == nil }, "nothing for a screen to refresh from Reverb")

        let full = try #require(owned.first { $0.name == "Hasselblad 500C/M" })
        #expect(full.serialNumber != nil && full.purchaseLocation != nil && full.currentValueCents != nil)
        #expect(full.year != nil && full.bought != nil && full.conditionNotes != nil)
        #expect(try #require(full.notes).count > 300, "long notes")
        #expect((full.photos ?? []).count == 3)

        let deltas = items.compactMap(\.saleOutcome?.deltaCents)
        #expect(deltas.count == 2)
        #expect(deltas.contains { $0 > 0 } && deltas.contains { $0 < 0 }, "a gain and a loss")

        let entries = try context.fetch(FetchDescriptor<WishlistItem>())
        #expect(entries.filter { !$0.isBought }.count == 3)
        let completed = entries.filter { $0.isBought }
        #expect(completed.count == 1 && completed.allSatisfy { $0.hasSellPlan })
        let active = entries.filter { $0.hasSellPlan && !$0.isBought }
        try #require(active.count == 1)
        let setAside = (active[0].plannedSaleItems ?? []).compactMap(\.currentValueCents).reduce(0, +)
        #expect(setAside >= active[0].estimatedCostCents, "the plan's selection covers its cost")

        for photo in try context.fetch(FetchDescriptor<Photo>()) {
            #expect(Image(imageData: photo.imageData) != nil, "a photo that draws")
        }
    }

    /// `025` G36: the example collection shows both a photo and a drawing on
    /// every kind of screen, and the drawings aren't all alike. Mutation: a
    /// photo on every item → red.
    @Test func theLookSeedShowsPhotosAndDrawings() throws {
        let context = try seedLook()
        func counted<T>(_ things: [T], _ name: (T) -> String, _ photos: (T) -> [Photo]?) -> [String: Int] {
            Dictionary(uniqueKeysWithValues: things.map { (name($0), (photos($0) ?? []).count) }).filter { $0.value > 0 }
        }

        let items = try context.fetch(FetchDescriptor<Item>())
        #expect(counted(items, \.name, \.photos) == [
            "Hasselblad 500C/M": 3, "Vox AC15 Custom": 1, "Leica Noctilux-M 50mm f/0.95 ASPH.": 1,
        ])
        let entries = try context.fetch(FetchDescriptor<WishlistItem>())
        #expect(counted(entries, \.name, \.photos) == ["Leica M6": 1])

        let drawn = items.filter { !$0.isSold && ($0.photos ?? []).isEmpty }
            .map { GearDrawing.matching(categoryPath: $0.categoryPath, name: $0.name) }
        #expect(drawn.count == 5)
        #expect(Set(drawn) == [.strat, .slr, .headphones, .turntable, .compact])
    }

    /// `025` G36: no example photo is a flat shape, and no two are the same
    /// file. 500 colors is a floor, not a measure of how one looks. Mutation:
    /// one picture filled with one color → red.
    @Test func noExamplePhotoIsFlat() throws {
        let photos = try seedLook().fetch(FetchDescriptor<Photo>())
        #expect(photos.count == 6)
        #expect(Set(photos.map(\.imageData)).count == photos.count)
        for photo in photos {
            let colors = try colorCount(photo.imageData)
            #expect(colors > 500, "\(photo.item?.name ?? photo.wishlistItem?.name ?? "a photo") has \(colors) colors")
        }
    }

    // MARK: - 026, ninety pieces and five hundred

    /// Mutation: gate either on the arguments alone, and the two stores on disk
    /// go red.
    @Test func bothCollectionSeedsTakeTheInMemoryStoreAndTheirOwnArgument() {
        let others = ["-uiTesting", UITestSeed.argument, UITestSeed.soldArgument, UITestSeed.plansArgument, UITestSeed.sharedIDArgument, UITestSeed.importArgument, UITestSeed.lookArgument]
        let seeds: [(argument: String, isAsked: (StorageMode, [String]) -> Bool)] = [
            ("-seedCollection", UITestSeed.shouldSeedCollection(mode:arguments:)),
            ("-seedCollectionLarge", UITestSeed.shouldSeedLargeCollection(mode:arguments:)),
        ]
        let everyFlag = others + seeds.map(\.argument)

        for (index, seed) in seeds.enumerated() {
            let other = seeds[1 - index].argument
            #expect(seed.isAsked(.ephemeral, ["-uiTesting", seed.argument]))
            #expect(!seed.isAsked(.cloudKit, everyFlag), "a synced store would be seeded with example data")
            #expect(!seed.isAsked(.localOnly, everyFlag), "an on-disk store would be seeded with example data")
            #expect(!seed.isAsked(.ephemeral, others + [other]), "another seed's argument must not fire \(seed.argument)")

            let own = ["-uiTesting", seed.argument]
            #expect(!UITestSeed.shouldSeed(mode: .ephemeral, arguments: own))
            #expect(!UITestSeed.shouldSeedSold(mode: .ephemeral, arguments: own))
            #expect(!UITestSeed.shouldSeedPlans(mode: .ephemeral, arguments: own))
            #expect(!UITestSeed.shouldSeedSharedID(mode: .ephemeral, arguments: own))
            #expect(!UITestSeed.shouldSeedImport(mode: .ephemeral, arguments: own))
            #expect(!UITestSeed.shouldSeedLook(mode: .ephemeral, arguments: own))
        }
    }

    @Test func theCollectionSeedHoldsNinetyPiecesInSevenCategories() throws {
        let context = try seedCollection(UITestSeed.collection)
        let items = try context.fetch(FetchDescriptor<Item>())
        let owned = items.filter { !$0.isSold }
        let sold = items.filter(\.isSold)
        #expect(owned.count == 90)
        #expect(sold.count == 12)
        #expect(Set(items.map(\.name)).count == 102)

        let places = owned.map { CategoryPlace(path: $0.categoryPath) }
        let types = Dictionary(grouping: places, by: \.categoryKey).mapValues { Set($0.map(\.typeKey)).count }
        #expect(Set(types.keys) == ["photo", "audio", "instruments", "microphones", "displays", "pc components", "computers"])
        #expect(types.values.allSatisfy { (2...3).contains($0) })
        #expect(owned.contains { $0.categorySegments.count == 3 })
        #expect(owned.contains { $0.categoryPath.first?.isLowercase == true }, "one spelled in lower case")

        let unvalued = owned.filter { $0.currentValueCents == nil }
        #expect(unvalued.count == 6)
        #expect(unvalued.filter { !$0.valueEntries.isEmpty }.count == 1, "one of them cleared")
        #expect(Set(owned.map(\.desireToKeep)) == Set(1...5))
        #expect(Set(owned.map(\.condition)) == Set(Condition.allCases))
        #expect(owned.contains { ($0.valueDeltaCents ?? 0) > 0 } && owned.contains { ($0.valueDeltaCents ?? 0) < 0 })
        #expect(sold.contains { ($0.saleOutcome?.deltaCents ?? 0) > 0 } && sold.contains { ($0.saleOutcome?.deltaCents ?? 0) < 0 })

        let drawn = owned.filter { ($0.photos ?? []).isEmpty }
            .map { GearDrawing.matching(categoryPath: $0.categoryPath, name: $0.name) }
        #expect(Set(drawn).count >= 15, "the drawings differ")
        #expect(items.flatMap { $0.photos ?? [] }.count == 6)
    }

    /// Nothing in the example is dated in an order the app couldn't write.
    @Test func theCollectionSeedsDatesAreInOrder() throws {
        let items = try seedCollection(UITestSeed.collection).fetch(FetchDescriptor<Item>())
        let bought = items.map(\.purchaseDate)
        let first = try #require(bought.min())
        let latest = try #require(bought.max())
        #expect(first < now - 9 * 365 * day)
        #expect(latest > now - 30 * day)
        for item in items {
            let boughtOn = ExportSchema.day(from: item.purchaseDate)
            let last = ExportSchema.day(from: item.soldDate ?? now)
            let entries = item.valueEntries
            #expect(entries.allSatisfy { $0.day >= boughtOn && $0.day <= last }, "\(item.name)")
            #expect(entries.last?.valueCents == item.currentValueCents, "\(item.name)")
            #expect(entries.isEmpty || (2...6).contains(entries.count), "\(item.name) has \(entries.count)")
            #expect(boughtOn < last, "\(item.name)")
        }
    }

    @Test func theCollectionSeedHasFiveWishesAndThreePlans() throws {
        let entries = try seedCollection(UITestSeed.collection).fetch(FetchDescriptor<WishlistItem>())
        let wishes = entries.filter { !$0.isBought }
        #expect(wishes.count == 5)
        #expect(Set(wishes.map(\.desireToOwn)) == [1, 2, 3])

        let active = wishes.filter(\.hasSellPlan)
        #expect(active.count == 2)
        #expect(active.allSatisfy { ($0.plannedSaleItems ?? []).count == 2 })
        #expect(active.flatMap { $0.itemsSoldToward ?? [] }.map(\.name) == ["Gibson ES-335"])

        let completed = try #require(entries.first { $0.isBought })
        #expect(entries.count == 6)
        #expect(completed.hasSellPlan)
        #expect(Set((completed.itemsSoldToward ?? []).map(\.name)) == ["Contax G2", "Focal Clear"])
        #expect(completed.boughtItem?.name == completed.name)
        #expect(completed.boughtItem?.currentValueCents == 172_500)
    }

    @Test func theLargeCollectionHasFiveHundredPiecesAndSixtyLargePhotos() throws {
        let context = try seedCollection(UITestSeed.largeCollection)
        let items = try context.fetch(FetchDescriptor<Item>())
        #expect(items.filter { !$0.isSold }.count == 500)
        #expect(Set(items.map(\.name)).count == items.count, "every copy is renamed")
        #expect(try context.fetchCount(FetchDescriptor<WishlistItem>()) == 6)

        // The six small ones are the ninety's own.
        let photos = items.flatMap { $0.photos ?? [] }
        #expect(photos.count == 66)
        let sizes = try photos.map { photo in
            let source = try #require(CGImageSourceCreateWithData(photo.imageData as CFData, nil))
            let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
            return try #require(properties?[kCGImagePropertyPixelWidth] as? Int)
        }
        #expect(sizes.filter { $0 == 4_000 }.count == 60)
    }

    // MARK: - Private

    /// One of the two collections through the container the app builds for a UI
    /// test launch, on a second context for the reason `seed()` gives.
    private func seedCollection(_ seed: (ModelContext, Date) throws -> Void) throws -> ModelContext {
        let store = try TroveStore.make(isUITesting: true)
        try #require(store.mode == .ephemeral)
        try seed(ModelContext(store.container), now)
        return ModelContext(store.container)
    }

    /// The example collection through the container the app builds for a UI test
    /// launch, on a second context for the reason `seed()` gives.
    private func seedLook() throws -> ModelContext {
        let store = try TroveStore.make(isUITesting: true)
        try #require(store.mode == .ephemeral)
        try UITestSeed.look(into: ModelContext(store.container), now: now)
        return ModelContext(store.container)
    }

    private func colorCount(_ data: Data) throws -> Int {
        let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
        let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
        var pixels = [UInt32](repeating: 0, count: image.width * image.height)
        let drawn = pixels.withUnsafeMutableBytes { bytes in
            let context = CGContext(
                data: bytes.baseAddress, width: image.width, height: image.height,
                bitsPerComponent: 8, bytesPerRow: image.width * 4, space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            )
            context?.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
            return context != nil
        }
        try #require(drawn)
        return Set(pixels).count
    }

    /// The Plans seed through the container the app builds for a UI test
    /// launch, handed back as a *second* context for the reason `seed()`
    /// gives.
    private func seedPlans() throws -> ModelContext {
        let store = try TroveStore.make(isUITesting: true)
        try #require(store.mode == .ephemeral)
        try UITestSeed.plans(into: ModelContext(store.container), now: now)
        return ModelContext(store.container)
    }

    /// The seed run into a context over the container the app itself builds
    /// for a UI test launch — `TroveStore.make`, not a hand-rolled pair.
    private func seed() throws -> Seeded {
        let store = try TroveStore.make(isUITesting: true)
        try #require(store.mode == .ephemeral)

        try UITestSeed.sellPlan(into: ModelContext(store.container), now: now)

        // Read back through a *second* context over the same store, per
        // `makeInMemoryContainer`'s note: a same-context refetch hands back
        // objects carrying unsaved changes, so every assertion below would
        // hold with the seed's `save()` deleted. This one sees only what
        // actually reached the store.
        let context = ModelContext(store.container)
        let items = try context.fetch(FetchDescriptor<Item>())
        let wishlistItem = try #require(try context.fetch(FetchDescriptor<WishlistItem>()).first)
        return Seeded(
            context: context,
            items: Dictionary(uniqueKeysWithValues: items.map { ($0.name, $0) }),
            wishlistItem: wishlistItem
        )
    }

    /// The sold seed, through the same container the app builds for a UI test
    /// launch, read back on a second context for the reason `seed()` gives:
    /// a same-context refetch would hold the assertions up even with the
    /// seed's `save()` deleted.
    private func seedSold() throws -> Seeded {
        let store = try TroveStore.make(isUITesting: true)
        try #require(store.mode == .ephemeral)

        try UITestSeed.sold(into: ModelContext(store.container), now: now)

        let context = ModelContext(store.container)
        let items = try context.fetch(FetchDescriptor<Item>())
        let wishlistItem = try #require(try context.fetch(FetchDescriptor<WishlistItem>()).first)
        return Seeded(
            context: context,
            items: Dictionary(uniqueKeysWithValues: items.map { ($0.name, $0) }),
            wishlistItem: wishlistItem
        )
    }
}
