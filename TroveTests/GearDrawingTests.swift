import CoreGraphics
import Foundation
import SwiftData
import SwiftUI
import Testing
@testable import Trove

/// `025` G22: the category and the name choose the right drawing.
///
/// Mutations, each red on its own: a phrase matched inside a word; the path
/// read from its first part; the name asked before the path; no plurals, or none in `ies`; the
/// audio exception off; the computer exception off; a general word never
/// leaving the choice to the name; the name matched against the whole table
/// there; a general word ranked with or above the specific ones; the
/// longest not first; the last not before the first; accents kept; a model never
/// skipped beside other gear.
@Suite("Gear drawing")
struct GearDrawingTests {
    @Test(arguments: [
        // Cameras: a general category, and the name says which.
        ("Photography/Cameras", "Hasselblad 500C/M", GearDrawing.slr),
        ("Photography/Cameras", "Olympus OM-1", .slr),
        ("Photography/Cameras", "Leica M6", .range),
        ("Photography/Cameras", "Leica M10-R", .range),
        ("Photography/Cameras", "Contax T2", .compact),
        ("Photography/Cameras", "Contax G2", .range),
        ("Photography/Cameras", "Ricoh GR III", .compact),
        ("Photography/Cameras", "Fujifilm X100V", .compact),
        // The name never takes a thing out of its family.
        ("Photography/Cameras", "Leica M6 case", .range),
        ("Photography/Cameras", "Contax T2 with strap and bag", .compact),
        ("Photography/Cameras", "Nikon F3 with 50mm lens", .slr),
        ("Photography/Cameras/Medium format", "Mamiya 7 II", .range),
        ("Photography/Cameras/Medium format", "Pentax 67", .slr),
        ("Photography/Film bodies", "Leica M3", .range),
        ("Photography/Film bodies", "Nikon F3", .slr),
        ("Leica/Cameras", "Leica M4-P", .range),
        ("Caméras", "Contax T3", .compact),
        ("CAMÉRAS", "Nikon F3", .slr),
        // A specific category isn't asked twice.
        ("Photography/Rangefinder Cameras", "Contax T2", .range),
        ("Photography/Mirrorless", "Leica M6", .slr),
        ("Cameras/Compacts", "Leica M6", .compact),
        ("Cameras/Point and shoot", "Olympus", .compact),
        // A model in the path, alone and beside something that isn't a camera.
        ("Cameras/Leica M", "Something", .range),
        ("Leica M", "Something", .range),
        ("Lenses/Leica M", "Summicron 50mm", .lens),
        ("Lenses/Leica M", "Leica M6", .lens),
        ("Leica M/Lenses", "Summicron 50mm", .lens),

        // What goes with a camera.
        ("Photography/Lenses", "Leica Noctilux-M 50mm", .lens),
        ("Photography/Camera Lenses", "Nikkor 50mm", .lens),
        ("Photography/Camera Bags", "Billingham Hadley", .bag),
        ("Photography/Pouches", "Peak Design", .bag),
        ("Photography/Tripods", "Gitzo", .tripod),
        ("Photography/Tripod Heads", "Arca-Swiss", .head),
        ("Photography/Tripods/Ball heads", "RRS BH-55", .head),
        ("Photography/L-Brackets", "RRS", .clamp),
        ("Photography/Lighting/Light stands", "Avenger", .tripod),

        // Guitars.
        ("Music/Guitars", "Fender Telecaster", .strat),
        ("Music/Guitars/Electric", "Fender Telecaster", .strat),
        ("Music/Guitars", "Gibson Les Paul Standard", .lespaul),
        ("Music/Guitars/Electric", "Gibson Les Paul Standard", .lespaul),
        ("Music/Electric Guitars", "Gibson SG", .lespaul),
        ("Music/Guitars", "Gibson Les Paul with gig bag", .lespaul),
        ("Music/Basses", "Fender Precision", .strat),
        ("Music/Ukuleles", "Kala", .strat),
        ("Music/Electric Guitar Amps", "Fender Blues Junior", .amp),
        ("Music/Guitar pedals", "Klon Centaur", .pedal),
        ("Music/Keyboard cases", "Gator", .case),
        ("Music/Bagpipes", "Great Highland", .case),

        // Amps and the words an audio category turns.
        ("Music/Amps", "Vox AC15C1", .amp),
        ("Music/Amps/Heads", "Marshall JCM800", .amp),
        ("Audio/Amps", "Naim Nait", .hifi),
        ("Audiophile/Amplifiers", "Naim Nait", .hifi),
        ("Hi-Fi/Amps", "Naim Nait", .hifi),
        ("Audio/Guitar amps", "Vox AC15C1", .amp),
        ("Audio", "Quad amplifier", .hifi),
        ("Audio/Preamps", "Naim", .hifi),
        ("Studio/Preamps", "Neve 1073", .hifi),
        ("Audio/Monitors", "Genelec 8030", .speaker),
        ("Desk/Monitors", "Dell U2720Q", .display),
        ("Studio/Studio monitors", "Genelec 8030", .speaker),

        // The rest of audio, and computers.
        ("Audio/Headphones", "Sennheiser HD 650", .headphones),
        ("Audio/In-ear monitors", "Shure SE846", .headphones),
        ("Audio/Headphone amps", "Schiit Magni", .hifi),
        ("Audio/Turntables", "Rega Planar 3", .turntable),
        ("Audio/Speakers", "KEF LS50", .speaker),
        ("Audio/DACs", "Chord Qutest", .hifi),
        ("Audio/Microphones", "Shure SM7B", .mic),
        ("Music/Keyboards", "Nord Stage", .keyboard),
        ("Music/Synths", "Juno-106", .keyboard),
        ("Computers/Keyboards", "HHKB", .computer),
        ("Computers/Displays", "Studio Display", .display),
        ("Computers/Batteries", "Anker", .computer),

        // No category that says anything, so the name does.
        ("Photography", "Leica M6", .range),
        ("Photography", "Nikon camera", .slr),
        ("Photography/Photography", "Tele-Elmarit lens", .lens),
        ("", "Rega turntable", .turntable),
        ("", "", .case),
        ("Home/Lamps", "Tizio", .case),
        ("Watches", "Omega", .case),
        ("Cases", "Pelican 1510", .case),
    ])
    func theCategoryAndTheNameChooseIt(path: String, name: String, expected: GearDrawing) {
        #expect(GearDrawing.matching(categoryPath: path, name: name) == expected, "\"\(path)\", \"\(name)\"")
    }
}

