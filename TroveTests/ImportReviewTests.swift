import Foundation
import SwiftUI
import Testing
@testable import Trove

/// 021 T016, guard G24: what an import will change, as old and new values the
/// person can read (plan §14; spec criterion 49). Pure functions, no
/// container.
///
/// Both records are filled in every field, their dates at 08:00 in Tokyo —
/// the day before in UTC and in America — so a date shown in any other zone
/// reads as another day.
struct ImportReviewTests {
    // MARK: - Each field alone

    /// Every item field changed alone gives its one line. Mutations: a line
    /// removed, old and new swapped, two labels crossed, the old amount in
    /// the new currency → red.
    @Test func eachItemFieldChangedAloneGivesItsOneLine() {
        #expect(itemCases.map(\.label) == ExportSchema.itemHeaders.filter { $0 != ExportSchema.troveIDHeader })
        for (label, set, old, new) in itemCases {
            var changes = ItemChanges()
            set(&changes)
            #expect(fields(changes) == [ImportReview.Field(label: label, old: old, new: new)], "\(label)")
        }
    }

    @Test func eachWishFieldChangedAloneGivesItsOneLine() {
        #expect(wishCases.map(\.label) == ExportSchema.wishlistHeaders.filter { $0 != ExportSchema.troveIDHeader })
        for (label, set, old, new) in wishCases {
            var changes = WishlistChanges()
            set(&changes)
            #expect(fields(changes) == [ImportReview.Field(label: label, old: old, new: new)], "\(label)")
        }
    }

    // MARK: - All of them at once

    /// The labels are the schema's own headers, in its order, so a column
    /// added there without a line here is red.
    @Test func everyFieldChangedGivesOneLinePerColumnInColumnOrder() {
        var item = ItemChanges()
        for (_, set, _, _) in itemCases { set(&item) }
        #expect(fields(item).map(\.label) == ExportSchema.itemHeaders.filter { $0 != ExportSchema.troveIDHeader })

        var wish = WishlistChanges()
        for (_, set, _, _) in wishCases { set(&wish) }
        #expect(fields(wish).map(\.label) == ExportSchema.wishlistHeaders.filter { $0 != ExportSchema.troveIDHeader })
    }

    /// What was only counted is not a line.
    @Test func aChangeThatWritesNothingGivesNoLine() {
        #expect(fields(ItemChanges(unreadableCount: 3, hasUnusedSaleCells: true)).isEmpty)
        #expect(fields(WishlistChanges(unreadableCount: 3)).isEmpty)
    }

    // MARK: - An empty old value

