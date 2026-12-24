import SwiftData
import SwiftUI
import Testing
import UIKit
@testable import Trove

/// G38 (`025` plan §14 D10): what scrolls fades to the page before it reaches
/// the tab bar, on the Items list and an item's page. A real tab bar stands
/// under each. That the fade catches no tap is the UI suite's.
@Suite("Tab bar fade", .serialized)
struct TabBarFadeTests {
    private static let height: CGFloat = 812

    /// Over a ground of `ink`: nothing 45 above the bar's top, then evenly more,
    /// the page alone from 23 below it to the bottom.
    ///
    /// Its mutations: the 45 as 30 → red; the 23 as 60 → red; the fade not
    /// reaching past the safe area → red.
    @Test(arguments: [UIUserInterfaceStyle.light, .dark])
    func theFadeRunsFrom45AboveTheBarTo23Below(mode: UIUserInterfaceStyle) async throws {
        let colors = mode == .light ? ThemeColors.light : .dark
        let (host, edge) = try await Self.overATabBar(mode) {
            ZStack {
                colors.ink.ignoresSafeArea()
                Text("Contax T2")
            }
            .tabBarFade()
        } awaiting: { ["Contax T2"] }
        defer { host.close() }

        let picture = try Drawing(host.picture())
        // Beside the bar, which stands 20 or so in from the edges.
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
    /// Its mutations, each red: either screen without the fade; the page ending
    /// at 0 over the bar; the fade over the + button.
    @Test(arguments: [false, true], [UIUserInterfaceStyle.light, .dark])
    func nothingShowsUnderTheBar(isPage: Bool, mode: UIUserInterfaceStyle) async throws {
        let colors = mode == .light ? ThemeColors.light : .dark
        let container = try makeInMemoryContainer()
        try UITestSeed.look(into: container.mainContext, now: .now)
        let item = try #require(try container.mainContext.fetch(FetchDescriptor<Item>()).first { $0.name == "Hasselblad 500C/M" })
        let (host, edge) = try await Self.overATabBar(mode, container: container) {
            NavigationStack {
                if isPage {
                    ItemDetailView(modelContext: container.mainContext, itemID: item.id)
                } else {
                    ItemListView(modelContext: container.mainContext)
                }
            }
        } awaiting: { isPage ? ["YOUR VALUE", "$3,850"] : ["Items", "Contax T2"] }
        defer { host.close() }

        let room = try host.scrollRoom()
        for distance in [room / 2, room / 2 + 30, room] {
            try host.scroll(to: distance)
            _ = try await host.texts()
            let picture = try Drawing(host.picture())
            // At both sides of the bar and its shadow, where the rows' pictures
            // and money pass.
            let columns = Array(stride(from: 0.5, to: 75, by: 1)) + Array(stride(from: 300.5, to: ScreenHost.width, by: 1))
            let shown = stride(from: edge + 23.5, to: Self.height, by: 1).flatMap { y in columns.map { picture.pixel(atX: $0, y: y) } }
                .filter { Perceptual.distance($0, colors.page) > 0.01 }
            #expect(shown.isEmpty, "\(shown.count) points under the bar aren't the page, scrolled \(distance)")

            if distance == room {
                let left = picture.ink(on: colors.page, from: 0, to: 250, above: edge)
                let last = try #require(left).maxY
                print("Fade, \(isPage ? "page" : "list"): the bar's top is at \(edge), the last content ends at \(last)")
                #expect(edge - last >= 45, "the last content ends \(edge - last) above the bar")
            }
            if !isPage {
                let button = picture.pixel(atX: ScreenHost.width - 26 - 28, y: edge - 28)
                #expect(Perceptual.distance(button, colors.brass) < 0.05, "the + button is \(button) low down")
            }
        }
    }

    /// The content as one of two tabs, and where the bar's top is: the lower edge
    /// of the room the content is given.
    private static func overATabBar(
        _ mode: UIUserInterfaceStyle, container: ModelContainer? = nil,
        @ViewBuilder content: () -> some View, awaiting: () -> [String]
    ) async throws -> (ScreenHost, CGFloat) {
        let edge = Edge()
        let host = try ScreenHost(over: container ?? makeInMemoryContainer(), height: height) {
            TabView {
                Tab("Items", image: "TabItems") {
                    content().onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY } action: { edge.y = $0 }
                }
                Tab("Plans", image: "TabPlans") { Color.clear }
            }
        }
        host.set(.large, mode)
        _ = try await host.texts(awaiting: awaiting())
        return (host, edge.y)
    }

    private final class Edge { var y: CGFloat = 0 }
}
