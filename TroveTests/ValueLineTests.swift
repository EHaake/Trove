import Foundation
import SwiftData
import Testing
@testable import Trove

/// Offsets from the start of a real 100-day span, so day 100 is 2026-12-22.
/// Never `.now`.
private let start = Day("2026-09-13")!
private let today = Day("2026-12-22")!

private func day(_ offset: Int) -> Day { Day(number: start.number + offset) }

/// In whole dollars. The value now is the last one set, unless `now` says other.
private func facts(
    bought: Int, paid: Int, _ values: [(Int, Int?)] = [], now: Int?? = nil, sold: (Int, Int)? = nil
) -> ItemFacts {
    ItemFacts(
        boughtOn: day(bought),
        paidCents: paid * 100,
        valueCents: (now ?? values.last?.1).map { $0 * 100 },
        history: values.map { .init(day: day($0.0), cents: $0.1.map { $0 * 100 }) },
        sale: sold.map { .init(day: day($0.0), cents: $0.1 * 100) }
    )
}

private func worth(
    bought: Int, paid: Int, _ values: [(Int, Int?)] = [], now: Int?? = nil, sold: (Int, Int)? = nil
) -> PieceWorth? {
    PieceWorth(facts(bought: bought, paid: paid, values, now: now, sold: sold), today: today)
}

/// Over the 100 days, or from another day, or from the first purchase for nil.
private func line(_ pieces: [PieceWorth?], from: Int? = 0) -> ValueLine? {
    ValueLine(pieces.compactMap(\.self), from: from.map(day), today: today)
}

private func points(_ dollars: [(Int, Int)]) -> [ValueLine.Point] {
    dollars.map { .init(day: day($0.0), cents: $0.1 * 100) }
}

/// `026` plan §3 (G4): the example worked out by hand.
@Suite("Value line, the worked example")
struct ValueLineExampleTests {
    private let a = worth(bought: -100, paid: 1_000, [(-50, 1_100), (50, 1_300)])
    private let b = worth(bought: 20, paid: 500, [(20, 500)])
    private let c = worth(bought: -40, paid: 300, [(-10, 400)], sold: (60, 350))
    private let d = worth(bought: 10, paid: 200, sold: (80, 260))
    private let e = worth(bought: -20, paid: 600, [(-5, 700), (30, nil)])
    private let f = worth(bought: 40, paid: 900)

    private let expected = points([
        (0, 2_300),
        (10, 2_320), (10, 2_520),
        (20, 2_540), (20, 3_040),
        (30, 3_060), (30, 2_360),
        (50, 2_400),
        (60, 2_400), (60, 2_000),
        (80, 2_000), (80, 1_800),
        (100, 1_800),
    ])

    @Test func everyDayAndFigure() throws {
        #expect(today.number - start.number == 100)
        let line = try #require(line([a, b, c, d, e, f]))
        #expect(line.start == start)
        #expect(line.end == today)
        #expect(line.points == expected)
        #expect(line.endCents == 180_000)
        #expect(line.changeCents == 11_000)
        #expect(line.buys == 2)
        #expect(line.sales == 2)
    }

    @Test func eachPieceAddsItsOwnChange() {
        #expect(line([a])?.changeCents == 10_000)
        #expect(line([b])?.changeCents == 0)
        #expect(line([c])?.changeCents == -5_000)
        #expect(line([d])?.changeCents == 6_000)
        #expect(line([e])?.changeCents == 0)
        #expect(f == nil)
    }

    @Test func sellingAtTheValueMovesNothingBeforeTheSale() throws {
        let sold = worth(bought: 20, paid: 500, [(20, 500)], sold: (90, 500))
        let line = try #require(line([a, sold, c, d, e, f]))
        #expect(line.points == expected.dropLast() + points([(90, 1_800), (90, 1_300), (100, 1_300)]))
        #expect(line.changeCents == 11_000)
        #expect(line.buys == 2)
        #expect(line.sales == 3)
    }

