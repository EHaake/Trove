import SwiftUI
import Testing
import UIKit
@testable import Trove

/// `025` G23: each drawing in the asset catalog is its original with four
/// texts replaced, and in the medium ones the weight of its lines. It draws as the prototype's does: a part-strength area is
/// the plain blend of its color over the tile, and the shape behind a lens
/// hides what is under it.
@Suite("Gear drawing assets", .serialized)
struct GearDrawingAssetTests {
    private static let root = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()

    /// Its mutations: one opacity edited in an asset → red; `head`'s white
    /// shape missing → red.
    @Test(arguments: ["small", "medium", "large"])
    func everyAssetIsItsOriginalTransformed(size: String) throws {
        let originals = Self.root.appending(path: "design/elements/025-new-look/illustrations/\(size == "medium" ? "large" : size)")
        let names = try FileManager.default.contentsOfDirectory(atPath: originals.path())
            .filter { $0.hasSuffix(".svg") }.map { String($0.dropLast(4)) }
        #expect(Set(names) == Set(GearDrawing.allCases.map(\.rawValue)) && names.count == 24)

        for name in names {
            let asset = "\(name)-\(size)"
            let drawn = try String(
                contentsOf: Self.root.appending(path: "Trove/Assets.xcassets/Gear/\(asset).imageset/\(asset).svg"),
                encoding: .utf8
            )
            let original = try String(contentsOf: originals.appending(path: "\(name).svg"), encoding: .utf8)
                .replacing(##" color="#000""##, with: "")
                .replacing("currentColor", with: "#000")
                .replacing(##"style="fill: var(--tile, #F3E6D0)""##, with: ##"fill="#fff""##)
                .replacing("stroke-opacity=", with: ##"stroke="#000" stroke-opacity="##)
                .replacing(##"stroke-width="1.05""##, with: size == "medium" ? ##"stroke-width="1.5""## : ##"stroke-width="1.05""##)
            #expect(drawn == original, "\(asset) isn't its original")
            #expect(UIImage(named: "Gear/\(asset)") != nil, "\(asset) isn't in the catalog")
        }
    }

    /// A point in one drawing, in the original's own 160 × 120, and the
    /// strengths laid over each other there, from the back.
    private struct Spot {
        let name: String
        let x, y: Double
        let strengths: [Double]
    }

    /// Both ways the system draws a view: rendered to an image, and in a window.
    ///
    /// Its mutations: `.renderingMode(.template)` on the image in place of the
    /// mask → red; the mask without `compositingGroup()` → red; without its
    /// white ground → red; the assets without the color their part-strength
    /// lines name again → red.
    @Test(arguments: [UIUserInterfaceStyle.light, .dark])
    func partStrengthIsAPlainBlendAndTheCoversHideWhatIsBehind(mode: UIUserInterfaceStyle) async throws {
        let theme: Theme = mode == .light ? .light : .dark
        let brass = try #require(theme.colors.tints[.brass])
        let shading: [(GearDrawing, [Spot])] = [
            (.case, [
                Spot(name: "the ground", x: 8, y: 8, strengths: []),
                Spot(name: "the shadow", x: 80, y: 101, strengths: [0.1]),
                Spot(name: "the body", x: 38, y: 80, strengths: [0.12]),
                Spot(name: "the lock", x: 77, y: 64, strengths: [0.12, 0.4]),
            ]),
            (.range, [
                Spot(name: "the body", x: 30, y: 44, strengths: [0.05]),
                Spot(name: "the leather", x: 30, y: 60, strengths: [0.05, 0.13]),
            ]),
        ]
        // Each lies on a line or an edge behind the cover.
        let covers: [(GearDrawing, [Spot])] = [
            (.range, [Spot(name: "the lens", x: 76, y: 51, strengths: [0.07, 0.1])]),
            (.slr, [Spot(name: "the lens", x: 91.5, y: 53, strengths: [0.07, 0.1])]),
            (.compact, [Spot(name: "the lens", x: 91.5, y: 53, strengths: [0.07])]),
            (.head, [Spot(name: "the ball", x: 80, y: 39, strengths: [0.1])]),
        ]
        let lines: [(GearDrawing, [Spot])] = [(.case, [
            Spot(name: "a line", x: 100, y: 60, strengths: [1]),
            Spot(name: "a strap", x: 48, y: 80, strengths: [0.12, 0.45]),
        ])]
        let large = shading + covers + lines

        for (size, drawings) in [(CGFloat(286), large), (56, shading)] {
            for (drawing, spots) in drawings {
                let view = GearDrawingView(drawing: drawing, categoryPath: "Photography", size: size).frame(width: size, height: size * 3 / 4)
                let host = try ScreenHost(over: makeInMemoryContainer(), height: 400) {
                    VStack(alignment: .leading, spacing: 0) {
                        view
                        Text("Under it")
                        Spacer()
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .ignoresSafeArea()
                }
                defer { host.close() }
                host.set(.large, mode)
                _ = try await host.texts(awaiting: ["Under it"])
                let pictures = [("rendered", try Drawing(view, theme, .large)), ("in a window", try Drawing(host.picture()))]

                for (how, picture) in pictures {
                    for spot in spots {
                        let found = picture.pixel(atX: spot.x * size / 160, y: spot.y * size / 160)
                        let wanted = Self.blend(brass.line, spot.strengths, over: brass.tile)
                        #expect(
                            Self.difference(found, wanted) <= 2,
                            "\(drawing.rawValue) at \(size), \(how): \(spot.name) is \(found), not \(wanted)"
                        )
                    }
                }
            }
        }
    }

    /// How thick the lines come out, from what one covers on its way across: 1.5
    /// at a square's 160, and the other two sets' own at a row's and a page's.
    ///
    /// Its mutation: a square from either other set → red.
    @Test(arguments: [(56.0, 0.665), (160, 1.5), (286, 1.877)])
    func theLinesHaveTheirWeight(size: Double, weight: Double) throws {
        let view = GearDrawingView(drawing: .case, categoryPath: "Photography", size: size).frame(width: size, height: size * 3 / 4)
        let picture = try Drawing(view, .light, .large)
        let line = try #require(ThemeColors.light.tints[.brass]).line.resolve(in: .init())
        // The case's lid, with the same ground on both sides.
        func level(_ y: Double) -> Double { Double(picture.pixel(atX: 100 * size / 160, y: y * size / 160).blue) }
        let ground = level(56), full = Double((line.blue * 255).rounded())
        let step = 0.01
        var covered = 0.0
        for y in stride(from: 56, to: 64, by: step) { covered += (ground - level(y)) / (ground - full) * step }
        let drawn = covered * size / 160
        #expect(abs(drawn - weight) < 0.12, "a line is \(drawn) thick, not \(weight)")
    }

    /// A color laid over an opaque one at each strength in turn, on the encoded
    /// channels, as a browser and the screen do it.
    static func blend(_ color: Color, _ strengths: [Double], over ground: Color) -> RGB8 {
        let (top, bottom) = (color.resolve(in: .init()), ground.resolve(in: .init()))
        func channel(_ component: KeyPath<Color.Resolved, Float>) -> Int {
            let value = strengths.reduce(Double(bottom[keyPath: component])) { below, strength in
                below * (1 - strength) + Double(top[keyPath: component]) * strength
            }
            return Int((value * 255).rounded())
        }
        return RGB8(red: channel(\.red), green: channel(\.green), blue: channel(\.blue))
    }

    /// The largest difference in any channel.
    static func difference(_ first: RGB8, _ second: RGB8) -> Int {
        max(abs(first.red - second.red), abs(first.green - second.green), abs(first.blue - second.blue))
    }
}
