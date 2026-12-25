import CoreGraphics
import Foundation
import SwiftUI
import Testing
@testable import Trove

/// A Sell Plan row in pixels (`003` plan §5, `025` T017): its two market lines,
/// and its marks, which stay where they are whether it carries them or not
/// (`003` criterion 11).
@Suite("SellPlanMarketLines render")
@MainActor
struct SellPlanMarketLinesRenderTests {
    private let colors = ThemeColors.dark

    /// Full-strength token ink against 8-bit rounding.
    private let tolerance = 0.02

    /// Fixed so the reason line's date, and so its width, never moves.
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    /// What a row has between the gutters of each iPhone.
    private nonisolated static let rowWidths = [323, 341, 378]

    // MARK: - The market line's ink

    /// The arrow takes room beside the words and no color of its own (`025`
    /// T013c). With no trend there is nothing to tell apart from the words.
    ///
    /// Its mutations: the arrow gone from the line → red; the arrow back in
    /// green → red.
    @Test func aRisingMarketLineDrawsTheArrowInNoColorOfItsOwn() throws {
        let rising = try pixels(of: SellPlanMarketLine(medianCents: 140_000, trend: .up))
        let trendless = try pixels(of: SellPlanMarketLine(medianCents: 140_000, trend: nil))
        #expect(rising.width > trendless.width + 6, "\(rising.width) pt wide with an arrow, \(trendless.width) without")
        #expect(!contains(rising, colors.green) && !contains(rising, colors.red), "the rising arrow has a color")
    }

    // MARK: - The two lines

    /// The reason wraps under the asking price, which takes one line, five
    /// figures or not. `ScreenFitTests` has the same rows at every text size.
    ///
    /// Its mutations: either line gone from the row → red; `lineLimit(1)` on the
    /// reason → red.
    @Test(arguments: rowWidths)
    func theReasonWrapsUnderAnAskingPriceOnOneLine(width: Int) async throws {
        let rise = try rise(), now = now
        let host = try ScreenHost(over: makeInMemoryContainer()) {
            dearRow(rise: rise).frame(width: CGFloat(width))
        }
        defer { host.close() }
        let price = MarketCopy.sellPlanMarketLine(medianCents: 1_298_700)
        let reason = MarketCopy.sellPlanReason(percent: rise.percent, since: rise.since, now: now)
        let texts = try await host.texts(awaiting: [price, reason])
        let priced = try #require(texts.first { $0.string == price }, "no asking price")
        let reasoned = try #require(texts.first { $0.string == reason }, "no reason")
        #expect(priced.lineCount == 1 && !priced.isShortened, "\(priced)")
        #expect(reasoned.lineCount > 1 && !reasoned.isShortened, "\(reasoned)")
    }

    // MARK: - The marks

    /// The margin number, the check and the figure stand level with the tile,
    /// and don't move when the row gains its lines. None leaves the row at any
    /// iPhone's width (`003` sweep S1).
    ///
    /// Its mutations: the row's stack centered → red; the figure without its
    /// height → red; a least width of 200 on the names' column → red; the number
    /// on the row's middle → red.
    @Test(arguments: rowWidths)
    func theMarksStandLevelWithTheTile(width: Int) throws {
        let gutter = ThemeMetrics.standard.gutter, end = gutter + CGFloat(width)
        let middle = ThemeMetrics.standard.rowPadding + ThemeMetrics.standard.thumbnailSize.height / 2
        for hasLines in [false, true] {
            let row = dearRow(number: 23, hasMarket: hasLines, rise: hasLines ? try rise() : nil)
            let picture = try Drawing(row.frame(width: CGFloat(width)).padding(.horizontal, gutter), .dark, .large)

            let check = try #require(picture.box(of: colors.brass, in: CGRect(x: gutter - 2, y: 0, width: 28, height: 200)), "no check")
            #expect(abs(check.midY - middle) < 0.7 && abs(check.minX - gutter) < 0.7, "the check is \(check)")
            #expect(abs(check.width - 24) < 0.7 && abs(check.height - 24) < 0.7, "the check is \(check)")
            let number = try #require(picture.ink(on: colors.page, from: 0, to: gutter - 3), "no number")
            #expect(abs(number.midY - middle) < 2, "the number is \(number)")
            let figure = try #require(picture.box(of: colors.ink, in: CGRect(x: end - 40, y: 0, width: 40 + gutter, height: 200)), "no figure")
            #expect(abs(figure.midY - middle) < 2 && figure.height < 20, "the figure is \(figure)")
            #expect(abs(end - figure.maxX) < 3, "the figure ends at \(figure.maxX), the row at \(end)")
        }
    }

