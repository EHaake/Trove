import SwiftData
import SwiftUI
import Testing
import UIKit
@testable import Trove

/// Collection and what it opens, as `ContentView` shows them.
@Suite("Collection screen", .serialized)
struct CollectionScreenTests {
    /// The old list opens from its button, a piece from the list, and Back in the
    /// list's own header leads to Collection: it hides the system's.
    @Test func theOldListOpensAndLeadsBack() async throws {
        let container = try makeInMemoryContainer()
        container.mainContext.insert(Item(name: "Contax T2", categoryPath: "Photo/Cameras", purchasePriceCents: 80_000))
        try container.mainContext.save()
        let host = try ScreenHost(over: container, height: 812) { ContentView() }
        defer { host.close() }

        _ = try await host.texts(awaiting: ["All items (temporary)"])
        #expect(await !host.elements().contains { $0.accessibilityLabel == "Back" })

        try await Self.tap("All items (temporary)", on: host)
        let list = try await host.texts(awaiting: ["Items", "Contax T2", "Back"]).map(\.string)
        #expect(Set(["Items", "Contax T2", "Back"]).isSubset(of: list), "drawn are \(list)")

        try await Self.tap("Back", on: host)
        var spoken: [String] = []
        for _ in 0..<20 where !spoken.contains("All items (temporary)") {
            spoken = await host.elements().compactMap(\.accessibilityLabel)
        }
        #expect(spoken.contains("All items (temporary)") && spoken.contains("Settings"), "spoken are \(spoken)")
    }

    /// A piece added with + opens its page once the form has gone, over what it
    /// came from.
    ///
    /// Its mutations: `onSaved` not handed on → red; `openAdded` never called →
    /// red.
    @Test func aPieceAddedWithPlusOpensItsPage() async throws {
        let container = try makeInMemoryContainer()
        let host = try ScreenHost(over: container, height: 812) { ContentView() }
        defer { host.close() }
        _ = try await host.texts(awaiting: ["All items (temporary)"])

        try await Self.add(["Contax T2", "Photo/Cameras", "800"], on: host)

        let page = try await host.texts(awaiting: ["Contax T2", "YOUR VALUE"]).map(\.string)
        #expect(Set(["Contax T2", "YOUR VALUE"]).isSubset(of: page), "drawn are \(page)")
        #expect(try ModelContext(container).fetch(FetchDescriptor<Item>()).map(\.categoryPath) == ["Photo/Cameras"])
    }

    // MARK: - + over a page that is open

    /// The page the next piece replaces is of the same kind and as deep.
    ///
    /// Its mutation: a destination that doesn't take its value's identity → red.
    @Test func aPieceAddedOverAnotherShowsItsOwnPage() async throws {
        let host = try ScreenHost(over: makeInMemoryContainer(), height: 812) { ContentView() }
        defer { host.close() }
        _ = try await host.texts(awaiting: ["All items (temporary)"])
        try await Self.add(["Contax T2", "Photo/Cameras", "800"], on: host)
        _ = try await host.texts(awaiting: ["Contax T2", "YOUR VALUE"])

        try await Self.add(["Minolta CLE", "Photo/Cameras", "450"], on: host)
        let page = try await host.texts(awaiting: ["Minolta CLE", "YOUR VALUE"]).map(\.string)
        #expect(page.contains("Minolta CLE") && page.contains("YOUR VALUE"), "drawn are \(page)")
        #expect(!page.contains("Contax T2"), "drawn are \(page)")
    }

    /// Photo's page becomes Music's, under the new piece.
    ///
    /// Its mutation: as above → red.
    @Test func aPieceAddedInAnotherCategoryLeadsBackToThatOne() async throws {
        let container = try makeInMemoryContainer()
        for (name, path) in [("Contax T2", "Photo/Cameras"), ("Vox AC15", "Music/Amps")] {
            container.mainContext.insert(Item(name: name, categoryPath: path, purchasePriceCents: 80_000))
        }
        try container.mainContext.save()
        let host = try ScreenHost(over: container, height: 812) { ContentView() }
        defer { host.close() }
        _ = try await host.texts(awaiting: ["All items (temporary)"])
        try await Self.tap(startingWith: "Photo, ", on: host)
        _ = try await host.texts(awaiting: ["Photo", "BY TYPE"])

        try await Self.add(["Klon KTR", "Music/Pedals", "269"], insteadOf: "Photo", on: host)
        let piece = try await host.texts(awaiting: ["Klon KTR", "YOUR VALUE"]).map(\.string)
        #expect(piece.contains("Klon KTR"), "drawn are \(piece)")

        try host.goBack()
        let page = try await host.texts(awaiting: ["Music", "2 PIECES"]).map(\.string)
        #expect(page.contains("Music") && page.contains("2 PIECES"), "drawn are \(page)")
        #expect(!page.contains("Photo"), "drawn are \(page)")
    }

