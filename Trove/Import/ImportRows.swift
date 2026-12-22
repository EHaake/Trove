import Foundation

/// One cell, read. `empty` covers a blank cell, an N/A, and a column the file
/// does not have — the spec's three ways of saying nothing (021, plan §2).
nonisolated enum Cell<Value: Sendable & Equatable>: Sendable, Equatable {
    case empty, unreadable, value(Value)
}

/// The order a slash date's first two numbers are read in (021, plan §2;
/// spec Decision 6). One order per file: `ImportSchema.slashDateOrder(in:region:)`
/// decides it from the file's own dates, and the phone's region only when
/// the file can't.
nonisolated enum SlashDateOrder: Sendable, Equatable {
    case monthFirst, dayFirst

    /// The phone's region: day-first iff "d" comes before "M" in the locale's
    /// own "yMd" pattern (en_US M/d/y, en_GB dd/MM/y, ja_JP y/M/d → month-first).
    static func regional(for locale: Locale) -> SlashDateOrder {
        let pattern = DateFormatter.dateFormat(fromTemplate: "yMd", options: 0, locale: locale) ?? ""
        guard
            let day = pattern.firstIndex(of: "d"),
            let month = pattern.firstIndex(of: "M")
        else { return .monthFirst }
        return day < month ? .dayFirst : .monthFirst
    }
}

/// Where each known column sits in a file's header (021, plan §3; P1–P3).
/// Columns are found by name, in any order: a header cell is canonicalised —
/// trimmed, one trailing `*` dropped, trimmed again, lowercased — and
/// compared with the lowercased `known` names, which the caller reads from
/// `ExportSchema.itemHeaders` / `wishlistHeaders` and never copies. Trove's
/// own names only: there is no synonym table.
nonisolated struct ImportColumns: Sendable {
    /// Header cells, after shaping.
    let width: Int
    /// Unrecognised names as written (trimmed), in file order — no blanks and
    /// no repeats, a repeat being the same name after canonicalising.
    let unused: [String]
    /// Canonical known name → its cell's index in the header.
    private let positions: [String: Int]
    /// Every known name, canonicalised — what `position(of:)` checks against.
    private let knownKeys: Set<String>

    nonisolated enum HeaderError: Error, Equatable {
        /// This list's required names are missing and every one of the other
        /// list's is present — the file is the other list's export.
        case wrongList
        /// The required names the header lacks, in schema order.
        case missing([String])
        /// A recognised name appears twice; carries the schema's spelling.
        case duplicate(String)
    }

    /// The cell holding `name`, or nil when the file has no such column.
    /// `name` must be one of the `known` names the columns were matched
    /// against — a typo traps in any test that parses.
    func position(of name: String) -> Int? {
        let key = Self.canonical(name)
        precondition(knownKeys.contains(key), "\(name) is not a known column")
        return positions[key]
    }

    /// In order: `.wrongList`, then `.missing` (every missing required name),
    /// then `.duplicate`. An empty header is a header of no cells, so it is
    /// missing every required name. An unrecognised column never refuses the
    /// file; it is listed in `unused`.
    static func match(
        header: [String],
        known: [String],
        required: [String],
        otherRequired: [String]
    ) throws(HeaderError) -> ImportColumns {
        let spellings = Dictionary(known.map { (canonical($0), $0) }, uniquingKeysWith: { first, _ in first })
        var positions: [String: Int] = [:]
        var duplicate: String?
        var unused: [String] = []
        var unusedKeys: Set<String> = []
        var present: Set<String> = []

        for (index, cell) in header.enumerated() {
            let key = canonical(cell)
            present.insert(key)
            if let spelling = spellings[key] {
                if positions[key] == nil {
                    positions[key] = index
                } else if duplicate == nil {
                    duplicate = spelling
                }
            } else if !key.isEmpty, unusedKeys.insert(key).inserted {
                unused.append(FieldNormalization.trimmed(cell))
            }
        }

        let missing = required.filter { positions[canonical($0)] == nil }
        if !missing.isEmpty, otherRequired.allSatisfy({ present.contains(canonical($0)) }) {
            throw .wrongList
        }
        if !missing.isEmpty { throw .missing(missing) }
        if let duplicate { throw .duplicate(duplicate) }

        return ImportColumns(
            width: header.count,
            unused: unused,
            positions: positions,
            knownKeys: Set(spellings.keys)
        )
    }

    /// Trimmed, one trailing `*` dropped, trimmed again, lowercased.
    private static func canonical(_ cell: String) -> String {
        var name = FieldNormalization.trimmed(cell)
        if name.hasSuffix("*") { name.removeLast() }
        return FieldNormalization.trimmed(name).lowercased()
    }
}


