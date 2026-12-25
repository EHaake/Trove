import Foundation
import SwiftUI
import Testing
import UIKit
@testable import Trove

/// Pins every dark color to the exact value in `design/tokens.md`'s "Colors"
/// table.
///
/// A hex value transcribed by hand is a chance to fat-finger a digit, and a
/// wrong one is close enough to right that it survives a glance at the
/// simulator. The expected numbers below are written as separate channel
/// literals rather than hex strings so they can be checked against the token
/// table without re-reading the implementation.
///
/// Mutations (`025` T004a): dark `green` at 76C893 → red; (T013b2): dark
/// `tile` at 383025 → red.
@Suite("Theme color tokens")
struct ThemeColorTokenTests {
    private func rgba(_ color: Color) -> (red: Int, green: Int, blue: Int, opacity: Double) {
        let resolved = color.resolve(in: EnvironmentValues())
        return (
            Int((Double(resolved.red) * 255).rounded()),
            Int((Double(resolved.green) * 255).rounded()),
            Int((Double(resolved.blue) * 255).rounded()),
            (Double(resolved.opacity) * 100).rounded() / 100
        )
    }

    private let colors = ThemeColors.dark

    @Test func surfaceTokensMatchTheTokenTable() {
        #expect(rgba(colors.page) == (0x25, 0x22, 0x1D, 1.0))
        #expect(rgba(colors.raise) == (0x30, 0x2C, 0x26, 1.0))
        #expect(rgba(colors.soft) == (0x32, 0x2E, 0x27, 1.0))
        #expect(rgba(colors.onSoft) == (0xB8, 0xAE, 0x9D, 1.0))
        #expect(rgba(colors.rule) == (0x48, 0x42, 0x3A, 1.0))
    }

    @Test func textTokensMatchTheTokenTable() {
        #expect(rgba(colors.ink) == (0xF2, 0xEC, 0xE1, 1.0))
        #expect(rgba(colors.muted) == (0xB8, 0xAE, 0x9D, 1.0))
        #expect(rgba(colors.label) == (0xA7, 0x9C, 0x8A, 1.0))
    }

    @Test func accentTokensMatchTheTokenTable() {
        #expect(rgba(colors.brass) == (0xDB, 0xA8, 0x50, 1.0))
        #expect(rgba(colors.onBrass) == (0x25, 0x22, 0x1D, 1.0))
        #expect(rgba(colors.tint) == (0x4D, 0x3F, 0x27, 1.0))
        #expect(rgba(colors.onTint) == (0xF7, 0xE6, 0xC4, 1.0))
        #expect(rgba(colors.green) == (0x76, 0xC8, 0x92, 1.0))
        #expect(rgba(colors.red) == (0xEE, 0x8D, 0x73, 1.0))
    }

    @Test func swipeFillsMatchTheTokenTable() {
        #expect(rgba(colors.redFill) == (0xA3, 0x41, 0x2A, 1.0))
        #expect(rgba(colors.brassFill) == (0x86, 0x58, 0x1A, 1.0))
        #expect(rgba(colors.neutralFill) == (0x6A, 0x61, 0x53, 1.0))
    }

    @Test func drawingTokensMatchTheTokenTable() {
        #expect(rgba(colors.tile) == (0x38, 0x30, 0x24, 1.0))
        #expect(rgba(colors.drawing) == (0xDD, 0xB8, 0x7A, 1.0))
    }

    @Test func categoryTintsMatchTheTokenTable() throws {
        let expected: [CategoryTint: (tile: (Int, Int, Int, Double), line: (Int, Int, Int, Double))] = [
            .brass: ((0x38, 0x30, 0x24, 1.0), (0xDD, 0xB8, 0x7A, 1.0)),
            .slate: ((0x2E, 0x33, 0x3A, 1.0), (0xA9, 0xBC, 0xD8, 1.0)),
            .green: ((0x2D, 0x36, 0x2B, 1.0), (0xA3, 0xCB, 0xA8, 1.0)),
            .teal: ((0x25, 0x37, 0x37, 1.0), (0x82, 0xCB, 0xCF, 1.0)),
            .rose: ((0x3B, 0x2B, 0x31, 1.0), (0xE5, 0xA6, 0xBC, 1.0)),
            .plum: ((0x34, 0x2D, 0x3B, 1.0), (0xCB, 0xAE, 0xE1, 1.0)),
            .olive: ((0x34, 0x34, 0x1D, 1.0), (0xC9, 0xCF, 0x85, 1.0)),
            .clay: ((0x3F, 0x2B, 0x25, 1.0), (0xEB, 0xA3, 0x83, 1.0)),
            .neutral: ((0x30, 0x2D, 0x28, 1.0), (0xB8, 0xAE, 0x9D, 1.0)),
        ]
        #expect(expected.count == CategoryTint.allCases.count)
        for tint in CategoryTint.allCases {
            let actual = try #require(colors.tints[tint])
            let value = try #require(expected[tint])
            #expect(rgba(actual.tile) == value.tile, "\(tint) tile")
            #expect(rgba(actual.line) == value.line, "\(tint) line")
        }
    }

