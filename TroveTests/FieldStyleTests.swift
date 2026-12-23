import SwiftUI
import Testing
import UIKit
@testable import Trove

/// `025` plan §4, Q12: a field at rest shows its words through a text of its
/// own, and is still the system's one-line field underneath.
///
/// The field is asked as UIKit has it, since nothing else shows its ink, its
/// kind, or whether it is still the same one. That the whole value is shown is
/// `ScreenFitTests`'; Return and the taps are the UI suite's.
@Suite("Field style", .serialized)
struct FieldStyleTests {
    @Observable final class Form {
        var name = UITestSeed.lookLongName
        var price: Decimal?
        var height: CGFloat = 0
    }

    private struct Fields: View {
        @Bindable var form: Form

        var body: some View {
            VStack {
                TextField("Name", text: $form.name, prompt: FieldStyle.prompt("Leica M6"))
                    .fieldStyle(form.name, hint: "Leica M6")
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { form.height = $0 }
                TextField("0", value: $form.price, format: .moneyInput, prompt: FieldStyle.prompt("0"))
                    .fieldStyle(form.price?.formatted(.moneyInput) ?? "", hint: "0", symbol: "$")
            }
        }
    }

    private func open(_ form: Form) async throws -> (HostedWindow, name: UITextField, price: UITextField) {
        let window = try HostedWindow(CGRect(x: 0, y: 0, width: 375, height: 700)) { Fields(form: form) }
        window.takeKeyboard()
        try await window.settle()
        let fields = window.views(UITextField.self)
        try #require(fields.count == 2, "\(fields.count) one-line fields, not 2")
        return (window, fields[0], fields[1])
    }

    private func alpha(_ color: UIColor?) -> CGFloat { color?.cgColor.alpha ?? 1 }

    /// Its mutations: `.foregroundStyle` always `ink` → red, at rest; always
    /// clear → red, in focus; the field given `.id(value)` → red, a
    /// key swaps it. Never try one that swaps it on the focus: the swap drops
    /// the focus, which swaps it back, and the layout never ends (`025` T008b).
    @Test func theFieldIsClearAtRestAndIsNeverSwapped() async throws {
        let form = Form()
        let (window, name, price) = try await open(form)
        defer { window.close() }
        #expect(alpha(name.textColor) == 0, "at rest the field draws its text under the resting one")

        #expect(name.becomeFirstResponder())
        try await window.settle()
        #expect(alpha(name.textColor) == 1, "a focused field must show what is typed")
        #expect(window.views(UITextField.self).first === name, "taking the focus swapped the field out")
        #expect(name.isFirstResponder)

        name.insertText(" II")
        try await window.settle()
        #expect(form.name == UITestSeed.lookLongName + " II")
        #expect(window.views(UITextField.self).first === name, "typing swapped the field out")

        #expect(price.becomeFirstResponder())
        try await window.settle()
        #expect(alpha(name.textColor) == 0, "leaving the field must clear it again")
    }

    /// An empty field reports its prompt as its value, so VoiceOver and the UI
    /// tests need it to be there, and clear. Its mutations: a blank prompt →
    /// red; the prompt in `label` → red.
    @Test func anEmptyFieldKeepsItsPromptInClearInk() async throws {
        let (window, _, price) = try await open(Form())
        defer { window.close() }

        let prompt = try #require(price.attributedPlaceholder)
        #expect(prompt.string == "0")
        let ink = prompt.length > 0 ? prompt.attribute(.foregroundColor, at: 0, effectiveRange: nil) as? UIColor : nil
        #expect(alpha(ink) == 0, "the prompt is drawn as well as the hint")
    }

    /// Its mutation: the resting text removed while the field is focused → red.
    @Test func theHeightIsTheSameAtRestAndInUse() async throws {
        let form = Form()
        let (window, name, _) = try await open(form)
        defer { window.close() }
        let atRest = form.height
        #expect(atRest > 44, "a 52-letter name takes more than one line, and \(atRest) pt is one")

        #expect(name.becomeFirstResponder())
        try await window.settle()
        #expect(form.height == atRest, "\(atRest) pt at rest and \(form.height) in use")
    }

    /// Under a pinned header at the largest size there isn't room for all of it,
    /// and the words went on over the chips below. Its mutation: `fixedSize`
    /// removed from `FieldLine` → red.
    @Test func aSearchFieldShortOfRoomKeepsItsHeight() async throws {
        func height(in room: CGFloat) async throws -> CGFloat {
            var height: CGFloat = 0
            let window = try HostedWindow(CGRect(x: 0, y: 0, width: 375, height: 900)) {
                SearchField(placeholder: "Search name or serial", text: .constant(""))
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
                    .frame(height: room)
                    .environment(\.dynamicTypeSize, .accessibility5)
            }
            defer { window.close() }
            try await window.settle()
            return height
        }
        let whole = try await height(in: 800)
        let pressed = try await height(in: 60)
        #expect(whole > 100, "the hint takes more than one line, and \(whole) pt is one")
        #expect(pressed == whole, "\(whole) pt with room, \(pressed) without")
    }

    /// A price at rest keeps its cents, and a whole one gets none. Read off the
    /// sale sheet itself. Its mutation: `moneyInput` with no fraction → red.
    @Test(arguments: [(145_075, "1,450.75"), (145_050, "1,450.5"), (145_000, "1,450")])
    func aRestingPriceKeepsItsCents(cents: Int, shown: String) async throws {
        let host = try ScreenHost(over: makeInMemoryContainer(), inSheet: true) {
            SaleFormView(
                viewModel: SaleFormViewModel(mode: .mark, prefill: nil, currentValueCents: cents),
                confirm: { _ in }, cancel: {}
            )
        }
        defer { host.close() }

        let texts = try await host.texts(awaiting: [shown]).map(\.string)
        #expect(texts.contains(shown), "\(cents) cents rests as something else: \(texts)")
    }

    /// Its mutations: focus not winning over a rejection → red; `red` drawn as
    /// `rule` → red.
    @Test(arguments: [ContrastTests.Palette.light, .dark])
    func theRuleSaysWhatStateTheFieldIsIn(palette: ContrastTests.Palette) throws {
        let theme: Theme = palette == .light ? .light : .dark
        let colors = theme.colors
        for (isFocused, isInvalid, expected) in [
            (false, false, colors.rule), (true, false, colors.brass), (false, true, colors.red), (true, true, colors.brass),
        ] {
            let line = Text("Leica M6").fieldLine(isFocused: isFocused, isInvalid: isInvalid)
                .frame(width: 200).background(colors.page)
            let image = try #require(renderBitmap(line, theme: theme), "ImageRenderer produced nothing to sample.")
            let bitmap = try #require(Bitmap(image))
            #expect(bitmap.height == 44)
            let rule = try #require(bitmap.pixel(at: CGPoint(x: 100, y: bitmap.height - 1)))
            #expect(Perceptual.distance(rule, expected) < 0.02, "focused \(isFocused), rejected \(isInvalid): \(rule)")
        }
    }
}
