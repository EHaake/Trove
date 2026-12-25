import Foundation
import Testing
@testable import Trove

/// `026` plan §4 (G7): the chart's period and each category's choices, and that
/// they are there after a relaunch. The keys and the words are typed out, because
/// they are what is on people's phones.
@Suite("Browse choices")
struct BrowseChoicesTests {
    private let name = "BrowseChoicesTests.\(UUID().uuidString)"

    /// The same suite each time, as after a relaunch.
    private func defaults() -> UserDefaults { UserDefaults(suiteName: name)! }

    @Test func nothingSavedIsThreeYearsByTypeInAList() {
        let choices = BrowseChoices(defaults: defaults())
        #expect(choices.period == .threeYears)
        #expect(choices.organize(in: "photo") == .type)
        #expect(choices.layout(in: "photo") == .list)
    }

    @Test(arguments: [
        ("1M", ChartPeriod.month), ("6M", .halfYear), ("1Y", .year), ("3Y", .threeYears), ("All", .all),
    ])
    func aPeriodIsSavedAndReadBack(saved: String, period: ChartPeriod) {
        BrowseChoices(defaults: defaults()).period = period
        #expect(defaults().string(forKey: "chart.period") == saved)
        #expect(BrowseChoices(defaults: defaults()).period == period)
    }

    @Test(arguments: [("type", BrowseChoices.Organize.type), ("keep", .keep), ("value", .value)])
    func howPiecesAreOrganizedIsSavedAndReadBack(saved: String, organize: BrowseChoices.Organize) {
        let choices = BrowseChoices(defaults: defaults())
        choices.setOrganize(organize, in: "pc components")
        #expect(choices.organize(in: "pc components") == organize)
        #expect(defaults().string(forKey: "category.pc components.organize") == saved)
        #expect(BrowseChoices(defaults: defaults()).organize(in: "pc components") == organize)
    }

    @Test(arguments: [("list", BrowseChoices.Layout.list), ("squares", .squares)])
    func theLayoutIsSavedAndReadBack(saved: String, layout: BrowseChoices.Layout) {
        let choices = BrowseChoices(defaults: defaults())
        choices.setLayout(layout, in: "photo")
        #expect(choices.layout(in: "photo") == layout)
        #expect(defaults().string(forKey: "category.photo.view") == saved)
        #expect(BrowseChoices(defaults: defaults()).layout(in: "photo") == layout)
    }

    /// Pieces with no category have an empty key, and choices of their own.
    @Test func eachCategoryKeepsItsOwn() {
        let choices = BrowseChoices(defaults: defaults())
        choices.setOrganize(.keep, in: "photo")
        choices.setLayout(.squares, in: "")

        let relaunched = BrowseChoices(defaults: defaults())
        #expect(relaunched.organize(in: "photo") == .keep)
        #expect(relaunched.layout(in: "photo") == .list)
        #expect(relaunched.organize(in: "music") == .type)
        #expect(relaunched.layout(in: "music") == .list)
        #expect(relaunched.organize(in: "") == .type)
        #expect(relaunched.layout(in: "") == .squares)
    }

    /// Choosing one doesn't save the other's default as if it had been chosen.
    @Test func onlyWhatWasChosenIsSaved() {
        BrowseChoices(defaults: defaults()).setLayout(.squares, in: "photo")
        #expect(defaults().string(forKey: "category.photo.organize") == nil)
        #expect(defaults().string(forKey: "chart.period") == nil)
    }

    @Test func aWordThisVersionDoesNotKnowReadsAsTheDefault() {
        defaults().set("10Y", forKey: "chart.period")
        defaults().set("groups", forKey: "category.photo.organize")
        defaults().set("wall", forKey: "category.photo.view")
        let choices = BrowseChoices(defaults: defaults())
        #expect(choices.period == .threeYears)
        #expect(choices.organize(in: "photo") == .type)
        #expect(choices.layout(in: "photo") == .list)
    }
}
