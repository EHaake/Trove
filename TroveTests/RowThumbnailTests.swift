import CoreGraphics
import Foundation
import ImageIO
import SwiftUI
import Testing
import UniformTypeIdentifiers
@testable import Trove

/// Guards the two claims `RowThumbnail` makes that a reader would otherwise
/// have to take on trust — plan.md states both as prose.
///
/// Same instinct as the CloudKit schema test and the palette's contrast
/// guards: "every row keeps the same left edge whether or not it has a photo"
/// is a visual claim, and a visual claim is still a claim. Rendering the view
/// and measuring it is the check; reading the source and agreeing with it
/// isn't.
@Suite("Row thumbnail")
struct RowThumbnailTests {
    // MARK: - The reserved slot

    /// The standing rule for list-style screens: the slot is the same size
    /// with a photo and without, so a scroll has one left edge to read down.
    @Test func theSlotIsTheSameSizeWithAPhotoAndWithout() throws {
        let photo = Photo(imageData: try makePNGData(red: 0, green: 200, blue: 0))

        let empty = try renderedSize(RowThumbnail(photos: [], drawing: .range, categoryPath: "Photography"))
        let filled = try renderedSize(RowThumbnail(photos: [photo], drawing: .range, categoryPath: "Photography"))

        #expect(empty == filled)
        #expect(empty == CGSize(width: 56, height: 42))
    }

    /// A photo whose data won't decode falls back to the drawing rather
    /// than collapsing — the same state as having no photo at all, which is
    /// the case a `if let image` written slightly differently would drop.
    @Test func anUndecodablePhotoStillOccupiesTheSlot() throws {
        let corrupt = Photo(imageData: Data([0xDE, 0xAD, 0xBE, 0xEF]))

        let slot = try Drawing(RowThumbnail(photos: [corrupt], drawing: .range, categoryPath: "Photography"), .light, .large)

        #expect(slot.size == CGSize(width: 56, height: 42))
        let brass = try #require(ThemeColors.light.tints[.brass])
        #expect(slot.box(of: brass.line) != nil, "no drawing in its place")
    }

    /// With no photo, the drawing fills the prototype's 56 × 42 tile: its own
    /// ground, 8 pt corners, and the camera's body from 20 to 140 of 160 across.
    ///
    /// Its mutations: `soft` for the ground → red; the corner at 2 → red; the
    /// drawing at 48 → red; the slot 56 tall → red.
    @Test(arguments: [false, true])
    func theEmptySlotIsADrawingOnItsTile(isDark: Bool) throws {
        let theme: Theme = isDark ? .dark : .light
        let brass = try #require(theme.colors.tints[.brass])
        let slot = try Drawing(RowThumbnail(photos: [], drawing: .range, categoryPath: "Photography"), theme, .large)
        let tile = try #require(slot.box(of: brass.tile, within: 0.004), "no tile")
        #expect(tile.size == CGSize(width: 56, height: 42))
        #expect(slot.pixel(atX: 1.2, y: 1.2) != slot.pixel(atX: 28, y: 3), "the corner isn't cut")
        #expect(slot.pixel(atX: 3.5, y: 3.5) == slot.pixel(atX: 28, y: 3), "the corner is cut deeper than 8")

        let lines = try #require(slot.box(of: brass.line), "no lines in the tint")
        for (edge, expected) in [(lines.minX, 6.7), (lines.maxX, 49.3), (lines.minY, 9.8), (lines.maxY, 33.9)] {
            #expect(abs(edge - expected) < 0.7, "the lines stand in \(lines)")
        }
    }

    /// A sold thing's drawing is at 0.6, on the same ground, and its photo is
    /// not dimmed.
    ///
    /// Its mutations: `isSold` not passed on → red; the whole tile at 0.6 → red.
    @Test(arguments: [false, true])
    func aSoldDrawingIsFainterAndASoldPhotoIsNot(isDark: Bool) throws {
        let theme: Theme = isDark ? .dark : .light
        let brass = try #require(theme.colors.tints[.brass])
        let drawing = try Drawing(RowThumbnail(photos: [], drawing: .case, categoryPath: "Photography", isSold: true), theme, .large)
        #expect(drawing.box(of: brass.tile, within: 0.004)?.size == CGSize(width: 56, height: 42))
        // The case's lid line, at 60 of 120 down.
        let line = drawing.pixel(atX: 35, y: 21)
        let faint = GearDrawingAssetTests.blend(brass.line, [0.6], over: brass.tile)
        #expect(GearDrawingAssetTests.difference(line, faint) <= 2, "the line is \(line), not \(faint)")

        let photo = Photo(imageData: try makePNGData(red: 0, green: 200, blue: 0))
        let shown = try centrePixel(of: render(RowThumbnail(photos: [photo], drawing: .case, categoryPath: "Photography", isSold: true)))
        #expect(shown == (0, 200, 0), "the photo is dimmed to \(shown)")
    }