/// One items row, read once into cells and decided later (021, plan §4, Q2):
/// `asNew(now:missingColumns:)` applies `012`'s defaults to it; an update
/// reads the same cells and applies none. A column the file does not have
/// reads `empty`, like a blank cell.
nonisolated struct ItemImportRow: Sendable, Equatable {
    let rowNumber: Int
    let troveID: Cell<UUID>
    // Text is never unreadable: blank (by `ImportSchema.isBlank`) or the
    // trimmed text.
    let name, category, purchaseLocation, conditionNotes, serialNumber, notes,
        saleLocation, saleNote: Cell<String>
    let purchasePrice, currentValue, salePrice: Cell<Int>
    let currency: Cell<String>
    let purchaseDate, soldDate: Cell<Date>
    let desireToKeep, reverbProductID, year: Cell<Int>
    let condition: Cell<Condition>
    let bought: Cell<NewOrUsed>

    /// The row as a new item — nil only when the name is empty. Exactly
    /// `012`'s field policy and counts, as its import shipped (the spec's "the
    /// defaults of `012` are for new rows only"): price, date, desire and
    /// condition default and count when empty or unreadable; currency,
    /// current value, Reverb product, year and Bought count only when
    /// unreadable; the sale is the pair rule, counted once; an unreadable
    /// Trove ID counts once (P7). **One difference (spec Decision 17)**: a
    /// default taken because its column is in `missingColumns` is still
    /// taken and is not counted — only `ExportSchema.itemDefaultedColumns`
    /// can appear in `missingColumns`, the required columns having gated the
    /// file. The currency comes from the `Currency` cell and nowhere else.
    func asNew(now: Date, missingColumns: [String]) -> ValidatedRow<ItemExportRecord>? {
        guard case .value(let name) = name else { return nil }

        var defaulted = 0

        // Blank is an ordinary new row; a cell that isn't a code makes one
        // too, and counts (P7).
        let code: UUID?
        switch troveID {
        case .empty: code = nil
        case .value(let parsed): code = parsed
        case .unreadable:
            code = nil
            defaulted += 1
        }

        let price: Int
        if case .value(let parsed) = purchasePrice {
            price = parsed
        } else {
            price = 0
            defaulted += 1
        }

        // Blank currency is the app's own single-currency reality, not a
        // defect worth reporting; a malformed code is.
        let currencyCode: String
        switch currency {
        case .empty: currencyCode = "USD"
        case .value(let code): currencyCode = code
        case .unreadable:
            currencyCode = "USD"
            defaulted += 1
        }

        let date: Date
        if case .value(let parsed) = purchaseDate {
            date = parsed
        } else {
            date = now
            defaulted += 1
        }

        // The empty-cell-≠-zero rule in reverse: blank is "unvalued", a
        // legitimate value, silent. Only an unreadable cell counts.
        let value: Int?
        switch currentValue {
        case .empty: value = nil
        case .value(let parsed): value = parsed
        case .unreadable:
            value = nil
            defaulted += 1
        }

        let desire: Int
        if case .value(let parsed) = desireToKeep {
            desire = parsed
        } else {
            desire = 3
            if !missingColumns.contains(ExportSchema.DefaultedColumn.desireToKeep.rawValue) { defaulted += 1 }
        }

        let grade: Condition
        if case .value(let parsed) = condition {
            grade = parsed
        } else {
            grade = .excellent
            if !missingColumns.contains(ExportSchema.DefaultedColumn.condition.rawValue) { defaulted += 1 }
        }

        // The match and the year: blank is the ordinary "no match" / "no
        // year" answer and stays silent; unreadable is a counted default.
        let productID: Int?
        switch reverbProductID {
        case .empty: productID = nil
        case .value(let parsed): productID = parsed
        case .unreadable:
            productID = nil
            defaulted += 1
        }

        let itemYear: Int?
        switch year {
        case .empty: itemYear = nil
        case .value(let parsed): itemYear = parsed
        case .unreadable:
            itemYear = nil
            defaulted += 1
        }

        // 006, the pair rule (Q6/R3): a sold item iff **both** `Sold Date`
        // and `Sale Price` read. Otherwise the item imports unsold and the
        // whole sale is dropped — counted **once** if any of the four sale
        // cells carried anything, because one dropped sale is one thing lost.
        let sold: (date: Date, cents: Int)?
        if case .value(let parsedDate) = soldDate, case .value(let parsedPrice) = salePrice {
            sold = (parsedDate, parsedPrice)
        } else {
            sold = nil
            let saleEmpty = soldDate == .empty && salePrice == .empty
                && saleLocation == .empty && saleNote == .empty
            if !saleEmpty { defaulted += 1 }
        }

        // 020 (Q6): blank is "not recorded" and silent; unreadable counts.
        let newOrUsed: NewOrUsed?
        switch bought {
        case .empty: newOrUsed = nil
        case .value(let parsed): newOrUsed = parsed
        case .unreadable:
            newOrUsed = nil
            defaulted += 1
        }

        let record = ItemExportRecord(
            name: name,
            categoryPath: category.text ?? "",
            purchasePriceCents: price,
            currencyCode: currencyCode,
            purchaseDate: date,
            purchaseLocation: purchaseLocation.text,
            currentValueCents: value,
            desireToKeep: desire,
            conditionRawValue: grade.rawValue,
            conditionNotes: conditionNotes.text,
            serialNumber: serialNumber.text,
            notes: notes.text,
            reverbProductID: productID,
            year: itemYear,
            soldDate: sold?.date,
            salePriceCents: sold?.cents,
            saleLocation: sold == nil ? nil : saleLocation.text,
            saleNote: sold == nil ? nil : saleNote.text,
            bought: newOrUsed,
            troveID: code,
            firstPhotoID: nil,
            firstPhotoAttribution: nil
        )
        return ValidatedRow(record: record, rowNumber: rowNumber, defaultedFieldCount: defaulted)
    }
}

