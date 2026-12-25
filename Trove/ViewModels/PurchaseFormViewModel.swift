import Foundation
import Observation

/// Backs the purchase sheet — Mark as bought (plan §5). One mode, unlike
/// `SaleFormViewModel`: a wanted entry is bought once and there is nothing to
/// go back and edit. Hosted from the wishlist, the wanted-entry page and the
/// Sell Plan; none of them writes anything itself, they hand `purchase()`'s
/// value to `WishlistPurchaseStore`.
///
/// Money is held as `Decimal` here rather than the model's `Int` cents, for
/// the reason `SaleFormViewModel` gives: this is the boundary where someone
/// types "2399.00", so the conversion — and its rounding — belongs on this
/// side of it. The price rules mirror the sale sheet exactly: required, zero
/// allowed, negative rejected.
@Observable
final class PurchaseFormViewModel {
    /// Q9: no date case. The field this sheet fills is `Item.purchaseDate`,
    /// whose own editor — `ItemFormView`'s "Date bought" — takes any date at
    /// all, and a sheet that refuses what the Edit screen accepts is one rule
    /// with two answers. A deliberate divergence from the sale sheet's
    /// `dateInFuture`, not an oversight.
    enum ValidationError: Hashable {
        /// Left blank. Distinct from a deliberate zero: a gift is a purchase
        /// of $0, an untouched field is not a purchase at all.
        case priceMissing
        case priceNegative
        /// Something was typed that no amount can be read from.
        case priceUnreadable
    }

    /// The one field a Save can refuse.
    enum Field: CaseIterable {
        case price
    }

    /// Optional so a wanted entry with no estimate starts blank rather than
    /// showing `0` — the `006` P1 rule: a pre-filled zero can't be typed over,
    /// the digits append.
    var price: Decimal? {
        get { priceEntry?.amount }
        set { priceEntry = newValue.map(MoneyEntry.amount) }
    }
    /// The price as its field holds it, with text that can't be read.
    var priceEntry: MoneyEntry? {
        didSet { if priceEntry != oldValue { refusals.changed(.price) } }
    }
    var date: Date
    var location: String = ""
    /// `Item`'s own default, so a bought entry lands with the same value a new
    /// item defaults to.
    var condition: Condition = .excellent
    /// 020 (P6): seeded from the wanted entry's "looking for" preference, and
    /// the person's to change or clear before saving. nil is "not recorded".
    var bought: NewOrUsed?

    private(set) var validationErrors: Set<ValidationError> = []

    private let refusals: SaveRefusals<Field>
    /// The last Save, if it was refused.
    var refusal: SaveRefusals<Field>.Refusal? { refusals.last }
    /// The fields it refused that haven't been changed since.
    var refusedFields: Set<Field> { refusals.marked }
    /// What it refused, or what the store said.
    var refusalSentence: String? { refusals.sentence }

    /// The wanted entry's: what the price is in.
    let currencyCode: String

    private let estimatedCostCents: Int

    /// The confirm label comes from `PurchaseCopy`, never typed inline, so the
    /// sheet and its tests read the same string. There is no `title` beside
    /// it: T012a removed the sheet's navigation title (the person's decision —
    /// it truncated to "Mark as bo…" beside a confirm button saying the same
    /// words), and a get-only property nothing reads is a wire waiting to be
    /// plugged back in.
    var confirmLabel: String { PurchaseCopy.confirm }

    /// The spec's one line of copy under the price, or nothing (Q7). Computed
    /// rather than stored, so it reads the *typed* price on every body
    /// evaluation and tracks the field live; with the field blank it compares
    /// 0 against the estimate, which is a real "less than you estimated"
    /// reading and the one the spec's under-case describes. Text that can't be
    /// read is no price to compare.
    var comparisonLine: String? {
        if case .unreadable = priceEntry { return nil }
        return PurchaseCopy.comparison(
            paidCents: price.map(Money.cents(from:)) ?? 0,
            estimatedCostCents: estimatedCostCents,
            currencyCode: currencyCode
        )
    }

    /// Seeding, per Q10: the price pre-fills from the entry's estimated cost
    /// when there is one and stays blank otherwise — `estimatedCostCents` is a
    /// non-optional `Int` whose 0 means "none" (Q7), and a pre-filled 0 cannot
    /// be typed over. Today's date, no place, and the default condition.
    ///
    /// 020 (P6, Q8): `bought` starts at the entry's preference. `lookingFor`
    /// is required rather than defaulted, so no host can seed the sheet
    /// without deciding what it passes.
    init(
        estimatedCostCents: Int,
        lookingFor: NewOrUsed?,
        currencyCode: String = "USD",
        announcer: (any Announcer)? = nil,
        now: @escaping () -> Date = Date.init
    ) {
        self.estimatedCostCents = estimatedCostCents
        self.currencyCode = currencyCode
        refusals = SaveRefusals(announcer: announcer)
        date = now()
        bought = lookingFor
        price = estimatedCostCents == 0 ? nil : Money.amount(fromCents: estimatedCostCents)
    }

    /// Validates; `nil` with `validationErrors` set, else the purchase to
    /// record. The place is trimmed and blanks nil'd through
    /// `FieldNormalization`, exactly as the sale sheet does it.
    func purchase() -> Purchase? {
        validationErrors = validate()
        guard validationErrors.isEmpty, let price else {
            refusals.refuse([.price], saying: fieldsSentence)
            return nil
        }
        refusals.clear()
        return Purchase(
            date: date,
            priceCents: Money.cents(from: price),
            location: FieldNormalization.nilIfBlank(location),
            condition: condition,
            bought: bought
        )
    }

    /// The host's store refused the purchase, which stays in the form. The
    /// message is `PurchaseCopy`'s, a plain sentence already.
    func storeRefused(saying message: String) {
        refusals.refuse(saying: message)
    }

    // MARK: - Private

    /// What is missing or wrong, in one sentence.
    private var fieldsSentence: String {
        var missing: [String] = []
        if validationErrors.contains(.priceMissing) { missing.append("a price") }
        if validationErrors.contains(.priceNegative) { missing.append("a price of zero or more") }
        if validationErrors.contains(.priceUnreadable) { missing.append("a price in numbers only") }
        return SaveRefusals<Field>.needs(missing) ?? ""
    }

    private func validate() -> Set<ValidationError> {
        var errors: Set<ValidationError> = []
        switch priceEntry {
        case .amount(let price): if price < 0 { errors.insert(.priceNegative) }
        case .unreadable: errors.insert(.priceUnreadable)
        case nil: errors.insert(.priceMissing)
        }
        return errors
    }
}
