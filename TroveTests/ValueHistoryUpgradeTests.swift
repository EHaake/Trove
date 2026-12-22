import Foundation
import SwiftData
import Testing
@testable import Trove

/// 016 G9: a collection an earlier Trove wrote, opened by this one. The store
/// and the CSV are described in `Fixtures/Stores/stores-fixtures.md`, which is
/// where every literal here comes from.
///
/// Real disk I/O, deliberately: opening an older file is what is being tested.
@Suite("Upgrading a collection from before value history")
struct ValueHistoryUpgradeTests {
    private let utc = TimeZone(identifier: "UTC")!

    private struct StoredEntry: Equatable {
        let item: String
        let valueCents: Int?
        let day: String
        let setAt: Date
        let id: UUID
    }

    private func fixture(_ name: String, file: StaticString = #filePath) -> URL {
        URL(filePath: "\(file)")
            .deletingLastPathComponent()
            .appending(path: "Fixtures/Stores")
            .appending(path: name)
    }

    /// Opened from a folder holding a copy of the fixture. The same models and
    /// file as the app's, without the mirror: on a signed-in simulator these
    /// rows would sync.
    private func open(_ directory: URL) throws -> ModelContainer {
        try TroveStore.buildContainer(TroveStore.configurations(for: .localOnly, directory: directory))
    }

    /// Every stored entry, through its item, by item name.
    private func entries(in container: ModelContainer) throws -> [StoredEntry] {
        let context = ModelContext(container)
        let entries = try context.fetch(FetchDescriptor<Item>(sortBy: [SortDescriptor(\.name)])).flatMap { item in
            (item.valueHistory ?? []).map {
                StoredEntry(item: item.name, valueCents: $0.valueCents, day: $0.day, setAt: $0.setAt, id: $0.id)
            }
        }
        #expect(try context.fetchCount(FetchDescriptor<ValueEntry>()) == entries.count, "an entry has no item")
        return entries
    }

    /// The items export, in the order Settings exports them.
    private func itemsCSV(in container: ModelContainer) throws -> Data {
        let items = try ModelContext(container).fetch(FetchDescriptor<Item>())
        let owned = items.filter { !$0.isSold }.sorted(by: ManualOrderHelper.areInCustomOrder)
        let sold = items.filter(\.isSold).sorted(by: ItemListViewModel.areInSoldOrder)
        let table = ExportSchema.itemsTable((owned + sold).map { ItemExportRecord(item: $0) }, timeZone: utc)
        return Data(CSVWriter.write(table).utf8)
    }

    @Test func eachValuedItemGainsOneEntryAndNothingElseChanges() throws {
        let directory = URL.temporaryDirectory.appending(path: "upgrade-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.copyItem(
            at: fixture("pre-016.store"), to: directory.appending(path: "default.store"))
        let recordedCSV = try Data(contentsOf: fixture("pre-016-items.csv"))

        let itemsBefore: [StoredItem]
        let started: [StoredEntry]
        do {
            let container = try open(directory)
            itemsBefore = try StoredItem.all(in: container)
            #expect(itemsBefore.count == 9)
            // Literal, because these rows are read after the file was migrated:
            // a photo or a link lost by then would be missing from both sides.
            #expect(itemsBefore.first { $0.name == "Fixture Turntable" }?.photos.map(\.count) == [82])
            #expect(itemsBefore.first { $0.name == "Fixture Tube Preamp" }?.boughtFrom == "Fixture Tube Preamp")
            #expect(try entries(in: container).isEmpty)

            // In UTC, so the days below hold wherever the test runs.
            ValueHistory.runCatchUp(in: ModelContext(container), timeZone: utc)

            started = try entries(in: container)
            let expected: [(item: String, valueCents: Int, day: String)] = [
                ("Fixture Offset Guitar", 74_250, "2026-03-05"),
                // Sold after its last edit.
                ("Fixture Open Headphones", 39_500, "2026-03-14"),
                // Sold before its last edit, so dated the sale.
                ("Fixture Portrait Lens", 58_300, "2026-03-11"),
                ("Fixture Rangefinder", 135_100, "2026-03-02"),
                ("Fixture Tube Preamp", 96_500, "2026-03-30"),
                ("Fixture Turntable", 81_500, "2026-03-23"),
                // Two items sharing one id, each with its own value and date.
                ("Fixture Twin Pedal A", 12_800, "2026-03-17"),
                ("Fixture Twin Pedal B", 17_300, "2026-03-20"),
            ]
            #expect(started.map(\.item) == expected.map(\.item))
            #expect(started.map(\.valueCents) == expected.map(\.valueCents))
            #expect(started.map(\.day) == expected.map(\.day))
            let noons = expected.map { ISO8601DateFormatter().date(from: "\($0.day)T12:00:00Z") }
            #expect(started.map(\.setAt) == noons)

            // A later settle in the same launch.
            SettledWork.run(in: ModelContext(container), now: Date(timeIntervalSince1970: 1_790_000_000))
            #expect(try entries(in: container) == started)
            #expect(try StoredItem.all(in: container) == itemsBefore)
            #expect(try itemsCSV(in: container) == recordedCSV)
        }

        // The next launch.
        let reopened = try open(directory)
        SettledWork.run(in: ModelContext(reopened), now: Date(timeIntervalSince1970: 1_790_000_000))
        #expect(try entries(in: reopened) == started)
        #expect(try StoredItem.all(in: reopened) == itemsBefore)
        #expect(try itemsCSV(in: reopened) == recordedCSV)
    }
}
