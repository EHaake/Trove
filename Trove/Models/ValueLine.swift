import Foundation

/// How far back the chart goes.
nonisolated enum ChartPeriod: String, CaseIterable, Sendable {
    case month = "1M", halfYear = "6M", year = "1Y", threeYears = "3Y", all = "All"

    /// The day it starts, or nil for All, which starts with the first purchase.
    func start(before today: Day, calendar: Calendar) -> Day? {
        let months: Int? = switch self {
        case .month: 1
        case .halfYear: 6
        case .year: 12
        case .threeYears: 36
        case .all: nil
        }
        return months.flatMap { today.subtracting(months: $0, calendar: calendar) }
    }
}

/// The total value over a period, and how much of its movement was a change in
/// value rather than buying and selling.
nonisolated struct ValueLine: Sendable, Equatable {
    struct Point: Sendable, Equatable {
        let day: Day
        let cents: Int
    }

    let start: Day
    let end: Day
    /// Oldest first, joined by straight lines. The first is the total at the end
    /// of `start`; a later day on which the total jumps has two, before and after.
    let points: [Point]
    let endCents: Int
    /// Leaves out what was bought and sold, and the drop when a value is cleared.
    let changeCents: Int
    let buys: Int
    let sales: Int

    /// Nil when no piece has ever been on the line.
    init?(_ pieces: [PieceWorth], period: ChartPeriod, today: Day, calendar: Calendar) {
        self.init(pieces, from: period.start(before: today, calendar: calendar), today: today)
    }

    /// - Parameter from: nil for the first purchase. What happened on this day is
    ///   before the period.
    init?(_ pieces: [PieceWorth], from: Day?, today: Day) {
        guard let firstPurchase = pieces.map(\.boughtOn).min() else { return nil }
        // Nothing was owned before the first purchase, so a period reaching past
        // it includes that purchase.
        let dayBefore = from ?? Day(number: firstPurchase.number - 1)
        let start = max(dayBefore, firstPurchase)
        let endCents = pieces.reduce(0) { $0 + $1.currentCents }

        var change = 0.0
        var buys = 0
        var sales = 0
        for piece in pieces {
            if let sale = piece.sale {
                guard sale.day > dayBefore else { continue }
                sales += 1
            }
            if piece.boughtOn > dayBefore {
                buys += 1
                change += Double(piece.finalCents - piece.paidCents)
            } else {
                // Per piece and not from the line, where a cleared value is a drop.
                change += Double(piece.finalCents) - piece.cents(on: dayBefore)
            }
        }

        var points = Self.sweep(pieces, from: start, to: today)
        // Exactly the total shown above the chart, whatever the slopes add up to.
        points[points.count - 1] = Point(day: today, cents: endCents)

        self.start = start
        self.end = today
        self.points = points
        self.endCents = endCents
        self.changeCents = Int(change.rounded())
        self.buys = buys
        self.sales = sales
    }

    /// Walks every piece's turns once, in order of day, keeping a running total.
    /// Never empty.
    static func sweep(_ pieces: [PieceWorth], from start: Day, to end: Day) -> [Point] {
        let turns = pieces.flatMap(\.turns).sorted { $0.day < $1.day }
        var day = start
        var level = 0.0
        var slope = 0.0
        func point() -> Point { Point(day: day, cents: Int(level.rounded())) }
        func move(to next: Day) {
            level += slope * Double(next.number - day.number)
            day = next
        }

        var index = 0
        while index < turns.count, turns[index].day <= start {
            move(to: turns[index].day)
            level += turns[index].jump
            slope += turns[index].slope
            index += 1
        }
        move(to: start)
        var points = [point()]

        while index < turns.count {
            move(to: turns[index].day)
            var jump = 0.0
            while index < turns.count, turns[index].day == day {
                jump += turns[index].jump
                slope += turns[index].slope
                index += 1
            }
            if jump != 0 { points.append(point()) }
            level += jump
            points.append(point())
        }
        if day < end {
            move(to: end)
            points.append(point())
        }
        return points
    }
}
