import Foundation
import SwiftData
import Testing
@testable import Trove

/// 2026-03-10, in UTC, at a fixed time. Never `.now`.
private func at(_ hour: Int, _ minute: Int = 0) -> Date {
    Date(timeIntervalSince1970: 1_773_100_800 + Double(hour * 3600 + minute * 60))
}

/// Every order the elements can be in.
private func orders<Element>(of elements: [Element]) -> [[Element]] {
    guard !elements.isEmpty else { return [[]] }
    return elements.indices.flatMap { index in
        var rest = elements
        let first = rest.remove(at: index)
        return orders(of: rest).map { [first] + $0 }
    }
}

@Suite("Value entry")
struct ValueEntryTests {
    @Test func anEntryReadsBackOnASecondContext() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let item = Item(name: "Telecaster")
        context.insert(item)
        let entry = ValueEntry(
            valueCents: 123_456, day: "2026-03-09", setAt: at(14).addingTimeInterval(0.75))
        entry.item = item
        let id = entry.id
        try context.save()

        let elsewhere = ModelContext(container)
        let found = try #require(try elsewhere.fetch(FetchDescriptor<Item>()).first)
        let stored = try #require(found.valueHistory?.first)
        #expect(found.valueHistory?.count == 1)
        #expect(stored.id == id)
        #expect(stored.valueCents == 123_456)
        #expect(stored.day == "2026-03-09")
        // Rounded down, not to the nearest: 0.75 would have gone up.
        #expect(stored.setAt == at(14))
        #expect(stored.item?.name == "Telecaster")
    }

    @Test func noValueReadsBackAsNoValueRatherThanZero() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        context.insert(ValueEntry(valueCents: nil, day: "2026-03-09", setAt: at(14)))
        try context.save()

        let stored = try ModelContext(container).fetch(FetchDescriptor<ValueEntry>())
        #expect(stored.count == 1)
        #expect(stored.first?.valueCents == nil)
    }
}

@Suite("Reading an item's value entries")
struct ValueEntriesTests {
    /// An item holding these entries, read on a second context.
    private func read(_ entries: [ValueEntry]) throws -> [Int?] {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let item = Item(name: "Telecaster")
        context.insert(item)
        for entry in entries { entry.item = item }
        try context.save()

        let found = try #require(
            try ModelContext(container).fetch(FetchDescriptor<Item>()).first)
        #expect(found.valueHistory?.count == entries.count, "a repeat stays stored")
        return found.valueEntries.map(\.valueCents)
    }

    @Test func entriesComeOldestDayFirst() throws {
        // The purchase day was recorded last: the day orders them, not `setAt`.
        #expect(
            try read([
                ValueEntry(valueCents: 500, day: "2026-03-08", setAt: at(9)),
                ValueEntry(valueCents: 600, day: "2026-03-09", setAt: at(10)),
                ValueEntry(valueCents: 400, day: "2026-03-07", setAt: at(11)),
            ]) == [400, 500, 600])
    }

    @Test func aRepeatIsLeftOutUntilTheValueBetweenArrives() throws {
        func first() -> ValueEntry { ValueEntry(valueCents: 400, day: "2026-03-07", setAt: at(9)) }
        func between() -> ValueEntry { ValueEntry(valueCents: 500, day: "2026-03-08", setAt: at(10)) }
        func last() -> ValueEntry { ValueEntry(valueCents: 400, day: "2026-03-09", setAt: at(11)) }
        #expect(try read([first(), last()]) == [400])
        #expect(try read([first(), last(), between()]) == [400, 500, 400])
    }

    @Test func anOpeningNoValueIsLeftOutAndALaterOneIsNot() throws {
        #expect(
            try read([
                ValueEntry(valueCents: nil, day: "2026-03-07", setAt: at(9)),
                ValueEntry(valueCents: 400, day: "2026-03-08", setAt: at(10)),
                ValueEntry(valueCents: nil, day: "2026-03-09", setAt: at(11)),
            ]) == [400, nil])
    }
}

/// Which entries a better one replaces for good. A device deletes what this
/// returns and the deletion syncs, so an entry returned wrongly is lost on
/// every device.
@Suite("Value history duplicates")
struct ValueHistoryTests {
    private func kept(_ entries: [ValueEntry]) -> Set<UUID> {
        let gone = Set(ValueHistory.superseded(in: entries).map(\.id))
        return Set(entries.map(\.id)).subtracting(gone)
    }

    @Test func theLaterEntryForADayStays() {
        let earlier = ValueEntry(valueCents: 500, day: "2026-03-10", setAt: at(10))
        let later = ValueEntry(valueCents: 400, day: "2026-03-10", setAt: at(12))
        #expect(kept([earlier, later]) == [later.id])
        #expect(kept([later, earlier]) == [later.id])
    }

    @Test func theGreaterIDStaysWhenADayHasTwoInOneSecond() {
        let one = ValueEntry(valueCents: 500, day: "2026-03-10", setAt: at(10))
        let two = ValueEntry(valueCents: 400, day: "2026-03-10", setAt: at(10))
        let greater = max(one.id, two.id)
        #expect(kept([one, two]) == [greater])
        #expect(kept([two, one]) == [greater])
    }