    /// The same on Plans.
    ///
    /// Its mutation: as above → red.
    @Test func aPlanStartedOverAnotherShowsItsOwnPage() async throws {
        let container = try makeInMemoryContainer()
        for name in ["Moog Subsequent 37", "Coles 4038"] {
            container.mainContext.insert(WishlistItem(name: name, estimatedCostCents: 125_000))
        }
        try container.mainContext.save()
        let host = try ScreenHost(over: container, height: 812) { ContentView() }
        defer { host.close() }
        _ = try await host.texts(awaiting: ["All items (temporary)"])
        try await Self.tap("Plans", on: host)

        for (name, other) in [("Moog Subsequent 37", "Coles 4038"), ("Coles 4038", "Moog Subsequent 37")] {
            try await Self.tap("Start a plan", on: host)
            _ = try await host.texts(awaiting: ["What are you saving for?"])
            try await Self.tap(startingWith: "\(name), ", on: host)
            for _ in 0..<100 where host.hasSheet { try await Task.sleep(for: .milliseconds(20)) }
            let page = try await host.texts(awaiting: [name]).map(\.string)
            #expect(page.contains(name) && !page.contains(other), "drawn are \(page)")
        }
    }

    // MARK: - The page

    private static let colors = ThemeColors.light

    /// From the top as far apart as `prototype/home-light.jpg` has it, on its
    /// 390 pt: the total's rule 122 under the caps line, the chart's foot 238
    /// under that and the period's rule 307. The stats' rules are 90.5 under the
    /// period's, as in `cat-light.jpg`.
    ///
    /// Its mutations: the 30 over the first section as 38, the 14 over the chart
    /// as 20, the 34 over the stats as 38 → red.
    @Test func thePageStandsAsThePrototypeDoes() async throws {
        let host = try await Self.page(width: 390, height: 900)
        defer { host.close() }
        let picture = try Drawing(host.picture())
        let top = host.safeArea.top

        func rule(from y: CGFloat, to end: CGFloat, x: CGFloat = 200) throws -> CGFloat {
            try #require(
                picture.box(of: Self.colors.rule, in: CGRect(x: x, y: top + y, width: 40, height: end - y)),
                "no rule from \(y) to \(end)"
            ).minY - top
        }
        let total = try rule(from: 160, to: 185)
        #expect(abs(total - 174) < 1.2, "the total's rule is \(total) under the clock")
        let period = try rule(from: total + 290, to: total + 320)
        #expect(abs(period - total - 307) < 1.2, "the period's rule is \(period - total) under the total's")
        let stats = try rule(from: period + 80, to: period + 100)
        #expect(abs(stats - period - 90.5) < 1.2, "the stats' rules are \(stats - period) under the period's")

        // Settings is two sliders, with its box's middle 36 from the edge.
        let glyph = try #require(picture.box(of: Self.colors.ink, in: CGRect(x: 332, y: top, width: 44, height: 48)))
        #expect(abs(glyph.width - 16.2) < 1 && abs(glyph.height - 13.1) < 1 && abs(glyph.midX - 354) < 0.6, "the glyph is \(glyph)")

