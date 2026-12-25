import SwiftData
import SwiftUI
import Testing
import UIKit
@testable import Trove

/// The wishlist's form as the phone draws it. Its header, its scroll and its bar
/// are `FormLayout`, which the item form's suite measures; this is that the
/// form's own fields and its own Save are in it (`025` T016).
@Suite("Wishlist form screen", .serialized)
struct WishlistFormScreenTests {
    private struct Refused: LocalizedError { var errorDescription: String? { "The phone is full" } }

    private func wanted() -> WishlistItem {
        WishlistItem(name: "Leica M6", categoryPath: "Photography/Cameras", estimatedCostCents: 310_000)
    }

    private func open(
        _ wanted: WishlistItem, height: CGFloat = 667, saveContext: @escaping (ModelContext) throws -> Void = { try $0.save() }
    ) throws -> ScreenHost {
        let container = try makeInMemoryContainer()
        container.mainContext.insert(wanted)
        try container.mainContext.save()
        return try ScreenHost(over: container, inSheet: true, height: height) {
            NavigationStack { WishlistFormView(modelContext: container.mainContext, editing: wanted, saveContext: saveContext) }
        }
    }

    private func element(_ label: String, on screen: ScreenHost) async throws -> NSObject {
        try #require(await screen.elements().first { $0.accessibilityLabel?.lowercased() == label.lowercased() }, "no \(label)")
    }

