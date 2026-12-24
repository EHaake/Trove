import CoreGraphics
import Foundation
import SwiftUI
import Testing
@testable import Trove

/// The header the Wishlist and Plans still draw: a 36 pt title beside its
/// controls and, on the Wishlist, one meta line under both, whatever that line
/// says and whatever the sort beside the title is called. The Items list left
/// it in `025` T013d; T016 and T017 take the other two.
///
/// **The control row is measured on its own and stood in for**, because
/// `ImageRenderer` draws a menu as a placeholder of its size. What the menus
/// look like is `HeaderBarTests`' and the UI suite's to guard.
///
/// The control row sets the header's height: the row, the meta line's share of
/// the gap under the header, and one meta line.
@Suite("List header layout")
@MainActor
struct ItemListHeaderLayoutTests {
    /// The iPhone 17 Pro's width, less the two gutters.
    private let contentWidth: CGFloat = 402 - 2 * ThemeMetrics.standard.screenGutter

    /// The same on the 375 pt phones, the narrowest the app runs on.
    private let narrowContentWidth: CGFloat = 375 - 2 * ThemeMetrics.standard.screenGutter

    /// The Wishlist's header under its narrowest and its widest sort, and with
    /// a line at a large collection's figures: one height, which is the control
    /// row, the meta line's share of the gap, and one line. With no controls the
    /// title's own line box stands in the row's place.
    ///
    /// Its mutations: `TitleRowLayout` reporting the controls' height with no
    /// controls → red; a fixed-height frame on `SortMenu`'s label keyed to the
    /// label → red.
    @Test func theHeaderIsOneMetaLineTallForEverySummaryAndEverySortLabel() throws {
        let rows = try wishlistRows()
        let narrowest = try #require(rows.min { $0.width < $1.width }), widest = try #require(rows.max { $0.width < $1.width })
        try #require(narrowest.width < widest.width, "every sort label renders the control row at one width: \(rows)")
        let gap = Int(MetaLineSpacing.split(before: ThemeMetrics.standard.sectionGap))
        let line = try metaLineHeight("4 wanted · $4,740")

        for (row, meta) in [
            (narrowest, "4 wanted · $4,740"), (widest, "4 wanted · $4,740"), (widest, "1,284 wanted · $1,248,200"),
        ] {
            let height = try headerHeight(meta: meta, trailingSize: row)
            #expect(height == Int(row.height) + gap + line, "\"\(meta)\" beside \(row): \(height) pt")
        }

        let withoutControls = try #require(
            renderBitmap(
                ItemsListHeader(title: "Wishlist", gapBelow: ThemeMetrics.standard.sectionGap) {
                    Text("4 wanted · $4,740").monoLabel()
                } trailing: {
                    EmptyView()
                }
                .frame(width: contentWidth)
            ),
            "ImageRenderer produced nothing to measure."
        ).height
        let titleLineBox = try #require(renderBitmap(ListTitle("Wishlist").fixedSize())).height
        #expect(withoutControls == titleLineBox + gap + line, "\(withoutControls) pt with no controls")
    }

    /// Sort By and the "…" are one height, 44 pt, whatever the sort is called
    /// (`018` G1, `025` plan §14 D4).
    ///
    /// Its mutation: either one's 44 pt frame removed → red.
    @Test func sortAndTheOverflowMenuAreOneHeight() throws {
        let menus = [
            ("\"…\"", renderAt3x(OverflowMenu { Button("Settings") {} })),
            ("Wishlist sort", renderAt3x(SortMenu(options: WishlistViewModel.SortOrder.allCases, selection: .custom, label: \.label) { _ in })),
            ("Plans sort", renderAt3x(SortMenu(options: PlansViewModel.ActiveSortOrder.allCases, selection: .newest, label: \.label) { _ in })),
        ]
        for (name, image) in menus {
            let height = try #require(image, "ImageRenderer produced nothing to measure for the \(name).").height
            #expect(height == 44 * 3, "the \(name) is \(height) px tall at 3×")
        }
    }

    /// At the largest text size the longest sort label fits a 375 pt phone, and
    /// has grown (`025` T008a).
    ///
    /// Its mutations: the word at a fixed size → red, the growth; a gap of 60
    /// before the chevron → red, the fit.
    @Test func theSortFitsAPhoneAtTheLargestTextSize() throws {
        let options = WishlistViewModel.SortOrder.allCases
        let longest = try #require(options.max { $0.label.count < $1.label.count })
        let sort = try #require(
            renderAt3x(SortMenu(options: options, selection: longest, label: \.label) { _ in }, size: .accessibility5)
        )

        #expect(sort.height > 44 * 3, "Sort By is \(sort.height) px tall, no taller than at the default size")
        #expect(sort.width <= Int(narrowContentWidth * 3), "\"\(longest.label)\" is \(sort.width / 3) pt wide on a phone with \(narrowContentWidth)")
    }

    /// A view rendered at 3×, the device's scale, so a fraction of a point
    /// shows as whole pixels rather than rounding away.
    private func renderAt3x(_ view: some View, size: DynamicTypeSize = .large) -> CGImage? {
        let renderer = ImageRenderer(content: view.environment(\.theme, .dark).environment(\.dynamicTypeSize, size))
        renderer.scale = 3
        return renderer.cgImage
    }

    /// The composition half, which the renders above cannot see: a screen that
    /// stopped composing `ItemsListHeader`, or that passed the meta line into
    /// the controls' slot, would keep every height in this suite green while the
    /// line wrapped on the device.
    @Test func theWishlistPutsTheMetaLineUnderTheControlsRatherThanBesideThem() throws {
        let code = try SourceScan.production("Trove/Views/Wishlist/WishlistView.swift")
        let headers = SourceScan.closureBodies(after: "private var header: some View", in: code)
        try #require(headers.count == 1, "WishlistView declares \(headers.count) headers, expected exactly 1")
        let header = headers[0]

        let metaSlots = SourceScan.closureBodies(after: "ItemsListHeader(title: \"Wishlist\", gapBelow: headerGapBelow)", in: header)
        try #require(metaSlots.count == 1, "the header opens \(metaSlots.count) meta slots, expected exactly 1: \(header)")
        #expect(metaSlots[0].contains("summaryLine"), "the header's meta slot doesn't carry the summary: \(metaSlots[0])")

        let trailingSlots = SourceScan.closureBodies(after: "} trailing:", in: header)
        try #require(trailingSlots.count == 1, "the header opens \(trailingSlots.count) trailing slots, expected exactly 1")
        let trailing = trailingSlots[0]
        #expect(trailing.contains("sortControl") && trailing.contains("overflowControl"), "the controls left the trailing slot: \(trailing)")
        #expect(!trailing.contains("summaryLine"), "the meta line is back inside the controls' slot: \(trailing)")
    }

    /// `theMetaLineSitsMidwayAndWhatFollowsDoesNotMove` renders its own copy of
    /// the screen's stacking, so a screen that changed its padding would move
    /// its search field while that test stayed green. The Wishlist pads its
    /// header, exactly once, by the split of the same `headerGapBelow` it hands
    /// the header (`018` spec Decision 22).
    ///
    /// Its mutation (T011): the padding at `split(before:) + 1` → red.
    @Test func theWishlistPadsItsHeaderWithTheMetaLinesLowerHalf() throws {
        let code = try SourceScan.production("Trove/Views/Wishlist/WishlistView.swift")
        let paddings = SourceScan.argumentLists(of: ".padding", in: code).filter { $0.contains("MetaLineSpacing") }
        #expect(paddings == [".bottom, MetaLineSpacing.split(before: headerGapBelow)"], "it pads its header by \(paddings)")
    }

    // MARK: - The title row and the meta line (spec Decisions 22 and 23)

    /// The title row is the controls' height, and the title's line box is
    /// centred on them (`018` spec Decision 23, T009f; T009e's Decision 22
    /// had its baseline on their bottom edge): `TitleRowLayout` rendered at
    /// 3× with the title's line box painted behind it. Exact, no tolerance.
    ///
    /// Two stand-ins. The Wishlist's measured control row is the shipped
    /// case, and the row must be its height. But the title's line box is 50 pt, so it covers that row
    /// wherever it is placed and top, centre and bottom draw the same pixels.
    /// A stand-in 8 pt taller than the title's own line box separates them.
    ///
    /// Before `018` T009f the title's baseline ended on the controls' last row
    /// (111 px), its 30 pt line box hanging 7 pt below the row.
    ///
    /// Its mutations (T009f): the title placed with its line box on the
    /// row's bottom edge → red (24 px above, 0 below); at the row's top → red
    /// (0 above, 24 below); the row reporting the title's height rather than
    /// the controls' → red. The second was run again at `025` T004b.
    @Test func theTitleRowIsTheControlsHeightWithTheTitleCentredOnThem() throws {
        let row = try #require(wishlistRows().first)
        let image = try #require(
            renderAt3x(
                TitleRowLayout {
                    boxedTitle("Wishlist")
                    Probe.controls.colour.frame(width: row.width, height: row.height)
                }
                .frame(width: contentWidth)
            ),
            "ImageRenderer produced nothing to measure for the title row."
        )
        let controls = try pixelRows(.controls, in: image)
        let box = try pixelRows(.titleBox, in: image)
        print("Title row at 3× — \(image.width) × \(image.height) px, controls rows \(controls), title line box rows \(box)")
        #expect(
            image.height == Int(row.height) * 3 && controls == 0...(image.height - 1),
            "the title row renders \(image.height) px tall at 3× with the controls on rows \(controls), against the controls' \(Int(row.height) * 3) px — the row is no longer the controls' height, so every first row under it moves (spec Decision 22)"
        )

        let titlePixels = try #require(
            renderAt3x(ListTitle("Wishlist").fixedSize()),
            "ImageRenderer produced nothing to measure for the title alone."
        ).height
        let tallerPixels = titlePixels + 24
        let tallerHeight = CGFloat(tallerPixels) / 3
        let taller = try #require(
            renderAt3x(
                TitleRowLayout {
                    boxedTitle("Wishlist")
                    Probe.controls.colour.frame(width: row.width, height: tallerHeight)
                }
                .frame(width: contentWidth)
            ),
            "ImageRenderer produced nothing to measure for the title row over the taller stand-in."
        )
        let tallerControls = try pixelRows(.controls, in: taller)
        let tallerBox = try pixelRows(.titleBox, in: taller)
        let above = tallerBox.lowerBound - tallerControls.lowerBound
        let below = tallerControls.upperBound - tallerBox.upperBound
        print("Title row over a \(tallerHeight) pt stand-in at 3× — \(taller.width) × \(taller.height) px, controls rows \(tallerControls), title line box rows \(tallerBox), \(above) px above and \(below) px below")
        #expect(
            taller.height == tallerPixels && tallerControls == 0...(taller.height - 1),
            "over a \(tallerHeight) pt stand-in the title row renders \(taller.height) px tall at 3× with the controls on rows \(tallerControls), against \(tallerPixels) px — the row is no longer the controls' height (spec Decision 23)"
        )
        #expect(
            above == below && above > 0,
            "the title's line box sits \(above) px under the controls' top and \(below) px over their bottom at 3× — it is no longer centred on them (spec Decision 23)"
        )
    }

    /// The meta line sits midway between the title row and what follows, and
    /// what follows stays where it was (`018` spec Decision 22, T009e). Each
    /// screen's header block is rendered at 3× as the screen stacks it — the
    /// header, the screen's padding of `MetaLineSpacing.split(before:)`
    /// under it, and a stand-in for the search field or the first row — over
    /// the side's measured badge row; the stacking is this suite's copy of
    /// the screens', since the screens themselves can't be rendered here.
    /// "Where it was" is the old stack written out: the row, 6 pt, the meta
    /// line, then the gap that follows.
    ///
    /// Its mutations (T009e): the layout reporting the title's full line box
    /// → red (every position); `split(before:)` + 1 → red (the search field
    /// and the empty state move); the header's meta spacing at split − 1 and
    /// the stacks' padding at split + 1 (14/16 over a search field) → red on
    /// the equal gaps alone, every position green.
    ///
    /// An empty wishlist hides Sort By, so its row is the "…" alone, over the
    /// row gap. The screen's own padding is
    /// `theWishlistPadsItsHeaderWithTheMetaLinesLowerHalf`'s.
    @Test func theMetaLineSitsMidwayAndWhatFollowsDoesNotMove() throws {
        let metrics = ThemeMetrics.standard
        let wishlistRow = try #require(wishlistRows().first)
        // An empty wishlist hides Sort By: the "…" alone (`WishlistView`).
        let overflowAlone = try #require(
            renderBitmap(OverflowMenu { Button("Settings") {} }),
            "ImageRenderer produced nothing to measure for the \"…\" alone."
        )
        let wishlistEmptyRow = CGSize(width: overflowAlone.width, height: overflowAlone.height)
        let plansRow = try #require(plansControlRows().first)
        let metaPixels = try #require(renderAt3x(Text("4 wanted · $4,740").monoLabel()), "ImageRenderer produced nothing to measure for the meta line.").height

        let cases: [(String, String, String, CGSize, CGFloat)] = [
            ("the Wishlist over a search field", "Wishlist", "4 wanted · $4,740", wishlistRow, metrics.sectionGap),
            ("the Wishlist with nothing to narrow", "Wishlist", "0 wanted · $0", wishlistEmptyRow, metrics.listRowGap),
        ]
        for (name, title, meta, row, gap) in cases {
            let block = VStack(alignment: .leading, spacing: 0) {
                ItemsListHeader(title: title, gapBelow: gap) {
                    Text(meta).monoLabel().background(Probe.meta.colour)
                } trailing: {
                    Probe.controls.colour.frame(width: row.width, height: row.height)
                }
                .padding(.bottom, MetaLineSpacing.split(before: gap))

                Probe.following.colour.frame(height: metrics.searchFieldHeight)
            }
            .frame(width: contentWidth)
            let image = try #require(renderAt3x(block), "ImageRenderer produced nothing to measure for \(name).")
            let controls = try pixelRows(.controls, in: image)
            let metaRows = try pixelRows(.meta, in: image)
            let following = try pixelRows(.following, in: image)
            let above = metaRows.lowerBound - (controls.upperBound + 1)
            let below = following.lowerBound - (metaRows.upperBound + 1)
            let unmoved = Int((row.height + MetaLineSpacing.titleRowToMeta + gap) * 3) + metaPixels
            print("\(name) at 3× — controls \(controls), meta \(metaRows), what follows from \(following.lowerBound) px; gaps \(above)/\(below) px, before T009e \(unmoved) px")
            #expect(
                above == below,
                "\(name): the meta line sits \(above) px under the title row and \(below) px over what follows at 3× — it is no longer midway (spec Decision 22)"
            )
            #expect(
                following.lowerBound == unmoved,
                "\(name): what follows the header starts at \(following.lowerBound) px at 3× against \(unmoved) px before — it moved (spec Decision 22)"
            )
        }

        // Plans has no meta line: its title row, then the list's row gap under
        // the header block and half a row gap of the first row's inset.
        let plans = VStack(alignment: .leading, spacing: 0) {
            TitleRowLayout {
                ListTitle(SellPlanCopy.tab)
                Probe.controls.colour.frame(width: plansRow.width, height: plansRow.height)
            }
            .padding(.bottom, metrics.listRowGap + metrics.listRowGap / 2)

            Probe.following.colour.frame(height: metrics.rowMinHeight)
        }
        .frame(width: contentWidth)
        let plansImage = try #require(renderAt3x(plans), "ImageRenderer produced nothing to measure for Plans.")
        let firstCard = try pixelRows(.following, in: plansImage).lowerBound
        let unmoved = Int((plansRow.height + metrics.listRowGap + metrics.listRowGap / 2) * 3)
        print("Plans at 3× — first card from \(firstCard) px, before T009e \(unmoved) px")
        #expect(
            firstCard == unmoved,
            "Plans' first card starts at \(firstCard) px at 3× against \(unmoved) px before — it moved (spec Decision 22)"
        )
    }

    // MARK: - The title's size and fit (spec Decision 23)

    /// "Plans" and "Wishlist" fit at their full 36 pt beside every control row
    /// they can show, on the narrowest phone (`018` spec Decision 23). With the
    /// side toggle gone from the row (`025` T013d) neither shrinks any more;
    /// `theTitleIsNeverCutHoweverWideTheControls` covers the shrinking. Each
    /// title is drawn through a recording `TextRenderer` and compared with the
    /// same title drawn alone at its ideal size.
    ///
    /// Its mutation: `SortMenu` with 90 before its chevron → red.
    @Test func everyListTitleIsFullSizeBesideItsControls() throws {
        for (title, rows) in [("Plans", try plansControlRows()), ("Wishlist", try wishlistRows())] {
            let alone = try drawnTitle(ListTitle(title).fixedSize())
            for row in rows {
                let inRow = try drawnTitle(
                    TitleRowLayout {
                        ListTitle(title)
                        Probe.controls.colour.frame(width: row.width, height: row.height)
                    }
                    .frame(width: narrowContentWidth)
                )
                #expect(!inRow.line.truncated && inRow.line.glyphs == title.count, "\(title) beside \(row.width) pt: \(inRow.line)")
                #expect(inRow.line.height == alone.line.height, "\(title) beside \(row.width) pt: \(inRow.line), alone \(alone.line)")
            }
        }
    }

    // MARK: - Controls that don't fit beside the title (`025` plan §3)

    /// Three controls that leave the title less than its smallest scale go under
    /// it, from the leading edge, and wrap there. Down to that point the title
    /// keeps the row and isn't cut.
    ///
    /// Its mutations: never stacked → red; stacked at the title's full width
    /// instead of its smallest → red, "beside"; the controls placed away from
    /// the leading edge → red.
    @Test func controlsThatDontFitGoUnderTheTitleAndWrap() throws {
        let title = Probe.titleBox.colour.frame(width: 100, height: 50)
        func row(controls width: CGFloat) throws -> (title: CGRect, controls: CGRect, size: CGSize) {
            let drawing = try Drawing(
                TitleRowLayout {
                    title
                    WrapLayout(spacing: 8) {
                        ForEach(0..<3, id: \.self) { _ in Probe.controls.colour.frame(width: width, height: 36) }
                    }
                }
                .frame(width: narrowContentWidth),
                .light, .large
            )
            return (
                try #require(drawing.box(of: Probe.titleBox.colour)), try #require(drawing.box(of: Probe.controls.colour)),
                drawing.size
            )
        }
        // 323 less the 8 pt gap leaves a 100 pt title its smallest 70 beside
        // 245 pt of controls: three of 76 and two gaps are 244.
        let beside = try row(controls: 76)
        #expect(beside.size.height == 36 && beside.controls.maxX == narrowContentWidth, "beside: \(beside)")

        let under = try row(controls: 78)
        #expect(under.title.minY == 0 && under.controls.minX == 0, "under: \(under)")
        #expect(under.controls.minY == under.title.maxY + 8 && under.controls.height == 36, "under: \(under)")

        let wrapped = try row(controls: 150)
        #expect(wrapped.controls.minX == 0 && wrapped.controls.maxX == 308, "wrapped: \(wrapped)")
        #expect(wrapped.controls.height == 36 * 2 + 8 && wrapped.size.height == wrapped.controls.maxY, "wrapped: \(wrapped)")
    }

    /// The title's own words at every width of controls, on both sides of the
    /// point where they go under it. Its mutation: `TitleRowLayout` stacking at
    /// 0.6 of the title's width → red.
    @Test(arguments: ["Wishlist", "Plans"])
    func theTitleIsNeverCutHoweverWideTheControls(title: String) throws {
        for width in stride(from: CGFloat(150), through: 315, by: 1) {
            let drawn = try drawnTitle(
                TitleRowLayout {
                    ListTitle(title)
                    Probe.controls.colour.frame(width: width, height: 37)
                }
                .frame(width: narrowContentWidth)
            )
            #expect(!drawn.line.truncated && drawn.line.glyphs == title.count, "\(title) beside \(width) pt: \(drawn.line)")
        }
    }

    // MARK: - The instrument

    /// The Wishlist's header with a stand-in for its control row, at the
    /// device's content width, which is the only width at which "does this wrap"
    /// has an answer.
    private func headerHeight(meta: String, trailingSize: CGSize) throws -> Int {
        let header = ItemsListHeader(title: "Wishlist", gapBelow: ThemeMetrics.standard.sectionGap) {
            Text(meta).monoLabel()
        } trailing: {
            Color.clear.frame(width: trailingSize.width, height: trailingSize.height)
        }
        return try #require(renderBitmap(header.frame(width: contentWidth)), "ImageRenderer produced nothing to measure.").height
    }

    /// One meta line's height: the line rendered alone, at its own width, where
    /// it cannot wrap.
    private func metaLineHeight(_ meta: String) throws -> Int {
        try #require(
            renderBitmap(Text(meta).monoLabel()),
            "ImageRenderer produced nothing to measure for the meta line \"\(meta)\"."
        ).height
    }

    /// The list title with its line box painted behind it, so the box's
    /// first and last pixel rows are the line box's top and bottom.
    private func boxedTitle(_ title: String) -> some View {
        ListTitle(title)
            .background(Probe.titleBox.colour)
    }

    /// Every control row Plans can show, over each order of each side, the
    /// Active side's under its short label.
    private func plansControlRows() throws -> [CGSize] {
        try PlansViewModel.ActiveSortOrder.allCases.map { order in
            try size(SortMenu(options: PlansViewModel.ActiveSortOrder.allCases, selection: order, label: \.label, badgeLabel: \.badgeLabel) { _ in })
        } + PlansViewModel.CompletedSortOrder.allCases.map { order in
            try size(SortMenu(options: PlansViewModel.CompletedSortOrder.allCases, selection: order, label: \.label) { _ in })
        }
    }

    /// The Wishlist's control row under its every selection.
    private func wishlistRows() throws -> [CGSize] {
        let options = WishlistViewModel.SortOrder.allCases
        return try options.map { order in
            try size(SortMenu(options: options, selection: order, label: \.label, manualOrder: .custom) { _ in })
        }
    }

    /// A sort beside the "…", as both screens compose them.
    private func size(_ sort: some View) throws -> CGSize {
        let row = HStack(spacing: 8) {
            sort
            OverflowMenu { Button("Settings") {} }
        }
        let image = try #require(renderBitmap(row), "ImageRenderer produced nothing to measure for a control row.")
        return CGSize(width: image.width, height: image.height)
    }

    /// A view rendered at 3× through `TitleLineRecorder`, with the one text
    /// line it drew — the title, in every case that calls this, since each
    /// renders no other text.
    private func drawnTitle(_ view: some View) throws -> (line: TitleLine, image: CGImage) {
        let recorder = TitleLineRecorder()
        let image = try #require(renderAt3x(view.textRenderer(recorder)), "ImageRenderer produced nothing to measure for the title.")
        let line = try #require(recorder.lines.last, "the title drew no text line")
        return (line, image)
    }

    /// The pure colours the geometry cases paint their stand-ins in, none of
    /// which the theme's text or background comes near.
    private enum Probe {
        case controls, meta, following, titleBox

        var colour: Color {
            switch self {
            case .controls: Color(red: 1, green: 0, blue: 0)
            case .meta: Color(red: 0, green: 1, blue: 0)
            case .following: Color(red: 1, green: 0, blue: 1)
            case .titleBox: Color(red: 0, green: 0, blue: 1)
            }
        }

        func matches(_ pixel: RGB8) -> Bool {
            switch self {
            case .controls: pixel.red >= 128 && pixel.green < 60 && pixel.blue < 60
            case .meta: pixel.green >= 128 && pixel.red < 60 && pixel.blue < 60
            case .following: pixel.red >= 128 && pixel.blue >= 128 && pixel.green < 60
            case .titleBox: pixel.blue >= 128 && pixel.red < 60 && pixel.green < 60
            }
        }
    }

    /// The first and last pixel rows holding any pixel of `probe`'s colour.
    private func pixelRows(_ probe: Probe, in image: CGImage) throws -> ClosedRange<Int> {
        let bitmap = try #require(Bitmap(image), "couldn't read the rendered image's pixels")
        var first: Int?
        var last: Int?
        for y in 0..<bitmap.height {
            for x in 0..<bitmap.width {
                if let pixel = bitmap.pixel(at: CGPoint(x: x, y: y)), probe.matches(pixel) {
                    if first == nil { first = y }
                    last = y
                    break
                }
            }
        }
        let top = try #require(first, "no \(probe) pixels in the render")
        return top...(try #require(last))
    }
}

