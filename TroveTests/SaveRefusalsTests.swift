import Foundation
import SwiftData
import Testing
@testable import Trove

/// `025` plan §14 D11, D13 and D15 in the sale and the purchase sheet and the
/// wishlist's form, and what every form does when the store refuses. The item form's fields are
/// `ItemFormViewModelRefusedFieldsTests`'.
@Suite("Refused saves in the forms")
struct SaveRefusalsTests {
    private final class AnnouncerSpy: Announcer {
        private(set) var sentences: [String] = []
        func announce(_ sentence: String) { sentences.append(sentence) }
    }

    private let announcer = AnnouncerSpy()
    private let now = Date(timeIntervalSince1970: 1_780_000_000)

    private func sale(_ currentValueCents: Int? = nil) -> SaleFormViewModel {
        SaleFormViewModel(mode: .mark, prefill: nil, currentValueCents: currentValueCents, announcer: announcer, now: { now })
    }

    private func purchase(_ estimatedCostCents: Int = 0) -> PurchaseFormViewModel {
        PurchaseFormViewModel(estimatedCostCents: estimatedCostCents, lookingFor: nil, announcer: announcer, now: { now })
    }

    private func pasted(_ text: String) throws -> MoneyEntry {
        try MoneyEntryFormat(currencyCode: "USD", locale: Locale(identifier: "en_US")).parse(text)
    }

    /// G57 for the sale: pasted, unreadable, empty.
    ///
    /// Its mutations: the unreadable case not refused → red; said as "a price" →
    /// red; the mark kept through a change → red; nothing announced → red.
    @Test func aSalesPriceIsReadOrRefused() throws {
        let form = sale()
        #expect(form.sale() == nil)
        #expect(form.refusalSentence == "Needs a price" && form.refusedFields == [.price] && form.refusal?.first == .price)

        form.priceEntry = try pasted("€1,200")
        #expect(form.refusedFields.isEmpty, "the text changed, and the field is still marked")
        #expect(form.refusalSentence == "Needs a price", "the sentence stays while the person types")
        #expect(form.sale() == nil)
        #expect(form.refusalSentence == "Needs a price in numbers only" && form.refusedFields == [.price])
        #expect(form.priceEntry == .unreadable("€1,200"), "the text is gone")

        form.price = -1
        #expect(form.sale() == nil)
        #expect(form.refusalSentence == "Needs a price of zero or more")

        form.priceEntry = try pasted("$1,200")
        #expect(form.sale()?.priceCents == 120_000)
        #expect(form.refusal == nil && form.refusalSentence == nil && form.refusedFields.isEmpty)
        #expect(announcer.sentences == ["Needs a price", "Needs a price in numbers only", "Needs a price of zero or more"])
    }

    /// Its mutations: the date's error laid on the price → red; the order of the
    /// two fields swapped → red.
    @Test func aSalesDateIsRefusedAfterItsPrice() {
        let form = sale()
        form.date = now.addingTimeInterval(1)
        #expect(form.sale() == nil)
        #expect(form.refusedFields == [.price, .date] && form.refusal?.first == .price)
        #expect(form.refusalSentence == "Needs a price and a date no later than today")

        form.price = 1
        #expect(form.refusedFields == [.date])
        #expect(form.sale() == nil)
        #expect(form.refusal?.first == .date && form.refusalSentence == "Needs a date no later than today")
        form.date = now
        #expect(form.refusedFields.isEmpty)
        #expect(form.sale() != nil)
    }

    /// G57 for the purchase. Its mutations: as the sale's.
    @Test func aPurchasesPriceIsReadOrRefused() throws {
        let form = purchase()
        #expect(form.purchase() == nil)
        #expect(form.refusalSentence == "Needs a price" && form.refusedFields == [.price] && form.refusal?.first == .price)

        form.priceEntry = try pasted("12 or 13")
        #expect(form.refusedFields.isEmpty)
        #expect(form.purchase() == nil)
        #expect(form.refusalSentence == "Needs a price in numbers only" && form.refusedFields == [.price])

        form.price = -1
        #expect(form.purchase() == nil)
        #expect(form.refusalSentence == "Needs a price of zero or more")

        form.priceEntry = try pasted("1,200.50 $")
        #expect(form.purchase()?.priceCents == 120_050)
        #expect(form.refusal == nil && form.refusalSentence == nil && form.refusedFields.isEmpty)
        #expect(announcer.sentences == ["Needs a price", "Needs a price in numbers only", "Needs a price of zero or more"])
    }

