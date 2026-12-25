import SwiftData
import SwiftUI
import Testing
import UIKit
@testable import Trove

/// The sale and the purchase sheet as the phone draws them, in the item form's
/// arrangement (`025` plan §14 D8 and D11), and what every one of the three
/// says when the store refuses. That nothing on them is cut off is
/// `ScreenFitTests`'.
@Suite("Sale and purchase screens", .serialized)
struct SaleAndPurchaseScreenTests {
    enum Sheet: CaseIterable {
        case sale, purchase

        var button: String { self == .sale ? "Mark as sold" : "Mark as bought" }
    }

    /// What the sheet handed its host, in cents, and what the host answers.
    private final class Host {
        var confirmed: [Int] = []
        var answer: String?
        var cancels = 0

        func confirm(_ cents: Int) -> String? {
            confirmed.append(cents)
            return answer
        }
    }

    private func open(_ sheet: Sheet, over host: Host, height: CGFloat = 844, cents: Int = 165_000) throws -> ScreenHost {
        try ScreenHost(over: makeInMemoryContainer(), inSheet: true, height: height) {
            switch sheet {
            case .sale:
                SaleFormView(
                    viewModel: SaleFormViewModel(mode: .mark, prefill: nil, currentValueCents: cents == 0 ? nil : cents),
                    confirm: { host.confirm($0.priceCents) }, cancel: { host.cancels += 1 }
                )
            case .purchase:
                PurchaseFormView(
                    viewModel: PurchaseFormViewModel(estimatedCostCents: cents, lookingFor: nil),
                    confirm: { host.confirm($0.priceCents) }, cancel: { host.cancels += 1 }
                )
            }
        }
    }

    /// The button when a title says the same.
    private func element(_ label: String, on screen: ScreenHost) async throws -> NSObject {
        let found = await screen.elements().filter { $0.accessibilityLabel?.lowercased() == label.lowercased() }
        return try #require(found.first { $0.accessibilityTraits.contains(.button) } ?? found.first, "no \(label)")
    }