/// One wishlist row, read once into cells and decided later (021, plan §4,
/// Q4) — `ItemImportRow`'s twin over the wishlist's columns. A column the
/// file does not have reads `empty`, like a blank cell.
nonisolated struct WishlistImportRow: Sendable, Equatable {
    let rowNumber: Int
    let troveID: Cell<UUID>
    // Text is never unreadable: blank (by `ImportSchema.isBlank`) or the
    // trimmed text.
    let name, category, notes: Cell<String>
    let estimatedCost: Cell<Int>
    let currency: Cell<String>
    /// 1...3, the `DesireToOwnLevel` range.
    let desireToOwn, reverbProductID, year: Cell<Int>
    let added: Cell<Date>
    let lookingFor: Cell<NewOrUsed>

    /// The row as a new wish — nil only when the name is empty. Exactly
    /// `012`'s field policy and counts, as its import shipped: cost, desire
    /// and `Added` default and count when empty or unreadable; currency,
    /// Reverb product, year and `Looking For` count only when unreadable; an
    /// unreadable Trove ID counts once (P7). **One difference (spec Decision
    /// 17)**: a default taken because its column is in `missingColumns` is
    /// still taken and is not counted — only
    /// `ExportSchema.wishlistDefaultedColumns` can appear in
    /// `missingColumns`, the required columns having gated the file. The currency comes from the `Currency` cell and nowhere else.
    func asNew(now: Date, missingColumns: [String]) -> ValidatedRow<WishlistExportRecord>? {
        guard case .value(let name) = name else { return nil }

        var defaulted = 0

        // Blank is an ordinary new row; a cell that isn't a code makes one
        // too, and counts (P7).
        let code: UUID?
        switch troveID {
        case .empty: code = nil
        case .value(let parsed): code = parsed
        case .unreadable:
            code = nil
            defaulted += 1
        }

        let cost: Int
        if case .value(let parsed) = estimatedCost {
            cost = parsed
        } else {
            cost = 0
            defaulted += 1
        }

        // As on the items row: blank currency is silent, a malformed code
        // counts.
        let currencyCode: String
        switch currency {
        case .empty: currencyCode = "USD"
        case .value(let code): currencyCode = code
        case .unreadable:
            currencyCode = "USD"
            defaulted += 1
        }

        let desire: Int
        if case .value(let parsed) = desireToOwn {
            desire = parsed
        } else {
            desire = 2
            if !missingColumns.contains(ExportSchema.DefaultedColumn.desireToOwn.rawValue) { defaulted += 1 }
        }

        // `Added` restores the wish's creation date (the spec's field table);
        // the commit assigns it onto `createdAt` after construction.
        let createdAt: Date
        if case .value(let parsed) = added {
            createdAt = parsed
        } else {
            createdAt = now
            if !missingColumns.contains(ExportSchema.DefaultedColumn.added.rawValue) { defaulted += 1 }
        }

        // Blank silent, unreadable counted — as on the items row.
        let productID: Int?
        switch reverbProductID {
        case .empty: productID = nil
        case .value(let parsed): productID = parsed
        case .unreadable:
            productID = nil
            defaulted += 1
        }

        let wantedYear: Int?
        switch year {
        case .empty: wantedYear = nil
        case .value(let parsed): wantedYear = parsed
        case .unreadable:
            wantedYear = nil
            defaulted += 1
        }

        // 020 (Q6): as `Bought` on the items row.
        let newOrUsed: NewOrUsed?
        switch lookingFor {
        case .empty: newOrUsed = nil
        case .value(let parsed): newOrUsed = parsed
        case .unreadable:
            newOrUsed = nil
            defaulted += 1
        }

        let record = WishlistExportRecord(
            name: name,
            categoryPath: category.text ?? "",
            estimatedCostCents: cost,
            currencyCode: currencyCode,
            desireToOwn: desire,
            createdAt: createdAt,
            notes: notes.text,
            reverbProductID: productID,
            year: wantedYear,
            lookingFor: newOrUsed,
            troveID: code,
            firstPhotoID: nil,
            firstPhotoAttribution: nil
        )
        return ValidatedRow(record: record, rowNumber: rowNumber, defaultedFieldCount: defaulted)
    }
}

