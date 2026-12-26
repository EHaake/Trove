import SwiftData
import SwiftUI
import Testing
@testable import Trove

/// A gain, a loss, or neither, and the color each place draws it in (`025`
/// T013a). A row draws it in none, but among sales alone.
@Suite("Gain, loss or neither", .serialized)
struct GainOrLossTests {
    /// Its mutations: `==` 0 read as a gain, or as a loss → red.
    @Test(arguments: [(-1, GainOrLoss.loss), (0, .neither), (1, .gain)])
    func theSignDecides(deltaCents: Int, change: GainOrLoss) {
        #expect(GainOrLoss(deltaCents: deltaCents) == change)
    }

    /// Every place that colors a difference.
    enum Place: CaseIterable {
        case itemPage, soldMark, collectionChange, collectionGain, collectionSales, collectionCategory, categorySales, saleRow

        /// What VoiceOver calls the element it is in. Collection says one more
        /// than once.
        var element: String? {
            switch self {
            case .itemPage, .soldMark: nil
            case .collectionChange: "Total value, "
            case .collectionGain: "Gain, "
            case .collectionSales: "From sales, "
            case .collectionCategory: "Photography, "
            case .categorySales: "Made on sales, "
            case .saleRow: "Contax T2, "
            }
        }

        /// Where in the element, away from what else it draws.
        func part(of frame: CGRect) -> CGRect {
            switch self {
            case .collectionChange: CGRect(x: frame.minX, y: frame.maxY - 22, width: frame.width, height: 22)
            // Under the value, at the right.
            case .collectionCategory: CGRect(x: 290, y: frame.minY + 50, width: 60, height: 24)
            // The figure, between the rule and the line under it.
            case .categorySales: CGRect(x: frame.minX, y: frame.minY + 30, width: frame.width, height: 64)
            // Under the price.
            case .saleRow: CGRect(x: 280, y: frame.midY, width: 70, height: frame.maxY - frame.midY - 4)
            default: frame
            }
        }
    }

    /// The color as drawn: where a gain draws green, a loss draws red and a zero
    /// draws `muted`, and none of them another's color or a figure's.
    ///
    /// Its mutations: a zero mapped to green, or to `ink` → red, all; each place back on
    /// its own `< 0 ? red : green` → red, that one.
    @Test(arguments: Place.allCases, [UIUserInterfaceStyle.light, .dark])
    func eachPlaceDrawsAZeroInNeitherColor(place: Place, mode: UIUserInterfaceStyle) async throws {
        let colors = mode == .light ? ThemeColors.light : .dark
        let (gain, room) = try await picture(of: place, deltaCents: 20_000, mode)
        let part = try #require(
            gain.box(of: colors.green, in: room),
            "a gain isn't green"
        ).insetBy(dx: -1, dy: -1)