    /// A wanted thing's drawing is at 0.72 on the page itself, in an outline with
    /// the tile's corners. A photo of it has no outline.
    ///
    /// Its mutations: `isWanted` not passed on → red; no outline → red; the
    /// lines at full strength → red; the outline round the photo too → red.
    @Test(arguments: [false, true])
    func aWantedDrawingStandsInAnOutline(isDark: Bool) throws {
        let theme: Theme = isDark ? .dark : .light
        let brass = try #require(theme.colors.tints[.brass])
        let drawing = try Drawing(RowThumbnail(photos: [], drawing: .case, categoryPath: "Photography", isWanted: true), theme, .large)
        // Between the outline and the lines.
        #expect(Perceptual.distance(drawing.pixel(atX: 28, y: 3), theme.colors.page) < 0.004, "it has a ground of its own")
        for (x, y) in [(28.0, 0.5), (28, 41.5), (0.5, 21), (55.5, 21)] {
            #expect(Perceptual.distance(drawing.pixel(atX: x, y: y), theme.colors.rule) < 0.02, "no outline at \(x), \(y)")
        }
        #expect(Perceptual.distance(drawing.pixel(atX: 0.5, y: 0.5), theme.colors.rule) > 0.02, "the corner isn't round")
        let line = drawing.pixel(atX: 35, y: 21)
        let faint = GearDrawingAssetTests.blend(brass.line, [0.72], over: theme.colors.page)
        #expect(GearDrawingAssetTests.difference(line, faint) <= 2, "the line is \(line), not \(faint)")

        let photo = Photo(imageData: try makePNGData(red: 0, green: 200, blue: 0))
        let shown = try Drawing(RowThumbnail(photos: [photo], drawing: .case, categoryPath: "Photography", isWanted: true), theme, .large)
        #expect(shown.pixel(atX: 28, y: 0.5) == shown.pixel(atX: 28, y: 21), "the photo has an outline")
    }

    /// A width of its own keeps the shape. 58.5 tall is half a pixel at 3×, which
    /// the picture rounds up.
    @Test func theSlotCanBeWider() throws {
        let slot = RowThumbnail(photos: [], drawing: .range, categoryPath: "Photography", width: 78)
        #expect(try Drawing(slot, .light, .large).size == CGSize(width: 78, height: 58.5 + 1.0 / 6))
    }

    // MARK: - The tint

    /// Music is slate in every row, on its tile, and a wish's line is slate on
    /// the page.
    @Test(arguments: Row.allCases, [false, true])
    func aRowsDrawingHasItsCategorysTint(row: Row, isDark: Bool) throws {
        let theme: Theme = isDark ? .dark : .light
        let slate = try #require(theme.colors.tints[.slate])
        // Shown as a flight case, whose lid line is at (35, 21) of the slot.
        let (name, path) = ("Case", "Music/Cases")
        let picture: Drawing
        let strength: Double
        switch row {
        case .item: (picture, strength) = (try Drawing(ItemRow(item: Item(name: name, categoryPath: path)).frame(width: 323), theme, .large), 1)
        case .sold: (picture, strength) = (try Drawing(SoldItemRow(item: Item(name: name, categoryPath: path)).frame(width: 323), theme, .large), 0.6)
        case .sale:
            let row = SoldItemRow(item: Item(name: name, categoryPath: path), isAmongSales: true)
            (picture, strength) = (try Drawing(row.frame(width: 323), theme, .large), 1)
        case .wish: (picture, strength) = (try Drawing(WishlistRow(item: WishlistItem(name: name, categoryPath: path)).frame(width: 323), theme, .large), 0.72)
        }

        let ground = row == .wish ? theme.colors.page : slate.tile
        // The slot starts under the row's padding.
        let (tile, line) = (picture.pixel(atX: 28, y: 12 + 3), picture.pixel(atX: 35, y: 12 + 21))
        #expect(Perceptual.distance(tile, ground) < 0.004, "the ground is \(tile)")
        let wanted = GearDrawingAssetTests.blend(slate.line, [strength], over: ground)
        #expect(GearDrawingAssetTests.difference(line, wanted) <= 2, "the line is \(line), not \(wanted)")
    }

