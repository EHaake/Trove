import SwiftData
import SwiftUI
import Testing
@testable import Trove

/// A gain, a loss, or neither, and the color each place draws it in (`025`
/// T013a).
@Suite("Gain, loss or neither", .serialized)
struct GainOrLossTests {
    /// Its mutations: `==` 0 read as a gain, or as a loss → red.
    @Test(arguments: [(-1, GainOrLoss.loss), (0, .neither), (1, .gain)])
    func theSignDecides(deltaCents: Int, change: GainOrLoss) {
        #expect(GainOrLoss(deltaCents: deltaCents) == change)
    }

    /// Every place that colors a difference.
    enum Place: CaseIterable {
        case itemRow, itemPage, soldRow, soldMark, soldTotals, overviewGain, overviewSoldCard

        /// How far down the screen the difference can be. Below the Sold side's
        /// totals its rows say the same thing again.
        var end: CGFloat { self == .soldTotals ? 220 : 812 }
    }

    /// The color as drawn: where a gain draws green, a loss draws red and a zero
    /// draws `muted`, and none of them another's color or a figure's.
    ///
    /// Its mutations: a zero mapped to green, or to `ink` → red, all seven; each place back on
    /// its own `< 0 ? red : green` → red, that one.
    @Test(arguments: Place.allCases, [UIUserInterfaceStyle.light, .dark])
    func eachPlaceDrawsAZeroInNeitherColor(place: Place, mode: UIUserInterfaceStyle) async throws {
        let colors = mode == .light ? ThemeColors.light : .dark
        let gain = try await picture(of: place, deltaCents: 20_000, mode)
        let part = try #require(
            gain.box(of: colors.green, in: CGRect(x: 0, y: 0, width: ScreenHost.width, height: place.end)),
            "a gain isn't green"
        ).insetBy(dx: -1, dy: -1)

        for (change, expected) in [(20_000, colors.green), (-20_000, colors.red), (0, colors.muted)] {
            let drawing = change > 0 ? gain : try await picture(of: place, deltaCents: change, mode)
            let drawn = [colors.green, colors.red, colors.muted, colors.ink].filter { drawing.box(of: $0, in: part) != nil }
            #expect(drawn == [expected], "\(place), \(change) cents")
        }
    }

    /// One place on a phone, showing this difference. Only what was paid
    /// changes, so everything else on the screen stays where it is.
    private func picture(of place: Place, deltaCents: Int, _ mode: UIUserInterfaceStyle) async throws -> Drawing {
        let worth = 120_000
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        let item = Item(name: "Contax T2", categoryPath: "Photography/Cameras", purchasePriceCents: worth - deltaCents)
        context.insert(item)
        switch place {
        case .itemRow, .itemPage, .overviewGain:
            item.setCurrentValue(worth, at: item.updatedAt)
        case .soldRow, .soldMark, .soldTotals, .overviewSoldCard:
            item.sale = Sale(date: Date(timeIntervalSince1970: 1_780_000_000), priceCents: worth, location: nil, note: nil)
        }
        // Owned and not valued, so the Overview has a page to draw the card on.
        if place == .overviewSoldCard { context.insert(Item(name: "Rega Planar 3", purchasePriceCents: 45_000)) }
        try context.save()

        let router = AppRouter()
        if place == .soldTotals { router.showSoldItems() }
        let host = try ScreenHost(over: container, router: router, height: 812) {
            NavigationStack {
                switch place {
                case .itemRow: ItemRow(item: item).atTheTop()
                case .itemPage, .soldMark: ItemDetailView(modelContext: context, itemID: item.id)
                case .soldRow: SoldItemRow(item: item).atTheTop()
                case .soldTotals: ItemListView(modelContext: context)
                case .overviewGain, .overviewSoldCard: DashboardView(modelContext: context)
                }
            }
        }
        defer { host.close() }
        host.set(.large, mode)
        let words = words(at: place, deltaCents: deltaCents)
        let texts = try await host.texts(awaiting: [words])
        try #require(texts.contains { $0.string == words }, "\"\(words)\" isn't drawn, only \(texts.map(\.string))")
        return try Drawing(host.picture())
    }

    private func words(at place: Place, deltaCents: Int) -> String {
        let sign = deltaCents < 0 ? "\u{2212}" : "+"
        let amount = abs(deltaCents) / 100
        return switch place {
        case .itemRow: "\(sign)\(amount) vs paid"
        case .itemPage: deltaCents > 0 ? "+200 · +20%" : deltaCents < 0 ? "\u{2212}200 · \u{2212}14%" : "+0 · +0%"
        case .soldRow, .soldMark: deltaCents > 0 ? "Gain $200 vs paid" : deltaCents < 0 ? "Loss $200 vs paid" : "At cost"
        case .soldTotals: "1 SOLD · $1,200 · \(sign)$\(amount) VS PAID"
        case .overviewGain: "\(sign)$\(amount)"
        case .overviewSoldCard: "\(sign)$\(amount) vs paid"
        }
    }
}

private extension View {
    /// Centered, a row moves when another suite's keyboard comes up.
    func atTheTop() -> some View {
        padding(ThemeMetrics.standard.gutter).frame(maxHeight: .infinity, alignment: .top)
    }
}