    @Test func categorySwatchesMatchTheTokenTable() throws {
        let swatches = colors.categorySwatches
        try #require(swatches.count == 3)
        #expect(rgba(swatches[0]) == (0xDB, 0xA8, 0x50, 1.0))
        #expect(rgba(swatches[1]) == (0xA0, 0x7A, 0x3B, 1.0))
        #expect(rgba(swatches[2]) == (0x6E, 0x57, 0x30, 1.0))
    }
}

/// Pins every **light** token to the exact value in the light column of
/// `design/tokens.md`'s "Colors" table, mirroring `ThemeColorTokenTests`.
///
/// The expected numbers are transcribed by hand from that table as separate
/// channel literals — not read back from `ThemeColors.light`, which would only
/// prove the source equals itself.
@Suite("Light theme color tokens")
struct LightThemeColorTokenTests {
    private func rgba(_ color: Color) -> (red: Int, green: Int, blue: Int, opacity: Double) {
        let resolved = color.resolve(in: EnvironmentValues())
        return (
            Int((Double(resolved.red) * 255).rounded()),
            Int((Double(resolved.green) * 255).rounded()),
            Int((Double(resolved.blue) * 255).rounded()),
            (Double(resolved.opacity) * 100).rounded() / 100
        )
    }

    private let colors = ThemeColors.light

    @Test func surfaceTokensMatchTheTokenTable() {
        #expect(rgba(colors.page) == (0xFA, 0xF7, 0xF1, 1.0))
        #expect(rgba(colors.raise) == (0xFF, 0xFD, 0xF9, 1.0))
        #expect(rgba(colors.soft) == (0xF1, 0xEB, 0xDF, 1.0))
        #expect(rgba(colors.onSoft) == (0x6A, 0x61, 0x53, 1.0))
        #expect(rgba(colors.rule) == (0xDD, 0xD3, 0xC1, 1.0))
    }

    @Test func textTokensMatchTheTokenTable() {
        #expect(rgba(colors.ink) == (0x21, 0x1D, 0x17, 1.0))
        #expect(rgba(colors.muted) == (0x6A, 0x61, 0x53, 1.0))
        #expect(rgba(colors.label) == (0x75, 0x6A, 0x5A, 1.0))
    }

    @Test func accentTokensMatchTheTokenTable() {
        #expect(rgba(colors.brass) == (0x86, 0x58, 0x1A, 1.0))
        #expect(rgba(colors.onBrass) == (0xFF, 0xFB, 0xF3, 1.0))
        #expect(rgba(colors.tint) == (0xF0, 0xDF, 0xBB, 1.0))
        #expect(rgba(colors.onTint) == (0x3A, 0x28, 0x0B, 1.0))
        #expect(rgba(colors.green) == (0x2E, 0x6B, 0x3F, 1.0))
        #expect(rgba(colors.red) == (0xA3, 0x41, 0x2A, 1.0))
    }

    @Test func swipeFillsMatchTheTokenTable() {
        #expect(rgba(colors.redFill) == (0xA3, 0x41, 0x2A, 1.0))
        #expect(rgba(colors.brassFill) == (0x86, 0x58, 0x1A, 1.0))
        #expect(rgba(colors.neutralFill) == (0x6A, 0x61, 0x53, 1.0))
    }

    @Test func drawingTokensMatchTheTokenTable() {
        #expect(rgba(colors.tile) == (0xF4, 0xE8, 0xD3, 1.0))
        #expect(rgba(colors.drawing) == (0x7A, 0x4E, 0x14, 1.0))
    }

