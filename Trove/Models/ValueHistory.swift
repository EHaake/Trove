import Foundation
import SwiftData

/// 016: the rules an item's value history is kept by.
enum ValueHistory {
    /// The entries a better one replaces for good, in the order given. Two
    /// devices can each record a value before seeing the other's, so a stored
    /// history can hold more than one entry for a day.
    ///
    /// 1. Two entries for one day: the later `setAt` stays, then the greater
    ///    `id`.
    /// 2. Two entries with the same `setAt` and the same value on different
    ///    days, which is one write seen in two time zones: the earlier day stays.
    ///
    /// Both rules rank entries in one order that never looks at their position
    /// in the array, since a fetch promises none. Devices holding the
    /// same entries keep the same one, and no two can ever delete each other's.
    ///
    /// A **repeat** of the value before it is not superseded: the entry that
    /// belongs between the two may not have arrived yet. `Item.valueEntries`
    /// leaves repeats out on reading instead.
    nonisolated static func superseded(in entries: [ValueEntry]) -> [ValueEntry] {
        entries.filter { entry in
            entries.contains { other in
                if other.day == entry.day {
                    (other.setAt, other.id) > (entry.setAt, entry.id)
                } else {
                    other.setAt == entry.setAt
                        && other.valueCents == entry.valueCents
                        && other.day < entry.day
                }
            }
        }
    }

    /// Catches up every item, then saves once **only if `context.hasChanges`**.
    /// Run by `SettledWork` on every settle, so a run with nothing to do must
    /// write nothing.
    ///
    /// On any failure it rolls back, which discards *every* pending change on
    /// the context, as `SellPlanStore.runCarryOver` does. The next settle tries
    /// again.
    static func runCatchUp(in context: ModelContext, timeZone: TimeZone = .current) {
        do {
            var items = FetchDescriptor<Item>()
            items.relationshipKeyPathsForPrefetching = [\.valueHistory]
            for item in try context.fetch(items) {
                item.catchUpValueHistory(timeZone: timeZone)
            }
            if context.hasChanges {
                try context.save()
            }
        } catch {
            context.rollback()
        }
    }
}