    @Test func oneWriteSeenOnTwoDaysKeepsTheEarlierDay() {
        let west = ValueEntry(valueCents: 500, day: "2026-03-09", setAt: at(2))
        let east = ValueEntry(valueCents: 500, day: "2026-03-10", setAt: at(2))
        #expect(kept([west, east]) == [west.id])
        #expect(kept([east, west]) == [west.id])
    }

    /// Each differs from a copy in one thing, and each is real history.
    @Test func differentValuesOrInstantsOnDifferentDaysAllStay() {
        let entries = [
            ValueEntry(valueCents: 500, day: "2026-03-08", setAt: at(2)),
            ValueEntry(valueCents: 600, day: "2026-03-09", setAt: at(2)),
            ValueEntry(valueCents: 500, day: "2026-03-10", setAt: at(3)),
        ]
        #expect(ValueHistory.superseded(in: entries).isEmpty)
    }

    /// Two devices, each holding any part of one history, each delete what
    /// *they* see as superseded, and both deletions reach the union.
    @Test func noPairOfDevicesLosesADaysBestEntry() {
        let pool = [
            // Two on one day.
            ValueEntry(valueCents: 100, day: "2026-03-05", setAt: at(1)),
            ValueEntry(valueCents: 200, day: "2026-03-05", setAt: at(2)),
            // Two on one day in one second.
            ValueEntry(valueCents: 300, day: "2026-03-06", setAt: at(3)),
            ValueEntry(valueCents: 400, day: "2026-03-06", setAt: at(3)),
            // One instant on two days.
            ValueEntry(valueCents: 500, day: "2026-03-07", setAt: at(4)),
            ValueEntry(valueCents: 500, day: "2026-03-08", setAt: at(4)),
        ]
        let subsets = (0..<(1 << pool.count)).map { mask in
            pool.indices.filter { mask & (1 << $0) != 0 }.map { pool[$0] }
        }

        // One answer per subset, whatever order the fetch gave.
        var deletedFromSubset: [Set<UUID>] = []
        for subset in subsets {
            let answers = Set(orders(of: subset).map { order in
                Set(ValueHistory.superseded(in: order).map(\.id))
            })
            #expect(answers.count == 1, "the answer depends on the fetch order")
            // Every order's deletions, so an unstable answer is judged at its worst.
            deletedFromSubset.append(answers.reduce(into: []) { $0.formUnion($1) })
        }

        var losses = 0
        for one in subsets.indices {
            for two in subsets.indices {
                let union = subsets[one | two]
                let deleted = deletedFromSubset[one].union(deletedFromSubset[two])
                for (_, sameDay) in Dictionary(grouping: union, by: \.day) {
                    let best = sameDay.max { ($0.setAt, $0.id) < ($1.setAt, $1.id) }!
                    let hasEarlierCopy = union.contains {
                        $0.setAt == best.setAt && $0.valueCents == best.valueCents
                            && $0.day < best.day
                    }
                    if deleted.contains(best.id), !hasEarlierCopy { losses += 1 }
                }
            }
        }
        #expect(losses == 0)
    }

    /// The case that ruled out rewriting an entry in place (plan Q3). Both
    /// devices start from 500, set at 10:00. B records 600 at 12:00. A, not
    /// having seen it, records 700 at 16:00. Each deletes the 500 it replaced.
    @Test func theLatestValueSurvivesEveryOrderOfDelivery() {
        enum Change {
            case insert(ValueEntry)
            case delete(UUID)
        }

        let day = "2026-03-10"
        let start = ValueEntry(valueCents: 500, day: day, setAt: at(10))

        /// What a device sends when it records a value for the same day.
        func record(_ cents: Int, _ setAt: Date) -> [Change] {
            let entry = ValueEntry(valueCents: cents, day: day, setAt: setAt)
            return [.insert(entry)]
                + ValueHistory.superseded(in: [start, entry]).map { .delete($0.id) }
        }
        let fromB = record(600, at(12))
        let fromA = record(700, at(16))
        #expect(fromA.count == 2)
        #expect(fromB.count == 2)

        /// The values a device ends with, tidying up after every arrival. A
        /// deletion holds even when it arrives before the entry it deletes.
        func settled(_ changes: [Change]) -> [Int?] {
            var held = [start.id: start]
            var deleted: Set<UUID> = []
            for change in changes {
                switch change {
                case .insert(let entry): held[entry.id] = entry
                case .delete(let id): deleted.insert(id)
                }
                held = held.filter { !deleted.contains($0.key) }
                for entry in ValueHistory.superseded(in: Array(held.values)) {
                    deleted.insert(entry.id)
                    held[entry.id] = nil
                }
            }
            return held.values.map(\.valueCents)
        }

        for order in orders(of: fromA + fromB) {
            #expect(settled(order) == [700], "on a third device")
        }
        for order in orders(of: fromB) {
            #expect(settled(fromA + order) == [700], "on A")
        }
        for order in orders(of: fromA) {
            #expect(settled(fromB + order) == [700], "on B")
        }
    }
}