    @Test func categoryTintsMatchTheTokenTable() throws {
        let expected: [CategoryTint: (tile: (Int, Int, Int, Double), line: (Int, Int, Int, Double))] = [
            .brass: ((0xF4, 0xE8, 0xD3, 1.0), (0x7A, 0x4E, 0x14, 1.0)),
            .slate: ((0xE7, 0xE9, 0xEA, 1.0), (0x44, 0x56, 0x6F, 1.0)),
            .green: ((0xE6, 0xEC, 0xDF, 1.0), (0x3F, 0x62, 0x46, 1.0)),
            .teal: ((0xD8, 0xED, 0xEB, 1.0), (0x07, 0x61, 0x66, 1.0)),
            .rose: ((0xF5, 0xE1, 0xE6, 1.0), (0x8A, 0x3F, 0x5A, 1.0)),
            .plum: ((0xE9, 0xE3, 0xF2, 1.0), (0x65, 0x4A, 0x80, 1.0)),
            .olive: ((0xE8, 0xEC, 0xCF, 1.0), (0x5E, 0x5C, 0x13, 1.0)),
            .clay: ((0xF8, 0xE0, 0xD5, 1.0), (0x92, 0x42, 0x2A, 1.0)),
            .neutral: ((0xF4, 0xEE, 0xE4, 1.0), (0x6A, 0x61, 0x53, 1.0)),
        ]
        #expect(expected.count == CategoryTint.allCases.count)
        for tint in CategoryTint.allCases {
            let actual = try #require(colors.tints[tint])
            let value = try #require(expected[tint])
            #expect(rgba(actual.tile) == value.tile, "\(tint) tile")
            #expect(rgba(actual.line) == value.line, "\(tint) line")
        }
    }

    @Test func categorySwatchesMatchTheTokenTable() throws {
        let swatches = colors.categorySwatches
        try #require(swatches.count == 3)
        #expect(rgba(swatches[0]) == (0x86, 0x58, 0x1A, 1.0))
        #expect(rgba(swatches[1]) == (0xB9, 0x8B, 0x4C, 1.0))
        #expect(rgba(swatches[2]) == (0xDD, 0xC0, 0x8E, 1.0))
    }
}

/// "Light mode is colour-only" (plan.md Q4) as a checked claim rather than a
/// comment: `Theme.light` differs from `Theme.dark` in its colours and nothing
/// else. `ThemeMetrics`/`ThemeTypography` gained `Equatable` for exactly this.
@Suite("Theme composition")
struct ThemeCompositionTests {
    @Test func lightSharesDarksMetrics() {
        #expect(Theme.light.metrics == Theme.dark.metrics)
    }

    @Test func lightSharesDarksTypography() {
        #expect(Theme.light.typography == Theme.dark.typography)
    }

    /// The sizes in `design/tokens.md`'s "Typography" table that `025` §14
    /// moved.
    ///
    /// Its mutation: `title` at 46 → red.
    @Test func titleRolesMatchTheTokenTable() {
        let type = ThemeTypography.standard
        #expect(type.title == ThemeTypography.font(.serifDisplay, size: 47, relativeTo: .largeTitle))
        #expect(type.titleLong == ThemeTypography.font(.serifDisplay, size: 36, relativeTo: .largeTitle))
        #expect(type.barTitle == ThemeTypography.font(.serifRegular, size: 18, relativeTo: .subheadline))
    }

    /// `025` plan §2: one curve for every animation, and none under Reduce
    /// Motion.
    ///
    /// Its mutation: `motion(reduceMotion:)` returning the curve either way →
    /// red.
    @Test func motionStopsUnderReduceMotion() {
        #expect(ThemeMetrics.standard.motion(reduceMotion: false) != nil)
        #expect(ThemeMetrics.standard.motion(reduceMotion: true) == nil)
    }

    /// The launch screen is drawn before Trove runs, from a color of its own in
    /// the asset catalog. It is `page`, or the app would open with a flash.
    ///
    /// Its mutations: a digit of either color in `LaunchBackground` → red, that
    /// mode; the plist naming another color → red, both.
    @Test(arguments: [UIUserInterfaceStyle.light, .dark])
    func theLaunchScreenIsThePage(mode: UIUserInterfaceStyle) throws {
        let screen = try #require(Bundle.main.object(forInfoDictionaryKey: "UILaunchScreen") as? [String: Any])
        let name = try #require(screen["UIColorName"] as? String)
        let traits = UITraitCollection(userInterfaceStyle: mode)
        let launch = try #require(UIColor(named: name, in: .main, compatibleWith: traits)).resolvedColor(with: traits)
        let page = (mode == .light ? Theme.light : .dark).colors.page

        func channels(_ color: Color) -> [Int] {
            let resolved = color.resolve(in: EnvironmentValues())
            return [resolved.red, resolved.green, resolved.blue, resolved.opacity].map { Int(($0 * 255).rounded()) }
        }
        #expect(channels(Color(uiColor: launch)) == channels(page))
    }

    /// The claim would be vacuous if the two themes' colours were also equal —
    /// then "colour-only" difference could mean "no difference". They aren't.
    @Test func lightAndDarkColoursDiffer() {
        #expect(Theme.light.colors.raise != Theme.dark.colors.raise)
    }
}