/// What an update writes onto one item (021, plan §7). A field is non-nil
/// only when it is to be written, so **the type cannot express a clear** —
/// spec Decision 10, held by construction.
nonisolated struct ItemChanges: Sendable, Equatable {
    var name, categoryPath, currencyCode, purchaseLocation, conditionNotes,
        serialNumber, notes, saleLocation, saleNote: String?
    var purchasePriceCents, currentValueCents, desireToKeep, reverbProductID, year,
        salePriceCents: Int?
    var purchaseDate, soldDate: Date?
    var condition: Condition?
    var bought: NewOrUsed?
    /// Cells that couldn't be read, each leaving its field as it was.
    var unreadableCount = 0
    /// The item is owned and the row fills a sale cell: an update never
    /// marks an item sold (criterion 34).
    var hasUnusedSaleCells = false

    /// No field is to be written, whatever was counted.
    var writesNothing: Bool {
        self == ItemChanges(unreadableCount: unreadableCount, hasUnusedSaleCells: hasUnusedSaleCells)
    }
}

/// `ItemChanges`' twin over the wishlist's columns.
nonisolated struct WishlistChanges: Sendable, Equatable {
    var name, categoryPath, currencyCode, notes: String?
    var estimatedCostCents, desireToOwn, reverbProductID, year: Int?
    /// The `Added` column.
    var createdAt: Date?
    var lookingFor: NewOrUsed?
    /// As on `ItemChanges`.
    var unreadableCount = 0

    /// As on `ItemChanges`.
    var writesNothing: Bool {
        self == WishlistChanges(unreadableCount: unreadableCount)
    }
}

