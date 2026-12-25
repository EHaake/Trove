import Foundation
import SwiftData
import Synchronization
import Testing
@testable import Trove

/// The sale and the purchase sheet say "Nothing was changed" when the store
/// refuses (`025` T014), and stay open for another try. So the item has to be as
/// stored, in the store and in the app's own object, and the try has to work.
@Suite("A sale or a purchase rolled back")
struct SaleRollbackTests {
    enum Host: CaseIterable { case list, piece, page, sellPlan, correction }

    private let sale = Sale(date: Date(timeIntervalSince1970: 1_780_000_000), priceCents: 60_000, location: "Reverb", note: "Shipped")

    private func undoingTheSave(in context: ModelContext, _ change: () throws -> Void) throws -> Int {
        // Unsafe only to the compiler: a save tells its observers on its own thread.
        nonisolated(unsafe) let context = context
        let saves = Mutex(0)
        let observer = NotificationCenter.default.addObserver(forName: ModelContext.willSave, object: context, queue: nil) { _ in
            saves.withLock { $0 += 1 }
            context.rollback()
        }
        defer { NotificationCenter.default.removeObserver(observer) }
        try change()
        return saves.withLock { $0 }
    }

    private func only<Model: PersistentModel>(_ type: Model.Type, _ predicate: Predicate<Model>, in context: ModelContext) throws -> Model {
        let found = try context.fetch(FetchDescriptor(predicate: predicate))
        try #require(found.count == 1)
        return found[0]
    }

    /// The save is undone as it starts, since the test store never refuses one;
    /// that each host rolls back is `ItemDetailViewModelTests`'
    /// `aRefusedSaveRollsBackAndReReadsWhatIsStored`.
    ///
    /// Its mutation: `ItemSaleStore.markSold` saving by itself → red.
    @Test(arguments: Host.allCases)
    func aSaleThatWasUndoneLeavesTheItemAsStoredAndCanBeMadeAgain(host: Host) throws {
        let container = try makeInMemoryContainer(), setup = ModelContext(container)
        let earlier = Sale(date: sale.date.addingTimeInterval(-1), priceCents: 100, location: nil, note: nil)
        let made = Item(name: "Telecaster", purchasePriceCents: 45_000, currentValueCents: 50_000, desireToKeep: 1,
                        photos: [Photo(imageData: Data([1]), source: .device)])
        let plan = WishlistItem(name: "Planned for"), toward = WishlistItem(name: "Sold toward"), from = WishlistItem(name: "Bought from")
        for wish in [plan, toward, from] { setup.insert(wish) }
        setup.insert(made)
        from.boughtItem = made
        SellPlanStore.create(for: plan, at: sale.date)
        if host == .correction {
            made.sale = earlier
            made.soldTowardWishlistItem = toward
        } else {
            plan.plannedSaleItems = [made]
        }
        try setup.save()

        // Fetched, so nothing is loaded.
        let context = ModelContext(container)
        let item = try only(Item.self, #Predicate { $0.name == "Telecaster" }, in: context), id = item.id
        let planID = try only(WishlistItem.self, #Predicate { $0.name == "Planned for" }, in: context).id
        func sell() {
            switch host {
            case .list:
                #expect(ItemListViewModel(modelContext: context).markSold(item, sale: sale))
            case .piece:
                let library = CollectionLibrary(modelContext: context)
                library.load()
                let actions = PieceActionsViewModel(library: library, modelContext: context)
                #expect(actions.markSold(item.persistentModelID, sale: sale) == nil)
            case .page, .correction:
                let page = ItemDetailViewModel(modelContext: context, itemID: id)
                page.load()
                #expect(host == .page ? page.markSold(sale) : page.editSale(sale))
            case .sellPlan:
                let viewModel = SellPlanViewModel(modelContext: context, wishlistItemID: planID)
                viewModel.load()
                #expect(viewModel.markSold(item, sale: sale))
            }
        }

        #expect(try undoingTheSave(in: context, sell) == 1, "one save has to have been undone")
        #expect(!context.hasChanges)
        for item in [item, try only(Item.self, #Predicate { $0.name == "Telecaster" }, in: ModelContext(container))] {
            try #require(item.boughtFromWishlistItem?.name == "Bought from")
            try #require(item.soldTowardWishlistItem?.name == (host == .correction ? "Sold toward" : nil))
            #expect(item.sale == (host == .correction ? earlier : nil))
            #expect(item.plannedForWishlistItems?.map(\.name) == (host == .correction ? [] : ["Planned for"]))
            #expect(item.photos?.map(\.imageData) == [Data([1])] && item.valueHistory?.count == 1)
        }

        sell()
        let stored = try only(Item.self, #Predicate { $0.name == "Telecaster" }, in: ModelContext(container))
        #expect(stored.sale == sale && stored.photos?.count == 1)
    }

    /// Its mutation: `WishlistPurchaseStore.markBought` saving by itself → red.
    @Test func aPurchaseThatWasUndoneLeavesTheEntryAsStoredAndCanBeMadeAgain() throws {
        let container = try makeInMemoryContainer(), setup = ModelContext(container)
        let made = WishlistItem(name: "Vox AC15", estimatedCostCents: 90_000, photos: [Photo(imageData: Data([1]), source: .device)])
        let planned = Item(name: "Planned")
        setup.insert(made)
        setup.insert(planned)
        made.plannedSaleItems = [planned]
        try setup.save()

        let context = ModelContext(container)
        let wanted = try only(WishlistItem.self, #Predicate { $0.name == "Vox AC15" }, in: context)
        func buy() {
            let purchase = Purchase(date: sale.date, priceCents: 80_000, location: nil, condition: .good, bought: .used)
            #expect(WishlistViewModel(modelContext: context).markBought(wanted, purchase: purchase))
        }
        #expect(try undoingTheSave(in: context, buy) == 1, "one save has to have been undone")
        #expect(!context.hasChanges)
        for wanted in [wanted, try only(WishlistItem.self, #Predicate { $0.name == "Vox AC15" }, in: ModelContext(container))] {
            #expect(!wanted.isBought && wanted.boughtItem == nil)
            #expect(wanted.photos?.map(\.imageData) == [Data([1])] && wanted.plannedSaleItems?.map(\.name) == ["Planned"])
        }
        #expect(try ModelContext(container).fetchCount(FetchDescriptor<Item>()) == 1)

        buy()
        let after = ModelContext(container)
        let bought = try only(Item.self, #Predicate { $0.name == "Vox AC15" }, in: after)
        #expect(bought.purchasePriceCents == 80_000 && bought.photos?.count == 1)
    }
}
