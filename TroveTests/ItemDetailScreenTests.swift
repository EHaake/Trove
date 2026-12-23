import SwiftData
import SwiftUI
import Testing
@testable import Trove

/// The item page as a whole screen, and the pieces only it draws (`025` T012).
@Suite("Item page screen", .serialized)
struct ItemDetailScreenTests {
    /// Worth now and Paid stand side by side, each under a rule of its own from
    /// one gutter to the other.
    ///
    /// Its mutations: the two in a `VStack` → red; the gap between them 0 → red.
    @Test(arguments: [UIUserInterfaceStyle.light, .dark])
    func theTwoFiguresStandUnderTwoRules(mode: UIUserInterfaceStyle) async throws {
        let container = try makeInMemoryContainer()
        let item = Item(name: "Leica M6", purchasePriceCents: 290_000, currentValueCents: 345_000)
        container.mainContext.insert(item)
        let host = try ScreenHost(over: container, height: 812) {
            NavigationStack { ItemDetailView(modelContext: container.mainContext, itemID: item.id) }
        }
        defer { host.close() }
        host.set(.large, mode)
        _ = try await host.texts(awaiting: ["$3,450"])

        let colors = mode == .light ? ThemeColors.light : .dark
        let bitmap = try #require(Bitmap(try host.picture()))
        let pairs = (0..<bitmap.height)
            .map { Self.runs(of: colors.rule, onRow: $0, of: bitmap) }
            .filter { $0.count == 2 }
        let rules = try #require(pairs.first, "no two rules on one line")
        #expect(abs(rules[0].lowerBound - 26) < 0.7 && abs(rules[1].upperBound - 349) < 0.7, "the rules are \(rules)")
        #expect(abs(rules[1].lowerBound - rules[0].upperBound - 18) < 0.7, "the rules are \(rules)")
        #expect(abs((rules[0].upperBound - rules[0].lowerBound) - (rules[1].upperBound - rules[1].lowerBound)) < 0.7, "the rules are \(rules)")
    }

    /// Unbroken stretches of a color at least 100 pt long, in points.
    private static func runs(of color: Color, onRow y: Int, of bitmap: Bitmap) -> [ClosedRange<CGFloat>] {
        var runs: [ClosedRange<CGFloat>] = []
        var start: Int?
        for x in 0...bitmap.width {
            let matches = x < bitmap.width
                && bitmap.pixel(at: CGPoint(x: x, y: y)).map { Perceptual.distance($0, color) < 0.02 } == true
            if matches {
                start = start ?? x
            } else if let first = start {
                if x - first >= 300 { runs.append(CGFloat(first) / 3...CGFloat(x) / 3) }
                start = nil
            }
        }
        return runs
    }

    /// A figure too long for its line is drawn smaller, never cut and never
    /// broken over two.
    ///
    /// Its mutations: the page's figure without `lineLimit(1)` → red; without
    /// its scale factor → red; the market's median the same two ways → red; the
    /// median beside its count at every size → red.
    @Test(arguments: [DynamicTypeSize.large, .xxxLarge, .accessibility5])
    func aLongFigureStaysOnOneLine(size: DynamicTypeSize) async throws {
        let (worth, paid, median) = (234_567_890_123_400, 123_456_789_012_300, 98_765_432_101_200)
        let container = try makeInMemoryContainer()
        let item = Item(
            name: "Leica M6", purchasePriceCents: paid, currencyCode: "JPY", currentValueCents: worth
        )
        container.mainContext.insert(item)
        let host = try ScreenHost(over: container) {
            VStack {
                ItemDetailView(modelContext: container.mainContext, itemID: item.id)
                MarketFigureRow(medianCents: median, count: 34).padding(.horizontal, ThemeMetrics.standard.gutter)
            }
        }
        defer { host.close() }
        host.set(size)
        let figures = [
            worth.formattedAsWholeCurrency(currencyCode: "JPY"),
            paid.formattedAsWholeCurrency(currencyCode: "JPY"),
            MarketCopy.median(cents: median),
        ]
        let texts = try await host.texts(awaiting: figures)

        for figure in figures {
            let drawn = try #require(texts.first { $0.string == figure }, "\(figure) isn't drawn")
            #expect(drawn.lineCount == 1 && !drawn.isShortened, "\(figure) takes \(drawn.lineCount) lines")
        }
        // Stacked there, the count has a line of its own.
        if size == .accessibility5 {
            #expect(texts.first { $0.string == "34 listed" }?.lineCount == 1, "the count is squeezed by the median")
        }
    }

