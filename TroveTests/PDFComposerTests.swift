import CoreGraphics
import Foundation
import ImageIO
import PDFKit
import SwiftData
import Testing
import UniformTypeIdentifiers
@testable import Trove

/// Guards over the composer's output, read back through `PDFKit` — an Apple
/// framework used on the test side only; the production module stays
/// CG/CT/ImageIO. Text assertions go through `page.string`, so what's
/// checked is extractable text — which is also what makes the document
/// searchable for the user.
struct PDFComposerTests {
    private let generated = Date(timeIntervalSince1970: 1_787_000_000)

    private func itemsCover(unvaluedCount: Int = 1) -> CoverSummary {
        CoverSummary(
            title: "Owned Items",
            coverageLabel: "All items",
            generatedAt: generated,
            itemCount: 3,
            totals: .items(currentValueCents: 443_000, paidCents: 397_000, unvaluedCount: unvaluedCount)
        )
    }

    private func soldCover(itemCount: Int = 2) -> CoverSummary {
        CoverSummary(
            title: "Sold Items",
            coverageLabel: "All items",
            generatedAt: generated,
            itemCount: itemCount,
            totals: .sold(proceedsCents: 240_000, paidCents: 205_000, realisedDeltaCents: 35_000)
        )
    }

    private func wishlistCover() -> CoverSummary {
        CoverSummary(
            title: "Wishlist",
            coverageLabel: "Category: Amps",
            generatedAt: generated,
            itemCount: 4,
            totals: .wishlist(estimatedCostCents: 105_000)
        )
    }

    private func page(_ index: Int, of document: PDFDocumentModel) throws -> String {
        let data = try PDFComposer.render(document)
        let pdf = try #require(PDFDocument(data: data))
        return try #require(pdf.page(at: index)?.string)
    }

    // MARK: - Validity

    @Test func rendersAValidOnePageCoverOnlyPDF() throws {
        let data = try PDFComposer.render(PDFDocumentModel(cover: itemsCover(), entries: []))
        let pdf = try #require(PDFDocument(data: data))
        #expect(pdf.pageCount == 1)
    }

    // MARK: - Cover (T006)

    @Test func itemsCoverCarriesTitleMetaAndTotals() throws {
        let text = try page(0, of: PDFDocumentModel(cover: itemsCover(), entries: []))
        // The wordmark is tracked at 4pt, which PDFKit's extractor renders
        // as "T R O V E" — an artifact of wide kerning, not a drawing
        // defect. Collapsing spaces keeps the assertion about the letters
        // being real extractable text without pinning extractor behavior.
        #expect(text.replacingOccurrences(of: " ", with: "").contains("TROVE"))
        #expect(text.contains("Owned Items"))
        // The same local-day serialization the CSV uses, so the expectation
        // is computed the same way the composer computes it.
        #expect(text.contains("Generated \(ExportSchema.day(from: generated))"))
        #expect(text.contains("All items"))
        #expect(text.contains("3 items"))
        #expect(text.contains("TOTAL VALUE"))
        #expect(text.contains("$4,430"))
        #expect(text.contains("TOTAL PAID"))
        #expect(text.contains("$3,970"))
        #expect(text.contains("1 not yet valued"))
    }

    @Test func wishlistCoverTotalsEstimatedCostOnly() throws {
        let text = try page(0, of: PDFDocumentModel(cover: wishlistCover(), entries: []))
        #expect(text.contains("Wishlist"))
        #expect(text.contains("Category: Amps"))
        #expect(text.contains("4 wanted"))
        #expect(text.contains("TOTAL ESTIMATED COST"))
        #expect(text.contains("$1,050"))
        #expect(!text.contains("TOTAL PAID"))
        #expect(!text.contains("not yet valued"))
    }

    /// 014/G30: the sold document's cover is the same shapes with the sold
    /// side's words — TOTAL SOLD FOR where TOTAL VALUE sits, REALISED in
    /// `SaleCopy`'s wording, "N sold" for the count, and no floor note,
    /// because a sold item always has a price. Mutations: draw the `.items`
    /// labels from the `.sold` arm → red; draw the floor note → red; spell
    /// the count line "items" → red.
    @Test func soldCoverCarriesTheSaleTotalsAndNoFloorNote() throws {
        let text = try page(0, of: PDFDocumentModel(cover: soldCover(), entries: []))
        #expect(text.contains("Sold Items"))
        #expect(text.contains("All items"))
        #expect(text.contains("2 sold"))
        #expect(text.contains("TOTAL SOLD FOR"))
        #expect(text.contains("$2,400"))
        #expect(text.contains("TOTAL PAID"))
        #expect(text.contains("$2,050"))
        #expect(text.contains("REALISED"))
        // The words carry the sign — the print palette has no moss or rust.
        #expect(text.contains("+$350 vs paid"))
        #expect(!text.contains("TOTAL VALUE"))
        #expect(!text.contains("not yet valued"))
    }

