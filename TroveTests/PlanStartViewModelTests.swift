import Foundation
import SwiftData
import Testing
@testable import Trove

/// + on Plans: which wishes it offers, and what a tap on one stores.
@Suite("Plan start view model")
struct PlanStartViewModelTests {
    private final class SpyAnnouncer: Announcer {
        private(set) var sentences: [String] = []
        func announce(_ sentence: String) { sentences.append(sentence) }
    }

    private struct Refused: Error {}

    private let now = Date(timeIntervalSince1970: 1_780_000_000)

    private func start(
        in context: ModelContext, announcer: (any Announcer)? = nil,
        saveContext: @escaping (ModelContext) throws -> Void = { try $0.save() }
    ) -> PlanStartViewModel {
        let now = now
        let viewModel = PlanStartViewModel(
            library: CollectionLibrary(modelContext: context), modelContext: context,
            now: { now }, announcer: announcer, saveContext: saveContext
        )
        viewModel.load()
        return viewModel
    }

    private func planned(in container: ModelContainer) throws -> [String: Date] {
        let wishes = try ModelContext(container).fetch(FetchDescriptor<WishlistItem>())
        return Dictionary(uniqueKeysWithValues: wishes.compactMap { wish in wish.sellPlanCreatedAt.map { (wish.name, $0) } })
    }

    /// Those with a plan and those bought are left out, and two wanted as soon
    /// keep the person's own order.
    ///
    /// Its mutation: the filter on `hasPlan` removed → red.
    @Test func itOffersTheWishesWithNoPlanSoonestFirst() throws {
        let context = try makeInMemoryContext()
        for (index, (name, howSoon, cents)) in [("Vox AC15", 1, 105_000), ("Rode NT5", 3, 43_000), ("Nikon FM2", 2, 38_000),
                                                ("Leica M6", 3, 310_000), ("Mamiya 7", 3, 320_000), ("Contax T2", 3, 90_000)].enumerated() {
            let wish = WishlistItem(name: name, estimatedCostCents: cents, desireToOwn: howSoon, sortOrder: index)
            context.insert(wish)
            if name == "Mamiya 7" { SellPlanStore.create(for: wish, at: now) }
            if name == "Contax T2" { wish.boughtDate = now }
        }
        try context.save()

        let choices = try #require(start(in: context).choices)

        #expect(choices.map(\.name) == ["Rode NT5", "Leica M6", "Nikon FM2", "Vox AC15"])
        #expect(choices.map(\.howSoon.summary) == ["Next", "Next", "Soon", "Someday"])
        #expect(choices.map(\.cost) == ["$430", "$3,100", "$380", "$1,050"])
    }

    @Test func aTapStoresAPlanAndNamesItsWish() throws {
        let container = try makeInMemoryContainer(), context = container.mainContext
        let leica = WishlistItem(name: "Leica M6"), vox = WishlistItem(name: "Vox AC15")
        context.insert(leica)
        context.insert(vox)
        try context.save()

        let viewModel = start(in: context)
        let choice = try #require(viewModel.choices?.first { $0.name == "Leica M6" })
        #expect(viewModel.start(choice.id) == leica.id)
        #expect(viewModel.refusalSentence == nil)
        #expect(try planned(in: container) == ["Leica M6": now])

        // The sheet is on its way out, and its rows stay as they were.
        viewModel.load()
        #expect(viewModel.choices?.count == 2)
    }

    /// Nothing is left pending for a later save to store, the sheet says so, and
    /// the next tap works.
    @Test func aRefusedSaveLeavesNoPlanAndSaysSo() throws {
        let container = try makeInMemoryContainer(), context = container.mainContext
        context.insert(WishlistItem(name: "Leica M6"))
        try context.save()

        var refuses = true
        let announcer = SpyAnnouncer()
        let viewModel = start(in: context, announcer: announcer) { context in
            if refuses { throw Refused() }
            try context.save()
        }
        let choice = try #require(viewModel.choices?.first)

        #expect(viewModel.start(choice.id) == nil)
        #expect(viewModel.refusalSentence == "Something went wrong saving the plan. Nothing was changed.")
        #expect(announcer.sentences == [viewModel.refusalSentence])
        #expect(!context.hasChanges)
        try context.save()
        #expect(try planned(in: container).isEmpty)

        refuses = false
        #expect(viewModel.start(choice.id) != nil)
        #expect(viewModel.refusalSentence == nil)
        #expect(try planned(in: container) == ["Leica M6": now])
    }

    /// Asked again after the list was read, since another device can delete it.
    @Test func aWishDeletedMeanwhileStartsNothingAndLeavesTheList() throws {
        let container = try makeInMemoryContainer(), context = container.mainContext
        let leica = WishlistItem(name: "Leica M6")
        context.insert(leica)
        context.insert(WishlistItem(name: "Vox AC15"))
        try context.save()
        let viewModel = start(in: context)
        let choice = try #require(viewModel.choices?.first { $0.name == "Leica M6" })

        context.delete(leica)
        try context.save()

        #expect(viewModel.start(choice.id) == nil)
        #expect(viewModel.choices?.map(\.name) == ["Vox AC15"])
        #expect(try planned(in: container).isEmpty)
    }

    /// Nil before it has looked, so the sheet doesn't open by saying there is none.
    @Test func withNoWishLeftThereIsNothingToChoose() throws {
        let context = try makeInMemoryContext()
        let wish = WishlistItem(name: "Leica M6")
        context.insert(wish)
        SellPlanStore.create(for: wish, at: now)
        try context.save()

        let unread = PlanStartViewModel(library: CollectionLibrary(modelContext: context), modelContext: context)
        #expect(unread.choices == nil)
        #expect(start(in: context).choices == [])
    }
}
