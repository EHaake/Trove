import Foundation
import SwiftData

/// What an import will do, counted before anything is written — the
/// review's counts, skipped rows and notes read from here (021, plan §5). Pure
/// data; the stores below fill it in `plan(for:in:timeZone:now:)`, and `ImportCopy`
/// words it.
nonisolated struct ImportSummary: Sendable, Equatable {
    var added = 0, updated = 0, unchanged = 0
    /// Every row left out, the sheet's and the store's, in row order.
    var skipped: [SkippedRow] = []
    /// Counted defaults on the rows that will be added.
    var defaultedOnNew = 0
    /// Unreadable cells on every row that matched an item — updated or unchanged.
    var unreadableOnUpdates = 0
    var unusedColumns: [String] = []
    var totalsRows: [Int] = []
    var unusedSaleRows = 0
    var regionDateOrder: SlashDateOrder? = nil
    var missingDefaultColumns: [String] = []
    /// Decision 19: rows that will be added **keeping a code from the file** —
    /// a subset of `added`. Never includes a matched row, a row with no code,
    /// or a kept-code row that was skipped.
    var keptCodeAdds = 0
    var writesAnything: Bool { added + updated > 0 }
}

typealias ItemsImportSheet = ImportSheet<ItemImportRow>
typealias WishlistImportSheet = ImportSheet<WishlistImportRow>

/// The one writer of an items import (021, plan §8, Q11) — `ItemSaleStore`'s
/// shape. `plan` reads the store and writes nothing; `apply` writes the plan
/// into the caller's context, and **callers save**, rolling back on a throw.
///
/// MainActor by the project default: it writes through the caller's
/// `ModelContext`.
enum ItemImportStore {
    struct Plan {
        /// `categoryPath` is the row's, in the casing the import settled on —
        /// what `apply` writes, never the record's own as typed.
        let adds: [(row: ValidatedRow<ItemExportRecord>, categoryPath: String)]
        /// Only the items a row changes something on. An unchanged row is a
        /// number in the summary and nothing here, so `apply` can't touch it.
        let updates: [(item: Item, changes: ItemChanges)]
        /// What the person is shown, built from the `changes` in `updates`.
        let review: ImportReview
        var summary: ImportSummary { review.summary }
    }

