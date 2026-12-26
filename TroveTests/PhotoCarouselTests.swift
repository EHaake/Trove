import CoreGraphics
import Foundation
import ImageIO
import SwiftUI
import Testing
import UIKit
import UniformTypeIdentifiers
@testable import Trove

/// Guards the two visual claims `PhotoCarousel` makes for a stock photo (spec
/// 005, plan §6): the credit line beneath the hero, and the Stock photo badge
/// over it — both only for a `.fetched` current photo, neither for a `.device`
/// one. Same instinct as `RowThumbnailTests`: a visual claim is still a claim,
/// so render the view and measure it rather than reading the source.
@MainActor
@Suite("Photo carousel — stock badge and credit")
struct PhotoCarouselTests {
    private let attribution = StockPhotoAttribution(
        author: "Ansel Adams",
        licenseName: "CC BY-SA 4.0",
        sourceURL: URL(string: "https://commons.wikimedia.org/wiki/File:Example.jpg")!
    )

    private static let renderWidth: CGFloat = 320

    private func carousel(_ photos: [Photo]) -> some View {
        PhotoCarousel(photos: photos, drawing: .range, categoryPath: "Photography", selectedIndex: .constant(0))
            .frame(width: Self.renderWidth)
    }

    private func fetchedPhoto() throws -> Photo {
        Photo.fetched(imageData: try makeWhitePNG(), attribution: attribution, sortOrder: 0)
    }

    private func devicePhoto() throws -> Photo {
        Photo(imageData: try makeWhitePNG(), source: .device)
    }

    // MARK: - The credit line (criterion 3)

