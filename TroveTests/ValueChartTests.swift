import CoreGraphics
import SwiftUI
import Testing
@testable import Trove

/// Days are counted back from here. Never `.now`.
private let today = Day("2026-12-22")!

/// In whole dollars, by days before today.
private func piece(bought: Int, paid: Int, _ values: [(Int, Int)] = [], sold: (Int, Int)? = nil) -> PieceWorth? {
    func day(_ ago: Int) -> Day { Day(number: today.number - ago) }
    return PieceWorth(ItemFacts(
        boughtOn: day(bought), paidCents: paid * 100,
        valueCents: values.last.map { $0.1 * 100 },
        history: values.map { .init(day: day($0.0), cents: $0.1 * 100) },
        sale: sold.map { .init(day: day($0.0), cents: $0.1 * 100) }
    ), today: today)
}

private func line(_ pieces: [PieceWorth?], period: ChartPeriod = .threeYears) throws -> ValueLine {
    try #require(ValueLine(pieces.compactMap(\.self), period: period, today: today))
}

/// `026` plan §6: the chart as it is drawn, in the prototype's box on a 390 pt
/// phone, and what is said about it.
@Suite("Value chart")
struct ValueChartTests {
    enum Course: CaseIterable {
        case flat, rising, falling, oneDay, nothing

        var pieces: [PieceWorth?] {
            switch self {
            case .flat: [piece(bought: 500, paid: 900, [(500, 900)])]
            case .rising: [piece(bought: 500, paid: 900, [(0, 4_000)])]
            case .falling: [piece(bought: 500, paid: 4_000, [(0, 1)])]
            case .oneDay: [piece(bought: 0, paid: 900, [(0, 900)])]
            // Sold before the period, so it is $0 all along.
            case .nothing: [piece(bought: 5_000, paid: 900, sold: (4_000, 900))]
            }
        }
    }

    /// The line starts 3 in and its end point stands 7 from the right, whatever
    /// it does between, and none of it leaves the box.
    ///
    /// Its mutations: the 3 or the 7 as 0 → red; a flat line without room of its
    /// own → red, flat, one day and $0; one day left as one point → red.
    @Test(arguments: Course.allCases, [ContrastTests.Palette.light, .dark])
    func theLineCrossesItsBox(course: Course, palette: ContrastTests.Palette) throws {
        let theme: Theme = palette == .light ? .light : .dark
        let chart = try Drawing(
            ValueChart(line: line(course.pieces), period: .threeYears).frame(width: 338), theme, .large)
        #expect(chart.size == CGSize(width: 338, height: 124))

        let brass = try #require(chart.box(of: theme.colors.brass), "no line")
        // Half the line's width at the left, and the end point's radius at the
        // right.
        #expect(abs(brass.minX - (3 - 1)) < 0.7, "the line starts at \(brass.minX + 1)")
        #expect(abs(brass.maxX - (331 + 3.5)) < 0.7, "the line ends at \(brass.maxX - 3.5)")
        #expect(brass.minY >= 5 - 0.4 && brass.maxY <= 116 + 3.5 + 0.4, "the line is \(brass)")
    }

    /// 14% of the range over the highest and under the lowest: $900 and $3,900
    /// stand at 104 and 18. The second purchase is a straight step up.
    ///
    /// Its mutations: the 14% as 0 → red; the two points of a day drawn a day
    /// apart → red, the step's width.
    @Test func aPurchaseIsAStraightStep() throws {
        let line = try line([piece(bought: 1_000, paid: 900, [(1_000, 900)]), piece(bought: 500, paid: 3_000, [(500, 3_000)])])
        let brass = ThemeColors.light.brass
        let chart = try Drawing(ValueChart(line: line, period: .threeYears).frame(width: 338), .light, .large)

        let before = try #require(chart.box(of: brass, in: CGRect(x: 60, y: 0, width: 40, height: 124)))
        let after = try #require(chart.box(of: brass, in: CGRect(x: 220, y: 0, width: 40, height: 124)))
        #expect(abs(before.midY - 103.97) < 0.7 && abs(before.height - 2) < 0.7, "before it \(before)")
        #expect(abs(after.midY - 18.03) < 0.7 && abs(after.height - 2) < 0.7, "after it \(after)")

        let step = try #require(chart.box(of: brass, in: CGRect(x: 100, y: 40, width: 120, height: 40)))
        #expect(abs(step.midX - 167) < 0.7 && abs(step.width - 2) < 0.7, "the step is \(step)")
        #expect(step.height > 39.5)
    }

