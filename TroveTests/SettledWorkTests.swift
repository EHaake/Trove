import Foundation
import SwiftData
import Synchronization
import Testing
@testable import Trove

/// 016 G10: what runs when `SyncMonitor` settles. The closure in `TroveApp`
/// calls `SettledWork.run`, so these are the tests of what a settle does.
@Suite("Settled work")
struct SettledWorkTests {
    /// 2026-03-10 at noon, in UTC.
    private let editedAt = Date(timeIntervalSince1970: 1_773_144_000)
    private let settledAt = Date(timeIntervalSince1970: 1_774_000_000)

    /// A valued item with exactly this history, last edited at `editedAt`.
    private func insertItem(
        value: Int, history: [ValueEntry], into context: ModelContext
    ) throws -> Item {
        let item = Item(name: "Telecaster", purchasePriceCents: 100_000, currentValueCents: value)
        context.insert(item)
        item.updatedAt = editedAt
        try setValueHistory(history, of: item)
        return item
    }

    private func entries(in container: ModelContainer) throws -> [ValueEntry] {
        let context = ModelContext(container)
        let item = try #require(try context.fetch(FetchDescriptor<Item>()).first)
        #expect(item.updatedAt == editedAt)
        return (item.valueHistory ?? []).sorted { $0.day < $1.day }
    }

    @Test func oneRunMakesThePlanAndTheStartingEntry() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let item = try insertItem(value: 135_100, history: [], into: context)
        let wanted = WishlistItem(name: "Rickenbacker 330")
        context.insert(wanted)
        wanted.plannedSaleItems = [item]
        wanted.sellPlanCheckedAt = nil
        try context.save()

        SettledWork.run(in: context, now: settledAt)

        let plan = try #require(try ModelContext(container).fetch(FetchDescriptor<WishlistItem>()).first)
        #expect(plan.sellPlanCreatedAt == settledAt)
        let stored = try entries(in: container)
        #expect(stored.map(\.valueCents) == [135_100])
        #expect(stored.map(\.setAt) == [editedAt])
        #expect(stored.map(\.day) == [ExportSchema.day(from: editedAt)])
    }

    /// An older copy of the app changed the value and wrote no entry for it.
    @Test func aValueChangedWithNoEntryGainsOneAtTheLastEditAndOnlyOnce() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let start = ValueEntry(
            valueCents: 90_000, day: "2026-02-08", setAt: editedAt.addingTimeInterval(-30 * 86_400))
        _ = try insertItem(value: 135_100, history: [start], into: context)
        try context.save()

        SettledWork.run(in: context, now: settledAt)
        let once = try entries(in: container)
        #expect(once.map(\.valueCents) == [90_000, 135_100])
        #expect(once.map(\.day) == ["2026-02-08", ExportSchema.day(from: editedAt)])
        #expect(once.last?.setAt == editedAt)

        SettledWork.run(in: context, now: settledAt.addingTimeInterval(86_400))
        #expect(try entries(in: container).map(\.id) == once.map(\.id))
    }

    /// Counts saves rather than reading `hasChanges`, which is false after a
    /// save too. A settle runs after every import, and a write each time would
    /// send every item to the other devices again.
    @Test func aRunWithNothingToDoSavesNothing() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let entry = ValueEntry(valueCents: 135_100, day: "2026-03-10", setAt: editedAt)
        _ = try insertItem(value: 135_100, history: [entry], into: context)
        let unchecked = WishlistItem(name: "Rickenbacker 330")
        context.insert(unchecked)
        unchecked.sellPlanCheckedAt = nil
        try context.save()

        let settling = ModelContext(container)
        let saves = Mutex(0)
        let observer = NotificationCenter.default.addObserver(
            forName: ModelContext.willSave, object: settling, queue: nil
        ) { _ in saves.withLock { $0 += 1 } }
        defer { NotificationCenter.default.removeObserver(observer) }

        // The wanted entry isn't checked for a plan yet, so this run saves once.
        SettledWork.run(in: settling, now: settledAt)
        #expect(saves.withLock { $0 } == 1, "the count can't see a save")

        SettledWork.run(in: settling, now: settledAt.addingTimeInterval(86_400))
        #expect(saves.withLock { $0 } == 1)
        #expect(!settling.hasChanges)
    }

    /// A store on disk opened read-only, since an in-memory one never refuses.
    @Test func aRefusedCatchUpLeavesNothingBehind() throws {
        let directory = URL.temporaryDirectory.appending(path: "settled-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        func open(allowsSave: Bool) throws -> ModelContainer {
            try ModelContainer(for: TroveSchema.schema, configurations: ModelConfiguration(
                schema: TroveSchema.schema, url: directory.appending(path: "default.store"),
                allowsSave: allowsSave, cloudKitDatabase: .none))
        }
        do {
            let context = ModelContext(try open(allowsSave: true))
            _ = try insertItem(value: 135_100, history: [], into: context)
            try context.save()
        }

        let context = ModelContext(try open(allowsSave: false))
        ValueHistory.runCatchUp(in: context)

        // Left pending, a later save would keep an entry this run failed to.
        #expect(!context.hasChanges)
        let item = try #require(try context.fetch(FetchDescriptor<Item>()).first)
        #expect(item.valueHistory?.isEmpty == true)
        #expect(item.currentValueCents == 135_100)
    }
}