    @Test func buyingAnotherLeavesTheChangeAlone() throws {
        let another = worth(bought: 70, paid: 800, [(70, 800)])
        let line = try #require(line([a, b, c, d, e, f, another]))
        #expect(line.changeCents == 11_000)
        #expect(line.buys == 3)
        #expect(line.endCents == 260_000)
    }

    /// Gain 300 plus From sales 110, without the piece whose value was cleared.
    @Test func allIsGainPlusFromSales() throws {
        let line = try #require(line([a, b, c, d, f], from: nil))
        #expect(line.changeCents == 41_000)
        #expect(line.buys == 4)
        #expect(line.sales == 2)
        #expect(line.start == day(-100))
        #expect(line.points.first == points([(-100, 1_000)]).first)
    }

    @Test func aPieceBoughtInThePeriodAndSinceCleared() throws {
        let cleared = worth(bought: 15, paid: 400, [(25, 450), (70, nil)])
        let alone = try #require(line([cleared]))
        #expect(alone.points == points([(15, 400), (25, 450), (70, 450), (70, 0), (100, 0)]))
        #expect(alone.changeCents == 5_000)
        #expect(alone.buys == 1)
        #expect(alone.sales == 0)
        #expect(alone.endCents == 0)

        // Beside a piece worth 100 throughout, its purchase is a jump of 400.
        let beside = try #require(line([cleared, worth(bought: -30, paid: 100, [(-30, 100)])]))
        #expect(
            beside.points == points([
                (0, 100), (15, 100), (15, 500), (25, 550), (70, 550), (70, 100), (100, 100),
            ]))
        #expect(beside.changeCents == 5_000)
    }
}

/// One piece at a time: what its stored dates and values become.
@Suite("Value line, one piece")
struct PieceWorthTests {
    private func marks(_ dollars: [(Int, Int?)]) -> [PieceWorth.Mark] {
        dollars.map { .init(day: day($0.0), cents: $0.1.map { $0 * 100 }) }
    }

    @Test func valuesBeforeThePurchaseCountAsSetOnIt() throws {
        let piece = try #require(worth(bought: 10, paid: 200, [(-20, 250), (5, 300), (40, 400)]))
        #expect(piece.marks == marks([(10, 300), (40, 400)]))
        let line = try #require(line([piece]))
        #expect(line.points == points([(10, 300), (40, 400), (100, 400)]))
        #expect(line.changeCents == 20_000)
    }

    @Test func aValueSetOnThePurchaseDayReplacesThePaidPrice() throws {
        let line = try #require(line([worth(bought: 10, paid: 200, [(10, 260)])]))
        #expect(line.points == points([(10, 260), (100, 260)]))
        #expect(line.changeCents == 6_000)
        #expect(line.buys == 1)
    }

    @Test func daysAfterTodayCountAsToday() throws {
        let valued = try #require(worth(bought: 0, paid: 100, [(50, 200), (110, 300), (120, 400)]))
        #expect(valued.marks == marks([(50, 200), (100, 400)]))

        let bought = try #require(worth(bought: 130, paid: 100, [(130, 150)]))
        #expect(bought.boughtOn == today)
        #expect(bought.marks == marks([(100, 150)]))

        let sold = try #require(worth(bought: 0, paid: 100, [(0, 100)], sold: (140, 90)))
        #expect(sold.sale == .init(day: today, cents: 9_000))
        #expect(line([sold])?.points == points([(0, 100), (100, 100), (100, 0)]))
    }

    @Test func aPurchaseAfterItsSaleCountsAsTheSaleDay() throws {
        let piece = try #require(worth(bought: 60, paid: 100, [(60, 120)], sold: (40, 150)))
        #expect(piece.boughtOn == day(40))
        let line = try #require(line([piece, worth(bought: -30, paid: 70, [(-30, 70)])]))
        #expect(line.points.allSatisfy { $0.cents == 7_000 })
        #expect(line.changeCents == 5_000)
        #expect(line.buys == 1)
        #expect(line.sales == 1)
    }