/// plan.md claims colors are "never hardcoded per-view" and that swapping the
/// active `Theme` is all a future light mode needs. That claim is only true
/// while it stays true, and it degrades the moment one view reaches for a
/// literal — so it gets checked rather than asserted, per CLAUDE.md.
///
/// `018`'s one exception, the glass header controls' system label colour, went
/// with `025` Q10: their labels are `ink`.
///
/// Both scans read code lines only, comments cut (`SourceScan.stripComments`
/// per line): a colour named in prose is not a colour drawn. Their word
/// boundaries are `.simple` (`018` T011): Swift `Regex`'s default `\b` is the
/// Unicode word boundary, which does not break inside `primary.opacity`, so
/// `Color.primary.opacity(0)` and `.foregroundStyle(.red.opacity(0.5))`
/// passed both scans until then.
///
/// Mutations (`018` T011): `.background(Color.primary.opacity(0))` and
/// `.foregroundStyle(.red.opacity(0.5))` on `PlansCard` → each scan red on
/// its line. (`025` T008a): `.tint(.primary)` back on `OverflowMenu` → red.
@Suite("No hardcoded colors in views")
struct NoHardcodedColorsTests {
    /// `Color.clear` is absence of color rather than a palette choice, so it's
    /// allowed; everything else on this list is a real violation.
    private static let systemColorNames = [
        "red", "blue", "green", "yellow", "orange", "purple", "pink", "brown",
        "gray", "grey", "black", "white", "cyan", "mint", "teal", "indigo",
        "primary", "secondary", "accentColor",
    ]

    private static let colorTakingModifiers = [
        "foregroundStyle", "foregroundColor", "fill", "background", "tint",
        "stroke", "strokeBorder",
    ]

    private var viewsDirectory: URL {
        URL(filePath: #filePath)
            .deletingLastPathComponent() // TroveTests/
            .deletingLastPathComponent() // repo root
            .appending(path: "Trove/Views")
    }

    private func swiftFilesToCheck() throws -> [URL] {
        let directory = viewsDirectory

        // Fail loudly rather than vacuously passing if the sources can't be
        // reached — a scan over zero files would look green forever.
        #expect(
            FileManager.default.fileExists(atPath: directory.path()),
            "Can't reach \(directory.path()) — this test would pass over nothing."
        )

        let enumerator = try #require(
            FileManager.default.enumerator(at: directory, includingPropertiesForKeys: nil)
        )
        let files = enumerator.compactMap { $0 as? URL }
            .filter { $0.pathExtension == "swift" }
            // The Theme is where literals are supposed to live.
            .filter { !$0.path().contains("/Views/Shared/Theme/") }

        #expect(files.isEmpty == false, "Found no view sources to scan.")
        return files
    }

    /// The leading `\b` matters: without it this matched any identifier ending
    /// in "Color(" — a helper named `arcColor(for:in:)`, or a
    /// plain `.foregroundColor(theme.colors.x)` — and reported them as literals.
    /// `Color(` still has to be flagged wherever it's genuinely constructed,
    /// which the word boundary leaves intact: the character before it is
    /// always a space, dot or paren in real calls.
    @Test func noViewConstructsAColorDirectly() throws {
        let names = Self.systemColorNames.joined(separator: "|")
        let constructed = try Regex(#"\bColor\("#).wordBoundaryKind(.simple)
        let named = try Regex(#"Color\.(\#(names))\b"#).wordBoundaryKind(.simple)

        let violations = try scan { text in
            text.firstMatch(of: constructed) != nil || text.firstMatch(of: named) != nil
        }

        #expect(
            violations.isEmpty,
            "Views must read colors from Theme, not build them:\n\(violations.joined(separator: "\n"))"
        )
    }

    @Test func noViewPassesASystemColorToAColorTakingModifier() throws {
        let names = Self.systemColorNames.joined(separator: "|")
        let modifiers = Self.colorTakingModifiers.joined(separator: "|")
        let shorthand = try Regex(#"(\#(modifiers))\(\s*\.(\#(names))\b"#).wordBoundaryKind(.simple)

        let violations = try scan { $0.firstMatch(of: shorthand) != nil }

        #expect(
            violations.isEmpty,
            "Views must read colors from Theme, not use system colors:\n\(violations.joined(separator: "\n"))"
        )
    }

    /// Every view code line `flags` reports.
    private func scan(flags: (String) -> Bool) throws -> [String] {
        var violations: [String] = []
        for file in try swiftFilesToCheck() {
            let source = try String(contentsOf: file, encoding: .utf8)
            for (offset, line) in source.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
                let text = SourceScan.stripComments(String(line))
                if flags(text) {
                    violations.append("\(file.lastPathComponent):\(offset + 1): \(text.trimmingCharacters(in: .whitespaces))")
                }
            }
        }
        return violations
    }
}
