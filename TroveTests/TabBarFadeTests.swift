import SwiftData
import SwiftUI
import Testing
import UIKit
@testable import Trove

/// G38 (`025` plan §14 D10): what scrolls fades to the page before it reaches
/// the tab bar, on every screen in a tab. Each is given the bar's room and no bar,
/// so nothing hides what it draws there. That the fade catches no tap is the UI
/// suite's.
@Suite("Tab bar fade", .serialized)
struct TabBarFadeTests {
    private static let height: CGFloat = 812
    /// Where the bar's top would be.
    private static let edge: CGFloat = height - 83

    /// Over a ground of `ink`: nothing 45 above the bar's top, then evenly more,
    /// the page alone from 23 below it to the bottom.
    ///
    /// Its mutations: the 45 as 30 → red; the 23 as 60 → red; the fade not
    /// reaching past the safe area → red.
    @Test(arguments: [UIUserInterfaceStyle.light, .dark])
    func theFadeRunsFrom45AboveTheBarTo23Below(mode: UIUserInterfaceStyle) async throws {
        let colors = mode == .light ? ThemeColors.light : .dark
        let edge = Self.edge
        let host = try await Self.screen(mode) {
            ZStack {
                colors.ink.ignoresSafeArea()
                Text("Contax T2")
            }
            .tabBarFade()
            .roomForTabBar()
        } awaiting: { ["Contax T2"] }
        defer { host.close() }

        let picture = try Drawing(host.picture())
        func share(at distance: CGFloat) -> Double {
            let pixel = picture.pixel(atX: 3, y: edge + distance)
            let (ink, page) = (colors.ink.resolve(in: .init()), colors.page.resolve(in: .init()))
            return (Double(pixel.red) / 255 - Double(ink.red)) / Double(page.red - ink.red)
        }
        for (distance, expected) in [(-60.0, 0.0), (-46, 0), (-28, 0.25), (-11, 0.5), (6, 0.75), (24, 1), (Double(Self.height - edge) - 1, 1)] {
            #expect(abs(share(at: distance) - expected) < 0.02, "\(share(at: distance)) of the page \(distance) from the bar's top")
        }
    }

    /// Scrolled to the middle, nothing shows under the bar. At the end the last
    /// thing is at least 45 above it, where the fade hasn't begun. The + button
    /// lies over the fade.
    ///
    /// Its mutations, each red: a screen without the fade; a page, or Plans,
    /// ending at 0 over the bar; the fade over the + button.
    @Test(arguments: Screen.allCases, [UIUserInterfaceStyle.light, .dark])
    func nothingShowsUnderTheBar(screen: Screen, mode: UIUserInterfaceStyle) async throws {
        let colors = mode == .light ? ThemeColors.light : .dark
        let container = try makeInMemoryContainer()
        try UITestSeed.look(into: container.mainContext, now: .now)
        let item = try #require(try container.mainContext.fetch(FetchDescriptor<Item>()).first { $0.name == "Hasselblad 500C/M" })
        let wanted = try #require(try container.mainContext.fetch(FetchDescriptor<WishlistItem>()).first { $0.name == "Leica M6" })
        if screen == .plans || screen == .wishlist {
            for number in 1...12 {
                let another = WishlistItem(name: "Mamiya \(number)")
                container.mainContext.insert(another)
                SellPlanStore.create(for: another, at: .now)
            }
        }
        let edge = Self.edge
        let host = try await Self.screen(mode, container: container) {
            NavigationStack {
                Group {
                    switch screen {
                    case .collection:
                        CollectionView(library: CollectionLibrary(modelContext: container.mainContext), syncMonitor: .notSyncing)
                    case .items: ItemListView(modelContext: container.mainContext)
                    case .itemPage: ItemDetailView(modelContext: container.mainContext, itemID: item.id)
                    case .wishlist: WishlistView(modelContext: container.mainContext)
                    case .wantedPage: WishlistDetailView(modelContext: container.mainContext, itemID: wanted.id)
                    case .plans: PlansView(modelContext: container.mainContext)
                    case .sellPlan: SellPlanView(modelContext: container.mainContext, wishlistItemID: wanted.id)
                    }
                }
                .roomForTabBar()
            }
        } awaiting: {
            switch screen {
            case .collection: ["Collection", "All items (temporary)"]
            case .items: ["Items", "Contax T2"]
            case .itemPage: ["YOUR VALUE", "$3,850"]
            case .wishlist: ["Wishlist", "Leica M6"]
            case .wantedPage: ["ESTIMATED COST", "$3,100"]
            case .plans: ["Plans", "Mamiya 1"]
            case .sellPlan: ["Leica M6", "$3,330"]
            }
        }
        defer { host.close() }

        // None on a page that fits.
        let room = max(0, try host.scrollRoom())
        for distance in [room / 2, room / 2 + 30, room] {
            try host.scroll(to: distance)
            _ = try await host.texts()
            // A list knows its whole height only once every row has been drawn.
            if distance == room {
                try host.scroll(to: max(0, host.scrollRoom()))
                _ = try await host.texts()
            }
            let picture = try Drawing(host.picture())
            let columns = Array(stride(from: 0.5, to: ScreenHost.width, by: 1))
            let shown = stride(from: edge + 23.5, to: Self.height, by: 1).flatMap { y in columns.map { picture.pixel(atX: $0, y: y) } }
                .filter { Perceptual.distance($0, colors.page) > 0.01 }
            #expect(shown.isEmpty, "\(shown.count) points under the bar aren't the page, scrolled \(distance)")

            if distance == room {
                let left = picture.ink(on: colors.page, from: 0, to: 250, above: edge)
                let last = try #require(left).maxY
                print("Fade, \(screen): the bar's top is at \(edge), the last content ends at \(last)")
                #expect(edge - last >= 45, "the last content ends \(edge - last) above the bar")
            }
            if screen == .items || screen == .wishlist {
                let button = picture.pixel(atX: ScreenHost.width - 26 - 28, y: edge - 28)
                #expect(Perceptual.distance(button, colors.brass) < 0.05, "the + button is \(button) low down")
            }
        }
    }

    enum Screen: CaseIterable { case collection, items, itemPage, wishlist, wantedPage, plans, sellPlan }

    private static func screen(
        _ mode: UIUserInterfaceStyle, container: ModelContainer? = nil,
        @ViewBuilder content: () -> some View, awaiting: () -> [String]
    ) async throws -> ScreenHost {
        let host = try ScreenHost(over: container ?? makeInMemoryContainer(), height: height, content: content)
        host.set(.large, mode)
        _ = try await host.texts(awaiting: awaiting())
        return host
    }
}
