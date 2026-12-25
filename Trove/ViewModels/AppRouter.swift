import Foundation
import Observation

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
        case piece(UUID)
        /// The old list of every item, until the pages that replace it are built.
        case oldItems
    }

    var selectedTab: Tab = .collection

    var collectionPath: [CollectionRoute] = []

    /// The wanted item open on the Wishlist's stack, if any.
    var wishlistItemID: UUID?

    /// Plans pushed onto the Plans tab's stack, by wishlist entry id.
    var plansPath: [UUID] = []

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

    /// Opens one piece over its category, so Back leads there from wherever the
    /// person was.
    func showPiece(_ id: UUID, categoryKey: String) {
        selectedTab = .collection
        collectionPath = [.category(categoryKey), .piece(id)]
    }

    /// Opens one sell plan, by its wishlist entry's id.
    func showPlan(_ id: UUID) {
        selectedTab = .plans
        plansPath = [id]
    }
}