    /// Mutation: an empty string shown as a blank → red.
    @Test(arguments: [nil, "", " \n "])
    func anOldTextThatIsMissingOrBlankIsNil(blank: String?) {
        let item = itemRecord(text: blank)
        let changes = ItemChanges(
            categoryPath: "Music/Amps", purchaseLocation: "MPB", conditionNotes: "New covering",
            serialNumber: "7654321", notes: "Sold the grip", saleLocation: "eBay", saleNote: "Local pickup"
        )
        #expect(fields(changes, replacing: item) == [
            ImportReview.Field(label: "Category", old: nil, new: "Music/Amps"),
            ImportReview.Field(label: "Purchase Location", old: nil, new: "MPB"),
            ImportReview.Field(label: "Condition Notes", old: nil, new: "New covering"),
            ImportReview.Field(label: "Serial Number", old: nil, new: "7654321"),
            ImportReview.Field(label: "Notes", old: nil, new: "Sold the grip"),
            ImportReview.Field(label: "Sold At", old: nil, new: "eBay"),
            ImportReview.Field(label: "Sale Note", old: nil, new: "Local pickup"),
        ])

        let wish = wishRecord(text: blank)
        #expect(fields(WishlistChanges(categoryPath: "Music/Amps", notes: "Any version"), replacing: wish) == [
            ImportReview.Field(label: "Category", old: nil, new: "Music/Amps"),
            ImportReview.Field(label: "Notes", old: nil, new: "Any version"),
        ])
    }

    @Test func anOldValueThatWasNeverRecordedIsNil() {
        let item = itemRecord(currentValueCents: nil, reverbProductID: nil, year: nil, bought: nil)
        #expect(
            fields(
                ItemChanges(currentValueCents: 360_000, reverbProductID: 998_877, year: 1991, bought: .new),
                replacing: item
            ) == [
                ImportReview.Field(label: "Current Value", old: nil, new: "£3,600"),
                ImportReview.Field(label: "Reverb Product ID", old: nil, new: "998877"),
                ImportReview.Field(label: "Year", old: nil, new: "1991"),
                ImportReview.Field(label: "Bought", old: nil, new: "New"),
            ]
        )

        let wish = wishRecord(reverbProductID: nil, year: nil, lookingFor: nil)
        #expect(
            fields(WishlistChanges(reverbProductID: 998_877, year: 1991, lookingFor: .new), replacing: wish) == [
                ImportReview.Field(label: "Reverb Product ID", old: nil, new: "998877"),
                ImportReview.Field(label: "Year", old: nil, new: "1991"),
                ImportReview.Field(label: "Looking For", old: nil, new: "New"),
            ]
        )
    }

    // MARK: - Money

    /// Mutation: the whole-dollar format → `$500` to `$500` → red.
    @Test func aChangeOfCentsIsVisible() {
        let item = itemRecord(currentValueCents: 50_000, currencyCode: "USD")
        #expect(fields(ItemChanges(currentValueCents: 50_025), replacing: item) == [
            ImportReview.Field(label: "Current Value", old: "$500", new: "$500.25"),
        ])
    }

    /// The yen has no hundredths of its own, and the store still holds them.
    /// Mutation: the two places not asked for → red.
    @Test func twoYenAmountsHundredthsApartReadDifferently() {
        let item = itemRecord(currentValueCents: 50_025, currencyCode: "JPY")
        #expect(fields(ItemChanges(currentValueCents: 50_050), replacing: item) == [
            ImportReview.Field(label: "Current Value", old: "¥500.25", new: "¥500.50"),
        ])
    }

    @Test func anExactAmountHasCentsOnlyWhenThereAreAny() {
        #expect(290_000.formattedAsExactCurrency(currencyCode: "USD") == "$2,900")
        #expect(50_005.formattedAsExactCurrency(currencyCode: "USD") == "$500.05")
        #expect(0.formattedAsExactCurrency(currencyCode: "USD") == "$0")
        #expect(50_000.formattedAsExactCurrency(currencyCode: "JPY") == "¥500")
    }

    /// Mutation: the old amount in the new currency → red.
    @Test func eachAmountIsInItsOwnSidesCurrency() {
        let item = ItemChanges(
            currencyCode: "USD", purchasePriceCents: 310_050, currentValueCents: 360_000, salePriceCents: 299_900
        )
        #expect(fields(item) == [
            ImportReview.Field(label: "Purchase Price", old: "£2,900", new: "$3,100.50"),
            ImportReview.Field(label: "Currency", old: "GBP", new: "USD"),
            ImportReview.Field(label: "Current Value", old: "£3,450", new: "$3,600"),
            ImportReview.Field(label: "Sale Price", old: "£3,100", new: "$2,999"),
        ])
        #expect(fields(WishlistChanges(currencyCode: "USD", estimatedCostCents: 220_000)) == [
            ImportReview.Field(label: "Estimated Cost", old: "£2,100", new: "$2,200"),
            ImportReview.Field(label: "Currency", old: "GBP", new: "USD"),
        ])
    }

    // MARK: - Text

    /// Whole and as stored: line breaks and padding kept, on both sides.
    @Test func aNoteOfTwoLinesIsShownWhole() {
        let old = "  Black chrome.\nCLA'd in 2023, by the shop that sold it. "
        let new = "Black chrome.\nCLA'd in 2025, meter replaced."
        #expect(fields(ItemChanges(notes: new), replacing: itemRecord(text: old)) == [
            ImportReview.Field(label: "Notes", old: old, new: new),
        ])
        #expect(fields(WishlistChanges(notes: new), replacing: wishRecord(text: old)) == [
            ImportReview.Field(label: "Notes", old: old, new: new),
        ])
    }

    // MARK: - Dates

    /// The day reads in the region's own order.
    @Test func aDateIsWordedForTheLocale() {
        let shown = ItemChanges(purchaseDate: instant(2021, 5, 17))
            .reviewFields(replacing: itemRecord(), timeZone: tokyo, locale: Locale(identifier: "en_GB"))
        #expect(shown == [ImportReview.Field(label: "Purchase Date", old: "9 Mar 2019", new: "17 May 2021")])
    }

    // MARK: - Fixtures

    /// Every item field, in column order: a change of it alone, and the line
    /// that change gives over `itemRecord()`.
    private var itemCases: [(label: String, set: (inout ItemChanges) -> Void, old: String, new: String)] {
        [
            ("Name", { $0.name = "Leica M7" }, "Leica M6", "Leica M7"),
            ("Category", { $0.categoryPath = "Music/Amps" }, "Photography/Cameras", "Music/Amps"),
            ("Purchase Price", { $0.purchasePriceCents = 310_050 }, "£2,900", "£3,100.50"),
            ("Currency", { $0.currencyCode = "EUR" }, "GBP", "EUR"),
            ("Purchase Date", { $0.purchaseDate = instant(2021, 5, 17) }, "Mar 9, 2019", "May 17, 2021"),
            ("Purchase Location", { $0.purchaseLocation = "MPB" }, "KEH", "MPB"),
            ("Current Value", { $0.currentValueCents = 360_000 }, "£3,450", "£3,600"),
            ("Desire to Keep", { $0.desireToKeep = 2 }, "4 of 5", "2 of 5"),
            ("Condition", { $0.condition = .veryGood }, "Good", "Very Good"),
            ("Condition Notes", { $0.conditionNotes = "New covering" }, "Brassing", "New covering"),
            ("Serial Number", { $0.serialNumber = "7654321" }, "1234567", "7654321"),
            ("Notes", { $0.notes = "Sold the grip" }, "From the first owner", "Sold the grip"),
            ("Reverb Product ID", { $0.reverbProductID = 998_877 }, "160322", "998877"),
            ("Year", { $0.year = 1991 }, "1984", "1991"),
            ("Sold Date", { $0.soldDate = instant(2025, 9, 14) }, "Aug 2, 2025", "Sep 14, 2025"),
            ("Sale Price", { $0.salePriceCents = 299_900 }, "£3,100", "£2,999"),
            ("Sold At", { $0.saleLocation = "eBay" }, "Reverb", "eBay"),
            ("Sale Note", { $0.saleNote = "Local pickup" }, "Shipped Tuesday", "Local pickup"),
            ("Bought", { $0.bought = .new }, "Used", "New"),
        ]
    }

    /// `itemCases`' twin over `wishRecord()`.
    private var wishCases: [(label: String, set: (inout WishlistChanges) -> Void, old: String, new: String)] {
        [
            ("Name", { $0.name = "Summilux 35" }, "Summicron 35", "Summilux 35"),
            ("Category", { $0.categoryPath = "Music/Amps" }, "Photography/Lenses", "Music/Amps"),
            ("Estimated Cost", { $0.estimatedCostCents = 220_050 }, "£2,100", "£2,200.50"),
            ("Currency", { $0.currencyCode = "EUR" }, "GBP", "EUR"),
            ("Desire to Own", { $0.desireToOwn = 1 }, "3 of 3", "1 of 3"),
            ("Added", { $0.createdAt = instant(2024, 1, 20) }, "Nov 4, 2025", "Jan 20, 2024"),
            ("Notes", { $0.notes = "Any version" }, "Version IV only", "Any version"),
            ("Reverb Product ID", { $0.reverbProductID = 998_877 }, "160322", "998877"),
            ("Year", { $0.year = 1991 }, "1984", "1991"),
            ("Looking For", { $0.lookingFor = .new }, "Used", "New"),
        ]
    }

    private func fields(_ changes: ItemChanges, replacing record: ItemExportRecord? = nil) -> [ImportReview.Field] {
        changes.reviewFields(
            replacing: record ?? itemRecord(), timeZone: tokyo, locale: Locale(identifier: "en_US")
        )
    }

    private func fields(
        _ changes: WishlistChanges, replacing record: WishlistExportRecord? = nil
    ) -> [ImportReview.Field] {
        changes.reviewFields(
            replacing: record ?? wishRecord(), timeZone: tokyo, locale: Locale(identifier: "en_US")
        )
    }

    private let tokyo = TimeZone(identifier: "Asia/Tokyo")!

    /// Tokyo midnight unless an hour is given — what a date cell reads as.
    private func instant(_ year: Int, _ month: Int, _ day: Int, hour: Int = 0) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = tokyo
        return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    /// A sold item, filled in every field.
    private func itemRecord(
        currentValueCents: Int? = 345_000, currencyCode: String = "GBP",
        reverbProductID: Int? = 160_322, year: Int? = 1984, bought: NewOrUsed? = .used
    ) -> ItemExportRecord {
        itemRecord(
            category: "Photography/Cameras", location: "KEH", conditionNotes: "Brassing",
            serialNumber: "1234567", notes: "From the first owner", saleLocation: "Reverb",
            saleNote: "Shipped Tuesday", currentValueCents: currentValueCents, currencyCode: currencyCode,
            reverbProductID: reverbProductID, year: year, bought: bought
        )
    }

    /// The same item with `text` in every text field that can be empty.
    private func itemRecord(text: String?) -> ItemExportRecord {
        itemRecord(
            category: text ?? "", location: text, conditionNotes: text, serialNumber: text, notes: text,
            saleLocation: text, saleNote: text, currentValueCents: 345_000, currencyCode: "GBP",
            reverbProductID: 160_322, year: 1984, bought: .used
        )
    }

    private func itemRecord(
        category: String, location: String?, conditionNotes: String?, serialNumber: String?, notes: String?,
        saleLocation: String?, saleNote: String?, currentValueCents: Int?, currencyCode: String,
        reverbProductID: Int?, year: Int?, bought: NewOrUsed?
    ) -> ItemExportRecord {
        ItemExportRecord(
            name: "Leica M6", categoryPath: category, purchasePriceCents: 290_000, currencyCode: currencyCode,
            purchaseDate: instant(2019, 3, 9, hour: 8), purchaseLocation: location,
            currentValueCents: currentValueCents, desireToKeep: 4, conditionRawValue: "good",
            conditionNotes: conditionNotes, serialNumber: serialNumber, notes: notes,
            reverbProductID: reverbProductID, year: year, soldDate: instant(2025, 8, 2, hour: 8),
            salePriceCents: 310_000, saleLocation: saleLocation, saleNote: saleNote, bought: bought,
            firstPhotoID: nil, firstPhotoAttribution: nil
        )
    }

    /// A wanted entry, filled in every field.
    private func wishRecord(
        reverbProductID: Int? = 160_322, year: Int? = 1984, lookingFor: NewOrUsed? = .used
    ) -> WishlistExportRecord {
        wishRecord(
            category: "Photography/Lenses", notes: "Version IV only",
            reverbProductID: reverbProductID, year: year, lookingFor: lookingFor
        )
    }

    /// The same entry with `text` in both text fields that can be empty.
    private func wishRecord(text: String?) -> WishlistExportRecord {
        wishRecord(category: text ?? "", notes: text, reverbProductID: 160_322, year: 1984, lookingFor: .used)
    }

    private func wishRecord(
        category: String, notes: String?, reverbProductID: Int?, year: Int?, lookingFor: NewOrUsed?
    ) -> WishlistExportRecord {
        WishlistExportRecord(
            name: "Summicron 35", categoryPath: category, estimatedCostCents: 210_000, currencyCode: "GBP",
            desireToOwn: 3, createdAt: instant(2025, 11, 4, hour: 8), notes: notes,
            reverbProductID: reverbProductID, year: year, lookingFor: lookingFor,
            firstPhotoID: nil, firstPhotoAttribution: nil
        )
    }
}

