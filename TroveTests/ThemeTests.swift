import Foundation
import SwiftUI
import Testing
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
/// Mutation (`025` T004a): dark `green` at 76C893 → red.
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

    /// `025` plan §2: one curve for every animation, and none under Reduce
    /// Motion.
    ///
    /// Its mutation: `motion(reduceMotion:)` returning the curve either way →
    /// red.
    @Test func motionStopsUnderReduceMotion() {
        #expect(ThemeMetrics.standard.motion(reduceMotion: false) != nil)
        #expect(ThemeMetrics.standard.motion(reduceMotion: true) == nil)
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
/// **One recorded exception** (`018` Decisions 15 and 17): the glass header
/// controls are system controls, and their label takes the system's label
/// colour — `.primary`, which follows the appearance on its own — rather
/// than the root brass tint or any theme colour. `systemLabelExemptions`
/// names each such text by file with the exact number of code lines that
/// carry it; both scans honour it, a line is let through only if it is
/// clean once the named text is taken out, so nothing else in that file and
/// that text in no other file gets past, and an entry carried on any other
/// number of code lines — none, or one more — fails the scan that would
/// otherwise flag it rather than lingering or stretching (`018` T011).
///
/// Both scans read code lines only, comments cut (`SourceScan.stripComments`
/// per line): a colour named in prose is not a colour drawn, and a comment
/// must not count towards an exemption's lines. Their word boundaries are
/// `.simple` (`018` T011): Swift `Regex`'s default `\b` is the Unicode word
/// boundary, which does not break inside `primary.opacity`, so
/// `Color.primary.opacity(0)` and `.foregroundStyle(.red.opacity(0.5))`
/// passed both scans until then.
///
/// Mutations (T011): `.background(Color.primary.opacity(0))` and
/// `.foregroundStyle(.red.opacity(0.5))` on `PlansCard` → each scan red on
/// its line; a second `.tint(.primary)` line in `OverflowMenu` → red (the
/// entry carried on 2 code lines, expected 1).
@Suite("No hardcoded colors in views")
struct NoHardcodedColorsTests {
    /// `Color.clear` is absence of color rather than a palette choice, so it's
    /// allowed; everything else on this list is a real violation.
    private static let systemColorNames = [
        "red", "blue", "green", "yellow", "orange", "purple", "pink", "brown",
        "gray", "grey", "black", "white", "cyan", "mint", "teal", "indigo",
        "primary", "secondary", "accentColor",
    ]

    /// Decisions 15 and 17 (018): glass header controls are system controls;
    /// their label takes the system's label colour, which follows the
    /// appearance. The glass style paints its label with the button's tint,
    /// so the colour is the tint; the glyph's bars are colour views so they
    /// draw at the tint's full strength. The side toggle's showing row takes
    /// that colour as its own `foregroundStyle` on its trailing side only,
    /// brass on its leading side (Decisions 20 and 21), so its entry is the
    /// system colour's spelling inside the ternary. Each text maps to the
    /// number of code lines in its file that carry it.
    private static let systemLabelExemptions: [String: [String: Int]] = [
        "SortMenu.swift": [".tint(.primary)": 1, "Color.primary": 1],
        "OverflowMenu.swift": [".tint(.primary)": 1],
        "SideToggle.swift": ["Color.primary": 1],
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
    /// in "Color(" — `DesireDial.arcColor(for:in:)`, or a plain
    /// `.foregroundColor(theme.colors.x)` — and reported them as literals.
    /// `Color(` still has to be flagged wherever it's genuinely constructed,
    /// which the word boundary leaves intact: the character before it is
    /// always a space, dot or paren in real calls.
    @Test func noViewConstructsAColorDirectly() throws {
        let names = Self.systemColorNames.joined(separator: "|")
        let constructed = try Regex(#"\bColor\("#).wordBoundaryKind(.simple)
        let named = try Regex(#"Color\.(\#(names))\b"#).wordBoundaryKind(.simple)

        let (violations, miscounted) = try scan { text in
            text.firstMatch(of: constructed) != nil || text.firstMatch(of: named) != nil
        }

        #expect(
            violations.isEmpty,
            "Views must read colors from Theme, not build them:\n\(violations.joined(separator: "\n"))"
        )
        for entry in miscounted {
            Issue.record("exemption \(entry) — the entry no longer describes its file: it lets nothing through and should go, or it lets an extra line through (018 Decisions 15 and 17)")
        }
    }

    @Test func noViewPassesASystemColorToAColorTakingModifier() throws {
        let names = Self.systemColorNames.joined(separator: "|")
        let modifiers = Self.colorTakingModifiers.joined(separator: "|")
        let shorthand = try Regex(#"(\#(modifiers))\(\s*\.(\#(names))\b"#).wordBoundaryKind(.simple)

        let (violations, miscounted) = try scan { $0.firstMatch(of: shorthand) != nil }

        #expect(
            violations.isEmpty,
            "Views must read colors from Theme, not use system colors:\n\(violations.joined(separator: "\n"))"
        )
        for entry in miscounted {
            Issue.record("exemption \(entry) — the entry no longer describes its file: it lets nothing through and should go, or it lets an extra line through (018 Decisions 15 and 17)")
        }
    }

    /// Every view code line `flags` reports, less the lines
    /// `systemLabelExemptions` lets through: a flagged line passes only if it
    /// is clean once its file's exempted texts are taken out of it, so an
    /// exempted text never carries another colour through on the same line.
    /// `miscounted` is every entry this scan would itself flag (the entry's
    /// text trips `flags`) carried on a number of flagged code lines other
    /// than its own — the other scan is responsible for the rest.
    private func scan(flags: (String) -> Bool) throws -> (violations: [String], miscounted: [String]) {
        var violations: [String] = []
        var carried: [String: Int] = [:]
        for file in try swiftFilesToCheck() {
            let name = file.lastPathComponent
            let exemptions = (Self.systemLabelExemptions[name] ?? [:]).keys.sorted()
            let source = try String(contentsOf: file, encoding: .utf8)
            for (offset, line) in source.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
                let text = SourceScan.stripComments(String(line))
                guard flags(text) else { continue }
                var rest = text
                for entry in exemptions where rest.contains(entry) {
                    rest = rest.replacing(entry, with: "")
                    carried["\(name): \(entry)", default: 0] += 1
                }
                if flags(rest) {
                    violations.append("\(name):\(offset + 1): \(text.trimmingCharacters(in: .whitespaces))")
                }
            }
        }
        let miscounted = Self.systemLabelExemptions.keys.sorted().flatMap { name in
            (Self.systemLabelExemptions[name] ?? [:]).sorted { $0.key < $1.key }
                .filter { flags($0.key) }
                .compactMap { entry, lines -> String? in
                    let seen = carried["\(name): \(entry)"] ?? 0
                    return seen == lines ? nil : "\(name): \(entry) is carried on \(seen) code lines, expected exactly \(lines)"
                }
        }
        return (violations, miscounted)
    }
}
