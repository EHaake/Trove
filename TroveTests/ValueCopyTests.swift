import Foundation
import Testing
@testable import Trove

/// `025` plan §14 D7, G30: what an item's page says about its value, in all six
/// cases.
@Suite("Value copy")
struct ValueCopyTests {
    nonisolated struct Case: Sendable {
        let value: Int?
        let paid: Int
        var currency = "USD"
        let figure: String?
        let change: String?
        let sentence: String
    }

    nonisolated private static let cases: [Case] = [
        Case(value: 385_000, paid: 295_000, figure: "$3,850", change: "+$900", sentence: " since you paid $2,950"),
        Case(value: 95_000, paid: 169_900, figure: "$950", change: "\u{2212}\u{2060}$749", sentence: " since you paid $1,699"),
        Case(value: 90_000, paid: 90_000, figure: "$900", change: nil, sentence: "No change since you paid $900"),
        Case(value: nil, paid: 18_000, figure: nil, change: nil, sentence: "You paid $180"),
        Case(value: 30_000, paid: 0, figure: "$300", change: nil, sentence: "You paid nothing for it"),
        Case(value: nil, paid: 0, figure: nil, change: nil, sentence: "You paid nothing for it"),
        // Forty cents either way rounds to $0, which is no change and not "+$0".
        Case(value: 90_040, paid: 90_000, figure: "$900", change: nil, sentence: "No change since you paid $900"),
        Case(value: 89_960, paid: 90_000, figure: "$900", change: nil, sentence: "No change since you paid $900"),
        Case(value: 90_100, paid: 90_000, figure: "$901", change: "+$1", sentence: " since you paid $900"),
        // A value of nothing is a value.
        Case(value: 0, paid: 90_000, figure: "$0", change: "\u{2212}\u{2060}$900", sentence: " since you paid $900"),
        Case(value: 385_000, paid: 295_000, currency: "EUR", figure: "€3,850", change: "+€900", sentence: " since you paid €2,950"),
        Case(value: 95_000, paid: 169_900, currency: "GBP", figure: "£950", change: "\u{2212}\u{2060}£749", sentence: " since you paid £1,699"),
        Case(value: 385_000, paid: 295_000, currency: "JPY", figure: "¥3,850", change: "+¥900", sentence: " since you paid ¥2,950"),
    ]

    /// Its mutations: the sign dropped → red; 40 cents read as a gain → red;
    /// paid 0 as a gain → red; the currency "USD" → red.
    @Test(arguments: cases)
    func theSentenceSetsTheValueAgainstWhatWasPaid(_ expected: Case) {
        let copy = ValueCopy(valueCents: expected.value, paidCents: expected.paid, currencyCode: expected.currency)
        #expect(copy.figure == expected.figure)
        #expect(copy.change == expected.change)
        #expect(copy.sentence == expected.sentence)
    }

    /// The row in the list, by the sentence's own rule (D13).
    ///
    /// Its mutations: "+$0 vs paid" for no difference → red; only an exact
    /// match as none → red, 40 cents; the currency "USD" → red.
    @Test(arguments: [
        (90_000, "USD", "+$900 vs paid"), (-74_900, "USD", "\u{2212}\u{2060}$749 vs paid"), (90_000, "EUR", "+€900 vs paid"),
        (0, "USD", "No change"), (40, "USD", "No change"), (-40, "USD", "No change"), (0, "JPY", "No change"),
        (100, "USD", "+$1 vs paid"),
    ])
    func aRowSaysTheDifference(deltaCents: Int, currency: String, words: String) {
        #expect(ValueCopy.rowDifference(deltaCents: deltaCents, currencyCode: currency) == words)
    }

    @Test func theOverviewSaysWhatItsFiguresLeaveOut() {
        #expect(ValueCopy.leftOut(count: 1) == "It's left out of every figure above.")
        #expect(ValueCopy.leftOut(count: 2) == "They're left out of every figure above.")
    }

    @Test func theFixedWords() {
        #expect(ValueCopy.label == "Your value")
        #expect(ValueCopy.notYetValued == "Not yet valued")
    }
}
