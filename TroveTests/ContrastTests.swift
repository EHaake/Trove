import Foundation
import SwiftUI
import Testing
@testable import Trove

/// `025` plan §1: every pair of text and ground the app draws has at least
/// 4.5 to 1, in both palettes (criterion 3), and no fill in light mode is dark
/// (criterion 2). The list is `design/tokens.md`'s "Contrast" table.
///
/// It is complete only while `soft`, `tint`, `tints` and the swipe fills stay inside
/// the files that own them, which `onlyTheirOwnersDrawTheGrounds` holds.
///
/// Mutations (T004a), each red on its own: light `label` at 7F7464; dark `red`
/// at D4705A; dark `onBrass` at `ink`'s value; light `onSoft` at `label`'s
/// value; `brassFill` at 4A3010; the first two light swatches equal;
/// `.background(theme.colors.soft)` in `SettingsView`. (T013b2):
/// a drawing's tile in `SettingsView`.
@Suite("Contrast")
struct ContrastTests {
    enum Palette: String, CaseIterable, CustomTestStringConvertible {
        case light, dark

        var colors: ThemeColors { self == .light ? .light : .dark }
        var testDescription: String { rawValue }
    }

    private struct Pair {
        let text: String
        let ground: String
        let ratio: Double
    }

    private static func pairs(in colors: ThemeColors) -> [Pair] {
        func pair(_ text: String, _ foreground: Color, _ ground: String, _ background: Color) -> Pair {
            Pair(text: text, ground: ground, ratio: Contrast.ratio(foreground, on: background))
        }

        let texts = [
            ("ink", colors.ink), ("muted", colors.muted), ("label", colors.label),
            ("brass", colors.brass), ("green", colors.green), ("red", colors.red),
        ]
        let white = Color(hex: "#FFFFFF")

        return texts.flatMap { name, color in
            [pair(name, color, "page", colors.page), pair(name, color, "raise", colors.raise)]
        } + [
            pair("onBrass", colors.onBrass, "brass", colors.brass),
            pair("onTint", colors.onTint, "tint", colors.tint),
            pair("onSoft", colors.onSoft, "soft", colors.soft),
            // The photo badge: its ground is translucent, so the photo behind
            // it is measured at both extremes.
            pair("ink", colors.ink, "page at 90% over black", blend(colors.page, 0.9, over: Color(hex: "#000000"))),
            pair("ink", colors.ink, "page at 90% over white", blend(colors.page, 0.9, over: white)),
            // The system draws a swipe action's label white.
            pair("white", white, "redFill", colors.redFill),
            pair("white", white, "brassFill", colors.brassFill),
            pair("white", white, "neutralFill", colors.neutralFill),
        ]
    }

    /// `top` at `opacity` over an opaque `bottom`, on the encoded channels, as
    /// the screen does it.
    private static func blend(_ top: Color, _ opacity: Double, over bottom: Color) -> Color {
        let a = top.resolve(in: EnvironmentValues())
        let b = bottom.resolve(in: EnvironmentValues())
        func channel(_ component: KeyPath<Color.Resolved, Float>) -> Double {
            Double(a[keyPath: component]) * opacity + Double(b[keyPath: component]) * (1 - opacity)
        }
        return Color(.sRGB, red: channel(\.red), green: channel(\.green), blue: channel(\.blue))
    }

    // MARK: - G2

    @Test(arguments: Palette.allCases)
    func everyTextPairIsAtLeastFourAndAHalfToOne(palette: Palette) {
        for pair in Self.pairs(in: palette.colors) {
            #expect(pair.ratio >= 4.5, "\(pair.text) on \(pair.ground) measures \(pair.ratio):1 in \(palette.rawValue)")
        }
    }

    /// The badge's blend against a value worked out by hand: white at 90% over
    /// black is sRGB 0.9, whose luminance is 0.7874, so black on it is 16.75.
    @Test func theBlendAgreesWithAKnownPair() {
        let black = Color(hex: "#000000")
        let ground = Self.blend(Color(hex: "#FFFFFF"), 0.9, over: black)
        #expect(abs(Contrast.ratio(black, on: ground) - 16.75) < 0.02)
    }

    // MARK: - G3

