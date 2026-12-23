import CoreGraphics
import Foundation
import SwiftUI
import Testing
@testable import Trove

/// The trend arrow in pixels: `muted` in both directions and both modes, told
/// apart by its shape, and nothing at all for a flat or absent trend.
@Suite("TrendArrow render")
struct TrendArrowRenderTests {
    /// Its mutations: the arrows back in green and red → red, all four; both
    /// pointing up → red, the falling ones.
    @Test(arguments: [MarketTrend.up, .down], [ContrastTests.Palette.light, .dark])
    func anArrowIsMutedAndPointsItsWay(trend: MarketTrend, palette: ContrastTests.Palette) throws {
        let theme: Theme = palette == .light ? .light : .dark
        // Large enough to tell its edges.
        let arrow = try Drawing(TrendArrow(trend: trend).padding(4), theme, .accessibility5)
        let ink = try #require(arrow.box(of: theme.colors.muted), "a \(trend) arrow draws no muted ink")
        #expect(arrow.box(of: theme.colors.green) == nil && arrow.box(of: theme.colors.red) == nil)

        func width(atY y: CGFloat) -> CGFloat {
            arrow.box(of: theme.colors.muted, in: CGRect(x: 0, y: y, width: arrow.size.width, height: 1))?.width ?? 0
        }
        let top = width(atY: ink.minY + 2), bottom = width(atY: ink.maxY - 3)
        #expect(trend == .up ? top < bottom : top > bottom, "a \(trend) arrow is \(top) wide at the top, \(bottom) at the bottom")
    }

    /// Measured positively, so "flat draws nothing" is falsifiable: the host
    /// is exactly as wide with a flat arrow in it as without one, while an
    /// arrow that *does* draw widens the same host. Without that second half
    /// the test would pass over a `TrendArrow` that had been deleted.
    @Test(arguments: [MarketTrend.flat, nil])
    func aFlatOrAbsentTrendTakesNoRoomInTheRow(trend: MarketTrend?) throws {
        let bare = try width(of: HStack { Text("X") })
        let withArrow = try width(of: HStack { Text("X"); TrendArrow(trend: trend) })
        let withRise = try width(of: HStack { Text("X"); TrendArrow(trend: .up) })

        #expect(withArrow == bare, "a \(String(describing: trend)) arrow took \(withArrow - bare) points of the row")
        #expect(withRise > bare, "the control failed: even a rising arrow took no room, so this measures nothing")
    }

    private func width(of view: some View) throws -> Int {
        try #require(renderBitmap(view), "ImageRenderer produced nothing to measure.").width
    }
}

/// Where the arrow is drawn — the half the render tests can't see, since a
/// row that never composes a `TrendArrow` renders perfectly well.
///
/// The item row carries it whether or not the item is valued (the trend
/// describes the market, not the person's own figure), the wanted row carries exactly one and carries it *after* the cost,
/// and both lists hand their view model's trend to the row rather than
/// leaving the parameter at its default.
@Suite("TrendArrow wiring")
struct TrendArrowWiringTests {
    /// Read from the drawn row: a trend moves the words beside it.
    ///
    /// Its mutations: the arrow only beside a value → red, the unvalued row; the
    /// arrow gone → red, both.
    @Test(arguments: [54_000, nil])
    func theItemRowDrawsTheArrowWithAndWithoutAValue(valueCents: Int?) throws {
        let item = Item(name: "Contax T2", purchasePriceCents: 69_000, currentValueCents: valueCents)
        func words(_ trend: MarketTrend?) throws -> CGFloat {
            let row = try Drawing(ItemRow(item: item, trend: trend).frame(width: 323), .light, .large)
            // The line under the price, right of the name.
            return try #require(row.box(of: ThemeColors.light.muted, in: CGRect(x: 200, y: 20, width: 123, height: 40))).minX
        }
        #expect(try words(.up) < words(nil) - 9, "no rising arrow in the row")
        #expect(try words(.flat) == words(nil), "a flat trend draws something")
    }

    @Test func theWantedRowDrawsOneArrowAfterTheCost() throws {
        let code = try SourceScan.production("Trove/Views/Wishlist/WishlistView.swift")
        let arrows = code.ranges(of: "TrendArrow(trend:")
        try #require(arrows.count == 1, "the wanted row draws \(arrows.count) arrows — Decision 8 gives it one mark and no other")

        let cost = try #require(
            code.range(of: "Text(item.estimatedCostCents"),
            "the cost the arrow sits beside is gone"
        )
        #expect(arrows[0].lowerBound > cost.upperBound, "the arrow reads before the cost, whose own label should come first")
    }

    /// The Items list's is read from its rows, in `ItemListScreenTests`.
    @Test func theWishlistHandsItsRowsTheViewModelsTrend() throws {
        let code = try SourceScan.production("Trove/Views/Wishlist/WishlistView.swift")
        #expect(
            code.contains("trend: viewModel.trend(for:"),
            "the row is built without a trend, so every arrow would be the parameter's nil default"
        )
    }
}
