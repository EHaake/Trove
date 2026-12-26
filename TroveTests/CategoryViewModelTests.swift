import Foundation
import SwiftData
import Testing
@testable import Trove

/// Noon in UTC on 2026-12-22. Never `.now`.
private let noon = Date(timeIntervalSince1970: 1_797_940_800)
private let day: TimeInterval = 86_400

/// `026` plan §6: what a category's page says, on each of its three tabs.
@Suite("Category view model")
struct CategoryViewModelTests {
    private let context: ModelContext
    private let library: CollectionLibrary
    private let suite = "CategoryViewModelTests.\(UUID().uuidString)"

    init() throws {
        context = try makeInMemoryContext()
        library = CollectionLibrary(modelContext: context, now: { noon }, timeZone: .gmt)
    }

    /// In whole dollars, bought and valued 400 days before noon.
    @discardableResult
    private func piece(
        _ name: String, _ path: String = "Photo/Lenses", keep: Int = 3, paid: Int = 100, value: Int? = nil,
        sold: (daysAgo: Double, price: Int)? = nil
    ) -> Item {
        let item = Item(
            name: name, categoryPath: path, purchasePriceCents: paid * 100, purchaseDate: noon - 400 * day, desireToKeep: keep)
        context.insert(item)
        if let value { item.setCurrentValue(value * 100, at: noon - 400 * day) }
        if let sold {
            item.sale = Sale(date: noon - sold.daysAgo * day, priceCents: sold.price * 100, location: nil, note: nil)
        }
        return item
    }

    /// Over the same choices each time, as after a relaunch.
    private func choices() -> BrowseChoices { BrowseChoices(defaults: UserDefaults(suiteName: suite)!) }

    private func loaded(_ key: String = "photo", choices: BrowseChoices? = nil) throws -> CategoryViewModel {
        try context.save()
        let viewModel = CategoryViewModel(key: key, library: library, choices: choices ?? self.choices())
        viewModel.load()
        return viewModel
    }

