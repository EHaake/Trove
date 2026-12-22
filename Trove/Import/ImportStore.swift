import Foundation
import SwiftData

/// What an import will do, counted before anything is written — the
/// confirmation's every line reads from here (021, plan §5). Pure data; the
/// stores below fill it in `plan(for:in:timeZone:now:)`, and `ImportCopy`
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
        let adds: [ValidatedRow<ItemExportRecord>]
        /// Only the items a row changes something on. An unchanged row is a
        /// number in the summary and nothing here, so `apply` can't touch it.
        let updates: [(item: Item, changes: ItemChanges)]
        let summary: ImportSummary
    }

    /// Matches every row against the whole table, sold items included, and
    /// says what each would do.
    static func plan(
        for sheet: ItemsImportSheet, in context: ModelContext, timeZone: TimeZone, now: Date
    ) throws -> Plan {
        let stored = Dictionary(grouping: try context.fetch(FetchDescriptor<Item>()), by: \.id)
        let otherList = try context.fetch(FetchDescriptor<WishlistItem>())
        let outcomes = ImportMatching.outcomes(
            ids: sheet.rows.map { (rowNumber: $0.rowNumber, troveID: $0.troveID) },
            storedCounts: stored.mapValues(\.count),
            refused: Dictionary(
                otherList.map { ($0.id, ImportSchema.SkipReason.otherListTroveID) },
                uniquingKeysWith: { first, _ in first }
            )
        )
        var knownPaths = try CategoryPathHelper(modelContext: context).allCategoryPaths()

        var adds: [ValidatedRow<ItemExportRecord>] = []
        var updates: [(item: Item, changes: ItemChanges)] = []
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
                _ = resolvedPath(new.record.categoryPath, joining: &knownPaths)
                adds.append(new)
                if code != nil { summary.keptCodeAdds += 1 }

            case .update(let code):
                // `.update` is the outcome for exactly one stored item.
                let item = stored[code]![0]
                let current = ItemExportRecord(item: item, includingPhoto: false)
                let changes = row.changes(
                    against: current,
                    category: category(of: row, on: current, joining: &knownPaths),
                    timeZone: timeZone
                )
                summary.unreadableOnUpdates += changes.unreadableCount
                if changes.hasUnusedSaleCells { summary.unusedSaleRows += 1 }
                if changes.writesNothing {
                    summary.unchanged += 1
                } else {
                    updates.append((item: item, changes: changes))
                }

            case .sharedInFile(let others): skip(ImportSchema.SkipReason.sameTroveID(asRows: others))
            case .ambiguousInStore: skip(ImportSchema.SkipReason.ambiguousTroveID)
            case .refused(let reason): skip(reason)
            }
        }

        summary.added = adds.count
        summary.updated = updates.count
        summary.skipped = skipped.sorted { $0.rowNumber < $1.rowNumber }
        summary.defaultedOnNew = adds.reduce(0) { $0 + $1.defaultedFieldCount }
        summary.unusedColumns = sheet.unusedColumns
        summary.totalsRows = sheet.totalsRowNumbers
        summary.regionDateOrder = sheet.regionDateOrder
        summary.missingDefaultColumns = sheet.missingDefaultColumns
        return Plan(adds: adds, updates: updates, summary: summary)
    }

    /// Inserts the adds at the end of custom order, in file order, then
    /// writes each update's changes and nothing else. Never touched: an
    /// existing item's photos, sell plans and `sortOrder`, and its market
    /// rows unless its Reverb product changes. Callers save, and roll back
    /// on a throw; the only throw is a market clear's.
    static func apply(_ plan: Plan, in context: ModelContext, now: Date) throws {
        // Placement is computed HERE, never at parse time: a CloudKit
        // arrival — or a hand-add — between the alert and the confirm must
        // not stale the base.
        let existing = (try? context.fetch(FetchDescriptor<Item>())) ?? []
        let base = ManualOrderHelper.nextPosition(after: existing)

        // The canonical path set is fetched once; the per-row instance
        // method is a full two-entity fetch per call (T009's reason for
        // the static). Batch-internal casing resolves by file row order,
        // first occurrence wins, each resolved path joining the set — the
        // updates' paths were resolved that way in `plan`, over the adds'
        // rows too, so they join first.
        // Load-bearing beyond tidiness: chip casing follows the earliest
        // `createdAt` across both entities, so an import restoring old
        // dates could otherwise steal an existing path's casing.
        var knownPaths = (try? CategoryPathHelper(modelContext: context).allCategoryPaths()) ?? []
        knownPaths += plan.updates.compactMap(\.changes.categoryPath)

        for (offset, validated) in plan.adds.enumerated() {
            let record = validated.record
            let item = Item(
                name: record.name,
                categoryPath: resolvedPath(record.categoryPath, joining: &knownPaths),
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
            try write(changes, to: item, in: context)
            item.updatedAt = now
        }
    }

    /// **Every assignment sits inside its own `if let`.** A nil change means
    /// "leave the field as it is"; assigned straight across it would erase
    /// what the person recorded, and there is no undo (spec Decision 10).
    private static func write(_ changes: ItemChanges, to item: Item, in context: ModelContext) throws {
        if let name = changes.name { item.name = name }
        if let categoryPath = changes.categoryPath { item.categoryPath = categoryPath }
        if let purchasePriceCents = changes.purchasePriceCents { item.purchasePriceCents = purchasePriceCents }
        if let currencyCode = changes.currencyCode { item.currencyCode = currencyCode }
        if let purchaseDate = changes.purchaseDate { item.purchaseDate = purchaseDate }
        if let purchaseLocation = changes.purchaseLocation { item.purchaseLocation = purchaseLocation }
        if let currentValueCents = changes.currentValueCents { item.currentValueCents = currentValueCents }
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

    /// The row's `Category` cell as `changes(against:category:timeZone:)`
    /// takes it: nil when empty, otherwise in the casing already in use. **A
    /// cell that is already the item's own category is settled first** — a
    /// store holding two casings of one category would otherwise read its
    /// own untouched export as an update.
    private static func category(
        of row: ItemImportRow, on current: ItemExportRecord, joining knownPaths: inout [String]
    ) -> String? {
        guard case .value(let typed) = row.category else { return nil }
        if typed == FieldNormalization.trimmed(current.categoryPath) { return typed }
        return resolvedPath(typed, joining: &knownPaths)
    }

    /// `path` in the casing `knownPaths` already uses, or as typed — and then
    /// it joins them, so the file's first casing of a new path wins.
    private static func resolvedPath(_ path: String, joining knownPaths: inout [String]) -> String {
        let resolved = CategoryPathHelper.canonicalize(path, against: knownPaths)
        if !resolved.isEmpty, !knownPaths.contains(resolved) { knownPaths.append(resolved) }
        return resolved
    }
}

/// `ItemImportStore`'s twin over the wishlist — the same two functions, with
/// the wishlist's one extra move: `Added` restores `createdAt`.
enum WishlistImportStore {
    struct Plan {
        let adds: [ValidatedRow<WishlistExportRecord>]
        let summary: ImportSummary
    }

    static func plan(
        for sheet: WishlistImportSheet, in context: ModelContext, timeZone: TimeZone, now: Date
    ) throws -> Plan {
        var adds: [ValidatedRow<WishlistExportRecord>] = []
        var skipped = sheet.skipped
        for row in sheet.rows {
            // As on the items side: a nameless row the sheet kept for its
            // code is skipped as a new row.
            guard let new = row.asNew(now: now, missingColumns: sheet.missingDefaultColumns) else {
                skipped.append(SkippedRow(rowNumber: row.rowNumber, reason: ImportSchema.SkipReason.noName))
                continue
            }
            adds.append(new)
        }

        var summary = ImportSummary()
        summary.added = adds.count
        summary.skipped = skipped.sorted { $0.rowNumber < $1.rowNumber }
        summary.defaultedOnNew = adds.reduce(0) { $0 + $1.defaultedFieldCount }
        summary.unusedColumns = sheet.unusedColumns
        summary.totalsRows = sheet.totalsRowNumbers
        summary.regionDateOrder = sheet.regionDateOrder
        summary.missingDefaultColumns = sheet.missingDefaultColumns
        return Plan(adds: adds, summary: summary)
    }

    /// The commit `WishlistViewModel.confirmImport` carried, moved here.
    /// Callers save, and roll back on a throw.
    static func apply(_ plan: Plan, in context: ModelContext, now: Date) throws {
        // Bought entries included, deliberately (015 plan §4): the import
        // appends past every stored position, not past the visible ones.
        let existing = (try? context.fetch(FetchDescriptor<WishlistItem>())) ?? []
        let base = ManualOrderHelper.nextPosition(after: existing)
        var knownPaths = (try? CategoryPathHelper(modelContext: context).allCategoryPaths()) ?? []

        for (offset, validated) in plan.adds.enumerated() {
            let record = validated.record
            let path = CategoryPathHelper.canonicalize(record.categoryPath, against: knownPaths)
            if !path.isEmpty,
               !knownPaths.contains(where: { $0.caseInsensitiveCompare(path) == .orderedSame }) {
                knownPaths.append(path)
            }
            let wish = WishlistItem(
                name: record.name,
                categoryPath: path,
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
            context.insert(wish)
        }
    }
}
