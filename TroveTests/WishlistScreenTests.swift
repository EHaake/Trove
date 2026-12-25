import SwiftData
import SwiftUI
import Testing
@testable import Trove

/// The Wishlist and a wanted item's page as whole screens (`025` T016). Both
/// have their arrangement from pieces the Items screens' suites measure; this is
/// what is their own.
@Suite("Wishlist screens", .serialized)
struct WishlistScreenTests {
    private static let gutter = ThemeMetrics.standard.gutter

    private func box(_ color: Color, in area: CGRect, of host: ScreenHost) throws -> CGRect? {
        try Drawing(host.picture()).box(of: color, in: area)
    }

    // MARK: - The list

    /// A row starts at the gutter, where the title does, with a wish's drawing in
    /// an outline and no ground.
    ///
    /// Its mutations: the row's thumbnail without `isWanted` → red; the rows'
    /// leading inset at 14 → red.
    @Test(arguments: [UIUserInterfaceStyle.light, .dark])
    func aRowStartsWithItsDrawingInAnOutline(mode: UIUserInterfaceStyle) async throws {
        let container = try makeInMemoryContainer()
        container.mainContext.insert(WishlistItem(name: "Leica M6", categoryPath: "Photography/Cameras"))
        let host = try ScreenHost(over: container, height: 667) {
            NavigationStack { WishlistView(modelContext: container.mainContext) }
        }
        defer { host.close() }
        host.set(.large, mode)
        _ = try await host.texts(awaiting: ["Leica M6", "Cameras, Soon"])

        let colors = mode == .light ? ThemeColors.light : .dark
        // Under the chips, whose outlines are `rule` too, and right of the margin
        // number, whose soft edges have its color.
        let row = CGRect(x: 21, y: host.safeArea.top + 230, width: 65, height: 100)
        let outline = try #require(try box(colors.rule, in: row, of: host), "no outline")
        #expect(abs(outline.minX - Self.gutter) < 0.5 && abs(outline.width - 56) < 0.7 && abs(outline.height - 42) < 0.7, "the tile is \(outline)")
        let ground = try Drawing(host.picture()).pixel(atX: outline.midX, y: outline.minY + 3)
        #expect(Perceptual.distance(ground, colors.page) < 0.004, "the drawing has a ground")
    }

    /// G15 here: the search field is in the list with the rows, and is the same
    /// field, still focused, once nothing matches.
    ///
    /// Its mutation: the header in the list only while there are rows → red.
    @Test func theSearchFieldKeepsItsFocusWhenASearchStopsMatching() async throws {
        let host = try await HostedScreen.wishlist.host()
        defer { host.close() }
        host.set(.large)
        _ = try await host.texts(awaiting: ["Roland JC-120"])
        try await host.type("roland")
        _ = try await host.texts(awaiting: ["roland", "1 WANTED · $760"])
        let field = try #require(host.textField)
        try await host.type("zz")
        let texts = try await host.texts(awaiting: ["Clear search"]).map(\.string)

        #expect(texts.contains("Clear search") && !texts.contains("Roland JC-120"), "the search still matches")
        #expect(host.textField === field && field.isFirstResponder, "the field was replaced or lost its focus")
    }

    /// The cost takes the width it wants, beside a long name and under nothing
    /// narrower, and the name's lines stand as far apart as the prototype's.
    ///
    /// Its mutations: the cost without its layout priority → red, at
    /// `xxxLarge`; the name as plain text → red.
    @Test(arguments: [DynamicTypeSize.large, .xxxLarge])
    func besideALongNameTheCostKeepsItsSize(size: DynamicTypeSize) async throws {
        let wanted = WishlistItem(
            name: UITestSeed.lookLongName, categoryPath: "Music/Guitars/Electric", estimatedCostCents: 12_345_678_900, currencyCode: "JPY"
        )
        let figure = 12_345_678_900.formattedAsWholeCurrency(currencyCode: "JPY")
        let host = try ScreenHost(over: makeInMemoryContainer()) {
            VStack {
                WishlistRow(item: wanted)
                Text(figure).serif(.rowFigure)
            }
            .padding(.horizontal, Self.gutter)
        }
        defer { host.close() }
        host.set(size)
        let texts = try await host.texts(awaiting: [figure])
        let heights = texts.filter { $0.string == figure }.map(\.lineHeight)
        #expect(heights.count == 2 && heights.first == heights.last, "\(figure) is drawn \(heights) pt tall, in the row and alone")
        #expect(texts.filter(\.isShortened).isEmpty)

        let rows = try (2...4).map { lines in
            let name = Array(repeating: "Hasselblad Distagon", count: lines).joined(separator: "\n")
            return try Drawing(WishlistRow(item: WishlistItem(name: name)).frame(width: 323), .light, .large).size.height
        }
        #expect(abs((rows[2] - rows[0]) / 2 - 19.2) <= 0.4, "the rows are \(rows)")
    }

