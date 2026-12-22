import Foundation
import SwiftData
import Testing
@testable import Trove

/// 2026-03-10, in UTC, at a fixed time. Never `.now`.
nonisolated private func at(_ hour: Int, _ minute: Int = 0) -> Date {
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

    /// The first repeats the value before it once the 500 it replaced is out of
    /// the way; the second's last entry is a copy of the 500 set on 03-08.
    @Test func aSupersededEntryIsLeftOutBeforeACatchUpDeletesIt() throws {
        #expect(
            try read([
                ValueEntry(valueCents: 400, day: "2026-03-07", setAt: at(9)),
                ValueEntry(valueCents: 500, day: "2026-03-08", setAt: at(10)),
                ValueEntry(valueCents: 400, day: "2026-03-08", setAt: at(11)),
            ]) == [400])
        #expect(
            try read([
                ValueEntry(valueCents: 500, day: "2026-03-08", setAt: at(10)),
                ValueEntry(valueCents: 600, day: "2026-03-08", setAt: at(12)),
                ValueEntry(valueCents: 500, day: "2026-03-09", setAt: at(10)),
            ]) == [600])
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

    @Test func aCopyGoesEvenWhenTheEntryItCopiesIsReplacedToo() {
        let original = ValueEntry(valueCents: nil, day: "2026-03-09", setAt: at(2))
        let copy = ValueEntry(valueCents: nil, day: "2026-03-10", setAt: at(2))
        let replacement = ValueEntry(valueCents: 600, day: "2026-03-09", setAt: at(3))
        for order in orders(of: [original, copy, replacement]) {
            #expect(kept(order) == [replacement.id])
        }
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

        /// A stand-in for the recorder: it inserts a new entry and deletes what
        /// the rule returns. This tests the rule, not `Item`'s recorder.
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

nonisolated private let utc = TimeZone(identifier: "UTC")!
nonisolated private let tokyo = TimeZone(identifier: "Asia/Tokyo")!
nonisolated private let losAngeles = TimeZone(identifier: "America/Los_Angeles")!

/// `at(_:_:)`, this many days after 2026-03-10 (before it, when negative).
nonisolated private func at(day: Int, _ hour: Int) -> Date { at(day * 24 + hour) }

/// An entry without its identity, for comparing a history.
nonisolated private struct Recorded: Equatable, CustomStringConvertible {
    let cents: Int?
    let day: String
    let setAt: Date

    init(_ cents: Int?, _ day: String, _ setAt: Date) {
        (self.cents, self.day, self.setAt) = (cents, day, setAt)
    }

    var description: String {
        "\(cents.map(String.init) ?? "no value") on \(day), set \(setAt.formatted(.iso8601))"
    }

    var entry: ValueEntry { ValueEntry(valueCents: cents, day: day, setAt: setAt) }
}

/// One item in a store of its own, with an exact value, last edit and history.
private struct StoredHistory {
    let container: ModelContainer
    let context: ModelContext
    let item: Item

    init(
        value: Int?, editedAt: Date, soldAt: Date? = nil, history: [Recorded] = []
    ) throws {
        container = try makeInMemoryContainer()
        context = ModelContext(container)
        item = Item(name: "Telecaster", currentValueCents: value)
        context.insert(item)
        item.updatedAt = editedAt
        if let soldAt { item.sale = Sale(date: soldAt, priceCents: 90_000) }
        try setValueHistory(history.map(\.entry), of: item)
        try context.save()
    }

    /// Changes the value as the app does: the writer, then `updatedAt`.
    func set(_ cents: Int?, at now: Date, in timeZone: TimeZone = utc) {
        item.setCurrentValue(cents, at: now, timeZone: timeZone)
        item.updatedAt = now
    }

    /// Saves, then every stored entry on a second context, oldest first. Counts
    /// entries that belong to no item too, so one left behind is seen.
    func stored() throws -> [Recorded] {
        try context.save()
        return try ModelContext(container).fetch(FetchDescriptor<ValueEntry>())
            .sorted { ($0.day, $0.setAt) < ($1.day, $1.setAt) }
            .map { Recorded($0.valueCents, $0.day, $0.setAt) }
    }
}

/// G3: what a change of value leaves in the history.
@Suite("Recording a value")
struct ValueChangeTests {
    private let start = Recorded(400, "2026-03-08", at(day: -2, 9))

    @Test func anItemCreatedWithAValueStartsItsHistoryAsItIsStamped() throws {
        let item = Item(name: "Telecaster", currentValueCents: 400)
        let entry = try #require(item.valueHistory?.first)
        #expect(item.valueHistory?.count == 1)
        #expect(entry.valueCents == 400)
        #expect(entry.day == ExportSchema.day(from: item.updatedAt))
        #expect(entry.setAt == ValueEntry(valueCents: nil, day: "", setAt: item.updatedAt).setAt)
        #expect(Item(name: "Telecaster").valueHistory?.isEmpty == true)
    }

    /// The day is the one asked for; the instant is still the item's own.
    @Test func aStartingEntryCountsFromTheDayAskedFor() throws {
        let item = Item(name: "Telecaster", currentValueCents: 400, valueCountsFrom: at(day: -400, 12))
        let entry = try #require(item.valueHistory?.first)
        #expect(entry.day == ExportSchema.day(from: at(day: -400, 12)))
        #expect(entry.setAt == ValueEntry(valueCents: nil, day: "", setAt: item.updatedAt).setAt)
    }

    @Test func aChangeAddsOneEntryAndLeavesTheEarlierOnes() throws {
        let history = try StoredHistory(value: 400, editedAt: at(day: -2, 9), history: [start])
        let id = try #require(history.item.valueHistory?.first?.id)
        history.set(500, at: at(12))
        #expect(try history.stored() == [start, Recorded(500, "2026-03-10", at(12))])
        #expect(history.item.currentValueCents == 500)
        #expect(history.item.valueEntries.first?.id == id)
    }

    @Test func settingTheSameValueRecordsNothing() throws {
        let history = try StoredHistory(value: 400, editedAt: at(day: -2, 9), history: [start])
        history.set(400, at: at(12))
        #expect(try history.stored() == [start])
    }

    @Test func theDayIsTheOneWhereTheDeviceIs() throws {
        let east = try StoredHistory(value: 400, editedAt: at(day: -2, 9), history: [start])
        east.set(500, at: at(20), in: tokyo)
        #expect(try east.stored().last?.day == "2026-03-11")
        let west = try StoredHistory(value: 400, editedAt: at(day: -2, 9), history: [start])
        west.set(500, at: at(2), in: losAngeles)
        #expect(try west.stored().last?.day == "2026-03-09")
    }

    @Test func twoChangesInOneDayLeaveTheLaterValue() throws {
        let history = try StoredHistory(value: 400, editedAt: at(day: -2, 9), history: [start])
        history.set(500, at: at(10))
        history.set(600, at: at(12))
        #expect(try history.stored() == [start, Recorded(600, "2026-03-10", at(12))])
    }

    // MARK: - R3: a day that ends where it began leaves no mark

    @Test func aValueChangedAndChangedBackInOneDayLeavesNoEntry() throws {
        let history = try StoredHistory(value: 400, editedAt: at(day: -2, 9), history: [start])
        history.set(500, at: at(10))
        history.set(400, at: at(12))
        #expect(try history.stored() == [start])
        #expect(history.item.currentValueCents == 400)
    }

    @Test func aValueClearedAndEnteredAgainInOneDayLeavesNoEntry() throws {
        let history = try StoredHistory(value: 400, editedAt: at(day: -2, 9), history: [start])
        history.set(nil, at: at(10))
        #expect(try history.stored() == [start, Recorded(nil, "2026-03-10", at(10))])
        history.set(400, at: at(12))
        #expect(try history.stored() == [start])
    }

    @Test func anItemValuedAndClearedInOneDayLeavesNoEntry() throws {
        let history = try StoredHistory(value: nil, editedAt: at(day: -2, 9))
        history.set(500, at: at(10))
        #expect(try history.stored() == [Recorded(500, "2026-03-10", at(10))])
        history.set(nil, at: at(12))
        #expect(try history.stored() == [])
    }

    @Test func clearingIsRecordedAndALaterValueIsANewEntry() throws {
        let history = try StoredHistory(value: 400, editedAt: at(day: -2, 9), history: [start])
        history.set(nil, at: at(10))
        history.set(400, at: at(day: 1, 10))
        #expect(
            try history.stored() == [
                start, Recorded(nil, "2026-03-10", at(10)), Recorded(400, "2026-03-11", at(day: 1, 10)),
            ])
    }

    // MARK: - R1: never before the last entry

    @Test func aFuturePurchaseEditedBeforeItsDateStaysOnThatDate() throws {
        let purchase = Recorded(500, "2026-03-20", at(10))
        let history = try StoredHistory(value: 500, editedAt: at(10), history: [purchase])
        history.set(600, at: at(day: 1, 12))
        #expect(try history.stored() == [Recorded(600, "2026-03-20", at(day: 1, 12))])
        // Once the day has passed, a change is an entry of its own.
        history.set(700, at: at(day: 11, 12))
        #expect(
            try history.stored() == [
                Recorded(600, "2026-03-20", at(day: 1, 12)), Recorded(700, "2026-03-21", at(day: 11, 12)),
            ])
    }

    @Test func travellingWestAcrossMidnightStaysOnTheLaterDay() throws {
        let history = try StoredHistory(value: 400, editedAt: at(day: -2, 9), history: [start])
        history.set(500, at: at(1), in: tokyo)
        // 2026-03-09 in Los Angeles, and nine hours later.
        history.set(600, at: at(6), in: losAngeles)
        #expect(try history.stored() == [start, Recorded(600, "2026-03-10", at(6))])
    }

    @Test func anEntryLeftByAClockThatWasAheadIsReplacedAndOutranked() throws {
        let ahead = Recorded(500, "2026-03-15", at(day: 5, 9))
        let history = try StoredHistory(value: 500, editedAt: at(day: 5, 9), history: [start, ahead])
        history.set(600, at: at(12))
        #expect(
            try history.stored() == [
                start, Recorded(600, "2026-03-15", at(day: 5, 9).addingTimeInterval(1)),
            ])
    }

    @Test func theSecondOfTwoEditsInOneSecondOutranksTheFirst() throws {
        let history = try StoredHistory(value: 400, editedAt: at(day: -2, 9), history: [start])
        history.set(500, at: at(12).addingTimeInterval(0.2))
        history.set(600, at: at(12).addingTimeInterval(0.6))
        #expect(
            try history.stored() == [
                start, Recorded(600, "2026-03-10", at(12).addingTimeInterval(1)),
            ])
    }
}

