import Foundation
import Observation
import SwiftData

/// The one reading of the collection that every page shares, so opening a
/// category doesn't fetch it all again. It reads the store and never writes.
///
/// What it hands out are plain copies: a page under another one can redraw after
/// its row was deleted, and reading a deleted model stops the app. The models
/// stay in here, behind ``item(_:)`` and ``wish(_:)``.
@Observable
final class CollectionLibrary {
    struct Piece: Identifiable {
        let id: PersistentIdentifier
        let itemID: UUID
        let name: String
        let path: String
        let serial: String?
        let keep: Int
        let valueCents: Int?
        let paidCents: Int
        let sale: Sale?
        let place: CategoryPlace
        /// Nil when it is on no line: owned and never valued.
        let worth: PieceWorth?
    }

    struct Wish: Identifiable {
        let id: PersistentIdentifier
        let itemID: UUID
        let name: String
        let path: String
        let place: CategoryPlace
        /// `DesireToOwnLevel`'s number: 3 is soonest.
        let howSoon: Int
        let costCents: Int
        let hasPlan: Bool
    }

    /// What some pieces are worth, what they cost, and what was sold.
    struct Figures: Equatable {
        /// Owned pieces.
        let count: Int
        let unvaluedCount: Int
        let valueCents: Int
        /// Valued pieces only, so that value less paid is the gain. Counting what
        /// the others cost would show a loss nobody made.
        let paidCents: Int
        let sales: SaleTotals

        var gainCents: Int { valueCents - paidCents }
    }

    struct CategoryFigures: Identifiable {
        /// `CategoryPlace.categoryKey`, empty for no category.
        let key: String
        let name: String
        let figures: Figures
        /// Of the collection's value, from 0 to 1.
        let share: Double
        /// The four most valuable owned pieces.
        fileprivate(set) var topPieces: [Piece]
        /// Up to three with a name, most valuable first.
        let mainTypes: [String]
        /// How each type is spelled, by `CategoryPlace.typeKey`.
        let typeNames: [String: String]

        var id: String { key }
    }

    /// Highest value first, the ones with no value last.
    private(set) var owned: [Piece] = []
    /// Newest sale first.
    private(set) var sold: [Piece] = []
    /// Not bought yet, soonest first.
    private(set) var wishes: [Wish] = []
    /// Those with a piece in them by value, then those all sold.
    private(set) var categories: [CategoryFigures] = []
    /// The whole collection's.
    private(set) var total = Figures([])
    private(set) var tints = CategoryTints(keys: [])
    private(set) var hasFailed = false
    /// The day the pieces' worth was worked out for.
    private(set) var today: Day
    /// Goes up when the store saved or an import landed. A page that is showing
    /// calls ``loadIfStale()`` when it moves; a covered one waits.
    private(set) var changes = 0

    /// By key. The name of a category whose last piece has gone stays, since its
    /// page can still be open, and + there still adds to it.
    private var categoryNames: [String: String] = [:]
    private var items: [PersistentIdentifier: Item] = [:]
    private var wishItems: [PersistentIdentifier: WishlistItem] = [:]

    /// True until the first load, and after one that failed or that read a change
    /// not saved yet.
    @ObservationIgnored private var isStale = true

    @ObservationIgnored private let modelContext: ModelContext
    @ObservationIgnored private let syncMonitor: SyncMonitor
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private let timeZone: TimeZone
    @ObservationIgnored private let fetch: (ModelContext) throws -> Rows

    /// `nonisolated(unsafe)` for `SyncMonitor.observer`'s reason: written once in
    /// `init` and read once in `deinit`.
    @ObservationIgnored private nonisolated(unsafe) var saveObserver: (any NSObjectProtocol)?

    typealias Rows = (items: [Item], wishes: [WishlistItem])

