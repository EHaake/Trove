import Foundation

/// How an owned item is holding up.
///
/// `Item` stores this as a raw `String` rather than as a native SwiftData enum
/// attribute, and exposes it through a computed `condition` property. Per
/// plan.md that's the conservative choice for CloudKit schema stability if a
/// case is ever added.
///
/// `020` added one — `veryGood` — and raw storage alone was not enough: an app
/// older than `020` reads a raw value it doesn't know as Excellent and writes
/// that back on its next save, which would reset the grade. So Very Good is
/// **not** stored under its own raw value: `Item` keeps `"good"` in
/// `conditionRawValue` and `"very good"` beside it in `conditionRefinement`
/// (`Item.storage(for:)`, 020 plan Q2). The raw value here is what the CSV
/// writes; `title` is what a person reads.
enum Condition: String, Codable, CaseIterable {
    case new
    case excellent
    case veryGood = "very good"
    case good
    case fair
    case broken

    /// The grade whose number on the scale is `grade`, or `nil` off the scale.
    init?(grade: Int) {
        guard let match = Self.allCases.first(where: { $0.grade == grade }) else { return nil }
        self = match
    }

    /// Its number on the scale a person sets it with, 1 for Broken to 6 for
    /// New. Written out, because the cases are declared the other way round.
    /// Setting a number that isn't on the scale changes nothing.
    var grade: Int {
        get {
            switch self {
            case .broken: 1
            case .fair: 2
            case .good: 3
            case .veryGood: 4
            case .excellent: 5
            case .new: 6
            }
        }
        set { self = Condition(grade: newValue) ?? self }
    }

    var title: String { rawValue.capitalized }
}
