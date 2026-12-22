import Foundation
import SwiftData

/// 016: one value an item was given, and the day it counts from.
///
/// **Never changed after it is made** (plan Q3): every stored value is
/// `private(set)` and there is no method that writes one. A later value for
/// the same day is a new entry, and the old one is deleted. If entries were
/// rewritten in place, one device could delete the entry another had just
/// given a newer value, and that value would be gone.
///
/// Every property is optional or carries a default, and nothing is unique, for
/// the CloudKit reason `Item` records.
@Model
final class ValueEntry {
    private(set) var id: UUID = UUID()

    /// `nil` means the item had no value from this day, which is not zero.
    private(set) var valueCents: Int?

    /// "2026-12-22": the calendar day on the device that recorded it, in the
    /// form `ExportSchema.day(from:timeZone:)` writes. Text, so it sorts as a
    /// date and is never worked out again: neither travel nor a second device
    /// in another time zone moves an entry.
    private(set) var day: String = ""

    /// When the value was set, to the whole second. Not always on `day`: a
    /// purchase counts from its purchase date and is set when it is recorded.
    private(set) var setAt: Date = Date.now

    /// Inverse of `Item.valueHistory`, which owns the `@Relationship`
    /// declaration.
    var item: Item?

    /// `setAt` is rounded **down**, so it reads the same on every device and is
    /// never later than the `updatedAt` it came from.
    init(valueCents: Int?, day: String, setAt: Date) {
        self.valueCents = valueCents
        self.day = day
        self.setAt = Date(
            timeIntervalSinceReferenceDate: setAt.timeIntervalSinceReferenceDate.rounded(.down))
    }
}