    /// - Parameter fetch: reads the store, and is there for the tests, as a fetch
    ///   can't be made to fail.
    init(
        modelContext: ModelContext,
        syncMonitor: SyncMonitor = .notSyncing,
        now: @escaping () -> Date = Date.init,
        timeZone: TimeZone = .autoupdatingCurrent,
        fetch: @escaping (ModelContext) throws -> Rows = { try CollectionLibrary.fetchRows(in: $0) }
    ) {
        self.modelContext = modelContext
        self.syncMonitor = syncMonitor
        self.now = now
        self.timeZone = timeZone
        self.fetch = fetch
        today = Day(now(), timeZone: timeZone)

        // No queue: the block then runs inside the save, before anything can
        // redraw with a row the save deleted.
        saveObserver = NotificationCenter.default.addObserver(
            forName: ModelContext.didSave, object: modelContext, queue: nil
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.storeChanged(stored: nil) }
        }
        watchSync()
    }

    deinit {
        if let saveObserver { NotificationCenter.default.removeObserver(saveObserver) }
    }

    // MARK: - Loading

    func loadIfStale() {
        guard isStale || Day(now(), timeZone: timeZone) != today else { return }
        load()
    }

    func load() {
        today = Day(now(), timeZone: timeZone)
        do {
            let rows = try fetch(modelContext)
            apply(items: rows.items, wishes: rows.wishes)
            hasFailed = false
            // What was read can include a change nobody has saved, such as a
            // refused delete, and taking that back sends no save to hear of.
            isStale = modelContext.hasChanges
        } catch {
            apply(items: [], wishes: [])
            hasFailed = true
            isStale = true
        }
    }

    static func fetchRows(in context: ModelContext) throws -> Rows {
        var items = FetchDescriptor<Item>()
        items.relationshipKeyPathsForPrefetching = [\.valueHistory, \.photos]
        let wishes = FetchDescriptor<WishlistItem>(predicate: #Predicate { $0.boughtDate == nil })
        return (try context.fetch(items), try context.fetch(wishes))
    }

    private func apply(items: [Item], wishes: [WishlistItem]) {
        self.items = Dictionary(uniqueKeysWithValues: items.map { ($0.persistentModelID, $0) })
        wishItems = Dictionary(uniqueKeysWithValues: wishes.map { ($0.persistentModelID, $0) })

        owned = items.filter { !$0.isSold }.map(piece).sorted(by: Self.isMoreValuable)
        sold = items.filter(\.isSold).sorted(by: SaleOrder.newestFirst).map(piece)
        self.wishes = wishes.sorted(by: Self.isSooner).map(Self.wish)
        total = Figures(items)
        categories = makeCategories(items)
        tints = CategoryTints(keys: Set((owned + sold).map(\.place.categoryKey) + self.wishes.map(\.place.categoryKey)))
    }

    private func piece(_ item: Item) -> Piece {
        Piece(
            id: item.persistentModelID,
            itemID: item.id,
            name: item.name,
            path: item.categoryPath,
            serial: item.serialNumber,
            keep: item.desireToKeep,
            valueCents: item.currentValueCents,
            paidCents: item.purchasePriceCents,
            sale: item.sale,
            place: CategoryPlace(path: item.categoryPath),
            worth: PieceWorth(ItemFacts(item, timeZone: timeZone), today: today)
        )
    }

    private static func wish(_ wish: WishlistItem) -> Wish {
        Wish(
            id: wish.persistentModelID,
            itemID: wish.id,
            name: wish.name,
            path: wish.categoryPath,
            place: CategoryPlace(path: wish.categoryPath),
            howSoon: wish.desireToOwn,
            costCents: wish.estimatedCostCents,
            hasPlan: wish.hasSellPlan
        )
    }

    private func makeCategories(_ items: [Item]) -> [CategoryFigures] {
        let names = Self.shownNames(items)
        categoryNames.merge(names.categories) { $1 }
        let ownedByKey = Dictionary(grouping: owned, by: \.place.categoryKey)
        return Dictionary(grouping: items) { CategoryPlace(path: $0.categoryPath).categoryKey }
            .map { key, items in
                let figures = Figures(items)
                let pieces = ownedByKey[key] ?? []
                let typeNames = names.types[key] ?? [:]
                return CategoryFigures(
                    key: key,
                    name: names.categories[key] ?? CollectionCopy.noCategory,
                    figures: figures,
                    share: total.valueCents > 0 ? Double(figures.valueCents) / Double(total.valueCents) : 0,
                    topPieces: Array(pieces.prefix(4)),
                    mainTypes: Self.mainTypes(of: pieces, names: typeNames),
                    typeNames: typeNames
                )
            }
            .sorted(by: Self.isListedFirst)
    }

    /// The spelling each category and type is shown with: its earliest created
    /// piece's, owned or sold. By id when two were created at once, so that every
    /// load and every device agrees.
    private static func shownNames(
        _ items: [Item]
    ) -> (categories: [String: String], types: [String: [String: String]]) {
        let oldestFirst = items.sorted {
            ($0.createdAt, $0.id.uuidString) < ($1.createdAt, $1.id.uuidString)
        }
        var categories: [String: String] = [:]
        var types: [String: [String: String]] = [:]
        for item in oldestFirst {
            let place = CategoryPlace(path: item.categoryPath)
            if place.categoryKey.isEmpty {
                categories[""] = CollectionCopy.noCategory
            } else if categories[place.categoryKey] == nil {
                categories[place.categoryKey] = place.categoryName
            }
            if types[place.categoryKey]?[place.typeKey] == nil {
                let name = place.typeKey.isEmpty ? CollectionCopy.noType : place.typeName
                types[place.categoryKey, default: [:]][place.typeKey] = name
            }
        }
        return (categories, types)
    }

    private static func mainTypes(of pieces: [Piece], names: [String: String]) -> [String] {
        var values: [String: Int] = [:]
        for piece in pieces where !piece.place.typeKey.isEmpty {
            values[piece.place.typeKey, default: 0] += piece.valueCents ?? 0
        }
        let sorted = values.sorted { lhs, rhs in
            if lhs.value != rhs.value { return lhs.value > rhs.value }
            return isNamedFirst(lhs.key, rhs.key) ?? (lhs.key < rhs.key)
        }
        return sorted.prefix(3).compactMap { names[$0.key] }
    }

    // MARK: - Order

    private static func isMoreValuable(_ lhs: Piece, _ rhs: Piece) -> Bool {
        if lhs.valueCents != rhs.valueCents {
            guard let left = lhs.valueCents else { return false }
            guard let right = rhs.valueCents else { return true }
            return left > right
        }
        return isNamedFirst(lhs.name, rhs.name) ?? (lhs.itemID.uuidString < rhs.itemID.uuidString)
    }

    /// The Wishlist's own order for "How soon".
    private static func isSooner(_ lhs: WishlistItem, _ rhs: WishlistItem) -> Bool {
        lhs.desireToOwn == rhs.desireToOwn
            ? ManualOrderHelper.areInCustomOrder(lhs, rhs)
            : lhs.desireToOwn > rhs.desireToOwn
    }

    private static func isListedFirst(_ lhs: CategoryFigures, _ rhs: CategoryFigures) -> Bool {
        let (left, right) = (lhs.figures, rhs.figures)
        if (left.count > 0) != (right.count > 0) { return left.count > 0 }
        if left.valueCents != right.valueCents { return left.valueCents > right.valueCents }
        return isNamedFirst(lhs.name, rhs.name) ?? (lhs.key < rhs.key)
    }

    /// Nil when the names are the same but for case.
    static func isNamedFirst(_ lhs: String, _ rhs: String) -> Bool? {
        switch lhs.localizedCaseInsensitiveCompare(rhs) {
        case .orderedAscending: true
        case .orderedDescending: false
        case .orderedSame: nil
        }
    }

    /// As the category is shown, or nil when it has held nothing since launch.
    func name(ofCategory key: String) -> String? { categoryNames[key] }

    // MARK: - The rows themselves

    /// Nil once the row is deleted. Ask each time it is drawn, and draw nothing
    /// for nil.
    func item(_ id: PersistentIdentifier) -> Item? {
        items[id].flatMap { Self.isDead($0) ? nil : $0 }
    }

    func wish(_ id: PersistentIdentifier) -> WishlistItem? {
        wishItems[id].flatMap { Self.isDead($0) ? nil : $0 }
    }

    /// Deleted and not saved yet, or deleted by a save, which leaves it without a
    /// context.
    private static func isDead(_ row: some PersistentModel) -> Bool {
        row.isDeleted || row.modelContext == nil
    }

    // MARK: - Changes

    /// Calls ``storeChanged(stored:)`` each time an import lands or the monitor
    /// settles. Observation reports a change before it is made, hence the task.
    private func watchSync() {
        withObservationTracking {
            _ = (syncMonitor.completedImports, syncMonitor.settledCount)
        } onChange: { [weak self] in
            Task { @MainActor in
                guard let self else { return }
                self.watchSync()
                // A row another device deleted looks alive here, so the store is
                // asked what is left: the identifiers alone, and no rows.
                self.storeChanged(stored: self.storedIdentifiers())
            }
        }
    }

    private func storedIdentifiers() -> Set<PersistentIdentifier>? {
        guard let items = try? modelContext.fetchIdentifiers(FetchDescriptor<Item>()),
              let wishes = try? modelContext.fetchIdentifiers(FetchDescriptor<WishlistItem>())
        else { return nil }
        return Set(items + wishes)
    }

    /// Deleted rows and their copies go at once, since a covered page can draw
    /// them before it loads. The figures wait for the load.
    ///
    /// - Parameter stored: every row the store has, or nil when only this
    ///   context's own deletes are in question.
    private func storeChanged(stored: Set<PersistentIdentifier>?) {
        isStale = true

        func isGone(_ row: some PersistentModel) -> Bool {
            // Its identifier now: the one it was loaded under is temporary if it
            // hadn't been saved.
            Self.isDead(row) || stored.map { !$0.contains(row.persistentModelID) } ?? false
        }
        let goneItems = Set(items.filter { isGone($0.value) }.keys)
        if !goneItems.isEmpty {
            items = items.filter { !goneItems.contains($0.key) }
            owned.removeAll { goneItems.contains($0.id) }
            sold.removeAll { goneItems.contains($0.id) }
            for index in categories.indices {
                categories[index].topPieces.removeAll { goneItems.contains($0.id) }
            }
        }
        let goneWishes = Set(wishItems.filter { isGone($0.value) }.keys)
        if !goneWishes.isEmpty {
            wishItems = wishItems.filter { !goneWishes.contains($0.key) }
            wishes.removeAll { goneWishes.contains($0.id) }
        }

        changes += 1
    }
}

extension CollectionLibrary.Figures {
    init(_ items: [Item]) {
        let owned = items.filter { !$0.isSold }
        let valued = owned.filter { $0.currentValueCents != nil }
        self.init(
            count: owned.count,
            unvaluedCount: owned.count - valued.count,
            valueCents: valued.compactMap(\.currentValueCents).reduce(0, +),
            paidCents: valued.reduce(0) { $0 + $1.purchasePriceCents },
            sales: SaleOutcome.totals(over: items)
        )
    }
}
