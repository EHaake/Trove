import Foundation
import SwiftData

/// The canonical export schema — the single source `012-data-import` will
/// parse against. Headers, column order, and serialization rules are pinned
/// in `specs/011-data-export/plan.md`'s "The canonical CSV schema" section
/// and implemented here, nowhere else.
///
/// Everything in this file is explicitly `nonisolated`: the project-wide
/// MainActor default would otherwise capture these types, and export
/// generation must run off the main actor (plan.md's Concurrency section).

/// One owned item, snapshotted into plain `Sendable` values at export time.
/// `@Model` objects are non-`Sendable` and never cross the isolation
/// boundary; this does.
nonisolated struct ItemExportRecord: Sendable {
    let name: String
    let categoryPath: String
    let purchasePriceCents: Int
    let currencyCode: String
    let purchaseDate: Date
    let purchaseLocation: String?
    let currentValueCents: Int?
    let desireToKeep: Int
    /// 020: `Item.condition.rawValue` — `"very good"` for Very Good — and
    /// **not** `Item.conditionRawValue`, which stores Very Good as `"good"`
    /// beside a refinement (020 plan Q2). The CSV and the PDF read the grade
    /// from here, so do not "fix" the snapshot back to the stored field.
    let conditionRawValue: String
    let conditionNotes: String?
    let serialNumber: String?
    let notes: String?
    /// 002: the match and the year — carried by the CSV (P17, Decision
    /// 29) so a re-import restores them; `nil` on an unmatched or
    /// year-less item, and always `nil` from a file written before the
    /// columns existed. Not presented by the PDF.
    let reverbProductID: Int?
    let year: Int?
    /// 006: the sale, as the four appended columns carry it (plan §7) — all
    /// four `nil` on an owned item, all four filled on a sold one. The pair
    /// is the sale: `Item.sale` assembles it on the way out and the import
    /// pair rule (Q6) refuses a date without a price on the way back, so a
    /// record carrying one half and not the other is not a state this app's
    /// writers produce.
    let soldDate: Date?
    let salePriceCents: Int?
    let saleLocation: String?
    let saleNote: String?
    /// 020: bought new or used — the appended `Bought` column (plan §8).
    /// `var … = nil`, not `let`, so the record fixtures that predate the
    /// column compile unchanged (Q8); both production builders — `init(item:)`
    /// and `ItemImportRow.asNew` — pass it explicitly, and the round trip
    /// through the commit catches either one dropping it.
    var bought: NewOrUsed? = nil
    /// 021: the row's identity — `Item.id`, the appended `Trove ID` column.
    /// `var … = nil` for the reason `bought` gives (Q10). Nil only on a row
    /// read from a file that carried no code. Not presented by the PDF.
    var troveID: UUID? = nil

    /// The display-order first photo, chosen at snapshot time on the main
    /// actor (plan.md: `PhotoSelection.inDisplayOrder` is the one definition
    /// of photo order). Only the identifier crosses to the background.
    ///
    /// Always `nil` on a record built by `012`'s import pipeline — CSV
    /// carries no photo representation, so a record is not proof of a live
    /// snapshot. Export-side code may rely on the *shape*, never on the
    /// field being populated.
    let firstPhotoID: PersistentIdentifier?

    /// 005: the leading photo's author and licence, when that photo is a
    /// fetched stock photo — what the PDF's credit line is composed from
    /// (spec criterion 8, plan §7). Nil when the leading photo is the
    /// person's own, which is what keeps a credit off an owned photo (guard
    /// G11), and nil on an import-built record exactly like `firstPhotoID`.
    /// `StockPhotoAttribution` is itself a `Sendable` value, so the record
    /// stays a plain snapshot; `Photo.attribution` has already applied the
    /// missing-author fallback by the time it lands here.
    let firstPhotoAttribution: StockPhotoAttribution?
}

