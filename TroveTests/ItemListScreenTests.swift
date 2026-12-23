import SwiftData
import SwiftUI
import Testing
@testable import Trove

/// The Items list as a whole screen (`025` T011).
@Suite("Items list screen", .serialized)
struct ItemListScreenTests {
    /// Criterion 5: a row starts where the title does. The title's "I" stands a
    /// little inside its own box, which is all the difference allowed.
    ///
    /// Its mutation: the rows' leading inset back at 14 → red.
    @Test(arguments: [UIUserInterfaceStyle.light, .dark])
    func aRowStartsWhereTheTitleDoes(mode: UIUserInterfaceStyle) async throws {
        let container = try makeInMemoryContainer()
        container.mainContext.insert(Item(name: "Leica M6", categoryPath: "Photography/Cameras"))
        let host = try ScreenHost(over: container, height: 667) {
            NavigationStack { ItemListView(modelContext: container.mainContext) }
        }
        defer { host.close() }
        host.set(.large, mode)
        _ = try await host.texts(awaiting: ["Leica M6"])

        let colors = mode == .light ? ThemeColors.light : .dark
        let bitmap = try #require(Bitmap(try host.picture()))
        func firstColumn(of color: Color, in rows: Range<Int>, atLeast pixels: Int) -> CGFloat? {
            (0..<bitmap.width).first { x in
                rows.filter { y in
                    bitmap.pixel(at: CGPoint(x: x, y: y)).map { Perceptual.distance($0, color) < 0.02 } == true
                }.count >= pixels
            }.map { CGFloat($0) / 3 }
        }
        // The title is the only `ink` in the top of the screen left of the
        // controls; the row has no photo, so it starts with the drawing's tile.
        let title = try #require(firstColumn(of: colors.ink, in: 0..<(120 * 3), atLeast: 1), "no title")
        // More than a pixel of it, because the margin number's soft edges pass
        // through the tile's color.
        let row = try #require(firstColumn(of: colors.tile, in: (220 * 3)..<(400 * 3), atLeast: 10), "no row")
        print("Items, \(mode == .light ? "light" : "dark") — the title starts at \(title), the row at \(row)")
        #expect(abs(row - ThemeMetrics.standard.gutter) < 0.5, "the row starts at \(row)")
        #expect(title >= row && title - row < 3, "the title starts at \(title), the row at \(row)")
    }

    /// Q6, G15: at the accessibility sizes the search field is in the list with
    /// the rows, and is the same field, still focused, once nothing matches.
    ///
    /// Its mutation: the empty state shown instead of the list → red, at the
    /// largest size.
    @Test(arguments: [DynamicTypeSize.large, .accessibility5])
    func theSearchFieldKeepsItsFocusWhenASearchStopsMatching(size: DynamicTypeSize) async throws {
        let host = try await HostedScreen.items.host()
        defer { host.close() }
        host.set(size)
        _ = try await host.texts(awaiting: ["Contax T2"])

        try host.type("contax")
        _ = try await host.texts(awaiting: ["contax", "1"])
        let field = try #require(host.textField)
        try host.type("zz")
        let texts = try await host.texts(awaiting: ["Clear search"])

        #expect(texts.contains { $0.string == "Clear search" }, "the search still matches")
        #expect(host.textField === field && field.isFirstResponder, "the field was replaced or lost its focus")
    }

    /// The money takes the width it wants and the name takes more lines. At
    /// `xxxLarge` this figure wants more than an even share, which is all it
    /// gets without its priority. A squeezed figure is drawn smaller.
    ///
    /// Its mutations: either row without the money's layout priority → red, at
    /// `xxxLarge`.
    @Test(arguments: [DynamicTypeSize.large, .xxxLarge], [false, true])
    func besideALongNameTheMoneyKeepsItsSize(size: DynamicTypeSize, isSold: Bool) async throws {
        let item = Item(
            name: UITestSeed.lookLongName, categoryPath: "Music/Guitars/Electric",
            purchasePriceCents: 12_345_600_000, currencyCode: "JPY", currentValueCents: 12_345_678_900
        )
        item.sale = isSold ? Sale(date: .now, priceCents: 12_345_678_900, location: nil, note: nil) : nil
        let figure = 12_345_678_900.formattedAsWholeCurrency(currencyCode: "JPY")
        let host = try ScreenHost(over: makeInMemoryContainer()) {
            VStack {
                if isSold { SoldItemRow(item: item) } else { ItemRow(item: item) }
                Text(figure).font(ThemeTypography.standard.rowFigure)
            }
            .padding(.horizontal, ThemeMetrics.standard.gutter)
        }
        defer { host.close() }
        host.set(size)
        let texts: [DrawnText] = try await host.texts(awaiting: [figure])

        let heights = texts.filter { $0.string == figure }.map(\.lineHeight)
        #expect(heights.count == 2 && heights.first == heights.last, "\(figure) is drawn \(heights) pt tall, in the row and alone")
        #expect(texts.filter(\.isShortened).isEmpty)
    }

    /// At the largest ordinary size a sale's outcome takes two lines, so the
    /// name beside it doesn't break inside a word.
    ///
    /// Its mutation: the outcome on one line at every size → red, both names at
    /// `xxxLarge`.
    @Test(arguments: [DynamicTypeSize.large, .xxxLarge], ["Sennheiser", "Hasselblad"])
    func besideALossANameKeepsItsWordsWhole(size: DynamicTypeSize, name: String) async throws {
        let item = Item(name: name, purchasePriceCents: 249_900)
        item.sale = Sale(date: .now, priceCents: 145_000, location: nil, note: nil)
        let host = try ScreenHost(over: makeInMemoryContainer()) {
            SoldItemRow(item: item).padding(.horizontal, ThemeMetrics.standard.gutter)
        }
        defer { host.close() }
        host.set(size)
        let lines = Dictionary(uniqueKeysWithValues: try await host.texts(awaiting: [name]).map { ($0.string, $0.lineCount) })

        #expect(lines[name] == 1, "\(name) breaks inside the word")
        #expect(lines["$1,450"] == 1)
        #expect(lines["Loss $1,049 vs paid"] == (size == .large ? 1 : 2), "the outcome takes \(lines["Loss $1,049 vs paid"] ?? 0) lines")
    }

    /// Each row says its own item's market trend, and an item without one says
    /// nothing.
    ///
    /// Its mutation: the row built without its trend → red.
    @Test func aRowSaysItsItemsTrend() async throws {
        let host = try await HostedScreen.itemsWithAskingPrices.host()
        defer { host.close() }
        _ = try await host.texts(awaiting: ["NT1-A"])

        let rows = await host.elements().compactMap(\.accessibilityLabel)
        for (name, trend) in [("Telecaster", MarketCopy.trendUp), ("NT1-A", MarketCopy.trendDown), ("Squier Classic Vibe", nil)] {
            let row = try #require(rows.first { $0.hasPrefix(name + ",") }, "no \(name) among \(rows)")
            #expect([MarketCopy.trendUp, MarketCopy.trendDown].filter(row.contains) == [trend].compactMap(\.self), "the row says \(row)")
        }
    }
}
