import Foundation

/// The boundary the list view models import through — a protocol so tests
/// inject a fake and assert on what the view model staged, the same
/// injection rule `ExportService` follows (plan §Service and concurrency).
///
/// The requirements are `@concurrent` — load-bearing, not decoration, for
/// exactly `ExportService`'s reason: under Approachable Concurrency
/// (SE-0461) a plain nonisolated async function runs on the *caller's*
/// actor, and calls through the existential follow the requirement's
/// convention — without the attribute, parsing would silently run on the
/// main actor (criterion 15). `ImportConcurrencyTests`' probe keeps this
/// true.
nonisolated protocol ImportService: Sendable {
    @concurrent func parseItems(at url: URL, timeZone: TimeZone, locale: Locale) async throws -> ItemsImportSheet
    @concurrent func parseWishlist(at url: URL, timeZone: TimeZone, locale: Locale) async throws -> WishlistImportSheet
}

/// Whole-file failures — the only errors import produces; everything
/// row-level is a skip or a counted default inside the sheet (the
/// amended skip-and-report decision, criterion 14's list).
nonisolated enum ImportError: Error, Equatable {
    /// The bytes couldn't be read at all (missing, permission, an iCloud
    /// file that hasn't downloaded).
    case unreadable
    /// Not UTF-8. Windows Excel's plain "CSV" save writes the system code
    /// page — only "CSV UTF-8" is UTF-8 — and a Latin-1 fallback would
    /// mean never detecting an encoding problem again, so this fails hard
    /// with actionable copy instead.
    case undecodable
    /// An unclosed quote swallowed the remainder of the file into one
    /// field; per-row recovery would import garbage (amended criterion 14).
    case malformedQuoting
    /// Beyond the defensive size cap.
    case tooLarge
    /// 021 (plan §5): the file is the other list's export — the most likely
    /// wrong-file mistake, and the alert says so.
    case wrongList
    /// 021: the required columns the header lacks, in schema order.
    case missingColumns([String])
    /// 021: a recognised column appears twice; carries the schema's spelling.
    case duplicateColumn(String)
}

/// Which list an import ran against — picks the copy's nouns, and which
/// list the wrong-file message points at.
nonisolated enum ImportTarget {
    case items
    case wishlist
}

/// What a list screen's import flow is presenting, or nothing. One optional
/// drives both the review screen and the failure alert, so the two can never
/// be up together — independent booleans that can go true together are how
/// SwiftUI silently drops one (plan §View-model surface). Dumb data: the view
/// models compose its strings through `ImportCopy`.
nonisolated enum ImportPresentation<Row: Sendable>: Sendable {
    /// The pre-commit gate (021, plan §14): the sheet the commit plans again,
    /// and the review the screen shows. A review that writes nothing still
    /// presents — informationally, with no import action. `notice`: why the
    /// review is still up after a tap on Import, nil before one.
    case confirmation(sheet: ImportSheet<Row>, review: ImportReview, notice: ImportNotice?)
    case failure(title: String, message: String)
}

