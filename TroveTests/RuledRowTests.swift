import CoreGraphics
import SwiftData
import SwiftUI
import Testing
@testable import Trove

/// `025` plan §3, G9 (criterion 5): the pieces every list and page draws its
/// rows with, measured from what they render.
private enum Look: String, CaseIterable, CustomTestStringConvertible {
    case light, dark

    var theme: Theme { self == .light ? .light : .dark }
    var testDescription: String { rawValue }
}

/// The room between the gutters of a 375 pt phone.
private let room = 375 - 2 * ThemeMetrics.standard.gutter
private let gutter = ThemeMetrics.standard.gutter

@Suite("Ruled row")
struct RuledRowTests {
    /// The content every row here holds, in a color no token has.
    private static let block = Color(red: 0, green: 0, blue: 1)

    /// Unnumbered, because a number's soft edges pass through the rule's color.
    ///
    /// Its mutations: the rule without its trailing inset → red; the last
    /// row's opacity 1 → red.
    @Test(arguments: Look.allCases)
    fileprivate func theRuleStopsShortAndTheLastRowHasNone(look: Look) throws {
        let row = try draw(number: nil, look: look)
        let rule = try #require(row.box(of: look.theme.colors.rule), "the row drew no rule")
        #expect(abs(rule.minX - gutter) < 0.5, "the rule starts at \(rule.minX), the content at \(gutter)")
        #expect(abs(rule.maxX - (375 - gutter - 100)) < 0.5, "the rule ends at \(rule.maxX)")
        #expect(abs(rule.height - 1) < 0.5 && abs(rule.maxY - row.size.height) < 0.5, "the rule is \(rule)")

        let last = try draw(number: nil, isLast: true, look: look)
        #expect(last.box(of: look.theme.colors.rule) == nil, "the last row drew a rule")
        #expect(last.size == row.size && row.size.height == 66, "rows of \(row.size) and \(last.size)")
    }

