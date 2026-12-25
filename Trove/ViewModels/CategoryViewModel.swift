import Foundation
import Observation
import SwiftData

/// A category's page: what it is worth, its pieces in the order the person
/// chose, and what was sold from it.
@Observable
final class CategoryViewModel {
    enum Side: CaseIterable {
        case overview, pieces, sold
    }

    /// Everything the page draws, made at once from one reading.
    struct Page {
        let name: String
        let count: String
        /// Nil when nothing is owned here and nothing was sold.
        let overview: Overview?
        let organize: BrowseChoices.Organize
        let layout: BrowseChoices.Layout
        /// None when nothing is owned here.
        let sections: [Section]
        let sold: Sold?
        /// The collection couldn't be read, so nothing here says it is empty.
        let hasFailed: Bool
    }

    /// A part there is nothing to say of is nil, or empty.
    struct Overview {
        /// Nil when pieces are owned and none has a value.
        let value: String?
        let line: ValueLine?
        let period: ChartPeriod
        /// These two are of the pieces with a value.
        let paid: String?
        let gain: CollectionCopy.Difference?
        let sales: CollectionCopy.Difference?
        let types: [TypeShare]
        let wish: Wish?
        let up: Mover?
        let down: Mover?
    }

    struct TypeShare: Identifiable, Equatable {
        /// `CategoryPlace.typeKey`.
        let id: String
        let name: String
        let count: String
        /// Nil when nothing in it has one.
        let value: String?
        /// Of the category's value, from 0 to 1.
        let share: Double
    }

    /// The one wanted soonest here.
    struct Wish: Equatable {
        let id: PersistentIdentifier
        let itemID: UUID
        let name: String
        /// Its category's last part and how soon, as on the Wishlist.
        let line: String
        let cost: String
        /// What the pieces to let go first are worth. Nil when that is nothing.
        let readyToSell: String?
    }

    /// The piece furthest from what was paid for it, one way.
    struct Mover: Equatable {
        let route: AppRouter.CollectionRoute
        let name: String
        let percent: CollectionCopy.Difference
    }

    struct Section: Identifiable {
        /// Of the order as well as the section, so that closing one leaves those
        /// of another order alone.
        let id: String
        let name: String
        let line: String
        /// Nil when nothing in it has a value.
        let valueCents: Int?
        /// The most valuable first, those without a value last.
        let pieces: [CollectionLibrary.Piece]
        /// The numbers run on through the page, over closed sections too.
        let firstNumber: Int
        let isOpen: Bool

        var value: String? { valueCents.map(CategoryViewModel.whole) }
    }

    struct Sold {
        let made: CollectionCopy.Difference
        let line: String
        /// Newest first.
        let sales: [CollectionLibrary.Piece]
    }

    /// Nil until it is read.
    private(set) var page: Page?
    private(set) var side = Side.overview
    /// The row to bring to the top: a section, or the page's first. The page
    /// takes it away once it has.
    var scrollTarget: String?

    /// `CategoryPlace.categoryKey`.
    let key: String

    /// Lasts while the page is open.
    @ObservationIgnored private var closed: Set<String> = []

    private let library: CollectionLibrary
    private let choices: BrowseChoices

