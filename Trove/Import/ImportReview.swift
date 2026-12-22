import Foundation

/// What the person is shown before anything is written (021, plan §14; spec
/// Decision 25): the counts, every item that will be updated with each field's
/// old and new value, and every item that will be added.
///
/// The values are **finished strings**, so two reviews are equal exactly when
/// they would read the same on screen (criterion 52). The stores build one in
/// `plan(for:in:timeZone:now:)`, from the same changes `apply` writes.
nonisolated struct ImportReview: Sendable, Equatable {
    /// One field that will change. `old` is nil when the item has nothing
    /// there — a blank value counts as nothing.
    nonisolated struct Field: Sendable, Equatable {
        /// The CSV column's name: the sheet is what the person edited.
        let label: String
        let old: String?
        let new: String

        /// The whole change as one sentence, for VoiceOver.
        var spoken: String { "\(label): was \(old ?? "empty"), now \(new)" }
    }

    nonisolated struct Update: Sendable, Equatable {
        /// The name the item has now, even when the row renames it.
        let name: String
        let fields: [Field]
    }

    let summary: ImportSummary
    /// In file order. An unchanged row is not here.
    let updates: [Update]
    /// In file order.
    let addedNames: [String]
}

/// Why the review is on screen again after Import was tapped.
nonisolated enum ImportNotice {
    /// The store changed while the review was open, so nothing was written
    /// and the review now shows the new values (R9).
    case collectionChanged
    /// The save failed and was rolled back.
    case saveFailed
}

/// The review in the words the screen draws, a part per section, for either
/// list. An empty part has nothing to say.
nonisolated struct ImportReviewContent: Identifiable {
    /// The list, not the review: a review replaced while its screen is up
    /// must not present a second screen.
    let id: ImportTarget
    let title: String
    let notice: String?
    let counts: [String]
    let updates: [ImportReview.Update]
    /// Names, in file order.
    let added: [String]
    /// A line per skipped row.
    let skipped: [String]
    /// Advice about the rows in `skipped`, not one of them.
    let skippedHint: String?
    let notes: [String]
    /// False when there is nothing to add or update.
    let offersImport: Bool

    init(review: ImportReview, target: ImportTarget, notice: ImportNotice?) {
        id = target
        title = ImportCopy.confirmationTitle(summary: review.summary)
        self.notice = notice.map(ImportCopy.noticeMessage(for:))
        counts = ImportCopy.countLines(summary: review.summary, target: target)
        updates = review.updates
        added = review.addedNames
        skipped = ImportCopy.skippedLines(summary: review.summary)
        skippedHint = ImportCopy.skippedHint(summary: review.summary)
        notes = ImportCopy.noteLines(summary: review.summary)
        offersImport = review.summary.writesAnything
    }
}

extension ItemChanges {
    /// One line per field this change writes, in column order, `current` being
    /// the item as it is now.
    nonisolated func reviewFields(
        replacing current: ItemExportRecord, timeZone: TimeZone, locale: Locale = .current
    ) -> [ImportReview.Field] {
        var list = ReviewFieldList(
            oldCurrency: current.currencyCode, newCurrency: currencyCode ?? current.currencyCode,
            timeZone: timeZone, locale: locale
        )
        list.text("Name", from: current.name, to: name)
        list.text("Category", from: current.categoryPath, to: categoryPath)
        list.money("Purchase Price", from: current.purchasePriceCents, to: purchasePriceCents)
        list.text("Currency", from: current.currencyCode, to: currencyCode)
        list.day("Purchase Date", from: current.purchaseDate, to: purchaseDate)
        list.text("Purchase Location", from: current.purchaseLocation, to: purchaseLocation)
        list.money("Current Value", from: current.currentValueCents, to: currentValueCents)
        list.desire("Desire to Keep", from: current.desireToKeep, to: desireToKeep, outOf: 5)
        list.text("Condition", from: current.conditionRawValue.capitalized, to: condition?.rawValue.capitalized)
        list.text("Condition Notes", from: current.conditionNotes, to: conditionNotes)
        list.text("Serial Number", from: current.serialNumber, to: serialNumber)
        list.text("Notes", from: current.notes, to: notes)
        list.digits("Reverb Product ID", from: current.reverbProductID, to: reverbProductID)
        list.digits("Year", from: current.year, to: year)
        list.day("Sold Date", from: current.soldDate, to: soldDate)
        list.money("Sale Price", from: current.salePriceCents, to: salePriceCents)
        list.text("Sold At", from: current.saleLocation, to: saleLocation)
        list.text("Sale Note", from: current.saleNote, to: saleNote)
        list.text("Bought", from: current.bought.map(NewOrUsedCopy.chip), to: bought.map(NewOrUsedCopy.chip))
        return list.fields
    }
}