/// One wanted item, same snapshot rules as `ItemExportRecord`.
nonisolated struct WishlistExportRecord: Sendable {
    let name: String
    let categoryPath: String
    let estimatedCostCents: Int
    let currencyCode: String
    let desireToOwn: Int
    let createdAt: Date
    let notes: String?
    /// As on `ItemExportRecord` (002).
    let reverbProductID: Int?
    let year: Int?
    /// 020: which the person is looking for — the appended `Looking For`
    /// column. `var … = nil` for the reason `ItemExportRecord.bought` gives.
    var lookingFor: NewOrUsed? = nil
    /// As on `ItemExportRecord` (021): `WishlistItem.id`.
    var troveID: UUID? = nil
    let firstPhotoID: PersistentIdentifier?
    /// As on `ItemExportRecord` (005).
    let firstPhotoAttribution: StockPhotoAttribution?
}

/// The PDF cover page's figures, computed by the view model with its own
/// arithmetic — which is how criterion 8 ("cover figures match the app's")
/// holds by construction rather than by re-derivation.
nonisolated struct CoverSummary: Sendable {
    let title: String
    /// The active filter, in the same words the chips use — "All items",
    /// "Category: Guitars".
    let coverageLabel: String
    let generatedAt: Date
    let itemCount: Int
    let totals: Totals

    nonisolated enum Totals: Sendable {
        /// The unvalued count keeps the value figure an honest floor, the
        /// same rule the list header and dashboard follow.
        case items(currentValueCents: Int, paidCents: Int, unvaluedCount: Int)
        /// 014 P14: the sold document's three figures — what the sales
        /// brought in, what those items cost, and the realised gain or loss
        /// between them. No floor: every sold item has a price, so there is
        /// nothing un-valued to caveat.
        case sold(proceedsCents: Int, paidCents: Int, realisedDeltaCents: Int)
        case wishlist(estimatedCostCents: Int)
    }
}

/// What `CSVWriter` writes: a header row and data rows, already serialized.
nonisolated struct CSVTable: Sendable {
    let headers: [String]
    let rows: [[String]]
}

/// One label/value pair in a PDF entry's field grid.
nonisolated struct PDFField: Sendable {
    let label: String
    let value: String
    /// Money, dates, and serials draw in the mono face — the same per-row
    /// distinction the detail screens make.
    let isMono: Bool

    init(label: String, value: String, isMono: Bool = false) {
        self.label = label
        self.value = value
        self.isMono = isMono
    }
}

/// One item's entry in the PDF collection document.
nonisolated struct PDFEntry: Sendable {
    let eyebrow: String
    let name: String
    let fields: [PDFField]
    let notes: String?
    let photoID: PersistentIdentifier?
    /// 005: the plain-text credit for `photoID`'s image — set only when that
    /// photo is a fetched stock photo, nil for the person's own (guard G11).
    /// The composer draws it beneath the photo box; a credit is never drawn
    /// without its image (spec P4).
    let photoCredit: String?
}

/// Everything `PDFComposer` needs to render one document.
nonisolated struct PDFDocumentModel: Sendable {
    let cover: CoverSummary
    let entries: [PDFEntry]
}