    /// Matches every row against the whole table, sold items included, and
    /// says what each would do.
    static func plan(
        for sheet: ItemsImportSheet, in context: ModelContext, timeZone: TimeZone, now: Date
    ) throws -> Plan {
        let stored = Dictionary(grouping: try context.fetch(FetchDescriptor<Item>()), by: \.id)
        let otherList = try context.fetch(FetchDescriptor<WishlistItem>())
        let outcomes = ImportMatching.outcomes(
            // The over-wide rows' codes come after the rows', so the outcomes
            // below still line up with `sheet.rows`.
            ids: sheet.rows.map { (rowNumber: $0.rowNumber, troveID: $0.troveID) }
                + sheet.overWideCodes.map { (rowNumber: $0.rowNumber, troveID: .value($0.troveID)) },
            storedCounts: stored.mapValues(\.count),
            refused: Dictionary(
                otherList.map { ($0.id, ImportSchema.SkipReason.otherListTroveID) },
                uniquingKeysWith: { first, _ in first }
            )
        )
        // The canonical path set is fetched once; the per-row instance
        // method is a full two-entity fetch per call (T009's reason for
        // the static). Casing resolves here and nowhere else, for adds and
        // updates alike, by file row order: first occurrence wins, each
        // resolved path joining the set.
        // Load-bearing beyond tidiness: chip casing follows the earliest
        // `createdAt` across both entities, so an import restoring old
        // dates could otherwise steal an existing path's casing.
        var knownPaths = try CategoryPathHelper(modelContext: context).allCategoryPaths()

        var adds: [(row: ValidatedRow<ItemExportRecord>, categoryPath: String)] = []
        var updates: [(item: Item, changes: ItemChanges)] = []
        var reviewUpdates: [ImportReview.Update] = []
        var summary = ImportSummary()
        var skipped = sheet.skipped

        for (row, outcome) in zip(sheet.rows, outcomes) {
            func skip(_ reason: String) {
                skipped.append(SkippedRow(rowNumber: row.rowNumber, reason: reason))
            }
            switch outcome {
            case .new(let code):
                // The sheet keeps a nameless row with a readable code, since
                // only the store knows whether it matches (P8); as a new row
                // it has no name, so it is skipped here.
                guard let new = row.asNew(now: now, missingColumns: sheet.missingDefaultColumns) else {
                    skip(ImportSchema.SkipReason.noName)
                    continue
                }
                adds.append((
                    row: new,
                    categoryPath: ImportCategory.resolvedPath(new.record.categoryPath, joining: &knownPaths)
                ))
                if code != nil { summary.keptCodeAdds += 1 }

            case .update(let code):
                // `.update` is the outcome for exactly one stored item.
                let item = stored[code]![0]
                let current = ItemExportRecord(item: item, includingPhoto: false)
                let changes = row.changes(
                    against: current,
                    category: ImportCategory.change(
                        from: row.category, on: current.categoryPath, joining: &knownPaths
                    ),
                    timeZone: timeZone
                )
                summary.unreadableOnUpdates += changes.unreadableCount
                if changes.hasUnusedSaleCells { summary.unusedSaleRows += 1 }
                if changes.writesNothing {
                    summary.unchanged += 1
                } else {
                    updates.append((item: item, changes: changes))
                    reviewUpdates.append(ImportReview.Update(
                        name: current.name,
                        fields: changes.reviewFields(replacing: current, timeZone: timeZone)
                    ))
                }

            case .sharedInFile(let others): skip(ImportSchema.SkipReason.sameTroveID(asRows: others))
            case .ambiguousInStore: skip(ImportSchema.SkipReason.ambiguousTroveID)
            case .refused(let reason): skip(reason)
            }
        }

        summary.added = adds.count
        summary.updated = updates.count
        summary.skipped = skipped.sorted { $0.rowNumber < $1.rowNumber }
        summary.defaultedOnNew = adds.reduce(0) { $0 + $1.row.defaultedFieldCount }
        summary.unusedColumns = sheet.unusedColumns
        summary.totalsRows = sheet.totalsRowNumbers
        summary.regionDateOrder = sheet.regionDateOrder
        summary.missingDefaultColumns = sheet.missingDefaultColumns
        return Plan(adds: adds, updates: updates, review: ImportReview(
            summary: summary, updates: reviewUpdates, addedNames: adds.map(\.row.record.name)
        ))
    }

    /// Inserts the adds at the end of custom order, in file order, then
    /// writes each update's changes and nothing else. Never touched: an
    /// existing item's photos, sell plans and `sortOrder`, and its market
    /// rows unless its Reverb product changes. Callers save, and roll back
    /// on a throw; the only throw is a market clear's.
    static func apply(_ plan: Plan, in context: ModelContext, now: Date) throws {
        // Placement is computed HERE, never at parse time: a CloudKit
        // arrival — or a hand-add — between the review and the confirm must
        // not stale the base.
        let existing = (try? context.fetch(FetchDescriptor<Item>())) ?? []
        let base = ManualOrderHelper.nextPosition(after: existing)

        for (offset, add) in plan.adds.enumerated() {
            let record = add.row.record
            let item = Item(
                name: record.name,
                categoryPath: add.categoryPath,
                purchasePriceCents: record.purchasePriceCents,
                purchaseDate: record.purchaseDate,
                currencyCode: record.currencyCode,
                serialNumber: record.serialNumber,
                purchaseLocation: record.purchaseLocation,
                currentValueCents: record.currentValueCents,
                desireToKeep: record.desireToKeep,
                condition: Condition(rawValue: record.conditionRawValue) ?? .excellent,
                conditionNotes: record.conditionNotes,
                notes: record.notes,
                sortOrder: base + offset,
                // 002/T016a: the CSV's two appended columns restore the
                // Reverb match and the year, so a re-imported item asks
                // the same question of the market as before it left.
                reverbProductID: record.reverbProductID,
                year: record.year,
                // 020: the `Bought` column comes back with the row.
                bought: record.bought
            )
            // 021: a code from the file is kept, before insert. An item
            // deleted on another device leaves its market rows here by
            // design (`MarketIndex`), and a re-added one must not inherit
            // them.
            if let code = record.troveID {
                try MarketLocalStore.clear(subjectID: code, in: context)
                item.id = code
            }
            context.insert(item)
            // 006 (plan §7, Q6): a row carrying both halves of the pair
            // arrives sold. It points at no plan — an imported sale has
            // no wishlist item on this device it could have funded
            // (P11) — and `Item.sale` writes the four fields, so the
            // date-without-price shape never reaches the store.
            if let soldDate = record.soldDate, let salePriceCents = record.salePriceCents {
                item.sale = Sale(
                    date: soldDate,
                    priceCents: salePriceCents,
                    location: record.saleLocation,
                    note: record.saleNote
                )
            }
        }

        for (item, changes) in plan.updates {
            try write(changes, to: item, in: context, now: now)
            item.updatedAt = now
        }
    }