extension WishlistChanges {
    /// `ItemChanges.reviewFields(replacing:timeZone:locale:)`'s twin over the
    /// wishlist's columns.
    nonisolated func reviewFields(
        replacing current: WishlistExportRecord, timeZone: TimeZone, locale: Locale = .current
    ) -> [ImportReview.Field] {
        var list = ReviewFieldList(
            oldCurrency: current.currencyCode, newCurrency: currencyCode ?? current.currencyCode,
            timeZone: timeZone, locale: locale
        )
        list.text("Name", from: current.name, to: name)
        list.text("Category", from: current.categoryPath, to: categoryPath)
        list.money("Estimated Cost", from: current.estimatedCostCents, to: estimatedCostCents)
        list.text("Currency", from: current.currencyCode, to: currencyCode)
        list.desire("Desire to Own", from: current.desireToOwn, to: desireToOwn, outOf: 3)
        list.day("Added", from: current.createdAt, to: createdAt)
        list.text("Notes", from: current.notes, to: notes)
        list.digits("Reverb Product ID", from: current.reverbProductID, to: reverbProductID)
        list.digits("Year", from: current.year, to: year)
        list.text(
            "Looking For", from: current.lookingFor.map(NewOrUsedCopy.chip), to: lookingFor.map(NewOrUsedCopy.chip)
        )
        return list.fields
    }
}

/// How each kind of value is worded on the review (021, plan §14) — one row's
/// worth, shared by both lists. Every function adds a line only when `new` is
/// non-nil, a nil change meaning the field is left as it is.
private nonisolated struct ReviewFieldList {
    private(set) var fields: [ImportReview.Field] = []
    /// The item's currency now and once the row is applied: each amount is
    /// shown in its own side's.
    private let oldCurrency, newCurrency: String
    private let dayStyle: Date.FormatStyle

    init(oldCurrency: String, newCurrency: String, timeZone: TimeZone, locale: Locale) {
        self.oldCurrency = oldCurrency
        self.newCurrency = newCurrency
        dayStyle = Date.FormatStyle(date: .abbreviated, time: .omitted, locale: locale, timeZone: timeZone)
    }

    /// Whole, as stored: neither trimmed nor shortened.
    mutating func text(_ label: String, from old: String?, to new: String?) {
        guard let new else { return }
        let hasOld = old.map { !FieldNormalization.trimmed($0).isEmpty } ?? false
        fields.append(ImportReview.Field(label: label, old: hasOld ? old : nil, new: new))
    }

    mutating func money(_ label: String, from old: Int?, to new: Int?) {
        text(
            label,
            from: old?.formattedAsExactCurrency(currencyCode: oldCurrency),
            to: new?.formattedAsExactCurrency(currencyCode: newCurrency)
        )
    }

    mutating func day(_ label: String, from old: Date?, to new: Date?) {
        text(label, from: old?.formatted(dayStyle), to: new?.formatted(dayStyle))
    }

    mutating func desire(_ label: String, from old: Int, to new: Int?, outOf scale: Int) {
        text(label, from: "\(old) of \(scale)", to: new.map { "\($0) of \(scale)" })
    }

    /// No grouping: a product number and a year are not amounts.
    mutating func digits(_ label: String, from old: Int?, to new: Int?) {
        text(label, from: old.map { String($0) }, to: new.map { String($0) })
    }
}