/// 021 T017, guard G26: the review screen's words, part by part and by
/// literal (plan §14; spec criteria 50 and 51). Pure functions, no container.
struct ImportReviewContentTests {
    private let undo = "Updates can't be undone."
    private let sharedCodeHint = "Clear the Trove ID on the row that's a new item."

    // MARK: - Title and Import

    /// Mutation: `offersImport` always true → red.
    @Test func importIsOfferedOnlyWhenSomethingWouldBeWritten() {
        for summary in [ImportSummary(added: 1), ImportSummary(updated: 1), ImportSummary(added: 2, updated: 3)] {
            #expect(content(summary).title == "Import this file?")
            #expect(content(summary).offersImport)
        }
        for summary in [
            ImportSummary(), ImportSummary(unchanged: 75),
            ImportSummary(skipped: [SkippedRow(rowNumber: 7, reason: "no name")]),
        ] {
            #expect(content(summary).title == "Nothing to import")
            #expect(!content(summary).offersImport)
        }
    }

    // MARK: - The notice

    @Test func eachNoticeHasItsSentenceAndNoNoticeHasNone() {
        let summary = ImportSummary(added: 2)
        #expect(
            content(summary, notice: .collectionChanged).notice
                == "Your collection changed while this was open. Check the numbers again."
        )
        #expect(content(summary, notice: .saveFailed).notice == "Saving failed. Nothing was imported.")
        #expect(content(summary).notice == nil)
    }

    // MARK: - The counts

    /// Mutation: the undo line shown when rows are only added → red.
    @Test func whatWillBeWrittenAndTheUndoLineOnlyWithUpdates() {
        #expect(content(ImportSummary(added: 90)).counts == ["90 items will be added."])
        #expect(content(ImportSummary(added: 1)).counts == ["1 item will be added."])
        #expect(content(ImportSummary(updated: 12)).counts == ["12 items will be updated.", undo])
        #expect(content(ImportSummary(updated: 1)).counts == ["1 item will be updated.", undo])
        #expect(
            content(ImportSummary(added: 3, updated: 12)).counts == ["12 items will be updated and 3 added.", undo]
        )
        #expect(content(ImportSummary(added: 1, updated: 1)).counts == ["1 item will be updated and 1 added.", undo])
    }

    @Test func theWishlistHasItsOwnNouns() {
        #expect(content(ImportSummary(added: 2), target: .wishlist).counts == ["2 wishlist items will be added."])
        #expect(content(ImportSummary(added: 1), target: .wishlist).counts == ["1 wishlist item will be added."])
        #expect(
            content(ImportSummary(added: 3, updated: 12), target: .wishlist).counts
                == ["12 wishlist items will be updated and 3 added.", undo]
        )
    }

    @Test func unchangedAndSkippedRowsAreCounted() {
        #expect(content(ImportSummary(unchanged: 8)).counts == ["8 rows are unchanged."])
        #expect(content(ImportSummary(unchanged: 1)).counts == ["1 row is unchanged."])
        #expect(content(ImportSummary(skipped: skips(2...3))).counts == ["2 rows will be skipped."])
        #expect(content(ImportSummary(skipped: skips(2...2))).counts == ["1 row will be skipped."])
    }

    /// Decision 19's warning closes the counts block and is not repeated
    /// among the notes. Mutation: the warning before the undo line → red.
    @Test func theUnknownCodesWarningIsLastOfTheCountsAndNotANote() {
        let several = content(ImportSummary(
            added: 90, updated: 2, unchanged: 8, skipped: skips(2...3), keptCodeAdds: 90
        ))
        #expect(several.counts == [
            "2 items will be updated and 90 added.",
            "8 rows are unchanged.",
            "2 rows will be skipped.",
            undo,
            "90 rows have a Trove ID this iPhone doesn't have yet. If iCloud is still bringing your "
                + "collection down, wait \u{2014} importing now adds them a second time.",
        ])
        #expect(several.notes.isEmpty)

        #expect(content(ImportSummary(added: 1, keptCodeAdds: 1)).counts == [
            "1 item will be added.",
            "1 row has a Trove ID this iPhone doesn't have yet. If iCloud is still bringing your "
                + "collection down, wait \u{2014} importing now adds it a second time.",
        ])
    }

    /// Mutation: said whenever the counts block is empty → red.
    @Test func noProblemsFoundOnlyWhenNothingElseIsSaid() {
        let empty = content(ImportSummary())
        #expect(empty.counts == ["No problems found."])
        #expect(empty.updates.isEmpty && empty.added.isEmpty && empty.skippedLines.isEmpty && empty.notes.isEmpty)

        let onlyANote = content(ImportSummary(unusedColumns: ["Mount"]))
        #expect(onlyANote.counts.isEmpty)
        #expect(onlyANote.notes == ["Not used: Mount."])
    }

    // MARK: - Updated and Added

    @Test func updatesAndAddedNamesKeepTheReviewsOrder() {
        let updates = [
            ImportReview.Update(name: "Rolleiflex", fields: [
                ImportReview.Field(label: "Year", old: "1984", new: "1991"),
            ]),
            ImportReview.Update(name: "Canon P", fields: [
                ImportReview.Field(label: "Notes", old: nil, new: "Sold the grip"),
            ]),
        ]
        let names = (1...40).map { "Pedal \($0)" } + ["Ampeg B-15"]
        let shown = ImportReviewContent(
            review: ImportReview(
                summary: ImportSummary(added: 41, updated: 2), updates: updates, addedNames: names
            ),
            target: .items, notice: nil
        )
        #expect(shown.updates == updates)
        #expect(shown.added == names)
    }

    // MARK: - Skipped

    /// Mutation: a cap of five → red.
    @Test func everySkippedRowIsListedInOrder() {
        let shown = content(ImportSummary(skipped: skips(2...41)))
        #expect(shown.skipped == (2...41).map { "Row \($0) \u{2014} no name" })
        #expect(shown.counts == ["40 rows will be skipped."])
    }

    @Test func theHintIsApartFromTheRowsAndOnlyThereWhenOneSharesACode() {
        let shared = SkippedRow(rowNumber: 3, reason: ImportSchema.SkipReason.sameTroveID(asRows: [2]))
        let withShared = content(ImportSummary(skipped: [shared] + skips(7...7)))
        #expect(withShared.skipped == ["Row 3 \u{2014} same Trove ID as row 2", "Row 7 \u{2014} no name"])
        #expect(withShared.skippedHint == sharedCodeHint)

        let others = [
            ImportSchema.SkipReason.noName, ImportSchema.SkipReason.extraHeaderColumns,
            ImportSchema.SkipReason.ambiguousTroveID, ImportSchema.SkipReason.otherListTroveID,
            ImportSchema.SkipReason.alreadyBought,
        ].enumerated().map { SkippedRow(rowNumber: $0.offset + 2, reason: $0.element) }
        let withoutShared = content(ImportSummary(skipped: others))
        #expect(withoutShared.skippedHint == nil)
        #expect(withoutShared.skipped == [
            "Row 2 \u{2014} no name",
            "Row 3 \u{2014} more columns than the header",
            "Row 4 \u{2014} its Trove ID matches more than one item",
            "Row 5 \u{2014} its Trove ID belongs to the other list",
            "Row 6 \u{2014} already bought",
        ])
    }

    // MARK: - Notes

    /// Mutation: one line dropped from `noteLines` → red here and in
    /// `ImportCopyTests`.
    @Test func everyNoteInOrder() {
        #expect(content(ImportSummary(
            added: 3, defaultedOnNew: 4, unreadableOnUpdates: 2, unusedColumns: ["Mount", "Insured"],
            totalsRows: [40, 41, 42], unusedSaleRows: 3, regionDateOrder: .monthFirst,
            missingDefaultColumns: ["Desire to Keep", "Condition"]
        )).notes == [
            "4 missing or unreadable cells on new rows will use defaults.",
            "2 unreadable cells on rows for items you already have will be left as they are.",
            "No Desire to Keep column \u{2014} new items will be 3 of 5.",
            "No Condition column \u{2014} new items will be Excellent.",
            "Not used: Mount, Insured.",
            "3 rows look like totals rows and were left out.",
            "3 rows have sale details for items you still own. Mark them sold in the app.",
            "Dates read as month/day/year, from this iPhone's region.",
        ])
    }

    @Test func theNotesSingularsAndTheWishlistsColumns() {
        #expect(content(ImportSummary(
            added: 1, defaultedOnNew: 1, unreadableOnUpdates: 1, totalsRows: [108], unusedSaleRows: 1,
            regionDateOrder: .dayFirst, missingDefaultColumns: ["Desire to Own", "Added"]
        ), target: .wishlist).notes == [
            "1 missing or unreadable cell on new rows will use defaults.",
            "1 unreadable cell on rows for items you already have will be left as it is.",
            "No Desire to Own column \u{2014} new items will be 2 of 3.",
            "No Added column \u{2014} new items will be dated today.",
            "Row 108 looks like a totals row and was left out.",
            "1 row has sale details for an item you still own. Mark it sold in the app.",
            "Dates read as day/month/year, from this iPhone's region.",
        ])
    }

    @Test func aMissingColumnIsNotedOnlyWhenSomethingIsAdded() {
        #expect(content(ImportSummary(updated: 2, missingDefaultColumns: ["Condition"])).notes.isEmpty)
    }

    // MARK: - The fixed words, and a change's

    @Test func theHeadingsAndButtons() {
        #expect(ImportCopy.updatedHeading == "Updated")
        #expect(ImportCopy.addedHeading == "Added")
        #expect(ImportCopy.skippedHeading == "Skipped")
        #expect(ImportCopy.notesHeading == "Notes")
        #expect(ImportCopy.importButton == "Import")
        #expect(ImportCopy.cancelButton == "Cancel")
        #expect(ImportCopy.closeButton == "Close")
    }

    @Test func aChangeIsWordedWithAndWithoutAnOldValue() {
        #expect(ImportCopy.was("$2,900") == "Was $2,900")
        #expect(ImportCopy.was(nil) == "Was empty")
        #expect(ImportCopy.now("$3,050") == "Now $3,050")
        #expect(
            ImportReview.Field(label: "Current Value", old: "$2,900", new: "$3,050").spoken
                == "Current Value: was $2,900, now $3,050"
        )
        #expect(
            ImportReview.Field(label: "Current Value", old: nil, new: "$3,050").spoken
                == "Current Value: was empty, now $3,050"
        )
    }

    // MARK: - Identity

    /// The same screen, whatever it is showing: a review replaced in place
    /// must not present again.
    @Test func theIdentityIsTheListAndNothingElse() {
        let before = content(ImportSummary(updated: 1))
        let after = content(ImportSummary(added: 4), notice: .collectionChanged)
        #expect(before.id == after.id)
        #expect(content(ImportSummary(updated: 1), target: .wishlist).id != before.id)
    }

    // MARK: - Fixtures

    private func content(
        _ summary: ImportSummary, target: ImportTarget = .items, notice: ImportNotice? = nil
    ) -> ImportReviewContent {
        ImportReviewContent(
            review: ImportReview(summary: summary, updates: [], addedNames: []), target: target, notice: notice
        )
    }

    private func skips(_ rows: ClosedRange<Int>) -> [SkippedRow] {
        rows.map { SkippedRow(rowNumber: $0, reason: ImportSchema.SkipReason.noName) }
    }
}