    /// The same photo in two categories is the same picture.
    @Test func aPhotoHasNoTint() throws {
        let photo = Photo(imageData: try makePNGData(red: 0, green: 200, blue: 0))
        let photography = try render(RowThumbnail(photos: [photo], drawing: .range, categoryPath: "Photography"))
        let music = try render(RowThumbnail(photos: [photo], drawing: .range, categoryPath: "Music"))
        #expect(try difference(between: photography, and: music) == nil)
        #expect(try centrePixel(of: music) == (0, 200, 0))
    }

    /// The app gives its pictures the tints of everything in the store. A wish
    /// in Photo takes brass, so the piece in Photography has another.
    @Test func theAppsPicturesHaveTheLibrarysTints() async throws {
        let tint = CategoryTints(keys: ["photo", "photography"]).tint(for: "photography")
        try #require(tint != .brass)
        let container = try makeInMemoryContainer()
        container.mainContext.insert(Item(name: "Leica M6", categoryPath: "Photography/Cameras"))
        container.mainContext.insert(WishlistItem(name: "Contax T2", categoryPath: "Photo/Cameras"))
        let host = try ScreenHost(over: container, height: 812) { ContentView() }
        defer { host.close() }
        host.set(.large)
        // Under its category, on the first page.
        _ = try await host.texts(awaiting: ["Photography"])

        let slot = CGRect(x: 26, y: 400, width: 56, height: 280)
        let picture = try Drawing(host.picture())
        let tile = try #require(ThemeColors.light.tints[tint]).tile
        #expect(Self.share(of: tile, in: slot, of: picture) > 0.05, "no tile in \(tint)")
        let brass = try #require(ThemeColors.light.tints[.brass]).tile
        #expect(Self.share(of: brass, in: slot, of: picture) < 0.01, "a tile in brass")
    }

    /// How much of a part of a picture is one color.
    private static func share(of color: Color, in part: CGRect, of picture: Drawing) -> Double {
        let points = stride(from: part.minY, to: part.maxY, by: 1).flatMap { y in
            stride(from: part.minX, to: part.maxX, by: 1).map { CGPoint(x: $0, y: y) }
        }
        let same = points.filter { Perceptual.distance(picture.pixel(atX: $0.x, y: $0.y), color) < 0.004 }
        return Double(same.count) / Double(points.count)
    }

    // MARK: - Which photo shows

    /// The thumbnail is the photo the user put first, not whichever the
    /// relationship handed back. SwiftData guarantees no ordering, so a row
    /// reading `photos.first` would show a different picture between launches
    /// — and would look right in every test that passed photos already sorted.
    ///
    /// So this passes them deliberately out of order: green is `sortOrder` 0
    /// but sits second in the array, red is `sortOrder` 1 and sits first.
    @Test func theThumbnailShowsTheFirstPhotoInTheUsersOrderNotTheArraysOrder() throws {
        let green = Photo(imageData: try makePNGData(red: 0, green: 200, blue: 0), sortOrder: 0)
        let red = Photo(imageData: try makePNGData(red: 200, green: 0, blue: 0), sortOrder: 1)

        let pixel = try centrePixel(of: try render(RowThumbnail(photos: [red, green], drawing: .range, categoryPath: "Photography")))

        #expect(pixel.green > 150, "Expected the sortOrder-0 photo; got \(pixel)")
        #expect(pixel.red < 100, "Expected the sortOrder-0 photo; got \(pixel)")
    }

    // MARK: - The stock mark (T011)