    /// An edit can arrive from another device before its history entry.
    @Test func aValueTheHistoryDoesNotEndWithCountsFromToday() throws {
        let changed = try #require(worth(bought: 0, paid: 100, [(50, 200)], now: 300))
        #expect(changed.marks == marks([(50, 200), (100, 300)]))
        #expect(line([changed])?.points == points([(0, 100), (50, 200), (100, 300)]))

        let none = try #require(worth(bought: 0, paid: 100, now: 300))
        #expect(none.marks == marks([(100, 300)]))

        let cleared = try #require(worth(bought: 0, paid: 100, [(50, 200)], now: .some(nil)))
        #expect(cleared.marks == marks([(50, 200), (100, nil)]))
        #expect(line([cleared])?.points == points([(0, 100), (50, 200), (100, 200), (100, 0)]))
        #expect(line([cleared])?.endCents == 0)
    }

    @Test func aPieceNeverValuedIsOnTheLineOnlyOnceSold() throws {
        #expect(worth(bought: 20, paid: 500) == nil)
        let line = try #require(line([worth(bought: -20, paid: 500, sold: (30, 450))]))
        #expect(line.points == points([(0, 500), (30, 500), (30, 0), (100, 0)]))
        #expect(line.changeCents == -5_000)
        #expect(line.buys == 0)
        #expect(line.sales == 1)
    }

    /// As an import leaves it: its value dated the day of the import.
    @Test func aValueSetAfterTheSaleIsNotOnTheLine() throws {
        let sold = try #require(worth(bought: -20, paid: 500, [(60, 900)], sold: (30, 450)))
        #expect(sold.marks.isEmpty)
        let line = try #require(line([sold]))
        #expect(line.points == points([(0, 500), (30, 500), (30, 0), (100, 0)]))
        #expect(line.changeCents == -5_000)
        #expect(line.buys == 0)
        #expect(line.sales == 1)

        // Set on the day it sold, it was valued while owned.
        #expect(worth(bought: -20, paid: 500, [(30, 900)], sold: (30, 450))?.marks == marks([(30, 900)]))
    }

    @Test(arguments: [(100, 0), (130, 3_000), (80, -2_000)])
    func aPieceSoldTheDayItWasBought(price: Int, change: Int) throws {
        for values in [[], [(40, 100)]] as [[(Int, Int?)]] {
            let piece = worth(bought: 40, paid: 100, values, sold: (40, price))
            let line = try #require(line([piece, worth(bought: -30, paid: 70, [(-30, 70)])]))
            // Owned at the end of no day, so it is no point on the line.
            #expect(line.points.allSatisfy { $0.cents == 7_000 })
            #expect(line.changeCents == change)
            #expect(line.buys == 1)
            #expect(line.sales == 1)
        }
    }

    @Test func aPieceThatCostNothing() throws {
        let gift = worth(bought: 20, paid: 0, [(60, 300)])
        let alone = try #require(line([gift]))
        #expect(alone.points == points([(20, 0), (60, 300), (100, 300)]))
        #expect(alone.changeCents == 30_000)
        #expect(alone.buys == 1)

        let beside = try #require(line([gift, worth(bought: -30, paid: 70, [(-30, 70)])]))
        #expect(beside.points == points([(0, 70), (20, 70), (60, 370), (100, 370)]))
        #expect(beside.changeCents == 30_000)

        #expect(worth(bought: 20, paid: 0) == nil)
        let sold = try #require(line([worth(bought: 20, paid: 0, sold: (60, 50))]))
        #expect(sold.points.allSatisfy { $0.cents == 0 })
        #expect(sold.changeCents == 5_000)
    }

    /// Cleared before it was bought, by a purchase date edited later.
    @Test func aPieceClearedBeforeItsPurchaseWasNeverValued() {
        #expect(worth(bought: 20, paid: 500, [(5, 400), (10, nil)]) == nil)
        #expect(worth(bought: 20, paid: 500, [(5, 400), (10, nil), (30, 600)])?.marks == marks([(30, 600)]))
    }