    /// Its mutations: the number in an `HStack` with the content → red; the
    /// number 16 to the left instead of 21 → red.
    @Test(arguments: Look.allCases, [DynamicTypeSize.large, .xxxLarge])
    fileprivate func theNumberSitsInTheMarginAndMovesNothing(look: Look, size: DynamicTypeSize) throws {
        let bare = try draw(number: nil, look: look, size: size)
        let content = try #require(bare.box(of: Self.block))
        #expect(abs(content.minX - gutter) < 0.5, "the content starts at \(content.minX), the title at \(gutter)")
        #expect(bare.ink(on: look.theme.colors.page, from: 0, to: gutter - 1) == nil, "a row without a number drew one")

        for number in [1, 12, 1284] {
            let row = try draw(number: number, look: look, size: size)
            #expect(row.box(of: Self.block) == content, "\(number) moved the content")
            #expect(row.size == bare.size, "\(number) changed the row's size")

            let ink = try #require(
                row.ink(on: look.theme.colors.page, from: 0, to: gutter - 1), "\(number) isn't in the margin"
            )
            // An italic leans a fraction of a point out of its own box.
            #expect(ink.minX >= 4.5 && ink.maxX <= 21, "\(number) is drawn from \(ink.minX) to \(ink.maxX)")
            #expect(ink.maxX >= 17, "\(number) isn't at the right of its room: it ends at \(ink.maxX)")
            #expect(abs(ink.midY - content.midY) < 3, "\(number) is centered on \(ink.midY), the row on \(content.midY)")
            #expect(row.box(of: look.theme.colors.brass, within: 0.05) != nil, "\(number) isn't brass")
        }
    }

    /// R9, and T004's review: there the number is a line anyone can read, not
    /// the margin's shrunken one.
    ///
    /// Its mutations: the number left in the margin at every size → red; its
    /// line held at `xxLarge` → red.
    @Test(arguments: Look.allCases, [1, 12, 1284])
    fileprivate func atTheLargestSizeTheNumberHasItsOwnLine(look: Look, number: Int) throws {
        let row = try draw(number: number, look: look, size: .accessibility5)
        let content = try #require(row.box(of: Self.block))
        let ink = try #require(row.box(of: look.theme.colors.brass, within: 0.15), "\(number) isn't drawn")
        #expect(row.ink(on: look.theme.colors.page, from: 0, to: gutter - 1.5) == nil, "\(number) is still in the margin")
        #expect(ink.maxY <= content.minY, "\(number) ends at \(ink.maxY), and the content starts at \(content.minY)")
        #expect(abs(content.minX - gutter) < 0.5, "the content starts at \(content.minX)")

        let atXXLarge = try #require(
            try draw(number: number, look: look, size: .xxLarge).ink(on: look.theme.colors.page, from: 0, to: gutter - 1)
        )
        print("Margin number \(number), \(look) — \(atXXLarge.height) pt tall at xxLarge, \(ink.height) at the largest size")
        #expect(ink.height > atXXLarge.height * 1.5, "\(ink.height) pt tall, and \(atXXLarge.height) at xxLarge")
    }

    /// The number has two digits at least, shrinks and is never cut, in a real
    /// list (G29). Its mutations: the margin's `minimumScaleFactor` removed →
    /// red; the plain number → red.
    @Test func inAListEveryNumberIsDrawnWhole() async throws {
        let numbers = [1, 12, 1284], drawn = ["01", "12", "1284"]
        let host = try ScreenHost(over: makeInMemoryContainer()) {
            List(numbers, id: \.self) { number in
                RuledRow(number: number, isLast: number == 1284) { Text("Contax T2") }
                    .listRowInsets(EdgeInsets(top: 0, leading: gutter, bottom: 0, trailing: gutter))
            }
            .listStyle(.plain)
        }
        defer { host.close() }

        for size in HostedScreen.sizes {
            host.set(size)
            let texts = try await host.texts(awaiting: drawn)
            #expect(texts.map(\.string).filter { $0.allSatisfy(\.isNumber) } == drawn, "\(size)")
            #expect(texts.filter(\.isShortened).isEmpty, "\(size): shortened")
        }
    }

    /// The same on every tab, as the text grows on an open page: nothing is
    /// drawn in the last points before the picture.
    ///
    /// Its mutations: the number without its `minimumScaleFactor`, at a width of
    /// its own → red; its room 5 to the right → red.
    @Test func onEveryScreenTheNumberStaysClearOfThePicture() async throws {
        let container = try makeInMemoryContainer(), context = container.mainContext
        try UITestSeed.collection(into: context, now: .now)
        let library = CollectionLibrary(modelContext: context), choices = ScreenHost.freshChoices()
        library.load()
        // The example has no plan.
        let wish = try #require(try context.fetch(FetchDescriptor<WishlistItem>()).first)
        SellPlanStore.create(for: wish, at: .now)
        try context.save()

        let screens: [(name: String, tab: String?, view: AnyView)] = [
            ("Collection", nil, AnyView(CollectionView(library: library, choices: choices, syncMonitor: .notSyncing))),
            ("Pieces", "Pieces", AnyView(CategoryView(key: "microphones", library: library, choices: choices, modelContext: context))),
            ("Wishlist", nil, AnyView(WishlistView(modelContext: context, syncMonitor: .notSyncing))),
            ("Plans", nil, AnyView(PlansView(modelContext: context))),
        ]
        for (name, tab, view) in screens {
            let host = try ScreenHost(over: container, height: 1_800, isRecording: false) { NavigationStack { view } }
            defer { host.close() }
            host.set(.large)
            if let tab { try await host.tap(tab) }
            for size in [DynamicTypeSize.large, .xxxLarge] {
                host.set(size)
                _ = await host.elements()
                // Short of the titles, whose "W" leans out of its own box.
                let ink = try #require(
                    Drawing(host.picture()).ink(on: ThemeColors.light.page, from: 0, to: gutter - 3), "\(name) has no numbers"
                )
                #expect(ink.minX >= 4.5 && ink.maxX <= 21, "\(name), \(size): the numbers run from \(ink.minX) to \(ink.maxX)")
            }
        }
    }

    private func draw(
        number: Int?, isLast: Bool = false, look: Look, size: DynamicTypeSize = .large
    ) throws -> Drawing {
        try Drawing(
            RuledRow(number: number, isLast: isLast) { Self.block.frame(width: 60, height: 30) }
                .padding(.horizontal, gutter)
                .frame(width: 375),
            look.theme, size
        )
    }
}

@Suite("Stacking row")
struct StackingRowTests {
    private static let first = Color(red: 0, green: 0, blue: 1)
    private static let second = Color(red: 1, green: 0, blue: 1)

