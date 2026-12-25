import Foundation
import Testing
@testable import Trove

/// `026` plan §2 (G2): the tint a category has comes from the names in use and
/// from nothing else.
@Suite("Category tint")
struct CategoryTintTests {
    private nonisolated static let firstNames: [String: CategoryTint] = [
        "photo": .brass, "music": .slate, "audio": .green, "displays": .teal,
        "microphones": .rose, "instruments": .plum, "pc components": .olive, "computers": .clay,
    ]

    /// Names with no tint of their own.
    private static let others = [
        "bags", "bikes", "boats", "café", "clocks", "coins", "drones", "lamps", "lenses", "no category",
        "skis", "tools", "vinyl", "watches",
    ]

    private func tints(_ keys: [String]) -> [CategoryTint] {
        let tints = CategoryTints(keys: Set(keys))
        return keys.map(tints.tint(for:))
    }

    // MARK: - First names

    /// Criterion 10's seven.
    @Test func theSevenNamesHaveSevenTints() {
        let seven = tints(["photo", "audio", "displays", "microphones", "instruments", "pc components", "computers"])
        #expect(seven == [.brass, .green, .teal, .rose, .plum, .olive, .clay])
        #expect(Set(seven).count == 7)
    }

    @Test(arguments: firstNames.keys.sorted())
    func aFirstNameKeepsItsTintWhateverElseIsInUse(name: String) {
        let own = Self.firstNames[name]
        #expect(CategoryTints(keys: [name]).tint(for: name) == own)
        #expect(CategoryTints(keys: []).tint(for: name) == own)
        for other in Self.others + ["photography", ""] + Self.firstNames.keys {
            #expect(CategoryTints(keys: [name, other]).tint(for: name) == own, "beside \(other)")
        }
        let everything = Set(Self.others + ["photography", ""] + Self.firstNames.keys)
        #expect(CategoryTints(keys: everything).tint(for: name) == own)
    }

    // MARK: - Photography

    /// "Boats" and "lamps" prefer brass too, and sort before it.
    @Test func photographyIsBrassWhileThereIsNoPhoto() {
        #expect(tints(["photography"]) == [.brass])
        #expect(tints(["photography", "boats", "lamps"]).first == .brass)
        #expect(CategoryTints(keys: Set(Self.others + ["photography", "music", "audio"])).tint(for: "photography") == .brass)
        #expect(CategoryTints(keys: ["boats"]).tint(for: "photography") == .brass)
    }

    @Test func onlyPhotoMovesPhotography() {
        #expect(tints(["photo", "photography"]) == [.brass, .slate])
        #expect(tints(["photo", "photography", "music"]) == [.brass, .green, .slate])
    }

    // MARK: - The others

    /// Worked out apart from the app, so a hash that changed between versions
    /// would show here.
    @Test(arguments: [
        ("lenses", 10_909_539_361_429_734_641 as UInt64),
        ("watches", 15_446_431_831_914_208_844),
        ("café", 5_253_592_154_431_032_713),
    ])
    func theHashIsFixed(key: String, hash: UInt64) {
        #expect(CategoryTint.hash(of: key) == hash)
    }

    @Test func anotherCategoryTakesTheTintItsHashPicks() {
        #expect(tints(["lenses"]) == [.slate])
        #expect(tints(["watches"]) == [.rose])
        #expect(tints(["skis"]) == [.clay])
        // One still being typed, not in use yet.
        #expect(CategoryTints(keys: ["lenses"]).tint(for: "bikes") == .slate)
    }

    /// Both prefer the same one: the first by name has it.
    @Test func aTakenTintGivesWayToTheNextFreeOne() {
        #expect(tints(["lenses", "bikes"]) == [.green, .slate])
        #expect(tints(["lenses", "music"]) == [.green, .slate])
        // Past the last, it starts over.
        #expect(tints(["skis", "vinyl"]) == [.clay, .brass])
    }

    @Test func tintsRepeatOnlyFromTheNinthCategory() {
        for count in 1...8 {
            let some = tints(Array(Self.others.prefix(count)))
            #expect(Set(some).count == count)
            #expect(!some.contains(.neutral))
        }
        let nine = tints(Array(Self.others.prefix(9)))
        #expect(Set(nine).count == 8)
        // The eight first names take every tint, so another has the one it prefers.
        #expect(CategoryTints(keys: Set(Self.firstNames.keys).union(["watches"])).tint(for: "watches") == .rose)
    }

    @Test func noCategoryIsNeutralAndTakesNoTint() {
        #expect(tints([""]) == [.neutral])
        #expect(CategoryTints(keys: []).tint(for: "") == .neutral)
        #expect(Set(tints(Array(Self.others.prefix(8)) + [""])).count == 9)
    }

    @Test func theOrderOfTheNamesChangesNothing() {
        var generator = SeededGenerator(state: 26)
        let keys = Self.others + ["photo", "photography", "music", ""]
        let expected = CategoryTints(keys: Set(keys))
        for _ in 0..<200 {
            var shuffled = Set<String>()
            for key in keys.shuffled(using: &generator) { shuffled.insert(key) }
            #expect(CategoryTints(keys: shuffled) == expected)
        }
    }

    @Test func anAccentTypedTwoWaysHasOneTint() {
        let composed = CategoryPlace(path: "Caf\u{E9}").categoryKey
        let decomposed = CategoryPlace(path: "Cafe\u{301}").categoryKey
        #expect(CategoryTints(keys: [composed]).tint(for: composed) == .slate)
        #expect(CategoryTints(keys: [decomposed]).tint(for: decomposed) == .slate)
        #expect(CategoryTints(keys: []).tint(for: decomposed) == .slate)
    }
}

/// SplitMix64, so the shuffles are the same on every run.
private struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var mixed = state
        mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
        mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
        return mixed ^ (mixed >> 31)
    }
}