/// One laid-out text line as `TitleLineRecorder` saw it drawn: whether the
/// system truncated it, how many glyphs it drew (an ellipsis is one), and its
/// typographic height (ascent + descent) and width, in points.
private nonisolated struct TitleLine: CustomStringConvertible {
    let truncated: Bool
    let glyphs: Int
    let height: CGFloat
    let width: CGFloat

    var description: String {
        "\(truncated ? "truncated" : "untruncated"), \(glyphs) glyphs, \(height) × \(width) pt"
    }
}

/// A `TextRenderer` that draws its text unchanged and records each line it
/// is handed (`018` T009f). `Text.Layout` is the one place the system says
/// whether it truncated a line and which glyphs it laid out — a bitmap alone
/// can't tell "Plans" shrunk from "Pl…" at the same width. A class, so the
/// test can read what a renderer value recorded while drawing.
private nonisolated final class TitleLineRecorder: TextRenderer, @unchecked Sendable {
    private(set) var lines: [TitleLine] = []

    func draw(layout: Text.Layout, in ctx: inout GraphicsContext) {
        for line in layout {
            let bounds = line.typographicBounds
            lines.append(TitleLine(
                truncated: layout.isTruncated,
                glyphs: line.reduce(0) { $0 + $1.count },
                height: bounds.ascent + bounds.descent,
                width: bounds.width
            ))
            ctx.draw(line)
        }
    }
}
