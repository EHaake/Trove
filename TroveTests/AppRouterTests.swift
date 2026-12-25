import Foundation
import Testing
@testable import Trove

/// What each tab has open, and the ways from one tab to another.
@Suite("App router")
struct AppRouterTests {
    @Test func startsOnCollectionWithNothingOpen() {
        let router = AppRouter()
        #expect(router.selectedTab == .collection)
        #expect(router.collectionPath.isEmpty)
        #expect(router.wishlistItemID == nil)
        #expect(router.plansPath.isEmpty)
        #expect(router.topRequests.isEmpty)
    }

    /// The order the bar and `ContentView` lay them out in.
    @Test func thereAreThreeTabs() {
        #expect(AppRouter.Tab.allCases == [.collection, .wishlist, .plans])
    }

    // MARK: - From one tab to another

    /// Whatever Collection had open, the piece comes with its own category under
    /// it, so Back leads there.
    @Test func showingAPieceLeavesItsCategoryBehindIt() {
        let router = AppRouter()
        let id = UUID(), wish = UUID()
        router.selectedTab = .wishlist
        router.wishlistItemID = wish
        router.collectionPath = [.oldItems, .piece(UUID())]

        router.showPiece(id, categoryKey: "photo")

        #expect(router.selectedTab == .collection)
        #expect(router.collectionPath == [.category("photo"), .piece(id)])
        #expect(router.wishlistItemID == wish, "the tab it came from is left as it was")
    }

    @Test func showingAPlanOpensItAloneOnPlans() {
        let router = AppRouter()
        let id = UUID()
        router.collectionPath = [.oldItems]
        router.plansPath = [UUID()]

        router.showPlan(id)

        #expect(router.selectedTab == .plans)
        #expect(router.plansPath == [id])
        #expect(router.collectionPath == [.oldItems])
    }

    // MARK: - A tap on +

    @Test func plusAddsWhatTheTabHolds() {
        let router = AppRouter()
        #expect(router.adding == nil)
        for (tab, adding) in [(AppRouter.Tab.collection, AppRouter.Adding.piece(categoryKey: nil)), (.wishlist, .wish), (.plans, .plan)] {
            router.tapTab(tab)
            router.add()
            #expect(router.adding == adding, "on \(tab)")
        }
    }

    /// Only a category's own page gives the new piece its category: not a piece
    /// over it, not the page of pieces without one, and no other tab.
    @Test func plusStartsAPieceInTheCategoryOnTop() {
        let router = AppRouter()
        func added(over path: [AppRouter.CollectionRoute], on tab: AppRouter.Tab = .collection) -> AppRouter.Adding? {
            router.collectionPath = path
            router.selectedTab = tab
            router.add()
            return router.adding
        }
        #expect(added(over: [.category("music")]) == .piece(categoryKey: "music"))
        #expect(added(over: [.category("music"), .piece(UUID())]) == .piece(categoryKey: nil))
        #expect(added(over: [.category("")]) == .piece(categoryKey: nil))
        #expect(added(over: [.oldItems]) == .piece(categoryKey: nil))
        #expect(added(over: [.category("music")], on: .wishlist) == .wish)
    }

    /// Where a wish just added is seen, whatever was open.
    @Test func showingTheWishlistShowsItsList() {
        let router = AppRouter()
        let plan = UUID()
        router.selectedTab = .plans
        router.plansPath = [plan]
        router.wishlistItemID = UUID()

        router.showWishlist()

        #expect(router.selectedTab == .wishlist)
        #expect(router.wishlistItemID == nil)
        #expect(router.plansPath == [plan])
    }

    // MARK: - A tap in the tab bar (025, G55)

    /// Another tab opens as it was left, however deep.
    @Test func tappingAnotherTabShowsItAsItWasLeft() {
        let router = AppRouter()
        let wish = UUID(), plan = UUID()
        let path: [AppRouter.CollectionRoute] = [.category("music"), .piece(UUID())]
        router.collectionPath = path
        router.wishlistItemID = wish
        router.plansPath = [plan]

        for tab in [AppRouter.Tab.wishlist, .plans, .collection] {
            router.tapTab(tab)
            #expect(router.selectedTab == tab)
        }

        #expect(router.collectionPath == path)
        #expect(router.wishlistItemID == wish)
        #expect(router.plansPath == [plan])
        #expect(router.topRequests.isEmpty)
    }

    /// The current tab goes back to its first screen, from any depth and alone.
    /// Only the next tap asks for that screen's top.
    ///
    /// Mutation: `tapTab` returning early for the current tab → red.
    @Test func tappingTheCurrentTabGoesToItsFirstScreenThenToItsTop() {
        let router = AppRouter()
        func isAtFirstScreen(_ tab: AppRouter.Tab) -> Bool {
            switch tab {
            case .collection: router.collectionPath.isEmpty
            case .wishlist: router.wishlistItemID == nil
            case .plans: router.plansPath.isEmpty
            }
        }

        for tab in AppRouter.Tab.allCases {
            router.collectionPath = [.category("music"), .piece(UUID())]
            router.wishlistItemID = UUID()
            router.plansPath = [UUID()]
            router.selectedTab = tab
            let requests = router.topRequests

            router.tapTab(tab)
            #expect(router.selectedTab == tab)
            #expect(AppRouter.Tab.allCases.filter(isAtFirstScreen) == [tab], "a tap on \(tab)")
            #expect(router.topRequests == requests, "\(tab) was asked for its top on the way back")

            router.tapTab(tab)
            #expect(router.topRequests[tab] == 1 && router.topRequests.count == requests.count + 1)
        }
    }
}