    /// G57 through the field itself: another currency's price stops the Save, is
    /// marked and stays as typed; the entry's own, pasted, is saved.
    ///
    /// Its mutations: the cost's `refusable` dropped → red; its `isInvalid`
    /// dropped → red; the sentence not drawn → red.
    @Test func aPastedCostIsReadOrStopsTheSave() async throws {
        let wanted = wanted()
        let screen = try open(wanted, height: 1_400)
        defer { screen.close() }
        _ = try await screen.texts(awaiting: ["3,100", "Save"])
        let cost = try #require(screen.textFields.first { $0.text == "3,100" })
        cost.typeWithoutTheSystemKeyboard()
        func type(_ text: String, replacing: Bool = true) {
            if !cost.isFirstResponder { #expect(cost.becomeFirstResponder()) }
            if replacing { cost.selectAll(nil) }
            cost.insertText(text)
        }
        func hasRedRule() throws -> Bool {
            let foot = cost.convert(cost.bounds, to: nil).maxY
            return try Drawing(screen.picture()).box(of: ThemeColors.light.red, in: CGRect(x: 45, y: foot, width: 60, height: 20))?.width == 60
        }
        type("€1,200")
        _ = try await screen.texts()

        let save = try await element("Save changes", on: screen)
        #expect(save.accessibilityActivate())
        let sentence = "NEEDS A COST IN NUMBERS ONLY"
        let refused = try await screen.texts(awaiting: [sentence]).map(\.string)
        #expect(refused.contains(sentence))
        #expect(wanted.estimatedCostCents == 310_000 && cost.text == "€1,200")
        #expect(try hasRedRule(), "refused, and no red rule under it")

        // Changed, still wrong, and left.
        type(" ", replacing: false)
        cost.resignFirstResponder()
        _ = try await screen.texts()
        #expect(try hasRedRule(), "left as wrong as it was, and no red rule under it")

        type("$1,200")
        _ = try await screen.texts()
        #expect(save.accessibilityActivate())
        #expect(wanted.estimatedCostCents == 120_000)
    }

    /// A quick pick sets the cost, so it is in the money the cost is in.
    ///
    /// Its mutation: the chips in dollars → red.
    @Test func theQuickPicksAreInTheEntrysCurrency() async throws {
        let wanted = wanted()
        wanted.currencyCode = "EUR"
        let screen = try open(wanted, height: 1_400)
        defer { screen.close() }
        let texts = try await screen.texts(awaiting: ["€2,500"]).map(\.string)
        #expect(["€250", "€500", "€1,000", "€2,500"].allSatisfy(texts.contains) && !texts.contains { $0.contains("$") }, "drawn are \(texts)")
    }

    /// Every field a Save can refuse is marked, whatever kind it is.
    ///
    /// Its mutations: any one field's `refusable` and `isInvalid` dropped → red.
    @Test func everyRefusedFieldIsRed() async throws {
        let screen = try open(WishlistItem(name: "", estimatedCostCents: -100, year: 12), height: 1_400)
        defer { screen.close() }
        _ = try await screen.texts(awaiting: ["-1", "12", "Save"])
        let save = try await element("Save changes", on: screen)
        #expect(save.accessibilityActivate())
        _ = try await screen.texts()
        let picture = try Drawing(screen.picture())
        var rules = 0, isRed = false
        for y in stride(from: 1.0 / 6, to: picture.size.height, by: 1.0 / 3) {
            let red = stride(from: 30.0, to: 220, by: 10).allSatisfy { Perceptual.distance(picture.pixel(atX: $0, y: y), ThemeColors.light.red) < 0.02 }
            if red, !isRed { rules += 1 }
            isRed = red
        }
        #expect(rules == WishlistFormViewModel.Field.allCases.count, "\(rules) red rules")
    }

    /// When the store refuses, the form says what it said, on a small phone's
    /// screen, and keeps what was typed.
    ///
    /// Its mutations: the form's own `saveContext` not handed on → red; the
    /// caption not the refusal's → red.
    @Test(arguments: [DynamicTypeSize.large, .accessibility5])
    func whatTheStoreSaidIsOnTheScreen(size: DynamicTypeSize) async throws {
        let screen = try open(wanted(), saveContext: { _ in throw Refused() })
        defer { screen.close() }
        screen.set(size)
        _ = try await screen.texts(awaiting: ["3,100", "Save"])
        let save = try await element("Save changes", on: screen)
        #expect(save.accessibilityActivate())
        let words = "Couldn't save. Nothing was changed. The phone is full"
        _ = try await screen.texts(awaiting: [words.uppercased()])
        // The scroll to it is animated.
        try await Task.sleep(for: .milliseconds(500))
        let sentence = try await element(words, on: screen).accessibilityFrame, button = save.accessibilityFrame
        if size == .large {
            #expect(sentence.minY >= button.maxY && sentence.maxY <= 667, "the sentence is at \(sentence), the button at \(button)")
        } else {
            #expect(sentence.minY >= 0 && sentence.maxY <= button.minY + 1, "the sentence is at \(sentence), the button at \(button)")
        }
    }

    /// At the largest size a refused cost and its sentence are both on a small
    /// phone's screen, above Save.
    ///
    /// Its mutations: the refusal not handed to the layout → red; the cost's
    /// sentence left out → red.
    @Test func aRefusedCostShowsWithItsSentenceAtTheLargestSize() async throws {
        let wanted = wanted()
        wanted.estimatedCostCents = -100
        let screen = try open(wanted)
        defer { screen.close() }
        screen.set(.accessibility5)
        _ = try await screen.texts(awaiting: ["-1", "Save"])
        let cost = try #require(screen.textFields.first { $0.text == "-1" })
        let save = try await element("Save changes", on: screen)
        #expect(save.accessibilityActivate())
        _ = try await screen.texts(awaiting: ["NEEDS A COST OF ZERO OR MORE"])
        try await Task.sleep(for: .milliseconds(500))
        let sentence = try await element("Needs a cost of zero or more", on: screen).accessibilityFrame
        let field = cost.convert(cost.bounds, to: nil)
        #expect(field.minY >= 0 && field.maxY <= sentence.minY && sentence.maxY <= save.accessibilityFrame.minY + 1,
                "the cost is at \(field), the sentence at \(sentence), Save at \(save.accessibilityFrame)")
    }
}
