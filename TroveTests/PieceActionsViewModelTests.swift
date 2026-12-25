import Foundation
import SwiftData
import Testing
@testable import Trove

/// `026` G9: Edit, Sell, Copy and Delete on a piece in any list, and what a
/// refused save leaves. Everything stored is read back through a second context.
@Suite("Piece actions view model")
struct PieceActionsViewModelTests {
    private struct Refused: LocalizedError { var errorDescription: String? { "The store refused." } }

    nonisolated enum Action: CaseIterable { case delete, copy, sell }

    private let noon = Date(timeIntervalSince1970: 1_797_940_800)
    private let sale = Sale(date: Date(timeIntervalSince1970: 1_797_000_000), priceCents: 60_000, location: "Reverb", note: "Shipped")

    /// A store with these pieces, and the actions over a context that has loaded
    /// nothing else, as in the app.
    private final class Setup {
        let container: ModelContainer
        let context: ModelContext
        let library: CollectionLibrary
        var refuses = false
        /// How many saves found something to store.
        var saves = 0

        init(_ fill: (ModelContext) throws -> Void) throws {
            container = try makeInMemoryContainer()
            let setup = ModelContext(container)
            try fill(setup)
            try setup.save()
            context = ModelContext(container)
            library = CollectionLibrary(modelContext: context)
            library.load()
        }

        func actions(now: Date) -> PieceActionsViewModel {
            PieceActionsViewModel(library: library, modelContext: context, now: { now }) { context in
                if context.hasChanges { self.saves += 1 }
                if self.refuses { throw Refused() }
                try context.save()
            }
        }

        func row(_ name: String) throws -> PersistentIdentifier {
            let found = (library.owned + library.sold).filter { $0.name == name }
            try #require(found.count == 1)
            return found[0].id
        }

        /// Everything the store holds, in words, in the person's own order.
        func stored() throws -> [String] {
            let context = ModelContext(container)
            let items = try context.fetch(FetchDescriptor<Item>(sortBy: [SortDescriptor(\.sortOrder)])).map { item in
                """
                \(item.sortOrder) \(item.name) \(item.id) \(item.serialNumber ?? "-") \(item.currentValueCents ?? -1) \
                sold \(item.sale.map { "\($0)" } ?? "-"), \
                photos \((item.photos ?? []).map { "\($0.id) \($0.imageData.count)" }.sorted()), \
                history \((item.valueHistory ?? []).map { "\($0.id) \($0.valueCents ?? -1)" }.sorted()), \
                plans \((item.plannedForWishlistItems ?? []).map(\.name).sorted()), \
                from \(item.boughtFromWishlistItem?.name ?? "-"), changed \(item.updatedAt.timeIntervalSince1970)
                """
            }
            let market = try context.fetch(FetchDescriptor<MarketFigureRecord>()).map { "figure of \($0.subjectID)" }
            let history = try context.fetchCount(FetchDescriptor<MarketHistoryPoint>())
            let owned = try (context.fetchCount(FetchDescriptor<Photo>()), context.fetchCount(FetchDescriptor<ValueEntry>()))
            return items + market.sorted() + ["\(history) prices, \(owned.0) photos, \(owned.1) values"]
        }
    }