extension ItemImportRow {
    /// What this row changes on the item it matched (021, plan §7): each
    /// cell by `CellComparison`'s rule. **Never `asNew`** — its defaults are
    /// for new rows only, and none may reach an existing item (criterion 25).
    ///
    /// `category` is the `Category` cell after the store has canonicalised
    /// its casing, nil when the cell is empty. The Trove ID is not read: a
    /// matched row's is the item's own.
    ///
    /// On a sold item the four sale cells follow the same rule, each on its
    /// own — a correction, so no pair rule. On an owned one a filled sale
    /// cell, readable or not, only sets `hasUnusedSaleCells`.
    nonisolated func changes(
        against current: ItemExportRecord, category: String?, timeZone: TimeZone
    ) -> ItemChanges {
        var comparison = CellComparison(timeZone: timeZone)
        var changes = ItemChanges()
        changes.name = comparison.text(name, against: current.name)
        changes.categoryPath = comparison.text(category.map { .value($0) } ?? .empty, against: current.categoryPath)
        changes.purchasePriceCents = comparison.value(purchasePrice, against: current.purchasePriceCents)
        changes.currencyCode = comparison.value(currency, against: current.currencyCode)
        changes.purchaseDate = comparison.day(purchaseDate, against: current.purchaseDate)
        changes.purchaseLocation = comparison.text(purchaseLocation, against: current.purchaseLocation)
        changes.currentValueCents = comparison.value(currentValue, against: current.currentValueCents)
        changes.desireToKeep = comparison.value(desireToKeep, against: current.desireToKeep)
        changes.condition = comparison.value(condition, against: Condition(rawValue: current.conditionRawValue))
        changes.conditionNotes = comparison.text(conditionNotes, against: current.conditionNotes)
        changes.serialNumber = comparison.text(serialNumber, against: current.serialNumber)
        changes.notes = comparison.text(notes, against: current.notes)
        changes.reverbProductID = comparison.value(reverbProductID, against: current.reverbProductID)
        changes.year = comparison.value(year, against: current.year)
        changes.bought = comparison.value(bought, against: current.bought)

        if current.soldDate != nil {
            changes.soldDate = comparison.day(soldDate, against: current.soldDate)
            changes.salePriceCents = comparison.value(salePrice, against: current.salePriceCents)
            changes.saleLocation = comparison.text(saleLocation, against: current.saleLocation)
            changes.saleNote = comparison.text(saleNote, against: current.saleNote)
        } else {
            changes.hasUnusedSaleCells = soldDate != .empty || salePrice != .empty
                || saleLocation != .empty || saleNote != .empty
        }

        changes.unreadableCount = comparison.unreadableCount
        return changes
    }
}

extension WishlistImportRow {
    /// `ItemImportRow.changes(against:category:timeZone:)`'s twin over the
    /// wishlist's ten fields, `Added` compared by day like any date.
    nonisolated func changes(
        against current: WishlistExportRecord, category: String?, timeZone: TimeZone
    ) -> WishlistChanges {
        var comparison = CellComparison(timeZone: timeZone)
        var changes = WishlistChanges()
        changes.name = comparison.text(name, against: current.name)
        changes.categoryPath = comparison.text(category.map { .value($0) } ?? .empty, against: current.categoryPath)
        changes.estimatedCostCents = comparison.value(estimatedCost, against: current.estimatedCostCents)
        changes.currencyCode = comparison.value(currency, against: current.currencyCode)
        changes.desireToOwn = comparison.value(desireToOwn, against: current.desireToOwn)
        changes.createdAt = comparison.day(added, against: current.createdAt)
        changes.notes = comparison.text(notes, against: current.notes)
        changes.reverbProductID = comparison.value(reverbProductID, against: current.reverbProductID)
        changes.year = comparison.value(year, against: current.year)
        changes.lookingFor = comparison.value(lookingFor, against: current.lookingFor)
        changes.unreadableCount = comparison.unreadableCount
        return changes
    }
}

/// The per-cell update rule (021, plan §7), one row's worth. Each function
/// answers the value to write, or nil to leave the field as it is: `empty`
/// says nothing, `unreadable` says nothing and counts, and a value is
/// written only if it differs from what re-reading the item's own export
/// would give.
private nonisolated struct CellComparison {
    let timeZone: TimeZone
    private(set) var unreadableCount = 0

    init(timeZone: TimeZone) { self.timeZone = timeZone }

    mutating func value<Value: Equatable>(_ cell: Cell<Value>, against current: Value?) -> Value? {
        written(cell, against: current, isSame: ==)
    }

    /// By calendar day, never by instant: a stored date carries a time of
    /// day the file does not, and comparing instants would report every row
    /// of an untouched export as updated.
    mutating func day(_ cell: Cell<Date>, against current: Date?) -> Date? {
        let timeZone = timeZone
        return written(cell, against: current) {
            ExportSchema.day(from: $0, timeZone: timeZone) == ExportSchema.day(from: $1, timeZone: timeZone)
        }
    }

    /// Trimmed, with CRLF and CR read as LF on both sides: a multi-line note
    /// is the cell a spreadsheet's re-save is likeliest to touch without the
    /// person changing it.
    mutating func text(_ cell: Cell<String>, against current: String?) -> String? {
        written(cell, against: current) { Self.comparable($0) == Self.comparable($1) }
    }

    private mutating func written<Value>(
        _ cell: Cell<Value>, against current: Value?, isSame: (Value, Value) -> Bool
    ) -> Value? {
        switch cell {
        case .empty:
            return nil
        case .unreadable:
            unreadableCount += 1
            return nil
        case .value(let value):
            if let current, isSame(value, current) { return nil }
            return value
        }
    }

    private static func comparable(_ text: String) -> String {
        FieldNormalization.trimmed(text)
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
    }
}