    /// Sold on day 40, recorded once the value of day 60 was in.
    @Test func aSaleBetweenTwoValuesCutsTheLineWhereItStands() throws {
        let values: [(Int, Int?)] = [(0, 100), (20, 200), (60, 400)]
        let owned = try #require(line([worth(bought: 0, paid: 100, values)]))
        let sold = try #require(line([worth(bought: 0, paid: 100, values, sold: (40, 400))]))
        #expect(owned.points == points([(0, 100), (20, 200), (60, 400), (100, 400)]))
        #expect(sold.points == points([(0, 100), (20, 200), (40, 300), (40, 0), (100, 0)]))
        #expect(owned.changeCents == 30_000)
        #expect(sold.changeCents == 30_000)
    }

    /// The gap is a drop on the line and nothing in the change.
    @Test func aClearedPieceValuedAgain() throws {
        let line = try #require(line([worth(bought: -10, paid: 100, [(-10, 100), (20, nil), (50, 130)])]))
        #expect(
            line.points == points([(0, 100), (20, 100), (20, 0), (50, 0), (50, 130), (100, 130)]))
        #expect(line.changeCents == 3_000)
        #expect(line.buys == 0)
    }

    @Test func aPieceSoldWhileCleared() throws {
        let line = try #require(
            line([worth(bought: -10, paid: 100, [(-10, 120), (20, nil)], sold: (50, 150))]))
        // It is off the line by then, so the sale is no point on it.
        #expect(line.points == points([(0, 120), (20, 120), (20, 0), (100, 0)]))
        #expect(line.changeCents == 3_000)
        #expect(line.sales == 1)
    }

    @Test func anItemIsReadAsStored() throws {
        let tokyo = try #require(TimeZone(identifier: "Asia/Tokyo"))
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        // 2026-03-10, 00:30 in Tokyo.
        let bought = Date(timeIntervalSince1970: 1_773_100_800 - 8.5 * 3600)
        let item = Item(name: "Telecaster", purchasePriceCents: 90_000, purchaseDate: bought)
        context.insert(item)
        for entry in [
            ValueEntry(valueCents: 95_000, day: "2026-04-01", setAt: bought.addingTimeInterval(100)),
            ValueEntry(valueCents: nil, day: "2026-05-01", setAt: bought.addingTimeInterval(200)),
        ] { entry.item = item }
        item.sale = Sale(date: bought.addingTimeInterval(86_400), priceCents: 80_000)
        try context.save()

        let stored = try #require(try ModelContext(container).fetch(FetchDescriptor<Item>()).first)
        let march10 = try #require(Day("2026-03-10"))
        #expect(
            ItemFacts(stored, timeZone: tokyo) == ItemFacts(
                boughtOn: march10,
                paidCents: 90_000,
                valueCents: nil,
                history: [
                    .init(day: try #require(Day("2026-04-01")), cents: 95_000),
                    .init(day: try #require(Day("2026-05-01")), cents: nil),
                ],
                sale: .init(day: Day(number: march10.number + 1), cents: 80_000)
            ))
    }
}

/// Where a period begins, and what counts as inside it.
@Suite("Value line, the period")
struct ValueLinePeriodTests {
    @Test(arguments: [
        ("2026-12-22", ChartPeriod.month, "2026-11-22"),
        ("2026-12-22", .halfYear, "2026-06-22"),
        ("2026-12-22", .year, "2025-12-22"),
        ("2026-12-22", .threeYears, "2023-12-22"),
        // The month before is shorter.
        ("2026-03-31", .month, "2026-02-28"),
        ("2028-03-31", .month, "2028-02-29"),
        ("2026-08-31", .halfYear, "2026-02-28"),
        ("2028-02-29", .year, "2027-02-28"),
        ("2028-02-29", .threeYears, "2025-02-28"),
        ("2027-01-15", .month, "2026-12-15"),
    ])
    func thePeriodsStart(today: String, period: ChartPeriod, expected: String) throws {
        let today = try #require(Day(today))
        #expect(period.start(before: today) == Day(expected))
        #expect(ChartPeriod.all.start(before: today) == nil)
    }

