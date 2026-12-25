import Foundation
import Observation
import SwiftData

/// Collection's first page: what everything is worth and how that changed, the
/// pieces with no value yet, and each category.
@Observable
final class CollectionViewModel {
    /// Everything the page draws, made at once, so no part of it can be of
    /// another period or another reading than the rest.
    struct Page {
        let summary: String
        /// Nothing owned and nothing sold.
        let isEmpty: Bool
        /// Nil when pieces are owned and none has a value.
        let value: String?
        let line: ValueLine?
        let period: ChartPeriod
        /// These two are of the pieces with a value, and nil without one.
        let paid: String?
        let gain: CollectionCopy.Difference?
        /// Nil when nothing was sold.
        let sales: CollectionCopy.Difference?
        let unvalued: Unvalued?
        let categories: [Category]
    }

    /// The pieces with no value, and what shows them.
    struct Unvalued: Equatable {
        enum Destination: Equatable {
            /// The only one there is.
            case piece(UUID)
            case list
        }

        let count: Int
        let destination: Destination
    }

    struct Category: Identifiable, Equatable {
        /// `CategoryPlace.categoryKey`.
        let id: String
        let name: String
        /// Nil when nothing in it has one.
        let value: String?
        let line: String
        let gain: CollectionCopy.Difference?
        /// All sold: it has a name and a line, and nothing to show.
        let isAllSold: Bool
        let topPieces: [PersistentIdentifier]
        let types: [String]
    }

    /// Nil until it is read.
    private(set) var page: Page?

    private let library: CollectionLibrary
    private let choices: BrowseChoices

    init(library: CollectionLibrary, choices: BrowseChoices) {
        self.library = library
        self.choices = choices
    }

    /// Goes up when the store changed. The page loads then, if it is showing.
    var changes: Int { library.changes }

    func load() {
        library.loadIfStale()
        update()
    }

    /// Pulling down reads the store whether or not it is known to have changed.
    func refresh() {
        library.load()
        update()
    }

    func choose(_ period: ChartPeriod) {
        choices.period = period
        update()
    }

    /// The row behind a picture, asked for as it is drawn. Nil once it is deleted.
    func item(_ id: PersistentIdentifier) -> Item? { library.item(id) }

    private func update() {
        let total = library.total
        let hasValue = total.count > total.unvaluedCount
        // Everything sold is worth $0 now. Pieces without a value are not.
        let showsValue = hasValue || total.count == 0
        page = Page(
            summary: CollectionCopy.summary(
                pieces: total.count, categories: library.categories.count { $0.figures.count > 0 }),
            isEmpty: total.count == 0 && total.sales.count == 0,
            value: showsValue ? Self.whole(total.valueCents) : nil,
            line: showsValue
                ? ValueLine((library.owned + library.sold).compactMap(\.worth), period: choices.period, today: library.today)
                : nil,
            period: choices.period,
            paid: hasValue ? Self.whole(total.paidCents) : nil,
            gain: hasValue ? CollectionCopy.signed(total.gainCents) : nil,
            sales: total.sales.count > 0 ? CollectionCopy.signed(total.sales.realisedDeltaCents) : nil,
            unvalued: unvalued(total.unvaluedCount),
            categories: library.categories.map(category)
        )
    }

    /// One opens itself. A list of one would only be a stop on the way.
    private func unvalued(_ count: Int) -> Unvalued? {
        guard count > 0 else { return nil }
        let only = count == 1 ? library.owned.first { $0.valueCents == nil } : nil
        return Unvalued(count: count, destination: only.map { .piece($0.itemID) } ?? .list)
    }

    private func category(_ category: CollectionLibrary.CategoryFigures) -> Category {
        let figures = category.figures
        let hasValue = figures.count > figures.unvaluedCount
        return Category(
            id: category.key,
            name: category.name,
            value: hasValue ? Self.whole(figures.valueCents) : nil,
            line: figures.count == 0
                ? CollectionCopy.line(allSold: figures.sales.count)
                : CollectionCopy.line(pieces: figures.count, share: hasValue ? category.share : nil),
            gain: hasValue ? CollectionCopy.difference(figures.gainCents) : nil,
            isAllSold: figures.count == 0,
            topPieces: category.topPieces.map(\.id),
            types: category.mainTypes
        )
    }

    private static func whole(_ cents: Int) -> String { cents.formattedAsWholeCurrency(currencyCode: "USD") }
}