/// Which stored row, if any, each file row is about (021, plan §7) — shared
/// by both lists.
nonisolated enum ImportMatching {
    nonisolated enum Outcome: Sendable, Equatable {
        /// A new row, carrying the file's code when it had a readable one.
        case new(keeping: UUID?)
        case update(UUID)
        /// The code is on other rows of the file too; carries their
        /// spreadsheet numbers, in file order.
        case sharedInFile(with: [Int])
        /// More than one stored row carries the code (spec Decision 18).
        case ambiguousInStore
        /// The code is barred; carries the skip reason.
        case refused(String)
    }

    /// One outcome per element of `ids`, in order. `storedCounts` is how many
    /// stored rows carry each code; `refused` maps a code to the skip reason
    /// that bars it — the other list's codes and, on the wishlist, bought
    /// entries' (Decisions 20, 21).
    ///
    /// The order of the tests is the rule: sharing in the file comes before
    /// anything the store holds, and `refused` before any stored match.
    static func outcomes(
        ids: [(rowNumber: Int, troveID: Cell<UUID>)],
        storedCounts: [UUID: Int],
        refused: [UUID: String]
    ) -> [Outcome] {
        var rowNumbers: [UUID: [Int]] = [:]
        for case (let rowNumber, .value(let code)) in ids {
            rowNumbers[code, default: []].append(rowNumber)
        }

        return ids.map { rowNumber, troveID in
            guard case .value(let code) = troveID else { return .new(keeping: nil) }
            // Shared by how many rows carry the code, never by whether their
            // numbers differ.
            var sharing = rowNumbers[code, default: []]
            if sharing.count > 1 {
                if let own = sharing.firstIndex(of: rowNumber) { sharing.remove(at: own) }
                return .sharedInFile(with: sharing)
            }
            if let reason = refused[code] { return .refused(reason) }
            switch storedCounts[code, default: 0] {
            case 0: return .new(keeping: code)
            case 1: return .update(code)
            default: return .ambiguousInStore
            }
        }
    }
}

private extension Cell<String> {
    /// A text cell as the model's optional field: the text, or nil.
    nonisolated var text: String? {
        if case .value(let text) = self { return text }
        return nil
    }
}

/// What reading a file produces (021, plan §4) — rows in file order, the
/// skips, and what the confirmation reports beside them.
nonisolated struct ImportSheet<Row: Sendable>: Sendable {
    let rows: [Row]
    let skipped: [SkippedRow]
    /// Unrecognised header names as written, in file order.
    let unusedColumns: [String]
    /// The spreadsheet numbers of the rows left out as totals rows — neither
    /// rows nor skips.
    let totalsRowNumbers: [Int]
    /// The slash order the phone's region decided, when the file's own
    /// dates could not; nil when they did, or when it holds no slash date.
    let regionDateOrder: SlashDateOrder?
    /// Decision 17: optional columns the file does not have at all whose blank
    /// is a counted default for a new row — `ExportSchema.itemDefaultedColumns`
    /// or `wishlistDefaultedColumns`. Schema names, schema order.
    let missingDefaultColumns: [String]
    /// The rows skipped as wider than the header that have a readable code in
    /// the Trove ID column; the stores count them as sharing it (criterion
    /// 29). Only while the code is still in its own column: Trove ID is the
    /// last one in Trove's layout, so a stray comma anywhere before it moves
    /// the code out, and that row shares nothing.
    var overWideCodes: [(rowNumber: Int, troveID: UUID)] = []
}