    /// **Every assignment sits inside its own `if let`.** A nil change means
    /// "leave the field as it is"; assigned straight across it would erase
    /// what the person recorded, and there is no undo (spec Decision 10).
    private static func write(_ changes: ItemChanges, to item: Item, in context: ModelContext, now: Date) throws {
        // Before the first change, so the caller's `rollback()` is safe.
        item.loadRelationships()
        if let name = changes.name { item.name = name }
        if let categoryPath = changes.categoryPath { item.categoryPath = categoryPath }
        if let purchasePriceCents = changes.purchasePriceCents { item.purchasePriceCents = purchasePriceCents }
        if let currencyCode = changes.currencyCode { item.currencyCode = currencyCode }
        if let purchaseDate = changes.purchaseDate { item.purchaseDate = purchaseDate }
        if let purchaseLocation = changes.purchaseLocation { item.purchaseLocation = purchaseLocation }
        if let currentValueCents = changes.currentValueCents { item.setCurrentValue(currentValueCents, at: now) }
        if let desireToKeep = changes.desireToKeep { item.desireToKeep = desireToKeep }
        // Through `condition`, so Very Good keeps 020's stored pair.
        if let condition = changes.condition { item.condition = condition }
        if let conditionNotes = changes.conditionNotes { item.conditionNotes = conditionNotes }
        if let serialNumber = changes.serialNumber { item.serialNumber = serialNumber }
        if let notes = changes.notes { item.notes = notes }
        if let year = changes.year { item.year = year }
        if let bought = changes.bought { item.bought = bought }

        // P11: another product's figure isn't this item's, and the
        // refresher's freshness check doesn't compare products —
        // `ItemDetailViewModel.setMatch` clears for the same reason.
        if let reverbProductID = changes.reverbProductID {
            try MarketLocalStore.clear(subjectID: item.id, in: context)
            item.reverbProductID = reverbProductID
        }

        // `changes` carries sale fields only for an item already sold.
        if var sale = item.sale {
            if let soldDate = changes.soldDate { sale.date = soldDate }
            if let salePriceCents = changes.salePriceCents { sale.priceCents = salePriceCents }
            if let saleLocation = changes.saleLocation { sale.location = saleLocation }
            if let saleNote = changes.saleNote { sale.note = saleNote }
            if sale != item.sale { item.sale = sale }
        }
    }
}

/// An import's category casing, one rule for both stores (021, plan §8) —
/// resolved in `plan`, adds and updates together, in file order.
private enum ImportCategory {
    /// A row's `Category` cell as `changes(against:category:timeZone:)`
    /// takes it: nil when empty, otherwise in the casing already in use. **A
    /// cell that is already the stored row's own category is settled first**
    /// — a store holding two casings of one category would otherwise read its
    /// own untouched export as an update.
    static func change(
        from cell: Cell<String>, on current: String, joining knownPaths: inout [String]
    ) -> String? {
        guard case .value(let typed) = cell else { return nil }
        if typed == FieldNormalization.trimmed(current) { return typed }
        return resolvedPath(typed, joining: &knownPaths)
    }

