import Foundation

/// The words on Collection and on a category's page, read by the views and view
/// models and never typed inline.
///
/// Strings only. This is a `Trove/Models/` file, so it imports no SwiftUI and
/// names no color.
nonisolated enum CollectionCopy {
    static let title = "Collection"
    static let addPiece = "Add a piece"

    /// For pieces whose path is empty. A category someone named this is another one.
    static let noCategory = "No category"
    /// For pieces whose path stops at the category.
    static let noType = "No type"

    /// "90 pieces in 7 categories", the ones that hold a piece owned.
    static func summary(pieces: Int, categories: Int) -> String {
        pieces == 0 ? Self.pieces(0) : "\(Self.pieces(pieces)) in \(count(categories, "category", "categories"))"
    }

    static func pieces(_ count: Int) -> String { Self.count(count, "piece", "pieces") }

    // MARK: - Keeping it current

    static let keepingCurrent = "Keeping it current"

    static func unvalued(_ count: Int) -> String {
        "\(pieces(count)) \(count == 1 ? "has" : "have") no value yet"
    }

    static func unvaluedDetail(_ count: Int) -> String {
        count == 1 ? "It isn't in the total." : "They aren't in the total."
    }

    static func showUnvalued(_ count: Int) -> String { count == 1 ? "Show it" : "Show them" }

    // MARK: - The two lists

    static let noValueYet = "No value yet"
    static let sales = "Sales"

    /// "12 sales".
    static func sales(_ count: Int) -> String { Self.count(count, "sale", "sales") }

    static let allValuedHeadline = "Everything has a value"
    static let allValuedDetail = "Nothing is left out of your totals. They're as complete as the values you've entered."

    // MARK: - A refused save

    static func notDeleted(_ name: String) -> String { "Couldn't delete \(name)" }
    static func notCopied(_ name: String) -> String { "Couldn't copy \(name)" }

    /// - Parameter reason: the system's own words, which can leave out that
    ///   nothing was saved.
    static func nothingChanged(_ reason: String) -> String { "Nothing was changed. \(reason)" }

    // MARK: - A category's lines

    static let categories = "Categories"

    /// "10 pieces, 70% of the collection", or the pieces alone when nothing in it
    /// has a value.
    static func line(pieces: Int, share: Double?) -> String {
        ([Self.pieces(pieces)] + (share.map { ["\(Self.share($0)) of the collection"] } ?? [])).joined(separator: ", ")
    }

    static func line(allSold sales: Int) -> String { "Nothing here now, \(sales) sold" }

    /// A category's part of the collection's value, from 0 to 1: "70%", and
    /// "under 1%" for one that would round down to nothing.
    static func share(_ share: Double) -> String {
        guard share <= 0 || share >= 0.01 else { return "under 1%" }
        return "\(Int((share * 100).rounded()))%"
    }

    // MARK: - A category's page

    static let overview = "Overview"
    static let pieces = "Pieces"
    static let sold = "Sold"
    /// What the three words are, to VoiceOver.
    static let view = "View"

    static let value = "Value"
    static let byType = "By type"
    static let nextWish = "Next on your wishlist"
    static let upTheMost = "Up the most"
    static let downTheMost = "Down the most"

    /// Under the next wish: what those pieces could put toward it.
    static func readyToSell(worth cents: Int) -> String {
        "Pieces here you rated 1 or 2 are worth \(whole(cents))."
    }

    /// "+40%" of what was paid, from a share of it. Nil for one that rounds to
    /// nothing, which is neither up nor down.
    static func percent(_ share: Double) -> Difference? {
        let percent = Int((share * 100).rounded())
        guard percent != 0 else { return nil }
        let amount = abs(percent).formatted(.number.locale(Locale(identifier: "en_US")))
        // The joiner is `formattedAsSignedWholeCurrency`'s.
        return Difference(text: "\(percent < 0 ? "\u{2212}\u{2060}" : "+")\(amount)%", kind: GainOrLoss(deltaCents: percent))
    }

    static let organizeBy = "Organize by"
    static let type = "Type"
    static let keep = "Keep"
    static let showAsList = "Show as a list"
    static let showAsSquares = "Show as squares"

    static let allPieces = "All pieces"

    /// A section's second line: "Type, 3 pieces".
    static func section(_ kind: String, pieces count: Int) -> String { "\(kind), \(pieces(count))" }
    static func keepRating(_ level: Int) -> String { "Keep rating \(level)" }
    static let highestFirst = "Highest value first"

    static let expanded = "Expanded"
    static let collapsed = "Collapsed"

    static let madeOnSales = "Made on sales"

    /// "On 4 sales for $1,370".
    static func onSales(_ totals: SaleTotals) -> String { "On \(sales(totals.count)) for \(whole(totals.proceedsCents))" }

    /// - Parameter category: nil for the pieces without one.
    static func nothing(in category: String?) -> String { "Nothing \(category.map { "in \($0)" } ?? "here") yet." }

    static let nothingSold = """
        Nothing sold from here yet. When you mark a piece sold, it moves to this page and stays in your charts \
        up to the day it left.
        """

    // MARK: - Value over time

    static let totalValue = "Total value"
    static let paid = "Paid"
    static let gain = "Gain"
    static let fromSales = "From sales"
    /// What the chart's period words are, to VoiceOver.
    static let period = "Time range"
    static let now = "Now"

    /// A difference in money in words, and what it is, which its color repeats.
    struct Difference: Equatable, Sendable {
        let text: String
        let kind: GainOrLoss
    }

    /// "+$350", or "No change" for one that rounds to nothing.
    static func difference(_ cents: Int) -> Difference {
        guard let change = ValueCopy.change(cents, currencyCode: "USD") else {
            return Difference(text: "No change", kind: .neither)
        }
        return Difference(text: change, kind: GainOrLoss(deltaCents: cents))
    }

    /// "+$350" for a figure of its own, which "+$0" is too.
    static func signed(_ cents: Int) -> Difference {
        Difference(text: cents.formattedAsSignedWholeCurrency(currencyCode: "USD"), kind: difference(cents).kind)
    }

    /// "+$188 in value over the past 3 years".
    static func change(_ cents: Int, over period: ChartPeriod) -> Difference {
        let difference = difference(cents)
        return Difference(text: "\(difference.text) in value \(phrase(period))", kind: difference.kind)
    }

    /// "Includes 5 buys and 7 sales", the kind there was none of left out.
    static func includes(buys: Int, sales: Int) -> String {
        let counts = [
            buys > 0 ? count(buys, "buy", "buys") : nil,
            sales > 0 ? Self.sales(sales) : nil,
        ].compactMap(\.self)
        return counts.isEmpty ? "No buys or sales in this period" : "Includes \(counts.joined(separator: " and "))"
    }

    /// "Dec 2023", under the chart's start.
    static func month(of day: Day) -> String {
        day.date.formatted(monthFormat(.abbreviated))
    }

    /// The whole chart as VoiceOver says it: what it is, then what it shows.
    static func spoken(_ line: ValueLine, over period: ChartPeriod) -> (label: String, value: String) {
        let cents = line.points.map(\.cents)
        let change = ValueCopy.change(abs(line.changeCents), currencyCode: "USD").map {
            "\(line.changeCents < 0 ? "Down" : "Up") \($0.dropFirst())"
        } ?? "No change"
        let start = line.start.date.formatted(monthFormat(.wide))
        return (
            "Value \(phrase(period))",
            """
            \(whole(line.endCents)) now, from \(whole(cents.first ?? 0)) in \(start). \
            Highest \(whole(cents.max() ?? 0)), lowest \(whole(cents.min() ?? 0)). \
            \(change) in value. \(includes(buys: line.buys, sales: line.sales)).
            """
        )
    }

    /// A period's word as VoiceOver says it, since "1M" is short for more than one
    /// thing.
    static func spoken(_ period: ChartPeriod) -> String {
        switch period {
        case .month: "1 month"
        case .halfYear: "6 months"
        case .year: "1 year"
        case .threeYears: "3 years"
        case .all: period.rawValue
        }
    }

    private static func phrase(_ period: ChartPeriod) -> String {
        switch period {
        case .month: "over the past month"
        case .halfYear: "over the past 6 months"
        case .year: "over the past year"
        case .threeYears: "over the past 3 years"
        case .all: "since you started"
        }
    }

    /// Gregorian, as the days are counted.
    private static func monthFormat(_ month: Date.FormatStyle.Symbol.Month) -> Date.FormatStyle {
        Date.FormatStyle(calendar: Calendar(identifier: .gregorian), timeZone: .gmt).month(month).year()
    }

    private static func whole(_ cents: Int) -> String { cents.formattedAsWholeCurrency(currencyCode: "USD") }

    private static func count(_ count: Int, _ one: String, _ many: String) -> String {
        "\(count) \(count == 1 ? one : many)"
    }
}
