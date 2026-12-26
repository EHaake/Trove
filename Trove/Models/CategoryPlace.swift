import Foundation

/// The category and the type a path is in: its first part and its second. Any
/// further part only shows on the row.
///
/// Every path gives exactly one key, so a piece is always in one category, and
/// pages compare keys rather than prefixes.
nonisolated struct CategoryPlace: Equatable, Hashable, Sendable {
    /// Empty when there is none, which no typed name can be.
    let categoryKey: String
    let typeKey: String
    /// As written, but for its white space; empty when there is none.
    let categoryName: String
    let typeName: String

    init(path: String) {
        let parts = path.split(separator: "/")
            .map { $0.split(whereSeparator: \.isWhitespace).joined(separator: " ") }
            .filter { !$0.isEmpty }
        categoryName = parts.first ?? ""
        typeName = parts.dropFirst().first ?? ""
        categoryKey = Self.key(for: categoryName)
        typeKey = Self.key(for: typeName)
    }

    /// Swift calls "é" typed two ways equal, but a hash or a stored name reads
    /// its bytes. Composed last, because a letter such as "J̌" has a composed
    /// form only in lower case.
    private static func key(for name: String) -> String {
        name.lowercased().precomposedStringWithCanonicalMapping
    }
}