/// G4: each row of the plan's table, the row 3 pair included.
@Suite("Catching up a value history")
struct ValueCatchUpTests {
    /// Catches up twice: the second run must change nothing, not even the
    /// identity of an entry.
    private func caughtUp(_ history: StoredHistory, in timeZone: TimeZone = utc) throws -> [Recorded] {
        let value = history.item.currentValueCents
        let editedAt = history.item.updatedAt
        history.item.catchUpValueHistory(timeZone: timeZone)
        let once = try history.stored()
        let ids = Set((history.item.valueHistory ?? []).map(\.id))

        history.item.catchUpValueHistory(timeZone: timeZone)
        #expect(!history.context.hasChanges, "a second run wrote something")
        #expect(try history.stored() == once)
        #expect(Set((history.item.valueHistory ?? []).map(\.id)) == ids)
        #expect(history.item.currentValueCents == value)
        #expect(history.item.updatedAt == editedAt)
        return once
    }

    // MARK: - No history yet

    @Test func anItemWithNoHistoryStartsAtItsLastEdit() throws {
        let edited = at(day: -30, 12).addingTimeInterval(0.6)
        #expect(
            try caughtUp(StoredHistory(value: 400, editedAt: edited))
                == [Recorded(400, "2026-02-08", at(day: -30, 12))])
    }

    @Test func theStartingDayIsTheOneWhereTheDeviceIs() throws {
        let history = try StoredHistory(value: 400, editedAt: at(day: -30, 20))
        #expect(try caughtUp(history, in: tokyo).map(\.day) == ["2026-02-09"])
    }

    @Test func anItemWithNoValueAndNoHistoryGetsNone() throws {
        #expect(try caughtUp(StoredHistory(value: nil, editedAt: at(day: -30, 12))) == [])
    }

    @Test func aSoldItemStartsAtItsSaleOrItsLastEditWhicheverIsEarlier() throws {
        #expect(
            try caughtUp(StoredHistory(value: 400, editedAt: at(day: -5, 12), soldAt: at(day: -40, 9)))
                == [Recorded(400, "2026-01-29", at(day: -40, 9))])
        #expect(
            try caughtUp(StoredHistory(value: 400, editedAt: at(day: -5, 12), soldAt: at(day: -3, 9)))
                == [Recorded(400, "2026-03-05", at(day: -5, 12))])
    }

    // MARK: - A history that ends with another value

    /// An older copy of the app changed the value. A sale date is only for a
    /// starting entry, so it does not move this one.
    @Test(arguments: [nil, at(day: -1, 9)])
    func aValueAnOlderCopyChangedIsRecordedAtTheLastEdit(soldAt: Date?) throws {
        let start = Recorded(400, "2026-02-08", at(day: -30, 12))
        let history = try StoredHistory(value: 600, editedAt: at(12), soldAt: soldAt, history: [start])
        #expect(try caughtUp(history) == [start, Recorded(600, "2026-03-10", at(12))])
    }

    @Test func aValueAnOlderCopyClearedIsRecordedAsNoValue() throws {
        let start = Recorded(400, "2026-02-08", at(day: -30, 12))
        let history = try StoredHistory(value: nil, editedAt: at(12), history: [start])
        #expect(try caughtUp(history) == [start, Recorded(nil, "2026-03-10", at(12))])
    }

    /// The entry's instant is rounded down and the item's is not, so the two
    /// made from one instant never read as the entry being newer.
    @Test func anEntryFromTheLastEditsOwnInstantIsNotNewerThanIt() throws {
        let instant = at(12).addingTimeInterval(0.6)
        let history = try StoredHistory(
            value: 600, editedAt: instant,
            history: [Recorded(400, "2026-02-08", at(day: -30, 12)), Recorded(500, "2026-03-10", instant)])
        #expect(
            try caughtUp(history) == [
                Recorded(400, "2026-02-08", at(day: -30, 12)),
                Recorded(600, "2026-03-10", at(12).addingTimeInterval(1)),
            ])
    }

    /// R2: the item's own change hasn't arrived, or it lost. The two entries
    /// are later the same day, and on a later one.
    @Test(arguments: [
        Recorded(500, "2026-03-10", at(15)), Recorded(500, "2026-03-12", at(day: 2, 9)),
    ])
    private func anEntryNewerThanTheLastEditIsLeftAlone(newer: Recorded) throws {
        let start = Recorded(400, "2026-02-08", at(day: -30, 12))
        let history = try StoredHistory(value: 600, editedAt: at(12), history: [start, newer])
        let ids = Set((history.item.valueHistory ?? []).map(\.id))
        #expect(try caughtUp(history) == [start, newer])
        #expect(Set((history.item.valueHistory ?? []).map(\.id)) == ids)
    }

    // MARK: - A history already in step

    @Test func aHistoryThatEndsWithTheValueIsLeftAsItIs() throws {
        let start = Recorded(400, "2026-02-08", at(day: -30, 12))
        let cleared = Recorded(nil, "2026-02-18", at(day: -20, 12))
        #expect(try caughtUp(StoredHistory(value: 400, editedAt: at(12), history: [start])) == [start])
        #expect(
            try caughtUp(StoredHistory(value: nil, editedAt: at(12), history: [start, cleared]))
                == [start, cleared])
    }

    // MARK: - The writer catches up first

    @Test func anEditBeforeTheStartingEntryRecordsTheOldValueAtItsOwnDate() throws {
        let history = try StoredHistory(value: 400, editedAt: at(day: -30, 12))
        history.set(500, at: at(12))
        #expect(
            try history.stored() == [
                Recorded(400, "2026-02-08", at(day: -30, 12)), Recorded(500, "2026-03-10", at(12)),
            ])
    }
}