    /// G57 for the item form, whose value may be empty.
    @Test func anItemsPricesArePasted() throws {
        let context = try makeInMemoryContext()
        let item = Item(name: "Leica M6", categoryPath: "Photography", purchasePriceCents: 290_000, currentValueCents: 345_000)
        context.insert(item)
        let form = ItemFormViewModel(modelContext: context, editing: item, announcer: announcer)
        form.priceEntry = try pasted("$1,200")
        form.currentValueEntry = try pasted("€1,300")
        #expect(!form.save())
        #expect(form.refusedFields == [.currentValue] && item.purchasePriceCents == 290_000 && item.currentValueCents == 345_000)
        form.currentValueEntry = try pasted(" 1,300 $ ")
        #expect(form.save())
        #expect(item.purchasePriceCents == 120_000 && item.currentValueCents == 130_000)
    }

    /// G57 for the wishlist's form, whose cost is required, with its other
    /// fields in the form's order.
    ///
    /// Its mutations: the unreadable case not refused → red; the mark kept
    /// through a change, of any field → red; nothing announced → red.
    @Test func aWishsCostIsReadOrRefused() throws {
        let context = try makeInMemoryContext()
        let form = WishlistFormViewModel(modelContext: context, announcer: announcer)
        #expect(!form.save())
        #expect(form.refusalSentence == "Needs a name, category, and an estimated cost" && form.refusal?.first == .name)
        form.name = "Leica M6"
        #expect(form.refusedFields == [.category, .cost])
        form.categoryPath = "Photography/Cameras"
        #expect(form.refusedFields == [.cost])

        form.estimatedCostEntry = try pasted("€1,200")
        #expect(form.refusedFields.isEmpty)
        #expect(!form.save())
        #expect(form.refusalSentence == "Needs a cost in numbers only" && form.refusedFields == [.cost] && form.refusal?.first == .cost)
        #expect(form.estimatedCostEntry == .unreadable("€1,200") && form.estimatedCost == nil, "the text is gone")

        form.estimatedCost = -1
        form.yearText = "12"
        #expect(!form.save())
        let year = MarketCopy.yearValidationError(nextYear: form.maximumYear)
        #expect(form.refusalSentence == "Needs a cost of zero or more \(year)" && form.refusedFields == [.cost, .year])
        form.yearText = "1986"
        #expect(form.refusedFields == [.cost])
        #expect(try context.fetchCount(FetchDescriptor<WishlistItem>()) == 0)

        form.estimatedCostEntry = try pasted("$1,200")
        #expect(form.save())
        #expect(try context.fetch(FetchDescriptor<WishlistItem>()).map(\.estimatedCostCents) == [120_000])
        #expect(form.refusal == nil && form.refusalSentence == nil && form.refusedFields.isEmpty)
        #expect(announcer.sentences == [
            "Needs a name, category, and an estimated cost", "Needs a cost in numbers only", "Needs a cost of zero or more \(year)",
        ])
    }

    /// When the store refuses, the wishlist's form says so, and "Nothing was
    /// changed" is true: nothing stays to be saved later, a new entry is stored
    /// once by the next Save, and an edited one is as it was.
    ///
    /// Its mutations: no `rollback()` → red, both; the store's words not handed
    /// on → red, both.
    @Test(arguments: [false, true])
    func aWishTheStoreRefusesLeavesNothing(isEditing: Bool) throws {
        struct Refused: LocalizedError { var errorDescription: String? { "The store refused" } }
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let photo = Photo(imageData: Data([1]))
        let wanted = WishlistItem(name: "Vox AC15", categoryPath: "Music/Amps", estimatedCostCents: 105_000, photos: [photo])
        if isEditing {
            context.insert(wanted)
            try context.save()
        }
        var refuses = true
        let form = WishlistFormViewModel(modelContext: context, editing: isEditing ? wanted : nil, announcer: announcer, saveContext: {
            if refuses {
                refuses = false
                throw Refused()
            }
            try $0.save()
        })
        form.name = "Vox AC30"
        form.categoryPath = "Music/Amps"
        form.estimatedCost = 1_200
        form.photos = [Photo(imageData: Data([2]))]

        #expect(!form.save())
        #expect(form.refusalSentence == "Couldn't save. Nothing was changed. The store refused" && form.refusal?.first == nil && form.refusal != nil)
        #expect(announcer.sentences == ["Couldn't save. Nothing was changed. The store refused"])
        #expect(!context.hasChanges && form.name == "Vox AC30")
        // Saved, so anything the rollback missed would reach the store.
        try context.save()
        let between = try ModelContext(container).fetch(FetchDescriptor<WishlistItem>())
        #expect(between.map(\.name) == (isEditing ? ["Vox AC15"] : []))
        #expect(between.flatMap { $0.photos ?? [] }.map(\.imageData) == (isEditing ? [Data([1])] : []))

        #expect(form.save())
        let after = ModelContext(container)
        let stored = try after.fetch(FetchDescriptor<WishlistItem>())
        #expect(stored.map(\.name) == ["Vox AC30"] && stored.first?.photos?.map(\.imageData) == [Data([2])])
        #expect(try after.fetchCount(FetchDescriptor<Photo>()) == 1)
    }

    /// The store returns photos in no particular order, and `save()` numbers
    /// them in the order the form holds.
    ///
    /// Its mutation: the form filled with the photos as they come → red.
    @Test func aWishsPhotosStayInOrder() throws {
        let container = try makeInMemoryContainer()
        let setup = ModelContext(container)
        setup.insert(WishlistItem(
            name: "Vox AC15", categoryPath: "Music/Amps", estimatedCostCents: 1,
            photos: (0..<8).reversed().map { Photo(imageData: Data([UInt8($0)]), sortOrder: $0) }
        ))
        try setup.save()
        let context = ModelContext(container)
        let form = WishlistFormViewModel(modelContext: context, editing: try #require(try context.fetch(FetchDescriptor<WishlistItem>()).first))
        form.name = "Vox AC30"
        #expect(form.save())
        let stored = try #require(try ModelContext(container).fetch(FetchDescriptor<WishlistItem>()).first)
        #expect(PhotoSelection.inDisplayOrder(stored.photos ?? []).map(\.imageData) == (0..<8).map { Data([UInt8($0)]) })
    }

    /// The store's words are said and shown, no field is blamed for them, and
    /// what was typed stays. A second refusal in the same words is news.
    ///
    /// Its mutations: the item form's refusal not handed on → red; the plain
    /// sentence left out, or put last → red; the count
    /// begun again by `clear` → red.
    @Test func whatTheStoreSaidIsShownAndSaid() throws {
        struct Refused: LocalizedError { var errorDescription: String? { "The store refused" } }
        var refusals = 2
        let item = ItemFormViewModel(modelContext: try makeInMemoryContext(), announcer: announcer, saveContext: {
            if refusals > 0 {
                refusals -= 1
                throw Refused()
            }
            try $0.save()
        })
        #expect(!item.save())
        #expect(item.refusal?.first == .name)
        item.name = "Leica M6"
        item.categoryPath = "Photography"
        item.purchasePrice = 1
        #expect(!item.save())
        #expect(item.refusalSentence == "Couldn't save. Nothing was changed. The store refused" && item.refusedFields.isEmpty)
        let first = try #require(item.refusal)
        #expect(first.first == nil)
        #expect(!item.save())
        #expect(item.refusal != nil && item.refusal != first)
        #expect(item.name == "Leica M6")
        #expect(announcer.sentences == ["Needs name, category, and a price"] + Array(repeating: "Couldn't save. Nothing was changed. The store refused", count: 2))
        #expect(item.save())
        #expect(item.refusalSentence == nil && item.refusal == nil)

        let sale = sale(120_000), purchase = purchase(120_000)
        #expect(sale.sale() != nil && purchase.purchase() != nil)
        sale.storeRefused(because: "No sale")
        purchase.storeRefused(saying: "No purchase")
        #expect(sale.refusalSentence == "Couldn't save. Nothing was changed. No sale" && sale.refusal != nil && sale.refusal?.first == nil && sale.refusedFields.isEmpty)
        #expect(purchase.refusalSentence == "No purchase" && purchase.refusal != nil && purchase.refusal?.first == nil && purchase.refusedFields.isEmpty)
        #expect(announcer.sentences.suffix(2) == ["Couldn't save. Nothing was changed. No sale", "No purchase"])
        #expect(sale.sale()?.priceCents == 120_000 && purchase.purchase()?.priceCents == 120_000)
        #expect(sale.refusalSentence == nil && purchase.refusalSentence == nil)
    }
}