/// Every user-facing import string, pinned in one place so the two screens
/// and their view models can't drift — the `ExportCopy`/`ItemDeleteCopy`
/// pattern. Pure functions; `ImportCopyTests` pin the exact strings.
nonisolated enum ImportCopy {
    static let failureTitle = "Couldn't import"

    /// The live service only throws `ImportError`, but the protocol can't
    /// promise that — anything else gets honesty over specifics.
    static let unexpectedFailureMessage = "Something went wrong. Nothing was imported."

    /// The commit's save failing after a rollback (plan §The commit path) —
    /// the store is untouched, and the copy says so.
    static let saveFailureMessage = "Saving failed. Nothing was imported."

    /// Every failure message ends with the same state sentence — the
    /// criterion-14 guarantee, stated to the user every time.
    static func failureMessage(for error: ImportError, target: ImportTarget) -> String {
        let body: String
        switch error {
        case .unreadable:
            body = "The file couldn't be read. If it's stored in iCloud, "
                + "make sure it has finished downloading, then try again."
        case .undecodable:
            body = "The file isn't UTF-8 text. In Excel, save it as "
                + "\u{201C}CSV UTF-8\u{201D} and try again."
        case .malformedQuoting:
            body = "The file has an unclosed quote, so its rows can't be "
                + "told apart. Fix the file and try again."
        case .tooLarge:
            body = "The file is too large to be a \(target.noun) export."
        case .wrongList:
            body = "This looks like \(target.other == .items ? "an" : "a") \(target.other.noun) export. "
                + "Import it from the \(target.other.screenName) screen instead."
        case .missingColumns(let names):
            body = "This file is missing \(listed(names)). "
                + "Trove needs the columns marked * in the template."
        case .duplicateColumn(let name):
            body = "This file has more than one \(name) column. Remove one and try again."
        }
        return body + " Nothing was imported."
    }

    /// How many skipped rows the confirmation lists before "and N more" —
    /// the amended criterion-5 cap, decided 2026-08-31.
    static let maxListedSkips = 5

    // MARK: - 021 (plan §5, R7, R10)

    /// "Import this file?", or "Nothing to import" when the file would
    /// neither add nor update anything.
    static func confirmationTitle(summary: ImportSummary) -> String {
        summary.writesAnything ? "Import this file?" : "Nothing to import"
    }

    /// The confirmation's lines, in plan §5's order, each only when it has
    /// something to say; "No problems found." when none does. The two
    /// warnings — unknown codes, then "can't be undone" — sit last, nearest
    /// the buttons. Nothing here reads sync state (R10).
    static func confirmationLines(summary: ImportSummary, target: ImportTarget, recounted: Bool) -> [String] {
        var lines: [String] = []
        if recounted {
            lines.append("Your collection changed while this was open. Check the numbers again.")
        }

        func things(_ count: Int) -> String {
            "\(count) \(count == 1 ? target.singular : target.plural)"
        }
        switch (summary.updated, summary.added) {
        case (0, 0): break
        case (0, let added): lines.append("\(things(added)) will be added.")
        case (let updated, 0): lines.append("\(things(updated)) will be updated.")
        case let (updated, added): lines.append("\(things(updated)) will be updated and \(added) added.")
        }

        if summary.unchanged > 0 {
            let count = summary.unchanged
            lines.append(count == 1 ? "1 row is unchanged." : "\(count) rows are unchanged.")
        }

        if !summary.skipped.isEmpty {
            let count = summary.skipped.count
            lines.append("Skipping \(count) \(count == 1 ? "row" : "rows"):")
            for skip in summary.skipped.prefix(maxListedSkips) {
                lines.append("Row \(skip.rowNumber) \u{2014} \(skip.reason)")
            }
            if count > maxListedSkips {
                let more = count - maxListedSkips
                lines.append("\u{2026}and \(more) more \(more == 1 ? "row" : "rows").")
            }
            if summary.skipped.contains(where: { ImportSchema.SkipReason.isSameTroveID($0.reason) }) {
                lines.append("Clear the Trove ID on the row that's a new item.")
            }
        }

        lines.append(contentsOf: noteLines(summary: summary))

        // R10 / Decision 19: about the import, never about sync state.
        if summary.keptCodeAdds > 0 {
            let count = summary.keptCodeAdds
            lines.append(
                count == 1
                    ? "1 row has a Trove ID this iPhone doesn't have yet. If iCloud is still bringing "
                        + "your collection down, wait \u{2014} importing now adds it a second time."
                    : "\(count) rows have a Trove ID this iPhone doesn't have yet. If iCloud is still bringing "
                        + "your collection down, wait \u{2014} importing now adds them a second time."
            )
        }

        if summary.updated > 0 {
            lines.append("Updates can't be undone.")
        }

        if lines.isEmpty {
            lines.append("No problems found.")
        }
        return lines
    }

    // MARK: - The review screen (plan §14)

    static let updatedHeading = "Updated"
    static let addedHeading = "Added"
    static let skippedHeading = "Skipped"
    static let notesHeading = "Notes"

    static let importButton = "Import"
    static let cancelButton = "Cancel"
    /// Cancel's word when there is nothing to import.
    static let closeButton = "Close"

    static func noticeMessage(for notice: ImportNotice) -> String {
        switch notice {
        case .collectionChanged: "Your collection changed while this was open. Check the numbers again."
        case .saveFailed: saveFailureMessage
        }
    }

    /// The top of the screen: how many of each, "Updates can't be undone.",
    /// then the unknown-codes warning, last of the block but above the names,
    /// so a long list of adds can't push it out of sight. "No problems
    /// found." only when the file gives nothing to say here or below.
    static func countLines(summary: ImportSummary, target: ImportTarget) -> [String] {
        var lines: [String] = []

        func things(_ count: Int) -> String {
            "\(count) \(count == 1 ? target.singular : target.plural)"
        }
        switch (summary.updated, summary.added) {
        case (0, 0): break
        case (0, let added): lines.append("\(things(added)) will be added.")
        case (let updated, 0): lines.append("\(things(updated)) will be updated.")
        case let (updated, added): lines.append("\(things(updated)) will be updated and \(added) added.")
        }

        if summary.unchanged > 0 {
            let count = summary.unchanged
            lines.append(count == 1 ? "1 row is unchanged." : "\(count) rows are unchanged.")
        }

        if !summary.skipped.isEmpty {
            let count = summary.skipped.count
            lines.append("\(count) \(count == 1 ? "row" : "rows") will be skipped.")
        }

        if summary.updated > 0 {
            lines.append("Updates can't be undone.")
        }

        // R10 / Decision 19: about the import, never about sync state.
        if summary.keptCodeAdds > 0 {
            let count = summary.keptCodeAdds
            lines.append(
                count == 1
                    ? "1 row has a Trove ID this iPhone doesn't have yet. If iCloud is still bringing "
                        + "your collection down, wait \u{2014} importing now adds it a second time."
                    : "\(count) rows have a Trove ID this iPhone doesn't have yet. If iCloud is still bringing "
                        + "your collection down, wait \u{2014} importing now adds them a second time."
            )
        }

        if lines.isEmpty, noteLines(summary: summary).isEmpty {
            lines.append("No problems found.")
        }
        return lines
    }

    /// Every skipped row, however many, then what to do about a shared code.
    static func skippedLines(summary: ImportSummary) -> [String] {
        var lines = summary.skipped.map { "Row \($0.rowNumber) \u{2014} \($0.reason)" }
        if summary.skipped.contains(where: { ImportSchema.SkipReason.isSameTroveID($0.reason) }) {
            lines.append("Clear the Trove ID on the row that's a new item.")
        }
        return lines
    }

    /// What the file held that wasn't read as written: cells, columns, totals
    /// rows, sale details and the date order, in plan §5's order.
    static func noteLines(summary: ImportSummary) -> [String] {
        var lines: [String] = []

        if summary.defaultedOnNew > 0 {
            let count = summary.defaultedOnNew
            lines.append(
                "\(count) missing or unreadable \(count == 1 ? "cell" : "cells") on new rows will use defaults."
            )
        }

        if summary.unreadableOnUpdates > 0 {
            let count = summary.unreadableOnUpdates
            lines.append(
                count == 1
                    ? "1 unreadable cell on rows for items you already have will be left as it is."
                    : "\(count) unreadable cells on rows for items you already have will be left as they are."
            )
        }

        // R7's four sentences — a missing column only matters to a row
        // being added.
        if summary.added > 0 {
            lines.append(contentsOf: summary.missingDefaultColumns
                .compactMap(ExportSchema.DefaultedColumn.init(rawValue:))
                .map(missingColumnLine))
        }

        if !summary.unusedColumns.isEmpty {
            lines.append("Not used: \(summary.unusedColumns.joined(separator: ", ")).")
        }

        switch summary.totalsRows.count {
        case 0: break
        case 1: lines.append("Row \(summary.totalsRows[0]) looks like a totals row and was left out.")
        case let count: lines.append("\(count) rows look like totals rows and were left out.")
        }

        if summary.unusedSaleRows > 0 {
            let count = summary.unusedSaleRows
            lines.append(
                count == 1
                    ? "1 row has sale details for an item you still own. Mark it sold in the app."
                    : "\(count) rows have sale details for items you still own. Mark them sold in the app."
            )
        }

        switch summary.regionDateOrder {
        case nil: break
        case .monthFirst?: lines.append("Dates read as month/day/year, from this iPhone's region.")
        case .dayFirst?: lines.append("Dates read as day/month/year, from this iPhone's region.")
        }

        return lines
    }

    static func was(_ old: String?) -> String { "Was \(old ?? "empty")" }

    static func now(_ new: String) -> String { "Now \(new)" }

    /// R7: the spec words Condition's; the other three are worded after it.
    /// Exhaustive over `ExportSchema.DefaultedColumn`: a column added there
    /// without a line here does not compile.
    private static func missingColumnLine(_ column: ExportSchema.DefaultedColumn) -> String {
        switch column {
        case .condition: "No Condition column \u{2014} new items will be Excellent."
        case .desireToKeep: "No Desire to Keep column \u{2014} new items will be 3 of 5."
        case .desireToOwn: "No Desire to Own column \u{2014} new items will be 2 of 3."
        case .added: "No Added column \u{2014} new items will be dated today."
        }
    }

    /// "A", "A and B", "A, B and C".
    private static func listed(_ names: [String]) -> String {
        guard let last = names.last else { return "" }
        guard names.count > 1 else { return last }
        return names.dropLast().joined(separator: ", ") + " and " + last
    }
}