    /// `025` G48's other half. A page's own text can't show it: PDFKit leaves the
    /// character out of what it reads back. Its mutation: the replacing dropped
    /// → red.
    @Test func aRealisedLossHasNoHiddenCharacter() {
        #expect(PDFComposer.realisedText(deltaCents: -35_000) == "\u{2212}$350 vs paid")
    }

    /// The count line reads for one sale as the items cover's does for one
    /// item — "1 sold", not "1 solds" or a bare figure.
    @Test func soldCoverCountLineIsSingularForOneSale() throws {
        let text = try page(0, of: PDFDocumentModel(cover: soldCover(itemCount: 1), entries: []))
        #expect(text.contains("1 sold"))
    }

    /// The floor note exists to keep the value figure honest; with nothing
    /// un-valued there's nothing to be honest about, and the line reading
    /// "0 not yet valued" would invent a caveat.
    @Test func fullyValuedItemsCoverOmitsTheFloorNote() throws {
        let text = try page(0, of: PDFDocumentModel(cover: itemsCover(unvaluedCount: 0), entries: []))
        #expect(!text.contains("not yet valued"))
    }

    // MARK: - Entries (T007)

    private func entry(
        name: String,
        paidCents: Int = 100_000,
        serial: String? = nil,
        notes: String? = nil
    ) -> PDFEntry {
        PDFEntry(record: ItemExportRecord(
            name: name,
            categoryPath: "Music/Guitars",
            purchasePriceCents: paidCents,
            currencyCode: "USD",
            purchaseDate: Date(timeIntervalSince1970: 1_700_000_000),
            purchaseLocation: nil,
            currentValueCents: 150_000,
            desireToKeep: 4,
            conditionRawValue: "good",
            conditionNotes: nil,
            serialNumber: serial,
            notes: notes,
            reverbProductID: nil,
            year: nil,
            soldDate: nil, salePriceCents: nil, saleLocation: nil, saleNote: nil,
            firstPhotoID: nil,
            firstPhotoAttribution: nil
        ))
    }

    private func render(entries: [PDFEntry]) throws -> PDFDocument {
        let data = try PDFComposer.render(PDFDocumentModel(cover: itemsCover(), entries: entries))
        return try #require(PDFDocument(data: data))
    }

    private func fullText(_ pdf: PDFDocument) -> String {
        (0..<pdf.pageCount).compactMap { pdf.page(at: $0)?.string }.joined(separator: "\n")
    }

    @Test func entriesStartOnTheirOwnPageWithTheFullFieldGrid() throws {
        let pdf = try render(entries: [entry(name: "Squier Classic Vibe 50s", serial: "SN-XYZ-001")])
        #expect(pdf.pageCount == 2)

        let text = try #require(pdf.page(at: 1)?.string)
        #expect(text.contains("MUSIC · GUITARS"))
        #expect(text.contains("Squier Classic Vibe 50s"))
        #expect(text.contains("PAID"))
        #expect(text.contains("$1,000"))
        #expect(text.contains("WORTH NOW"))
        #expect(text.contains("$1,500"))
        #expect(text.contains("BOUGHT"))
        // The entry's date renders through the same local-day serializer the
        // expectation uses, so this holds in any timezone.
        #expect(text.contains(ExportSchema.day(from: Date(timeIntervalSince1970: 1_700_000_000))))
        #expect(text.contains("DESIRE TO KEEP"))
        #expect(text.contains("4 / 5"))
        #expect(text.contains("CONDITION"))
        #expect(text.contains("Good"))
        #expect(text.contains("SERIAL NUMBER"))
        #expect(text.contains("SN-XYZ-001"))
        // Empty optionals are skipped, exactly as the detail screen filters
        // its empty rows.
        #expect(!text.contains("BOUGHT FROM"))
        #expect(!text.contains("CONDITION NOTES"))
    }

    @Test func pageCountGrowsWithEntriesAndNoEntryIsLost() throws {
        let names = (1...30).map { "Gear item \($0)" }
        let pdf = try render(entries: names.map { entry(name: $0) })
        #expect(pdf.pageCount > 3)

        let everything = fullText(pdf)
        for name in names {
            #expect(everything.contains(name), "\(name) missing from the document")
        }
    }