    @discardableResult
    private func insert(
        _ name: String, id: UUID = UUID(), sortOrder: Int = 0, value: Int? = 54_000, sold: Bool = false, into context: ModelContext
    ) throws -> Item {
        let item = Item(
            name: name, categoryPath: "Music/Amps", purchasePriceCents: 69_000,
            purchaseDate: Date(timeIntervalSince1970: 1_000_000), serialNumber: "BJ-1138", purchaseLocation: "Reverb",
            currentValueCents: 50_000, desireToKeep: 2, condition: .good, conditionNotes: "Scratchy pot", notes: "Tolex wear",
            sortOrder: sortOrder, photos: [Photo(imageData: Data([0xAB, 0xCD]), source: .device)],
            reverbProductID: 4_711, year: 1_996, bought: .used,
            valueCountsFrom: Date(timeIntervalSince1970: 1_700_000_000)
        )
        item.id = id
        context.insert(item)
        item.setCurrentValue(value, at: Date(timeIntervalSince1970: 1_750_000_000))
        if sold { item.sale = sale }

        let product = MarketProduct(
            id: 1, slug: "amp", title: name, usedLowCents: 100, usedTotal: 1, listingsURL: URL(filePath: "/dev/null"))
        let figure = MarketFigure(
            medianCents: 140_000, lowCents: 130_000, highCents: 150_000, count: 12, fetchedAt: noon, isTruncated: false, yearScope: .any)
        try MarketLocalStore.record(.figure(figure), product: product, for: MarketSubjectKey(subjectID: id, kind: .owned), in: context)
        return item
    }

    /// Does it, and answers why it was refused.
    private func perform(_ action: Action, on row: PersistentIdentifier, with actions: PieceActionsViewModel) -> String? {
        switch action {
        case .delete: actions.delete(row)
        case .copy: actions.duplicate(row)
        case .sell: return actions.markSold(row, sale: sale)
        }
        return actions.failure?.message
    }

    // MARK: - Delete

    /// Photos, value history and market rows go with it, and a sell plan drops
    /// it. The other piece keeps all of its own.
    @Test(arguments: [false, true])
    func deletingTakesThePieceAndAllThatIsItsOwn(isSold: Bool) throws {
        let kept = UUID()
        let setup = try Setup { context in
            let doomed = try insert("Blues Junior", sortOrder: 1, sold: isSold, into: context)
            try insert("Vox AC15", id: kept, into: context)
            let wish = WishlistItem(name: "Leica M6")
            context.insert(wish)
            wish.plannedSaleItems = isSold ? [] : [doomed]
        }
        let before = try setup.stored()
        try #require(before.last == "2 prices, 2 photos, 4 values")
        let actions = setup.actions(now: noon)
        let row = try setup.row("Blues Junior")

        actions.delete(row)

        #expect(actions.failure == nil)
        #expect(try setup.stored() == [before[0], "figure of \(kept)", "1 prices, 1 photos, 2 values"])
        let wishes = try ModelContext(setup.container).fetch(FetchDescriptor<WishlistItem>())
        #expect(wishes.map(\.name) == ["Leica M6"] && wishes[0].plannedSaleItems?.isEmpty == true)
        #expect(setup.library.item(row) == nil)
        #expect((setup.library.owned + setup.library.sold).map(\.name) == ["Vox AC15"])
    }

