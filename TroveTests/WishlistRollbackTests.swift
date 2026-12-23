import Foundation
import SwiftData
import Synchronization
import Testing
@testable import Trove

/// A wishlist entry after a save that was undone: the app goes on using the same
/// object, so every link on it has to read as stored. The item's own are in
/// `ValueRollbackTests` and `ValueHistoryDeletionTests`.
@Suite("A wishlist change rolled back")
struct WishlistRollbackTests {
    /// Stores one entry with a photo, a plan, a sale toward it and the item it
    /// became. It has no `boughtDate`, or the list and Delete All would leave it out.
    private func makeStore() throws -> ModelContainer {
        let container = try makeInMemoryContainer()
        let setup = ModelContext(container)
        let wanted = WishlistItem(
            name: "Vox AC15", categoryPath: "Music/Amps", estimatedCostCents: 90_000,
            photos: [Photo(imageData: Data([0x01]), source: .device)])
        setup.insert(wanted)
        let planned = Item(name: "Planned")
        let sold = Item(name: "Sold toward")
        let bought = Item(name: "Bought")
        for item in [planned, sold, bought] { setup.insert(item) }
        wanted.plannedSaleItems = [planned]
        sold.soldTowardWishlistItem = wanted
        wanted.boughtItem = bought
        try setup.save()
        return container
    }

    /// The single link comes first and is required: never loaded, it reads as nil
    /// after a rollback, where a list never loaded stops the process.
    private func expectEveryLink(on wanted: WishlistItem, photo: UInt8 = 0x01) throws {
        try #require(wanted.boughtItem?.name == "Bought")
        #expect(wanted.plannedSaleItems?.map(\.name) == ["Planned"])
        #expect(wanted.itemsSoldToward?.map(\.name) == ["Sold toward"])
        #expect(wanted.photos?.map(\.imageData) == [Data([photo])])
    }

    private func onlyEntry(in context: ModelContext) throws -> WishlistItem {
        let found = try context.fetch(FetchDescriptor<WishlistItem>())
        try #require(found.count == 1)
        return found[0]
    }

    /// Runs `change` with its save undone just as it starts, since the test store
    /// never refuses one. Returns how many entries each save was about to delete.
    private func undoingTheSave(
        in context: ModelContext, _ change: () async throws -> Void
    ) async throws -> [Int] {
        // Unsafe only to the compiler: a save tells its observers on its own thread.
        nonisolated(unsafe) let context = context
        let pendingDeletes = Mutex<[Int]>([])
        let observer = NotificationCenter.default.addObserver(
            forName: ModelContext.willSave, object: context, queue: nil
        ) { _ in
            let count = context.deletedModelsArray.count { $0 is WishlistItem }
            pendingDeletes.withLock { $0.append(count) }
            context.rollback()
        }
        defer { NotificationCenter.default.removeObserver(observer) }
        try await change()
        return pendingDeletes.withLock { $0 }
    }

    /// Without `loadRelationships()` in `save()`, the links the form doesn't show
    /// are lost on this object. Opening the form loads the photos; a save while it
    /// is open undoes that, and then `rollback()` stops the process.
    @Test(arguments: [false, true])
    func anEditUndoneAsItSavesLeavesTheEntryAsStoredAndCanBeMadeAgain(savedWhileOpen: Bool) async throws {
        let container = try makeStore()
        // Fetched, so nothing is loaded: the state an edit in the app starts from.
        let context = ModelContext(container)
        let wanted = try onlyEntry(in: context)
        func openForm() throws -> WishlistFormViewModel {
            let form = WishlistFormViewModel(modelContext: context, editing: wanted)
            if savedWhileOpen {
                wanted.sortOrder += 1
                try context.save()
            }
            return form
        }
        func edit(in form: WishlistFormViewModel) {
            form.name = "Vox AC30"
            form.photos = [Photo(imageData: Data([0x02]), source: .device)]
            #expect(form.save())
        }

        let form = try openForm()
        let undone = try await undoingTheSave(in: context) { edit(in: form) }
        #expect(undone == [0], "one save has to have been undone")
        #expect(!context.hasChanges)
        try expectEveryLink(on: wanted)
        #expect(wanted.name == "Vox AC15")

        edit(in: try openForm())
        let elsewhere = ModelContext(container)
        let stored = try onlyEntry(in: elsewhere)
        try expectEveryLink(on: stored, photo: 0x02)
        #expect(stored.name == "Vox AC30")
        #expect(try elsewhere.fetchCount(FetchDescriptor<Photo>()) == 1)
    }

    nonisolated enum DeletePath: CaseIterable {
        case list, detail, deleteAll
    }

    /// Through the app's own deletes. Without `loadForDeletion()` in the path,
    /// `rollback()` stops the process.
    @Test(arguments: DeletePath.allCases)
    func aDeleteUndoneAsItSavesLeavesTheEntryAsStoredAndCanBeMadeAgain(path: DeletePath) async throws {
        let container = try makeStore()
        let context = ModelContext(container)
        let wanted = try onlyEntry(in: context)
        func delete() async throws {
            switch path {
            case .list:
                let viewModel = WishlistViewModel(modelContext: context)
                viewModel.load()
                let row = try #require(viewModel.items.first)
                viewModel.delete(id: row.id, row: row.persistentModelID)
            case .detail:
                let viewModel = WishlistDetailViewModel(
                    modelContext: context, itemID: wanted.id, marketService: MarketServiceSpy())
                viewModel.load()
                viewModel.delete()
            case .deleteAll:
                let viewModel = SettingsViewModel(modelContext: context)
                viewModel.load()
                await viewModel.confirmDeleteAll(.wishlist)?.value
            }
        }

        let undone = try await undoingTheSave(in: context) { try await delete() }
        #expect(undone == [1], "one delete has to have been undone")
        #expect(!context.hasChanges)
        try expectEveryLink(on: wanted)
        try expectEveryLink(on: onlyEntry(in: ModelContext(container)))

        try await delete()
        let after = ModelContext(container)
        #expect(try after.fetchCount(FetchDescriptor<WishlistItem>()) == 0)
        #expect(try after.fetchCount(FetchDescriptor<Photo>()) == 0)
        // Abandoning something wanted never deletes gear that is owned.
        #expect(try after.fetchCount(FetchDescriptor<Item>()) == 3)
    }

    /// Delete All loads the second entry once the first is already deleted. Both
    /// are on a plan with the same item.
    @Test func deleteAllUndoneAsItSavesLeavesEveryEntryAsStored() async throws {
        let container = try makeStore()
        let setup = ModelContext(container)
        let planned = try #require(try setup.fetch(
            FetchDescriptor<Item>(predicate: #Predicate { $0.name == "Planned" })).first)
        let another = WishlistItem(
            name: "Another", photos: [Photo(imageData: Data([0x03]), source: .device)])
        setup.insert(another)
        another.plannedSaleItems = [planned]
        try setup.save()

        let context = ModelContext(container)
        let held = try context.fetch(FetchDescriptor<WishlistItem>())
        let undone = try await undoingTheSave(in: context) {
            let viewModel = SettingsViewModel(modelContext: context)
            viewModel.load()
            await viewModel.confirmDeleteAll(.wishlist)?.value
        }
        #expect(undone == [2], "both deletes have to have been undone together")
        #expect(!context.hasChanges)
        try expectEveryLink(on: #require(held.first { $0.name == "Vox AC15" }))
        let other = try #require(held.first { $0.name == "Another" })
        #expect(other.plannedSaleItems?.map(\.name) == ["Planned"])
        #expect(other.photos?.map(\.imageData) == [Data([0x03])])
    }
}
