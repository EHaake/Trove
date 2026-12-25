import Foundation

/// What an item's page says about its value: the figure, and a sentence that
/// sets it against what was paid (`025` plan §14 D7). Its row in the list says
/// the difference by the same rule (D13). Strings only, as `SaleCopy` is.
nonisolated struct ValueCopy: Equatable, Sendable {
    static let label = "Your value"

    /// Nil without a value, when `notYetValued` stands in its place.
    let figure: String?
    /// The signed difference the sentence opens with, "+$900". Nil when there
    /// is none to speak of.
    let change: String?
    /// The rest of the sentence, or all of it.
    let sentence: String

    static let notYetValued = "Not yet valued"
    private static let noChange = "No change"

    /// What the Overview says under how many items have no value yet.
    static func leftOut(count: Int) -> String {
        "\(count == 1 ? "It's" : "They're") left out of every figure above."
    }

    /// The same difference in a list's row, against what was paid.
    static func rowDifference(deltaCents: Int, currencyCode: String) -> String {
        change(deltaCents, currencyCode: currencyCode).map { "\($0) vs paid" } ?? noChange
    }

    /// Nil for one that rounds to nothing, "+$0".
    private static func change(_ deltaCents: Int, currencyCode: String) -> String? {
        func whole(_ cents: Int) -> String { cents.formattedAsWholeCurrency(currencyCode: currencyCode) }
        return whole(abs(deltaCents)) == whole(0) ? nil : deltaCents.formattedAsSignedWholeCurrency(currencyCode: currencyCode)
    }

    init(valueCents: Int?, paidCents: Int, currencyCode: String) {
        func whole(_ cents: Int) -> String { cents.formattedAsWholeCurrency(currencyCode: currencyCode) }
        let paid = whole(paidCents)
        figure = valueCents.map(whole)

        guard paidCents != 0 else {
            // Not a gain: everything would be one over nothing.
            (change, sentence) = (nil, "You paid nothing for it")
            return
        }
        guard let valueCents else {
            (change, sentence) = (nil, "You paid \(paid)")
            return
        }
        change = Self.change(valueCents - paidCents, currencyCode: currencyCode)
        sentence = "\(change == nil ? Self.noChange : "") since you paid \(paid)"
    }
}
