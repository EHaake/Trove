import CoreGraphics
import SwiftUI
import Testing
@testable import Trove

/// `025` plan §2, G6 (spec criteria 9 and 10): every type role follows the
/// iPhone's text-size setting, and the largest figures follow it least, so
/// money still fits a phone at the largest size.
///
/// Measured rather than read from the table: each role draws one line of text
/// at the default size and at the largest accessibility size, both at 3×. The
/// roles are listed by reflection, so one added later is measured without
/// being named here.
@Suite("Type growth")
struct TypeGrowthTests {
    private static let largest: DynamicTypeSize = .accessibility5

    /// The margin number is asked for by name as well. It is the smallest type
    /// in the app, and one held at `xxLarge` would still have grown by half,
    /// so every role also has to keep growing past `xxLarge`.
    ///
    /// Its mutations: `fixedSize:` in the builder → red, every role; the
    /// margin number alone at a fixed size → red; `largest` read at `xxLarge`,
    /// which is what a role held there would draw → red, every role.
    @Test func everyRoleGrows() throws {
        let roles = Self.roles
        try #require(roles.contains { $0.name == "marginNumber" }, "the margin number isn't among \(roles.map(\.name))")

        for role in roles {
            let growth = try growth(of: role.font)
            let atXXLarge = try measure(sample(in: role.font), at: .xxLarge).height
            print("Type growth — \(role.name): \(growth)")
            #expect(
                growth.ratio > 1.5,
                "\(role.name) draws a line \(growth) — it doesn't follow the text-size setting"
            )
            #expect(
                growth.largest > atXXLarge * 1.2,
                "\(role.name) draws a line \(growth), and \(atXXLarge) pt at xxLarge — it stops growing there"
            )
        }
    }

    /// The relation the table's styles were picked for (plan §2): the total
    /// grows least, body text most, and the tracked capitals in between.
    ///
    /// Its mutations: `total` relative to `.body` → red; `eyebrow` relative to
    /// `.caption2` → red.
    @Test func theLargestFiguresAndTheCapitalsGrowLessThanBodyText() throws {
        let type = ThemeTypography.standard
        let total = try growth(of: type.total)
        let eyebrow = try growth(of: type.eyebrow)
        let body = try growth(of: type.body)

        #expect(total.ratio < eyebrow.ratio, "the total grows \(total), small caps \(eyebrow)")
        #expect(eyebrow.ratio < body.ratio - 0.3, "small caps grow \(eyebrow), body text \(body)")
    }

    /// Tracking is a length, so the modifier has to grow it by hand, on the
    /// font's own curve. What the tracking adds to a word's width is the whole
    /// width less the same capitals untracked.
    ///
    /// Its mutation: the modifier's tracking a plain constant → red.
    @Test func theSmallCapsTrackingGrowsWithTheType() throws {
        func tracking(at size: DynamicTypeSize) throws -> CGFloat {
            let tracked = try measure(Text("Accessories").eyebrow(), at: size).width
            let untracked = try measure(Text("ACCESSORIES").font(ThemeTypography.standard.eyebrow), at: size).width
            return tracked - untracked
        }
        let normal = try tracking(at: .large)
        let grown = try tracking(at: Self.largest)
        let type = try growth(of: ThemeTypography.standard.eyebrow)
        print("Small caps tracking over ACCESSORIES — \(normal) pt, \(grown) pt at the largest size; the type grows \(type)")

        // Eleven letters at 11 pt × 0.115.
        #expect(abs(normal - 11 * 11 * 0.115) < 1.5, "the tracking adds \(normal) pt over eleven letters")
        #expect(abs(grown / normal - type.ratio) < 0.25, "the tracking grows \(grown / normal) times, the type \(type)")
    }

    /// Why `eyebrow` grows on the gentler curve: "ACCESSORIES" is the longest
    /// one-word category in use, and on the narrowest phone it stays whole.
    ///
    /// Its mutation: `EyebrowStyle.growsLike` at `.caption2` → red.
    @Test func aLongCategoryInSmallCapsStaysWholeOnASmallPhone() throws {
        let width = try measure(Text("Accessories").eyebrow(), at: Self.largest).width
        let room = 375 - 2 * ThemeMetrics.standard.gutter
        print("ACCESSORIES at the largest size: \(width) pt of \(room)")
        #expect(width <= room, "ACCESSORIES is \(width) pt wide at the largest size, and a 375 pt phone has \(room)")
    }

    // MARK: - The instrument

    private static var roles: [(name: String, font: Font)] {
        Mirror(reflecting: ThemeTypography.standard).children.compactMap { child in
            guard let name = child.label, let font = child.value as? Font else { return nil }
            return (name, font)
        }
    }

    private struct Growth: CustomStringConvertible {
        let normal: CGFloat
        let largest: CGFloat
        var ratio: CGFloat { largest / normal }

        var description: String {
            String(format: "%.2f pt tall, %.2f at the largest size, %.2f times", normal, largest, ratio)
        }
    }

    private func growth(of font: Font) throws -> Growth {
        Growth(
            normal: try measure(sample(in: font), at: .large).height,
            largest: try measure(sample(in: font), at: Self.largest).height
        )
    }

    private func sample(in font: Font) -> Text {
        Text(verbatim: "Hg 1,250").font(font)
    }

    private func measure(_ view: some View, at size: DynamicTypeSize) throws -> CGSize {
        let renderer = ImageRenderer(
            content: view.fixedSize().environment(\.theme, .dark).environment(\.dynamicTypeSize, size)
        )
        renderer.scale = 3
        let image = try #require(renderer.cgImage, "ImageRenderer produced nothing to measure.")
        return CGSize(width: CGFloat(image.width) / 3, height: CGFloat(image.height) / 3)
    }
}