extension ItemExportRecord {
    /// Snapshots a live item into the `Sendable` record that crosses to
    /// generation. `@MainActor` explicitly: the record type is `nonisolated`,
    /// but this initializer reads MainActor-isolated model properties — it
    /// runs at snapshot time on the main actor (plan.md's Architecture
    /// section), which is also where the first photo must be chosen, via the
    /// one definition of photo display order.
    ///
    /// `includingPhoto: false` is the import's comparison snapshot (021, Q5):
    /// both photo fields are nil and `item.photos` is **not read**, so
    /// matching a whole file faults no photo relationship.
    @MainActor
    init(item: Item, includingPhoto: Bool = true) {
        // One read of the display order, so the identifier and the credit
        // can never describe two different photos.
        let leadingPhoto = includingPhoto ? PhotoSelection.inDisplayOrder(item.photos ?? []).first : nil
        // One read of the pair, for the same reason: the four cells must
        // describe one sale or none.
        let sale = item.sale
        self.init(
            name: item.name,
            categoryPath: item.categoryPath,
            purchasePriceCents: item.purchasePriceCents,
            currencyCode: item.currencyCode,
            purchaseDate: item.purchaseDate,
            purchaseLocation: item.purchaseLocation,
            currentValueCents: item.currentValueCents,
            desireToKeep: item.desireToKeep,
            conditionRawValue: item.condition.rawValue,
            conditionNotes: item.conditionNotes,
            serialNumber: item.serialNumber,
            notes: item.notes,
            reverbProductID: item.reverbProductID,
            year: item.year,
            soldDate: sale?.date,
            salePriceCents: sale?.priceCents,
            saleLocation: sale?.location,
            saleNote: sale?.note,
            bought: item.bought,
            troveID: item.id,
            firstPhotoID: leadingPhoto?.persistentModelID,
            firstPhotoAttribution: leadingPhoto?.attribution
        )
    }
}

extension WishlistExportRecord {
    /// See `ItemExportRecord.init(item:includingPhoto:)` — same snapshot
    /// rules, wishlist fields.
    @MainActor
    init(item: WishlistItem, includingPhoto: Bool = true) {
        let leadingPhoto = includingPhoto ? PhotoSelection.inDisplayOrder(item.photos ?? []).first : nil
        self.init(
            name: item.name,
            categoryPath: item.categoryPath,
            estimatedCostCents: item.estimatedCostCents,
            currencyCode: item.currencyCode,
            desireToOwn: item.desireToOwn,
            createdAt: item.createdAt,
            notes: item.notes,
            reverbProductID: item.reverbProductID,
            year: item.year,
            lookingFor: item.lookingFor,
            troveID: item.id,
            firstPhotoID: leadingPhoto?.persistentModelID,
            firstPhotoAttribution: leadingPhoto?.attribution
        )
    }
}

