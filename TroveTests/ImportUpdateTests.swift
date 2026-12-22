import Foundation
import Testing
@testable import Trove

/// 021 T009, guards G12 and G13: what a matching row changes on the item it
/// names, and which stored row a file row is about (plan §7; spec criteria
/// 23–26, 28–30, 34, 35, 42, 44 and 45). Pure functions, no container.
///
/// Every value of the fixture records differs from its field's default, and
/// every changed cell differs from the default and from the record, so a
/// path that writes a default can't pass by coincidence.
struct ImportUpdateTests {
    // MARK: - Criterion 23: each item field alone

    @Test func eachItemFieldChangedAloneYieldsExactlyThatField() throws {
        let cases: [(header: String, cell: String, set: (inout ItemChanges) -> Void)] = [
            ("Name", "Leica M7", { $0.name = "Leica M7" }),
            ("Category", "Photography/Rangefinders", { $0.categoryPath = "Photography/Rangefinders" }),
            ("Purchase Price", "3100.50", { $0.purchasePriceCents = 310_050 }),
            ("Currency", "EUR", { $0.currencyCode = "EUR" }),
            ("Purchase Date", "2021-05-17", { $0.purchaseDate = instant(2021, 5, 17) }),
            ("Purchase Location", "MPB", { $0.purchaseLocation = "MPB" }),
            ("Current Value", "3600.00", { $0.currentValueCents = 360_000 }),
            ("Desire to Keep", "2", { $0.desireToKeep = 2 }),
            ("Condition", "Very Good", { $0.condition = .veryGood }),
            ("Condition Notes", "new covering", { $0.conditionNotes = "new covering" }),
            ("Serial Number", "7654321", { $0.serialNumber = "7654321" }),
            ("Notes", "sold the grip", { $0.notes = "sold the grip" }),
            ("Reverb Product ID", "998877", { $0.reverbProductID = 998_877 }),
            ("Year", "1991", { $0.year = 1991 }),
            ("Bought", "new", { $0.bought = .new }),
        ]
        #expect(cases.map(\.header) == ExportSchema.itemHeaders.filter {
            !saleHeaders.contains($0) && $0 != ExportSchema.troveIDHeader
        })
        for (header, cell, set) in cases {
            var expected = ItemChanges()
            set(&expected)
            let changes = try itemChanges([header: cell])
            #expect(changes == expected, "\(header)")
            #expect(!changes.writesNothing, "\(header)")
        }
    }

    @Test func aFieldTheItemDoesNotHaveYetIsWritten() throws {
        let bare = ItemExportRecord(
            name: "Leica M6", categoryPath: "", purchasePriceCents: 290_000, currencyCode: "GBP",
            purchaseDate: instant(2019, 3, 9), purchaseLocation: nil, currentValueCents: nil,
            desireToKeep: 5, conditionRawValue: "good", conditionNotes: nil, serialNumber: nil,
            notes: nil, reverbProductID: nil, year: nil, soldDate: nil, salePriceCents: nil,
            saleLocation: nil, saleNote: nil, firstPhotoID: nil, firstPhotoAttribution: nil
        )
        var expected = ItemChanges()
        expected.categoryPath = "Photography/Cameras"
        expected.purchaseLocation = "KEH"
        expected.currentValueCents = 345_000
        expected.conditionNotes = "brassing\nworn lugs"
        expected.serialNumber = "1234567"
        expected.notes = "line one\nline two"
        expected.reverbProductID = 160_322
        expected.year = 1984
        expected.bought = .used
        #expect(try itemChanges(against: bare) == expected)
    }

    // MARK: - Criterion 24: a cell that says nothing

    /// A column the file lacks reads as the same `empty` cell; its legs are
    /// the store's.
    @Test(arguments: ["", "  ", "N/A", "#n/a"])
    func anEmptyCellYieldsNothingInAnyColumn(blank: String) throws {
        for header in ExportSchema.itemHeaders where header != ExportSchema.troveIDHeader {
            for record in [itemRecord(), itemRecord(sold: true)] {
                let changes = try itemChanges([header: blank], against: record)
                #expect(changes == ItemChanges(), "\(header)")
            }
        }
        // And all at once: only the code is left.
        let allBlank = Dictionary(uniqueKeysWithValues: ExportSchema.itemHeaders
            .filter { $0 != ExportSchema.troveIDHeader }
            .map { ($0, blank) })
        #expect(try itemChanges(allBlank) == ItemChanges())
    }

    // MARK: - Criterion 25: a cell that can't be read

    @Test func anUnreadableCellYieldsNothingAndCountsOnce() throws {
        let unreadable = [
            "Purchase Price": "abc", "Desire to Keep": "9", "Purchase Date": "someday",
            "Currency": "pounds", "Current Value": "about 40", "Condition": "mint",
            "Reverb Product ID": "none", "Year": "84", "Bought": "refurbished",
        ]
        for (header, cell) in unreadable {
            let changes = try itemChanges([header: cell])
            #expect(changes == ItemChanges(unreadableCount: 1), "\(header)")
            #expect(changes.writesNothing, "\(header)")
        }

        #expect(try itemChanges(unreadable) == ItemChanges(unreadableCount: 9))

        var withAName = unreadable
        withAName["Name"] = "Leica M7"
        #expect(try itemChanges(withAName) == ItemChanges(name: "Leica M7", unreadableCount: 9))
    }

    // MARK: - Criterion 26: an empty name

    @Test func anEmptyNameKeepsTheNameAndTheRowsOtherChanges() throws {
        let changes = try itemChanges(["Name": "", "Serial Number": "7654321", "Desire to Keep": "2"])
        #expect(changes == ItemChanges(serialNumber: "7654321", desireToKeep: 2))
    }

    // MARK: - A cell equal to the item

    @Test func anItemsOwnExportChangesNothing() throws {
        for record in [itemRecord(), itemRecord(sold: true)] {
            let row = try itemRow(cells: ExportSchema.row(from: record, timeZone: tokyo))
            let changes = row.changes(against: record, category: record.categoryPath, timeZone: tokyo)
            #expect(changes == ItemChanges())
            #expect(changes.writesNothing)
        }
    }

    /// Both ends of the day as well as mid-afternoon: Tokyo's midnight and its
    /// 15:00 are different days in UTC, and its midnight and 23:00 in America,
    /// so a comparison made in the device's zone fails too.
    @Test(arguments: [0, 8, 15, 23])
    func aDateOnTheStoredCalendarDayIsNoChange(hour: Int) throws {
        let record = itemRecord(sold: true, hour: hour)
        #expect(try itemChanges(["Purchase Date": "2019-03-09"], against: record) == ItemChanges())
        #expect(try itemChanges(["Purchase Date": "3/9/2019"], against: record) == ItemChanges())
        #expect(try itemChanges(["Sold Date": "2025-08-02"], against: record) == ItemChanges())
        #expect(
            try itemChanges(["Purchase Date": "2019-03-10"], against: record)
                == ItemChanges(purchaseDate: instant(2019, 3, 10))
        )
        #expect(
            try itemChanges(["Purchase Date": "2019-03-08"], against: record)
                == ItemChanges(purchaseDate: instant(2019, 3, 8))
        )
    }

    /// Every text field of both lists, one at a time, on a sold item.
    @Test func textEqualAfterTrimmingIsNoChange() throws {
        // Padding in the file, and padding in the store.
        for (header, text) in itemText {
            let padded = "  \(text) \n"
            #expect(try itemChanges([header: padded], against: itemRecord(sold: true)) == ItemChanges(), "\(header)")
            let stored = itemRecord(sold: true, text: [header: padded])
            #expect(try itemChanges(against: stored) == ItemChanges(), "\(header) stored")
        }
        for (header, text) in wishText {
            let padded = "  \(text) \n"
            #expect(try wishChanges([header: padded]) == WishlistChanges(), "wish \(header)")
            let stored = wishRecord(text: [header: padded])
            #expect(try wishChanges(against: stored) == WishlistChanges(), "wish \(header) stored")
        }
    }

    /// Every field that can hold more than one line, on a sold item.
    @Test func aNoteThatDiffersOnlyInItsLineEndingsIsNoChange() throws {
        let itemHeaders = itemText.filter { $0.value.contains("\n") }.keys.sorted()
        #expect(itemHeaders == ["Condition Notes", "Notes", "Sale Note"])
        for ending in ["\r\n", "\r"] {
            for header in itemHeaders {
                let resaved = itemText[header]!.replacingOccurrences(of: "\n", with: ending)
                #expect(
                    try itemChanges([header: resaved], against: itemRecord(sold: true)) == ItemChanges(),
                    "\(header)"
                )
                let stored = itemRecord(sold: true, text: [header: resaved])
                #expect(try itemChanges(against: stored) == ItemChanges(), "\(header) stored")
            }
            let resaved = wishText["Notes"]!.replacingOccurrences(of: "\n", with: ending)
            #expect(try wishChanges(["Notes": resaved]) == WishlistChanges(), "wish Notes")
            let stored = wishRecord(text: ["Notes": resaved])
            #expect(try wishChanges(against: stored) == WishlistChanges(), "wish Notes stored")
        }
        // A lost line break is a change.
        #expect(try itemChanges(["Notes": "line one line two"]) == ItemChanges(notes: "line one line two"))
    }

    @Test func theCategoryComparedAndWrittenIsTheOneTheStoreHandsOver() throws {
        let sameButForCase = try itemRow(["Category": "photography/cameras"])
        #expect(
            sameButForCase.changes(against: itemRecord(), category: "Photography/Cameras", timeZone: tokyo)
                == ItemChanges()
        )
        let another = try itemRow(["Category": "music/amps"])
        #expect(
            another.changes(against: itemRecord(), category: "Music/Amps", timeZone: tokyo)
                == ItemChanges(categoryPath: "Music/Amps")
        )
    }

    @Test func theWishCategoryComparedAndWrittenIsTheOneTheStoreHandsOver() throws {
        let sameButForCase = try wishRow(["Category": "photography/cameras"])
        #expect(
            sameButForCase.changes(against: wishRecord(), category: "Photography/Cameras", timeZone: tokyo)
                == WishlistChanges()
        )
        let another = try wishRow(["Category": "music/amps"])
        #expect(
            another.changes(against: wishRecord(), category: "Music/Amps", timeZone: tokyo)
                == WishlistChanges(categoryPath: "Music/Amps")
        )
    }

    // MARK: - Criterion 34: the sale

    @Test func aSoldItemTakesEachSaleCorrectionAlone() throws {
        let corrections: [(header: String, cell: String, expected: ItemChanges)] = [
            ("Sold Date", "2025-09-14", ItemChanges(soldDate: instant(2025, 9, 14))),
            ("Sale Price", "3275.00", ItemChanges(salePriceCents: 327_500)),
            ("Sold At", "eBay", ItemChanges(saleLocation: "eBay")),
            ("Sale Note", "buyer paid shipping", ItemChanges(saleNote: "buyer paid shipping")),
        ]
        #expect(corrections.map(\.header) == saleHeaders)
        let sold = itemRecord(sold: true)
        for (header, cell, expected) in corrections {
            #expect(try itemChanges([header: cell], against: sold) == expected, "\(header)")

            // No pair rule: the other three cells may be empty.
            var alone = Dictionary(uniqueKeysWithValues: saleHeaders.map { ($0, "") })
            alone[header] = cell
            #expect(try itemChanges(alone, against: sold) == expected, "\(header) with the others empty")
        }
    }

    @Test func emptiedSaleCellsOnASoldItemYieldNothing() throws {
        let emptied = Dictionary(uniqueKeysWithValues: saleHeaders.map { ($0, "") })
        #expect(try itemChanges(emptied, against: itemRecord(sold: true)) == ItemChanges())
    }

    @Test func anUnreadableSaleCellOnASoldItemCounts() throws {
        let changes = try itemChanges(["Sold Date": "someday", "Sale Price": "abc"], against: itemRecord(sold: true))
        #expect(changes == ItemChanges(unreadableCount: 2))
    }

    @Test func filledSaleCellsOnAnOwnedItemAreNotUsedAndTheRestStands() throws {
        let filled = [
            "Sold Date": "2025-09-14", "Sale Price": "3275.00", "Sold At": "eBay", "Sale Note": "quick sale",
        ]
        let onlyTheSale = try itemChanges(filled)
        #expect(onlyTheSale == ItemChanges(hasUnusedSaleCells: true))
        #expect(onlyTheSale.writesNothing)

        // Any one of the four is enough.
        for (header, cell) in filled {
            #expect(try itemChanges([header: cell]) == ItemChanges(hasUnusedSaleCells: true), "\(header)")
        }

        var withAName = filled
        withAName["Name"] = "Leica M7"
        #expect(try itemChanges(withAName) == ItemChanges(name: "Leica M7", hasUnusedSaleCells: true))
    }

    @Test func anUnreadableSaleCellOnAnOwnedItemIsUnusedAndNotCounted() throws {
        for (header, cell) in ["Sold Date": "someday", "Sale Price": "abc"] {
            #expect(try itemChanges([header: cell]) == ItemChanges(hasUnusedSaleCells: true), "\(header)")
        }
    }

    // MARK: - Criterion 35: the wishlist twin

    @Test func eachWishFieldChangedAloneYieldsExactlyThatField() throws {
        let cases: [(header: String, cell: String, expected: WishlistChanges)] = [
            ("Name", "Leica Q3", WishlistChanges(name: "Leica Q3")),
            ("Category", "Photography/Compacts", WishlistChanges(categoryPath: "Photography/Compacts")),
            ("Estimated Cost", "5100.00", WishlistChanges(estimatedCostCents: 510_000)),
            ("Currency", "EUR", WishlistChanges(currencyCode: "EUR")),
            ("Desire to Own", "1", WishlistChanges(desireToOwn: 1)),
            ("Added", "2024-01-20", WishlistChanges(createdAt: instant(2024, 1, 20))),
            ("Notes", "silver", WishlistChanges(notes: "silver")),
            ("Reverb Product ID", "998877", WishlistChanges(reverbProductID: 998_877)),
            ("Year", "2023", WishlistChanges(year: 2023)),
            ("Looking For", "New", WishlistChanges(lookingFor: .new)),
        ]
        #expect(cases.map(\.header) == ExportSchema.wishlistHeaders.filter { $0 != ExportSchema.troveIDHeader })
        for (header, cell, expected) in cases {
            let changes = try wishChanges([header: cell])
            #expect(changes == expected, "\(header)")
            #expect(!changes.writesNothing, "\(header)")
        }
    }

    @Test func anEmptyWishCellYieldsNothingInAnyColumn() throws {
        for blank in ["", "N/A"] {
            for header in ExportSchema.wishlistHeaders where header != ExportSchema.troveIDHeader {
                #expect(try wishChanges([header: blank]) == WishlistChanges(), "\(header)")
            }
        }
        #expect(try wishChanges(["Name": "", "Notes": "silver"]) == WishlistChanges(notes: "silver"))
    }

    @Test func anUnreadableWishCellYieldsNothingAndCountsOnce() throws {
        let unreadable = [
            "Estimated Cost": "abc", "Currency": "pounds", "Desire to Own": "5", "Added": "someday",
            "Reverb Product ID": "none", "Year": "19", "Looking For": "either",
        ]
        for (header, cell) in unreadable {
            let changes = try wishChanges([header: cell])
            #expect(changes == WishlistChanges(unreadableCount: 1), "\(header)")
            #expect(changes.writesNothing, "\(header)")
        }
        #expect(try wishChanges(unreadable) == WishlistChanges(unreadableCount: 7))
    }

    @Test func aWishsOwnExportChangesNothing() throws {
        let record = wishRecord()
        let row = try wishRow(cells: ExportSchema.row(from: record, timeZone: tokyo))
        #expect(
            row.changes(against: record, category: record.categoryPath, timeZone: tokyo) == WishlistChanges()
        )
        // `Added` by day, text trimmed, line endings alike.
        for hour in [0, 8, 15, 23] {
            #expect(try wishChanges(["Added": "2025-11-04"], against: wishRecord(hour: hour)) == WishlistChanges())
        }
        #expect(try wishChanges(["Notes": " black\r\nwith the grip "]) == WishlistChanges())
    }

    // MARK: - ImportMatching (G13)

    @Test func aRowWithNoReadableCodeIsNewAndKeepsNone() {
        #expect(outcomes([.empty, .unreadable, .empty]) == [
            .new(keeping: nil), .new(keeping: nil), .new(keeping: nil),
        ])
    }

    @Test func oneStoredMatchUpdatesAndNoneIsNewKeepingTheCode() {
        #expect(outcomes([.value(codeA), .value(codeB)], stored: [codeA: 1]) == [
            .update(codeA), .new(keeping: codeB),
        ])
    }

    @Test func aCodeOnSeveralRowsIsSharedForEachOfThemWhateverTheStoreHolds() {
        // Row numbers start at 2. The code matches nothing, one stored row,
        // two, or a barred one: shared every time.
        for (stored, refused) in [([:], [:]), ([codeA: 1], [:]), ([codeA: 2], [:]), ([:], [codeA: "barred"])]
            as [([UUID: Int], [UUID: String])] {
            #expect(outcomes([.value(codeA), .value(codeB), .value(codeA)], stored: stored, refused: refused) == [
                .sharedInFile(with: [4]), .new(keeping: codeB), .sharedInFile(with: [2]),
            ])
            #expect(outcomes([.value(codeA), .value(codeA), .value(codeA)], stored: stored, refused: refused) == [
                .sharedInFile(with: [3, 4]), .sharedInFile(with: [2, 4]), .sharedInFile(with: [2, 3]),
            ])
        }
    }

    /// Sharing is decided by how many rows carry the code, so two entries
    /// that somehow have one row number are still shared.
    @Test func twoEntriesWithTheSameRowNumberAndCodeAreStillShared() {
        let outcomes = ImportMatching.outcomes(
            ids: [(rowNumber: 2, troveID: .value(codeA)), (rowNumber: 2, troveID: .value(codeA))],
            storedCounts: [codeA: 1],
            refused: [:]
        )
        #expect(outcomes == [.sharedInFile(with: [2]), .sharedInFile(with: [2])])
    }

    @Test func aCodeOnTwoStoredRowsIsAmbiguous() {
        #expect(outcomes([.value(codeA), .value(codeB)], stored: [codeA: 2, codeB: 1]) == [
            .ambiguousInStore, .update(codeB),
        ])
    }

    @Test func aRefusedCodeGivesItsOwnReasonAndIsNeverAnUpdateOrNew() {
        let otherList = ImportSchema.SkipReason.otherListTroveID
        let bought = ImportSchema.SkipReason.alreadyBought
        let refused = [codeA: otherList, codeB: bought]
        let ids: [Cell<UUID>] = [.value(codeA), .value(codeB), .value(codeC)]
        #expect(outcomes(ids, refused: refused) == [
            .refused(otherList), .refused(bought), .new(keeping: codeC),
        ])
        // Even when this list's store holds the code, once or twice.
        #expect(outcomes(ids, stored: [codeA: 1, codeB: 1, codeC: 1], refused: refused) == [
            .refused(otherList), .refused(bought), .update(codeC),
        ])
        #expect(outcomes(ids, stored: [codeA: 2, codeB: 2], refused: refused) == [
            .refused(otherList), .refused(bought), .new(keeping: codeC),
        ])
    }

    // MARK: - Fixtures

    private let codeA = UUID(uuidString: "5E0C1B7A-3D52-4A5E-9C61-0B8F6D2E4A11")!
    private let codeB = UUID(uuidString: "9A4F2C30-71BE-4D08-8E5D-C2A7F1903B22")!
    private let codeC = UUID(uuidString: "C81D77E5-06A9-4F3B-B2C4-5D9E80A16F33")!

    private let saleHeaders = ["Sold Date", "Sale Price", "Sold At", "Sale Note"]

    /// The item fixture's text, by column: what `itemRecord` stores and what
    /// `itemRow`'s cells say.
    private let itemText = [
        "Name": "Leica M6",
        "Category": "Photography/Cameras",
        "Purchase Location": "KEH",
        "Condition Notes": "brassing\nworn lugs",
        "Serial Number": "1234567",
        "Notes": "line one\nline two",
        "Sold At": "Reverb",
        "Sale Note": "with the strap\nand the box",
    ]

    /// As `itemText`, for the wish.
    private let wishText = [
        "Name": "Leica Q2",
        "Category": "Photography/Cameras",
        "Notes": "black\nwith the grip",
    ]

    /// Far from UTC and from any American device zone, so a comparison that
    /// drops the zone it is handed lands on another day.
    private let tokyo = TimeZone(identifier: "Asia/Tokyo")!

    /// Tokyo midnight unless an hour is given — what a date cell reads as.
    private func instant(_ year: Int, _ month: Int, _ day: Int, hour: Int = 0) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = tokyo
        return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    /// The outcomes of a file whose rows are numbered from 2, as the
    /// spreadsheet shows them.
    private func outcomes(
        _ ids: [Cell<UUID>], stored: [UUID: Int] = [:], refused: [UUID: String] = [:]
    ) -> [ImportMatching.Outcome] {
        ImportMatching.outcomes(
            ids: ids.enumerated().map { (rowNumber: $0.offset + 2, troveID: $0.element) },
            storedCounts: stored,
            refused: refused
        )
    }

    /// `text` lays stored values over `itemText`, by column.
    private func itemRecord(
        sold: Bool = false, hour: Int = 15, text: [String: String] = [:]
    ) -> ItemExportRecord {
        let text = itemText.merging(text) { _, new in new }
        return ItemExportRecord(
            name: text["Name"]!,
            categoryPath: text["Category"]!,
            purchasePriceCents: 290_000,
            currencyCode: "GBP",
            purchaseDate: instant(2019, 3, 9, hour: hour),
            purchaseLocation: text["Purchase Location"],
            currentValueCents: 345_000,
            desireToKeep: 5,
            conditionRawValue: "good",
            conditionNotes: text["Condition Notes"],
            serialNumber: text["Serial Number"],
            notes: text["Notes"],
            reverbProductID: 160_322,
            year: 1984,
            soldDate: sold ? instant(2025, 8, 2, hour: hour) : nil,
            salePriceCents: sold ? 310_000 : nil,
            saleLocation: sold ? text["Sold At"] : nil,
            saleNote: sold ? text["Sale Note"] : nil,
            bought: .used,
            troveID: codeA,
            firstPhotoID: nil,
            firstPhotoAttribution: nil
        )
    }

    /// What a row changes on `record`: the cells are `itemRecord()`'s own —
    /// the sale's too when `record` is sold — with `changes` laid over them.
    private func itemChanges(
        _ changes: [String: String] = [:], against record: ItemExportRecord? = nil
    ) throws -> ItemChanges {
        let record = record ?? itemRecord()
        let row = try itemRow(changes, sold: record.soldDate != nil)
        return row.changes(against: record, category: text(row.category), timeZone: tokyo)
    }

    private func itemRow(_ changes: [String: String], sold: Bool = false) throws -> ItemImportRow {
        var byHeader = [
            "Purchase Price": "2900.00",
            "Currency": "GBP",
            "Purchase Date": "2019-03-09",
            "Current Value": "3450.00",
            "Desire to Keep": "5",
            "Condition": "good",
            "Reverb Product ID": "160322",
            "Year": "1984",
            "Sold Date": sold ? "2025-08-02" : "",
            "Sale Price": sold ? "3100.00" : "",
            "Bought": "used",
            "Trove ID": codeA.uuidString,
        ]
        byHeader.merge(itemText) { _, text in text }
        if !sold {
            byHeader["Sold At"] = ""
            byHeader["Sale Note"] = ""
        }
        byHeader.merge(changes) { _, new in new }
        return try itemRow(cells: ExportSchema.itemHeaders.map { byHeader[$0]! })
    }

    private func itemRow(cells: [String]) throws -> ItemImportRow {
        let sheet = try ImportSchema.itemsSheet(
            from: [CSVRow(number: 1, cells: ExportSchema.itemHeaders), CSVRow(number: 2, cells: cells)],
            timeZone: tokyo, locale: Locale(identifier: "en_US")
        )
        return try #require(sheet.rows.first)
    }

    private func wishRecord(hour: Int = 15, text: [String: String] = [:]) -> WishlistExportRecord {
        let text = wishText.merging(text) { _, new in new }
        return WishlistExportRecord(
            name: text["Name"]!,
            categoryPath: text["Category"]!,
            estimatedCostCents: 425_000,
            currencyCode: "GBP",
            desireToOwn: 3,
            createdAt: instant(2025, 11, 4, hour: hour),
            notes: text["Notes"],
            reverbProductID: 160_322,
            year: 2019,
            lookingFor: .used,
            troveID: codeA,
            firstPhotoID: nil,
            firstPhotoAttribution: nil
        )
    }

    private func wishChanges(
        _ changes: [String: String] = [:], against record: WishlistExportRecord? = nil
    ) throws -> WishlistChanges {
        let row = try wishRow(changes)
        return row.changes(against: record ?? wishRecord(), category: text(row.category), timeZone: tokyo)
    }

    private func wishRow(_ changes: [String: String]) throws -> WishlistImportRow {
        var byHeader = [
            "Estimated Cost": "4250.00",
            "Currency": "GBP",
            "Desire to Own": "3",
            "Added": "2025-11-04",
            "Reverb Product ID": "160322",
            "Year": "2019",
            "Looking For": "used",
            "Trove ID": codeA.uuidString,
        ]
        byHeader.merge(wishText) { _, text in text }
        byHeader.merge(changes) { _, new in new }
        return try wishRow(cells: ExportSchema.wishlistHeaders.map { byHeader[$0]! })
    }

    private func wishRow(cells: [String]) throws -> WishlistImportRow {
        let sheet = try ImportSchema.wishlistSheet(
            from: [CSVRow(number: 1, cells: ExportSchema.wishlistHeaders), CSVRow(number: 2, cells: cells)],
            timeZone: tokyo, locale: Locale(identifier: "en_US")
        )
        return try #require(sheet.rows.first)
    }

    /// The category cell as the store hands it over when no casing differs.
    private func text(_ cell: Cell<String>) -> String? {
        if case .value(let text) = cell { return text }
        return nil
    }
}