    /// Its mutations: always an `HStack` → red; stacked from `xxxLarge` → red.
    @Test(arguments: [DynamicTypeSize.large, .xxxLarge, .accessibility1, .accessibility5])
    func itStacksOnlyAtTheAccessibilitySizes(size: DynamicTypeSize) throws {
        let row = try Drawing(
            StackingRow(spacing: 13) {
                Self.first.frame(width: 40, height: 20)
                Self.second.frame(width: 40, height: 20)
            },
            .light, size
        )
        let first = try #require(row.box(of: Self.first))
        let second = try #require(row.box(of: Self.second))
        if size.isAccessibilitySize {
            #expect(second.minX == first.minX && second.minY >= first.maxY, "\(first), then \(second)")
        } else {
            #expect(second.minY == first.minY && second.minX == first.maxX + 13, "\(first), then \(second)")
        }
    }
}

@Suite("Wrap layout")
struct WrapLayoutTests {
    private static let colors = [
        Color(red: 0, green: 0, blue: 1), Color(red: 1, green: 0, blue: 1), Color(red: 0, green: 1, blue: 1),
    ]

    /// One child wider than the line wraps inside it. Its mutation: the child
    /// placed at the width it asked for → red.
    @Test func aChildWiderThanTheLineWrapsInsideIt() throws {
        let name = Text(UITestSeed.lookLongName).font(ThemeTypography.standard.heading)
        let oneLine = try Drawing(name, .light, .large).size
        try #require(oneLine.width > room)

        let wrapped = try Drawing(WrapLayout { name }.frame(maxWidth: .infinity, alignment: .leading).frame(width: room), .light, .large)
        let ink = try #require(wrapped.ink(on: ThemeColors.light.page, from: 0, to: room))
        #expect(wrapped.size.height > oneLine.height * 1.5, "\(wrapped.size) pt, and one line is \(oneLine)")
        #expect(ink.maxX <= room - 1, "the text runs to \(ink.maxX) of \(room)")
    }

    /// Its mutations: every child on the first line → red; every child on a
    /// line of its own → red, three.
    @Test func twoAndThreeChildrenThatDontFitTakeNewLines() throws {
        let two = try boxes(widths: [200, 200])
        #expect(two[1].minX == 0 && two[1].minY == two[0].maxY + 8, "\(two)")

        let three = try boxes(widths: [150, 150, 150])
        #expect(three[1].minX == three[0].maxX + 8 && three[1].minY == three[0].minY, "\(three)")
        #expect(three[2].minX == 0 && three[2].minY == three[0].maxY + 8, "\(three)")

        let fitting = try boxes(widths: [90, 90, 90])
        #expect(fitting.map(\.minY) == [0, 0, 0] && fitting.map(\.minX) == [0, 98, 196], "\(fitting)")
    }

