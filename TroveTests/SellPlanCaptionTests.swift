import Foundation
import SwiftData
import Testing
@testable import Trove

/// The line under the Sell Plan's selected total (`025` Q7). The total turns
/// green when the plan is covered, so the caption has to say it in a word too:
/// colour is never the only sign (criterion 4).
///
/// Mutation: drop the word from `selectedCaption` → the covered tests go red.
@Suite("Sell plan selected caption")
struct SellPlanCaptionTests {
    private let now = Date(timeIntervalSince1970: 1_770_000_000)

    private func plan(estimateCents: Int, itemValues: [Int]) throws -> (viewModel: SellPlanViewModel, items: [Item]) {
        let context = try makeInMemoryContext()
        let wanted = WishlistItem(name: "Summicron 35", categoryPath: "Photography", estimatedCostCents: estimateCents)
        context.insert(wanted)
        let items = itemValues.enumerated().map { index, cents in
            let item = Item(name: "Item \(index + 1)", categoryPath: "Photography", currentValueCents: cents, desireToKeep: 1)
            context.insert(item)
            return item
        }
        try context.save()

        let viewModel = SellPlanViewModel(modelContext: context, wishlistItemID: wanted.id, now: { now })
        viewModel.load()
        return (viewModel, items)
    }

    @Test func aPlanShortOfTheCostCountsItsItemsAndSaysNoMore() throws {
        let (viewModel, items) = try plan(estimateCents: 240_000, itemValues: [90_000, 80_000, 70_000])
        #expect(viewModel.selectedCaption == "0 of 3 items")

        viewModel.toggle(items[0])

        #expect(viewModel.selectedCaption == "1 of 3 items")
        #expect(viewModel.coveredCaption == "Covered · 1 of 3 items")
    }

    @Test func aSelectionThatReachesTheCostSaysCoveredFirst() throws {
        let (viewModel, items) = try plan(estimateCents: 150_000, itemValues: [90_000, 80_000, 70_000])

        viewModel.toggle(items[0])
        viewModel.toggle(items[1])

        #expect(viewModel.selectedCaption == "Covered · 2 of 3 items")
    }

    /// Nothing is selected, and what has already sold covers the cost alone.
    @Test func salesAloneThatReachTheCostSayCovered() throws {
        let (viewModel, items) = try plan(estimateCents: 150_000, itemValues: [90_000, 80_000])

        let sale = Sale(date: now, priceCents: 160_000, location: nil, note: nil)
        #expect(viewModel.markSold(items[0], sale: sale))

        #expect(viewModel.selectedCaption == "Covered · 0 of 1 items")
    }
}
