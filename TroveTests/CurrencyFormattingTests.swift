import Foundation
import Testing
@testable import Trove

@Suite("Int+Currency formatting")
struct CurrencyFormattingTests {
    @Test func formatsATypicalAmount() {
        #expect(129_900.formattedAsCurrency(currencyCode: "USD") == "$1,299.00")
    }

    @Test func formatsZero() {
        #expect(0.formattedAsCurrency(currencyCode: "USD") == "$0.00")
    }

    @Test func formatsASingleCent() {
        #expect(1.formattedAsCurrency(currencyCode: "USD") == "$0.01")
    }

    @Test func formatsAnAmountUnderADollar() {
        #expect(50.formattedAsCurrency(currencyCode: "USD") == "$0.50")
    }

    /// Not hypothetical: the dashboard's spent-vs-worth delta can go negative.
    @Test func formatsANegativeAmount() {
        #expect((-500).formattedAsCurrency(currencyCode: "USD") == "-$5.00")
    }

    @Test func formatsALargeAmountWithGrouping() {
        #expect(1_234_567_89.formattedAsCurrency(currencyCode: "USD") == "$1,234,567.89")
    }
}

/// Design draws every money figure without cents. Beyond matching, the cents
/// cost enough width to wrap a list row onto two lines — which is how this
/// surfaced.
@Suite("Int+Currency whole-dollar formatting")
struct WholeCurrencyFormattingTests {
    @Test func dropsTheCents() {
        #expect(345_000.formattedAsWholeCurrency(currencyCode: "USD") == "$3,450")
        #expect(178_000.formattedAsWholeCurrency(currencyCode: "USD") == "$1,780")
        #expect(54_000.formattedAsWholeCurrency(currencyCode: "USD") == "$540")
    }

    @Test func roundsRatherThanTruncating() {
        #expect(199.formattedAsWholeCurrency(currencyCode: "USD") == "$2")
        #expect(149.formattedAsWholeCurrency(currencyCode: "USD") == "$1")
    }

    @Test func formatsZero() {
        #expect(0.formattedAsWholeCurrency(currencyCode: "USD") == "$0")
    }
}

/// Its mutations: the figure written in dollars whatever its code → red, the
/// other three; a hyphen for the minus → red.
@Suite("Int+Currency signed differences")
struct SignedAmountFormattingTests {
    @Test(arguments: [
        (55_000, "USD", "+$550"), (-15_000, "USD", "\u{2212}$150"), (1_250_000, "USD", "+$12,500"), (0, "USD", "+$0"),
        (90_000, "EUR", "+€900"), (-74_900, "GBP", "\u{2212}£749"), (12_345_600, "JPY", "+¥123,456"),
    ])
    func aDifferenceHasItsSignAndItsOwnSymbol(cents: Int, currencyCode: String, expected: String) {
        #expect(cents.formattedAsSignedWholeCurrency(currencyCode: currencyCode) == expected)
    }
}