    /// A row is spoken as one, with its cost named and its own item's trend.
    ///
    /// Its mutations: the row built without its trend → red; the cost without
    /// its label → red; the arrow ahead of the cost → red; a second arrow → red.
    @Test func aRowSaysItsCostAndItsTrend() async throws {
        let host = try await HostedScreen.wishlistWithAskingPrice.host()
        defer { host.close() }
        _ = try await host.texts(awaiting: ["Summicron 35mm f/2"])
        let spoken = await host.elements().compactMap(\.accessibilityLabel).filter { $0.contains("Summicron") }
        #expect(spoken == ["Summicron 35mm f/2, Lenses, Soon, 2 of 3, Estimated cost $2,400, \(MarketCopy.trendUp)"], "the row says \(spoken)")
    }

    /// The longest names of an order stay on one line in the bar at the largest
    /// size.
    ///
    /// Its mutation: the word free to take two lines → red, Alphabetical.
    @Test(arguments: [WishlistViewModel.SortOrder.desire, .alphabetical])
    func theSortsWordTakesOneLineAtTheLargestSize(order: WishlistViewModel.SortOrder) async throws {
        let host = try await HostedScreen.wishlist.host()
        defer { host.close() }
        _ = try await host.texts(awaiting: ["Custom"])
        try await host.choose(order.label)
        host.set(.accessibility5)
        let word = try await host.texts(awaiting: [order.label]).filter { $0.string == order.label }
        #expect(word.map(\.lineCount) == [1] && word.first?.isShortened == false, "\(word)")
    }

    // MARK: - The page

    enum Picture: CaseIterable { case photo, drawing }

    /// The page from the top, as the item page's, but for the prototype's lower
    /// picture: 144 under the clock and 214 tall, a drawing 256 wide in an
    /// outline, and the cost's rule 54 under it, or 94 with Find a photo…
    /// between them.
    ///
    /// Its mutations: the page's picture without `isWanted` → red, both; the 32
    /// over the cost as 38 → red, the photo's; the 4 over Find a photo… as 12 →
    /// red, the drawing's.
    @Test(arguments: Picture.allCases)
    func thePageStandsAsThePrototypesDoes(picture: Picture) async throws {
        let container = try makeInMemoryContainer()
        let photos = picture == .photo ? [Photo(imageData: try UITestSeedPicture.lens.data(), source: .device)] : []
        let wanted = WishlistItem(name: "Summicron", categoryPath: "Photography/Lenses", estimatedCostCents: 240_000, photos: photos)
        container.mainContext.insert(wanted)
        let host = try ScreenHost(over: container, height: 812) {
            NavigationStack { WishlistDetailView(modelContext: container.mainContext, itemID: wanted.id) }
        }
        defer { host.close() }
        host.set(.large)
        _ = try await host.texts(awaiting: ["Summicron", "$2,400"])

        let colors = ThemeColors.light, top = host.safeArea.top + 144
        if picture == .drawing {
            let frame = try #require(try box(colors.rule, in: CGRect(x: 0, y: top - 20, width: 375, height: 250), of: host), "no outline")
            #expect(abs(frame.minX - Self.gutter) < 0.5 && abs(frame.width - 323) < 0.7, "the frame is \(frame)")
            #expect(abs(frame.minY - top) < 0.7 && abs(frame.height - 214) < 0.7, "the frame is \(frame), the clock ends at \(host.safeArea.top)")
            let ground = try Drawing(host.picture()).pixel(atX: frame.midX, y: frame.minY + 5)
            #expect(Perceptual.distance(ground, colors.page) < 0.004, "the drawing has a ground")
        }
        // Right of every label.
        let under = CGRect(x: 250, y: top + 214 + 3, width: 99, height: 110)
        let rule = try #require(try box(colors.rule, in: under, of: host), "no rule under the picture")
        #expect(abs(rule.minY - top - 214 - (picture == .drawing ? 94 : 54)) < 1, "the cost's rule is \(rule.minY - top - 214) under the picture")
    }