/// One change as sync delivers it. Entries never change, so there is no update.
private enum Change {
    case insert(UUID, Recorded)
    case delete(UUID)
    case item(value: Int?, editedAt: Date)
}

/// What one device holds of one item. Every step runs on real models, through
/// the real recorder or the real catch-up.
private struct Device {
    var value: Int?
    var editedAt: Date
    var timeZone = utc
    /// By the identity the entry has on every device.
    var entries: [UUID: Recorded] = [:]
    /// A deletion holds even when it arrives before what it deletes.
    var deleted: Set<UUID> = []

    /// Oldest first.
    var stored: [Recorded] { entries.values.sorted { ($0.day, $0.setAt) < ($1.day, $1.setAt) } }

    /// This device after `action`, and what it leaves for the others.
    ///
    /// The models are made afresh each time, so a copy's `id` is its own: no
    /// test here may rest on which of two ids is the greater.
    private func after(_ context: ModelContext, _ action: (Item) -> Void) throws -> (Device, read: [Int?]) {
        let item = Item(name: "Telecaster", currentValueCents: value)
        context.insert(item)
        item.updatedAt = editedAt
        var keys: [UUID: UUID] = [:]
        let models = entries.map { key, recorded in
            let model = recorded.entry
            keys[model.id] = key
            return model
        }
        try setValueHistory(models, of: item)
        action(item)

        var result = self
        result.value = item.currentValueCents
        result.editedAt = item.updatedAt
        result.entries = [:]
        for model in item.valueHistory ?? [] {
            result.entries[keys[model.id] ?? model.id] = Recorded(model.valueCents, model.day, model.setAt)
        }
        result.deleted.formUnion(Set(entries.keys).subtracting(result.entries.keys))
        return (result, item.valueEntries.map(\.valueCents))
    }