        // The area's color, straight under the line's start.
        let area = picture.pixel(atX: 32, y: top + total + 230)
        #expect(area != picture.pixel(atX: 10, y: top + total + 230) && area == picture.pixel(atX: 32, y: top + total + 236.5))
        #expect(picture.pixel(atX: 32, y: top + total + 240) == picture.pixel(atX: 10, y: top + total + 240))
    }

    /// Scrolled, the bar is solid and has its hairline and the page's small
    /// title, and what is at the screen's foot is faded.
    ///
    /// Its mutations: the scroll's distance not handed on → red; without the
    /// fade → red; the small title heard as well as the page's → red.
    @Test(arguments: [UIUserInterfaceStyle.light, .dark])
    func scrolledItKeepsItsTitleInASolidBar(mode: UIUserInterfaceStyle) async throws {
        let colors = mode == .light ? ThemeColors.light : .dark
        let host = try await Self.page(height: 812, mode)
        defer { host.close() }

        let end = host.safeArea.top + 48
        // Right of the caps line, whose letters have the rule's color too.
        let hairline = CGRect(x: 280, y: end - 0.4, width: 95, height: 1.6)
        // Short of the controls.
        let middle = CGRect(x: 110, y: host.safeArea.top, width: 150, height: 46)
        let atRest = try Drawing(host.picture())
        #expect(atRest.box(of: colors.rule, in: hairline) == nil, "a hairline at rest")
        #expect(atRest.box(of: colors.ink, in: middle) == nil, "a small title at rest")

        try host.scroll(to: 300)
        _ = try await host.texts()
        let scrolled = try Drawing(host.picture())
        #expect(scrolled.box(of: colors.rule, in: hairline)?.width ?? 0 > 94, "no hairline")
        #expect(scrolled.box(of: colors.ink, in: middle) != nil, "no small title")
        let titles = await host.elements().filter { $0.accessibilityLabel == "Collection" }
        #expect(titles.count <= 1, "the title is spoken \(titles.count) times")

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

    /// At the largest size "Show them" doesn't fit beside its label. It goes
    /// under the rule, with the section's own room above and below it.
    ///
    /// Its mutations: under the label as a word goes → red; without its gap →
    /// red.
    @Test func atTheLargestSizeShowThemStandsUnderItsRule() async throws {
        let host = try Self.page(over: Self.example(), height: 2_400)
        defer { host.close() }
        host.set(.accessibility5)
        _ = try await host.texts(awaiting: ["Show them"])
        let elements = await host.elements()
        func frame(_ start: String) throws -> CGRect {
            try #require(elements.first { $0.accessibilityLabel?.hasPrefix(start) == true }, "no \(start)").accessibilityFrame
        }
        let label = try frame("Keeping it current"), text = try frame("6 pieces have no value yet")
        let picture = try Drawing(host.picture())
        let button = try #require(
            picture.box(of: Self.colors.brass, in: CGRect(x: 0, y: label.maxY, width: 375, height: text.minY - label.maxY)), "no button"
        )
        // Right of the words, whose soft edges have the rule's color too.
        let rule = try #require(
            picture.box(of: Self.colors.rule, in: CGRect(x: 340, y: label.maxY, width: 35, height: button.minY - label.maxY)),
            "no rule between \(label) and \(button)"
        )
        #expect(abs(rule.maxX - 349) < 0.5, "the rule is \(rule)")
        #expect(abs(button.minY - rule.maxY - 14) < 1, "the button is \(button.minY - rule.maxY) under the rule")
        #expect(text.minY - button.maxY > 13, "the text is \(text.minY - button.maxY) under the button")
    }

    /// Money too long for its line is drawn smaller, never cut and never broken
    /// over two.
    ///
    /// Its mutations: the stats' figures, or a category's value or gain, without
    /// `lineLimit(1)` → red, that one; without their scale factor → red.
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
        try container.mainContext.save()
        let host = try Self.page(over: container)
        defer { host.close() }
        host.set(size)

        // The total and its one category's value, and that category's gain.
        let figures = [("$9,876,543,210,987", 2), ("$1,234,567,890,123", 1), ("+$8,641,975,320,864", 2), ("+$7,654,321,098,764", 1)]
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
    /// Its mutations: Paid beside Gain → red; a category's value beside its name
    /// → red; `oneLine` without `fixedSize` → red, the category's gain.
    @Test func atTheLargestSizeNothingSharesALineItNeeds() async throws {
        let host = try await HostedScreen.collection.host()
        defer { host.close() }
        host.set(.accessibility5)
        let texts = ["$117,265", "$130,356", "\u{2212}\u{2060}$13,091", "\u{2212}\u{2060}$3,263", "CATEGORIES", "Instruments", "$24,425", "+$2,249"]
        let drawn = try await host.texts(awaiting: texts)
        for text in texts {
            let lines = drawn.filter { $0.string == text }.map(\.lineCount)
            #expect(lines == [1], "\"\(text)\" takes \(lines) lines")
        }
        // Drawn smaller to share a line, or to fit a row short of room, a figure
        // would still take only one.
        let heights = drawn.filter { texts[1...3].contains($0.string) || $0.string == "$24,425" }.map(\.lineHeight)
        try #require(heights.count == 4)
        #expect(Set(heights).count == 1, "the figures are \(heights) tall")
        let line = drawn.first { $0.string == "15 pieces, 21% of the collection" }?.lineHeight
        #expect(drawn.first { $0.string == "+$2,249" }?.lineHeight == line, "a category's gain isn't as tall as its line")
    }

    /// Each part is one element: a figure with its label, the chart, and a
    /// category with everything its row says.
    ///
    /// Its mutations: the total, a stat or a category left as separate elements →
    /// red; the line under the chart heard as well as the chart → red.
    @Test func eachPartIsSpokenAsOne() async throws {
        let host = try await HostedScreen.collection.host()
        defer { host.close() }
        _ = try await host.texts(awaiting: HostedScreen.collection.expected)
        let elements = await host.elements()
        let spoken = elements.compactMap(\.accessibilityLabel)
        #expect(Array(spoken.drop { $0 != "Collection" }.prefix(17)) == [
            "Collection",
            "Total value, $117,265, \u{2212}\u{2060}$10,664 in value over the past 3 years",
            "Value over the past 3 years", "1 month", "6 months", "1 year", "3 years", "All",
            "Paid, $130,356", "Gain, \u{2212}\u{2060}$13,091", "From sales, \u{2212}\u{2060}$3,263",
            "Keeping it current", "Show them", "6 pieces have no value yet, They aren't in the total.",
            "Categories",
            "Photo, $52,200, 30 pieces, 45% of the collection, +$1,951, Cameras, Lenses, Accessories",
            "Instruments, $24,425, 15 pieces, 21% of the collection, +$2,249, Guitars, Amps, Pedals",
        ], "VoiceOver finds \(spoken)")

        let chart = try #require(elements.first { $0.accessibilityLabel == "Value over the past 3 years" })
        #expect(chart.accessibilityValue?.hasPrefix("$117,265 now, from ") == true, "the chart says \(chart.accessibilityValue ?? "nothing")")
        let chosen = elements.filter { $0.accessibilityTraits.contains(.selected) }.compactMap(\.accessibilityLabel)
        #expect(chosen == ["3 years"])
        #expect(elements.first { $0.accessibilityLabel?.hasPrefix("Photo, ") == true }?.accessibilityTraits.contains(.button) == true)
    }

    /// With nothing valued there is no figure, no share and no chart: every one
    /// would read as zero. Without a sale there is no "From sales".
    ///
    /// Its mutation: Paid and Gain without their gate → red.
    @Test func aCollectionWithNoValuesClaimsNone() async throws {
        let host = try await HostedScreen.collectionUnvalued.host()
        defer { host.close() }
        let texts = try await host.texts(awaiting: HostedScreen.collectionUnvalued.expected).map(\.string)
        #expect(texts.filter { $0 == "Not yet valued" }.count == 2, "the total and the category")
        #expect(!texts.contains { $0.contains("$") || $0.contains("%") || ["Paid", "Gain", "From sales", "3Y"].contains($0) }, "the page says \(texts)")
    }

    // MARK: - What a tap does

    /// Each place on the page leads where it says.
    ///
    /// Its mutations: a category pushed by its place in the list → red; either
    /// button without a style of its own → red, both fire.
    @Test func eachPlaceLeadsOn() async throws {
        let container = try makeInMemoryContainer()
        try UITestSeed.collection(into: container.mainContext, now: .now)
        for (label, route) in [
            ("From sales, ", AppRouter.CollectionRoute.sales), ("Show them", .unvalued), ("Instruments, ", .category("instruments")),
        ] {
            let router = AppRouter()
            let host = try Self.page(over: container, router: router)
            defer { host.close() }
            _ = try await host.texts(awaiting: ["CATEGORIES"])
            try await Self.tap(startingWith: label, on: host)
            #expect(router.collectionPath == [route], "\(label) opens \(router.collectionPath)")
        }
    }

    @Test func theOnlyPieceWithoutAValueOpens() async throws {
        let container = try makeInMemoryContainer()
        let item = Item(name: "Contax T2", categoryPath: "Photo/Cameras", purchasePriceCents: 80_000)
        container.mainContext.insert(item)
        try container.mainContext.save()
        let router = AppRouter()
        let host = try Self.page(over: container, router: router)
        defer { host.close() }
        _ = try await host.texts(awaiting: ["Show it"])
        try await Self.tap("Show it", on: host)
        #expect(router.collectionPath == [.piece(item.id, row: item.persistentModelID)])
    }

    /// A period's word redraws the chart's label and value.
    @Test func aPeriodIsChosenByItsWord() async throws {
        let host = try await HostedScreen.collection.host()
        defer { host.close() }
        _ = try await host.texts(awaiting: ["1M"])
        // Voice Control answers to the word drawn as well.
        let word = await host.elements().first { $0.accessibilityLabel == "1 month" }
        #expect(word?.accessibilityUserInputLabels == ["1M", "1 month"])
        try await Self.tap("1 month", on: host)
        let texts = try await host.texts(awaiting: ["Apr 2026"]).map(\.string)
        #expect(texts.contains("Apr 2026") && texts.contains { $0.hasSuffix(" in value over the past month") }, "drawn are \(texts)")
    }

    /// While it is showing, the page reads the store again after a save.
    ///
    /// Its mutation: without the `onChange` of `changes` → red.
    @Test func aSaveShowsWhileThePageIsOpen() async throws {
        let container = try makeInMemoryContainer()
        container.mainContext.insert(Item(name: "Contax T2", categoryPath: "Photo/Cameras", purchasePriceCents: 80_000, currentValueCents: 90_000))
        try container.mainContext.save()
        let host = try Self.page(over: container)
        defer { host.close() }
        _ = try await host.texts(awaiting: ["1 PIECE IN 1 CATEGORY"])
        container.mainContext.insert(Item(name: "Vox AC15", categoryPath: "Music/Amps", purchasePriceCents: 80_000, currentValueCents: 20_000))
        try container.mainContext.save()
        let texts = try await host.texts(awaiting: ["2 PIECES IN 2 CATEGORIES", "$1,100"]).map(\.string)
        #expect(texts.contains("2 PIECES IN 2 CATEGORIES") && texts.contains("$1,100"), "drawn are \(texts)")
    }

    private static func page(
        over container: ModelContainer, router: AppRouter = AppRouter(), width: CGFloat = ScreenHost.width, height: CGFloat = 9_000
    ) throws -> ScreenHost {
        try ScreenHost(over: container, router: router, width: width, height: height) {
            NavigationStack {
                CollectionView(
                    library: CollectionLibrary(modelContext: container.mainContext), choices: ScreenHost.freshChoices(),
                    syncMonitor: .notSyncing
                )
            }
        }
    }

    private static func example() throws -> ModelContainer {
        let container = try makeInMemoryContainer()
        try UITestSeed.collection(into: container.mainContext, now: .now)
        return container
    }

    /// Over the example collection.
    private static func page(width: CGFloat = ScreenHost.width, height: CGFloat, _ mode: UIUserInterfaceStyle = .light) async throws -> ScreenHost {
        let host = try page(over: example(), width: width, height: height)
        host.set(.large, mode)
        _ = try await host.texts(awaiting: ["TOTAL VALUE"])
        return host
    }

    /// Fills in the form + opens with a name, a category and a price, and saves.
    ///
    /// - Parameter start: the category the form starts in, which is no field
    ///   until it is tapped.
    private static func add(_ words: [String], insteadOf start: String? = nil, on host: ScreenHost) async throws {
        try await tap("Add a piece", on: host)
        if let start { try await tap("Category, \(start)", on: host) }
        for _ in 0..<50 where host.textFields.count < 3 { try await Task.sleep(for: .milliseconds(20)) }
        let fields = host.textFields
        try #require(fields.count == 3, "the form's fields are \(fields.map(\.accessibilityLabel))")
        for (field, text) in zip(fields, words) {
            field.typeWithoutTheSystemKeyboard()
            try #require(field.becomeFirstResponder())
            field.selectAll(nil)
            field.insertText(text)
            _ = await host.elements()
        }
        try await tap("Save item", on: host)
        for _ in 0..<100 where host.hasSheet { try await Task.sleep(for: .milliseconds(20)) }
    }

    private static func tap(startingWith label: String, on host: ScreenHost) async throws {
        let whole = await host.elements().compactMap(\.accessibilityLabel).first { $0.hasPrefix(label) }
        try await tap(try #require(whole, "nothing starts with \(label)"), on: host)
    }

    private static func tap(_ label: String, on host: ScreenHost) async throws {
        var found: NSObject?
        for _ in 0..<20 where found == nil {
            found = await host.elements().first { $0.accessibilityLabel == label }
        }
        #expect(try #require(found, "no \(label)").accessibilityActivate(), "\(label) doesn't answer")
    }
}