    /// Text is measured on `page` and `raise` everywhere, so a view that put
    /// some on another ground would draw a pair the list above doesn't have.
    /// Which token a view body names is a fact nothing but the source shows.
    @Test func onlyTheirOwnersDrawTheGrounds() throws {
        let owners: [String: [String: Int]] = [
            "Trove/Views/Items/OwnedRows.swift": ["redFill": 1, "brassFill": 1, "neutralFill": 2],
            "Trove/Views/Items/SoldRows.swift": ["redFill": 1],
            "Trove/Views/Collection/PieceListView.swift": ["redFill": 1, "brassFill": 1, "neutralFill": 2],
            "Trove/Views/Wishlist/WishlistRows.swift": ["redFill": 1, "brassFill": 1, "neutralFill": 2],
            "Trove/Views/Plans/PlanRows.swift": ["redFill": 1, "brassFill": 1],
            // A disabled button, a chosen chip, the SOLD tag, and the chosen tab.
            "Trove/Views/Shared/TroveButtonStyle.swift": ["soft": 1],
            "Trove/Views/Shared/ChoiceChips.swift": ["tint": 1],
            "Trove/Views/Items/SoldMark.swift": ["tint": 1],
            // The bar's track.
            "Trove/Views/Shared/MeterBar.swift": ["soft": 1],
            "Trove/App/WordTabBar.swift": ["tint": 1],
            // A picture still loading in either picker.
            "Trove/Views/Market/MarketMatchView.swift": ["soft": 1],
            "Trove/Views/Photos/PhotoPickerSheetView.swift": ["soft": 1],
            // The drawing where there is no photo, and its lines, which are no
            // text color (G21).
            "Trove/Views/Shared/GearDrawingView.swift": ["tints": 1],
        ]
        let ground = try Regex(#"\bcolors\.(soft|tint|tints|redFill|brassFill|neutralFill)\b"#, as: (Substring, Substring).self)
            .wordBoundaryKind(.simple)

        var found: [String: [String: Int]] = [:]
        for file in try SourceScan.swiftFiles(under: "Trove", minimum: 100)
        where !file.contains("/Views/Shared/Theme/") {
            for match in try SourceScan.production(file).matches(of: ground) {
                found[file, default: [:]][String(match.output.1), default: 0] += 1
            }
        }

        for file in Set(found.keys).union(owners.keys).sorted() {
            #expect(
                found[file] == owners[file],
                "\(file) draws \(found[file] ?? [:]), and owns \(owners[file] ?? [:])"
            )
        }
    }