/// `025` G24: a drawing is never stored, exported or spoken.
@Suite("A gear drawing is never data", .serialized)
struct GearDrawingIsNeverDataTests {
    /// An item saved without a photo has none, its export record names none and
    /// its PDF page draws no image. The same item with a photo shows that the
    /// page would.
    ///
    /// Its mutation: the form's save given a rendered drawing as a photo → red.
    @Test func anItemWithoutAPhotoIsSavedAndExportedWithoutOne() async throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        let form = ItemFormViewModel(modelContext: context, photoService: StockPhotoServiceSpy(), noticeStore: PhotoNoticeStoreFake())
        form.name = "Leica M6"
        form.categoryPath = "Photography/Cameras"
        form.purchasePrice = 2_950
        try #require(form.save(), "the form didn't save: \(form.validationErrors)")
        let item = try #require(try context.fetch(FetchDescriptor<Item>()).first)

        #expect((item.photos ?? []).isEmpty)
        #expect(try context.fetch(FetchDescriptor<Photo>()).isEmpty)
        let record = ItemExportRecord(item: item)
        #expect(record.firstPhotoID == nil && record.firstPhotoAttribution == nil)
        #expect(try await images(in: record, from: container) == 0)

        item.photos = [Photo(imageData: try Self.png())]
        try context.save()
        #expect(try await images(in: ItemExportRecord(item: item), from: container) == 1, "a photo isn't found either")
    }

    /// VoiceOver finds the row and the page, and no picture on either.
    ///
    /// Its mutation: the drawing's `accessibilityHidden` removed → red, on the
    /// page. A row stays green, because a mask's image is no element either way.
    @Test func aRowAndAPageHaveNoImageElement() async throws {
        let container = try makeInMemoryContainer()
        let item = Item(name: "Leica M6", categoryPath: "Photography/Cameras", purchasePriceCents: 295_000)
        container.mainContext.insert(item)

        let list = try ScreenHost(over: container, height: 812) {
            NavigationStack { ItemListView(modelContext: container.mainContext) }
        }
        defer { list.close() }
        _ = try await list.texts(awaiting: ["Leica M6"])
        // The search field's own glyph.
        expectNoPicture(in: await list.elements(), of: "the list", besides: ["Search"])

        let page = try ScreenHost(over: container, height: 812) {
            NavigationStack { ItemDetailView(modelContext: container.mainContext, itemID: item.id) }
        }
        defer { page.close() }
        _ = try await page.texts(awaiting: ["Leica M6"])
        expectNoPicture(in: await page.elements(), of: "the page")
    }

    private func expectNoPicture(in elements: [NSObject], of screen: String, besides known: [String] = []) {
        let labels = elements.map { $0.accessibilityLabel ?? "" }
        #expect(labels.contains { $0.contains("Leica M6") }, "\(screen) wasn't found: \(labels)")
        // A symbol with an action is a control, not a picture.
        let pictures = elements
            .filter { $0.accessibilityTraits.contains(.image) && !$0.accessibilityTraits.contains(.button) }
            .map { $0.accessibilityLabel ?? "" }
        #expect(pictures == known, "\(screen) has the pictures \(pictures)")
        #expect(!labels.contains { $0.localizedCaseInsensitiveContains("range") || $0.contains("photos") }, "\(screen) says \(labels)")
    }

    /// How many images the item's PDF pages draw.
    private func images(in record: ItemExportRecord, from container: ModelContainer) async throws -> Int {
        let scratch = FileManager.default.temporaryDirectory.appending(path: "GearDrawing-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: scratch) }
        let cover = CoverSummary(
            title: "Owned Items", coverageLabel: "All items", generatedAt: .now, itemCount: 1,
            totals: .items(currentValueCents: 0, paidCents: 295_000, unvaluedCount: 1)
        )
        let url = try await FileExportService(container: container, directory: scratch).exportPDF(
            PDFDocumentModel(cover: cover, entries: [PDFEntry(record: record)]), filename: "drawing.pdf"
        )
        let pdf = try #require(CGPDFDocument(url as CFURL))
        try #require(pdf.numberOfPages == 2)
        return (1...pdf.numberOfPages).map { Self.images(on: pdf.page(at: $0)) }.reduce(0, +)
    }

    private static func images(on page: CGPDFPage?) -> Int {
        var resources: CGPDFDictionaryRef?
        var objects: CGPDFDictionaryRef?
        guard let dictionary = page?.dictionary,
              CGPDFDictionaryGetDictionary(dictionary, "Resources", &resources), let resources,
              CGPDFDictionaryGetDictionary(resources, "XObject", &objects), let objects
        else { return 0 }
        var count = 0
        CGPDFDictionaryApplyBlock(objects, { _, object, _ in
            var stream: CGPDFStreamRef?
            var kind: UnsafePointer<CChar>?
            if CGPDFObjectGetValue(object, .stream, &stream), let stream, let entry = CGPDFStreamGetDictionary(stream),
               CGPDFDictionaryGetName(entry, "Subtype", &kind), let kind, String(cString: kind) == "Image" {
                count += 1
            }
            return true
        }, nil)
        return count
    }

    private static func png() throws -> Data {
        let renderer = ImageRenderer(content: Rectangle().frame(width: 24, height: 24))
        return try #require(renderer.uiImage?.pngData())
    }
}
