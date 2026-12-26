import Foundation
import SwiftData
import Testing
@testable import Trove

/// Noon in UTC on 2026-12-22. Never `.now`.
private let noon = Date(timeIntervalSince1970: 1_797_940_800)
private let day: TimeInterval = 86_400

/// In whole dollars, by days before noon.
@discardableResult
private func piece(
    _ name: String, _ path: String = "Photo/Lenses", bought: Double = 400, paid: Int = 100,
    values: [(Double, Int)] = [], sold: (Double, Int)? = nil, into context: ModelContext
) -> Item {
    let item = Item(name: name, categoryPath: path, purchasePriceCents: paid * 100, purchaseDate: noon - bought * day)
    context.insert(item)
    for (ago, value) in values { item.setCurrentValue(value * 100, at: noon - ago * day) }
    if let sold {
        item.sale = Sale(date: noon - sold.0 * day, priceCents: sold.1 * 100, location: nil, note: nil)
    }
    return item
}

private func freshChoices() -> BrowseChoices {
    BrowseChoices(defaults: UserDefaults(suiteName: "CollectionViewModelTests.\(UUID().uuidString)")!)
}

/// `026` plan §6: what Collection's first page says.
@Suite("Collection view model")
struct CollectionViewModelTests {
    private let context: ModelContext
    private let library: CollectionLibrary

    init() throws {
        context = try makeInMemoryContext()
        library = CollectionLibrary(modelContext: context, now: { noon }, timeZone: .gmt)
    }

    private func loaded(_ choices: BrowseChoices = freshChoices()) throws -> CollectionViewModel {
        try context.save()
        let viewModel = CollectionViewModel(library: library, choices: choices)
        viewModel.load()
        return viewModel
    }

    // MARK: - The period (G7)

    /// A lens bought five years ago and valued again on the day each period
    /// starts, a camera bought 100 days ago at what it is worth, and an amp
    /// bought 400 days ago and sold 10 days ago for $80 over its value.
    ///
    /// Its mutations: `choose` that saves and doesn't work the line out again →
    /// red; the line worked out over a period of its own → red.
    @Test func aPeriodChangesTheLineTheChangeAndTheCountsTogether() throws {
        piece("Lens", bought: 1_826, paid: 1_000, values: [
            (1_826, 1_000), (1_096, 1_100), (365, 1_200), (183, 1_250), (30, 1_300), (0, 1_310),
        ], into: context)
        piece("Camera", bought: 100, paid: 500, values: [(100, 500)], into: context)
        piece("Amp", "Music/Amps", bought: 400, paid: 300, values: [(400, 300)], sold: (10, 380), into: context)
        let choices = freshChoices()
        let viewModel = try loaded(choices)
        #expect(viewModel.page?.period == .threeYears)

        let expected: [(ChartPeriod, start: String, change: Int, buys: Int, sales: Int)] = [
            (.month, "2026-11-22", 90, 0, 1), (.halfYear, "2026-06-22", 140, 1, 1), (.year, "2025-12-22", 190, 1, 1),
            (.threeYears, "2023-12-22", 290, 2, 1), (.all, "2021-12-22", 390, 3, 1),
        ]
        for (period, start, change, buys, sales) in expected {
            viewModel.choose(period)
            let page = try #require(viewModel.page), line = try #require(page.line)
            #expect(page.period == period)
            #expect(line.start == Day(start), "\(period) starts on day \(line.start)")
            #expect((line.changeCents, line.buys, line.sales) == (change * 100, buys, sales), "\(period)")
            #expect(line.endCents == 181_000 && page.value == "$1,810")
            #expect(choices.period == period, "it isn't remembered")
        }
    }

    /// Another page can choose a period while this one is covered.
    @Test func aPeriodChosenElsewhereIsThereOnTheNextLoad() throws {
        piece("Lens", bought: 1_826, paid: 1_000, values: [(1_826, 1_000)], into: context)
        let choices = freshChoices()
        let viewModel = try loaded(choices)
        choices.period = .month
        viewModel.load()
        #expect(viewModel.page?.period == .month)
        #expect(viewModel.page?.line?.start == Day("2026-11-22"))
    }

    /// Its mutation: `load` that leaves the page when the library wasn't stale →
    /// red.
    @Test func aSaveIsOnThePageAfterTheNextLoad() throws {
        piece("Lens", paid: 100, values: [(400, 100)], into: context)
        let viewModel = try loaded()
        let changes = viewModel.changes

        piece("Camera", paid: 500, values: [(400, 700)], into: context)
        try context.save()
        #expect(viewModel.changes > changes)
        // The add sheet's closing reads the store first.
        library.loadIfStale()
        viewModel.load()
        #expect(viewModel.page?.value == "$800")
        #expect(viewModel.page?.line?.endCents == 80_000)
    }

    // MARK: - The figures

    /// Criterion 3, as they are written. The amounts are `CollectionLibraryTests`'.
    @Test func theExampleCollectionsFigures() throws {
        try UITestSeed.collection(into: context, now: noon)
        let page = try #require(try loaded().page)
        #expect(page.summary == "90 pieces in 7 categories")
        #expect(page.value == "$117,265")
        #expect(page.paid == "$130,356")
        #expect(page.gain == .init(text: "\u{2212}\u{2060}$13,091", kind: .loss))
        #expect(page.sales == .init(text: "\u{2212}\u{2060}$3,263", kind: .loss))
        #expect(page.unvalued == .init(count: 6, route: .unvalued))
        #expect(page.categories.map(\.name).first == "Photo" && page.categories.count == 7)
        #expect(!page.isEmpty)
    }