    /// A text color used as a fill is dark in light mode, and the list below
    /// can't see it: the `SOLD` tag was one until `025` T008a (criterion 2).
    /// Counted wherever `ink` or `muted` is a fill, a background, a tint, or a
    /// view of its own.
    ///
    /// Its mutations: `.background(theme.colors.ink)`,
    /// `Capsule().fill(theme.colors.ink)`, `.background { theme.colors.muted }`
    /// and `theme.colors.muted.frame(height: 4)` in `SettingsView` → red, with
    /// all four counted; `.solid` or the `SOLD` tag on `ink` → red. (T019): in
    /// a `.background { }`, `if true { theme.colors.ink }` and
    /// `true ? theme.colors.ink : .clear` → red, each.
    @Test func noTextColorIsAFill() throws {
        let exemptions = [
            // The dots over a photo, at 45%.
            "Trove/Views/Shared/PhotoCarousel.swift": 1,
        ]
        let color = #"colors\.(?:ink|muted)\b"#
        let faded = #"(?:\.opacity\([^()]*\))?"#
        let shapes = [
            // Inside the call's own parentheses, past any balanced pair.
            #"\.(?:fill|background|tint)\((?:[^()]|\([^()]*\))*?"# + color,
            color + faded + #"\s*\.(?:frame|ignoresSafeArea|clipShape|mask)\b"#,
        ]
        let patterns = try shapes.map { try Regex($0).wordBoundaryKind(.simple) }
        let background = try Regex(#"\.background(?:\([^()]*\))?\s*\{"#)
        let call = try Regex(#"\([^()]*\)"#)
        let bare = try Regex(color).wordBoundaryKind(.simple)
        /// Colors standing as views in a `.background { }`, under an `if` too:
        /// what is left of it once every call has lost its arguments.
        func bareColors(in code: String) -> Int {
            code.matches(of: background).reduce(0) { count, match in
                let rest = String(code[match.range.lowerBound...])
                var body = SourceScan.closureBodies(after: ".background", in: rest).first ?? ""
                while body.contains(call) { body = body.replacing(call, with: "") }
                return count + body.matches(of: bare).count
            }
        }

        var found: [String: Int] = [:]
        for file in try SourceScan.swiftFiles(under: "Trove", minimum: 100)
        where !file.contains("/Views/Shared/Theme/") {
            let code = try SourceScan.production(file)
            let count = patterns.map { code.matches(of: $0).count }.reduce(bareColors(in: code), +)
            if count > 0 { found[file] = count }
        }
        #expect(found == exemptions, "a text color is drawn as a fill")
    }

    // MARK: - G4

    /// "No dark fill" is a relative luminance of at least 0.10 (plan R7). The
    /// ink is about 0.01; brass and the red fill are about 0.12.
    @Test func noFillIsDarkInLightMode() {
        let colors = ThemeColors.light
        let black = Color(hex: "#000000")
        let fills = [
            ("page", colors.page), ("raise", colors.raise), ("soft", colors.soft), ("rule", colors.rule),
            ("brass", colors.brass), ("tint", colors.tint), ("label", colors.label),
            ("redFill", colors.redFill), ("brassFill", colors.brassFill), ("neutralFill", colors.neutralFill),
        ] + colors.categorySwatches.enumerated().map { ("swatch \($0.offset + 1)", $0.element) }
            + colors.tints.map { ("\($0.key) tile", $0.value.tile) }

        for (name, fill) in fills {
            // Black's own luminance is 0, so the ratio against it gives the
            // fill's back.
            let luminance = Contrast.ratio(fill, on: black) * 0.05 - 0.05
            #expect(luminance >= 0.10, "\(name) has a luminance of \(luminance)")
        }
    }

    /// A drawing's lines on its category's tile, and on the page, where a wish's
    /// drawing sits.
    @Test(arguments: Palette.allCases, CategoryTint.allCases)
    func aTintsLineReadsOnItsTileAndThePage(palette: Palette, tint: CategoryTint) throws {
        let colors = palette.colors
        let (tile, line) = try #require(colors.tints[tint])
        for (name, ground) in [("its tile", tile), ("page", colors.page)] {
            let ratio = Contrast.ratio(line, on: ground)
            #expect(ratio >= 4.5, "\(tint)'s line on \(name) measures \(ratio):1 in \(palette.rawValue)")
        }
    }

    /// Every pair, not only neighbours: any two categories can be on a page
    /// together. The tiles' floor is just under the approved prototype's own closest
    /// pair, slate and green in light (0.0192).
    @Test(arguments: Palette.allCases)
    func tintsAreTellableApart(palette: Palette) throws {
        let tints = CategoryTint.allCases
        for (index, first) in tints.enumerated() {
            for second in tints.dropFirst(index + 1) {
                let one = try #require(palette.colors.tints[first])
                let other = try #require(palette.colors.tints[second])
                let lines = Perceptual.distance(one.line, other.line)
                let tiles = Perceptual.distance(one.tile, other.tile)
                #expect(lines >= 0.06, "the lines of \(first) and \(second) are \(lines) apart in \(palette.rawValue)")
                #expect(tiles >= 0.019, "the tiles of \(first) and \(second) are \(tiles) apart in \(palette.rawValue)")
            }
        }
    }

    /// The later five are as quiet as the prototype's own: no stronger a color
    /// than brass, which is one of those.
    ///
    /// Its mutation: dark clay's line at EBA383 → red.
    @Test(arguments: Palette.allCases)
    func noTintIsStrongerThanBrass(palette: Palette) throws {
        func chroma(_ color: Color) -> Double {
            let (_, a, b) = Perceptual.oklab(color)
            return hypot(a, b)
        }
        let brass = try #require(palette.colors.tints[.brass])
        for tint in CategoryTint.allCases where tint != .brass {
            let (tile, line) = try #require(palette.colors.tints[tint])
            #expect(chroma(tile) <= chroma(brass.tile), "\(tint)'s tile has \(chroma(tile)) in \(palette.rawValue)")
            #expect(chroma(line) <= chroma(brass.line), "\(tint)'s line has \(chroma(line)) in \(palette.rawValue)")
        }
    }

    /// The category bar's neighbours, the tail's `label` included, are at least
    /// 0.06 apart.
    @Test(arguments: Palette.allCases)
    func neighbouringSwatchesAreTellableApart(palette: Palette) {
        let bar = palette.colors.categorySwatches + [palette.colors.label]
        #expect(bar.count == 4)
        for (index, (first, second)) in zip(bar, bar.dropFirst()).enumerated() {
            let gap = Perceptual.distance(first, second)
            #expect(gap > 0.06, "swatches \(index + 1) and \(index + 2) are \(gap) apart in \(palette.rawValue)")
        }
    }
}
