import Foundation

/// The quiet colors a category's drawings sit on. `ThemeColors.tints` has their
/// values. The order is part of the rule: a category's hash picks by position.
nonisolated enum CategoryTint: String, CaseIterable, Sendable {
    case brass, slate, green, teal, rose, plum, olive, clay
    /// For pieces with no category, and never given to one that has a name.
    case neutral

    /// The eight a named category can have.
    static let named = allCases.filter { $0 != .neutral }

    /// The one category that always has each tint.
    static let firstNames: [String: CategoryTint] = [
        "photo": .brass,
        "music": .slate,
        "audio": .green,
        "displays": .teal,
        "microphones": .rose,
        "instruments": .plum,
        "pc components": .olive,
        "computers": .clay,
    ]

    /// FNV-1a over UTF-8. Written out because Swift's own `hashValue` changes at
    /// every launch.
    static func hash(of key: String) -> UInt64 {
        key.utf8.reduce(0xCBF2_9CE4_8422_2325) { ($0 ^ UInt64($1)) &* 0x100_0000_01B3 }
    }
}

/// Which tint each category in use has.
///
/// Worked out from the names alone and stored nowhere, so values, dates and
/// order can't change it, and two devices with the same categories agree.
nonisolated struct CategoryTints: Equatable, Sendable {
    private let tints: [String: CategoryTint]

    /// - Parameter keys: `CategoryPlace.categoryKey` of everything owned, sold
    ///   and wished for.
    init(keys: Set<String>) {
        var tints: [String: CategoryTint] = [:]
        for key in keys {
            tints[key] = Self.ownTint(of: key, besidePhoto: keys.contains("photo"))
        }

        var free = Set(CategoryTint.named).subtracting(tints.values)
        for key in keys.sorted() where tints[key] == nil {
            let start = Self.hashedIndex(of: key)
            let candidates = CategoryTint.named[start...] + CategoryTint.named[..<start]
            let tint = candidates.first(where: free.contains) ?? CategoryTint.named[start]
            tints[key] = tint
            free.remove(tint)
        }
        self.tints = tints
    }

    /// A category not in use yet, as one being typed in the form, gets the tint
    /// it prefers.
    func tint(for key: String) -> CategoryTint {
        tints[key]
            ?? Self.ownTint(of: key, besidePhoto: tints["photo"] != nil)
            ?? CategoryTint.named[Self.hashedIndex(of: key)]
    }

    /// The tint a key has whatever else is in use. Photography shares Photo's,
    /// so it has one only while there is no Photo.
    private static func ownTint(of key: String, besidePhoto: Bool) -> CategoryTint? {
        switch key {
        case "": .neutral
        case "photography": besidePhoto ? nil : .brass
        default: CategoryTint.firstNames[key]
        }
    }

    private static func hashedIndex(of key: String) -> Int {
        Int(CategoryTint.hash(of: key) % UInt64(CategoryTint.named.count))
    }
}