    /// The rule is under Mark as sold and not over it, and the last row has none.
    ///
    /// Its mutations: the row's rule gone → red; `isLast` not handed on → red.
    @Test func theRuleIsUnderBothHalvesOfARow() throws {
        let row = try Drawing(row(isSelected: false).frame(width: 323), .dark, .large)
        let left = CGRect(x: 0, y: 60, width: 20, height: row.size.height - 60)
        let rule = try #require(row.box(of: colors.rule, in: left), "no rule")
        #expect(rule.height <= 1 && abs(rule.maxY - row.size.height) < 0.4, "the rule is \(rule) in \(row.size)")
        let last = try Drawing(self.row(isSelected: false, isLast: true).frame(width: 323), .dark, .large)
        #expect(last.box(of: colors.rule, in: left) == nil && last.size == row.size)
    }

    /// Chosen, a check on brass; not, a ring that shows on the page.
    ///
    /// Its mutations: no check → red; the ring in `rule` → red; the ring kept
    /// under the check → red.
    @Test func theCheckboxSaysWhetherTheItemIsChosen() throws {
        let area = CGRect(x: 0, y: 0, width: 30, height: 66)
        let chosen = try Drawing(row(isSelected: true).frame(width: 323), .dark, .large)
        // Well inside the circle, which the page's color is close to.
        let check = CGRect(x: 7, y: 28, width: 10, height: 10)
        #expect(chosen.box(of: colors.onBrass, in: check) != nil, "no check")
        #expect(chosen.box(of: colors.label, in: area) == nil, "a ring around the check")

        let free = try Drawing(row(isSelected: false).frame(width: 323), .dark, .large)
        let ring = try #require(free.box(of: colors.label, in: area), "no ring")
        #expect(abs(ring.width - 24) < 1 && abs(ring.height - 24) < 1, "the ring is \(ring)")
        #expect(free.box(of: colors.brass, in: area) == nil, "it looks chosen")
        #expect(Perceptual.distance(free.pixel(atX: ring.midX, y: ring.midY), colors.page) < 0.01, "the ring is filled")
    }

    /// "Mark as sold…" starts under the name, at the row's edge where the row is
    /// stacked.
    ///
    /// Its mutations: no leading room → red, the default size; the room kept at
    /// every size → red, the largest.
    @Test(arguments: [DynamicTypeSize.large, .accessibility5])
    func markAsSoldStartsUnderTheName(size: DynamicTypeSize) throws {
        let picture = try Drawing(row(isSelected: false).frame(width: 323), .dark, size)
        let words = try #require(picture.box(of: colors.brass), "no Mark as sold…")
        #expect(abs(words.minX - (size == .large ? 106 : 0)) < 4, "the words are \(words)")
    }

    // MARK: - Fixtures

    /// A five-figure median beside a five-figure value: real for the gear this
    /// app is for, and the widest pair a row has had to hold.
    private func dearRow(number: Int? = nil, hasMarket: Bool = true, rise: MarketRise?) -> SellPlanRow {
        SellPlanRow(
            item: Item(name: "Fender Blues Junior IV", categoryPath: "Music/Amps", currentValueCents: 1_234_500, desireToKeep: 2),
            number: number, isSelected: true, toggle: {}, markAsSold: {},
            summary: hasMarket ? summary(medianCents: 1_298_700) : nil, rise: rise, now: now
        )
    }

    private func row(isSelected: Bool, isLast: Bool = false) -> SellPlanRow {
        SellPlanRow(item: item, isLast: isLast, isSelected: isSelected, toggle: {}, markAsSold: {}, summary: nil, rise: nil, now: now)
    }

    private var item: Item {
        Item(
            name: "Fender Blues Junior IV",
            categoryPath: "Music/Amps",
            currentValueCents: 64_000,
            desireToKeep: 2
        )
    }

    /// `MarketSummary` has one initialiser and `MarketSnapshotValue` one
    /// under it, so the fixture is built the way `MarketIndexTests` builds
    /// one: a record in memory, no context.
    private func summary(medianCents: Int) -> MarketSummary {
        let record = MarketFigureRecord(subjectID: UUID(), subjectKind: .owned, productID: 126_161, fetchedAt: now)
        record.medianCents = medianCents
        record.count = 5
        record.trendRawValue = MarketTrend.up.rawValue
        return MarketSummary(snapshot: MarketSnapshotValue(record: record), now: now)
    }

