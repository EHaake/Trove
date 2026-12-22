import Foundation
import SwiftData
import Testing
@testable import Trove

/// `docs/samples/README.md` promises specific import behavior for each
/// committed sample CSV. Documentation that claims behavior gets the test
/// that would catch it lying (the constitution's rule, applied to docs):
/// every sample here runs through the *production* pipeline — the real
/// `FileImportService` over the real files — and the promised outcome is
/// pinned. Reads repo files by `#filePath` the way `SourceScan` does, and
/// touches disk for the same narrow reason `ExportTempFileTests` records.
struct DocsSampleTests {
    @Test func itemsFullImportsCleanly() async throws {
        let preview = try await FileImportService()
            .parseItems(at: sample("items-full.csv"), timeZone: .current, locale: .current).asAllNew()
        #expect(preview.validated.count == 12)
        #expect(preview.skipped.isEmpty)
        #expect(preview.defaultedFieldCount == 0)
        // "Every field filled" is the file's whole point — hold it to that.
        // The two 002 columns are deliberately *not* in this loop: only the
        // four music rows carry a Reverb match, so the file's claim weakens
        // to "every field filled; the music rows matched" (Q16).
        for row in preview.validated {
            #expect(row.record.purchaseLocation != nil)
            #expect(row.record.currentValueCents != nil)
            #expect(row.record.conditionNotes != nil)
            #expect(row.record.serialNumber != nil)
            #expect(row.record.notes != nil)
        }
        // Exactly four rows carry an id — the guitars, the amp and the
        // pedal, matched against the real Reverb catalog (the ids recorded
        // in TroveTests/Fixtures/Reverb/README.md). Blanking them in the
        // sample turns this red.
        let matched = preview.validated.filter { $0.record.reverbProductID != nil }
        #expect(matched.count == 4)
        #expect(matched.map(\.record.reverbProductID) == [160_322, 182_769, 80_684, 17])
        #expect(matched.map(\.record.name) == [
            "Fender AV II '61 Stratocaster", "Martin D-18",
            "Fender Blues Junior IV", "Strymon Timeline",
        ])
        // And each matched row states the year it was made — the narrowing
        // the CSV carries alongside the match, pinned to the values the file
        // holds. The other eight rows state no year at all, so the README's
        // "each with the year it was made" is a claim about those four.
        #expect(matched.map(\.record.year) == [2023, 2018, 2021, 2015])
        let unmatched = preview.validated.filter { $0.record.reverbProductID == nil }
        #expect(unmatched.count == 8)
        #expect(unmatched.allSatisfy { $0.record.year == nil })
        // 006: two of the twelve are sold — the headphones at a loss and the
        // turntable at a gain, exactly as the README says — and the sale is
        // the pair, so each carries a date *and* a price, with its place and
        // note along for the ride. Blanking either half of a pair drops all
        // four cells and adds a counted default, which the count above
        // catches from the other side.
        let sold = preview.validated.filter { $0.record.soldDate != nil }
        #expect(sold.map(\.record.name) == ["Sennheiser HD 650", "Technics SL-1200MK2"])
        #expect(
            sold.map(\.record.soldDate) == [
                ImportSchema.day(from: "2026-06-02"), ImportSchema.day(from: "2026-05-18"),
            ]
        )
        #expect(sold.map(\.record.salePriceCents) == [18_000, 70_000])
        #expect(sold.map(\.record.saleLocation) == ["Craigslist", "Reverb"])
        #expect(sold.allSatisfy { $0.record.saleNote != nil })
        // One of each outcome, measured against what the same row paid —
        // the file's claim is "one at a gain, one at a loss", not two sales.
        #expect(
            sold.map { $0.record.salePriceCents! < $0.record.purchasePriceCents } == [true, false]
        )
        // Every other row is still owned, all four cells blank.
        let owned = preview.validated.filter { $0.record.soldDate == nil }
        #expect(owned.count == 10)
        #expect(
            owned.allSatisfy {
                $0.record.salePriceCents == nil
                    && $0.record.saleLocation == nil
                    && $0.record.saleNote == nil
            }
        )
        // 020 (G19): "every field filled" now includes Bought — every row
        // states new or used, six of each, as the README says. A blank cell
        // imports as not recorded, silently (the count above can't see it),
        // so this loop and the split are what catch one.
        #expect(preview.validated.allSatisfy { $0.record.bought != nil })
        let boughtNew = preview.validated.filter { $0.record.bought == .new }
        #expect(boughtNew.map(\.record.name) == [
            "Fujifilm X100V", "Fender AV II '61 Stratocaster", "Fender Blues Junior IV",
            "Shure SM7B", "UA Apollo Twin X", "Sennheiser HD 650",
        ])
        #expect(preview.validated.filter { $0.record.bought == .used }.count == 6)
        // And one row is graded Very Good, written with its space — the
        // sixth grade reads back from a hand-built file as the README says.
        let veryGood = preview.validated.filter {
            $0.record.conditionRawValue == Condition.veryGood.rawValue
        }
        #expect(veryGood.map(\.record.name) == ["Summicron-M 35mm f/2 v4"])
    }

    /// Rewritten for 021 (R7, T007): row 7's reason is now judged against
    /// the file's own header — "more columns than the header". The numbers
    /// the README states are unchanged.
    @Test func itemsPartialSkipsAndDefaultsExactlyAsDocumented() async throws {
        let preview = try await FileImportService()
            .parseItems(at: sample("items-partial.csv"), timeZone: .current, locale: .current).asAllNew()
        #expect(preview.validated.count == 5)
        #expect(preview.skipped == [
            SkippedRow(rowNumber: 5, reason: "no name"),
            SkippedRow(rowNumber: 7, reason: "more columns than the header"),
        ])
        #expect(preview.defaultedFieldCount == 6)
        // The backward-compatibility fixture: written at the 12-column
        // width Trove shipped before 002, and kept there forever. Every
        // imported row therefore has no match and no year — arriving blank,
        // not defaulted (the count above is unchanged by the two columns).
        for row in preview.validated {
            #expect(row.record.reverbProductID == nil)
            #expect(row.record.year == nil)
        }
        // The width itself, read off the file — this is what would fail if
        // the sample were ever "helpfully" regenerated at the new width.
        let header = try #require(CSVParser.parse(try text("items-partial.csv")).first)
        #expect(header.cells.count == 12)
        #expect(header.cells == Array(ExportSchema.itemHeaders.prefix(12)))
    }

    @Test func itemsResavedToleratesTransportDamage() async throws {
        let preview = try await FileImportService()
            .parseItems(at: sample("items-resaved.csv"), timeZone: .current, locale: .current).asAllNew()
        #expect(preview.validated.count == 5)
        #expect(preview.skipped.isEmpty)
        #expect(preview.defaultedFieldCount == 0)
        #expect(preview.validated.first?.record.name == "Leica M6 TTL 0.72")
        // The 14-column boundary fixture (006), the counterpart to
        // items-partial.csv's 12: this file stays at the width 002 through
        // 005 shipped, so every row arrives with no sale at all — still
        // owned, silently, adding nothing to the count above. Regenerating
        // the sample at the current 18 columns turns the width pin red.
        for row in preview.validated {
            #expect(row.record.soldDate == nil)
            #expect(row.record.salePriceCents == nil)
            #expect(row.record.saleLocation == nil)
            #expect(row.record.saleNote == nil)
        }
        // Read off the file itself, through the same trailing-empty strip
        // the importer applies — the re-save left commas past the header's
        // last name, and it is the names that pin the width.
        let parsed = try #require(CSVParser.parse(try text("items-resaved.csv")).first)
        let header = try #require(ImportSchema.shaped([parsed]).first)
        #expect(header.cells.count == 14)
        #expect(header.cells == Array(ExportSchema.itemHeaders.prefix(14)))
    }

    @Test func wishlistImportsThereAndIsCaughtOnTheItemsScreen() async throws {
        let url = sample("wishlist.csv")
        let preview = try await FileImportService()
            .parseWishlist(at: url, timeZone: .current, locale: .current).asAllNew()
        #expect(preview.validated.count == 4)
        #expect(preview.skipped.isEmpty)
        #expect(preview.defaultedFieldCount == 0)
        // Exactly one want is matched to a Reverb product, the other three
        // are unmatched — the same "carries the match, never the figures"
        // contract — and the matched one is the row carrying the year.
        #expect(preview.validated.compactMap { $0.record.reverbProductID } == [232])
        #expect(preview.validated.compactMap { $0.record.year } == [2019])
        let matched = try #require(preview.validated.first { $0.record.reverbProductID != nil })
        #expect(matched.record.name == "Fender Deluxe Reverb '65 RI")
        #expect(matched.record.reverbProductID == 232)
        #expect(matched.record.year == 2019)
        // 020 (G19): all three Looking For states, as the README counts
        // them — one new, two used, one with nothing recorded. The blank
        // cell imports silently (the defaulted count above stays zero).
        #expect(
            preview.validated.filter { $0.record.lookingFor == .new }.map(\.record.name)
                == ["Fender Deluxe Reverb '65 RI"]
        )
        #expect(
            preview.validated.filter { $0.record.lookingFor == .used }.map(\.record.name)
                == ["Fujifilm GFX 50R", "Roland RE-201 Space Echo"]
        )
        #expect(
            preview.validated.filter { $0.record.lookingFor == nil }.map(\.record.name)
                == ["Ortofon 2M Black"]
        )
        // The Added dates are the point of the wishlist schema's round trip.
        #expect(
            preview.validated.first?.record.createdAt
                == ImportSchema.day(from: "2024-05-10")
        )

        await expectImportError(.wrongList) {
            try await FileImportService().parseItems(at: url, timeZone: .current, locale: .current)
        }
    }

    /// Rewritten for 021 (T007): `bad-headers.csv` renames `Name`, and
    /// columns are found by name, so it now fails as missing `Name`.
    @Test func theBadFilesFailWholeFileForTheirDocumentedReasons() async {
        await expectImportError(.missingColumns(["Name"])) {
            try await FileImportService()
                .parseItems(at: self.sample("bad-headers.csv"), timeZone: .current, locale: .current)
        }
        await expectImportError(.malformedQuoting) {
            try await FileImportService()
                .parseItems(at: self.sample("bad-unclosed-quote.csv"), timeZone: .current, locale: .current)
        }
        await expectImportError(.undecodable) {
            try await FileImportService()
                .parseItems(at: self.sample("bad-encoding.csv"), timeZone: .current, locale: .current)
        }
    }

    // MARK: - 021 (T012): what importing each sample does to the collection

    /// The README's two halves of `items-full.csv`: into an empty collection
    /// every row is added keeping its Trove ID, with the unknown-codes
    /// warning counting all twelve (G22); the same file again changes
    /// nothing and carries no warning. Mutation: one Trove ID blanked in the
    /// sample → the 12 and the second import both red.
    @Test func itemsFullAddsEveryRowWithItsCodeAndASecondImportChangesNothing() async throws {
        let rows = try CSVParser.parse(try text("items-full.csv"))
        #expect(rows.first?.cells == ExportSchema.itemHeaderRow)
        let codes = rows.dropFirst().map { $0.cells.last ?? "" }

        let container = try makeInMemoryContainer()
        let first = try await importItems("items-full.csv", into: container)
        #expect(first == ImportSummary(added: 12, keptCodeAdds: 12))
        #expect(lines(first).last?.hasPrefix("12 rows have a Trove ID this iPhone doesn't have yet.") == true)

        let stored = try ModelContext(container).fetch(FetchDescriptor<Item>(sortBy: [SortDescriptor(\.sortOrder)]))
        #expect(stored.map(\.id.uuidString) == codes)
        // "The layout the app writes": exporting what arrived gives the file
        // back, byte for byte — starred header, BOM, line endings and all.
        let exported = CSVWriter.write(ExportSchema.itemsTable(stored.map { ItemExportRecord(item: $0) }))
        #expect(Data(exported.utf8) == (try Data(contentsOf: sample("items-full.csv"))))

        let second = try await importItems("items-full.csv", into: container)
        #expect(second == ImportSummary(unchanged: 12))
        #expect(lines(second) == ["12 rows are unchanged."])
    }

    /// The wishlist twin of the test above.
    @Test func theWishlistSampleAddsEveryRowWithItsCodeAndASecondImportChangesNothing() async throws {
        let rows = try CSVParser.parse(try text("wishlist.csv"))
        #expect(rows.first?.cells == ExportSchema.wishlistHeaderRow)
        let codes = rows.dropFirst().map { $0.cells.last ?? "" }

        let container = try makeInMemoryContainer()
        let first = try await importWishlist("wishlist.csv", into: container)
        #expect(first == ImportSummary(added: 4, keptCodeAdds: 4))
        #expect(
            lines(first, target: .wishlist).last?
                .hasPrefix("4 rows have a Trove ID this iPhone doesn't have yet.") == true
        )

        let stored = try ModelContext(container)
            .fetch(FetchDescriptor<WishlistItem>(sortBy: [SortDescriptor(\.sortOrder)]))
        #expect(stored.map(\.id.uuidString) == codes)
        let exported = CSVWriter.write(ExportSchema.wishlistTable(stored.map { WishlistExportRecord(item: $0) }))
        #expect(Data(exported.utf8) == (try Data(contentsOf: sample("wishlist.csv"))))

        let second = try await importWishlist("wishlist.csv", into: container)
        #expect(second == ImportSummary(unchanged: 4))
        #expect(lines(second, target: .wishlist) == ["4 rows are unchanged."])
    }

    /// `items-edited.csv` after `items-full.csv`: the summary equal to a
    /// literal, and the review the README prints. Mutation: one cell
    /// of the sample changed → red.
    @Test func itemsEditedAfterItemsFullGivesTheReviewTheREADMEPrints() async throws {
        let container = try makeInMemoryContainer()
        _ = try await importItems("items-full.csv", into: container)

        var expected = ImportSummary(
            added: 2, updated: 3, unchanged: 8,
            skipped: [
                SkippedRow(rowNumber: 9, reason: "same Trove ID as row 10"),
                SkippedRow(rowNumber: 10, reason: "same Trove ID as row 9"),
            ],
            defaultedOnNew: 1,
            unreadableOnUpdates: 1,
            unusedColumns: ["Insured"],
            totalsRows: [17],
            unusedSaleRows: 1,
            regionDateOrder: .dayFirst,
            missingDefaultColumns: ["Condition"],
            keptCodeAdds: 1
        )
        // Planned only: a day-first iPhone changes the date line and no
        // count, because only the new rows carry slash dates.
        #expect(try await importItems("items-edited.csv", into: container, region: "en_GB", applying: false) == expected)

        let review = try await planItems("items-edited.csv", in: ModelContext(container)).review
        let printed = reviewText(ImportReviewContent(review: review, target: .items, notice: nil))
        #expect(printed.components(separatedBy: "\n") == [
            "3 items will be updated and 2 added.",
            "8 rows are unchanged.",
            "2 rows will be skipped.",
            "Updates can't be undone.",
            "1 row has a Trove ID this iPhone doesn't have yet. If iCloud is still bringing "
                + "your collection down, wait \u{2014} importing now adds it a second time.",
            "",
            "Updated",
            "Summicron-M 35mm f/2 v4",
            "Current Value: was $2,900, now $3,050",
            "Fujifilm X100V",
            "Notes: was Silver, now Silver, with the thumb grip",
            "UA Apollo Twin X",
            "Desire to Keep: was 4 of 5, now 2 of 5",
            "",
            "Added",
            "Polaroid SX-70",
            "Boss CE-2W Chorus",
            "",
            "Skipped",
            "Row 9 \u{2014} same Trove ID as row 10",
            "Row 10 \u{2014} same Trove ID as row 9",
            "Clear the Trove ID on the row that's a new item.",
            "",
            "Notes",
            "1 missing or unreadable cell on new rows will use defaults.",
            "1 unreadable cell on rows for items you already have will be left as it is.",
            "No Condition column \u{2014} new items will be Excellent.",
            "Not used: Insured.",
            "Row 17 looks like a totals row and was left out.",
            "1 row has sale details for an item you still own. Mark it sold in the app.",
            "Dates read as month/day/year, from this iPhone's region.",
        ])
        // And the README's block is those lines, whole. Mutation: any line of
        // the block changed → red.
        let readme = try text("README.md")
        #expect(readme.contains("```\n" + printed + "\n```"))

        let summary = try await importItems("items-edited.csv", into: container)
        expected.regionDateOrder = .monthFirst
        #expect(summary == expected)

        // The three edits and the two new items, as the README names them.
        let stored = try ModelContext(container).fetch(FetchDescriptor<Item>(sortBy: [SortDescriptor(\.sortOrder)]))
        #expect(stored.count == 14)
        #expect(stored.suffix(2).map(\.name) == ["Polaroid SX-70", "Boss CE-2W Chorus"])
        let byName = Dictionary(uniqueKeysWithValues: stored.map { ($0.name, $0) })
        #expect(byName["Summicron-M 35mm f/2 v4"]?.currentValueCents == 305_000)
        #expect(byName["Fujifilm X100V"]?.notes == "Silver, with the thumb grip")
        #expect(byName["UA Apollo Twin X"]?.desireToKeep == 2)
        #expect(byName["Fender Blues Junior IV"]?.isSold == false)
        #expect(byName["Strymon Timeline"]?.currentValueCents == 37_500)
    }

    /// Criteria 49 and 50 (G25): the same pair as the review lists it, old
    /// values and new, and nothing else. Mutation: one line removed from
    /// `reviewFields` → red.
    @Test func itemsEditedAfterItemsFullReviewsItsThreeEditsAndTwoNewItems() async throws {
        let container = try makeInMemoryContainer()
        _ = try await importItems("items-full.csv", into: container)

        let review = try await planItems("items-edited.csv", in: ModelContext(container)).review
        #expect(review.updates == [
            ImportReview.Update(name: "Summicron-M 35mm f/2 v4", fields: [
                ImportReview.Field(label: "Current Value", old: "$2,900", new: "$3,050"),
            ]),
            ImportReview.Update(name: "Fujifilm X100V", fields: [
                ImportReview.Field(label: "Notes", old: "Silver", new: "Silver, with the thumb grip"),
            ]),
            ImportReview.Update(name: "UA Apollo Twin X", fields: [
                ImportReview.Field(label: "Desire to Keep", old: "4 of 5", new: "2 of 5"),
            ]),
        ])
        #expect(review.addedNames == ["Polaroid SX-70", "Boss CE-2W Chorus"])
    }

    /// The hand-kept sheet has no Trove IDs, so no warning — and a second
    /// import adds every row again, as the README says.
    @Test func theHandKeptSheetAddsEveryRowEachTimeAndCarriesNoWarning() async throws {
        let container = try makeInMemoryContainer()
        for _ in 1...2 {
            let summary = try await importItems("items-hand-kept.csv", into: container)
            #expect(summary == ImportSummary(added: 24, totalsRows: [32]))
            #expect(lines(summary) == [
                "24 items will be added.",
                "Row 32 looks like a totals row and was left out.",
            ])
        }
        #expect(try ModelContext(container).fetchCount(FetchDescriptor<Item>()) == 48)
    }

    // MARK: - 021 (T013): the export as Google Sheets re-saves it

    /// `items-full-resaved-sheets.csv` is a recording: `items-full.csv`
    /// imported into Google Sheets and downloaded as CSV, never edited (G18).
    /// Every Trove ID in it still reads, and is its own row's. Google Sheets
    /// only: Excel and Numbers are untested. Mutation: one character of one
    /// code altered in a scratch copy → red.
    @Test func everyTroveIDSurvivesGoogleSheets() throws {
        let original = try CSVParser.parse(try text("items-full.csv"))
        let resaved = try CSVParser.parse(try text("items-full-resaved-sheets.csv"))
        #expect(resaved.first?.cells == ExportSchema.itemHeaderRow)
        #expect(resaved.count == 13)

        let codes = resaved.dropFirst().map { UUID(uuidString: $0.cells.last ?? "") }
        #expect(codes.allSatisfy { $0 != nil })
        #expect(codes == original.dropFirst().map { UUID(uuidString: $0.cells.last ?? "") })
    }

    /// The README's account of what Sheets changed, and that it is all Sheets
    /// changed: the same three edits made to `items-full.csv` give the
    /// recording back, byte for byte.
    @Test func googleSheetsChangedOnlyWhatTheREADMESays() throws {
        let byteOrderMark = Data([0xEF, 0xBB, 0xBF])
        let lineEnding = Data("\r\n".utf8)
        let original = try Data(contentsOf: sample("items-full.csv"))
        try #require(original.starts(with: byteOrderMark))
        try #require(original.suffix(2) == lineEnding)

        let trimmed = original.dropFirst(byteOrderMark.count).dropLast(lineEnding.count)
        let expected = String(decoding: trimmed, as: UTF8.self).replacingOccurrences(of: ".00,", with: ",")
        #expect(try Data(contentsOf: sample("items-full-resaved-sheets.csv")) == Data(expected.utf8))
    }

    /// None of that reaches the collection: over a store built from
    /// `items-full.csv`, the recording changes nothing. Mutation: one price
    /// altered in a scratch copy → red.
    @Test func theGoogleSheetsResaveAfterItemsFullChangesNothing() async throws {
        let container = try makeInMemoryContainer()
        _ = try await importItems("items-full.csv", into: container)

        let summary = try await importItems("items-full-resaved-sheets.csv", into: container)
        #expect(summary == ImportSummary(unchanged: 12))
        #expect(lines(summary) == ["12 rows are unchanged."])
    }

    // MARK: - Helpers

    /// Read, plan, and — unless told not to — apply and save, on a context of
    /// its own: what tapping Import does.
    private func importItems(
        _ name: String, into container: ModelContainer, region: String = "en_US", applying: Bool = true
    ) async throws -> ImportSummary {
        let context = ModelContext(container)
        let plan = try await planItems(name, in: context, region: region)
        if applying {
            try ItemImportStore.apply(plan, in: context, now: .now)
            try context.save()
        }
        return plan.summary
    }

    /// Read and plan, writing nothing.
    private func planItems(
        _ name: String, in context: ModelContext, region: String = "en_US"
    ) async throws -> ItemImportStore.Plan {
        let sheet = try await FileImportService()
            .parseItems(at: sample(name), timeZone: .current, locale: Locale(identifier: region))
        return try ItemImportStore.plan(for: sheet, in: context, timeZone: .current, now: .now)
    }

    private func importWishlist(_ name: String, into container: ModelContainer) async throws -> ImportSummary {
        let sheet = try await FileImportService()
            .parseWishlist(at: sample(name), timeZone: .current, locale: Locale(identifier: "en_US"))
        let context = ModelContext(container)
        let plan = try WishlistImportStore.plan(for: sheet, in: context, timeZone: .current, now: .now)
        try WishlistImportStore.apply(plan, in: context, now: .now)
        try context.save()
        return plan.summary
    }

    /// Every line the review words from a summary, in the screen's order,
    /// without its headings.
    private func lines(_ summary: ImportSummary, target: ImportTarget = .items) -> [String] {
        let content = ImportReviewContent(summary: summary, target: target)
        return content.counts + content.skippedLines + content.notes
    }

    /// The sample's own bytes, decoded the way the importer decodes them —
    /// used where the assertion is about the *file's* shape rather than what
    /// the pipeline made of it.
    private func text(_ name: String) throws -> String {
        try String(contentsOf: sample(name), encoding: .utf8)
    }

    private func sample(_ name: String, file: StaticString = #filePath) -> URL {
        URL(filePath: "\(file)")
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appending(path: "docs/samples")
            .appending(path: name)
    }

    private func expectImportError(
        _ expected: ImportError,
        _ body: () async throws -> some Sendable
    ) async {
        do {
            _ = try await body()
            Issue.record("expected \(expected), got success")
        } catch let error as ImportError {
            #expect(error == expected)
        } catch {
            Issue.record("expected ImportError.\(expected), got \(error)")
        }
    }
}