    private func boxes(widths: [CGFloat]) throws -> [CGRect] {
        let drawing = try Drawing(
            WrapLayout {
                ForEach(Array(widths.enumerated()), id: \.offset) { index, width in
                    Self.colors[index].frame(width: width, height: 20)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(width: room),
            .light, .large
        )
        return try widths.indices.map { try #require(drawing.box(of: Self.colors[$0]), "child \($0) isn't drawn") }
    }

    // MARK: - The category path

    /// Its mutation: the path in an `HStack` → red, both.
    @Test(arguments: [DynamicTypeSize.large, .accessibility5])
    func aDeepPathWrapsBetweenItsSegments(size: DynamicTypeSize) throws {
        let type = ThemeTypography.standard
        let label = CategoryPathLabel(path: "Photography/Cameras/Medium format").font(type.titleLong)
        let segment = try Drawing(Text("Photography").font(type.titleLong), .light, size)
        let path = try Drawing(label.frame(maxWidth: .infinity, alignment: .leading).frame(width: room), .light, size)
        // One segment to a line. At the largest size "Medium format" takes two,
        // and "Photography", with 5 pt to spare, isn't broken by its arrow.
        let lines = Int(path.size.height / segment.size.height)
        #expect(lines == (size == .large ? 3 : 4), "\(lines) lines: \(path.size) pt, one segment \(segment.size)")
        let ink = try #require(path.ink(on: ThemeColors.light.page, from: 0, to: room))
        #expect(ink.maxX <= room, "the path runs to \(ink.maxX) of \(room)")
    }

    /// Its mutation: a nil width read as a phone's → red.
    @Test(arguments: [DynamicTypeSize.large, .accessibility5])
    func inASidewaysScrollAPathStaysOnOneLine(size: DynamicTypeSize) async throws {
        let path = "Photography/Cameras/Medium format/Folding cameras"
        let heights = Heights()
        let host = try ScreenHost(over: makeInMemoryContainer()) {
            ScrollView(.horizontal) {
                HStack {
                    CategoryPathLabel(path: path).font(ThemeTypography.standard.chip)
                        .onGeometryChange(for: CGFloat.self, of: \.size.height) { heights.path = $0 }
                    Text("Photography").font(ThemeTypography.standard.chip)
                        .onGeometryChange(for: CGFloat.self, of: \.size.height) { heights.line = $0 }
                }
            }
        }
        defer { host.close() }
        host.set(size)
        _ = try await host.texts(awaiting: ["Photography"])

        #expect(heights.line > 10)
        #expect(abs(heights.path - heights.line) < 1, "the path is \(heights.path) pt tall, one line \(heights.line)")
    }

    private final class Heights {
        var path: CGFloat = 0
        var line: CGFloat = 0
    }
}

@Suite("Detail section")
struct DetailSectionTests {
    /// G27: the rule stops 14 short of what stands at the right, which is
    /// centered on it and moves nothing.
    ///
    /// Its mutations: the rule at full width → red; the word on the label's
    /// baseline → red.
    @Test(arguments: Look.allCases)
    fileprivate func theRuleStopsShortOfWhatStandsBesideIt(look: Look) throws {
        let mark = Color(red: 0, green: 0, blue: 1), body = Color(red: 1, green: 0, blue: 1)
        let plain = try Drawing(
            DetailSection(title: "Sold for") { body.frame(height: 20) }.frame(width: room), look.theme, .large
        )
        let beside = try Drawing(
            DetailSection(title: "Sold for") { body.frame(height: 20) } aside: { mark.frame(width: 60, height: 20) }
                .frame(width: room),
            look.theme, .large
        )
        let whole = try #require(plain.box(of: look.theme.colors.rule, below: 15), "the heading has no rule")
        #expect(whole.minX == 0 && whole.maxX == room, "with nothing beside it the rule is \(whole)")

        let rule = try #require(beside.box(of: look.theme.colors.rule, below: 15))
        let right = try #require(beside.box(of: mark))
        #expect(rule.minX == 0 && abs(rule.maxX - (room - 60 - 14)) < 0.5, "the rule is \(rule)")
        #expect(right.maxX == room && abs(right.midY - rule.midY) < 0.5, "\(right) beside the rule at \(rule)")

        let content = try #require(beside.box(of: body))
        #expect(rule.minY == whole.minY && content == plain.box(of: body), "it moved the rule or the content")
        #expect(abs(content.minY - rule.maxY - 14) < 0.5, "the content is \(content.minY - rule.maxY) under the rule")
    }

    /// A word goes on the rule while both fit on one line, and under the label
    /// when they don't.
    ///
    /// Its mutations: the word always beside the label → red, at the largest
    /// size; always under it → red, at the default; the word without
    /// `fixedSize` → red, "Leaning sell" on two lines.
    @Test(arguments: Look.allCases)
    fileprivate func theItalicWordGoesUnderTheLabelWhenItDoesntFit(look: Look) throws {
        func section(_ title: String, _ word: String?, _ size: DynamicTypeSize) throws -> Drawing {
            try Drawing(
                DetailSection(title: title, aside: word) { Color.clear.frame(height: 1) }.frame(width: room), look.theme, size
            )
        }
        func alone(_ word: String, _ size: DynamicTypeSize) throws -> CGSize {
            try Drawing(Text(word).font(look.theme.typography.italic), look.theme, size).size
        }
        func rule(of drawing: Drawing, under label: CGFloat, short width: CGFloat) -> CGRect? {
            drawing.box(of: look.theme.colors.rule, in: CGRect(x: 0, y: label, width: room - width, height: 16))
        }
        for (title, word, size) in [("Condition", "Excellent", DynamicTypeSize.large), ("Keep", "Leaning sell", .accessibility5)] {
            let label = try section(title, nil, size).size.height - 14 - 1 - 9
            let width = try alone(word, size).width
            let line = try #require(rule(of: section(title, word, size), under: label, short: width))
            #expect(abs(line.maxX - (room - width - 14)) < 1, "\(word), \(size): the rule ends at \(line.maxX), the word is \(width)")
        }

        let largest = try section("Condition", "Excellent", .accessibility5)
        let label = try section("Condition", nil, .accessibility5)
        let word = try alone("Excellent", .accessibility5)
        #expect(
            abs(largest.size.height - (label.size.height + 4 + word.height)) < 1,
            "\(largest.size) pt with the word, \(label.size) without, and the word \(word)"
        )
        let line = try #require(largest.box(of: look.theme.colors.rule, below: largest.size.height - 17))
        #expect(line.maxX == room, "the rule over the content ends at \(line.maxX)")
    }

    /// Its mutations: the rule at full width → red; the last row's opacity 1 →
    /// red.
    @Test(arguments: Look.allCases)
    fileprivate func aDetailRowsRuleCrossesPartOfTheWidth(look: Look) throws {
        let row = try Drawing(
            DetailRow(label: "Bought from", value: "A camera fair", isLast: false).frame(width: room), look.theme, .large
        )
        // Only the last two points: a text's soft edges pass through the
        // rule's color.
        let rule = try #require(row.box(of: look.theme.colors.rule, below: row.size.height - 2))
        #expect(rule.minX == 0 && abs(rule.maxX - room * 0.62) < 1, "the rule runs from \(rule.minX) to \(rule.maxX)")
        let ink = try #require(row.ink(on: look.theme.colors.page, from: 0, to: room, above: 20))
        #expect(ink.maxX > room - 3, "the value ends at \(ink.maxX) of \(room)")

        let last = try Drawing(
            DetailRow(label: "Bought from", value: "A camera fair", isLast: true).frame(width: room), look.theme, .large
        )
        #expect(last.box(of: look.theme.colors.rule, below: last.size.height - 2) == nil, "the last row drew a rule")
        #expect(last.size == row.size)
    }
}

// MARK: - The instrument

/// A view drawn on `page` at 3×, and where its colors are, in points.
struct Drawing {
    private let bitmap: Bitmap
    private static let scale: CGFloat = 3
    let size: CGSize

    @MainActor
    init(_ view: some View, _ theme: Theme, _ typeSize: DynamicTypeSize) throws {
        let renderer = ImageRenderer(
            content: view
                .background(theme.colors.page)
                .environment(\.theme, theme)
                .environment(\.dynamicTypeSize, typeSize)
        )
        renderer.scale = Self.scale
        try self.init(#require(renderer.cgImage, "ImageRenderer produced nothing to measure."))
    }

    /// A picture taken at 3× somewhere else, as `ScreenHost`'s is.
    init(_ image: CGImage) throws {
        bitmap = try #require(Bitmap(image))
        size = CGSize(width: CGFloat(image.width) / Self.scale, height: CGFloat(image.height) / Self.scale)
    }

    func pixel(atX x: CGFloat, y: CGFloat) -> RGB8 {
        bitmap.pixel(at: CGPoint(x: x * Self.scale, y: y * Self.scale)) ?? RGB8(red: -1, green: -1, blue: -1)
    }

    /// Around every pixel of one color.
    @MainActor
    func box(of color: Color, within tolerance: Double = 0.02, below minY: CGFloat = 0) -> CGRect? {
        box(below: minY) { Perceptual.distance($0, color) < tolerance }
    }

    /// Around every pixel of one color inside a part of the drawing.
    @MainActor
    func box(of color: Color, in part: CGRect) -> CGRect? {
        box(from: part.minX, to: part.maxX, below: part.minY, above: part.maxY) { Perceptual.distance($0, color) < 0.02 }
    }

    /// Around everything between two edges that isn't the ground.
    @MainActor
    func ink(on ground: Color, from minX: CGFloat, to maxX: CGFloat, above maxY: CGFloat = .infinity) -> CGRect? {
        box(from: minX, to: maxX, above: maxY) { Perceptual.distance($0, ground) > 0.1 }
    }

    private func box(
        from minX: CGFloat = 0, to maxX: CGFloat = .infinity,
        below minY: CGFloat = 0, above maxY: CGFloat = .infinity,
        where matches: (RGB8) -> Bool
    ) -> CGRect? {
        var found: CGRect?
        var verdicts: [Int: Bool] = [:]
        for y in Int(minY * Self.scale)..<Int(min(CGFloat(bitmap.height), maxY * Self.scale)) {
            for x in Int(minX * Self.scale)..<Int(min(CGFloat(bitmap.width), maxX * Self.scale)) {
                guard let pixel = bitmap.pixel(at: CGPoint(x: x, y: y)) else { continue }
                let key = pixel.red << 16 | pixel.green << 8 | pixel.blue
                let matched = verdicts[key] ?? matches(pixel)
                verdicts[key] = matched
                guard matched else { continue }
                let here = CGRect(x: x, y: y, width: 1, height: 1)
                found = found?.union(here) ?? here
            }
        }
        return found.map {
            CGRect(
                x: $0.minX / Self.scale, y: $0.minY / Self.scale,
                width: $0.width / Self.scale, height: $0.height / Self.scale
            )
        }
    }
}