    /// The sections in the item page's order, the way to the plan last, and the
    /// cost heard as one.
    ///
    /// Its mutations: Notes back over the market → red; the plan's button over
    /// Notes → red; the cost as separate elements → red.
    @Test func thePageIsInTheItemPagesOrder() async throws {
        let host = try await HostedScreen.wantedPage.host()
        defer { host.close() }
        _ = try await host.texts(awaiting: ["View your sell plan"])
        let elements = await host.elements()
        let order = ["Estimated cost, $3,100, Your estimate · Added Apr 8, 2026", "How much you want it", "Details", "Market", "Notes", "View your sell plan, 3 items set aside"]
        let tops = try order.map { label in
            try #require(elements.first { $0.accessibilityLabel?.lowercased() == label.lowercased() }, "no \(label) in \(elements.compactMap(\.accessibilityLabel))")
                .accessibilityFrame.minY
        }
        #expect(tops == tops.sorted() && Set(tops).count == order.count, "they stand at \(tops)")
    }

    /// Whichever detail comes last has no rule: one between two rows, and none
    /// under one alone.
    ///
    /// Its mutation: `isLast` always false → red, both.
    @Test(arguments: [NewOrUsed.used, nil])
    func theLastDetailHasNoRule(lookingFor: NewOrUsed?) async throws {
        let container = try makeInMemoryContainer()
        let wanted = WishlistItem(name: "Leica M6", lookingFor: lookingFor)
        container.mainContext.insert(wanted)
        let host = try ScreenHost(over: container, height: 1_400) {
            NavigationStack { WishlistDetailView(modelContext: container.mainContext, itemID: wanted.id) }
        }
        defer { host.close() }
        host.set(.large)
        _ = try await host.texts(awaiting: ["DETAILS", "MARKET"])
        func top(_ label: String) async throws -> CGFloat {
            try #require(await host.elements().first { $0.accessibilityLabel?.lowercased() == label }, "no \(label)").accessibilityFrame.minY
        }
        // Under Details' own rule, and at the left, where no value stands.
        let start = try await top("details") + 30, end = try await top("market") - 4
        let picture = try Drawing(host.picture())
        let rules = stride(from: start, to: end, by: 1.0 / 3).filter { y in
            stride(from: 30.0, to: 220, by: 5).allSatisfy { Perceptual.distance(picture.pixel(atX: $0, y: y), ThemeColors.light.rule) < 0.02 }
        }
        #expect(rules.isEmpty == (lookingFor == nil), "rules at \(rules)")
        #expect((rules.last ?? 0) - (rules.first ?? 0) < 2, "more than one rule: \(rules)")
    }

    /// The two market buttons stand beside each other at the default size, each
    /// on one line and as tall as the other.
    ///
    /// Its mutations: the pair at the full buttons' size → red; stacked at every
    /// size → red.
    @Test func theMarketsTwoButtonsStandSideBySide() async throws {
        let host = try await HostedScreen.wantedPageWithAskingPrice.host()
        defer { host.close() }
        let texts = try await host.texts(awaiting: ["Refresh", "Use as estimated cost"])
        let lines = texts.filter { ["Refresh", "Use as estimated cost"].contains($0.string) }.map(\.lineCount)
        #expect(lines == [1, 1], "they take \(lines) lines")
        let elements = await host.elements()
        let refresh = try #require(elements.first { $0.accessibilityLabel == "Refresh" }).accessibilityFrame
        let use = try #require(elements.first { $0.accessibilityLabel == "Use as estimated cost" }).accessibilityFrame
        #expect(refresh.minY == use.minY && refresh.height == use.height && refresh.maxX < use.minX, "\(refresh), \(use)")
        #expect(use.maxX <= 349, "\(use) runs past the gutter")
    }
}
