import CoreGraphics
import Foundation
import SwiftUI
import Testing
@testable import Trove

/// The header Plans still draws: a 36 pt title beside its controls, whatever
/// the sort beside it is called. The Items list left it in `025` T013d and the
/// Wishlist in T016; T017 takes the last.
///
/// **The control row is measured on its own and stood in for**, because
/// `ImageRenderer` draws a menu as a placeholder of its size. What the menus
/// look like is `HeaderBarTests`' and the UI suite's to guard.
@Suite("List header layout")
@MainActor
struct ItemListHeaderLayoutTests {
    /// The iPhone 17 Pro's width, less the two gutters.
    private let contentWidth: CGFloat = 402 - 2 * ThemeMetrics.standard.screenGutter

    /// The same on the 375 pt phones, the narrowest the app runs on.
    private let narrowContentWidth: CGFloat = 375 - 2 * ThemeMetrics.standard.screenGutter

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

    // MARK: - The title row (spec Decisions 22 and 23)

    /// The title row is the controls' height, and the title's line box is
    /// centred on them (`018` spec Decision 23, T009f; T009e's Decision 22
    /// had its baseline on their bottom edge): `TitleRowLayout` rendered at
    /// 3× with the title's line box painted behind it. Exact, no tolerance.
    ///
    /// Two stand-ins. Plans' measured control row is the shipped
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
        let row = try #require(plansControlRows().first)
        let image = try #require(
            renderAt3x(
                TitleRowLayout {
                    boxedTitle("Plans")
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
            renderAt3x(ListTitle("Plans").fixedSize()),
            "ImageRenderer produced nothing to measure for the title alone."
        ).height
        let tallerPixels = titlePixels + 24
        let tallerHeight = CGFloat(tallerPixels) / 3
        let taller = try #require(
            renderAt3x(
                TitleRowLayout {
                    boxedTitle("Plans")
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

    /// What follows Plans' title row stays where it was before `018` centred the
    /// title on its controls (spec Decision 22, T009e): under the controls'
    /// height, the list's row gap and half of one more.
    ///
    /// Its mutation (T009e): the layout reporting the title's full line box →
    /// red.
    @Test func whatFollowsPlansTitleRowDoesNotMove() throws {
        let metrics = ThemeMetrics.standard
        let plansRow = try #require(plansControlRows().first)

        // The title row, then the list's row gap under the header block and half
        // a row gap of the first row's inset.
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

    /// "Plans" fits at its full 36 pt beside every control row it can show, on the narrowest phone (`018` spec Decision 23). With the
    /// side toggle gone from the row (`025` T013d) it no longer shrinks;
    /// `theTitleIsNeverCutHoweverWideTheControls` covers the shrinking. Each
    /// title is drawn through a recording `TextRenderer` and compared with the
    /// same title drawn alone at its ideal size.
    ///
    /// Its mutation: `SortMenu` with 90 before its chevron → red.
    @Test func theTitleIsFullSizeBesideItsControls() throws {
        let title = "Plans"
        let alone = try drawnTitle(ListTitle(title).fixedSize())
        for row in try plansControlRows() {
            let inRow = try drawnTitle(
                TitleRowLayout {
                    ListTitle(title)
                    Probe.controls.colour.frame(width: row.width, height: row.height)
                }
                .frame(width: narrowContentWidth)
            )
            #expect(!inRow.line.truncated && inRow.line.glyphs == title.count, "beside \(row.width) pt: \(inRow.line)")
            #expect(inRow.line.height == alone.line.height, "beside \(row.width) pt: \(inRow.line), alone \(alone.line)")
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

    /// A sort beside the "…", as the screen composes them.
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
        case controls, following, titleBox

        var colour: Color {
            switch self {
            case .controls: Color(red: 1, green: 0, blue: 0)
            case .following: Color(red: 1, green: 0, blue: 1)
            case .titleBox: Color(red: 0, green: 0, blue: 1)
            }
        }

        func matches(_ pixel: RGB8) -> Bool {
            switch self {
            case .controls: pixel.red >= 128 && pixel.green < 60 && pixel.blue < 60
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
