import Foundation

/// What is in a money field: an amount, or text that none can be read from. The
/// text is kept, so that it stays in the field and a Save can refuse it.
nonisolated enum MoneyEntry: Codable, Hashable, Sendable {
    case amount(Decimal)
    case unreadable(String)

    var amount: Decimal? {
        if case .amount(let amount) = self { amount } else { nil }
    }
}

/// Writes amounts as `moneyInput` does. Reads them as people type and paste
/// them, and leaves other text alone.
///
/// Read here and not by the system's parser, which stops at the first thing it
/// can't read and keeps what it has: "1200 €" is 1200 to it, "12 or 13" is 12,
/// and "1.200,50" on an American phone is 1.20.
nonisolated struct MoneyEntryFormat: ParseableFormatStyle, ParseStrategy {
    /// The least amount that is too much, either side of zero. The cents of any
    /// under it can be stored, and those of some ninety thousand can be summed.
    static let limit: Decimal = 1_000_000_000_000

    /// The record's. Another currency's sign is refused, never converted.
    let currencyCode: String
    var locale = Locale.autoupdatingCurrent

    var parseStrategy: Self { self }

    /// The system hands a field's format the locale the field is shown in.
    func locale(_ locale: Locale) -> Self { Self(currencyCode: currencyCode, locale: locale) }

    func format(_ entry: MoneyEntry) -> String {
        switch entry {
        case .amount(let amount): amount.formatted(.moneyInput.locale(locale))
        case .unreadable(let text): text
        }
    }

    /// Throws only for an empty field, which the system then holds as nil.
    func parse(_ text: String) throws -> MoneyEntry {
        // Some locales write a mark for the direction beside a minus.
        let marks: Set<Unicode.Scalar> = ["\u{200E}", "\u{200F}", "\u{061C}"]
        let trimmed = String(String.UnicodeScalarView(text.unicodeScalars.filter { !marks.contains($0) }))
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw CocoaError(.formatting) }
        return amount(in: withoutSign(trimmed)).map(MoneyEntry.amount) ?? .unreadable(text)
    }

    private func withoutSign(_ text: String) -> String {
        let sign = Currency.symbol(for: currencyCode)
        let rest = text.hasPrefix(sign) ? text.dropFirst(sign.count) : text.hasSuffix(sign) ? text.dropLast(sign.count) : text[...]
        return rest.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Nil unless all of it is one amount under `limit`. Grouping separators say nothing, so
    /// "1,20" is 120 while a digit of "1,200" is being deleted. One after the
    /// decimal separator, or a third decimal, means the text is written the way
    /// another country does.
    private func amount(in figure: String) -> Decimal? {
        var rest = figure[...], number = "", decimals: Int?
        if let first = rest.first, "+-\u{2212}".contains(first) {
            if first != "+" { number = "-" }
            rest.removeFirst()
        }
        for character in rest {
            if let digit = character.wholeNumberValue, digit < 10 {
                number.append(String(digit))
                decimals = decimals.map { $0 + 1 }
            } else if decimals == nil, String(character) == locale.decimalSeparator {
                number.append(".")
                decimals = 0
            } else if decimals == nil, isGrouping(character) {
                continue
            } else {
                return nil
            }
        }
        guard number.contains(where: \.isNumber), decimals ?? 0 <= 2 else { return nil }
        guard let amount = Decimal(string: number, locale: Locale(identifier: "en_US_POSIX")) else { return nil }
        return amount.magnitude < Self.limit ? amount : nil
    }

    /// The locale's own separator, or the key that is typed for it.
    private func isGrouping(_ character: Character) -> Bool {
        guard let separator = locale.groupingSeparator?.first else { return false }
        let apostrophes: [Character] = ["'", "\u{2019}"]
        return character == separator
            || separator.isWhitespace && character.isWhitespace
            || apostrophes.contains(separator) && apostrophes.contains(character)
    }
}

/// A money field's format, and the same figure for its resting text.
nonisolated extension FormatStyle where Self == Decimal.FormatStyle {
    static var moneyInput: Decimal.FormatStyle { .number.precision(.fractionLength(0...2)) }
}