    /// A stock-only row draws the mark; an owned-leading row draws none, even
    /// when a stock photo trails (spec criterion 3, Decision 4a). Both rows
    /// render the same bright leading image, so the mark's dark ground is the
    /// only difference — found by locating the darkest pixel in the stock render
    /// (which must be the mark) and confirming that same spot is bright in the
    /// owned-leading render.
    ///
    /// **Mutation:** gate the overlay on `photos.contains { $0.source ==
    /// .fetched }` instead of `PhotoSelection.leadsWithStock` → the
    /// owned-leading corner goes dark → the `owned is bright` expectation red.
    @Test func theStockMarkRidesAStockLeadingRowButNotAnOwnedLeadingOne() throws {
        let brightPNG = try makePNGData(red: 255, green: 255, blue: 255)

        let stockOnly = [
            Photo.fetched(imageData: brightPNG, attribution: stockAttribution, sortOrder: 0)
        ]
        // Owned leads (sortOrder 0), stock trails (sortOrder 1) — passed out of
        // array order so the predicate must sort by sortOrder, not position.
        let ownedLeading = [
            Photo.fetched(imageData: brightPNG, attribution: stockAttribution, sortOrder: 1),
            Photo(imageData: brightPNG, source: .device, sortOrder: 0),
        ]

        // Over white, or the darkest pixel would be a rounded corner's clear one.
        let stockImage = try render(RowThumbnail(photos: stockOnly, drawing: .range, categoryPath: "Photography").background(Color.white))
        let ownedImage = try render(RowThumbnail(photos: ownedLeading, drawing: .range, categoryPath: "Photography").background(Color.white))

        // The darkest pixel of the stock render is the mark's ground.
        let mark = try darkestPixel(of: stockImage)
        #expect(mark.brightness < 350, "Expected the stock mark's dark ground; got \(mark)")

        // The same location in the owned-leading render is the bright image —
        // no mark there, because an owned photo leads.
        let ownedAtMark = try pixel(of: ownedImage, x: mark.x, y: mark.y)
        #expect(ownedAtMark.red + ownedAtMark.green + ownedAtMark.blue > 600,
                "Expected the bright leading image (no mark); got \(ownedAtMark)")
        #expect(
            try difference(between: stockImage, and: ownedImage) == CGRect(x: 4, y: 4, width: 16, height: 16),
            "the mark isn't 16 pt, 4 from the corner"
        )
    }

    // MARK: - The rows

    /// `sale` is a sold row among sales alone, which isn't faded.
    enum Row: CaseIterable { case item, sold, sale, wish }

    /// Each row chooses its drawing from its own category and its own name: a
    /// lens and two kinds of camera, told apart by the category and then by the
    /// name.
    ///
    /// Its mutations: `.case` in a row → red, that row; the name left out of a
    /// row's choice → red, that row.
    @Test(arguments: Row.allCases)
    func aRowDrawsItsOwnKindOfGear(row: Row) throws {
        func tile(_ path: String, _ name: String) throws -> CGImage {
            let drawn: CGImage
            switch row {
            case .item: drawn = try render(ItemRow(item: Item(name: name, categoryPath: path)).frame(width: 323))
            case .sold, .sale: drawn = try render(SoldItemRow(item: Item(name: name, categoryPath: path), isAmongSales: row == .sale).frame(width: 323))
            case .wish: drawn = try render(WishlistRow(item: WishlistItem(name: name, categoryPath: path)).frame(width: 323))
            }
            return try #require(drawn.cropping(to: CGRect(x: 0, y: 12, width: 56, height: 42)))
        }
        let lens = try tile("Photography/Lenses", "Summicron")
        let slr = try tile("Photography/Cameras", "Nikon F3")
        let range = try tile("Photography/Cameras", "Leica M6")
        #expect(try difference(between: lens, and: slr) != nil, "a lens and a camera are drawn alike")
        #expect(try difference(between: slr, and: range) != nil, "a Nikon F3 and a Leica M6 are drawn alike")
    }
}

/// A stock attribution for building `.fetched` photos in these tests.
private let stockAttribution = StockPhotoAttribution(
    author: "A",
    licenseName: "CC BY-SA 4.0",
    sourceURL: URL(string: "https://commons.wikimedia.org/wiki/File:A.jpg")!
)

// MARK: - Rendering helpers

/// Renders a view at 1× and returns its bitmap.
///
/// `ImageRenderer` sizes content to its ideal size, which is exactly what
/// these tests are asking about. The theme has to be supplied by hand — there
/// is no host app to inherit it from.
private func render(_ view: some View) throws -> CGImage {
    let renderer = ImageRenderer(content: view.environment(\.theme, .dark))
    renderer.scale = 1
    return try #require(renderer.cgImage, "ImageRenderer produced nothing to measure.")
}