    /// The keep-together rule: the page that carries an entry's name also
    /// carries its first field row — an entry never opens as an orphaned
    /// title at the bottom of a page. Unique paid values identify each
    /// entry's first row; graduated notes lengths push successive entries
    /// across page boundaries so breaks land mid-list.
    @Test func anEntrysNameAndFirstFieldRowShareAPage() throws {
        let entries = (1...12).map { index in
            entry(
                name: "Gear item \(index)",
                paidCents: index * 111_100,
                notes: String(repeating: "Care and feeding notes, sentence \(index). ", count: index * 6)
            )
        }
        let pdf = try render(entries: entries)
        #expect(pdf.pageCount > 2)

        for (index, name) in (1...12).map({ ($0, "Gear item \($0)") }) {
            let pageWithName = try #require(
                (0..<pdf.pageCount).first { pdf.page(at: $0)?.string?.contains(name) == true },
                "\(name) missing from the document"
            )
            let pageText = try #require(pdf.page(at: pageWithName)?.string)
            let paid = (index * 111_100).formattedAsWholeCurrency(currencyCode: "USD")
            #expect(pageText.contains(paid), "\(name)'s first field row split onto another page")
        }
    }

    /// plan.md's mid-notes split: an entry taller than a page flows its
    /// notes across continuation pages and loses nothing off the end.
    @Test func pageLengthNotesFlowToContinuationPages() throws {
        // The marker must be one unbreakable token: CoreText line-breaks at
        // hyphens, and PDFKit renders the wrap as a newline — a hyphenated
        // marker straddling a line boundary fails contains() while sitting
        // exactly where it should (found the diagnostic way, 2026-08-30).
        let notes = String(repeating: "The quick brown fox appraises the lazy amplifier. ", count: 400)
            + "ENDOFNOTESMARKER"
        let pdf = try render(entries: [entry(name: "Verbose amp", notes: notes)])
        #expect(pdf.pageCount >= 4)

        let lastPage = try #require(pdf.page(at: pdf.pageCount - 1)?.string)
        #expect(lastPage.contains("ENDOFNOTESMARKER"))
    }

    // MARK: - The 002 carve-out (T016a)

    /// The PDF presents what the person reads; the Reverb product id and the
    /// year are keys the CSV carries so a re-import restores the match and
    /// the narrowing (spec criterion 19). Neither may appear as a label, a
    /// value, or rendered text — and neither may the fetched figures, which
    /// the record type doesn't carry at all. Mutation: add a `PDFField` for
    /// either and this goes red.
    @Test func theEntryNeverCarriesTheReverbIdentifier() throws {
        let matched = ItemExportRecord(
            name: "Martin D-18",
            categoryPath: "Music/Guitars/Acoustic",
            purchasePriceCents: 229_900,
            currencyCode: "USD",
            purchaseDate: Date(timeIntervalSince1970: 1_700_000_000),
            purchaseLocation: "Local shop",
            currentValueCents: 260_000,
            desireToKeep: 5,
            conditionRawValue: "good",
            conditionNotes: "pick wear",
            serialNumber: "2214782",
            notes: "The keeper",
            reverbProductID: 182_769,
            year: 1984,
            soldDate: nil, salePriceCents: nil, saleLocation: nil, saleNote: nil,
            firstPhotoID: nil,
            firstPhotoAttribution: nil
        )
        let wanted = WishlistExportRecord(
            name: "Deluxe Reverb Reissue",
            categoryPath: "Music/Amps",
            estimatedCostCents: 124_999,
            currencyCode: "USD",
            desireToOwn: 3,
            createdAt: Date(timeIntervalSince1970: 1_700_000_000),
            notes: nil,
            reverbProductID: 232,
            year: 1966,
            firstPhotoID: nil,
            firstPhotoAttribution: nil
        )

        let entries = [PDFEntry(record: matched), PDFEntry(record: wanted)]
        for entry in entries {
            for field in entry.fields {
                // "Reverb" as a word: the wanted item is literally named
                // "Deluxe Reverb Reissue", so the *name* is exempt — it is
                // the person's own text, not the identifier.
                #expect(!field.label.contains("Reverb"), "\(field.label)")
                #expect(!field.label.contains("Year"), "\(field.label)")
                for digits in ["182769", "232", "1984", "1966"] {
                    #expect(!field.value.contains(digits), "\(field.label) = \(field.value)")
                }
            }
        }

        let text = fullText(try render(entries: entries))
        #expect(text.contains("Martin D-18"))
        for digits in ["182769", "1984", "1966"] {
            #expect(!text.contains(digits), "\(digits)")
        }
    }

    // MARK: - Photos (T008)

    /// A deliberately incompressible JPEG: random noise defeats both JPEG
    /// and the PDF's lossless compression, so a full-resolution embed is
    /// enormous and the size-bound test below can genuinely fail.
    private func noiseJPEG(side: Int) throws -> Data {
        var seed: UInt64 = 0x9E37_79B9_7F4A_7C15
        var bytes = [UInt8](repeating: 0, count: side * side * 4)
        for index in bytes.indices {
            seed ^= seed << 13
            seed ^= seed >> 7
            seed ^= seed << 17
            bytes[index] = UInt8(truncatingIfNeeded: seed)
        }
        for index in stride(from: 3, to: bytes.count, by: 4) {
            bytes[index] = 255
        }

        let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        let context = try #require(CGContext(
            data: &bytes,
            width: side,
            height: side,
            bitsPerComponent: 8,
            bytesPerRow: side * 4,
            space: space,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        let image = try #require(context.makeImage())

        let out = NSMutableData()
        let destination = try #require(CGImageDestinationCreateWithData(
            out, UTType.jpeg.identifier as CFString, 1, nil
        ))
        CGImageDestinationAddImage(
            destination,
            image,
            [kCGImageDestinationLossyCompressionQuality: 0.9] as CFDictionary
        )
        #expect(CGImageDestinationFinalize(destination))
        return out as Data
    }

    private func scratchDirectory() -> URL {
        FileManager.default.temporaryDirectory
            .appending(path: "PDFComposerTests-\(UUID().uuidString)", directoryHint: .isDirectory)
    }

    /// The downsampling guard (plan.md's Photos section): five items with
    /// large, incompressible photos must produce a bounded file — bypassing
    /// the ImageIO thumbnail decode balloons this by an order of magnitude.
    /// The bare-render comparison proves the photos genuinely embedded.
    @Test func photosEmbedDownsampledAndBoundTheFileSize() async throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let jpeg = try noiseJPEG(side: 2200)

        var records: [ItemExportRecord] = []
        for index in 1...5 {
            let item = Item(
                name: "Camera \(index)",
                categoryPath: "Photography",
                purchasePriceCents: 100_000,
                photos: [Photo(imageData: jpeg)]
            )
            context.insert(item)
            try context.save()
            records.append(ItemExportRecord(item: item))
        }
        let document = PDFDocumentModel(
            cover: itemsCover(),
            entries: records.map { PDFEntry(record: $0) }
        )

        let scratch = scratchDirectory()
        defer { try? FileManager.default.removeItem(at: scratch) }
        let service = FileExportService(container: container, directory: scratch)
        let url = try await service.exportPDF(document, filename: "photos.pdf")

        let size = try #require(
            try FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int
        )
        #expect(size < 3_000_000, "PDF is \(size) bytes — the downsampling regressed")

        let bare = try PDFComposer.render(document)
        #expect(size > bare.count + 100_000, "photos never embedded — the bound proves nothing")

        let pdf = try #require(PDFDocument(data: try Data(contentsOf: url)))
        #expect(pdf.pageCount >= 2)
    }

    /// The deleted-mid-export race, deterministically: an identifier minted
    /// in a store the service can't see resolves to nothing — the entry
    /// renders photo-free instead of crashing or vanishing.
    @Test func anUnresolvablePhotoIdentifierKeepsTheEntryPhotoFree() async throws {
        let foreign = try makeInMemoryContext()
        let ghost = Item(
            name: "Ghost camera",
            categoryPath: "Photography",
            purchasePriceCents: 50_000,
            photos: [Photo(imageData: Data([0x01]))]
        )
        foreign.insert(ghost)
        try foreign.save()

        let record = ItemExportRecord(item: ghost)
        #expect(record.firstPhotoID != nil)

        let scratch = scratchDirectory()
        defer { try? FileManager.default.removeItem(at: scratch) }
        let service = FileExportService(container: try makeInMemoryContainer(), directory: scratch)
        let url = try await service.exportPDF(
            PDFDocumentModel(cover: itemsCover(), entries: [PDFEntry(record: record)]),
            filename: "ghost.pdf"
        )

        let pdf = try #require(PDFDocument(data: try Data(contentsOf: url)))
        let text = fullText(pdf)
        #expect(text.contains("Ghost camera"))
        #expect(text.contains("PAID"))
    }

    // MARK: - The recorded example (025 G17)

    /// Noon in UTC on a day of 2026, counted from January 1.
    private func noon(_ daysIntoTheYear: Int) -> Date {
        Date(timeIntervalSince1970: 1_767_268_800 + Double(daysIntoTheYear) * 86_400)
    }

    private static let sentences = [
        "Bought from the first owner, who kept it in its case and played it on Sundays.",
        "The case is original and one of its latches is stiff.",
        "Fret wear is light up to the fifth, and there is none above it.",
        "It was set up in the spring with a new nut, and the action has stayed low since.",
        "There is a small finish chip behind the headstock, about the size of a grain of rice.",
        "The receipt, the hang tag and the spare tuner button are in the case pocket.",
        "Humidity has been held between 45 and 50 percent, with a pack in the case all winter.",
    ]

    private static func note(sentences count: Int) -> String {
        (0..<count).map { sentences[$0 % sentences.count] }.joined(separator: " ")
    }

    private func owned(
        _ name: String,
        category: String,
        paid: Int,
        worth: Int?,
        condition: String,
        conditionNotes: String? = nil,
        serial: String? = nil,
        notes: String? = nil,
        from: String? = nil,
        sale: (date: Date, cents: Int, place: String, note: String)? = nil,
        photo: PersistentIdentifier? = nil,
        credit: StockPhotoAttribution? = nil
    ) -> PDFEntry {
        PDFEntry(record: ItemExportRecord(
            name: name, categoryPath: category, purchasePriceCents: paid, currencyCode: "USD",
            purchaseDate: noon(40), purchaseLocation: from, currentValueCents: worth,
            desireToKeep: 4, conditionRawValue: condition, conditionNotes: conditionNotes,
            serialNumber: serial, notes: notes, reverbProductID: nil, year: nil,
            soldDate: sale?.date, salePriceCents: sale?.cents, saleLocation: sale?.place, saleNote: sale?.note,
            bought: .used, firstPhotoID: photo, firstPhotoAttribution: credit
        ))
    }

    private func wanted(_ name: String, category: String, cost: Int, notes: String?) -> PDFEntry {
        PDFEntry(record: WishlistExportRecord(
            name: name, categoryPath: category, estimatedCostCents: cost, currencyCode: "USD",
            desireToOwn: 2, createdAt: noon(122), notes: notes, reverbProductID: nil, year: nil,
            lookingFor: .used, firstPhotoID: nil, firstPhotoAttribution: nil
        ))
    }

    /// Short notes and long ones, a photo with its credit, sales, an item
    /// without a value, and wanted items.
    private func exampleEntries() throws -> [PDFEntry] {
        let context = try makeInMemoryContext()
        let photo = Photo(imageData: Data([0x01]))
        context.insert(photo)
        try context.save()
        let credit = StockPhotoAttribution(
            author: "A. Sample", licenseName: "CC BY-SA 4.0", sourceURL: URL(string: "https://example.com")!
        )
        return [
            owned("Harbor 000-18 Acoustic", category: "Music/Guitars/Acoustic", paid: 229_900, worth: 260_000,
                  condition: "very good", serial: "HB-2214782", notes: Self.note(sentences: 3), from: "Local shop",
                  photo: photo.persistentModelID, credit: credit),
            owned("Kestrel 35 Rangefinder", category: "Photography/Cameras", paid: 84_500, worth: nil, condition: "good"),
            owned("Northfield Twelve-String Dreadnought with the Rosewood Back and the Factory Pickup",
                  category: "Music/Guitars/Acoustic", paid: 1_249_900, worth: 1_410_000, condition: "excellent",
                  conditionNotes: Self.note(sentences: 4), serial: "NF-12-00418", notes: Self.note(sentences: 45),
                  from: "An estate sale in the next town"),
            owned("Lark 50 mm Lens", category: "Photography/Lenses", paid: 42_000, worth: 39_500, condition: "good",
                  notes: Self.note(sentences: 1)),
            owned("Meridian Tube Amplifier", category: "Audio/Amplifiers", paid: 290_000, worth: 345_000,
                  condition: "good", notes: Self.note(sentences: 6),
                  sale: (noon(183), 320_000, "A listing online", "Shipped in the original carton")),
            owned("Sparrow Headphones", category: "Audio/Headphones", paid: 38_000, worth: 30_000, condition: "fair",
                  sale: (noon(228), 26_500, "A friend", "Picked up")),
            wanted("Alder 88 Stage Piano", category: "Music/Keyboards", cost: 124_999, notes: Self.note(sentences: 2)),
            wanted("Tern Medium Format Back", category: "Photography/Cameras", cost: 310_000, notes: nil),
            wanted("Quarry Turntable", category: "Audio/Turntables", cost: 91_000, notes: Self.note(sentences: 9)),
        ]
    }

    private func exampleData(cover: CoverSummary, entries: [PDFEntry]) throws -> Data {
        let jpeg = try noiseJPEG(side: 40)
        return try PDFComposer.render(PDFDocumentModel(cover: cover, entries: entries)) { _ in jpeg }
    }

    private struct DrawnLine {
        let size: CGFloat
        let x: CGFloat
        let baseline: CGFloat
        /// Every typeface with a letter in it. None in a recorded line.
        var faces: Set<String> = []

        init(size: CGFloat, x: CGFloat, baseline: CGFloat) {
            self.size = size
            self.x = x
            self.baseline = baseline
        }

        /// As `recordedLines` writes it.
        init(_ recorded: Substring) throws {
            let numbers = recorded.split { "@,".contains($0) }.compactMap { Double($0) }
            try #require(numbers.count == 3)
            self.init(size: numbers[0], x: numbers[1], baseline: numbers[2])
        }
    }

    /// Every line of text on every page, in the order it was drawn. Read from
    /// the drawing commands, because PDFKit's own positions drift down a page.
    private func drawnLines(in data: Data) throws -> [[DrawnLine]] {
        final class Found {
            var lines: [DrawnLine] = []
            var face = ""
        }
        let provider = try #require(CGDataProvider(data: data as CFData))
        let pdf = try #require(CGPDFDocument(provider))
        let table = try #require(CGPDFOperatorTableCreate())
        // `Tm` places each line: size 0 0 size x y.
        CGPDFOperatorTableSetCallback(table, "Tm") { scanner, info in
            var values = [CGPDFReal](repeating: 0, count: 6)
            guard values.indices.allSatisfy({ CGPDFScannerPopNumber(scanner, &values[$0]) }), let info else { return }
            let found = Unmanaged<Found>.fromOpaque(info).takeUnretainedValue()
            let line = DrawnLine(size: values[5], x: values[1], baseline: values[0])
            // A ligature is placed by itself, further along the same line.
            if let last = found.lines.last, last.size == line.size, last.baseline == line.baseline { return }
            found.lines.append(line)
        }
        // `Tf` picks a typeface by the page's own name for it, "/F1 1 Tf".
        CGPDFOperatorTableSetCallback(table, "Tf") { scanner, info in
            var size: CGPDFReal = 0, name: UnsafePointer<CChar>?
            guard CGPDFScannerPopNumber(scanner, &size), CGPDFScannerPopName(scanner, &name), let name, let info else { return }
            var font: CGPDFDictionaryRef?, face: UnsafePointer<CChar>?
            guard let resource = CGPDFContentStreamGetResource(CGPDFScannerGetContentStream(scanner), "Font", name),
                  CGPDFObjectGetValue(resource, .dictionary, &font), let font,
                  CGPDFDictionaryGetName(font, "BaseFont", &face), let face
            else { return }
            // "ABCDEF+" stands before the name of a face only partly in the file.
            Unmanaged<Found>.fromOpaque(info).takeUnretainedValue().face = String(String(cString: face).split(separator: "+").last ?? "")
        }
        for show in ["Tj", "TJ"] {
            CGPDFOperatorTableSetCallback(table, show) { _, info in
                guard let info else { return }
                let found = Unmanaged<Found>.fromOpaque(info).takeUnretainedValue()
                guard !found.lines.isEmpty else { return }
                found.lines[found.lines.count - 1].faces.insert(found.face)
            }
        }
        return try (1...pdf.numberOfPages).map { number in
            let page = try #require(pdf.page(at: number))
            let found = Found()
            let content = CGPDFContentStreamCreateWithPage(page)
            let scanner = CGPDFScannerCreate(content, table, Unmanaged.passUnretained(found).toOpaque())
            #expect(CGPDFScannerScan(scanner))
            return found.lines
        }
    }

    /// PDFKit breaks lines where the page does, and spaces tracked letters.
    private func withoutSpaces(_ text: String) -> String {
        text.filter { !$0.isWhitespace }
    }

    /// G17, criterion 13: this document reads and is laid out as it was with the
    /// typefaces before `025`. Every number was recorded with those, and none is
    /// to be recorded again from the new ones.
    ///
    /// Its mutations, each red: `PrintType.tracking` 0; the paragraph style
    /// removed from `styled`; 10.5 → 11 in `PrintType.text`.
    @Test func theExampleIsLaidOutAsItWasRecorded() throws {
        let entries = try exampleEntries()
        let data = try exampleData(cover: itemsCover(), entries: entries)
        let pdf = try #require(PDFDocument(data: data))
        let texts = (0..<pdf.pageCount).map { pdf.page(at: $0)?.string ?? "" }
        let pages = texts.map(withoutSpaces)

        try #require(pages.count == 6)
        #expect(entries.map { entry in pages.firstIndex { $0.contains(withoutSpaces(entry.name)) } } == [1, 1, 1, 2, 3, 3, 4, 4, 4])

        let everything = pages.joined()
        for entry in entries {
            let texts = [entry.eyebrow.uppercased(), entry.name, entry.photoCredit, entry.notes].compactMap(\.self)
                + entry.fields.flatMap { [$0.label.uppercased(), $0.value] }
            for text in texts {
                #expect(everything.contains(withoutSpaces(text)), "\(entry.name) lost \"\(text)\"")
            }
        }

        let labels = Set(entries.flatMap(\.fields).map { $0.label.uppercased() })
        let labelsByPage = texts.map { text in
            text.split(separator: "\n").compactMap { line in
                labels.filter { line.hasPrefix($0) }.max { $0.count < $1.count }
            }
        }
        #expect(labelsByPage.map(\.first) == [nil, "PAID", "DESIRE TO KEEP", "BOUGHT USED", "CURRENCY", nil])
        #expect(labelsByPage.map(\.last) == [nil, "BOUGHT FROM", "CURRENCY", "WORTH NOW", "ADDED", nil])

        let recorded = try Self.recordedLines.map { try $0.split(whereSeparator: \.isWhitespace).map(DrawnLine.init) }
        for (index, (now, before)) in zip(try drawnLines(in: data), recorded).enumerated() {
            #expect(now.count == before.count, "page \(index + 1) has \(now.count) lines, recorded with \(before.count)")
            for (line, was) in zip(now, before) {
                #expect(
                    // The new faces stand up to a point higher in the same line.
                    line.size == was.size && line.x == was.x && abs(line.baseline - was.baseline) <= 1,
                    "page \(index + 1): \(line), recorded as \(was)"
                )
            }
        }
    }

    /// The rest of G17, "in the new typefaces" (criterion 13): amounts are in
    /// the serif and what surrounds them in the sans, which no position shows,
    /// since both take the same room.
    ///
    /// Its mutations, each red: `.money` and `.text` the other way round in
    /// `fieldTexts`; the name, the notes or the labels in another face.
    @Test func theExampleIsInTheNewTypefaces() throws {
        let entries = try exampleEntries()
        let lines = try drawnLines(in: exampleData(cover: itemsCover(), entries: entries)).flatMap(\.self)
        let faces: [CGFloat: FontFace] = [
            26: .serifDisplay, 20: .serifSubhead, 15: .serifSubhead, 14: .serifSubhead,
            10: .sansRegular, 9.5: .sansRegular, 7.5: .sansMedium, 6.5: .sansRegular,
        ]
        for line in lines where line.size != 10.5 {
            #expect(try line.faces == [#require(faces[line.size]).rawValue], "\(line)")
        }

        // A field's name, then the lines its value takes beside it.
        var values: [Set<String>] = [], isNamed = false
        for line in lines {
            if line.size == 10.5, line.x > PDFComposer.margin {
                if isNamed { values.append([]) }
                values[values.count - 1].formUnion(line.faces)
            } else if line.size == 10.5 {
                #expect(line.faces == [FontFace.sansRegular.rawValue], "on the cover, \(line)")
            }
            isNamed = line.size == 7.5
        }
        let fields = entries.flatMap(\.fields)
        try #require(values.count == fields.count)
        #expect(fields.contains(where: \.isMoney) && !fields.allSatisfy(\.isMoney))
        for (field, drawn) in zip(fields, values) {
            #expect(drawn == [(field.isMoney ? FontFace.serifRegular : .sansRegular).rawValue], "\(field.label) is in \(drawn)")
        }
    }

    /// Every line of the example, a page to a string, in drawing order:
    /// size@column,baseline.
    private static let recordedLines = [
        """
        26@54,716 20@54,647.25 10.5@54,617.25 10.5@54,596.25 10.5@54,575.25 7.5@54,537.25 15@54,515.25
        7.5@54,486.25 15@54,464.25 9.5@54,433.25
        """,
        """
        6.5@426,596.25 6.5@426,587.25 7.5@54,698.25 14@54,678.25 7.5@54,655.25 10.5@160,654.25 7.5@54,634.25
        10.5@160,633.25 7.5@54,613.25 10.5@160,612.25 7.5@54,592.25 10.5@160,591.25 7.5@54,571.25
        10.5@160,570.25 7.5@54,550.25 10.5@160,549.25 7.5@54,529.25 10.5@160,528.25 7.5@54,508.25
        10.5@160,507.25 10@54,476.25 10@54,463.25 7.5@54,416.5 14@54,396.5 7.5@54,373.5 10.5@160,372.5
        7.5@54,352.5 10.5@160,351.5 7.5@54,331.5 10.5@160,330.5 7.5@54,310.5 10.5@160,309.5 7.5@54,289.5
        10.5@160,288.5 7.5@54,268.5 10.5@160,267.5 7.5@54,212.75 14@54,192.75 14@54,177.75 7.5@54,154.75
        10.5@160,153.75 7.5@54,133.75 10.5@160,132.75 7.5@54,112.75 10.5@160,111.75 7.5@54,91.75
        10.5@160,90.75 7.5@54,70.75 10.5@160,69.75
        """,
        """
        7.5@54,729 10.5@160,728 7.5@54,708 10.5@160,707 7.5@54,687 10.5@160,686 10.5@160,672 10.5@160,658
        10.5@160,644 7.5@54,624 10.5@160,623 10@54,592 10@54,579 10@54,566 10@54,553 10@54,540 10@54,527
        10@54,514 10@54,501 10@54,488 10@54,475 10@54,462 10@54,449 10@54,436 10@54,423 10@54,410 10@54,397
        10@54,384 10@54,371 10@54,358 10@54,345 10@54,332 10@54,319 10@54,306 10@54,293 10@54,280 10@54,267
        10@54,254 10@54,241 10@54,228 10@54,215 7.5@54,168.25 14@54,148.25 7.5@54,125.25 10.5@160,124.25
        7.5@54,104.25 10.5@160,103.25 7.5@54,83.25 10.5@160,82.25
        """,
        """
        7.5@54,729 10.5@160,728 7.5@54,708 10.5@160,707 7.5@54,687 10.5@160,686 10@54,655 7.5@54,608.25
        14@54,588.25 7.5@54,565.25 10.5@160,564.25 7.5@54,544.25 10.5@160,543.25 7.5@54,523.25
        10.5@160,522.25 7.5@54,502.25 10.5@160,501.25 7.5@54,481.25 10.5@160,480.25 7.5@54,460.25
        10.5@160,459.25 7.5@54,439.25 10.5@160,438.25 7.5@54,418.25 10.5@160,417.25 7.5@54,397.25
        10.5@160,396.25 7.5@54,376.25 10.5@160,375.25 7.5@54,355.25 10.5@160,354.25 10@54,323.25
        10@54,310.25 10@54,297.25 10@54,284.25 7.5@54,237.5 14@54,217.5 7.5@54,194.5 10.5@160,193.5
        7.5@54,173.5 10.5@160,172.5 7.5@54,152.5 10.5@160,151.5 7.5@54,131.5 10.5@160,130.5 7.5@54,110.5
        10.5@160,109.5 7.5@54,89.5 10.5@160,88.5 7.5@54,68.5 10.5@160,67.5
        """,
        """
        7.5@54,729 10.5@160,728 7.5@54,708 10.5@160,707 7.5@54,687 10.5@160,686 7.5@54,666 10.5@160,665
        7.5@54,610.25 14@54,590.25 7.5@54,567.25 10.5@160,566.25 7.5@54,546.25 10.5@160,545.25 7.5@54,525.25
        10.5@160,524.25 7.5@54,504.25 10.5@160,503.25 7.5@54,483.25 10.5@160,482.25 10@54,451.25
        10@54,438.25 7.5@54,391.5 14@54,371.5 7.5@54,348.5 10.5@160,347.5 7.5@54,327.5 10.5@160,326.5
        7.5@54,306.5 10.5@160,305.5 7.5@54,285.5 10.5@160,284.5 7.5@54,264.5 10.5@160,263.5 7.5@54,208.75
        14@54,188.75 7.5@54,165.75 10.5@160,164.75 7.5@54,144.75 10.5@160,143.75 7.5@54,123.75
        10.5@160,122.75 7.5@54,102.75 10.5@160,101.75 7.5@54,81.75 10.5@160,80.75
        """,
        """
        10@54,728 10@54,715 10@54,702 10@54,689 10@54,676 10@54,663
        """,
    ]
}