    /// The person sets a value here. Returns what this device sends.
    mutating func set(_ cents: Int?, at now: Date) throws -> [Change] {
        let before = self
        self = try after(makeInMemoryContext()) { item in
            item.setCurrentValue(cents, at: now, timeZone: timeZone)
            item.updatedAt = now
        }.0
        return entries.filter { before.entries[$0.key] == nil }.map { .insert($0.key, $0.value) }
            + before.entries.keys.filter { entries[$0] == nil }.map { .delete($0) }
            + [.item(value: value, editedAt: editedAt)]
    }

    /// This device after these arrive one at a time, catching up after each.
    /// The item with the later edit wins.
    func receiving(_ changes: [Change]) throws -> Device {
        let context = try makeInMemoryContext()
        var device = self
        for change in changes {
            switch change {
            case .insert(let key, let recorded):
                if !device.deleted.contains(key) { device.entries[key] = recorded }
            case .delete(let key):
                device.deleted.insert(key)
                device.entries[key] = nil
            case .item(let value, let editedAt):
                if editedAt > device.editedAt { (device.value, device.editedAt) = (value, editedAt) }
            }
            device = try device.after(context) { $0.catchUpValueHistory(timeZone: device.timeZone) }.0
        }
        return device
    }

    /// What a chart would read here.
    func read() throws -> [Int?] { try after(makeInMemoryContext()) { _ in }.read }
}

