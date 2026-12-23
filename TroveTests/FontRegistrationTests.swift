import CoreText
import Foundation
import SwiftUI
import Testing
@testable import Trove

/// `Font.custom` falls back to the system font when a name isn't registered,
/// silently — a typo'd PostScript name, a file missing from `UIAppFonts`, or a
/// renamed `.ttf` all look exactly like "the design just isn't applied yet".
/// That's the failure this suite exists to make loud.
@Suite("Font registration")
struct FontRegistrationTests {
    private var registeredNames: Set<String> {
        let names = CTFontManagerCopyAvailablePostScriptNames() as? [String] ?? []
        return Set(names)
    }

    /// `025`'s seven faces. No role asks for them yet, so
    /// `requiredPostScriptNames` can't vouch for them.
    private nonisolated static let newLookPostScriptNames = [
        "Inter-Regular",
        "Inter-Medium",
        "Inter-SemiBold",
        "SourceSerif4-Regular",
        "SourceSerif4-It",
        "SourceSerif4Subhead-Regular",
        "SourceSerif4Display-Regular",
    ]

    @Test func everyFaceTheThemeAsksForIsRegistered() {
        let missing = ThemeTypography.requiredPostScriptNames
            .filter { !registeredNames.contains($0) }

        #expect(
            missing.isEmpty,
            """
            Not registered: \(missing.joined(separator: ", ")).
            Add the .ttf under Trove/Fonts and list it in UIAppFonts \
            (Config/Info.plist), or the app renders on system faces instead.
            """
        )
    }

    /// Guards the switch-over itself: with the flag off, everything above is
    /// moot because nothing asks for a custom face.
    @Test func customFontsAreTurnedOn() {
        #expect(ThemeTypography.customFontsInstalled)
    }

    /// The three roles resolve to three different families. Catches the case
    /// where names are registered but every role points at the same one.
    @Test func theThreeRolesUseThreeDifferentFamilies() {
        let display = FontFamily.display.postScriptName(for: .semibold)
        let body = FontFamily.body.postScriptName(for: .regular)
        let mono = FontFamily.mono.postScriptName(for: .regular)

        #expect(Set([display, body, mono]).count == 3)
    }

    /// Mono ships 400 and 500 per tokens.md. This collapsed to a single face
    /// for a while when IBMPlexMono-Medium.ttf was missing, and the only
    /// symptom was `monoValue` and `monoLabel` rendering slightly light —
    /// invisible unless you were looking for it.
    @Test func monoWeightsResolveToDistinctFaces() {
        let regular = FontFamily.mono.postScriptName(for: .regular)
        let medium = FontFamily.mono.postScriptName(for: .medium)

        #expect(regular != medium)
    }

    /// Body weights have to be distinct faces, not one face plus a synthesized
    /// weight — that's why separate files ship.
    @Test func bodyWeightsResolveToDistinctFaces() {
        let regular = FontFamily.body.postScriptName(for: .regular)
        let medium = FontFamily.body.postScriptName(for: .medium)
        let semibold = FontFamily.body.postScriptName(for: .semibold)

        #expect(Set([regular, medium, semibold]).count == 3)
    }

    @Test(arguments: newLookPostScriptNames)
    func everyNewLookFaceIsRegistered(name: String) {
        #expect(
            registeredNames.contains(name),
            "\(name) isn't registered: check Trove/Fonts and UIAppFonts (Config/Info.plist)."
        )
    }

    /// Money lines up in columns only if every digit is one width. Source
    /// Serif's own digits already are; Inter's are proportional until
    /// `.monospacedDigit()` asks for the tabular ones the file carries.
    @Test(arguments: newLookPostScriptNames)
    func newLookDigitsAreOneWidthWhenMonospaced(name: String) throws {
        let font = Font.custom(name, fixedSize: 100).monospacedDigit()
        let widths = try (0...9).map { digit in
            try renderedWidth(of: String(repeating: "\(digit)", count: 10), in: font)
        }

        let narrowest = try #require(widths.min())
        let widest = try #require(widths.max())
        #expect(widest - narrowest < 0.5, "Ten of each digit, 0 to 9, measure \(widths).")
    }

    /// Lining digits all stand on the baseline at one height. Old-style ones
    /// drop 3, 4, 5, 7 and 9 below it.
    @Test(arguments: newLookPostScriptNames)
    func newLookDigitsAreLining(name: String) throws {
        let font = CTFontCreateWithName(name as CFString, 100, nil)
        try #require(CTFontCopyPostScriptName(font) as String == name)

        var characters = Array("0123456789".utf16)
        var glyphs = [CGGlyph](repeating: 0, count: characters.count)
        try #require(CTFontGetGlyphsForCharacters(font, &characters, &glyphs, characters.count))
        var bounds = [CGRect](repeating: .zero, count: glyphs.count)
        CTFontGetBoundingRectsForGlyphs(font, .horizontal, glyphs, &bounds, glyphs.count)

        // At 100 pt, round digits overshoot the flat ones by a point or two.
        let tops = bounds.map(\.maxY)
        let lowestTop = try #require(tops.min())
        let highestTop = try #require(tops.max())
        #expect(bounds.allSatisfy { $0.minY > -4 }, "Bottoms, 0 to 9: \(bounds.map(\.minY)).")
        #expect(highestTop - lowestTop < 5, "Tops, 0 to 9: \(tops).")
    }

    private func renderedWidth(of string: String, in font: Font) throws -> CGFloat {
        let renderer = ImageRenderer(content: Text(string).font(font).fixedSize())
        renderer.scale = 2
        let image = try #require(renderer.cgImage)
        return CGFloat(image.width) / 2
    }
}