/// 021 T021b, guard G32: where the review screen's two rules fall, as the
/// whole sequence of rows by literal (plan §14; spec criterion 54). Pure
/// functions, no container.
struct ImportReviewRowsTests {
    /// Mutations: an item rule after every entry instead of between, the
    /// section rule dropped → red.
    @Test func everySectionFilled() {
        let canon = ImportReview.Update(name: "Canon P", fields: [
            ImportReview.Field(label: "Year", old: "1958", new: "1959"),
            ImportReview.Field(label: "Notes", old: nil, new: "Sold the grip"),
        ])
        let rollei = ImportReview.Update(name: "Rolleiflex", fields: [
            ImportReview.Field(label: "Current Value", old: "$2,900", new: "$3,050"),
        ])
        #expect(rows(
            ImportSummary(
                added: 3, updated: 2, unchanged: 8,
                skipped: [
                    SkippedRow(rowNumber: 7, reason: ImportSchema.SkipReason.noName),
                    SkippedRow(rowNumber: 9, reason: ImportSchema.SkipReason.alreadyBought),
                ],
                unusedColumns: ["Shelf"], totalsRows: [40]
            ),
            updates: [canon, rollei], addedNames: ["Vox AC15", "Rega Planar 3", "Ampeg B-15"]
        ) == [
            .line("2 items will be updated and 3 added.", .body),
            .line("8 rows are unchanged.", .body),
            .line("2 rows will be skipped.", .body),
            .line("Updates can't be undone.", .body),
            .sectionRule,
            .heading("Updated"),
            .update(canon),
            .itemRule,
            .update(rollei),
            .sectionRule,
            .heading("Added"),
            .line("Vox AC15", .primary),
            .itemRule,
            .line("Rega Planar 3", .primary),
            .itemRule,
            .line("Ampeg B-15", .primary),
            .sectionRule,
            .heading("Skipped"),
            .line("Row 7 \u{2014} no name", .body),
            .itemRule,
            .line("Row 9 \u{2014} already bought", .body),
            .sectionRule,
            .heading("Notes"),
            .line("Not used: Shelf.", .body),
            .itemRule,
            .line("Row 40 looks like a totals row and was left out.", .body),
        ])
    }

    /// The hint is advice about the rows above it, not another row. Mutations:
    /// an item rule before the hint, the hint dropped → red.
    @Test func theSharedCodeHintClosesSkippedWithNoRuleAboveIt() {
        #expect(rows(ImportSummary(
            skipped: [
                SkippedRow(rowNumber: 9, reason: ImportSchema.SkipReason.sameTroveID(asRows: [10])),
                SkippedRow(rowNumber: 10, reason: ImportSchema.SkipReason.sameTroveID(asRows: [9])),
            ],
            unusedColumns: ["Shelf"]
        )) == [
            .line("2 rows will be skipped.", .body),
            .sectionRule,
            .heading("Skipped"),
            .line("Row 9 \u{2014} same Trove ID as row 10", .body),
            .itemRule,
            .line("Row 10 \u{2014} same Trove ID as row 9", .body),
            .line("Clear the Trove ID on the row that's a new item.", .body),
            .sectionRule,
            .heading("Notes"),
            .line("Not used: Shelf.", .body),
        ])
    }

    /// Mutation: a section rule whatever is above the heading → red.
    @Test func oneSectionWithNothingOverItHasNoRuleAboveItsHeading() {
        #expect(rows(ImportSummary(unusedColumns: ["Shelf"], totalsRows: [40])) == [
            .heading("Notes"),
            .line("Not used: Shelf.", .body),
            .itemRule,
            .line("Row 40 looks like a totals row and was left out.", .body),
        ])
    }

    @Test func oneSectionOfOneEntryUnderTheCountsHasOnlyTheSectionRule() {
        #expect(rows(ImportSummary(added: 1), addedNames: ["Vox AC15"], target: .wishlist) == [
            .line("1 wishlist item will be added.", .body),
            .sectionRule,
            .heading("Added"),
            .line("Vox AC15", .primary),
        ])
    }

    /// Mutation: an item rule between the count lines → red.
    @Test func theCountsAloneHaveNoRules() {
        #expect(rows(ImportSummary(updated: 2, unchanged: 8)) == [
            .line("2 items will be updated.", .body),
            .line("8 rows are unchanged.", .body),
            .line("Updates can't be undone.", .body),
        ])
    }

    private func rows(
        _ summary: ImportSummary, updates: [ImportReview.Update] = [], addedNames: [String] = [],
        target: ImportTarget = .items
    ) -> [ImportReviewView.Row] {
        ImportReviewView.rows(for: ImportReviewContent(
            review: ImportReview(summary: summary, updates: updates, addedNames: addedNames),
            target: target, notice: nil
        ))
    }
}