        for (change, expected) in [(20_000, colors.green), (-20_000, colors.red), (0, colors.muted)] {
            let drawing = change > 0 ? gain : try await picture(of: place, deltaCents: change, mode).drawing
            let drawn = [colors.green, colors.red, colors.muted, colors.ink].filter { drawing.box(of: $0, in: part) != nil }
            #expect(drawn == [expected], "\(place), \(change) cents")
        }
    }

    /// G31: a row says a gain or a loss in words, with its sign, and draws the
    /// line in `muted`, its trend arrow too.
    ///
    /// Its mutation: either row's line back on the color rule → red, that row's
    /// gain and loss, both modes.
    @Test(arguments: [false, true], [ContrastTests.Palette.light, .dark])
    func aRowDrawsNoGreenAndNoRed(isSold: Bool, palette: ContrastTests.Palette) throws {
        let theme: Theme = palette == .light ? .light : .dark
        for deltaCents in [20_000, -20_000] {
            let item = Item(name: "Contax T2", purchasePriceCents: 120_000 - deltaCents, currentValueCents: 120_000)
            item.sale = isSold ? Sale(date: Date(timeIntervalSince1970: 1_780_000_000), priceCents: 120_000, location: nil, note: nil) : nil
            let row = Group {
                if isSold { SoldItemRow(item: item) } else { ItemRow(item: item, trend: deltaCents > 0 ? .up : .down) }
            }
            // Past the drawing, whose shading has colors of its own.
            let words = CGRect(x: 60, y: 0, width: 263, height: 66)
            let drawing = try Drawing(row.frame(width: 323), theme, .large)
            let drawn = [theme.colors.green, theme.colors.red].filter { drawing.box(of: $0, in: words) != nil }
            #expect(drawn.isEmpty, "\(deltaCents) cents draws \(drawn)")
            let line = try #require(drawing.box(of: theme.colors.muted, in: CGRect(x: 180, y: 36, width: 143, height: 24)))
            #expect(line.maxX > 318, "nothing muted under the price: \(line)")
        }
    }

    /// One place on a phone, showing this difference. Only what was paid
    /// changes, so everything else on the screen stays where it is. With it, the
    /// part of the screen the difference is in.
    private func picture(
        of place: Place, deltaCents: Int, _ mode: UIUserInterfaceStyle
    ) async throws -> (drawing: Drawing, room: CGRect) {
        let worth = 120_000
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        let item = Item(name: "Contax T2", categoryPath: "Photography/Cameras", purchasePriceCents: worth - deltaCents)
        context.insert(item)
        switch place {
        case .itemPage, .collectionChange, .collectionGain, .collectionCategory:
            item.setCurrentValue(worth, at: item.updatedAt)
        case .soldMark, .collectionSales, .categorySales, .saleRow:
            item.sale = Sale(date: Date(timeIntervalSince1970: 1_780_000_000), priceCents: worth, location: nil, note: nil)
        }
        try context.save()

        // Collection's first category is lower than a phone is tall.
        let host = try ScreenHost(over: container, height: place == .collectionCategory ? 1_000 : 812) {
            NavigationStack {
                if place.element == nil {
                    ItemDetailView(modelContext: context, itemID: item.id)
                } else if place == .categorySales {
                    CategoryView(
                        key: "photography", library: CollectionLibrary(modelContext: context), choices: ScreenHost.freshChoices(),
                        modelContext: context
                    )
                } else if place == .saleRow {
                    PieceListView(.sales, library: CollectionLibrary(modelContext: context), modelContext: context)
                } else {
                    CollectionView(
                        library: CollectionLibrary(modelContext: context), choices: ScreenHost.freshChoices(),
                        syncMonitor: .notSyncing
                    )
                }
            }
        }
        defer { host.close() }
        host.set(.large, mode)
        if place == .categorySales { try await host.tap("Sold") }
        let words = words(at: place, deltaCents: deltaCents)
        let texts = try await host.texts(awaiting: [words])
        try #require(texts.contains { $0.string == words }, "\"\(words)\" isn't drawn, only \(texts.map(\.string))")
        var room = CGRect(x: 0, y: 0, width: ScreenHost.width, height: 812)
        if let name = place.element {
            let element = await host.elements().first { $0.accessibilityLabel?.hasPrefix(name) == true }
            room = place.part(of: try #require(element, "nothing says \(name)").accessibilityFrame)
        }
        return (try Drawing(host.picture()), room)
    }

    private func words(at place: Place, deltaCents: Int) -> String {
        let sign = deltaCents < 0 ? "\u{2212}\u{2060}" : "+"
        let amount = abs(deltaCents) / 100
        return switch place {
        case .itemPage:
            deltaCents == 0 ? "No change since you paid $1,200" : "\(sign)$\(amount) since you paid $\(deltaCents > 0 ? "1,000" : "1,400")"
        case .collectionChange: "\(deltaCents == 0 ? "No change" : "\(sign)$\(amount)") in value over the past 3 years"
        case .collectionGain, .collectionSales, .categorySales: "\(sign)$\(amount)"
        case .collectionCategory: deltaCents == 0 ? "No change" : "\(sign)$\(amount)"
        case .saleRow: deltaCents == 0 ? "At cost" : "\(sign)$\(amount)"
        case .soldMark: deltaCents > 0 ? "Gain $200 vs paid" : deltaCents < 0 ? "Loss $200 vs paid" : "At cost"
        }
    }
}