/// G3's two-device cases, through the recorder itself.
@Suite("Recording a value on two devices")
struct ValueRecordingOnTwoDevicesTests {
    /// Both devices hold `start`; B sets 600 at 12:00 and A, not having seen it,
    /// 700 at 16:00. Each then gets the other's changes in every order.
    private func expectTheLaterEditOnBoth(from start: Recorded, day: String) throws {
        let both = Device(value: start.cents, editedAt: start.setAt, entries: [UUID(): start])
        var (a, b) = (both, both)
        let fromB = try b.set(600, at: at(12))
        let fromA = try a.set(700, at: at(16))
        // The new entry, the deletion of the one it replaced, and the item.
        try #require(fromA.count == 3)
        try #require(fromB.count == 3)

        let kept = [Recorded(700, day, at(16))]
        for order in orders(of: fromB) { #expect(try a.receiving(order).stored == kept, "on A") }
        for order in orders(of: fromA) { #expect(try b.receiving(order).stored == kept, "on B") }
    }

    @Test func theLaterOfTwoEditsInOneDaySurvivesOnBoth() throws {
        try expectTheLaterEditOnBoth(from: Recorded(500, "2026-03-10", at(10)), day: "2026-03-10")
    }

    /// R1: each edit's entry sits on the purchase day. Both devices already hold
    /// the first entry; one that gets the item before it is plan §5's limit.
    @Test func aFuturePurchaseEditedOnBothKeepsItsDayAndTheLaterEdit() throws {
        try expectTheLaterEditOnBoth(from: Recorded(500, "2026-03-20", at(10)), day: "2026-03-20")
    }

    /// The other device sees both entries before the first one's deletion, and
    /// must not keep the first: its deletion would then leave neither.
    @Test func aSecondEditInOneSecondSurvivesArrivingBeforeTheDeletion() throws {
        let start = Recorded(400, "2026-03-08", at(day: -2, 9))
        // The two ids are random, and so would be a tie between them.
        for _ in 0..<12 {
            var a = Device(value: 400, editedAt: start.setAt, entries: [UUID(): start])
            let b = a
            let first = try a.set(500, at: at(12).addingTimeInterval(0.2))
            let second = try a.set(600, at: at(12).addingTimeInterval(0.6))
            let there = try b.receiving(first)
            try #require(there.stored == [start, Recorded(500, "2026-03-10", at(12))])
            for order in orders(of: second) {
                #expect(
                    try there.receiving(order).stored
                        == [start, Recorded(600, "2026-03-10", at(12).addingTimeInterval(1))])
            }
        }
    }
}

/// G5: a history that reaches a device in pieces.
@Suite("A value history arriving")
struct ValueArrivalTests {
    /// Set at 20:00 UTC: 2026-03-11 in Tokyo and 2026-03-10 in Los Angeles. The
    /// other device records its own copy when the item lands first.
    @Test(arguments: [(tokyo, losAngeles), (losAngeles, tokyo)])
    func aValueSetInAnotherTimeZoneIsStoredOnce(setIn: TimeZone, readIn: TimeZone) throws {
        let start = Recorded(400, "2026-03-08", at(day: -2, 9))
        let both = Device(value: 400, editedAt: start.setAt, entries: [UUID(): start])
        var here = both
        here.timeZone = setIn
        var there = both
        there.timeZone = readIn
        let sent = try here.set(500, at: at(20).addingTimeInterval(0.6))
        guard case .insert(let key, let entry)? = sent.first, case .item? = sent.last else {
            Issue.record("expected an entry and the item, got \(sent)")
            return
        }

        let early = try there.receiving([.item(value: 500, editedAt: here.editedAt)])
        try #require(early.stored.count == 2)
        try #require(early.stored.last?.day != entry.day)
        #expect(
            try early.receiving([.insert(key, entry)]).stored
                == [start, Recorded(500, "2026-03-10", at(20))])
    }

