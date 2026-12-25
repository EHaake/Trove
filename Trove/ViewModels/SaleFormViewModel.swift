import Foundation
import Observation

/// Backs the sale sheet — Mark as sold and Edit sale, one component in two
/// modes (plan §5). Hosted from the item detail page and from a Sell Plan
/// row; neither of them writes anything itself, they hand `sale()`'s value
/// to whoever records it.
///
/// Money is held as `Decimal` here rather than the model's `Int` cents, for
/// the reason `ItemFormViewModel` gives: this is the boundary where someone
/// types "1299.00", so the conversion — and its rounding — belongs on this
/// side of it. The price rules mirror that form's purchase price exactly
/// (Q12): required, zero allowed, negative rejected.
@Observable
final class SaleFormViewModel {
    enum ValidationError: Hashable {
        /// Left blank. Distinct from a deliberate zero: giving something away
        /// is a sale of $0, an untouched field is not a sale at all (P1).
        case priceMissing
        case priceNegative
        /// Something was typed that no amount can be read from.
        case priceUnreadable
        /// Later than `now()`. Any past instant is fine, including one before
        /// the purchase date — the app does not second-guess the person's own
        /// data entry (P2).
        case dateInFuture

        fileprivate var field: Field { self == .dateInFuture ? .date : .price }
    }

    /// The fields a Save can refuse, in the form's order.
    enum Field: CaseIterable {
        case price, date
    }

    enum Mode {
        case mark
        case edit
    }

    let mode: Mode

    /// Optional so a sheet with nothing to pre-fill starts blank rather than
    /// showing `0` — the same reason `ItemFormViewModel.purchasePrice` is
    /// optional: a pre-filled zero can't be typed over, the digits append.
    var price: Decimal? {
        get { priceEntry?.amount }
        set { priceEntry = newValue.map(MoneyEntry.amount) }
    }
    /// The price as its field holds it, with text that can't be read.
    var priceEntry: MoneyEntry? {
        didSet { if priceEntry != oldValue { refusals.changed(.price) } }
    }
    var date: Date {
        didSet { if date != oldValue { refusals.changed(.date) } }
    }
    var location: String = ""
    var note: String = ""

    private(set) var validationErrors: Set<ValidationError> = []

    private let refusals: SaveRefusals<Field>
    /// The last Save, if it was refused.
    var refusal: SaveRefusals<Field>.Refusal? { refusals.last }
    /// The fields it refused that haven't been changed since.
    var refusedFields: Set<Field> { refusals.marked }
    /// What it refused, or what the store said.
    var refusalSentence: String? { refusals.sentence }

    /// The item's: what the price is in.
    let currencyCode: String

    private let now: () -> Date

    /// Title and confirm label come from `SaleCopy`, never typed inline, so
    /// the sheet and its tests read the same strings.
    var title: String {
        switch mode {
        case .mark: SaleCopy.sheetTitleMark
        case .edit: SaleCopy.sheetTitleEdit
        }
    }

    var confirmLabel: String {
        switch mode {
        case .mark: SaleCopy.confirmMark
        case .edit: SaleCopy.confirmEdit
        }
    }

    /// The date picker's upper bound. Read from the clock each time rather
    /// than captured at init, so a sheet left open across midnight isn't
    /// stale. The bound is a courtesy; `sale()`'s check is the falsifiable
    /// one (Q12).
    var latestDate: Date { now() }

    /// Seeding, per P1: `.edit` pre-fills from the sale; `.mark` pre-fills the
    /// price from `currentValueCents` when the item has one, blank otherwise,
    /// with today's date and no place or note.
    ///
    /// `.edit` without a sale can't arrive from the app — the sheet only opens
    /// in that mode for an item that is already sold — and falls back to the
    /// `.mark` seed rather than inventing a sale.
    init(
        mode: Mode,
        prefill: Sale?,
        currentValueCents: Int?,
        currencyCode: String = "USD",
        announcer: (any Announcer)? = nil,
        now: @escaping () -> Date = Date.init
    ) {
        self.mode = mode
        self.currencyCode = currencyCode
        refusals = SaveRefusals(announcer: announcer)
        self.now = now
        if case .edit = mode, let prefill {
            date = prefill.date
            price = Money.amount(fromCents: prefill.priceCents)
            location = prefill.location ?? ""
            note = prefill.note ?? ""
        } else {
            date = now()
            price = currentValueCents.map(Money.amount(fromCents:))
        }
    }

    /// Validates; `nil` with `validationErrors` set, else the sale to record.
    /// Location and note are trimmed and blanks nil'd through
    /// `FieldNormalization`, exactly as the item form does it.
    func sale() -> Sale? {
        validationErrors = validate()
        guard validationErrors.isEmpty, let price else {
            refusals.refuse(Set(validationErrors.map(\.field)), saying: fieldsSentence)
            return nil
        }
        refusals.clear()
        return Sale(
            date: date,
            priceCents: Money.cents(from: price),
            location: FieldNormalization.nilIfBlank(location),
            note: FieldNormalization.nilIfBlank(note)
        )
    }

    /// The host's store refused the sale, which stays in the form.
    func storeRefused(because reason: String) {
        refusals.storeRefused(because: reason)
    }

    // MARK: - Private

    /// What is missing or wrong, in one sentence.
    private var fieldsSentence: String {
        var missing: [String] = []
        if validationErrors.contains(.priceMissing) { missing.append("a price") }
        if validationErrors.contains(.priceNegative) { missing.append("a price of zero or more") }
        if validationErrors.contains(.priceUnreadable) { missing.append("a price in numbers only") }
        if validationErrors.contains(.dateInFuture) { missing.append("a date no later than today") }
        return SaveRefusals<Field>.needs(missing) ?? ""
    }

    private func validate() -> Set<ValidationError> {
        var errors: Set<ValidationError> = []
        switch priceEntry {
        case .amount(let price): if price < 0 { errors.insert(.priceNegative) }
        case .unreadable: errors.insert(.priceUnreadable)
        case nil: errors.insert(.priceMissing)
        }
        if !isDateAllowed { errors.insert(.dateInFuture) }
        return errors
    }

    /// P2/Q12: any instant at or before `now()`. Inclusive on purpose — the
    /// sheet opens pre-filled with this very instant, so a strict `<` would
    /// reject the default it hands the person.
    private var isDateAllowed: Bool { date <= latestDate }
}