    /// `path` in the casing `knownPaths` already uses, or as typed — and then
    /// it joins them, so the file's first casing of a new path wins.
    static func resolvedPath(_ path: String, joining knownPaths: inout [String]) -> String {
        let resolved = CategoryPathHelper.canonicalize(path, against: knownPaths)
        if !resolved.isEmpty, !knownPaths.contains(resolved) { knownPaths.append(resolved) }
        return resolved
    }
}

/// `ItemImportStore`'s twin over the wishlist (criterion 35). Its own rules:
/// only an entry **still wanted** can be matched, a bought one's code being
/// left out (spec Decision 21); `Added` is `createdAt`; and there is no sale
/// and no `updatedAt`.
enum WishlistImportStore {
    struct Plan {
        /// As on `ItemImportStore.Plan`: `categoryPath` is what `apply`
        /// writes, never the record's own as typed.
        let adds: [(row: ValidatedRow<WishlistExportRecord>, categoryPath: String)]
        /// Only the entries a row changes something on.
        let updates: [(wish: WishlistItem, changes: WishlistChanges)]
        /// What the person is shown, built from the `changes` in `updates`.
        let review: ImportReview
        var summary: ImportSummary { review.summary }
    }

    /// Matches every row against the entries still wanted, and says what
    /// each would do.
    static func plan(
        for sheet: WishlistImportSheet, in context: ModelContext, timeZone: TimeZone, now: Date
    ) throws -> Plan {
        let wishes = try context.fetch(FetchDescriptor<WishlistItem>())
        let stored = Dictionary(grouping: wishes.filter { !$0.isBought }, by: \.id)
        let otherList = try context.fetch(FetchDescriptor<Item>())
        let outcomes = ImportMatching.outcomes(
            // The over-wide rows' codes come after the rows', so the outcomes
            // below still line up with `sheet.rows`.
            ids: sheet.rows.map { (rowNumber: $0.rowNumber, troveID: $0.troveID) }
                + sheet.overWideCodes.map { (rowNumber: $0.rowNumber, troveID: .value($0.troveID)) },
            storedCounts: stored.mapValues(\.count),
            // Decision 21: a bought entry is history. Left out of `refused`
            // its code would match nothing and be added a second time.
            refused: Dictionary(
                otherList.map { ($0.id, ImportSchema.SkipReason.otherListTroveID) }
                    + wishes.filter(\.isBought).map { ($0.id, ImportSchema.SkipReason.alreadyBought) },
                uniquingKeysWith: { first, _ in first }
            )
        )
        // Fetched once and resolved here only, as on the items side.
        var knownPaths = try CategoryPathHelper(modelContext: context).allCategoryPaths()

        var adds: [(row: ValidatedRow<WishlistExportRecord>, categoryPath: String)] = []
        var updates: [(wish: WishlistItem, changes: WishlistChanges)] = []
        var reviewUpdates: [ImportReview.Update] = []
        var summary = ImportSummary()
        var skipped = sheet.skipped

        for (row, outcome) in zip(sheet.rows, outcomes) {
            func skip(_ reason: String) {
                skipped.append(SkippedRow(rowNumber: row.rowNumber, reason: reason))
            }
            switch outcome {
            case .new(let code):
                // As on the items side: a nameless row the sheet kept for its
                // code is skipped as a new row.
                guard let new = row.asNew(now: now, missingColumns: sheet.missingDefaultColumns) else {
                    skip(ImportSchema.SkipReason.noName)
                    continue
                }
                adds.append((
                    row: new,
                    categoryPath: ImportCategory.resolvedPath(new.record.categoryPath, joining: &knownPaths)
                ))
                if code != nil { summary.keptCodeAdds += 1 }

            case .update(let code):
                // `.update` is the outcome for exactly one stored entry.
                let wish = stored[code]![0]
                let current = WishlistExportRecord(item: wish, includingPhoto: false)
                let changes = row.changes(
                    against: current,
                    category: ImportCategory.change(
                        from: row.category, on: current.categoryPath, joining: &knownPaths
                    ),
                    timeZone: timeZone
                )
                summary.unreadableOnUpdates += changes.unreadableCount
                if changes.writesNothing {
                    summary.unchanged += 1
                } else {
                    updates.append((wish: wish, changes: changes))
                    reviewUpdates.append(ImportReview.Update(
                        name: current.name,
                        fields: changes.reviewFields(replacing: current, timeZone: timeZone)
                    ))
                }

            case .sharedInFile(let others): skip(ImportSchema.SkipReason.sameTroveID(asRows: others))
            case .ambiguousInStore: skip(ImportSchema.SkipReason.ambiguousTroveID)
            case .refused(let reason): skip(reason)
            }
        }

        summary.added = adds.count
        summary.updated = updates.count
        summary.skipped = skipped.sorted { $0.rowNumber < $1.rowNumber }
        summary.defaultedOnNew = adds.reduce(0) { $0 + $1.row.defaultedFieldCount }
        summary.unusedColumns = sheet.unusedColumns
        summary.totalsRows = sheet.totalsRowNumbers
        summary.regionDateOrder = sheet.regionDateOrder
        summary.missingDefaultColumns = sheet.missingDefaultColumns
        return Plan(adds: adds, updates: updates, review: ImportReview(
            summary: summary, updates: reviewUpdates, addedNames: adds.map(\.row.record.name)
        ))
    }

