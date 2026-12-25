import SwiftData
import SwiftUI
import Testing
import UIKit
@testable import Trove

/// A category's page, driven as VoiceOver does. What it says is
/// `CategoryViewModelTests`'.
@Suite("Category screen", .serialized)
struct CategoryScreenTests {
    private static let colors = ThemeColors.light

    private func example() throws -> ModelContainer {
        let container = try makeInMemoryContainer()
        try UITestSeed.collection(into: container.mainContext, now: .now)
        return container
    }

    private func open(
        _ key: String, over container: ModelContainer, router: AppRouter = AppRouter(), choices: BrowseChoices = ScreenHost.freshChoices(),
        width: CGFloat = ScreenHost.width, height: CGFloat = 812
    ) throws -> ScreenHost {
        let context = container.mainContext
        let library = CollectionLibrary(modelContext: context)
        library.load()
        return try ScreenHost(over: container, router: router, width: width, height: height) {
            NavigationStack {
                CategoryView(key: key, library: library, choices: choices, modelContext: context)
            }
            .environment(\.categoryTints, library.tints)
        }
    }

    private func element(_ start: String, on host: ScreenHost) async throws -> NSObject {
        for _ in 0..<20 {
            if let found = await host.elements().first(where: { $0.accessibilityLabel?.hasPrefix(start) == true }) { return found }
        }
        let spoken = await host.elements().compactMap(\.accessibilityLabel)
        return try #require(nil as NSObject?, "nothing starts \"\(start)\", only \(spoken)")
    }

    // MARK: - As the prototype

    /// The words' rule stops 10 short of the two buttons, and 48 under the tabs'.
    /// Two squares share the width, 18 apart, as `prototype/squares-light.jpg`
    /// has them on its 390 pt.
    ///
    /// Its mutations: the buttons without their −8 → red; the squares 12 apart →
    /// red.
    @Test func thePiecesStandAsThePrototypes() async throws {
        let choices = ScreenHost.freshChoices()
        choices.setLayout(.squares, in: "computers")
        let host = try open("computers", over: example(), choices: choices, width: 390)
        defer { host.close() }
        host.set(.large)
        try await host.tap("Pieces")
        _ = try await host.texts(awaiting: ["Keep"])
        let picture = try Drawing(host.picture())
        let top = host.safeArea.top

        // Right of the words and left of the glyphs, whose soft edges have the
        // rule's color too.
        func rule(from y: CGFloat, to end: CGFloat, before x: CGFloat) throws -> CGRect {
            try #require(picture.box(of: Self.colors.rule, in: CGRect(x: 240, y: top + y, width: x - 240, height: end - y)), "no rule")
        }
        let tabs = try rule(from: 170, to: 210, before: 390)
        #expect(abs(tabs.maxX - 364) < 0.5, "the tabs' rule is \(tabs)")
        let words = try rule(from: tabs.maxY - top + 30, to: tabs.maxY - top + 60, before: 300)
        #expect(abs(words.minY - tabs.minY - 48) < 1 && abs(words.maxX - 282) < 0.5, "the words' rule is \(words)")

        let frames = await host.elements().filter { $0.accessibilityLabel?.contains(", Keep ") == true }.prefix(2).map(\.accessibilityFrame)
        try #require(frames.count == 2)
        #expect(abs(frames[0].minX - 26) < 0.5 && abs(frames[0].maxX - 186) < 0.5, "the first square is \(frames[0])")
        #expect(abs(frames[1].minX - 204) < 0.5 && abs(frames[1].maxX - 364) < 0.5, "the second square is \(frames[1])")
    }

    // MARK: - What it says