    @Test(arguments: [(0, 0, "0 pieces"), (1, 1, "1 piece in 1 category"), (2, 1, "2 pieces in 1 category"), (90, 7, "90 pieces in 7 categories")])
    func whatIsOwnedIsCounted(pieces: Int, categories: Int, text: String) {
        #expect(CollectionCopy.summary(pieces: pieces, categories: categories) == text)
    }

    /// A category all sold is listed, and holds no piece.
    @Test func onlyCategoriesWithAPieceAreCounted() throws {
        piece("Lens", values: [(400, 100)], into: context)
        piece("Amp", "Music/Amps", values: [(400, 100)], sold: (10, 100), into: context)
        let page = try #require(try loaded().page)
        #expect(page.summary == "1 piece in 1 category")
        #expect(page.categories.count == 2)
    }

    // MARK: - Pieces with no value

    /// One opens itself (R8), so it has to be the right one.
    ///
    /// Its mutations: `owned.first` whatever its value → red; two opening the
    /// first of them → red.
    @Test func theOnlyPieceWithoutAValueOpensItself() throws {
        piece("Lens", values: [(400, 100)], into: context)
        let camera = piece("Camera", into: context)
        // Sold ones are past valuing.
        piece("Amp", "Music/Amps", sold: (10, 100), into: context)
        let viewModel = try loaded()
        #expect(viewModel.page?.unvalued == .init(count: 1, route: .piece(camera.id, row: camera.persistentModelID)))

        piece("Tripod", into: context)
        try context.save()
        viewModel.load()
        #expect(viewModel.page?.unvalued == .init(count: 2, route: .unvalued))
    }

    @Test func withEveryPieceValuedThereIsNothingToKeepCurrent() throws {
        piece("Lens", values: [(400, 100)], into: context)
        #expect(try #require(try loaded().page).unvalued == nil)
    }

    @Test func theyAreCountedInWords() {
        #expect(CollectionCopy.unvalued(1) == "1 piece has no value yet")
        #expect(CollectionCopy.unvaluedDetail(1) == "It isn't in the total.")
        #expect(CollectionCopy.showUnvalued(1) == "Show it")
        #expect(CollectionCopy.unvalued(3) == "3 pieces have no value yet")
        #expect(CollectionCopy.unvaluedDetail(3) == "They aren't in the total.")
        #expect(CollectionCopy.showUnvalued(3) == "Show them")
    }

    /// "$0" would be a claim. A sale still has its own figure.
    ///
    /// Its mutations: the value or the line without its gate → red.
    @Test(arguments: [false, true])
    func withNothingValuedThereIsNoFigure(hasSale: Bool) throws {
        piece("Lens", into: context)
        piece("Camera", "Photo/Cameras", into: context)
        if hasSale { piece("Amp", "Music/Amps", paid: 100, sold: (10, 140), into: context) }
        let page = try #require(try loaded().page)
        #expect(page.value == nil && page.line == nil && page.paid == nil && page.gain == nil)
        #expect(page.sales == (hasSale ? .init(text: "+$40", kind: .gain) : nil))
        let photo = try #require(page.categories.first)
        #expect(photo.value == nil && photo.gain == nil && photo.line == "2 pieces")
        #expect(photo.topPieces.count == 2)
    }

    // MARK: - Nothing owned

    /// Everything sold is worth $0, and has its chart (plan §10).
    @Test func withEverythingSoldThereIsAChartAndNoGain() throws {
        piece("Amp", "Music/Amps", paid: 300, values: [(400, 350)], sold: (10, 340), into: context)
        let page = try #require(try loaded().page)
        #expect(!page.isEmpty)
        #expect(page.summary == "0 pieces")
        #expect(page.value == "$0" && page.line?.endCents == 0 && page.line?.sales == 1)
        #expect(page.paid == nil && page.gain == nil && page.unvalued == nil)
        #expect(page.sales == .init(text: "+$40", kind: .gain))
        let music = try #require(page.categories.first)
        #expect(music.isAllSold && music.line == "Nothing here now, 1 sold")
        #expect(music.value == nil && music.gain == nil && music.topPieces.isEmpty && music.types.isEmpty)
    }

    @Test func nothingOwnedAndNothingSoldIsEmpty() throws {
        #expect(try #require(try loaded().page).isEmpty)
    }

    // MARK: - A category's row

    @Test func aCategorySaysItsPartAndItsGain() throws {
        piece("Lens", "Photo/Lenses", paid: 500, values: [(400, 700)], into: context)
        piece("Camera", "Photo/Cameras", paid: 200, values: [(400, 200)], into: context)
        piece("Amp", "Music/Amps", paid: 140, values: [(400, 100)], into: context)
        piece("Cable", "Audio/Cables", paid: 1, values: [(400, 1)], into: context)
        let categories = try #require(try loaded().page).categories
        #expect(categories.map(\.id) == ["photo", "music", "audio"])
        #expect(categories.map(\.value) == ["$900", "$100", "$1"])
        #expect(categories.map(\.line) == [
            "2 pieces, 90% of the collection", "1 piece, 10% of the collection", "1 piece, under 1% of the collection",
        ])
        #expect(categories.map(\.gain) == [
            .init(text: "+$200", kind: .gain), .init(text: "\u{2212}\u{2060}$40", kind: .loss), .init(text: "No change", kind: .neither),
        ])
        #expect(categories.map(\.types) == [["Lenses", "Cameras"], ["Amps"], ["Cables"]])
    }

    /// The row behind a picture is asked for as it is drawn (G16).
    @Test func aDeletedPiecesPictureHasNoRow() throws {
        let lens = piece("Lens", values: [(400, 100)], into: context)
        let viewModel = try loaded()
        let id = try #require(viewModel.page?.categories.first?.topPieces.first)
        #expect(viewModel.item(id)?.name == "Lens")
        context.delete(lens)
        try context.save()
        #expect(viewModel.item(id) == nil)
    }
}
