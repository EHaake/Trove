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
    private nonisolated static let faceNames = FontFace.allCases.map(\.rawValue)

    /// The six old files, which ship until the PDF takes the new faces. `025`
    /// T019 deletes this list with them, and `theBundleShipsOnlyTheFacesTheAppUses`
    /// then says "those seven, and no other".
    private static let facesOnlyThePDFUses: Set<String> = [
        FontFamily.display.postScriptName(for: .semibold),
        FontFamily.body.postScriptName(for: .regular),
        FontFamily.body.postScriptName(for: .medium),
        FontFamily.body.postScriptName(for: .semibold),
        FontFamily.mono.postScriptName(for: .regular),
        FontFamily.mono.postScriptName(for: .medium),
    ]

    @Test(arguments: faceNames)
    func everyFaceIsRegistered(name: String) {
        let registered = CTFontManagerCopyAvailablePostScriptNames() as? [String] ?? []
        #expect(
            registered.contains(name),
            """
            \(name) isn't registered. Add the .ttf under Trove/Fonts and list \
            it in UIAppFonts (Config/Info.plist), or its roles draw in the \
            system font.
            """
        )
    }

    /// G5's other half: every file the app lists holds a face it draws with.
    /// Read from the files themselves, so a wrong name in the code and a stray
    /// file in the list both show.
    ///
    /// Its mutations: a name misspelled in `FontFace` → red; a face taken out
    /// of `FontFace`, so its file ships unused → red. A Plex file left in the
    /// list can't show until T019 deletes `facesOnlyThePDFUses`.
    @Test func theBundleShipsOnlyTheFacesTheAppUses() throws {
        let files = try #require(Bundle.main.object(forInfoDictionaryKey: "UIAppFonts") as? [String])
        let shipped = try files.map { file in
            let url = try #require(Bundle.main.url(forResource: file, withExtension: nil), "\(file) is listed and isn't in the bundle")
            let descriptors = CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as? [CTFontDescriptor]
            let descriptor = try #require(descriptors?.first, "\(file) holds no font")
            return try #require(CTFontDescriptorCopyAttribute(descriptor, kCTFontNameAttribute) as? String)
        }

        let expected = Set(Self.faceNames).union(Self.facesOnlyThePDFUses)
        #expect(
            Set(shipped) == expected,
            "shipped and unused: \(Set(shipped).subtracting(expected).sorted()); used and not shipped: \(expected.subtracting(shipped).sorted())"
        )
        #expect(shipped.count == expected.count, "a face is listed twice: \(shipped)")
    }

    /// Money and dates line up under each other only if every digit is one
    /// width. Source Serif's already are, so every role that shows money is;
    /// Inter's are only when a role asks, and three do.
    ///
    /// Its mutation: `.monospacedDigit()` removed from `body` → red.
    @Test func theDigitsOfTheNumberRolesAreOneWidth() throws {
        let type = ThemeTypography.standard
        let roles = [
            ("total", type.total), ("figure", type.figure), ("stat", type.stat),
            ("rowFigure", type.rowFigure), ("moneyInput", type.moneyInput),
            ("rowItalic", type.rowItalic), ("marginNumber", type.marginNumber),
            ("body", type.body), ("eyebrow", type.eyebrow), ("button", type.button),
        ]
        for (role, font) in roles {
            let widths = try (0...9).map { digit in
                try renderedWidth(of: String(repeating: "\(digit)", count: 10), in: font)
            }

            let narrowest = try #require(widths.min())
            let widest = try #require(widths.max())
            #expect(widest - narrowest < 1, "\(role): ten of each digit, 0 to 9, measure \(widths).")
        }
    }

    /// Lining digits all stand on the baseline at one height. Old-style ones
    /// drop 3, 4, 5, 7 and 9 below it.
    @Test(arguments: faceNames)
    func everyFacesDigitsAreLining(name: String) throws {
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
