import SwiftData
import SwiftUI
import Testing
@testable import Trove

/// The Overview as a whole screen (`025` T015): the whole collection's, and a
/// category's, which is the same page pushed.
@Suite("Overview screen", .serialized)
struct OverviewScreenTests {
    private static let colors = ThemeColors.light

    /// From the top as far apart as `prototype/home-light.jpg` has it: the caps
    /// line 52 under the clock, and the total's rule 122 under that line's top.
    ///
    /// Its mutations: the 30 over the first section as 38 → red, both; the
    /// category's caps line at the root's distance from its bar → red, that one.
    @Test(arguments: ["", "Photography"])
    func thePageStandsAsThePrototypesDoes(scope: String) async throws {
        let host = try Self.overview(scope: scope)
        defer { host.close() }
        host.set(.large)
        _ = try await host.texts(awaiting: ["CURRENT VALUE"])

        let picture = try Drawing(host.picture())
        let top = host.safeArea.top
        let rule = try #require(
            // Right of the words, whose soft edges have the rule's color too.
            picture.box(of: Self.colors.rule, in: CGRect(x: 290, y: top + 130, width: 85, height: 80)), "no rule over the total"
        )
        #expect(abs(rule.minY - top - 174) < 1.2, "the total's rule is \(rule.minY - top) under the clock")
        #expect(abs(rule.maxX - 349) < 0.5, "the rule is \(rule)")
    }

    /// Scrolled, the bar is solid and has its hairline and the page's small
    /// title, on both kinds of page, and what is at the screen's foot is faded.
    ///
    /// Its mutations: the category's page without its ground → red, that one; the
    /// scroll's distance not handed on → red, both; without the fade → red,
    /// both; the small title heard as well as the page's → red, both.
    @Test(arguments: ["", "Photography"], [UIUserInterfaceStyle.light, .dark])
    func scrolledItKeepsItsTitleInASolidBar(scope: String, mode: UIUserInterfaceStyle) async throws {
        let colors = mode == .light ? ThemeColors.light : .dark
        let host = try Self.overview(scope: scope)
        defer { host.close() }
        host.set(.large, mode)
        _ = try await host.texts(awaiting: ["CURRENT VALUE"])

        let end = host.safeArea.top + (scope.isEmpty ? 48 : 54)
        // Right of the caps line, whose letters have the rule's color too.
        let hairline = CGRect(x: 280, y: end - 0.4, width: 95, height: 1.6)
        // Between the controls.
        let middle = CGRect(x: 110, y: host.safeArea.top, width: 150, height: end - host.safeArea.top - 2)
        let atRest = try Drawing(host.picture())
        #expect(atRest.box(of: colors.rule, in: hairline) == nil, "a hairline at rest")
        #expect(atRest.box(of: colors.ink, in: middle) == nil, "a small title at rest")

        try host.scroll(to: 300)
        _ = try await host.texts()
        let scrolled = try Drawing(host.picture())
        #expect(scrolled.box(of: colors.rule, in: hairline)?.width ?? 0 > 94, "no hairline")
        #expect(scrolled.box(of: colors.ink, in: middle) != nil, "no small title")
        let titles = await host.elements().filter { $0.accessibilityLabel == (scope.isEmpty ? "Trove" : scope) && !$0.accessibilityTraits.contains(.button) }
        #expect(titles.count == 1, "the title is spoken \(titles.count) times")

        // No tab bar here, so the window ends partway down the fade, which still
        // leaves nothing in full `ink`. At several places, as a gap between two
        // texts would show nothing.
        for distance in stride(from: CGFloat(60), through: 180, by: 30) {
            try host.scroll(to: distance)
            _ = try await host.texts()
            let foot = try Drawing(host.picture()).box(of: colors.ink, in: CGRect(x: 0, y: 795, width: 375, height: 17))
            #expect(foot == nil, "content isn't faded at the screen's foot, scrolled \(distance)")
        }
    }

    /// Money too long for its line is drawn smaller, never cut and never broken
    /// over two.
    ///
    /// Its mutations: Spent and Gain, a category's value, or the Sold section's
    /// figures without `lineLimit(1)` → red, that one; the same three without
    /// their scale factor → red, that one.
    @Test(arguments: [DynamicTypeSize.large, .accessibility5])
    func aLongFigureStaysOnOneLine(size: DynamicTypeSize) async throws {
        let container = try makeInMemoryContainer()
        container.mainContext.insert(Item(
            name: "Leica M6", categoryPath: "Photography/Cameras",
            purchasePriceCents: 123_456_789_012_300, currentValueCents: 987_654_321_098_700
        ))
        let sold = Item(name: "Contax T2", categoryPath: "Photography/Cameras", purchasePriceCents: 100)
        sold.sale = Sale(date: .now, priceCents: 765_432_109_876_500, location: nil, note: nil)
        container.mainContext.insert(sold)
        let host = try ScreenHost(over: container) {
            NavigationStack { DashboardView(modelContext: container.mainContext) }
        }
        defer { host.close() }
        host.set(size)

        // The total, and its one category's value.
        let figures = [("$9,876,543,210,987", 2), ("$1,234,567,890,123", 1), ("+$8,641,975,320,864", 1), ("1 item · $7,654,321,098,765", 1)]
        let texts = try await host.texts(awaiting: figures.map(\.0))
        for (figure, count) in figures {
            let drawn = texts.filter { $0.string == figure }
            #expect(drawn.count == count, "\(figure) is drawn \(drawn.count) times")
            #expect(drawn.allSatisfy { $0.lineCount == 1 && !$0.isShortened }, "\(figure) takes \(drawn.map(\.lineCount)) lines")
        }
    }

    /// At the largest size each of these has the page's whole width. Sharing one,
    /// it broke inside a word.
    ///
    /// Its mutations: the order control beside its label at every size → red;
    /// Spent beside Gain → red; a category's value beside its name → red.
    @Test func atTheLargestSizeNothingSharesALineItNeeds() async throws {
        let host = try await HostedScreen.overview.host()
        defer { host.close() }
        host.set(.accessibility5)
        let texts = ["Trove", "$21,680", "$19,748", "+$1,932", "BY CATEGORY", "By value", "Photography", "$17,400"]
        let drawn = try await host.texts(awaiting: texts)
        for text in texts {
            let lines = drawn.filter { $0.string == text }.map(\.lineCount)
            // The bar's small title, not showing yet, says "Trove" too.
            #expect(lines == (text == "Trove" ? [1, 1] : [1]), "\"\(text)\" takes \(lines) lines")
        }
        // Drawn smaller to share a line, a figure would still take only one.
        let heights = drawn.filter { ["+$1,932", "$19,748", "$2,430"].contains($0.string) }.map(\.lineHeight)
        #expect(heights.count == 3 && Set(heights).count == 1, "the figures are \(heights) tall")
    }

    /// Each part is one element, a figure with its label, and the page's title is
    /// read as a path.
    ///
    /// Its mutations: the headline, or Spent and Gain, left as separate elements
    /// → red; the title's own label removed → red; the callout's "Value" heard
    /// between its sentences → red.
    @Test func eachPartIsSpokenAsOne() async throws {
        let root = try await HostedScreen.overview.host()
        defer { root.close() }
        _ = try await root.texts(awaiting: HostedScreen.overview.expected)
        let spoken = await root.elements().compactMap(\.accessibilityLabel)
        #expect(Array(spoken.drop { $0 != "Trove" }.prefix(8)) == [
            "Trove", "Current value, $21,680, 87% of items have a value", "Spent, $19,748", "Gain, +$1,932",
            "1 item not yet valued, They're left out of every figure above.",
            "Sold, 2 items · $2,050, −\u{2060}$899 vs paid", "Sell plans, 1 active sell plan", "By category",
        ], "VoiceOver finds \(spoken)")

        let category = try await HostedScreen.overviewOfACategory.host()
        defer { category.close() }
        _ = try await category.texts(awaiting: ["Digital backs"])
        let path = await category.elements().compactMap(\.accessibilityLabel)
        #expect(path.contains("Photography, Cameras, Medium format"), "VoiceOver finds \(path)")
    }

    /// The first-run page says nothing but that there is nothing, a plan on file
    /// or not (`009` spec Decision 12), in the middle of the room under the title,
    /// and there is nothing to scroll.
    ///
    /// Its mutations: the Plans section over the `isEmpty` split → red; the page
    /// without its least height → red.
    @Test func anEmptyCollectionShowsOnlyThatItIsEmpty() async throws {
        let container = try makeInMemoryContainer()
        let wanted = WishlistItem(name: "Leica M6", estimatedCostCents: 310_000)
        wanted.sellPlanCreatedAt = .now
        container.mainContext.insert(wanted)
        try container.mainContext.save()
        let host = try ScreenHost(over: container, height: 667) {
            NavigationStack { DashboardView(modelContext: container.mainContext) }
        }
        defer { host.close() }
        host.set(.large)
        let texts = try await host.texts(awaiting: ["Nothing tracked yet", "Add an item"]).map(\.string)
        // "Trove" twice: the bar's small title is there and not showing.
        #expect(Set(texts).count == 5 && !texts.contains { $0.contains("plan") }, "the page says \(texts)")

        let picture = try Drawing(host.picture())
        // The title ends 122 under the clock.
        let start = host.safeArea.top + 122
        let mark = try #require(picture.box(of: Self.colors.label, in: CGRect(x: 0, y: start, width: 375, height: 545 - start)), "no mark")
        let button = try #require(picture.box(of: Self.colors.brass, below: start), "no button")
        let above = mark.minY - start, under = 667 - host.safeArea.bottom - ThemeMetrics.standard.emptyStateFoot - button.maxY
        print("Empty Overview: \(above) above, \(under) under")
        #expect(abs(above - under) < 8, "\(above) above it and \(under) under it")
        #expect(try host.scrollRoom() < 1)
    }

    /// With nothing valued there is no figure, no share and no bar: every one
    /// would read as zero.
    ///
    /// Its mutation: Spent and Gain without their gate → red.
    @Test func aCollectionWithNoValuesClaimsNone() async throws {
        let container = try makeInMemoryContainer()
        container.mainContext.insert(Item(name: "Leica M6", categoryPath: "Photography/Cameras", purchasePriceCents: 290_000))
        let host = try ScreenHost(over: container, height: 812) {
            NavigationStack { DashboardView(modelContext: container.mainContext) }
        }
        defer { host.close() }
        let texts = try await host.texts(awaiting: ["1 item · 1 unvalued"]).map(\.string)
        #expect(texts.contains("1 item · 1 unvalued"))
        #expect(texts.filter { $0 == "Not yet valued" }.count == 2, "the total and the category")
        #expect(!texts.contains { $0.contains("$") || $0.contains("%") || $0 == "Spent" || $0 == "Gain" }, "the page says \(texts)")
    }

    /// The arrow at a section's right is centered on its rule.
    ///
    /// Its mutation: `OnwardArrow` without its least height → red.
    @Test func theArrowStandsOnTheRule() throws {
        let card = try Drawing(PlansCard(line: "1 active sell plan") {}.frame(width: 323), .light, .large)
        let arrow = try #require(card.box(of: Self.colors.brass), "no arrow")
        // Up to the arrow, whose soft edges have the rule's color too.
        let left = CGRect(x: 200, y: 0, width: arrow.minX - 1 - 200, height: 40)
        let rule = try #require(card.box(of: Self.colors.rule, in: left), "no rule")
        #expect(abs(arrow.midY - rule.midY) < 0.7, "the arrow's middle is \(arrow.midY), the rule's \(rule.midY)")
        #expect(arrow.maxX > 320 && rule.maxX < arrow.minX - 12, "the rule is \(rule), the arrow \(arrow)")
    }

    /// The bar's brass is the share of the items with a value.
    ///
    /// Its mutation: the whole bar filled → red.
    @Test(arguments: [(0.0, 0.0), (0.25, 50), (1, 200)])
    func theValueBarIsAsLongAsItsShare(fraction: Double, width: Double) throws {
        let bar = try Drawing(ValueRuler(fraction: fraction).frame(width: 200), .light, .large)
        #expect(abs((bar.box(of: Self.colors.brass)?.width ?? 0) - width) < 1)
        #expect((bar.box(of: Self.colors.soft) != nil) == (width < 200))
    }

    private static func overview(scope: String) throws -> ScreenHost {
        let container = try makeInMemoryContainer()
        try UITestSeed.look(into: container.mainContext, now: .now)
        return try ScreenHost(over: container, height: 812) {
            NavigationStack { DashboardView(modelContext: container.mainContext, scope: scope) }
        }
    }
}
