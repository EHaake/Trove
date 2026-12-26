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

    /// G26: serif titles and figures are tracked in by the prototype's shares
    /// (`style.css`), and the tracking grows as the type does. What it takes
    /// off a word's width is read against the same text in the font alone,
    /// with the 2 pt a title and the total start to the left added back.
    ///
    /// Its mutations: a role's tracking 0 → red; the modifier's `size` a plain
    /// constant → red.
    @Test func theSerifTrackingGrowsWithTheType() throws {
        let type = ThemeTypography.standard
        let roles: [(name: String, role: SerifRole, font: Font, points: CGFloat, share: CGFloat, hang: CGFloat)] = [
            ("total", .total, type.total, 58, 0.03, 2),
            ("title", .title, type.title, 47, 0.022, 2),
            ("titleLong", .titleLong, type.titleLong, 36, 0.022, 2),
            ("figure", .figure, type.figure, 36, 0.012, 0),
            ("heading", .heading, type.heading, 25, 0.012, 0),
            ("sectionHeading", .sectionHeading, type.sectionHeading, 22, 0.012, 0),
            ("stat", .stat, type.stat, 23, 0.012, 0),
            ("rowFigure", .rowFigure, type.rowFigure, 19, 0.012, 0),
            ("smallFigure", .smallFigure, type.smallFigure, 18, 0.012, 0),
        ]
        let sample = "Hasselblad 1,250 Hasselblad 1,250"
        for (name, role, font, points, share, hang) in roles {
            func tracking(at size: DynamicTypeSize) throws -> CGFloat {
                let untracked = try measure(Text(verbatim: sample).font(font), at: size).width
                let tracked = try measure(Text(verbatim: sample).serif(role), at: size).width
                return untracked - tracked - hang
            }
            let normal = try tracking(at: .large)
            let grown = try tracking(at: Self.largest)
            let growth = try growth(of: font)
            print("Serif tracking — \(name): \(normal) pt over the sample, \(grown) at the largest size; the type grows \(growth)")

            let expected = CGFloat(sample.count) * points * share
            #expect(abs(normal - expected) < 1, "\(name): the tracking takes off \(normal) pt, expected \(expected)")
            #expect(abs(grown / normal - growth.ratio) < 0.15, "\(name): the tracking grows \(grown / normal) times, the type \(growth)")
        }
    }

    /// A serif line is as tall as the prototype's and its letters stand as high
    /// in it (`style.css`, laid out by a browser): the numbers are shares of
    /// the type.
    ///
    /// Its mutations: a role's line height 1.1 → red; `rise` 0 → red.
    @Test func theSerifLinesStandAsThePrototypesDo() async throws {
        let roles: [(name: String, role: SerifRole, points: CGFloat, height: CGFloat, baseline: CGFloat)] = [
            ("total", .total, 58, 1, 0.8505),
            ("title", .title, 47, 1.02, 0.8605),
            ("titleLong", .titleLong, 36, 1.02, 0.8605),
            ("figure", .figure, 36, 1.15, 0.9255),
            ("heading", .heading, 25, 1.15, 0.9255),
            ("sectionHeading", .sectionHeading, 22, 1.15, 0.9255),
            ("stat", .stat, 23, 1.15, 0.9255),
            ("rowFigure", .rowFigure, 19, 1.2, 0.9505),
            ("smallFigure", .smallFigure, 18, 1.35, 1.0255),
        ]
        for size in [DynamicTypeSize.large, Self.largest] {
            for (name, role, points, height, baseline) in roles {
                let line = LineProbe.Line()
                _ = try measure(LineProbe(line: line) { Text(verbatim: "Hg 1,250").serif(role) }, at: size)
                let scale = size == .large ? 1 : try growth(of: ThemeTypography.standard[keyPath: role.font]).ratio
                let type = points * scale
                #expect(abs(line.height - type * height) < 1.2, "\(name) at \(size): \(line.height) tall, expected \(type * height)")
                #expect(abs(line.baseline - type * baseline) < 1.2, "\(name) at \(size): the baseline is at \(line.baseline), expected \(type * baseline)")
            }
        }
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

    /// Reads one view's height and first baseline as it is laid out.
    private struct LineProbe: Layout {
        final class Line: @unchecked Sendable {
            nonisolated(unsafe) var height: CGFloat = 0
            nonisolated(unsafe) var baseline: CGFloat = 0
        }

        let line: Line

        func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
            let laidOut = subviews[0].dimensions(in: proposal)
            line.height = laidOut.height
            line.baseline = laidOut[.firstTextBaseline]
            return CGSize(width: laidOut.width, height: laidOut.height)
        }

        func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
            subviews[0].place(at: bounds.origin, proposal: proposal)
        }
    }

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