    @Test func theStartDayOnASlope() throws {
        let line = try #require(line([worth(bought: -30, paid: 100, [(-30, 100), (70, 200)])]))
        #expect(line.points == points([(0, 130), (70, 200), (100, 200)]))
        #expect(line.changeCents == 7_000)
    }

    @Test func theStartDayInsideAClearedGap() throws {
        let piece = worth(bought: -50, paid: 100, [(-40, 150), (-20, nil), (30, 180)])
        let line = try #require(line([piece]))
        #expect(line.points == points([(0, 0), (30, 0), (30, 180), (100, 180)]))
        #expect(line.changeCents == 3_000)
    }

    @Test func whatHappenedOnTheStartDayIsBeforeThePeriod() throws {
        let bought = worth(bought: 0, paid: 100, [(0, 150)])
        let sold = worth(bought: -10, paid: 100, [(-10, 100)], sold: (0, 300))
        let line = try #require(line([bought, sold]))
        #expect(line.points == points([(0, 150), (100, 150)]))
        #expect(line.changeCents == 0)
        #expect(line.buys == 0)
        #expect(line.sales == 0)
    }

    @Test func whatHappenedTheDayAfterTheStartIsInThePeriod() throws {
        let old = worth(bought: -10, paid: 100, [(-10, 100)])
        let line = try #require(
            line([old, worth(bought: 1, paid: 100, [(1, 150)]), worth(bought: -10, paid: 100, sold: (1, 120))]))
        #expect(line.changeCents == 7_000)
        #expect(line.buys == 1)
        #expect(line.sales == 1)
    }

    @Test func aPeriodLongerThanTheCollectionStartsAtTheFirstPurchase() throws {
        let pieces = [
            worth(bought: 10, paid: 500, [(50, 600)]),
            worth(bought: 30, paid: 200, [(30, 200)], sold: (60, 250)),
        ].compactMap(\.self)
        let all = try #require(ValueLine(pieces, period: .all, today: today))
        #expect(all.start == day(10))
        #expect(all.points.first == points([(10, 500)]).first)
        #expect(all.buys == 2)
        #expect(all.sales == 1)
        #expect(all.changeCents == 15_000)
        for period in [ChartPeriod.halfYear, .year, .threeYears] {
            #expect(ValueLine(pieces, period: period, today: today) == all)
        }
        // From 2026-11-22, day 70: only the total is left.
        let month = try #require(ValueLine(pieces, period: .month, today: today))
        #expect(month.points == points([(70, 600), (100, 600)]))
        #expect(month.changeCents == 0)
        #expect(month.buys == 0)
        #expect(month.sales == 0)
    }

    @Test func boughtToday() throws {
        let piece = worth(bought: 100, paid: 500, [(100, 520)])
        for from in [0, nil] {
            let line = try #require(line([piece], from: from))
            #expect(line.start == today)
            #expect(line.points == points([(100, 520)]))
            #expect(line.endCents == 52_000)
            #expect(line.changeCents == 2_000)
            #expect(line.buys == 1)
        }
    }

    @Test func nothingOnTheLine() {
        #expect(line([]) == nil)
        #expect(line([worth(bought: 10, paid: 500)]) == nil)
        for period in ChartPeriod.allCases {
            #expect(ValueLine([], period: period, today: today) == nil)
        }
    }

    @Test func everythingSoldIsALineAtNothing() throws {
        let line = try #require(line([worth(bought: -90, paid: 100, [(-90, 100)], sold: (-50, 100))]))
        #expect(line.points == points([(0, 0), (100, 0)]))
        #expect(line.changeCents == 0)
        #expect(line.sales == 0)
    }
}

@Suite("Value line, days")
struct DayTests {
    @Test func daysAreCounted() throws {
        #expect(Day("2001-01-01")?.number == 0)
        #expect(Day("2000-12-31")?.number == -1)
        #expect(Day("2028-03-01")!.number - Day("2028-02-28")!.number == 2)
        #expect(Day("") == nil)
        #expect(Day("yesterday") == nil)
    }

