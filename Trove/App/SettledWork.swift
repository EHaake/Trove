import Foundation
import SwiftData

/// What runs each time `SyncMonitor` says this device's copy is safe to write
/// to. That can be many times in one launch, so each part writes nothing when
/// nothing is due.
///
/// A type rather than two calls in `TroveApp`'s closure, which no test can reach.
enum SettledWork {
    /// Each part saves for itself, and a failure in one doesn't stop the other.
    static func run(in context: ModelContext, now: Date) {
        SellPlanStore.runCarryOver(in: context, now: now)
        ValueHistory.runCatchUp(in: context)
    }
}
