import Foundation
import Observation
import SwiftData

/// Which tab is showing, and what each tab has open.
///
/// A tab can't push onto a stack it doesn't own, so the paths are here and
/// `ContentView` binds them. Every push and every way from one tab to another
/// goes through them.
///
/// Holds plain arrays rather than a `NavigationPath` so it stays free of SwiftUI,
/// per CLAUDE.md.
@Observable
final class AppRouter {
    enum Tab: String, Hashable, CaseIterable {
        case collection
        case wishlist
        case plans
    }

    /// What Collection can push.
    enum CollectionRoute: Hashable {
        /// By `CategoryPlace.categoryKey`.
        case category(String)
        /// With its row wherever there is one, as two pieces can share an id. What
        /// knows only the id leaves it out.
        case piece(UUID, row: PersistentIdentifier? = nil)
        case wish(UUID)
        /// Every owned piece with no value.
        case unvalued
        /// Every sale.
        case sales
        /// The old list of every item, until the pages that replace it are built.
        case oldItems
    }

    /// What + is adding.
    enum Adding: Hashable, Identifiable {
        /// By `CategoryPlace.categoryKey`, or nil to start in none.
        case piece(categoryKey: String?)
        case wish
        case plan

        var id: Self { self }
    }

    var selectedTab: Tab = .collection

    var collectionPath: [CollectionRoute] = []

    /// The wanted item open on the Wishlist's stack, if any.
    var wishlistItemID: UUID?

    /// Plans pushed onto the Plans tab's stack, by wishlist entry id.
    var plansPath: [UUID] = []

    /// The add sheet that is up. `ContentView` shows it over every tab, and the
    /// lists read the store again when it goes.
    var adding: Adding?

    /// How often each tab was tapped while its first screen showed, which asks
    /// that screen for its top. `returnsToTop(on:to:)` answers.
    private(set) var topRequests: [Tab: Int] = [:]

    // MARK: - Intents

    /// A tap in the tab bar. Another tab opens as it was left. The current one
    /// goes back to its first screen, from any depth, and there to its top.
    func tapTab(_ tab: Tab) {
        guard tab == selectedTab else {
            selectedTab = tab
            return
        }
        switch tab {
        case .collection where !collectionPath.isEmpty: collectionPath = []
        case .wishlist where wishlistItemID != nil: wishlistItemID = nil
        case .plans where !plansPath.isEmpty: plansPath = []
        default: topRequests[tab, default: 0] += 1
        }
    }

    /// A tap on +: what the tab holds. On a category's page the new piece starts
    /// in that category.
    func add() {
        switch selectedTab {
        case .collection:
            // An empty key is the pieces that have no category.
            if case .category(let key) = collectionPath.last, !key.isEmpty {
                adding = .piece(categoryKey: key)
            } else {
                adding = .piece(categoryKey: nil)
            }
        case .wishlist: adding = .wish
        case .plans: adding = .plan
        }
    }

    /// Opens one piece over its category, so Back leads there from wherever the
    /// person was.
    func showPiece(_ id: UUID, categoryKey: String) {
        selectedTab = .collection
        collectionPath = [.category(categoryKey), .piece(id)]
    }

    /// The Wishlist's own list, where a wish just added is seen.
    func showWishlist() {
        selectedTab = .wishlist
        wishlistItemID = nil
    }

    /// Opens one sell plan, by its wishlist entry's id.
    func showPlan(_ id: UUID) {
        selectedTab = .plans
        plansPath = [id]
    }
}

extension CollectionLibrary.Piece {
    var route: AppRouter.CollectionRoute { .piece(itemID, row: id) }
}
