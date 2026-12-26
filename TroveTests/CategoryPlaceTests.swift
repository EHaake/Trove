import Foundation
import Testing
@testable import Trove

/// `026` plan §1 (G1): which category and type a path is in, however it was
/// typed.
@Suite("Category place")
struct CategoryPlaceTests {
    /// The path, then its category's key and name, and its type's.
    @Test(arguments: [
        // The usual two and three parts.
        ("Photo/Lenses", "photo", "Photo", "lenses", "Lenses"),
        ("Photo/Lenses/Sony E", "photo", "Photo", "lenses", "Lenses"),
        ("Music/Guitars/Electric", "music", "Music", "guitars", "Guitars"),
        ("PC Components/Graphics Cards", "pc components", "PC Components", "graphics cards", "Graphics Cards"),
        // Letter case.
        ("photo / Lenses", "photo", "photo", "lenses", "Lenses"),
        ("PHOTO/lenses/Sony E", "photo", "PHOTO", "lenses", "lenses"),
        ("pHoTo/LENSES", "photo", "pHoTo", "lenses", "LENSES"),
        ("ÉCRANS/ÉTUIS", "écrans", "ÉCRANS", "étuis", "ÉTUIS"),
        // One part, four and five.
        ("Photo", "photo", "Photo", "", ""),
        ("computers", "computers", "computers", "", ""),
        ("Photo/Lenses/Sony E/Zoom", "photo", "Photo", "lenses", "Lenses"),
        ("Audio/Speakers/Studio/Active/Pair", "audio", "Audio", "speakers", "Speakers"),
        // Slashes before, after and doubled.
        ("/Photo/Lenses", "photo", "Photo", "lenses", "Lenses"),
        ("//Photo/Lenses", "photo", "Photo", "lenses", "Lenses"),
        ("Photo/Lenses/", "photo", "Photo", "lenses", "Lenses"),
        ("Photo//Lenses", "photo", "Photo", "lenses", "Lenses"),
        ("Photo///Lenses", "photo", "Photo", "lenses", "Lenses"),
        ("Photo/", "photo", "Photo", "", ""),
        ("/Photo", "photo", "Photo", "", ""),
        ("Photo/ /Lenses", "photo", "Photo", "lenses", "Lenses"),
        (" / Photo / Lenses / ", "photo", "Photo", "lenses", "Lenses"),
        // White space around a part and inside it.
        ("  Photo  /  Lenses  ", "photo", "Photo", "lenses", "Lenses"),
        ("Photo/ Lenses", "photo", "Photo", "lenses", "Lenses"),
        ("PC  Components/Graphics   Cards", "pc components", "PC Components", "graphics cards", "Graphics Cards"),
        ("PC\tComponents", "pc components", "PC Components", "", ""),
        ("PC\u{00A0}Components", "pc components", "PC Components", "", ""),
        ("\nPhoto\n/\tLenses", "photo", "Photo", "lenses", "Lenses"),
        // None.
        ("", "", "", "", ""),
        ("/", "", "", "", ""),
        ("//", "", "", "", ""),
        ("  ", "", "", "", ""),
        (" / / ", "", "", "", ""),
        ("\t\n", "", "", "", ""),
        // A category someone calls "No category" is one like any other.
        ("No category", "no category", "No category", "", ""),
        ("No category/No type", "no category", "No category", "no type", "No type"),
        // Near names stay apart, and other signs don't split.
        ("Photography/Lenses", "photography", "Photography", "lenses", "Lenses"),
        ("Audiophile/DACs", "audiophile", "Audiophile", "dacs", "DACs"),
        ("PCComponents", "pccomponents", "PCComponents", "", ""),
        ("Hi-Fi & Audio/Amps (tube)", "hi-fi & audio", "Hi-Fi & Audio", "amps (tube)", "Amps (tube)"),
        ("Photo\\Lenses", "photo\\lenses", "Photo\\Lenses", "", ""),
        ("カメラ/レンズ", "カメラ", "カメラ", "レンズ", "レンズ"),
        ("📷/Lenses", "📷", "📷", "lenses", "Lenses"),
    ])
    func aPathIsInOneCategoryAndOneType(
        path: String, categoryKey: String, categoryName: String, typeKey: String, typeName: String
    ) {
        let place = CategoryPlace(path: path)
        #expect(place.categoryKey == categoryKey)
        #expect(place.categoryName == categoryName)
        #expect(place.typeKey == typeKey)
        #expect(place.typeName == typeName)
    }

    /// Compared by bytes, because Swift calls the two spellings equal either way.
    @Test func anAccentTypedTwoWaysIsOneKey() {
        let composed = CategoryPlace(path: "Caf\u{E9}/\u{C9}tuis")
        let decomposed = CategoryPlace(path: "Cafe\u{301}/E\u{301}tuis")
        #expect(Array(composed.categoryKey.utf8) == [0x63, 0x61, 0x66, 0xC3, 0xA9])
        #expect(Array(decomposed.categoryKey.utf8) == [0x63, 0x61, 0x66, 0xC3, 0xA9])
        #expect(Array(composed.typeKey.utf8) == Array(decomposed.typeKey.utf8))
    }

    /// "J̌" has no composed form of its own, and "ǰ" does.
    @Test func aLetterComposedOnlyInLowerCaseIsOneKey() {
        #expect(Array(CategoryPlace(path: "J\u{30C}").categoryKey.utf8) == [0xC7, 0xB0])
        #expect(Array(CategoryPlace(path: "\u{1F0}").categoryKey.utf8) == [0xC7, 0xB0])
    }
}