    @Test func theTwoHalvesOfAHistoryArriveInEitherOrder() throws {
        let first = Recorded(400, "2026-03-08", at(day: -2, 9))
        let second = Recorded(500, "2026-03-10", at(12))
        for order in orders(of: [first, second]) {
            let device = try Device(value: 500, editedAt: at(12).addingTimeInterval(0.6))
                .receiving(order.map { .insert(UUID(), $0) })
            #expect(device.stored == [first, second])
            #expect(try device.read() == [400, 500])
        }
    }

    /// R8: one copy of the item had been edited since, so the two starting
    /// entries differ in date. Both stay stored, and a reader gets one.
    @Test func startingEntriesFromDifferentLastEditsAreReadAsOne() throws {
        let one = try Device(value: 400, editedAt: at(day: -9, 12)).receiving([.delete(UUID())])
        let two = try Device(value: 400, editedAt: at(day: -4, 12)).receiving([.delete(UUID())])
        let earlier = Recorded(400, "2026-03-01", at(day: -9, 12))
        let later = Recorded(400, "2026-03-06", at(day: -4, 12))
        try #require(one.stored == [earlier])
        try #require(two.stored == [later])

        for (device, other) in [(one, two), (two, one)] {
            let merged = try device.receiving(
                [.item(value: 400, editedAt: at(day: -4, 12))]
                    + other.entries.map { .insert($0.key, $0.value) })
            #expect(merged.stored == [earlier, later])
            #expect(try merged.read() == [400])
        }
    }

    /// Deleting the second 400 as a repeat would lose it on every device.
    @Test func aReturnToAnEarlierValueSurvivesTheValueBetweenArrivingLast() throws {
        let history = [
            Recorded(400, "2026-03-06", at(day: -4, 9)),
            Recorded(400, "2026-03-10", at(9)),
            Recorded(500, "2026-03-08", at(day: -2, 9)),
        ]
        let device = Device(value: 400, editedAt: at(9))
        let before = try device.receiving(history.prefix(2).map { .insert(UUID(), $0) })
        #expect(before.stored.count == 2)
        #expect(try before.read() == [400])

        let after = try before.receiving([.insert(UUID(), history[2])])
        #expect(after.stored == [history[0], history[2], history[1]])
        #expect(try after.read() == [400, 500, 400])
    }
}

