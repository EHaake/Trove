import Foundation

/// What an item's page says about its value: the figure, and a sentence that
/// sets it against what was paid (`025` plan §14 D7). Strings only, as
/// `SaleCopy` is.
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
        let delta = valueCents - paidCents
        if whole(abs(delta)) == whole(0) {
            (change, sentence) = (nil, "No change since you paid \(paid)")
        } else {
            (change, sentence) = (delta.formattedAsSignedWholeCurrency(currencyCode: currencyCode), " since you paid \(paid)")
        }
    }
}
