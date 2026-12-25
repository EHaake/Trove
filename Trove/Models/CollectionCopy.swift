import Foundation

/// The words on Collection and on a category's page, read by the views and view
/// models and never typed inline.
///
/// Strings only. This is a `Trove/Models/` file, so it imports no SwiftUI and
/// names no color.
nonisolated enum CollectionCopy {
    static let title = "Collection"
    static let addPiece = "Add a piece"

    /// For pieces whose path is empty. A category someone named this is another one.
    static let noCategory = "No category"
    /// For pieces whose path stops at the category.
    static let noType = "No type"

    /// A category's part of the collection's value, from 0 to 1: "70%", and
    /// "under 1%" for one that would round down to nothing.
    static func share(_ share: Double) -> String {
        guard share <= 0 || share >= 0.01 else { return "under 1%" }
        return "\(Int((share * 100).rounded()))%"
    }
}