    /// Its mutations: a type, the wish or a mover left as separate elements → red.
    @Test func eachPartOfTheOverviewIsSpokenAsOne() async throws {
        let host = try open("microphones", over: example(), height: 9_000)
        defer { host.close() }
        _ = try await host.texts(awaiting: ["Up the most"])
        let elements = await host.elements()
        let spoken = elements.compactMap(\.accessibilityLabel)
        #expect(Array(spoken.drop { $0 != "By type" }) == [
            "By type", "Condenser, 4 pieces, $4,920", "Ribbon, 1 piece, $1,060", "Dynamic, 3 pieces, $700",
            "Next on your wishlist", "Coles 4038, Ribbon, Soon, Estimated cost $1,250", "Pieces here you rated 1 or 2 are worth $345.",
            "Up the most, Royer R-121, +8%", "Down the most, Rode NT1 5th Generation, \u{2212}\u{2060}38%",
        ], "VoiceOver finds \(spoken)")
        #expect(elements.filter { $0.accessibilityTraits.contains(.selected) }.compactMap(\.accessibilityLabel) == ["Overview", "3 years"])
    }

    /// A section is a heading and a button that says whether it is open. Closed,
    /// its rows are gone.
    ///
    /// Its mutations: without the trait or the value → red; the rows drawn
    /// whether or not it is open → red.
    @Test func aSectionIsAHeadingThatCloses() async throws {
        let host = try open("microphones", over: example(), height: 2_000)
        defer { host.close() }
        try await host.tap("Pieces")
        let header = try await element("Dynamic, Type, 3 pieces, $700", on: host)
        #expect(header.accessibilityTraits.isSuperset(of: [.header, .button]))
        #expect(header.accessibilityValue == "Expanded")
        _ = try await element("Shure SM57, ", on: host)

        #expect(header.accessibilityActivate())
        var spoken: [String] = ["Shure SM57, "]
        for _ in 0..<20 where spoken.contains(where: { $0.hasPrefix("Shure SM57, ") }) {
            spoken = await host.elements().compactMap(\.accessibilityLabel)
        }
        #expect(!spoken.contains { $0.hasPrefix("Shure ") } && spoken.contains { $0.hasPrefix("Royer R-121, ") }, "spoken are \(spoken)")
        #expect(try await element("Dynamic, ", on: host).accessibilityValue == "Collapsed")
    }

    // MARK: - What a tap does

    /// The type's section is under the bar, whatever was above it.
    ///
    /// Its mutation: without the scroll → red.
    @Test(arguments: BrowseChoices.Layout.allCases)
    func aTypeOnTheOverviewOpensAtItsSection(layout: BrowseChoices.Layout) async throws {
        let choices = ScreenHost.freshChoices()
        choices.setOrganize(.keep, in: "photo")
        choices.setLayout(layout, in: "photo")
        let host = try open("photo", over: example(), choices: choices, height: 1_400)
        defer { host.close() }
        try await host.tap("Lenses")
        var frame = CGRect.null
        for _ in 0..<20 where frame.isNull || frame.minY > 160 {
            frame = try await element("Lenses, Type, 12 pieces", on: host).accessibilityFrame
        }
        #expect(frame.minY < 160 && frame.minY > host.safeArea.top, "the section is at \(frame)")
        #expect(choices.organize(in: "photo") == .type)
    }

    /// "From sales" is far down at the largest size. The three words are on the
    /// screen after it, as they stood before the page was scrolled.
    ///
    /// Its mutation: without the scroll → red.
    @Test func fromSalesShowsSoldFromTheTop() async throws {
        let host = try open("photo", over: example(), height: 667)
        defer { host.close() }
        host.set(.accessibility5)
        let atRest = try await element("Sold", on: host).accessibilityFrame.origin
        try host.scroll(to: 1_200)
        let before = try await element("From sales, ", on: host).accessibilityFrame
        #expect(before.minY > 0 && before.maxY < 667, "\"From sales\" is at \(before)")

        try await host.tap("From sales")
        var tab: NSObject?
        for _ in 0..<20 where tab?.accessibilityFrame.origin != atRest {
            tab = await host.elements().first { $0.accessibilityLabel == "Sold" }
        }
        #expect(tab?.accessibilityFrame.origin == atRest, "Sold is at \(String(describing: tab?.accessibilityFrame)), and was at \(atRest)")
        #expect(tab?.accessibilityTraits.contains(.selected) == true)
    }

    /// Its mutation: `show(_:)` going to the top as "From sales" does → red.
    @Test func aTabTappedByHandKeepsItsPlace() async throws {
        let host = try open("photo", over: example())
        defer { host.close() }
        host.set(.large)
        let atRest = try await element("Pieces", on: host).accessibilityFrame
        try host.scroll(to: 80)
        try await host.tap("Pieces")
        _ = try await element("Type", on: host)
        let after = try await element("Pieces", on: host).accessibilityFrame
        #expect(abs(atRest.minY - after.minY - 80) < 1, "the words went from \(atRest) to \(after)")
    }

    /// Each place leads where it says, and "From sales" to the Sold tab here.
    ///
    /// Its mutations: a button in the list without a style of its own → red, all
    /// in its row fire; "From sales" opening every sale → red.
    @Test func eachPlaceLeadsOn() async throws {
        let container = try example()
        let context = container.mainContext
        func item(_ name: String) throws -> AppRouter.CollectionRoute {
            let item = try #require(try context.fetch(FetchDescriptor<Item>()).first { $0.name == name })
            return .piece(item.id, row: item.persistentModelID)
        }
        let wish = try #require(try context.fetch(FetchDescriptor<WishlistItem>()).first { $0.name == "Coles 4038" }).id
        for (label, route) in try [
            ("Coles 4038", AppRouter.CollectionRoute.wish(wish)), ("Up the most", item("Royer R-121")),
            ("Down the most", item("Rode NT1 5th Generation")),
        ] {
            let router = AppRouter()
            let host = try open("microphones", over: container, router: router, height: 9_000)
            defer { host.close() }
            try await host.tap(label)
            #expect(router.collectionPath == [route], "\(label) opens \(router.collectionPath)")
        }

        let router = AppRouter()
        let host = try open("microphones", over: container, router: router, height: 9_000)
        defer { host.close() }
        try await host.tap("From sales")
        let sale = try await element("Rode NT1-A, ", on: host)
        #expect(router.collectionPath.isEmpty)
        #expect(sale.accessibilityCustomActions?.map(\.name) == ["Delete"])
    }

    /// The two glyphs switch between rows with their swipes and squares that open
    /// their piece.
    ///
    /// Its mutations: a row without its actions → red; the choice not drawn → red.
    @Test func piecesAreAListOrSquares() async throws {
        let container = try example()
        let router = AppRouter(), choices = ScreenHost.freshChoices()
        let host = try open("microphones", over: container, router: router, choices: choices, height: 9_000)
        defer { host.close() }
        try await host.tap("Pieces")
        let row = try await element("Shure SM57, ", on: host)
        #expect(row.accessibilityCustomActions?.map(\.name).sorted() == ["Copy", "Delete", "Edit", "Sell"])
        #expect(row.accessibilityTraits.contains(.button))

        try await host.tap("Show as squares")
        _ = try await host.texts()
        let square = try await element("Shure SM57, ", on: host)
        #expect(square.accessibilityTraits.contains(.button) && square.accessibilityFrame.height > 150, "a square is \(square.accessibilityFrame)")
        #expect(square.accessibilityActivate())
        let item = try #require(try container.mainContext.fetch(FetchDescriptor<Item>()).first { $0.name == "Shure SM57" })
        #expect(router.collectionPath == [.piece(item.id, row: item.persistentModelID)])
        #expect(choices.layout(in: "microphones") == .squares)
    }

    // MARK: - In the app

    /// + on a category's page adds to it, in the category's own
    /// spelling. It still does once the last piece has gone.
    ///
    /// Its mutations: the form's `startingIn` not handed on → red; the name asked
    /// of the categories there are now → red, once emptied.
    @Test(arguments: [false, true])
    func plusFillsInTheCategory(isEmptied: Bool) async throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        for (name, path) in [("Contax T2", "Photo/Cameras"), ("Vox AC15", "Music/Amps")] {
            context.insert(Item(name: name, categoryPath: path, purchasePriceCents: 80_000, currentValueCents: 90_000))
        }
        try context.save()
        let host = try ScreenHost(over: container, height: 1_400) { ContentView() }
        defer { host.close() }
        try await host.tap("Photo")
        _ = try await host.texts(awaiting: ["BY TYPE"])
        if isEmptied {
            context.delete(try #require(try context.fetch(FetchDescriptor<Item>()).first { $0.name == "Contax T2" }))
            try context.save()
            let texts = try await host.texts(awaiting: ["Nothing in Photo yet."]).map(\.string)
            #expect(texts.contains("Nothing in Photo yet."), "drawn are \(texts)")
        }

        try await host.tap("Add a piece")
        for _ in 0..<50 where host.textFields.count < 2 { try await Task.sleep(for: .milliseconds(20)) }
        // A category that is filled in is no field until it is tapped.
        let fields = host.textFields
        try #require(fields.count == 2, "the form's fields say \(fields.map(\.text))")
        for (field, text) in zip(fields, ["Nikon F3", "300"]) {
            field.typeWithoutTheSystemKeyboard()
            try #require(field.becomeFirstResponder())
            field.insertText(text)
            _ = await host.elements()
        }
        try await host.tap("Save item")
        _ = try await host.texts(awaiting: ["Nikon F3", "YOUR VALUE"])
        let added = try ModelContext(container).fetch(FetchDescriptor<Item>()).first { $0.name == "Nikon F3" }
        #expect(added?.categoryPath == "Photo")
    }

    /// The wish opens over its category, and its sell plan over that.
    @Test func theNextWishOpensAndItsPlanAfterIt() async throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        context.insert(Item(name: "Contax T2", categoryPath: "Photo/Cameras", purchasePriceCents: 80_000, currentValueCents: 90_000))
        let wish = WishlistItem(name: "Leica M6", categoryPath: "Photo/Cameras", estimatedCostCents: 310_000)
        context.insert(wish)
        SellPlanStore.create(for: wish, at: .now)
        try context.save()
        let host = try ScreenHost(over: container, height: 1_400) { ContentView() }
        defer { host.close() }
        try await host.tap("Photo")
        try await host.tap("Leica M6")
        let page = try await host.texts(awaiting: ["ESTIMATED COST"]).map(\.string)
        #expect(page.contains("ESTIMATED COST"), "drawn are \(page)")
        let spoken = await host.elements().compactMap(\.accessibilityLabel)
        let button = try #require(spoken.first { $0.localizedCaseInsensitiveContains("sell plan") }, "spoken are \(spoken)")
        try await host.tap(button)
        let plan = try await host.texts(awaiting: ["Contax T2"]).map(\.string)
        #expect(plan.contains("Contax T2"), "drawn are \(plan)")
    }
}
