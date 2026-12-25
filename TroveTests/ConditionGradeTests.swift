import Foundation
import SwiftData
import Testing
@testable import Trove

/// `025` plan §5 (spec criterion 6): the numbers a condition is set with, and
/// that every rating saved before them reads as it did.
@Suite("Condition grades")
struct ConditionGradeTests {
    /// G10: the spec's scale, typed out both ways.
    ///
    /// Its mutations: the number taken from the declared order → red; two
    /// numbers swapped → red; two titles swapped → red.
    @Test(arguments: [
        (Condition.broken, 1, "Broken"), (.fair, 2, "Fair"), (.good, 3, "Good"),
        (.veryGood, 4, "Very Good"), (.excellent, 5, "Excellent"), (.new, 6, "New"),
    ])
    func eachGradeHasItsNumberAndItsName(condition: Condition, grade: Int, title: String) {
        #expect(condition.grade == grade)
        #expect(Condition(grade: grade) == condition)
        #expect(condition.title == title)

        var changed: Condition = condition == .new ? .broken : .new
        changed.grade = grade
        #expect(changed == condition)
    }

    /// Its mutation: a number off the scale read as Excellent → red.
    @Test(arguments: [0, 7, -1])
    func aNumberOffTheScaleIsNoGradeAndSetsNothing(number: Int) {
        #expect(Condition(grade: number) == nil)
        var condition = Condition.fair
        condition.grade = number
        #expect(condition == .fair)
    }

    /// A form given each number saves its grade, read back on a context of its
    /// own as the saved text an earlier Trove wrote. Very Good is still Good
    /// with a refinement.
    ///
    /// Its mutations: `save()` leaving the condition out → red, five of six
    /// (a new item is Excellent); two numbers swapped → red, those two.
    @Test(arguments: [
        (1, "broken", nil), (2, "fair", nil), (3, "good", nil),
        (4, "good", "very good"), (5, "excellent", nil), (6, "new", nil),
    ] as [(Int, String, String?)])
    func aFormSavesTheGradeOfTheNumberItIsGiven(grade: Int, raw: String, refinement: String?) throws {
        let container = try makeInMemoryContainer()
        let form = ItemFormViewModel(modelContext: ModelContext(container))
        form.name = "Martin D-18"
        form.categoryPath = "Music/Guitars"
        form.purchasePrice = 1_800
        form.condition.grade = grade
        #expect(form.save())

        let stored = try #require(try ModelContext(container).fetch(FetchDescriptor<Item>()).first)
        #expect(stored.conditionRawValue == raw)
        #expect(stored.conditionRefinement == refinement)
        #expect(stored.condition.grade == grade)
    }

    /// G12: a collection saved before `025` keeps every rating, grade and
    /// level. The literals are what `Fixtures/Stores/stores-fixtures.md` says
    /// was written. It holds no Broken item: `ModelTests` pins that saved text.
    ///
    /// Real disk I/O, deliberately: opening an older file is what is tested.
    ///
    /// Its mutations: a `Condition` raw value renamed → red; the refinement not
    /// read → red, the rangefinder.
    @Test func aCollectionSavedBeforeTheNumbersReadsTheSame() throws {
        let directory = URL.temporaryDirectory.appending(path: "grades-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let fixture = URL(filePath: #filePath).deletingLastPathComponent()
            .appending(path: "Fixtures/Stores/pre-016.store")
        try FileManager.default.copyItem(at: fixture, to: directory.appending(path: "default.store"))

        // Without the mirror: on a signed-in simulator these rows would sync.
        let context = ModelContext(
            try TroveStore.buildContainer(TroveStore.configurations(for: .localOnly, directory: directory))
        )

        let items = try context.fetch(FetchDescriptor<Item>(sortBy: [SortDescriptor(\.name)]))
        #expect(items.map { "\($0.name): \($0.desireToKeep), \($0.condition.grade) \($0.condition.title)" } == [
            "Fixture Offset Guitar: 2, 3 Good",
            "Fixture Open Headphones: 3, 6 New",
            "Fixture Portrait Lens: 3, 5 Excellent",
            "Fixture Practice Amp: 1, 2 Fair",
            "Fixture Rangefinder: 5, 4 Very Good",
            "Fixture Tube Preamp: 3, 5 Excellent",
            "Fixture Turntable: 4, 5 Excellent",
            "Fixture Twin Pedal A: 3, 5 Excellent",
            "Fixture Twin Pedal B: 3, 5 Excellent",
        ])

        let wanted = try context.fetch(FetchDescriptor<WishlistItem>(sortBy: [SortDescriptor(\.name)]))
        #expect(wanted.map { "\($0.name): \($0.desireToOwn) \(DesireToOwnLevel(clamping: $0.desireToOwn).summary)" } == [
            "Fixture Tube Preamp: 3 Next",
            "Fixture Wide Lens: 1 Someday",
        ])
    }
}
