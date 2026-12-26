import Foundation
import Observation
import SwiftData

/// Edit, Sell, Copy and Delete on a piece in any list, and what they are asking
/// about right now.
///
/// A piece is named by its store row and never by its `id`: two rows can share
/// one (`021`), and the one acted on has to be the one touched.
@Observable
final class PieceActionsViewModel {
    /// What the delete alert asks, in words of its own: the row can go while it
    /// is up.
    struct PendingDelete: Equatable {
        let row: PersistentIdentifier
        let title: String
        let message: String
    }

    /// What was refused, and why.
    struct Failure: Equatable {
        let title: String
        let message: String
    }

    // The view writes nil into these when a sheet or an alert goes.
    var editing: PersistentIdentifier?
    var selling: PersistentIdentifier?
    var deleting: PendingDelete?
    /// A refused delete or copy. The sale sheet says its own.
    var failure: Failure?

    private let library: CollectionLibrary
    private let modelContext: ModelContext
    private let now: () -> Date
    private let saveContext: (ModelContext) throws -> Void

    /// `saveContext` is there for the tests: the test store never refuses a save,
    /// and what a refused one leaves behind has to be checked.
    init(
        library: CollectionLibrary,
        modelContext: ModelContext,
        now: @escaping () -> Date = Date.init,
        saveContext: @escaping (ModelContext) throws -> Void = { try $0.save() }
    ) {
        self.library = library
        self.modelContext = modelContext
        self.now = now
        self.saveContext = saveContext
    }

    /// The row behind a sheet. Nil once it is deleted.
    func item(_ row: PersistentIdentifier) -> Item? { library.item(row) }

    /// The piece was deleted, on another device, while its sheet was up.
    var hasSheetOfDeletedRow: Bool {
        [editing, selling].contains { row in row.map { library.item($0) == nil } ?? false }
    }

    /// The sheet is empty by then.
    func closeSheetOfDeletedRow() {
        guard hasSheetOfDeletedRow else { return }
        editing = nil
        selling = nil
    }

    // MARK: - Delete

    /// Deletes nothing: the alert says what goes first.
    func askToDelete(_ row: PersistentIdentifier) {
        guard let item = library.item(row) else { return }
        deleting = PendingDelete(
            row: row,
            title: ItemDeleteCopy.title(for: item.name),
            message: ItemDeleteCopy.message(
                isSold: item.isSold,
                // Every purchase is linked to its wish, planned or not, so the
                // link alone isn't enough.
                picturesACompletedPlan: item.boughtFromWishlistItem?.hasSellPlan == true
            )
        )
    }

    /// Its photos and value history go with it, and any sell plan it is on drops
    /// it. So do the market rows this iPhone keeps under its `id`.
    func delete(_ row: PersistentIdentifier) {
        guard let item = library.item(row) else { return }
        // Read first: after the save it can't be.
        let id = item.id, name = item.name
        let reason = refusal {
            item.loadForDeletion()
            modelContext.delete(item)
            try MarketLocalStore.clear(subjectID: id, in: modelContext)
        }
        failure = reason.map { Failure(title: CollectionCopy.notDeleted(name), message: CollectionCopy.nothingChanged($0)) }
    }

    // MARK: - Copy

    /// Stores a second one at once, right after the first in the person's own
    /// order: every field but the serial number, which names one physical thing,
    /// and photos of its own, since a photo has one owner. It is on no sell plan.
    /// Its match on Reverb is the person's and comes along; the asking prices
    /// fetched for the first one don't.
    func duplicate(_ row: PersistentIdentifier) {
        guard let original = library.item(row) else { return }
        let reason = refusal {
            let copy = Item(
                name: original.name,
                categoryPath: original.categoryPath,
                purchasePriceCents: original.purchasePriceCents,
                purchaseDate: original.purchaseDate,
                currencyCode: original.currencyCode,
                serialNumber: nil,
                purchaseLocation: original.purchaseLocation,
                currentValueCents: original.currentValueCents,
                desireToKeep: original.desireToKeep,
                condition: original.condition,
                conditionNotes: original.conditionNotes,
                notes: original.notes,
                photos: (original.photos ?? []).map { $0.copy() },
                reverbProductID: original.reverbProductID,
                year: original.year,
                bought: original.bought
            )
            modelContext.insert(copy)
            // Among every item there is, or the numbers of the rest would be wrong.
            let ordered = try modelContext.fetch(FetchDescriptor<Item>(sortBy: [SortDescriptor(\.sortOrder)]))
            ManualOrderHelper.insert(copy, after: original, in: ordered)
        }
        failure = reason.map {
            Failure(title: CollectionCopy.notCopied(original.name), message: CollectionCopy.nothingChanged($0))
        }
    }

    // MARK: - Sell

    /// Seeded as the piece's own page and a sell plan seed theirs. Nil once the
    /// row is deleted.
    func makeSaleFormViewModel(for row: PersistentIdentifier) -> SaleFormViewModel? {
        library.item(row).map {
            SaleFormViewModel(
                mode: .mark, prefill: nil, currentValueCents: $0.currentValueCents, currencyCode: $0.currencyCode, now: now
            )
        }
    }

    /// Stores the sale, toward no plan, and closes the sheet. Otherwise answers
    /// why not, for the sheet to say, which stays open.
    func markSold(_ row: PersistentIdentifier, sale: Sale) -> String? {
        guard let item = library.item(row) else { return SaleCopy.itemGone }
        let reason = refusal {
            try ItemSaleStore.markSold(item, sale: sale, toward: nil, at: now(), in: modelContext)
        }
        if reason == nil { selling = nil }
        return reason
    }

    // MARK: - Saving

    /// Makes a change and saves it, or takes all of it back and answers why.
    /// Nothing is left pending, or a later save would carry it out.
    private func refusal(of change: () throws -> Void) -> String? {
        do {
            try change()
            try saveContext(modelContext)
            return nil
        } catch {
            modelContext.rollback()
            return error.localizedDescription
        }
    }
}