    /// The credit adds a line beneath the hero, so a fetched carousel renders
    /// **taller** than an otherwise-identical device carousel. **Mutation
    /// target:** always show the credit → the device carousel grows too →
    /// heights match → red.
    @Test func theCreditShowsOnlyForAFetchedCurrentPhoto() throws {
        let fetched = try #require(renderBitmap(carousel([try fetchedPhoto()])))
        let device = try #require(renderBitmap(carousel([try devicePhoto()])))

        #expect(
            fetched.height > device.height,
            "the credit line didn't add height: fetched \(fetched.height), device \(device.height)"
        )
    }

    // MARK: - The badge (criterion 3)

    /// The badge draws its capsule — with light "STOCK PHOTO" text and glyph —
    /// over the top-left of a fetched hero, and nothing over a device hero. The
    /// hero itself renders dark under `ImageRenderer` (its pager image needs a
    /// scroll container it has no size for here), so the badge's light text is
    /// the signal: light pixels appear in the badge region for a fetched photo
    /// and none for a device photo. **Mutation target:** show the badge for a
    /// device photo → light pixels appear there too → red.
    @Test func theBadgeShowsOnlyForAFetchedCurrentPhoto() throws {
        let fetchedImage = try #require(renderBitmap(carousel([try fetchedPhoto()])))
        let deviceImage = try #require(renderBitmap(carousel([try devicePhoto()])))
        let fetched = try #require(Bitmap(fetchedImage))
        let device = try #require(Bitmap(deviceImage))

        #expect(lightPixelCount(in: fetched) > 0, "the badge left no light pixels over the fetched hero")
        #expect(lightPixelCount(in: device) == 0, "a badge (or other light chrome) appeared over the device hero")
    }

    // MARK: - The dots

    /// The dots sit on `page`, inside a thin outline, whatever the photo is.
    ///
    /// Its mutations: the dots without their ground → red, both photos; the
    /// ground without its outline → red.
    @Test(arguments: [UIUserInterfaceStyle.light, .dark], [CGFloat(0), 1])
    func theDotsShowOnAnyPhoto(mode: UIUserInterfaceStyle, white: CGFloat) async throws {
        let photos = try (0..<3).map { Photo(imageData: try makePNG(white: white), sortOrder: $0) }
        let host = try ScreenHost(over: makeInMemoryContainer(), height: 400) {
            VStack {
                PhotoCarousel(photos: photos, drawing: .range, categoryPath: "Photography", selectedIndex: .constant(0))
                Text("Contax T2")
            }
        }
        defer { host.close() }
        host.set(.large, mode)
        _ = try await host.texts(awaiting: ["Contax T2"])

        let colors = mode == .light ? ThemeColors.light : .dark
        let bitmap = try #require(Bitmap(try host.picture()))
        func pixel(_ x: Int, _ y: Int) -> RGB8 { bitmap.pixel(at: CGPoint(x: x, y: y)) ?? RGB8(red: -1, green: -1, blue: -1) }
        // The current dot is the only brass there is.
        let brass = (0..<bitmap.height).flatMap { y in (0..<bitmap.width).map { (x: $0, y: y) } }
            .filter { Perceptual.distance(pixel($0.x, $0.y), colors.brass) < 0.02 }
        let left = try #require(brass.map(\.x).min(), "no brass dot")
        let top = try #require(brass.map(\.y).min())
        let bottom = try #require(brass.map(\.y).max())
        let middle = (top + bottom) / 2
        #expect(abs((bottom - top + 1) - 18) <= 1, "the dot is \(bottom - top + 1) pixels tall")

        let ground = pixel(left - 9, middle)
        #expect(Perceptual.distance(ground, colors.page) < 0.12, "the dots lie on \(ground)")
        // Down from the dot's middle: the ground, its outline, then the photo.
        let photo = RGB8(red: Int(white * 255), green: Int(white * 255), blue: Int(white * 255))
        let below = (bottom + 1...bottom + 60).map { pixel(left + 9, $0) }
        let edge = try #require(below.firstIndex { Perceptual.distance($0, photo) < 0.02 }, "no photo under the dots")
        #expect(
            below[..<edge].contains { Perceptual.distance($0, colors.rule) < 0.05 },
            "the ground has no outline: \(below[..<edge])"
        )
    }

    // MARK: - The frame

    /// With no photos, a drawing on its tile: 236 tall with 12 pt corners and no
    /// outline, the drawing 286 wide in the middle. On a sold thing's page the
    /// frame is 200 tall and the drawing 240 wide and at 0.6. The camera's body runs from 20 to 140 of 160 across.
    ///
    /// Its mutations: the frame 108 tall → red; 236 on a sold thing's page → red; the corner at 8 → red; the card
    /// behind the frame again → red; the drawing 240 at every time → red; the
    /// sold page's at full strength → red.
    @Test(arguments: [false, true], [false, true])
    func anEmptyFrameIsADrawingOnItsTile(isDark: Bool, isSold: Bool) throws {
        let theme: Theme = isDark ? .dark : .light
        let brass = try #require(theme.colors.tints[.brass])
        let frame = try Drawing(
            PhotoCarousel(photos: [], drawing: .range, categoryPath: "Photography", selectedIndex: .constant(0), isSold: isSold)
                .frame(width: Self.renderWidth),
            theme, .large
        )
        let height: CGFloat = isSold ? 200 : 236
        #expect(frame.size == CGSize(width: Self.renderWidth, height: height))

        let tile = frame.pixel(atX: 160, y: 8)
        #expect(Perceptual.distance(tile, brass.tile) < 0.004, "the frame is \(tile)")
        #expect(frame.pixel(atX: 0.2, y: height / 2) == tile, "the frame has an outline")
        // 2.8 pt in from both edges is outside a 12 pt corner and inside an 8,
        // so a smaller corner or a card behind the frame would show there.
        let corner = frame.pixel(atX: 2.8, y: 2.8)
        #expect(Perceptual.distance(corner, theme.colors.page) < 0.004, "the corner shows \(corner), not the page")
        #expect(frame.pixel(atX: 5, y: 5) == tile, "the corner is larger than 12")

        // The line under the camera's top plate, at 51 of 120, from side to side.
        let (width, strength): (CGFloat, Double) = isSold ? (240, 0.6) : (286, 1)
        let color = GearDrawingAssetTests.blend(brass.line, [strength], over: brass.tile)
        let y = height / 2 + (51 - 60) * width / 160
        let line = stride(from: CGFloat(0), to: Self.renderWidth, by: 1 / 3)
            .filter { GearDrawingAssetTests.difference(frame.pixel(atX: $0, y: y), color) <= 3 }
        let (start, end) = (try #require(line.min(), "no line in \(color)"), try #require(line.max()))
        let half = width * 60.5 / 160
        #expect(abs(start - (160 - half)) < 1 && abs(end - (160 + half)) < 1, "the line runs from \(start) to \(end)")
    }

    /// A photo that won't decode leaves its page to the drawing.
    ///
    /// Its mutation: `soft` in its place again → red.
    @Test func anUndecodablePhotoShowsTheDrawing() async throws {
        let corrupt = Photo(imageData: Data([0xDE, 0xAD, 0xBE, 0xEF]))
        let host = try ScreenHost(over: makeInMemoryContainer(), height: 400) {
            VStack {
                PhotoCarousel(photos: [corrupt], drawing: .range, categoryPath: "Photography", selectedIndex: .constant(0))
                Text("Contax T2")
            }
        }
        defer { host.close() }
        host.set(.large)
        _ = try await host.texts(awaiting: ["Contax T2"])
        let picture = try Drawing(host.picture())
        let brass = try #require(ThemeColors.light.tints[.brass])
        #expect(picture.box(of: brass.tile, within: 0.004)?.height == 236)
        #expect(picture.box(of: brass.line) != nil, "no drawing in its place")
    }

    /// The badge region: the top-leading corner of the hero, where the
    /// `top:12 left:12` capsule with its light label sits.
    private func lightPixelCount(in bitmap: Bitmap) -> Int {
        var count = 0
        for y in 14..<34 {
            for x in 14..<120 {
                guard let pixel = bitmap.pixel(at: CGPoint(x: x, y: y)) else { continue }
                if pixel.red > 150, pixel.green > 150, pixel.blue > 150 { count += 1 }
            }
        }
        return count
    }
}

private func makeWhitePNG() throws -> Data { try makePNG(white: 1) }

/// A decodable PNG of one gray, from black at 0 to white at 1. Built with CoreGraphics/ImageIO rather than
/// `UIImage`, per CLAUDE.md's one-bridge rule (`RowThumbnailTests`' reasoning).
private func makePNG(white: CGFloat, side: Int = 32) throws -> Data {
    let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
    let context = try #require(CGContext(
        data: nil, width: side, height: side, bitsPerComponent: 8,
        bytesPerRow: side * 4, space: space,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ))
    context.setFillColor(red: white, green: white, blue: white, alpha: 1)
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