    /// 2026-03-10, just before and just after midnight in each place.
    @Test(arguments: [("Asia/Tokyo", 9), ("Pacific/Honolulu", -10)])
    func aPurchaseNearMidnightIsOnItsOwnDay(zone: String, hoursAhead: Int) throws {
        let timeZone = try #require(TimeZone(identifier: zone))
        let midnight = Date(timeIntervalSince1970: 1_773_100_800 - Double(hoursAhead * 3600))
        for (seconds, expected) in [(-1.0, "2026-03-09"), (0, "2026-03-10"), (86_399, "2026-03-10"), (86_400, "2026-03-11")] {
            let date = midnight.addingTimeInterval(seconds)
            #expect(Day(date, timeZone: timeZone) == Day(expected))
            #expect(ExportSchema.day(from: date, timeZone: timeZone) == expected)
        }
    }

    /// Midnight in New York is 5 hours behind in winter and 4 in summer.
    @Test(arguments: [
        ("2026-01-15T05:00:00Z", "2026-01-14", "2026-01-15"),
        ("2026-07-15T04:00:00Z", "2026-07-14", "2026-07-15"),
    ])
    func aPurchaseJustAfterMidnightInWinterAndSummer(midnight: String, before: String, after: String) throws {
        let newYork = try #require(TimeZone(identifier: "America/New_York"))
        let midnight = try Date(midnight, strategy: .iso8601)
        for (seconds, expected) in [(-60.0, before), (60, after), (86_340, after)] {
            let date = midnight.addingTimeInterval(seconds)
            #expect(Day(date, timeZone: newYork) == Day(expected))
            #expect(ExportSchema.day(from: date, timeZone: newYork) == expected)
        }
    }
}

/// `026` plan §13 (G5), over collections made up from a fixed seed.
@Suite("Value line, invented collections")
struct ValueLineInventedTests {
    private static let periods = ChartPeriod.allCases

    private func invented(clearing: Bool, using generator: inout SeededGenerator) -> [ItemFacts] {
        (0..<Int.random(in: 1...8, using: &generator)).map { _ in
            let bought = Int.random(in: -1_400...100, using: &generator)
            var history: [PieceWorth.Mark] = []
            var next = bought
            for _ in 0..<Int.random(in: 0...5, using: &generator) {
                next += Int.random(in: 0...300, using: &generator)
                guard next <= 100 else { break }
                let clears = clearing && !history.isEmpty && Int.random(in: 0..<4, using: &generator) == 0
                history.append(.init(day: day(next), cents: clears ? nil : cents(using: &generator)))
            }
            let isSold = Int.random(in: 0..<3, using: &generator) == 0
            return ItemFacts(
                boughtOn: day(bought),
                paidCents: cents(using: &generator),
                valueCents: history.last?.cents,
                history: history,
                sale: isSold
                    ? .init(day: day(.random(in: bought...100, using: &generator)), cents: cents(using: &generator))
                    : nil
            )
        }
    }

    private func cents(using generator: inout SeededGenerator) -> Int {
        .random(in: 1_000...500_000, using: &generator)
    }

    private func collections(clearing: Bool) -> [[ItemFacts]] {
        var generator = SeededGenerator(state: 26)
        return (0..<200).map { _ in invented(clearing: clearing, using: &generator) }
    }

    private func line(_ items: [ItemFacts], _ period: ChartPeriod) -> ValueLine? {
        ValueLine(
            items.compactMap { PieceWorth($0, today: today) },
            period: period, today: today)
    }

    /// The height just before anything that happens on `day`.
    private func height(of line: ValueLine, before day: Day) -> Double? {
        guard let next = line.points.firstIndex(where: { $0.day >= day }), next > 0 else { return nil }
        let (left, right) = (line.points[next - 1], line.points[next])
        let share = Double(day.number - left.day.number) / Double(right.day.number - left.day.number)
        return Double(left.cents) + share * Double(right.cents - left.cents)
    }