private func renderedSize(_ view: some View) throws -> CGSize {
    let image = try render(view)
    return CGSize(width: image.width, height: image.height)
}

/// A real, decodable PNG in a solid colour.
///
/// Built with CoreGraphics and ImageIO rather than `UIImage`: per CLAUDE.md the
/// one sanctioned UIKit bridge is `Image(imageData:)` in the app target, and a
/// test reaching for `UIImage` to *make* its fixture would quietly add a
/// second.
private func makePNGData(red: Int, green: Int, blue: Int, side: Int = 8) throws -> Data {
    let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
    let context = try #require(CGContext(
        data: nil,
        width: side,
        height: side,
        bitsPerComponent: 8,
        bytesPerRow: side * 4,
        space: space,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ))
    context.setFillColor(
        red: CGFloat(red) / 255,
        green: CGFloat(green) / 255,
        blue: CGFloat(blue) / 255,
        alpha: 1
    )
    context.fill(CGRect(x: 0, y: 0, width: side, height: side))
    let image = try #require(context.makeImage())

    let output = NSMutableData()
    let destination = try #require(
        CGImageDestinationCreateWithData(output, UTType.png.identifier as CFString, 1, nil)
    )
    CGImageDestinationAddImage(destination, image, nil)
    #expect(CGImageDestinationFinalize(destination))
    return output as Data
}

/// Reads every pixel into a raw RGBA buffer, running `body` with a sampler
/// closure. Coordinates are (x, y) from the buffer's own origin — the flip
/// between Quartz and buffer memory doesn't matter here, because callers compare
/// the *same* buffer coordinate across two renders.
private func withPixels(
    of image: CGImage,
    _ body: (_ width: Int, _ height: Int, _ sample: (Int, Int) -> (red: Int, green: Int, blue: Int)) throws -> Void
) throws {
    let width = image.width
    let height = image.height
    let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
    let context = try #require(CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: width * 4,
        space: space,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ))
    context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
    let raw = try #require(context.data)
    let bytes = raw.bindMemory(to: UInt8.self, capacity: width * height * 4)
    try body(width, height) { x, y in
        let offset = (y * width + x) * 4
        return (Int(bytes[offset]), Int(bytes[offset + 1]), Int(bytes[offset + 2]))
    }
}

/// Around every pixel that differs between two images of one size, or nil.
private func difference(between first: CGImage, and second: CGImage) throws -> CGRect? {
    try #require(first.width == second.width && first.height == second.height)
    var box: CGRect?
    try withPixels(of: first) { width, height, one in
        try withPixels(of: second) { _, _, other in
            for y in 0..<height {
                for x in 0..<width where one(x, y) != other(x, y) {
                    let here = CGRect(x: x, y: y, width: 1, height: 1)
                    box = box?.union(here) ?? here
                }
            }
        }
    }
    return box
}

/// The location and brightness of the darkest pixel in the image.
private func darkestPixel(of image: CGImage) throws -> (x: Int, y: Int, brightness: Int) {
    var best = (x: 0, y: 0, brightness: Int.max)
    try withPixels(of: image) { width, height, sample in
        for y in 0..<height {
            for x in 0..<width {
                let p = sample(x, y)
                let brightness = p.red + p.green + p.blue
                if brightness < best.brightness {
                    best = (x, y, brightness)
                }
            }
        }
    }
    return best
}

/// The pixel at a specific buffer coordinate.
private func pixel(of image: CGImage, x: Int, y: Int) throws -> (red: Int, green: Int, blue: Int) {
    var result = (red: 0, green: 0, blue: 0)
    try withPixels(of: image) { _, _, sample in
        result = sample(x, y)
    }
    return result
}

private func centrePixel(of image: CGImage) throws -> (red: Int, green: Int, blue: Int) {
    let width = image.width
    let height = image.height
    let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
    let context = try #require(CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: width * 4,
        space: space,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ))
    context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))

    let raw = try #require(context.data)
    let bytes = raw.bindMemory(to: UInt8.self, capacity: width * height * 4)
    let offset = ((height / 2) * width + (width / 2)) * 4
    return (Int(bytes[offset]), Int(bytes[offset + 1]), Int(bytes[offset + 2]))
}