extension PDFEntry {
    /// The item entry's field grid. Same field *set* as the CSV (plan.md's
    /// rule) — less the Reverb product identifier, the year and the Trove ID,
    /// keys the CSV carries so a re-import restores the match, the narrowing
    /// and the row's identity, not fields the person reads (002, plan §7;
    /// 021, criterion 21; the fetched market figures are in neither
    /// document) — presented in the detail screen's own
    /// vocabulary and formats — "Worth now", "Bought from", whole-dollar
    /// money, "Not yet valued" for the unvalued case — because the PDF is
    /// presentation where the CSV is data. Empty optionals are skipped,
    /// exactly as the detail screen filters its empty rows.
    nonisolated init(record: ItemExportRecord, timeZone: TimeZone = .current) {
        // 014 P14: on a sold record the sale leads the grid — prepended, not
        // appended, because Decision 6 puts the mark directly under the name
        // and the entry reads in the sold page's order. Nothing here on an
        // owned record. The price is unwrapped alongside the date because the
        // pair *is* the sale (`Item.sale`, and 012's import gate); a record
        // carrying one half and not the other is not a state this app writes.
        var fields: [PDFField] = []
        if let soldDate = record.soldDate, let salePriceCents = record.salePriceCents {
            fields.append(PDFField(
                label: "Sold",
                value: ExportSchema.day(from: soldDate, timeZone: timeZone),
                isMono: true
            ))
            fields.append(PDFField(
                label: "Sold for",
                value: salePriceCents.formattedAsWholeCurrency(currencyCode: record.currencyCode),
                isMono: true
            ))
            if let saleLocation = record.saleLocation, !saleLocation.isEmpty {
                fields.append(PDFField(label: "Sold at", value: saleLocation))
            }
            fields.append(PDFField(
                label: "Outcome",
                value: SaleCopy.rowOutcome(
                    deltaCents: SaleOutcome(
                        salePriceCents: salePriceCents,
                        purchasePriceCents: record.purchasePriceCents
                    ).deltaCents
                )
            ))
            if let saleNote = record.saleNote, !saleNote.isEmpty {
                fields.append(PDFField(label: "Sale note", value: saleNote))
            }
        }

        fields += [
            PDFField(
                label: "Paid",
                value: record.purchasePriceCents.formattedAsWholeCurrency(currencyCode: record.currencyCode),
                isMono: true
            ),
            PDFField(
                label: "Worth now",
                value: record.currentValueCents
                    .map { $0.formattedAsWholeCurrency(currencyCode: record.currencyCode) }
                    ?? "Not yet valued",
                isMono: record.currentValueCents != nil
            ),
            PDFField(label: "Currency", value: record.currencyCode, isMono: true),
            // 020 R6: the one date field's label carries new/used — the same
            // function the item page's date row uses, so page and PDF cannot
            // drift; no second "Bought" field.
            PDFField(
                label: NewOrUsedCopy.detailDateRowLabel(bought: record.bought),
                value: ExportSchema.day(from: record.purchaseDate, timeZone: timeZone),
                isMono: true
            ),
        ]
        if let location = record.purchaseLocation, !location.isEmpty {
            fields.append(PDFField(label: "Bought from", value: location))
        }
        fields.append(PDFField(label: "Desire to keep", value: "\(record.desireToKeep) / 5", isMono: true))
        fields.append(PDFField(label: "Condition", value: record.conditionRawValue.capitalized))
        if let conditionNotes = record.conditionNotes, !conditionNotes.isEmpty {
            fields.append(PDFField(label: "Condition notes", value: conditionNotes))
        }
        if let serial = record.serialNumber, !serial.isEmpty {
            fields.append(PDFField(label: "Serial number", value: serial, isMono: true))
        }

        self.init(
            eyebrow: record.categoryPath.split(separator: "/").joined(separator: " · "),
            name: record.name,
            fields: fields,
            notes: (record.notes?.isEmpty == false) ? record.notes : nil,
            photoID: record.firstPhotoID,
            photoCredit: Self.credit(for: record.firstPhotoAttribution)
        )
    }

    /// See `init(record: ItemExportRecord, ...)` — wishlist vocabulary, and
    /// the same carve-out: no Reverb identifier, no year, no Trove ID, no
    /// market figure.
    nonisolated init(record: WishlistExportRecord, timeZone: TimeZone = .current) {
        var fields: [PDFField] = [
            PDFField(
                label: "Estimated cost",
                value: record.estimatedCostCents.formattedAsWholeCurrency(currencyCode: record.currencyCode),
                isMono: true
            ),
            PDFField(label: "Currency", value: record.currencyCode, isMono: true),
            PDFField(label: "Desire to own", value: "\(record.desireToOwn) / 3", isMono: true),
        ]
        // 020: omitted when not recorded, as empty condition notes are.
        if let lookingFor = record.lookingFor {
            fields.append(PDFField(label: NewOrUsedCopy.lookingForLabel, value: NewOrUsedCopy.chip(lookingFor)))
        }
        fields.append(PDFField(
            label: "Added",
            value: ExportSchema.day(from: record.createdAt, timeZone: timeZone),
            isMono: true
        ))

        self.init(
            eyebrow: record.categoryPath.split(separator: "/").joined(separator: " · "),
            name: record.name,
            fields: fields,
            notes: (record.notes?.isEmpty == false) ? record.notes : nil,
            photoID: record.firstPhotoID,
            photoCredit: Self.credit(for: record.firstPhotoAttribution)
        )
    }

    /// The leading photo's credit, in `StockPhotoCopy`'s one wording — nil
    /// unless the snapshot carries a fetched photo's attribution, which is
    /// the whole of the "credit only on a stock photo" rule (guard G11).
    nonisolated private static func credit(for attribution: StockPhotoAttribution?) -> String? {
        attribution.map {
            StockPhotoCopy.credit(author: $0.author, licenseName: $0.licenseName)
        }
    }
}

