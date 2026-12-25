import Foundation
import Testing
@testable import Trove

@Suite("AppRouter")
struct AppRouterTests {
    @Test func startsOnTheOverviewTabWithNothingPending() {
        let router = AppRouter()

        #expect(router.selectedTab == .overview)
        #expect(router.itemsPath.isEmpty)
        #expect(router.itemsRequest == nil)
        #expect(router.topRequests.isEmpty)
    }

    @Test func showingACategorySwitchesTabsAndAsksForThatCategory() {
        let router = AppRouter()
        router.showItems(inCategory: "Photography/Cameras")

        #expect(router.selectedTab == .items)
        #expect(router.itemsRequest == .category("Photography/Cameras"))
    }

    @Test func showingUnvaluedItemsSwitchesTabsAndAsksForThem() {
        let router = AppRouter()
        router.showUnvaluedItems()

        #expect(router.selectedTab == .items)
        #expect(router.itemsRequest == .unvalued)
    }

    /// The Dashboard's Sold card lands here: the Items tab, at its root, with
    /// the Sold side asked for.
    @Test func showingTheSoldSideSwitchesTabsAndAsksForIt() {
        let router = AppRouter()
        router.showItem(UUID())

        router.showSoldItems()

        #expect(router.selectedTab == .items)
        #expect(router.itemsRequest == .sold)
        #expect(router.itemsPath.isEmpty)
    }

    /// Same contract as the narrowing requests: the list clears it once
    /// applied, so returning to the tab later doesn't flip the side back under
    /// someone who has since switched to Owned.
    @Test func theSoldRequestIsClearedOnceApplied() {
        let router = AppRouter()
        router.showSoldItems()
        router.clearItemsRequest()

        #expect(router.itemsRequest == nil)
        #expect(router.selectedTab == .items)
    }

    /// Opening an item must not leave the Sold side queued behind it, for the
    /// reason a pending filter can't be left: backing out would land on a side
    /// the user never asked for.
    @Test func openingAnItemClearsAPendingSoldRequest() {
        let router = AppRouter()
        router.showSoldItems()
        router.showItem(UUID())

        #expect(router.itemsRequest == nil)
    }

    @Test func showingOneItemPushesItOntoTheItemsStack() {
        let router = AppRouter()
        let id = UUID()
        router.showItem(id)

        #expect(router.selectedTab == .items)
        #expect(router.itemsPath == [id])
    }

    /// Arriving at a filtered list while an item screen is still on the stack
    /// would leave the user looking at the item, not the list they asked for.
    @Test func askingForAListPopsAnyItemAlreadyPushed() {
        let router = AppRouter()
        router.showItem(UUID())
        #expect(router.itemsPath.count == 1)

        router.showItems(inCategory: "Music/Amps")
        #expect(router.itemsPath.isEmpty)

        router.showItem(UUID())
        router.showUnvaluedItems()
        #expect(router.itemsPath.isEmpty)
    }

    /// Jumping straight to an item must not leave a filter queued behind it —
    /// backing out would land on a narrowed list the user never asked for.
    @Test func openingAnItemClearsAnyPendingFilter() {
        let router = AppRouter()
        router.showUnvaluedItems()
        router.showItem(UUID())

        #expect(router.itemsRequest == nil)
    }

    /// The list clears the request once it has applied it, so coming back to
    /// the tab later doesn't silently re-narrow what the user has since changed.
    @Test func aRequestIsClearedOnceApplied() {
        let router = AppRouter()
        router.showItems(inCategory: "Music/Amps")
        router.clearItemsRequest()

        #expect(router.itemsRequest == nil)
        // Clearing the request is not the same as leaving the tab.
        #expect(router.selectedTab == .items)
    }

    // MARK: - A tap in the tab bar (025, G55)

    /// Another tab opens as it was left, however deep.
    @Test func tappingAnotherTabShowsItAsItWasLeft() {
        let router = AppRouter()
        let item = UUID(), wish = UUID(), plan = UUID(), category = DashboardScope(path: "Music")
        router.itemsPath = [item]
        router.wishlistItemID = wish
        router.plansPath = [plan]
        router.overviewPath = [category]

        for tab in [AppRouter.Tab.items, .wishlist, .plans, .overview] {
            router.tapTab(tab)
            #expect(router.selectedTab == tab)
        }

        #expect(router.itemsPath == [item])
        #expect(router.wishlistItemID == wish)
        #expect(router.plansPath == [plan])
        #expect(router.overviewPath == [category])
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
            case .overview: router.overviewPath.isEmpty
            case .items: router.itemsPath.isEmpty
            case .wishlist: router.wishlistItemID == nil
            case .plans: router.plansPath.isEmpty
            }
        }

        for tab in AppRouter.Tab.allCases {
            router.overviewPath = [DashboardScope(path: "Music"), DashboardScope(path: "Music/Amps")]
            router.itemsPath = [UUID()]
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

    // MARK: - The Plans tab (009, G15)

    /// Fourth in the tab bar (criterion 5): the order `ContentView` lays the
    /// tabs out in follows this one.
    @Test func plansIsTheFourthAndLastTab() {
        #expect(AppRouter.Tab.allCases == [.overview, .items, .wishlist, .plans])
    }

    /// The Dashboard's Plans card lands here: the Plans tab, at its root,
    /// with the Active side asked for.
    ///
    /// Mutation: drop `wantsActivePlans = true` from `showActivePlans()` → red.
    @Test func showingActivePlansSwitchesTabsPopsAndRaisesTheFlag() {
        let router = AppRouter()
        #expect(!router.wantsActivePlans)
        router.plansPath = [UUID()]

        router.showActivePlans()

        #expect(router.selectedTab == .plans)
        #expect(router.plansPath.isEmpty)
        #expect(router.wantsActivePlans)
    }

    /// `PlansView` clears the flag once applied, so a later visit keeps the
    /// side the person has since chosen. Clearing is not leaving the tab.
    @Test func thePlansRequestIsClearedOnceApplied() {
        let router = AppRouter()
        router.showActivePlans()

        router.clearPlansRequest()

        #expect(!router.wantsActivePlans)
        #expect(router.selectedTab == .plans)
    }

    /// The Plans request touches nothing on the Items side.
    @Test func showingActivePlansLeavesTheItemsSideAlone() {
        let router = AppRouter()
        let id = UUID()
        router.showItem(id)

        router.showActivePlans()

        #expect(router.itemsPath == [id])
        #expect(router.itemsRequest == nil)
        #expect(!router.wantsAddItemForm)
    }

    @Test func aLaterRequestReplacesAnEarlierOne() {
        let router = AppRouter()
        router.showItems(inCategory: "Music/Amps")
        router.showUnvaluedItems()

        #expect(router.itemsRequest == .unvalued)
    }
}
