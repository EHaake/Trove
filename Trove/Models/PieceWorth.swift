import Foundation

/// A calendar day with no time or time zone, so days can be counted and compared
/// as numbers.
nonisolated struct Day: Comparable, Hashable, Sendable {
    /// Days since 1 January 2001.
    let number: Int

    init(number: Int) {
        self.number = number
    }

    /// From "2026-12-22", the form `ValueEntry.day` is stored in.
    init?(_ text: String) {
        let parts = text.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3,
              let date = Self.calendar.date(
                from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
        else { return nil }
        self.init(date, timeZone: .gmt)
    }

    /// The day it is in `timeZone`, the one `ExportSchema.day` writes.
    init(_ date: Date, timeZone: TimeZone) {
        let seconds = date.timeIntervalSinceReferenceDate + Double(timeZone.secondsFromGMT(for: date))
        number = Int((seconds / Self.length).rounded(.down))
    }

    /// The same day of the month, or its last when the month is too short. Always
    /// by the Gregorian calendar, as a phone set to another has other months.
    func subtracting(months: Int) -> Day? {
        Self.calendar.date(byAdding: .month, value: -months, to: date).map { Day($0, timeZone: .gmt) }
    }

    /// Its midnight in GMT, to write it with a format of that time zone.
    var date: Date { Date(timeIntervalSinceReferenceDate: Double(number) * Self.length) }

    static func < (lhs: Day, rhs: Day) -> Bool { lhs.number < rhs.number }

    private static let length: Double = 86_400
    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }()
}

/// What the value line reads from an item, as stored and not yet tidied.
nonisolated struct ItemFacts: Sendable, Equatable {
    let boughtOn: Day
    let paidCents: Int
    /// The value it has now, nil for none.
    let valueCents: Int?
    /// Every value set, oldest first.
    let history: [PieceWorth.Mark]
    let sale: PieceWorth.Sold?
}

extension ItemFacts {
    @MainActor init(_ item: Item, timeZone: TimeZone = .current) {
        self.init(
            boughtOn: Day(item.purchaseDate, timeZone: timeZone),
            paidCents: item.purchasePriceCents,
            valueCents: item.currentValueCents,
            history: item.valueEntries.compactMap { entry in
                Day(entry.day).map { PieceWorth.Mark(day: $0, cents: entry.valueCents) }
            },
            sale: item.sale.map {
                PieceWorth.Sold(day: Day($0.date, timeZone: timeZone), cents: $0.priceCents)
            }
        )
    }
}

/// One piece's worth over time: what was paid on the day it was bought, then a
/// straight line from each value to the next. After the last value it is flat.
nonisolated struct PieceWorth: Sendable, Equatable {
    /// The value from a day on; nil means it was cleared.
    struct Mark: Sendable, Equatable {
        let day: Day
        let cents: Int?
    }

    struct Sold: Sendable, Equatable {
        let day: Day
        let cents: Int
    }

    let boughtOn: Day
    let paidCents: Int
    /// Oldest first, one per day, from `boughtOn` to today. The first has a value.
    let marks: [Mark]
    /// Marks after it are kept: the line may be climbing to one on the day of a
    /// sale recorded late, and dropping it would flatten days already drawn.
    let sale: Sold?

    /// Nil for a piece that is owned and was never valued: it is in no total, so
    /// it is on no line.
    init?(_ item: ItemFacts, today: Day) {
        let sale = item.sale.map { Sold(day: min($0.day, today), cents: $0.cents) }
        // The total has the piece whatever its dates say, so the line has too.
        let boughtOn = min(item.boughtOn, sale?.day ?? today)

        var history = item.history
        // A change from another device can arrive before its history entry does.
        if history.last?.cents != item.valueCents {
            history.append(Mark(day: today, cents: item.valueCents))
        }
        var marks: [Mark] = []
        for mark in history {
            let day = max(min(mark.day, today), boughtOn)
            if marks.last?.day == day { marks.removeLast() }
            marks.append(Mark(day: day, cents: mark.cents))
        }
        // Nothing to clear yet, as in `Item.valueEntries`.
        marks = Array(marks.drop { $0.cents == nil })
        // Never valued while it was owned. An import dates its value the day of the
        // import, and an old sale would slope towards it.
        if let sale, let first = marks.first, first.day > sale.day { marks = [] }

        guard sale != nil || !marks.isEmpty else { return nil }
        self.boughtOn = boughtOn
        self.paidCents = item.paidCents
        self.marks = marks
        self.sale = sale
    }

    /// The marks, with what was paid before them unless the day it was bought
    /// has a value of its own.
    private var corners: [Mark] {
        marks.first?.day == boughtOn ? marks : [Mark(day: boughtOn, cents: paidCents)] + marks
    }

    /// What it adds to the total now.
    var currentCents: Int {
        sale == nil ? marks.last?.cents ?? 0 : 0
    }

    /// What it sold for, or the last value it had, even if that was cleared.
    var finalCents: Int {
        sale?.cents ?? corners.last { $0.cents != nil }?.cents ?? paidCents
    }

    /// Where its line stands at the end of `day`, no earlier than `boughtOn`,
    /// leaving out any sale. A cleared value still counts, so that the drop isn't
    /// a loss.
    func cents(on day: Day) -> Double {
        let corners = corners
        guard let index = corners.lastIndex(where: { $0.day <= day && $0.cents != nil }),
              let cents = corners[index].cents
        else { return Double(paidCents) }
        guard index + 1 < corners.count else { return Double(cents) }
        return Double(cents) + Self.slope(from: corners[index], to: corners[index + 1])
            * Double(day.number - corners[index].day.number)
    }

    /// A day the piece's line starts, bends or stops.
    struct Turn {
        let day: Day
        /// Cents gained or lost at once.
        let jump: Double
        /// Change in cents per day from here on.
        let slope: Double
    }

    /// Every turn of its line, oldest first. They add up to no slope, and to
    /// `currentCents`.
    var turns: [Turn] {
        var turns: [Turn] = []
        var isOn = false
        var slope = 0.0
        let corners = corners
        for (index, corner) in corners.enumerated() {
            if let sale, corner.day >= sale.day { break }
            let next = index + 1 < corners.count ? corners[index + 1] : nil
            let newSlope = next.map { Self.slope(from: corner, to: $0) } ?? 0
            var jump = 0.0
            if let cents = corner.cents {
                if !isOn { jump = Double(cents) }
            } else if isOn, let before = corners[index - 1].cents {
                jump = -Double(before)
            }
            turns.append(Turn(day: corner.day, jump: jump, slope: newSlope - slope))
            isOn = corner.cents != nil
            slope = newSlope
        }
        if let sale, isOn {
            turns.append(Turn(day: sale.day, jump: -cents(on: sale.day), slope: -slope))
        }
        return turns
    }

    /// Cents per day between two marks: none unless both have a value.
    private static func slope(from mark: Mark, to next: Mark) -> Double {
        guard let cents = mark.cents, let nextCents = next.cents else { return 0 }
        return Double(nextCents - cents) / Double(next.day.number - mark.day.number)
    }
}