/// 021 T018, guard G27: every colour the review screen sets type in, measured
/// on the ground it is read on (plan §14; spec criterion 53). It measures the
/// inks `ImportReviewView.ink(_:in:)` lists, so it speaks for the screen only
/// while the view takes no text colour from anywhere else.
struct ImportReviewContrastTests {
    /// 4.5:1 is AA for body text, the floor `LightPaletteContrastTests` holds
    /// it to. Mutation: `.body` set to `textLabel` → red in light.
    @Test(arguments: ["dark", "light"], ImportReviewView.Ink.allCases)
    func everyInkIsLegibleOnTheBackground(palette: String, role: ImportReviewView.Ink) {
        let colors = palette == "dark" ? ThemeColors.dark : ThemeColors.light
        let ratio = Contrast.ratio(ImportReviewView.ink(role, in: colors), on: colors.background)
        #expect(ratio >= 4.5, "\(role) measures \(ratio):1 on \(palette) background")
    }

    /// Pairs worked out by hand, so the floor above is measured with a formula
    /// known to be right. Half-opaque black on white is sRGB 0.5 grey, whose
    /// luminance is 0.2140. Mutation: the alpha ignored → 21, red.
    @Test func theContrastFormulaAgreesWithKnownPairs() {
        let black = Color(hex: "#000000"), white = Color(hex: "#FFFFFF")
        #expect(abs(Contrast.ratio(black, on: white) - 21) < 0.01)
        #expect(abs(Contrast.ratio(white, on: black) - 21) < 0.01)
        #expect(abs(Contrast.ratio(Color(hex: "#000000", opacity: 0.5), on: white) - 3.98) < 0.01)
        #expect(Contrast.ratio(white, on: white) == 1)
    }
}
