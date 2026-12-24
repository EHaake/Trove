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

/// Reads and writes amounts as `moneyInput` does, and leaves other text alone.
nonisolated struct MoneyEntryFormat: ParseableFormatStyle, ParseStrategy {
    var parseStrategy: Self { self }

    func format(_ entry: MoneyEntry) -> String {
        switch entry {
        case .amount(let amount): amount.formatted(.moneyInput)
        case .unreadable(let text): text
        }
    }

    /// Throws only for an empty field, which the system then holds as nil.
    func parse(_ text: String) throws -> MoneyEntry {
        do {
            return .amount(try Decimal.FormatStyle.moneyInput.parseStrategy.parse(text))
        } catch where !text.isEmpty {
            return .unreadable(text)
        }
    }
}

/// A money field's format, and the same figure for its resting text.
nonisolated extension FormatStyle where Self == Decimal.FormatStyle {
    static var moneyInput: Decimal.FormatStyle { .number.precision(.fractionLength(0...2)) }
}