    /// Inserts the adds at the end of custom order, in file order, then
    /// writes each update's changes and nothing else. Never touched: an
    /// existing entry's photos, sell plan and `sortOrder`, and its market
    /// rows unless its Reverb product changes. Callers save, and roll back
    /// on a throw; the only throw is a market clear's.
    static func apply(_ plan: Plan, in context: ModelContext, now: Date) throws {
        // Bought entries included, deliberately (015 plan §4): the import
        // appends past every stored position, not past the visible ones.
        let existing = (try? context.fetch(FetchDescriptor<WishlistItem>())) ?? []
        let base = ManualOrderHelper.nextPosition(after: existing)

        for (offset, add) in plan.adds.enumerated() {
            let record = add.row.record
            let wish = WishlistItem(
                name: record.name,
                categoryPath: add.categoryPath,
                estimatedCostCents: record.estimatedCostCents,
                currencyCode: record.currencyCode,
                notes: record.notes,
                desireToOwn: record.desireToOwn,
                sortOrder: base + offset,
                // As on the items side (002/T016a): the match and the
                // year come back with the row.
                reverbProductID: record.reverbProductID,
                year: record.year,
                // 020: and so does `Looking For`.
                lookingFor: record.lookingFor
            )
            // Assigned after construction deliberately: the init hard-sets
            // `.now` and has no parameter — `Added` restores when the want
            // was actually recorded (plan §The commit path; don't "fix"
            // the init).
            wish.createdAt = record.createdAt
            // 021: a kept code, and no market rows inherited under it — as
            // on the items side.
            if let code = record.troveID {
                try MarketLocalStore.clear(subjectID: code, in: context)
                wish.id = code
            }
            context.insert(wish)
        }

        for (wish, changes) in plan.updates {
            try write(changes, to: wish, in: context)
        }
    }

    /// **Every assignment sits inside its own `if let`**, for the reason
    /// `ItemImportStore.write` gives: a nil assigned straight across would
    /// erase what the person recorded, with no undo (spec Decision 10).
    private static func write(_ changes: WishlistChanges, to wish: WishlistItem, in context: ModelContext) throws {
        if let name = changes.name { wish.name = name }
        if let categoryPath = changes.categoryPath { wish.categoryPath = categoryPath }
        if let estimatedCostCents = changes.estimatedCostCents { wish.estimatedCostCents = estimatedCostCents }
        if let currencyCode = changes.currencyCode { wish.currencyCode = currencyCode }
        if let desireToOwn = changes.desireToOwn { wish.desireToOwn = desireToOwn }
        if let createdAt = changes.createdAt { wish.createdAt = createdAt }
        if let notes = changes.notes { wish.notes = notes }
        if let year = changes.year { wish.year = year }
        if let lookingFor = changes.lookingFor { wish.lookingFor = lookingFor }

        // P11, as on the items side.
        if let reverbProductID = changes.reverbProductID {
            try MarketLocalStore.clear(subjectID: wish.id, in: context)
            wish.reverbProductID = reverbProductID
        }
    }
}