    /// The alert's words, for what each deletion costs. Asking deletes nothing.
    ///
    /// Its mutation: the plan's picture read off the link alone → red, the camera.
    @Test func askingSaysWhatGoesAndDeletesNothing() throws {
        let setup = try Setup { context in
            for (name, isPlanned) in [("Contax T2", true), ("Nikon FM2", false)] {
                let wish = WishlistItem(name: name)
                context.insert(wish)
                if isPlanned { SellPlanStore.create(for: wish, at: noon) }
                try WishlistPurchaseStore.markBought(
                    wish, purchase: Purchase(date: noon, priceCents: 70_000, location: nil, condition: .good), at: noon, in: context)
            }
            try insert("Vox AC15", sold: true, into: context)
        }
        let actions = setup.actions(now: noon)
        for (name, isSold, picturesAPlan) in [("Contax T2", false, true), ("Nikon FM2", false, false), ("Vox AC15", true, false)] {
            let row = try setup.row(name)
            actions.askToDelete(row)
            #expect(actions.deleting == PieceActionsViewModel.PendingDelete(
                row: row, title: "Delete \(name)?",
                message: ItemDeleteCopy.message(isSold: isSold, picturesACompletedPlan: picturesAPlan)
            ))
        }
        #expect(setup.saves == 0 && !setup.context.hasChanges)
        #expect(try setup.stored().count { $0.contains("history") } == 3)
    }

    // MARK: - Copy

    /// Every field but the serial number, photos of its own, its own Trove ID,
    /// right after the original in the person's order, and on nobody's plan.
    @Test func aCopyIsASecondOneRightAfterTheFirst() throws {
        let setup = try Setup { context in
            try insert("Alpha", into: context)
            let bravo = try insert("Bravo", sortOrder: 1, into: context)
            try insert("Charlie", sortOrder: 2, into: context)
            let wish = WishlistItem(name: "Leica M6"), from = WishlistItem(name: "Bought from")
            context.insert(wish)
            context.insert(from)
            wish.plannedSaleItems = [bravo]
            from.boughtItem = bravo
        }
        let actions = setup.actions(now: noon)
        actions.duplicate(try setup.row("Bravo"))

        #expect(actions.failure == nil)
        let items = try ModelContext(setup.container).fetch(FetchDescriptor<Item>(sortBy: [SortDescriptor(\.sortOrder)]))
        #expect(items.map(\.name) == ["Alpha", "Bravo", "Bravo", "Charlie"])
        #expect(items.map(\.sortOrder) == [0, 1, 2, 3])
        try #require(items.count == 4)
        let original = items[1], copy = items[2]
        #expect(original.serialNumber == "BJ-1138" && copy.serialNumber == nil)
        #expect(copy.id != original.id)
        for field in [\Item.categoryPath, \.currencyCode] { #expect(copy[keyPath: field] == original[keyPath: field]) }
        #expect(copy.purchasePriceCents == 69_000 && copy.purchaseDate == original.purchaseDate && copy.purchaseLocation == "Reverb")
        #expect(copy.currentValueCents == 54_000 && copy.desireToKeep == 2 && copy.bought == .used)
        #expect(copy.condition == .good && copy.conditionNotes == "Scratchy pot" && copy.notes == "Tolex wear")
        #expect(copy.photos?.map(\.imageData) == [Data([0xAB, 0xCD])] && original.photos?.count == 1)
        #expect(copy.photos?.first?.id != original.photos?.first?.id)
        #expect(original.plannedForWishlistItems?.map(\.name) == ["Leica M6"] && original.boughtFromWishlistItem != nil)
        #expect(copy.plannedForWishlistItems?.isEmpty == true && copy.boughtFromWishlistItem == nil)

        // The match is the person's data. What was fetched for it is the
        // original's alone.
        #expect(copy.year == 1_996 && copy.reverbProductID == 4_711)
        let context = ModelContext(setup.container)
        #expect(try MarketLocalStore.figure(for: copy.id, in: context) == nil && MarketLocalStore.snapshot(for: copy.id, in: context) == nil)
        #expect(try MarketLocalStore.history(for: copy.id, in: context).isEmpty)
        #expect(try MarketLocalStore.figure(for: original.id, in: context) != nil)
    }

    /// A stock photo may only be shown with its author, license and source.
    ///
    /// Its mutations: any of the three left out of `Photo.copy()` → red; a new
    /// stored field the copy doesn't know → red.
    @Test func aCopiedStockPhotoKeepsItsCredit() throws {
        let credit = StockPhotoAttribution(
            author: "Ada Example", licenseName: "CC BY-SA 4.0",
            sourceURL: try #require(URL(string: "https://commons.wikimedia.org/wiki/File:Ada.jpg"))
        )
        let setup = try Setup { context in
            let bravo = try insert("Bravo", into: context)
            bravo.photos?.append(.fetched(imageData: Data([0xEF]), attribution: credit, sortOrder: 1))
        }
        setup.actions(now: noon).duplicate(try setup.row("Bravo"))

        let items = try ModelContext(setup.container).fetch(FetchDescriptor<Item>(sortBy: [SortDescriptor(\.sortOrder)]))
        try #require(items.count == 2)
        let photos = PhotoSelection.inDisplayOrder(items[1].photos ?? [])
        #expect(photos.map(\.imageData) == [Data([0xAB, 0xCD]), Data([0xEF])])
        #expect(photos.map(\.sortOrder) == [0, 1])
        #expect(photos.map(\.source) == [.device, .fetched])
        #expect(photos.map(\.attribution) == [nil, credit])

        let fields = try #require(Schema([Photo.self]).entitiesByName["Photo"]).attributes.map(\.name).sorted()
        #expect(fields == [
            "attributionAuthor", "attributionLicense", "attributionSourceURL", "id", "imageData", "sortOrder", "sourceRawValue",
        ], "is the new field in Photo.copy()?")
    }

    // MARK: - Sell

    /// Seeded from the piece, stored toward no plan, and the sheet closes.
    @Test func aSaleIsStoredAndClosesItsSheet() throws {
        let setup = try Setup { context in
            let amp = try insert("Blues Junior", into: context)
            let wish = WishlistItem(name: "Leica M6")
            context.insert(wish)
            wish.plannedSaleItems = [amp]
        }
        let actions = setup.actions(now: noon)
        let row = try setup.row("Blues Junior")
        let form = try #require(actions.makeSaleFormViewModel(for: row))
        #expect(form.price == 540 && form.date == noon && form.currencyCode == "USD" && form.location.isEmpty)

        actions.selling = row
        #expect(actions.markSold(row, sale: sale) == nil)

        #expect(actions.selling == nil)
        let item = try #require(try ModelContext(setup.container).fetch(FetchDescriptor<Item>()).first)
        #expect(item.sale == sale && item.updatedAt == noon)
        #expect(item.plannedForWishlistItems?.isEmpty == true && item.soldTowardWishlistItem == nil)
        #expect(try setup.stored().last == "0 prices, 1 photos, 2 values")
    }

    // MARK: - Which row

    /// Two stored pieces share an id, whichever of them the library lists first.
    /// The one acted on is the one touched.
    ///
    /// Its mutation: the row found by its `id` → red, one of each action's two.
    @Test(arguments: Action.allCases, ["Synced", "Imported"])
    func theTwinSharingAnIDStaysAsItWas(action: Action, chosen: String) throws {
        let shared = UUID()
        let setup = try Setup { context in
            try insert("Synced", id: shared, into: context)
            try insert("Imported", id: shared, sortOrder: 1, into: context)
        }
        let other = chosen == "Synced" ? "Imported" : "Synced"
        let twin = try #require(try setup.stored().first { $0.contains(" \(other) ") })

        #expect(perform(action, on: try setup.row(chosen), with: setup.actions(now: noon)) == nil)

        let stored = try ModelContext(setup.container).fetch(FetchDescriptor<Item>())
        switch action {
        case .delete: #expect(stored.map(\.name) == [other])
        case .copy: #expect(stored.map(\.name).sorted() == [chosen, chosen, other].sorted())
        case .sell: #expect(stored.filter(\.isSold).map(\.name) == [chosen])
        }
        // The copy moves it down a place, and nothing else.
        let left = try #require(try setup.stored().first { $0.contains(" \(other) ") })
        #expect(left.dropFirst() == twin.dropFirst())
        #expect(action == .copy || left == twin)
    }

    // MARK: - A refused save (G9)

    /// Nothing is lost, nothing is left for a later save to carry out, the reason
    /// is said, and the next try works.
    ///
    /// Its mutations: without `rollback()` → red, all; the reason dropped → red.
    @Test(arguments: Action.allCases)
    func aRefusedSaveLeavesEverythingAsItWasAndSaysSo(action: Action) throws {
        let setup = try Setup { context in
            let amp = try insert("Blues Junior", into: context)
            try insert("Vox AC15", sortOrder: 1, into: context)
            let wish = WishlistItem(name: "Leica M6"), from = WishlistItem(name: "Bought from")
            context.insert(wish)
            context.insert(from)
            wish.plannedSaleItems = [amp]
            from.boughtItem = amp
        }
        let before = try setup.stored()
        try #require(before[0].contains("plans [\"Leica M6\"]") && before[0].contains("from Bought from"))
        let actions = setup.actions(now: noon)
        let row = try setup.row("Blues Junior")
        let names = setup.library.owned.map(\.name)

        setup.refuses = true
        actions.selling = action == .sell ? row : nil
        let reason = perform(action, on: row, with: actions)

        #expect(setup.saves == 1, "nothing was there to be refused")
        switch action {
        case .delete:
            #expect(actions.failure == .init(title: "Couldn't delete Blues Junior", message: "Nothing was changed. The store refused."))
        case .copy:
            #expect(actions.failure == .init(title: "Couldn't copy Blues Junior", message: "Nothing was changed. The store refused."))
        case .sell:
            #expect(reason == "The store refused." && actions.selling == row, "the sheet stays to say it")
            #expect(actions.failure == nil, "it would come up under the sheet")
        }
        #expect(!setup.context.hasChanges)
        #expect(try setup.stored() == before)
        // The lists go on using this same object.
        let live = try #require(setup.library.item(row))
        #expect(live.name == "Blues Junior" && live.boughtFromWishlistItem?.name == "Bought from")
        #expect(live.plannedForWishlistItems?.map(\.name) == ["Leica M6"])
        #expect(live.photos?.map(\.imageData) == [Data([0xAB, 0xCD])] && live.valueHistory?.count == 2)
        setup.library.load()
        #expect(setup.library.owned.map(\.name) == names && setup.library.sold.isEmpty)
        // Whatever was left pending would go with the next save.
        try setup.context.save()
        #expect(try setup.stored() == before)

        setup.refuses = false
        #expect(perform(action, on: row, with: actions) == nil && actions.failure == nil)
        #expect(actions.selling == nil)
        #expect(try setup.stored() != before)
    }

    // MARK: - A row that is gone

    /// Deleted since the list was drawn.
    @Test func aPieceDeletedMeanwhileIsLeftAlone() throws {
        let setup = try Setup { context in
            try insert("Blues Junior", into: context)
            try insert("Vox AC15", into: context)
        }
        let actions = setup.actions(now: noon)
        let row = try setup.row("Blues Junior")
        actions.delete(row)
        let after = try setup.stored()

        actions.askToDelete(row)
        actions.delete(row)
        actions.duplicate(row)
        #expect(actions.deleting == nil && actions.failure == nil)
        #expect(actions.markSold(row, sale: sale) == SaleCopy.itemGone)
        #expect(actions.item(row) == nil && actions.makeSaleFormViewModel(for: row) == nil)
        #expect(setup.saves == 1)
        #expect(try setup.stored() == after)
    }

    /// Only the sheet of the piece that is gone closes.
    @Test func aSheetClosesWithItsPiece() throws {
        let setup = try Setup { context in
            try insert("Blues Junior", into: context)
            try insert("Vox AC15", into: context)
        }
        let actions = setup.actions(now: noon)
        let row = try setup.row("Blues Junior"), other = try setup.row("Vox AC15")
        actions.delete(other)

        for sheet in [\PieceActionsViewModel.editing, \.selling] {
            actions[keyPath: sheet] = row
            actions.closeSheetOfDeletedRow()
            #expect(!actions.hasSheetOfDeletedRow && actions[keyPath: sheet] == row)

            actions[keyPath: sheet] = other
            #expect(actions.hasSheetOfDeletedRow)
            actions.closeSheetOfDeletedRow()
            #expect(actions[keyPath: sheet] == nil && !actions.hasSheetOfDeletedRow)
        }
    }
}