    /// +12 % against a reading in the previous calendar year, so the sentence
    /// carries its year too — the longest form the line can take.
    private func rise() throws -> MarketRise {
        try #require(MarketRise(comparison: MarketTrend.Comparison(
            latestCents: 140_000,
            previousCents: 125_000,
            previousAt: now.addingTimeInterval(-200 * 24 * 60 * 60),
            trend: .up
        )))
    }

    // MARK: - Instruments

    private func pixels(of view: some View) throws -> Bitmap {
        let image = try #require(renderBitmap(view.background(colors.surface)), "ImageRenderer produced nothing to sample.")
        return try #require(Bitmap(image), "Couldn't read the rendered pixels.")
    }

    private func contains(_ bitmap: Bitmap, _ color: Color) -> Bool {
        for y in 0..<bitmap.height {
            for x in 0..<bitmap.width {
                guard let pixel = bitmap.pixel(at: CGPoint(x: x, y: y)) else { continue }
                if Perceptual.distance(pixel, color) < tolerance { return true }
            }
        }
        return false
    }

}

/// Where the two lines are drawn, and what they are allowed to be — the half
/// the render tests can't see, since a row that composes neither renders
/// perfectly well, and a label moved off the `Text` and onto the `HStack`
/// changes not one pixel.
@Suite("SellPlanMarketLines wiring")
struct SellPlanMarketLinesWiringTests {
    private static let lines = "Trove/Views/Market/SellPlanMarketLines.swift"
    private static let screen = "Trove/Views/Wishlist/SellPlanView.swift"

    /// Inside `SellPlanRow`'s own brace-matched body, so a preview or a
    /// helper nobody calls can't satisfy it.
    @Test func theRowComposesBothLinesAndIsCombined() throws {
        let code = try SourceScan.production(Self.screen)
        let row = try body(of: "struct SellPlanRow: View {", in: code)

        #expect(row.contains("SellPlanMarketLine("), "the row draws no market line")
        #expect(row.contains("SellPlanReasonLine("), "the row draws no reason line")
        #expect(
            row.contains("trend: summary?.currentTrend"),
            "the row builds the market line without the summary's current trend, so every arrow on the plan would be the parameter's nil"
        )
        #expect(
            row.contains(".accessibilityElement(children: .combine)"),
            "the row is no longer combined, so the market line's label reads as a stop of its own rather than part of the row's sentence"
        )
    }

    /// The list hands over all three readers — the row derives nothing.
    @Test(arguments: [
        "summary: viewModel.summary(for:",
        "rise: viewModel.rise(for:",
        "now: viewModel.loadedAt",
    ])
    func theListPassesEveryReaderIntoTheRow(wiring: String) throws {
        let code = try SourceScan.production(Self.screen)
        #expect(code.contains(wiring), "\(Self.screen): the row is built without `\(wiring)`")
    }

    @Test(arguments: [
        "\"sellPlan.market\"",
        "\"sellPlan.reason\"",
        "MarketCopy.sellPlanMarketLine(",
        "MarketCopy.sellPlanReason(",
        "MarketCopy.figureAccessibilityLabel(",
    ])
    func theLinesCarryTheirIdentifiersAndReadEveryStringThroughMarketCopy(token: String) throws {
        let code = try SourceScan.production(Self.lines)
        #expect(code.contains(token), "\(Self.lines): `\(token)` is gone")
    }

    /// The label belongs to the figure, not to the pair. On the `Text` it
    /// joins the arrow's "trending up" under the row's `.combine`; on the
    /// `HStack` it replaces it, and the row stops saying which way the market
    /// went. Both halves are needed: the first finds it before the arrow, the
    /// second finds none after it.
    @Test func theFiguresLabelSitsOnTheTextAndNotOnTheStackAroundTheArrow() throws {
        let code = try SourceScan.production(Self.lines)
        let figure = try #require(code.range(of: "Text(MarketCopy.sellPlanMarketLine("), "the market line's Text is gone")
        let arrows = code.ranges(of: "TrendArrow(")
        let firstArrow = try #require(arrows.first, "the market line draws no arrow")

        #expect(
            code[figure.upperBound..<firstArrow.lowerBound].contains(".accessibilityLabel("),
            "the figure's label isn't in the Text's own modifier chain"
        )
        #expect(
            !code[arrows[arrows.count - 1].upperBound...].contains(".accessibilityLabel("),
            "a label sits after the arrow — on the HStack, which would swallow the arrow's own half of the sentence"
        )
    }

    /// `TrendArrowWiringTests`' helper: a scan over the whole file would be
    /// satisfied by a preview or by a neighbouring declaration.
    private func body(of declaration: String, in code: String) throws -> String {
        let start = try #require(code.range(of: declaration), "\(declaration) is gone")
        var depth = 1
        var index = start.upperBound
        while index < code.endIndex {
            if code[index] == "{" { depth += 1 }
            if code[index] == "}" {
                depth -= 1
                if depth == 0 { return String(code[start.upperBound..<index]) }
            }
            index = code.index(after: index)
        }
        Issue.record("\(declaration) never closes")
        return ""
    }
}