    private func page(_ key: String = "photo") throws -> CategoryViewModel.Page { try #require(try loaded(key).page) }

    // MARK: - The Overview

    /// Added up by hand from the seed.
    @Test func theExampleMicrophones() throws {
        try UITestSeed.collection(into: context, now: noon)
        let page = try page("microphones"), overview = try #require(page.overview)
        #expect(page.name == "Microphones" && page.count == "8 pieces")
        #expect(overview.value == "$6,680" && overview.line?.endCents == 668_000)
        #expect(overview.paid == "$7,975")
        #expect(overview.gain == .init(text: "\u{2212}\u{2060}$1,295", kind: .loss))
        #expect(overview.sales == .init(text: "\u{2212}\u{2060}$69", kind: .loss))
        #expect(overview.types.map(\.name) == ["Condenser", "Ribbon", "Dynamic"])
        #expect(overview.types.map(\.count) == ["4 pieces", "1 piece", "3 pieces"])
        #expect(overview.types.map(\.value) == ["$4,920", "$1,060", "$700"])
        #expect(overview.wish?.name == "Coles 4038" && overview.wish?.line == "Ribbon, Soon" && overview.wish?.cost == "$1,250")
        #expect(overview.wish?.readyToSell == "Pieces here you rated 1 or 2 are worth $345.")
        #expect(overview.up?.name == "Royer R-121" && overview.up?.percent == .init(text: "+8%", kind: .gain))
        #expect(overview.down?.name == "Rode NT1 5th Generation" && overview.down?.percent == .init(text: "\u{2212}\u{2060}38%", kind: .loss))
        #expect(page.sold?.line == "On 1 sale for $110")
    }

    /// A page's figures are its category's as the library has them, for every one.
    ///
    /// Its mutations: a page over every piece → red; one keyed by its name → red.
    @Test func everyCategorysFiguresAreTheLibrarys() throws {
        try UITestSeed.collection(into: context, now: noon)
        try context.save()
        library.load()
        #expect(library.categories.count == 7)
        for category in library.categories {
            let figures = category.figures
            let page = try page(category.key), overview = try #require(page.overview)
            #expect(page.name == category.name)
            #expect(page.count == CollectionCopy.pieces(figures.count))
            #expect(overview.value == figures.valueCents.formattedAsWholeCurrency(currencyCode: "USD"))
            #expect(overview.line?.endCents == figures.valueCents)
            #expect(page.sections.reduce(0) { $0 + $1.pieces.count } == figures.count)
            #expect(overview.types.map(\.share).reduce(0, +) > 0.999 && overview.types.map(\.share).reduce(0, +) < 1.001)
            #expect(page.sold?.sales.count ?? 0 == figures.sales.count)
        }
    }

    /// The bars are parts of the category, and a type with no value has none.
    @Test func aTypesBarIsItsPartOfTheCategory() throws {
        piece("Loose", "Photo", value: 700)
        piece("Lens", "Photo/Lenses", value: 200)
        piece("Second lens", "photo/lenses/Sony E", value: 50)
        piece("Camera", "Photo/Cameras", value: 50)
        piece("Tripod", "Photo/Support")
        // Of another category, by the same type.
        piece("Glass", "Audio/Lenses", value: 5_000)
        let types = try #require(try page().overview).types
        #expect(types.map(\.name) == ["Lenses", "Cameras", "Support", "No type"])
        #expect(types.map(\.id) == ["lenses", "cameras", "support", ""])
        #expect(types.map(\.share) == [0.25, 0.05, 0, 0.7])
        #expect(types.map(\.value) == ["$250", "$50", nil, "$700"])
        #expect(types.map(\.count) == ["2 pieces", "1 piece", "1 piece", "1 piece"])
    }

    /// The Wishlist's own order decides between two wanted equally soon.
    ///
    /// Its mutation: the first wish of any category → red.
    @Test func theNextWishIsTheSoonestHere() throws {
        piece("Lens", value: 200)
        for (name, path, howSoon, order) in [
            ("Amp", "Music/Amps", 3, 0), ("Tripod", "Photo/Support", 1, 1), ("Second", "Photo", 2, 3), ("First", "photo", 2, 2),
        ] {
            context.insert(WishlistItem(
                name: name, categoryPath: path, estimatedCostCents: 90_000, desireToOwn: howSoon, sortOrder: order))
        }
        let wish = try #require(try page().overview?.wish)
        #expect(wish.name == "First" && wish.line == "photo, Soon" && wish.cost == "$900")
    }

    /// What could go toward it: the pieces rated 1 or 2 that have a value.
    ///
    /// Its mutations: rating 3 counted → red; another category's counted → red;
    /// "$0" when there are none → red.
    @Test func thePiecesRatedOneOrTwoAreAddedUp() throws {
        context.insert(WishlistItem(name: "Tripod", categoryPath: "Photo", estimatedCostCents: 90_000))
        piece("Three", keep: 3, value: 1_000)
        piece("Unvalued", keep: 1)
        piece("Amp", "Music/Amps", keep: 1, value: 5_000)
        piece("Gone", keep: 1, value: 300, sold: (10, 300))
        let none = try #require(try page().overview?.wish)
        #expect(none.readyToSell == nil)

        piece("One", keep: 1, value: 40)
        piece("Two", keep: 2, value: 720)
        let both = try #require(try page().overview?.wish)
        #expect(both.readyToSell == "Pieces here you rated 1 or 2 are worth $760.")
    }

    /// By the share of what was paid, and not by money. Nothing was paid for one,
    /// which has no share.
    @Test func upAndDownGoByWhatWasPaid() throws {
        piece("Most money", paid: 1_000, value: 1_300)
        piece("Most", paid: 100, value: 140)
        piece("Present", paid: 0, value: 900)
        piece("Unvalued", paid: 10)
        piece("Least money", paid: 1_000, value: 700)
        let lens = piece("Least", paid: 100, value: 57)
        let overview = try #require(try page().overview)
        #expect(overview.up?.name == "Most" && overview.up?.percent == .init(text: "+40%", kind: .gain))
        #expect(overview.down == .init(route: .piece(lens.id, row: lens.persistentModelID), name: "Least", percent: .init(text: "\u{2212}\u{2060}43%", kind: .loss)))
    }

    /// Its mutations: the smallest gain called a loss → red; a piece worth what
    /// was paid in either → red.
    @Test(arguments: [
        ([140], "+40%", nil), ([100], nil, nil), ([140, 120], "+40%", nil), ([80, 60], nil, "\u{2212}\u{2060}40%"),
        ([1_300], "+1,200%", nil), ([0], nil, "\u{2212}\u{2060}100%"),
    ])
    func oneWayAloneLeavesTheOtherOut(values: [Int], up: String?, down: String?) throws {
        for (index, value) in values.enumerated() { piece("Lens \(index)", paid: 100, value: value) }
        let overview = try #require(try page().overview)
        #expect(overview.up?.percent.text == up)
        #expect(overview.down?.percent.text == down)
    }

    /// It would read "+0%".
    @Test func aShareThatRoundsToNothingIsNeither() throws {
        piece("Up", paid: 10_000, value: 10_010)
        piece("Down", paid: 10_000, value: 9_990)
        let overview = try #require(try page().overview)
        #expect(overview.up == nil && overview.down == nil)
    }

    /// Each part is absent when there is nothing to say of it. "$0" would be a
    /// claim.
    @Test func withNothingValuedOnlyTheTypesAreLeft() throws {
        piece("Lens")
        let overview = try #require(try page().overview)
        #expect(overview.value == nil && overview.line == nil && overview.paid == nil && overview.gain == nil)
        #expect(overview.sales == nil && overview.wish == nil && overview.up == nil && overview.down == nil)
        #expect(overview.types.map(\.name) == ["Lenses"] && overview.types.map(\.value) == [nil])
    }

    /// As on Collection: worth $0 now, with a chart.
    @Test func withEverythingSoldThereAreAChartAndTheSales() throws {
        piece("Lens", paid: 300, value: 350, sold: (10, 340))
        let page = try page(), overview = try #require(page.overview)
        #expect(page.count == "0 pieces" && page.sections.isEmpty)
        #expect(overview.value == "$0" && overview.line?.sales == 1 && overview.paid == nil && overview.gain == nil)
        #expect(overview.sales == .init(text: "+$40", kind: .gain) && overview.types.isEmpty)
        #expect(page.sold?.made == .init(text: "+$40", kind: .gain))
    }

    /// The page can be open when the last piece leaves. It keeps its name, and so
    /// does + there.
    @Test func anEmptiedCategoryKeepsItsName() throws {
        let lens = piece("Lens", value: 350)
        let viewModel = try loaded()
        #expect(viewModel.page?.overview != nil)
        context.delete(lens)
        try context.save()
        viewModel.load()
        let page = try #require(viewModel.page)
        #expect(page.name == "Photo" && page.count == "0 pieces")
        #expect(page.overview == nil && page.sections.isEmpty && page.sold == nil && !page.hasFailed)
        #expect(library.name(ofCategory: "photo") == "Photo" && library.name(ofCategory: "music") == nil)
    }

    @Test func piecesWithNoCategoryHaveAPageOfTheirOwn() throws {
        piece("Lens", "", value: 350)
        piece("Camera", "Photo", value: 350)
        let page = try page("")
        #expect(page.name == "No category" && page.count == "1 piece")
        #expect(page.overview?.types.map(\.name) == ["No type"])
    }

    @Test func aPeriodIsSharedWithEveryPage() throws {
        piece("Lens", value: 350)
        let choices = choices(), viewModel = try loaded(choices: choices)
        #expect(viewModel.page?.overview?.period == .threeYears)
        viewModel.choose(.month)
        #expect(viewModel.page?.overview?.period == .month && viewModel.page?.overview?.line?.start == Day("2026-11-22"))
        #expect(choices.period == .month)
    }

    // MARK: - Pieces (G8)

    /// Every order holds each piece once, numbered through, and its sections'
    /// values are the category's.
    ///
    /// Its mutations: rating 1 left out → red; numbers starting again in each
    /// section → red.
    @Test(arguments: BrowseChoices.Organize.allCases)
    func theSectionsAddUpToTheCategory(organize: BrowseChoices.Organize) throws {
        try UITestSeed.collection(into: context, now: noon)
        try context.save()
        library.load()
        for category in library.categories {
            let viewModel = try loaded(category.key)
            viewModel.organize(by: organize)
            let sections = try #require(viewModel.page).sections
            #expect(sections.compactMap(\.valueCents).reduce(0, +) == category.figures.valueCents)
            let pieces = sections.flatMap(\.pieces).map(\.id)
            #expect(pieces.count == category.figures.count && Set(pieces).count == pieces.count)
            var number = 1
            for section in sections {
                #expect(section.firstNumber == number)
                number += section.pieces.count
                let values = section.pieces.map { $0.valueCents ?? -1 }
                #expect(values == values.sorted(by: >), "\(section.name) isn't by value, or has one without a value before others")
            }
        }
    }

    private func fill() {
        piece("Loose", "Photo", keep: 5, value: 9_000)
        piece("Camera", "Photo/Cameras", keep: 5, value: 500)
        piece("Old camera", "Photo/cameras/Film", keep: 1)
        piece("Lens", "Photo/Lenses", keep: 4, value: 2_000)
        piece("Tripod", "Photo/Support", keep: 9)
    }

    /// In words, and in their order: by value, "No type" last, and one with no
    /// value at all saying so.
    @Test func byTypeTheSectionsAreNamedAsTheirTypes() throws {
        fill()
        let sections = try page().sections
        #expect(sections.map(\.name) == ["Lenses", "Cameras", "Support", "No type"])
        #expect(sections.map(\.line) == ["Type, 1 piece", "Type, 2 pieces", "Type, 1 piece", "Type, 1 piece"])
        #expect(sections.map(\.value) == ["$2,000", "$500", nil, "$9,000"])
        #expect(sections[1].pieces.map(\.name) == ["Camera", "Old camera"])
        #expect(sections.map(\.isOpen) == [true, true, true, true])
    }

    /// A rating no longer on the scale counts as the nearest, as on its row.
    @Test func byKeepTheyGoFromFiveToOneAndSkipTheEmpty() throws {
        fill()
        let viewModel = try loaded()
        viewModel.organize(by: .keep)
        let sections = try #require(viewModel.page).sections
        #expect(sections.map(\.name) == ["Never selling", "Keeping", "Ready to sell"])
        #expect(sections.map(\.line) == ["Keep rating 5, 3 pieces", "Keep rating 4, 1 piece", "Keep rating 1, 1 piece"])
        #expect(sections.map(\.value) == ["$9,500", "$2,000", nil])
        #expect(sections[0].pieces.map(\.name) == ["Loose", "Camera", "Tripod"])
    }

    @Test func byValueTheyAreAllInOne() throws {
        fill()
        let viewModel = try loaded()
        viewModel.organize(by: .value)
        let sections = try #require(viewModel.page).sections
        #expect(sections.map(\.name) == ["All pieces"] && sections.map(\.line) == ["Highest value first, 5 pieces"])
        #expect(sections.first?.pieces.map(\.name) == ["Loose", "Lens", "Camera", "Old camera", "Tripod"])
    }

    /// Closing one leaves the numbers and the others, and lasts through a load
    /// and another order.
    @Test func aSectionClosesAndOpensAgain() throws {
        fill()
        let viewModel = try loaded()
        let cameras = try #require(viewModel.page).sections[1].id
        viewModel.toggle(cameras)
        #expect(viewModel.page?.sections.map(\.isOpen) == [true, false, true, true])
        #expect(viewModel.page?.sections.map(\.firstNumber) == [1, 2, 4, 5])

        viewModel.organize(by: .keep)
        #expect(viewModel.page?.sections.allSatisfy(\.isOpen) == true)
        viewModel.organize(by: .type)
        viewModel.load()
        #expect(viewModel.page?.sections.map(\.isOpen) == [true, false, true, true])
        viewModel.toggle(cameras)
        #expect(viewModel.page?.sections.allSatisfy(\.isOpen) == true)
    }

    /// Criterion 8, over new choices on the same defaults.
    @Test func eachCategoryKeepsItsChoicesAfterARelaunch() throws {
        fill()
        piece("Amp", "Music/Amps", value: 200)
        let photo = try loaded()
        photo.organize(by: .keep)
        photo.show(as: .squares)
        #expect(photo.page?.organize == .keep && photo.page?.layout == .squares)

        let again = try page()
        #expect(again.organize == .keep && again.layout == .squares && again.sections.first?.name == "Never selling")
        let music = try page("music")
        #expect(music.organize == .type && music.layout == .list)
    }

    /// A type tapped on the Overview: Pieces, by Type, its section open and to be
    /// brought to the top. The layout stays.
    ///
    /// Its mutations: a closed one left closed → red; the order left as it was →
    /// red.
    @Test func aTypeTappedOpensItsSection() throws {
        fill()
        let viewModel = try loaded()
        #expect(viewModel.side == .overview)
        let cameras = try #require(viewModel.page).sections[1].id
        viewModel.toggle(cameras)
        viewModel.organize(by: .keep)
        viewModel.show(as: .squares)

        viewModel.showPieces(ofType: "cameras")
        #expect(viewModel.side == .pieces && viewModel.page?.organize == .type && viewModel.page?.layout == .squares)
        #expect(viewModel.page?.sections.allSatisfy(\.isOpen) == true)
        #expect(viewModel.scrollTarget == cameras)
    }

    /// Its mutation: a tab by hand asking for the top as well → red.
    @Test func fromSalesOpensSoldAtTheTopAndATabKeepsItsPlace() throws {
        fill()
        let viewModel = try loaded()
        viewModel.show(.sold)
        #expect(viewModel.scrollTarget == nil)
        viewModel.show(.overview)

        viewModel.showSales()
        #expect(viewModel.side == .sold && viewModel.scrollTarget == TabListHeader.id)
    }

    // MARK: - Sold

    @Test func salesAreThoseOfTheCategoryNewestFirst() throws {
        piece("Older", paid: 500, sold: (30, 300))
        piece("Newer", "photo", paid: 100, sold: (10, 160))
        piece("Amp", "Music/Amps", paid: 100, sold: (5, 900))
        piece("Lens", value: 100)
        let sold = try #require(try page().sold)
        #expect(sold.made == .init(text: "\u{2212}\u{2060}$140", kind: .loss))
        #expect(sold.line == "On 2 sales for $460")
        #expect(sold.sales.map(\.name) == ["Newer", "Older"])
    }

    @Test func withNoSaleThereIsNothingToAddUp() throws {
        piece("Lens", value: 100)
        let page = try page()
        #expect(page.sold == nil)
    }

    // MARK: - Words

    @Test func anEmptyTabSaysWhichCategory() {
        #expect(CollectionCopy.nothing(in: "Photo") == "Nothing in Photo yet.")
        #expect(CollectionCopy.nothing(in: nil) == "Nothing here yet.")
        #expect(CollectionCopy.nothingSold
            == "Nothing sold from here yet. When you mark a piece sold, it moves to this page and stays in your charts up to the day it left.")
    }

    /// A reading that failed has no pieces either, and mustn't say so.
    @Test func aReadingThatFailedIsNotAnEmptyCategory() throws {
        struct Refused: Error {}
        let library = CollectionLibrary(modelContext: context, now: { noon }, timeZone: .gmt) { _ in throw Refused() }
        let viewModel = CategoryViewModel(key: "photo", library: library, choices: choices())
        viewModel.load()
        #expect(viewModel.page?.hasFailed == true)
    }
}