nonisolated enum ExportSchema {
    /// The items CSV's column names, in order — what import matches a file's
    /// header against, by name (021). Reordering or renaming is a schema
    /// change, made here and in plan.md together or not at all. The header a
    /// file is *written* with is `itemHeaderRow`, which stars the required
    /// names.
    ///
    /// **Append-only** (002, Q16): a column may be added at the end and
    /// never renamed, reordered or removed. A rename or a removal would stop
    /// a file written by an older Trove from importing whole; the order no
    /// longer matters to the reader (021, Q6), and is still kept because
    /// these files are read by eye, beside older ones. `Reverb Product ID`
    /// and `Year` are 002's two appended columns; `Sold Date`, `Sale Price`,
    /// `Sold At` and `Sale Note` are 006's four, appended the same way,
    /// `Bought` is 020's one, and `Trove ID` is 021's.
    static let itemHeaders = [
        "Name", "Category", "Purchase Price", "Currency", "Purchase Date",
        "Purchase Location", "Current Value", "Desire to Keep", "Condition",
        "Condition Notes", "Serial Number", "Notes", "Reverb Product ID",
        "Year", "Sold Date", "Sale Price", "Sold At", "Sale Note", "Bought",
        troveIDHeader,
    ]

    /// `Looking For` — capital F, unlike the form's "Looking for" label — is
    /// 020's appended column; a header is a column name, not copy. `Trove ID`
    /// is 021's.
    static let wishlistHeaders = [
        "Name", "Category", "Estimated Cost", "Currency", "Desire to Own",
        "Added", "Notes", "Reverb Product ID", "Year", "Looking For",
        troveIDHeader,
    ]

    /// 021: the columns an import cannot do without (plan §3, §6) — declared
    /// once, here, because the reader's "missing" check and the starred
    /// header row are both read from these lists.
    static let itemRequiredHeaders = ["Name", "Purchase Price", "Purchase Date"]

    /// See `itemRequiredHeaders` — the wishlist's two.
    static let wishlistRequiredHeaders = ["Name", "Estimated Cost"]

    /// The header as a file is written with it (021, plan §6; P2): the names,
    /// with `" *"` after each required one. The reader drops the star.
    static func headerRow(_ headers: [String], required: [String]) -> [String] {
        headers.map { required.contains($0) ? "\($0) *" : $0 }
    }

    /// What every items CSV and the items template start with.
    static let itemHeaderRow = headerRow(itemHeaders, required: itemRequiredHeaders)

    /// See `itemHeaderRow` — the wishlist's.
    static let wishlistHeaderRow = headerRow(wishlistHeaders, required: wishlistRequiredHeaders)

    /// 021 (spec Decision 17, plan R7): the optional columns whose absence
    /// the import review names in a line of its own, rather than counting
    /// the default each new row takes. Declared once, here, beside the
    /// required lists, because the sheet readers' missing check, a new
    /// row's count and the import review's line are all read from it — and
    /// an enum, so the line's `switch` is exhaustive over it.
    nonisolated enum DefaultedColumn: String, Sendable {
        case desireToKeep = "Desire to Keep"
        case condition = "Condition"
        case desireToOwn = "Desire to Own"
        case added = "Added"
    }

    /// The items file's two, in schema order.
    static let itemDefaultedColumns: [DefaultedColumn] = [.desireToKeep, .condition]

    /// See `itemDefaultedColumns` — the wishlist's two.
    static let wishlistDefaultedColumns: [DefaultedColumn] = [.desireToOwn, .added]

    /// 021: the column that carries a row's identity, last on both lists.
    static let troveIDHeader = "Trove ID"

    /// Money as the schema writes it: plain decimal, always two places, dot
    /// separator, no symbol, no grouping. Pure integer arithmetic — no locale
    /// API exists anywhere in this path, which is what carries criterion 7.
    /// Display formatting lives in `Int+Currency.swift` and is a deliberately
    /// separate concern; the two must be allowed to diverge (plan.md's
    /// "Money and date serialization").
    static func money(cents: Int) -> String {
        let sign = cents < 0 ? "-" : ""
        let magnitude = abs(cents)
        return "\(sign)\(magnitude / 100).\(String(format: "%02d", magnitude % 100))"
    }

    /// A date as the schema writes it: the calendar day, `yyyy-MM-dd`, in
    /// the given time zone — the device's by default, which is the day the
    /// detail screen shows (spec.md's amended CSV date rule; the timezone
    /// caveat lives with the schema section in plan.md).
    ///
    /// The calendar is **always proleptic Gregorian, built here** — the API
    /// deliberately takes only a `TimeZone`, so the user's preferred-calendar
    /// setting cannot leak in (T019/B1: the first implementation defaulted
    /// to `Calendar.current`, which follows that setting — a device set to
    /// the Buddhist calendar would have written year 2569 into a canonical
    /// file and its filenames). Identifier-independence is structural, the
    /// same way integer math makes the money path locale-free.
    static func day(from date: Date, timeZone: TimeZone = .current) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        // The three requested components are always present for a valid Date.
        return String(format: "%04d-%02d-%02d", parts.year!, parts.month!, parts.day!)
    }

    /// One CSV row, columns exactly per `itemHeaders`. Nil fields are empty
    /// cells — and for `Current Value` the emptiness means something: unvalued
    /// is not worthless, the same distinction the model and dashboard draw.
    static func row(from record: ItemExportRecord, timeZone: TimeZone = .current) -> [String] {
        [
            record.name,
            record.categoryPath,
            money(cents: record.purchasePriceCents),
            record.currencyCode,
            day(from: record.purchaseDate, timeZone: timeZone),
            record.purchaseLocation ?? "",
            record.currentValueCents.map { money(cents: $0) } ?? "",
            String(record.desireToKeep),
            record.conditionRawValue,
            record.conditionNotes ?? "",
            record.serialNumber ?? "",
            record.notes ?? "",
            record.reverbProductID.map(String.init) ?? "",
            record.year.map(String.init) ?? "",
            // 006: blank on an owned item, the sale's four values on a sold
            // one — a blank Sold Date means "still owned", the same way a
            // blank Current Value means "unvalued" rather than worthless.
            record.soldDate.map { day(from: $0, timeZone: timeZone) } ?? "",
            record.salePriceCents.map { money(cents: $0) } ?? "",
            record.saleLocation ?? "",
            record.saleNote ?? "",
            // 020: `new`, `used`, or blank for not recorded — never a guess.
            record.bought?.rawValue ?? "",
            // 021: the code that lets an import find this item again.
            record.troveID?.uuidString ?? "",
        ]
    }

    /// One CSV row, columns exactly per `wishlistHeaders`.
    static func row(from record: WishlistExportRecord, timeZone: TimeZone = .current) -> [String] {
        [
            record.name,
            record.categoryPath,
            money(cents: record.estimatedCostCents),
            record.currencyCode,
            String(record.desireToOwn),
            day(from: record.createdAt, timeZone: timeZone),
            record.notes ?? "",
            record.reverbProductID.map(String.init) ?? "",
            record.year.map(String.init) ?? "",
            // 020: as `Bought` on the items row.
            record.lookingFor?.rawValue ?? "",
            // 021: as `Trove ID` on the items row.
            record.troveID?.uuidString ?? "",
        ]
    }

    static func itemsTable(
        _ records: [ItemExportRecord],
        timeZone: TimeZone = .current
    ) -> CSVTable {
        CSVTable(headers: itemHeaderRow, rows: records.map { row(from: $0, timeZone: timeZone) })
    }

    static func wishlistTable(
        _ records: [WishlistExportRecord],
        timeZone: TimeZone = .current
    ) -> CSVTable {
        CSVTable(headers: wishlistHeaderRow, rows: records.map { row(from: $0, timeZone: timeZone) })
    }
}