    init(key: String, library: CollectionLibrary, choices: BrowseChoices) {
        self.key = key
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

    // MARK: - Choices

    func show(_ side: Side) { self.side = side }

    func choose(_ period: ChartPeriod) {
        choices.period = period
        update()
    }

    func organize(by organize: BrowseChoices.Organize) {
        choices.setOrganize(organize, in: key)
        update()
    }

    func show(as layout: BrowseChoices.Layout) {
        choices.setLayout(layout, in: key)
        update()
    }

    func toggle(_ section: String) {
        if closed.remove(section) == nil { closed.insert(section) }
        update()
    }

    /// A type tapped on the Overview: its section, open and at the top.
    func showPieces(ofType typeKey: String) {
        let section = Self.sectionID(ofType: typeKey)
        closed.remove(section)
        side = .pieces
        organize(by: .type)
        scrollTarget = section
    }

    /// "From sales" tapped on the Overview: Sold, from the page's top. A tab
    /// tapped by hand keeps its place.
    func showSales() {
        side = .sold
        scrollTarget = TabListHeader.id
    }

    // MARK: - The rows

    /// The row behind a piece, asked for as it is drawn. Nil once it is deleted.
    func item(_ id: PersistentIdentifier) -> Item? { library.item(id) }
    func wish(_ id: PersistentIdentifier) -> WishlistItem? { library.wish(id) }

    // MARK: - Making the page

    private func update() {
        let category = library.categories.first { $0.key == key }
        let owned = library.owned.filter { $0.place.categoryKey == key }
        let sold = library.sold.filter { $0.place.categoryKey == key }
        let organize = choices.organize(in: key)
        page = Page(
            name: library.name(ofCategory: key) ?? "",
            count: CollectionCopy.pieces(category?.figures.count ?? 0),
            overview: category.map { overview($0, owned: owned, sold: sold) },
            organize: organize,
            layout: choices.layout(in: key),
            sections: sections(organize, owned: owned, names: category?.typeNames ?? [:]),
            sold: category.flatMap { category in
                let totals = category.figures.sales
                guard totals.count > 0 else { return nil }
                return Sold(
                    made: CollectionCopy.signed(totals.realisedDeltaCents), line: CollectionCopy.onSales(totals), sales: sold)
            },
            hasFailed: library.hasFailed
        )
    }

    private func overview(
        _ category: CollectionLibrary.CategoryFigures, owned: [CollectionLibrary.Piece], sold: [CollectionLibrary.Piece]
    ) -> Overview {
        let figures = category.figures
        let hasValue = figures.count > figures.unvaluedCount
        // Everything sold is worth $0 now. Pieces without a value are not.
        let showsValue = hasValue || figures.count == 0
        return Overview(
            value: showsValue ? Self.whole(figures.valueCents) : nil,
            line: showsValue
                ? ValueLine((owned + sold).compactMap(\.worth), period: choices.period, today: library.today)
                : nil,
            period: choices.period,
            paid: hasValue ? Self.whole(figures.paidCents) : nil,
            gain: hasValue ? CollectionCopy.signed(figures.gainCents) : nil,
            sales: figures.sales.count > 0 ? CollectionCopy.signed(figures.sales.realisedDeltaCents) : nil,
            types: types(owned, names: category.typeNames).map { type in
                let cents = Self.value(of: type.pieces)
                return TypeShare(
                    id: type.key, name: type.name, count: CollectionCopy.pieces(type.pieces.count), value: cents.map(Self.whole),
                    share: figures.valueCents > 0 ? Double(cents ?? 0) / Double(figures.valueCents) : 0
                )
            },
            wish: nextWish(owned: owned),
            up: Self.mover(owned) { $0 > $1 },
            down: Self.mover(owned) { $0 < $1 }
        )
    }

    private func nextWish(owned: [CollectionLibrary.Piece]) -> Wish? {
        guard let wish = library.wishes.first(where: { $0.place.categoryKey == key }) else { return nil }
        let ready = Self.value(of: owned.filter { DesireLevel(clamping: $0.keep).rawValue <= 2 }) ?? 0
        let place = CategoryPathHelper.trailingSegments(of: wish.path, limit: 1)
        return Wish(
            id: wish.id, itemID: wish.itemID, name: wish.name,
            line: (place + [DesireToOwnLevel(clamping: wish.howSoon).summary]).joined(separator: ", "),
            cost: Self.whole(wish.costCents),
            readyToSell: ready > 0 ? CollectionCopy.readyToSell(worth: ready) : nil
        )
    }

    /// The first of these by what it gained or lost of what was paid. A piece that
    /// cost nothing has no share to speak of.
    ///
    /// - Parameter isFurther: whether the first share is further this way.
    private static func mover(
        _ pieces: [CollectionLibrary.Piece], isFurther: (Double, Double) -> Bool
    ) -> Mover? {
        let shares = pieces.compactMap { piece -> (piece: CollectionLibrary.Piece, share: Double)? in
            guard let value = piece.valueCents, piece.paidCents > 0 else { return nil }
            return (piece, Double(value - piece.paidCents) / Double(piece.paidCents))
        }
        guard let first = shares.max(by: { isFurther($1.share, $0.share) }),
              isFurther(first.share, 0), let percent = CollectionCopy.percent(first.share)
        else { return nil }
        return Mover(route: first.piece.route, name: first.piece.name, percent: percent)
    }

    // MARK: - Sections

    private func sections(
        _ organize: BrowseChoices.Organize, owned: [CollectionLibrary.Piece], names: [String: String]
    ) -> [Section] {
        let parts: [(id: String, name: String, kind: String, pieces: [CollectionLibrary.Piece])] = switch organize {
        case .type:
            types(owned, names: names).map { (Self.sectionID(ofType: $0.key), $0.name, CollectionCopy.type, $0.pieces) }
        case .keep:
            DesireLevel.allCases.reversed().map { level in
                (
                    "keep:\(level.rawValue)", level.summary, CollectionCopy.keepRating(level.rawValue),
                    owned.filter { DesireLevel(clamping: $0.keep) == level }
                )
            }
        case .value:
            [("value", CollectionCopy.allPieces, CollectionCopy.highestFirst, owned)]
        }

        var number = 1
        return parts.filter { !$0.pieces.isEmpty }.map { part in
            defer { number += part.pieces.count }
            return Section(
                id: part.id, name: part.name, line: CollectionCopy.section(part.kind, pieces: part.pieces.count),
                valueCents: Self.value(of: part.pieces), pieces: part.pieces, firstNumber: number,
                isOpen: !closed.contains(part.id)
            )
        }
    }

    private static func sectionID(ofType typeKey: String) -> String { "type:\(typeKey)" }

    /// Most valuable first, and those without a type last.
    private func types(
        _ owned: [CollectionLibrary.Piece], names: [String: String]
    ) -> [(key: String, name: String, pieces: [CollectionLibrary.Piece])] {
        Dictionary(grouping: owned, by: \.place.typeKey)
            .map { (key: $0, name: names[$0] ?? CollectionCopy.noType, pieces: $1) }
            .sorted { lhs, rhs in
                if lhs.key.isEmpty != rhs.key.isEmpty { return rhs.key.isEmpty }
                let left = Self.value(of: lhs.pieces) ?? 0, right = Self.value(of: rhs.pieces) ?? 0
                if left != right { return left > right }
                return CollectionLibrary.isNamedFirst(lhs.name, rhs.name) ?? (lhs.key < rhs.key)
            }
    }

    /// Nil when none has a value, which isn't $0.
    private static func value(of pieces: [CollectionLibrary.Piece]) -> Int? {
        let values = pieces.compactMap(\.valueCents)
        return values.isEmpty ? nil : values.reduce(0, +)
    }

    fileprivate static func whole(_ cents: Int) -> String { cents.formattedAsWholeCurrency(currencyCode: "USD") }
}
