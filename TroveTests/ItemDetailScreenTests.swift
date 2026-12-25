import SwiftData
import SwiftUI
import Testing
@testable import Trove

/// The item page as a whole screen, and the pieces only it draws (`025` T012 and
/// T013e).
@Suite("Item page screen", .serialized)
struct ItemDetailScreenTests {
    /// The page from the top, as far apart as `prototype/piece-light.jpg` has it:
    /// the photo 144 under the clock for a name on one line, 236 tall, and the
    /// value's rule 54 under that, or 94 with Find a photo… between them. A sold
    /// page's photo is 200 tall.
    ///
    /// Its mutations: the photo above the name → red; the 32 over the value as 38
    /// → red; the 4 over Find a photo… as 12 → red; the sold frame 236 tall → red.
    @Test(arguments: [PageKind.withPhoto, .withDrawing, .sold])
    func thePageStandsAsThePrototypesDoes(kind: PageKind) async throws {
        let container = try makeInMemoryContainer()
        let photo = kind == .withPhoto ? [Photo(imageData: try UITestSeedPicture.lens.data(), source: .device)] : []
        let item = Item(name: "Leica M6", purchasePriceCents: 290_000, currentValueCents: 345_000, photos: photo)
        item.sale = kind == .sold ? Self.sale : nil
        container.mainContext.insert(item)
        let host = try Self.page(of: item, over: container)
        defer { host.close() }
        host.set(.large)
        _ = try await host.texts(awaiting: ["Leica M6", "Paid", "$3,450"].filter { $0 != "Paid" || kind == .sold })

        let top = host.safeArea.top, height: CGFloat = kind == .sold ? 200 : 236
        let picture = try Drawing(host.picture())
        if kind != .withPhoto {
            // Under the name and above the sold tag, whose edges pass through the
            // tile's color.
            let head = CGRect(x: 0, y: top + 130, width: 375, height: 14 + height + 20)
            let neutral = try #require(ThemeColors.light.tints[.neutral])
            let tile = try #require(picture.box(of: neutral.tile, in: head), "no drawing")
            #expect(abs(tile.minY - top - 144) < 0.7 && abs(tile.height - height) < 0.7, "the frame is \(tile), the clock ends at \(top)")
        }
        let bitmap = try #require(Bitmap(try host.picture()))
        let end = top + 144 + height
        let rule = try #require(
            (Int(end * 3)..<bitmap.height).first { !Self.runs(of: ThemeColors.light.rule, onRow: $0, of: bitmap).isEmpty },
            "no rule under the photo"
        )
        #expect(abs(CGFloat(rule) / 3 - end - (kind == .withDrawing ? 94 : 54)) < 1, "the value's rule is \(CGFloat(rule) / 3 - end) under the photo")
    }

    enum PageKind { case withPhoto, withDrawing, sold }

    private static let sale = Sale(date: Date(timeIntervalSince1970: 1_780_000_000), priceCents: 345_000, location: "eBay", note: nil)

    private static func page(of item: Item, over container: ModelContainer) throws -> ScreenHost {
        try ScreenHost(over: container, height: 812) {
            NavigationStack { ItemDetailView(modelContext: container.mainContext, itemID: item.id) }
        }
    }

    /// On a sold page Worth now and Paid stand side by side, each under a rule of
    /// its own from one gutter to the other.
    ///
    /// Its mutations: the two in a `VStack` → red; the gap between them 0 → red.
    @Test(arguments: [UIUserInterfaceStyle.light, .dark])
    func theTwoFiguresStandUnderTwoRules(mode: UIUserInterfaceStyle) async throws {
        let container = try makeInMemoryContainer()
        let item = Item(name: "Leica M6", purchasePriceCents: 290_000, currentValueCents: 320_000)
        item.sale = Self.sale
        container.mainContext.insert(item)
        let host = try Self.page(of: item, over: container)
        defer { host.close() }
        host.set(.large, mode)
        _ = try await host.texts(awaiting: ["$3,200", "$2,900"])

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

    /// G31: only the amount takes the color of a gain or a loss. The rest of the
    /// sentence is `muted`, and the figure `ink`.
    ///
    /// Its mutation: the whole sentence in the color → red.
    @Test(arguments: [20_000, -20_000], [UIUserInterfaceStyle.light, .dark])
    func onlyTheAmountIsColored(deltaCents: Int, mode: UIUserInterfaceStyle) async throws {
        let colors = mode == .light ? ThemeColors.light : .dark
        let container = try makeInMemoryContainer()
        let item = Item(name: "Contax T2", purchasePriceCents: 120_000 - deltaCents, currentValueCents: 120_000)
        container.mainContext.insert(item)
        let host = try Self.page(of: item, over: container)
        defer { host.close() }
        host.set(.large, mode)
        _ = try await host.texts(awaiting: ["$1,200"])

        let picture = try Drawing(host.picture())
        let (own, other) = deltaCents > 0 ? (colors.green, colors.red) : (colors.red, colors.green)
        let amount = try #require(picture.box(of: own), "the amount has no color")
        #expect(picture.box(of: other) == nil)
        #expect(amount.minX < 30 && amount.width < 50 && amount.height < 20, "the color covers \(amount)")
        let line = CGRect(x: amount.maxX + 1, y: amount.minY, width: 160, height: amount.height)
        let rest = try #require(picture.box(of: colors.muted, in: line), "the rest of the sentence isn't muted")
        #expect(rest.width > 100, "\(rest)")
        #expect(picture.box(of: colors.ink, in: CGRect(x: 20, y: amount.minY - 70, width: 200, height: 66)) != nil, "the figure isn't in ink")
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
    /// broken over two, on an owned page and on a sold one.
    ///
    /// Its mutations: the page's figure without `lineLimit(1)` → red; without
    /// its scale factor → red; the pair's the same two ways → red; the market's
    /// median the same two ways → red; the median beside its count at every size
    /// → red.
    @Test(arguments: [DynamicTypeSize.large, .xxxLarge, .accessibility5])
    func aLongFigureStaysOnOneLine(size: DynamicTypeSize) async throws {
        let (worth, paid, sold, median) = (234_567_890_123_400, 123_456_789_012_300, 345_678_901_234_500, 98_765_432_101_200)
        let container = try makeInMemoryContainer()
        func item(_ sale: Sale?) -> Item {
            let item = Item(name: "Leica M6", purchasePriceCents: paid, currencyCode: "JPY", currentValueCents: worth)
            item.sale = sale
            container.mainContext.insert(item)
            return item
        }
        let owned = item(nil), gone = item(Sale(date: Self.sale.date, priceCents: sold, location: nil, note: nil))
        let host = try ScreenHost(over: container) {
            VStack {
                ItemDetailView(modelContext: container.mainContext, itemID: owned.id)
                ItemDetailView(modelContext: container.mainContext, itemID: gone.id)
                MarketFigureRow(medianCents: median, count: 34).padding(.horizontal, ThemeMetrics.standard.gutter)
            }
        }
        defer { host.close() }
        host.set(size)
        // How often each is drawn: what it is worth stands on both pages.
        let figures = [
            (worth.formattedAsWholeCurrency(currencyCode: "JPY"), 2),
            (paid.formattedAsWholeCurrency(currencyCode: "JPY"), 1),
            (sold.formattedAsWholeCurrency(currencyCode: "JPY"), 1),
            (MarketCopy.median(cents: median), 1),
        ]
        let texts = try await host.texts(awaiting: figures.map(\.0))

        for (figure, count) in figures {
            let drawn = texts.filter { $0.string == figure }
            #expect(drawn.count == count, "\(figure) is drawn \(drawn.count) times")
            #expect(drawn.allSatisfy { $0.lineCount == 1 && !$0.isShortened }, "\(figure) takes \(drawn.map(\.lineCount)) lines")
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
    /// red, the age; a detail row's value beside its label → red; Worth now
    /// beside Paid → red.
    @Test func atTheLargestSizeNothingSharesALineItNeeds() async throws {
        let wholeLines: [HostedScreen: [String]] = [
            .itemPageWithAskingPrice: ["$600", "$1,400", "$1,120–$1,680", "12 listed", "as of just now", "Refresh", "Remove match"],
            .itemPage: ["$3,850", "Serial number", "UP 1 348 221", "Dec 10, 2023"],
            .itemPageSold: ["$600", "Gain $150 vs paid", "Worth now", "Not yet valued", "Paid", "$450"],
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

    /// Each figure is spoken with its label and what stands under it, as one
    /// element.
    ///
    /// Its mutations: the value section, the sale or either of the pair left as
    /// separate elements → red, that one; the tag spoken too → red, the sale.
    @Test(arguments: [
        (HostedScreen.itemPage, ["Your value, $3,850, +$900 since you paid $2,950"]),
        (.itemPageUnvalued, ["Your value, Not yet valued, You paid $180"]),
        (.itemPageSold, [
            "Sold for, $600, Gain $150 vs paid, Apr 28, 2026 · Reverb, Sold with the cover and the footswitch.",
            "Worth now, Not yet valued", "Paid, $450",
        ]),
    ])
    func eachFigureIsSpokenWithItsLabel(on screen: HostedScreen, expected: [String]) async throws {
        let host = try await screen.host()
        defer { host.close() }
        _ = try await host.texts(awaiting: screen.expected)

        let spoken = await host.elements().compactMap(\.accessibilityLabel)
        let labels = ["your value", "sold for", "sold", "worth now", "paid"]
        let figures = spoken.filter { $0.contains("$") || $0.contains("valued") || labels.contains($0.lowercased()) }
        #expect(figures == expected, "VoiceOver finds \(spoken)")
    }

    // MARK: - The Sold mark

    /// The outcome is in the item's own currency, as the price over it is.
    ///
    /// Its mutation: `SoldMark` not handing its currency on → red.
    @Test func aSoldPageKeepsToTheItemsCurrency() async throws {
        let container = try makeInMemoryContainer()
        let item = Item(name: "Leica M6", purchasePriceCents: 290_000, currencyCode: "EUR")
        item.sale = Self.sale
        container.mainContext.insert(item)
        let host = try Self.page(of: item, over: container)
        defer { host.close() }
        let texts = try await host.texts(awaiting: ["€3,450"]).map(\.string)
        #expect(texts.contains("€3,450") && texts.contains("Gain €550 vs paid"), "the page says \(texts)")
    }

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
            SoldMark(sale: Sale(date: .now, priceCents: sale.price, location: "eBay", note: nil), outcome: outcome, currencyCode: "USD")
                .frame(width: 323),
            theme, .large
        )
        #expect((mark.box(of: theme.colors.green) != nil) == (sale.word == "Gain"))
        #expect((mark.box(of: theme.colors.red) != nil) == (sale.word == "Loss"))
        #expect(mark.box(of: theme.colors.tint) != nil, "the tag has no ground")
    }
}