    /// The area under the line ends 1 above the foot, and is fainter than the line.
    @Test func theAreaIsUnderTheLine() throws {
        let line = try line([piece(bought: 500, paid: 900, [(500, 900)])])
        let chart = try Drawing(ValueChart(line: line, period: .threeYears).frame(width: 338), .light, .large)
        let page = chart.pixel(atX: 100, y: 20)
        #expect(chart.pixel(atX: 100, y: 122) != page)
        #expect(chart.pixel(atX: 100, y: 123.5) == page)
        #expect(chart.pixel(atX: 335, y: 122) == page, "the area ends with the line")
    }

    // MARK: - Words

    /// Its mutation: `buys` and `sales` swapped → red.
    @Test func theChartIsSaidInOneSentence() throws {
        let owned = piece(bought: 2_000, paid: 5_000, [(2_000, 5_000)])
        let up = try line([owned, piece(bought: 500, paid: 10_100, [(500, 10_100)], sold: (100, 10_288))])
        #expect(CollectionCopy.spoken(up, over: .threeYears) == (
            "Value over the past 3 years",
            "$5,000 now, from $5,000 in December 2023. Highest $15,100, lowest $5,000. "
                + "Up $188 in value. Includes 1 buy and 1 sale."
        ))

        let down = try line(
            [owned, piece(bought: 40, paid: 300, [(40, 300), (10, 260)]), piece(bought: 20, paid: 100, [(20, 100)])],
            period: .month)
        #expect(CollectionCopy.spoken(down, over: .month) == (
            "Value over the past month",
            "$5,360 now, from $5,287 in November 2026. Highest $5,373, lowest $5,273. "
                + "Down $27 in value. Includes 1 buy."
        ))

        let same = try line([owned], period: .all)
        #expect(CollectionCopy.spoken(same, over: .all) == (
            "Value since you started",
            "$5,000 now, from $5,000 in July 2021. Highest $5,000, lowest $5,000. No change in value. Includes 1 buy."
        ))
    }

    @Test(arguments: [
        (18_800, ChartPeriod.threeYears, "+$188 in value over the past 3 years", GainOrLoss.gain),
        (-4_000, .month, "\u{2212}\u{2060}$40 in value over the past month", .loss),
        (123_456_00, .halfYear, "+$123,456 in value over the past 6 months", .gain),
        (0, .year, "No change in value over the past year", .neither),
        // Under half a dollar either way it would say "+$0".
        (40, .all, "No change in value since you started", .neither),
        (-40, .all, "No change in value since you started", .neither),
    ])
    func theChangeIsSaidWithItsPeriod(cents: Int, period: ChartPeriod, text: String, kind: GainOrLoss) {
        #expect(CollectionCopy.change(cents, over: period) == .init(text: text, kind: kind))
    }

    @Test(arguments: [
        (5, 7, "Includes 5 buys and 7 sales"), (1, 1, "Includes 1 buy and 1 sale"),
        (2, 0, "Includes 2 buys"), (0, 1, "Includes 1 sale"), (0, 0, "No buys or sales in this period"),
    ])
    func theBuysAndSalesAreCounted(buys: Int, sales: Int, text: String) {
        #expect(CollectionCopy.includes(buys: buys, sales: sales) == text)
    }

    @Test func aMonthIsWrittenShort() throws {
        #expect(CollectionCopy.month(of: try #require(Day("2023-12-01"))) == "Dec 2023")
        #expect(CollectionCopy.month(of: try #require(Day("2023-12-31"))) == "Dec 2023")
    }

    // MARK: - The bar

    /// Its brass is the share.
    ///
    /// Its mutation: the whole bar filled → red.
    @Test(arguments: [(0.0, 0.0), (0.25, 50), (1, 200)])
    func aBarIsAsLongAsItsShare(fraction: Double, width: Double) throws {
        let bar = try Drawing(MeterBar(fraction: fraction).frame(width: 200), .light, .large)
        #expect(abs((bar.box(of: ThemeColors.light.brass)?.width ?? 0) - width) < 1)
        #expect((bar.box(of: ThemeColors.light.soft) != nil) == (width < 200))
    }
}