    @Test func theLineEndsAtTheTotal() {
        for items in collections(clearing: true) {
            let pieces = items.compactMap { PieceWorth($0, today: today) }
            let total = items.filter { $0.sale == nil }.reduce(0) { $0 + ($1.valueCents ?? 0) }
            for period in Self.periods {
                guard let line = line(items, period) else { #expect(pieces.isEmpty); continue }
                #expect(line.endCents == total)
                #expect(line.points.last == .init(day: today, cents: total))
                let swept = ValueLine.sweep(pieces, from: line.start, to: today).last
                #expect(abs((swept?.cents ?? .min) - total) <= 1)
            }
        }
    }

    /// What was bought and sold, taken off the difference between the ends.
    @Test func theChangeIsTheFormulaWhenNoValueWasCleared() {
        for items in collections(clearing: false) {
            let pieces = items.compactMap { PieceWorth($0, today: today) }
            guard let first = pieces.map(\.boughtOn).min() else { continue }
            for period in Self.periods {
                guard let line = line(items, period) else { continue }
                var from = period.start(before: today)
                if let day = from, day < first { from = nil }
                let bought = pieces.filter { from.map($0.boughtOn.isAfter) ?? true }
                let sold = pieces.compactMap(\.sale).filter { from.map($0.day.isAfter) ?? true }
                let atStart = from == nil ? 0 : line.points[0].cents
                let formula = line.endCents - atStart
                    - bought.reduce(0) { $0 + $1.paidCents } + sold.reduce(0) { $0 + $1.cents }
                #expect(abs(line.changeCents - formula) <= 1)
                #expect(line.buys == bought.count)
                #expect(line.sales == sold.count)
            }
        }
    }

    @Test func buyingLeavesTheChangeAlone() {
        var generator = SeededGenerator(state: 27)
        for items in collections(clearing: true) {
            let on = day(.random(in: -1_400...100, using: &generator))
            let price = cents(using: &generator)
            let bought = ItemFacts(
                boughtOn: on, paidCents: price, valueCents: price,
                history: [.init(day: on, cents: price)], sale: nil)
            for period in Self.periods {
                #expect(line(items + [bought], period)?.changeCents == line(items, period)?.changeCents ?? 0)
            }
        }
    }

    /// Back-dated sales included: the day is anywhere since the first value. Sold
    /// before that, the piece counts as never valued.
    @Test func aSaleMovesNoEarlierPoint() throws {
        var generator = SeededGenerator(state: 28)
        var compared = 0
        for items in collections(clearing: true) {
            guard let index = items.indices.filter({ items[$0].sale == nil }).randomElement(using: &generator)
            else { continue }
            let item = items[index]
            let latest = item.history.last { $0.cents != nil }?.cents
            let earliest = item.history.first?.day ?? item.boughtOn
            let soldOn = Day(number: .random(in: earliest.number...today.number, using: &generator))
            var after = items
            after[index] = ItemFacts(
                boughtOn: item.boughtOn, paidCents: item.paidCents, valueCents: item.valueCents,
                history: item.history, sale: .init(day: soldOn, cents: latest ?? item.paidCents))

            for period in Self.periods {
                guard let old = line(items, period), let new = line(after, period) else { continue }
                if latest != nil, soldOn > old.start {
                    #expect(new.changeCents == old.changeCents)
                    #expect(new.points.filter { $0.day < soldOn } == old.points.filter { $0.day < soldOn })
                }
                for number in stride(from: max(old.start, new.start).number + 1, through: soldOn.number, by: 7) {
                    let day = Day(number: number)
                    guard let was = height(of: old, before: day), let now = height(of: new, before: day)
                    else { continue }
                    // One never valued joins the line at what was paid.
                    let added = latest == nil && day > item.boughtOn ? Double(item.paidCents) : 0
                    #expect(abs(now - was - added) <= 1.01)
                    compared += 1
                }
            }
        }
        #expect(compared > 1_000)
    }
}

private extension Day {
    func isAfter(_ other: Day) -> Bool { self > other }
}