/// G7: what a refused save leaves. A refusal can't be forced on the test store,
/// so each test makes the app's writes and calls `rollback()` itself.
@Suite("Rolling back a value change")
struct ValueRollbackTests {
    nonisolated enum Change: CaseIterable {
        case onANewDay, againTheSameDay, cleared, caughtUp

        fileprivate var stored: [Recorded] {
            switch self {
            case .onANewDay, .cleared: [Recorded(400, "2026-03-08", at(day: -2, 9))]
            case .againTheSameDay:
                [Recorded(300, "2026-03-08", at(day: -2, 9)), Recorded(400, "2026-03-10", at(10))]
            case .caughtUp: []
            }
        }

        /// The history once the change is saved.
        fileprivate var expected: [Recorded] {
            switch self {
            case .onANewDay: stored + [Recorded(500, "2026-03-10", at(12))]
            case .againTheSameDay: [stored[0], Recorded(500, "2026-03-10", at(12))]
            case .cleared: stored + [Recorded(nil, "2026-03-10", at(12))]
            case .caughtUp: [Recorded(400, "2026-03-10", at(11))]
            }
        }

        var value: Int? {
            switch self {
            case .onANewDay, .againTheSameDay: 500
            case .cleared: nil
            case .caughtUp: 400
            }
        }

        @MainActor func make(on item: Item) {
            guard self != .caughtUp else { return item.catchUpValueHistory(timeZone: utc) }
            item.setCurrentValue(value, at: at(12), timeZone: utc)
            item.updatedAt = at(12)
        }
    }

    private func recorded(_ item: Item) -> [Recorded] {
        (item.valueHistory ?? []).map { Recorded($0.valueCents, $0.day, $0.setAt) }
            .sorted { $0.day < $1.day }
    }

    /// Reads all five relationships on `item` itself. A single link comes first
    /// and is required: one never loaded reads as nil after a rollback, where a
    /// list never loaded stops the process.
    private func expectEveryLink(on item: Item, history: [Recorded]) throws {
        try #require(item.soldTowardWishlistItem?.name == "Sold toward")
        try #require(item.boughtFromWishlistItem?.name == "Bought from")
        #expect(recorded(item) == history)
        #expect(item.photos?.map(\.imageData) == [Data([0x01])])
        #expect(item.plannedForWishlistItems?.map(\.name) == ["Planned for"])
    }

    @Test(arguments: Change.allCases)
    func aChangeRolledBackLeavesTheItemAsStoredAndCanBeMadeAgain(change: Change) throws {
        let container = try makeInMemoryContainer()
        let setup = ModelContext(container)
        let made = Item(name: "Telecaster", currentValueCents: 400)
        setup.insert(made)
        made.updatedAt = at(11)
        try setValueHistory(change.stored.map(\.entry), of: made)
        made.photos = [Photo(imageData: Data([0x01]), source: .device)]
        let planned = WishlistItem(name: "Planned for")
        let toward = WishlistItem(name: "Sold toward")
        let from = WishlistItem(name: "Bought from")
        for wish in [planned, toward, from] { setup.insert(wish) }
        planned.plannedSaleItems = [made]
        made.soldTowardWishlistItem = toward
        from.boughtItem = made
        try setup.save()

        // Fetched, so nothing is loaded: the state an edit in the app starts from.
        let context = ModelContext(container)
        let item = try #require(try context.fetch(FetchDescriptor<Item>()).first)
        change.make(on: item)
        try #require(context.hasChanges)

        context.rollback()
        #expect(!context.hasChanges)
        try expectEveryLink(on: item, history: change.stored)
        #expect(item.currentValueCents == 400)
        #expect(item.updatedAt == at(11))

        change.make(on: item)
        try context.save()
        let elsewhere = ModelContext(container)
        let found = try #require(try elsewhere.fetch(FetchDescriptor<Item>()).first)
        try expectEveryLink(on: found, history: change.expected)
        #expect(found.currentValueCents == change.value)
        // None left behind without an item.
        #expect(try elsewhere.fetchCount(FetchDescriptor<ValueEntry>()) == change.expected.count)
    }

    @Test func aNewItemRolledBackLeavesNothing() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)
        let item = Item(
            name: "Telecaster", currentValueCents: 400,
            photos: [Photo(imageData: Data([0x01]), source: .device)])
        context.insert(item)
        try #require(try context.fetchCount(FetchDescriptor<ValueEntry>()) == 1)

        context.rollback()
        // Saved, so anything the rollback missed would reach the store.
        try context.save()
        for reader in [context, ModelContext(container)] {
            #expect(try reader.fetchCount(FetchDescriptor<Item>()) == 0)
            #expect(try reader.fetchCount(FetchDescriptor<ValueEntry>()) == 0)
            #expect(try reader.fetchCount(FetchDescriptor<Photo>()) == 0)
        }
    }
}