    /// At the largest size each of these has the page's whole width, where it
    /// fits on one line. Sharing one, it broke inside a word.
    ///
    /// Its mutations: the two match buttons side by side at every size → red;
    /// Refresh beside "Use as my value" → red; the spread beside its age →
    /// red, the age; a detail row's value beside its label → red.
    @Test func atTheLargestSizeNothingSharesALineItNeeds() async throws {
        let wholeLines: [HostedScreen: [String]] = [
            .itemPageWithAskingPrice: ["$600", "$900", "$1,400", "$1,120–$1,680", "12 listed", "as of just now", "Refresh", "Remove match"],
            .itemPage: ["$3,850", "$2,950", "+$900 · +31%", "Serial number", "UP 1 348 221", "Dec 10, 2023"],
        ]
        for (screen, texts) in wholeLines {
            let host = try await screen.host()
            defer { host.close() }
            host.set(.accessibility5)
            let drawn = try await host.texts(awaiting: texts)
            for text in texts {
                let lines = drawn.filter { $0.string == text }.map(\.lineCount)
                #expect(lines == [1], "\(screen): \"\(text)\" takes \(lines) lines")
            }
        }
    }

    /// Each figure is spoken with its label, as one element, and Paid with its
    /// difference.
    ///
    /// Its mutations: either section left as separate elements → red, that one.
    @Test(arguments: [
        (HostedScreen.itemPage, ["Worth now, $3,850", "Paid, $2,950, +$900 · +31%"]),
        (.itemPageUnvalued, ["Worth now, Not yet valued", "Paid, $180"]),
    ])
    func eachFigureIsSpokenWithItsLabel(on screen: HostedScreen, expected: [String]) async throws {
        let host = try await screen.host()
        defer { host.close() }
        _ = try await host.texts(awaiting: screen.expected)

        let spoken = await host.elements().compactMap(\.accessibilityLabel)
        let figures = spoken.filter { $0.contains("$") || $0.contains("valued") || ["worth now", "paid"].contains($0.lowercased()) }
        #expect(figures == expected, "VoiceOver finds \(spoken)")
    }

    // MARK: - The Sold mark

    /// Criterion 4: the word says which it is and the color repeats it.
    ///
    /// Its mutations: the two colors swapped → red; a sale at cost in the gain's
    /// color → red.
    @Test(arguments: [(120_000, "Gain"), (54_000, "Loss"), (85_000, "At cost")], [false, true])
    func theSoldMarksColorRepeatsItsWord(sale: (price: Int, word: String), isDark: Bool) throws {
        let theme: Theme = isDark ? .dark : .light
        let outcome = SaleOutcome(salePriceCents: sale.price, purchasePriceCents: 85_000)
        #expect(SaleCopy.pageOutcome(deltaCents: outcome.deltaCents).hasPrefix(sale.word))

        let mark = try Drawing(
            SoldMark(sale: Sale(date: .now, priceCents: sale.price, location: "eBay", note: nil), outcome: outcome)
                .frame(width: 323),
            theme, .large
        )
        #expect((mark.box(of: theme.colors.green) != nil) == (sale.word == "Gain"))
        #expect((mark.box(of: theme.colors.red) != nil) == (sale.word == "Loss"))
        #expect(mark.box(of: theme.colors.tint) != nil, "the tag has no ground")
    }
}