// `nonisolated` again on the extension: a type's isolation doesn't carry
// into its extensions under the project-wide MainActor default.
nonisolated extension ImportTarget {
    var noun: String {
        switch self {
        case .items: "Items"
        case .wishlist: "Wishlist"
        }
    }

    var screenName: String { noun }

    var singular: String {
        switch self {
        case .items: "item"
        case .wishlist: "wishlist item"
        }
    }

    var plural: String {
        switch self {
        case .items: "items"
        case .wishlist: "wishlist items"
        }
    }

    var other: ImportTarget {
        switch self {
        case .items: .wishlist
        case .wishlist: .items
        }
    }
}

/// The live implementation: reads the picked file inside the one
/// `@concurrent` call — security scope opened, read, and closed within a
/// single function, so no scope crosses an actor hop (plan §Service and
/// concurrency) — then decodes, parses, and reads the sheet, mapping the
/// pipeline's errors onto `ImportError`. Holds no `ModelContainer`:
/// parsing touches no store; matching and committing run on the main
/// actor, through the import stores (021, Q3).
nonisolated final class FileImportService: ImportService {
    /// The defensive cap (amended criterion 14): ~10 MB is orders of
    /// magnitude beyond a personal inventory's CSV; this exists so a
    /// mis-picked video can't balloon memory, not to police real files.
    static let maximumFileSize = 10 * 1024 * 1024

    /// The instrumented probe behind criterion 15's off-main claim —
    /// same seam as `FileExportService.generationProbe`, same T056 lesson:
    /// the test asserts on the thread the work actually ran on. Nil (free)
    /// outside tests.
    private let generationProbe: (@Sendable (_ isMainThread: Bool) -> Void)?

    init(generationProbe: (@Sendable (_ isMainThread: Bool) -> Void)? = nil) {
        self.generationProbe = generationProbe
    }

    @concurrent func parseItems(at url: URL, timeZone: TimeZone, locale: Locale) async throws -> ItemsImportSheet {
        generationProbe?(Self.onMainThread())
        let text = try readText(at: url)
        return try Self.mapped {
            try ImportSchema.itemsSheet(from: CSVParser.parse(text), timeZone: timeZone, locale: locale)
        }
    }

    @concurrent func parseWishlist(at url: URL, timeZone: TimeZone, locale: Locale) async throws -> WishlistImportSheet {
        generationProbe?(Self.onMainThread())
        let text = try readText(at: url)
        return try Self.mapped {
            try ImportSchema.wishlistSheet(from: CSVParser.parse(text), timeZone: timeZone, locale: locale)
        }
    }

    /// `Thread.isMainThread` is `noasync`; sampling through a synchronous
    /// helper is the supported way to read the actual thread.
    private static func onMainThread() -> Bool { Thread.isMainThread }

    private func readText(at url: URL) throws -> String {
        // `false` is tolerated deliberately: a URL that isn't
        // security-scoped (a test's temp file) reports false and reads
        // fine. The stop is conditional for the same reason — an
        // unbalanced stop corrupts the access count.
        let accessing = url.startAccessingSecurityScopedResource()
        defer {
            if accessing { url.stopAccessingSecurityScopedResource() }
        }

        if let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize,
           size > Self.maximumFileSize {
            throw ImportError.tooLarge
        }
        guard let data = try? Data(contentsOf: url) else { throw ImportError.unreadable }
        guard let text = String(data: data, encoding: .utf8) else { throw ImportError.undecodable }
        return text
    }

    /// One place where the pipeline's own errors become `ImportError`, so
    /// the two parse methods can't map them differently.
    private static func mapped<T>(_ body: () throws -> T) throws -> T {
        do {
            return try body()
        } catch CSVParseError.unclosedQuote {
            throw ImportError.malformedQuoting
        } catch ImportColumns.HeaderError.wrongList {
            throw ImportError.wrongList
        } catch ImportColumns.HeaderError.missing(let names) {
            throw ImportError.missingColumns(names)
        } catch ImportColumns.HeaderError.duplicate(let name) {
            throw ImportError.duplicateColumn(name)
        }
    }
}