    /// Another suite's window can have taken the focus meanwhile.
    private func type(_ text: String, replacing: Bool = true, in field: UITextField) {
        if !field.isFirstResponder { #expect(field.becomeFirstResponder()) }
        if replacing { field.selectAll(nil) }
        field.insertText(text)
    }

    private func hasRedRule(_ field: UITextField, on screen: ScreenHost) throws -> Bool {
        let foot = field.convert(field.bounds, to: nil).maxY
        let rule = try Drawing(screen.picture()).box(of: ThemeColors.light.red, in: CGRect(x: 45, y: foot, width: 60, height: 20))
        return rule?.width == 60
    }

    /// G57 through the field itself: another currency's price stops the Save, is
    /// marked and stays as typed; the item's own, pasted, is recorded.
    ///
    /// Its mutations: either field back on its `amount` → red, that one; either
    /// field's `refusable` dropped → red; the `isInvalid` of either dropped →
    /// red; the sentence not drawn → red.
    @Test(arguments: Sheet.allCases)
    func aPastedPriceIsReadOrStopsTheSave(sheet: Sheet) async throws {
        let host = Host()
        let screen = try open(sheet, over: host)
        defer { screen.close() }
        _ = try await screen.texts(awaiting: ["1,650", sheet.button])
        let price = try #require(screen.textField)
        price.typeWithoutTheSystemKeyboard()
        type("€1,200", in: price)
        _ = try await screen.texts()

        let confirm = try await element(sheet.button, on: screen)
        #expect(confirm.accessibilityActivate())
        let sentence = "NEEDS A PRICE IN NUMBERS ONLY"
        let refused = try await screen.texts(awaiting: [sentence]).map(\.string)
        #expect(refused.contains(sentence))
        #expect(host.confirmed.isEmpty && price.text == "€1,200")
        #expect(try hasRedRule(price, on: screen), "refused, and no red rule under it")

        // Changed, still wrong, and left.
        type(" ", replacing: false, in: price)
        price.resignFirstResponder()
        _ = try await screen.texts()
        #expect(try hasRedRule(price, on: screen), "left as wrong as it was, and no red rule under it")

        type("$1,200", in: price)
        _ = try await screen.texts()
        #expect(confirm.accessibilityActivate())
        let saved = try await screen.texts().map(\.string)
        #expect(host.confirmed == [120_000] && !saved.contains(sentence))

        let cancel = try await element("Cancel", on: screen)
        #expect(cancel.accessibilityActivate())
        #expect(host.cancels == 1)
    }

    /// D11 in these two: at the largest size the price that was refused and its
    /// sentence are both on a small phone's screen, above the button, from the
    /// form's end too.
    ///
    /// Its mutations: the sale at half height at every size → red; either sheet
    /// without its scroll → red.
    @Test(arguments: Sheet.allCases)
    func aRefusedPriceShowsWithItsSentenceAtTheLargestSize(sheet: Sheet) async throws {
        let screen = try open(sheet, over: Host(), height: 667, cents: 0)
        defer { screen.close() }
        screen.set(.accessibility5)
        _ = try await screen.texts(awaiting: ["0", sheet.button])
        try screen.scroll(to: screen.scrollRoom())
        _ = try await screen.texts()
        let price = try #require(screen.textField)
        #expect(price.convert(price.bounds, to: nil).maxY < 0, "the price can't leave the screen, so this says nothing")

        let confirm = try await element(sheet.button, on: screen)
        #expect(confirm.accessibilityActivate())
        try await expectSentence("Needs a price", by: sheet.button, on: screen, .accessibility5)
        let sentence = try await element("Needs a price", on: screen).accessibilityFrame
        let field = price.convert(price.bounds, to: nil)
        #expect(field.minY >= 0 && field.maxY <= sentence.minY, "the price is at \(field), the sentence at \(sentence)")
    }

    /// When the store refuses, the sheet says what it said, above or under the
    /// button and on the screen of a small phone, and keeps what was typed.
    ///
    /// Its mutations: the host's answer dropped → red; the sentence not drawn at
    /// the form's foot at the largest size → red; no scroll to it → red.
    @Test(arguments: Sheet.allCases, [DynamicTypeSize.large, .accessibility5])
    func whatTheStoreSaidIsOnTheScreen(sheet: Sheet, size: DynamicTypeSize) async throws {
        let host = Host()
        host.answer = "The phone is full"
        let screen = try open(sheet, over: host, height: 667)
        defer { screen.close() }
        screen.set(size)
        _ = try await screen.texts(awaiting: ["1,650", sheet.button])
        let confirm = try await element(sheet.button, on: screen)
        #expect(confirm.accessibilityActivate())
        try await expectSentence((sheet == .sale ? "Couldn't save. Nothing was changed. " : "") + "The phone is full", by: sheet.button, on: screen, size)
        #expect(host.confirmed == [165_000] && screen.textField?.text == "1,650")
    }

    /// The item form writes to its own store, which is made to refuse.
    ///
    /// Its mutations: the store's words not handed to the refusals → red; the
    /// form's foot without its id → red, at the largest size.
    @Test(arguments: [DynamicTypeSize.large, .accessibility5])
    func theItemFormSaysWhatTheStoreSaid(size: DynamicTypeSize) async throws {
        struct Refused: LocalizedError { var errorDescription: String? { "The phone is full" } }
        let container = try makeInMemoryContainer()
        let item = Item(name: "Leica M6", categoryPath: "Photography", purchasePriceCents: 290_000)
        container.mainContext.insert(item)
        try container.mainContext.save()
        let screen = try ScreenHost(over: container, inSheet: true, height: 667) {
            NavigationStack {
                ItemFormView(modelContext: container.mainContext, editing: item, saveContext: { _ in throw Refused() })
            }
        }
        defer { screen.close() }
        screen.set(size)
        _ = try await screen.texts(awaiting: ["2,900", "Save"])
        let save = try await element("Save changes", on: screen)
        #expect(save.accessibilityActivate())
        try await expectSentence("Couldn't save. Nothing was changed. The phone is full", by: "Save changes", on: screen, size)
    }

    private func expectSentence(_ words: String, by button: String, on screen: ScreenHost, _ size: DynamicTypeSize) async throws {
        _ = try await screen.texts(awaiting: [words.uppercased()])
        // The scroll to it is animated.
        try await Task.sleep(for: .milliseconds(500))
        let sentence = try await element(words, on: screen).accessibilityFrame, save = try await element(button, on: screen).accessibilityFrame
        if size == .large {
            #expect(sentence.minY >= save.maxY && sentence.maxY <= 667, "the sentence is at \(sentence), the button at \(save)")
        } else {
            #expect(sentence.minY >= 0 && sentence.maxY <= save.minY + 1, "the sentence is at \(sentence), the button at \(save)")
        }
    }

    /// The numerals show as Mark as bought opens, on the smallest phone too.
    ///
    /// Its mutation: the sheet at half height → red.
    @Test(arguments: [CGFloat(667), 844])
    func theConditionShowsAsThePurchaseOpens(height: CGFloat) async throws {
        let screen = try open(.purchase, over: Host(), height: height)
        defer { screen.close() }
        _ = try await screen.texts(awaiting: ["CONDITION", "6"])
        let numerals = try #require(await screen.elements().first { $0.accessibilityValue == "5 of 6, Excellent" }).accessibilityFrame
        let button = try await element("Mark as bought", on: screen).accessibilityFrame
        #expect(numerals.height >= 50 && numerals.maxY <= button.minY, "the numerals are at \(numerals), the button at \(button)")
    }

    /// "PURCHASE" broke inside the word when two labels shared a line. Its
    /// mutation: the label column kept at the largest size → red.
    @Test func noLabelBreaksInsideAWordAtTheLargestSize() async throws {
        let screen = try open(.purchase, over: Host(), height: 9_000)
        defer { screen.close() }
        screen.set(.accessibility5)
        let texts = try await screen.texts(awaiting: ["Purchase price", "Purchase date"])
        for label in ["Purchase price", "Purchase date"] {
            let drawn = try #require(texts.first { $0.string == label })
            #expect(drawn.lineCount <= 2, "\(label) takes \(drawn.lineCount) lines")
        }
    }
}
