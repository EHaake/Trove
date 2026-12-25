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
        // Between the bar and the tabs only the title is `ink`; the row has no
        // photo, so it starts with the drawing's tile.
        let bar = Int(host.safeArea.top) + 48
        let title = try #require(firstColumn(of: colors.ink, in: ((bar + 20) * 3)..<((bar + 74) * 3), atLeast: 1), "no title")
        // More than a pixel of it, because the margin number's soft edges pass
        // through the tile's color.
        let brass = try #require(colors.tints[.brass])
        let row = try #require(firstColumn(of: brass.tile, in: ((bar + 252) * 3)..<((bar + 318) * 3), atLeast: 10), "no row")
        print("Items, \(mode == .light ? "light" : "dark") — the title starts at \(title), the row at \(row)")
        #expect(abs(row - ThemeMetrics.standard.gutter) < 0.5, "the row starts at \(row)")
        #expect(title >= row && title - row < 3, "the title starts at \(title), the row at \(row)")
    }

    /// G15: the search field is in the list with the rows, and is the same
    /// field, still focused, once nothing matches.
    ///
    /// Its mutation: the empty state shown instead of the list → red.
    @Test(arguments: [DynamicTypeSize.large, .accessibility5])
    func theSearchFieldKeepsItsFocusWhenASearchStopsMatching(size: DynamicTypeSize) async throws {
        let host = try await HostedScreen.items.host()
        defer { host.close() }
        host.set(size)
        _ = try await host.texts(awaiting: ["Contax T2"])

        try await host.type("contax")
        _ = try await host.texts(awaiting: ["contax", "1"])
        let field = try #require(host.textField)
        try await host.type("zz")
        let texts = try await host.texts(awaiting: ["Clear search"])

        #expect(texts.contains { $0.string == "Clear search" }, "the search still matches")
        #expect(host.textField === field && field.isFirstResponder, "the field was replaced or lost its focus")
    }

    /// G37: an empty side stands in the middle of the room under the header,
    /// less the foot that lifts it a little, and there is nothing to scroll.
    ///
    /// Its mutations: the row without its least height → red; without the space
    /// above that matches the list's own below → red.
    @Test func anEmptySideIsCenteredUnderTheHeader() async throws {
        let container = try makeInMemoryContainer()
        let host = try ScreenHost(over: container, height: 667) {
            NavigationStack { ItemListView(modelContext: container.mainContext) }
        }
        defer { host.close() }
        host.set(.large)
        _ = try await host.texts(awaiting: ["No gear yet", "Add an item"])

        let colors = ThemeColors.light
        let drawing = try Drawing(host.picture())
        // Right of the tabs' words, whose soft edges have the rule's color too.
        let tabs = try #require(
            drawing.box(of: colors.rule, in: CGRect(x: 150, y: host.safeArea.top + 170, width: 100, height: 30)), "no rule under the tabs"
        )
        // Left of the + button, which is brass too.
        let below = CGRect(x: 0, y: tabs.maxY + 1, width: 280, height: 667)
        let mark = try #require(drawing.box(of: colors.label, in: below), "no mark")
        let button = try #require(drawing.box(of: colors.brass, in: below), "no button")
        let above = mark.minY - tabs.maxY
        let under = 667 - host.safeArea.bottom - ThemeMetrics.standard.emptyStateFoot - button.maxY
        print("Empty side: the tabs end at \(tabs.maxY), the mark starts at \(mark.minY), the button ends at \(button.maxY)")
        #expect(abs(above - under) < 6, "\(above) above it and \(under) under it")

        let scrollRoom = try host.scrollRoom()
        #expect(scrollRoom < 1, "the list scrolls \(scrollRoom) pt over nothing")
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
                Text(figure).serif(.rowFigure)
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

    /// G42 (`025` plan §14 D10): each line a name takes past its first adds 19.2,
    /// the prototype's.
    ///
    /// Its mutations: either row without its line spacing → red, that one.
    @Test(arguments: [false, true])
    func aNamesLinesStandAsFarApartAsThePrototypes(isSold: Bool) throws {
        let heights = try (2...4).map { lines in
            let item = Item(name: Array(repeating: "Hasselblad Distagon", count: lines).joined(separator: "\n"), purchasePriceCents: 100)
            item.sale = isSold ? Sale(date: .now, priceCents: 100, location: nil, note: nil) : nil
            let row = isSold ? AnyView(SoldItemRow(item: item)) : AnyView(ItemRow(item: item))
            return try Drawing(row.frame(width: 323), .light, .large).size.height
        }
        let added = (heights[2] - heights[0]) / 2
        print("A name's next line adds \(added)")
        #expect(abs(added - 19.2) <= 0.4, "a line adds \(added)")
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

    /// An owned item worth what it cost says so, drawn and spoken. A sold row
    /// keeps its words (`025` plan §14 D13).
    ///
    /// Its mutation: the row's difference written as before → red.
    @Test func aRowWithNoDifferenceSaysNoChange() async throws {
        let container = try makeInMemoryContainer()
        for (name, value) in [("Leica M6", 90_040), ("Contax T2", 180_000), ("Olympus OM-1", nil)] {
            container.mainContext.insert(Item(name: name, categoryPath: "Photography/Cameras", purchasePriceCents: 90_000, currentValueCents: value))
        }
        let host = try ScreenHost(over: container, height: 667) {
            NavigationStack { ItemListView(modelContext: container.mainContext) }
        }
        defer { host.close() }
        let texts = try await host.texts(awaiting: ["Leica M6", "No change"]).map(\.string)
        #expect(texts.filter { $0 == "No change" }.count == 1 && texts.contains("+$900 vs paid") && texts.contains("Not yet valued"))
        #expect(!texts.contains("+$0 vs paid"))

        let rows = await host.elements().compactMap(\.accessibilityLabel)
        let row = try #require(rows.first { $0.hasPrefix("Leica M6,") }, "no row among \(rows)")
        #expect(row.hasSuffix("$900, No change"), "the row says \(row)")

        let sold = Item(name: "Leica M6", purchasePriceCents: 90_000)
        sold.sale = Sale(date: .now, priceCents: 90_000, location: nil, note: nil)
        #expect(SoldItemRow(item: sold).outcomeText == "At cost")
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
