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
        var priceHint = "0"
        var height: CGFloat = 0
    }

    private struct Fields: View {
        @Bindable var form: Form

        var body: some View {
            VStack {
                TextField("Name", text: $form.name, prompt: FieldStyle.prompt("Leica M6", .light))
                    .fieldStyle(form.name, hint: "Leica M6")
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { form.height = $0 }
                MoneyField(label: "Price paid", amount: $form.price, hint: form.priceHint)
            }
        }
    }

    private func open(_ form: Form) async throws -> (HostedWindow, name: UITextField, price: UITextField) {
        let window = try HostedWindow(CGRect(x: 0, y: 0, width: 375, height: 700)) { Fields(form: form) }
        try await window.prepareToType()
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
        #expect(try alpha(ink(of: prompt)) == 0, "the prompt is drawn as well as the hint")
    }

    /// In a money field the hint is ours at rest and the system's in focus.
    ///
    /// Its mutations: the prompt always clear → red; always `label` → red.
    @Test func aMoneyFieldsPromptIsDrawnOnlyWhileItIsFocused() async throws {
        let (window, name, price) = try await open(Form())
        defer { window.close() }

        for (field, isDrawn) in [(name, false), (price, true), (name, false)] {
            #expect(field.becomeFirstResponder())
            try await window.settle()
            let prompt = try #require(price.attributedPlaceholder)
            #expect(prompt.string == "0")
            #expect(try alpha(ink(of: prompt)) == (isDrawn ? 1 : 0), "price focused: \(price.isFirstResponder)")
            #expect(window.views(UITextField.self).last === price, "the focus swapped the field out")
        }
    }

    /// The hint was drawn over a paste the amount can't be read from. What is
    /// drawn where the text starts must be the same as with no hint at all.
    ///
    /// Its mutations: the drawn words hidden only once there is an amount →
    /// red, the two pastes; the hint drawn for as long as the field is focused →
    /// red, all three.
    @Test(arguments: [("$1,200", nil), ("abc", nil), ("1", 1)] as [(String, Decimal?)])
    func theHintIsNeverDrawnOverWhatIsInAMoneyField(typed: String, amount: Decimal?) async throws {
        func start(hint: String) async throws -> (atRest: [RGB8], inUse: [RGB8]) {
            let form = Form()
            form.priceHint = hint
            let (window, _, price) = try await open(form)
            defer { window.close() }
            let atRest = try self.start(of: price)
            #expect(price.becomeFirstResponder())
            try await window.settle()
            price.insertText(typed)
            try await window.settle()
            try #require(form.price == amount)
            try #require(price.text == typed)
            return (atRest, try self.start(of: price))
        }
        let (hinted, blank) = (try await start(hint: "0"), try await start(hint: ""))
        #expect(hinted.atRest != blank.atRest, "the hint isn't in what is compared")
        #expect(Set(blank.inUse.map(\.red)).count > 1, "the text isn't in what is compared")
        #expect(hinted.inUse == blank.inUse, "the hint is drawn over \(typed)")
    }

    private func ink(of text: NSAttributedString) throws -> UIColor? {
        try #require(text.length > 0, "a blank prompt")
        return text.attribute(.foregroundColor, at: 0, effectiveRange: nil) as? UIColor
    }

    /// The first 6 pt of a field: most of one figure, and short of the cursor
    /// behind it.
    private func start(of field: UITextField) throws -> [RGB8] {
        let window = try #require(field.window)
        let frame = field.convert(field.bounds, to: window).insetBy(dx: 0, dy: -4)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(bounds: window.bounds, format: format).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        let bitmap = try #require(image.cgImage.flatMap(Bitmap.init))
        return stride(from: frame.minY, to: frame.maxY, by: 1).flatMap { y in
            (0..<6).compactMap { bitmap.pixel(at: CGPoint(x: frame.minX + CGFloat($0), y: y)) }
        }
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

    /// G35, the item form's rows: the name at the left of its value on one line,
    /// 48 tall, and over it at the largest size. One rule runs under both, 62 %
    /// of the way, and turns with the field.
    ///
    /// Its mutations: stacked at every size → red; never stacked → red; the
    /// field's own rule left on → red; the row's rule at full width → red; the
    /// field's state not handed up → red; a last row's rule always drawn → red.
    @Test(arguments: [ContrastTests.Palette.light, .dark], [DynamicTypeSize.large, .accessibility5])
    func aRowHasItsNameBesideItsValueOverOneRule(palette: ContrastTests.Palette, size: DynamicTypeSize) throws {
        let theme: Theme = palette == .light ? .light : .dark
        let colors = theme.colors, width: CGFloat = 338

        func row(_ isFocused: Bool = false, _ isInvalid: Bool = false, isLast: Bool = false) throws -> Drawing {
            try Drawing(
                LabelledField("Name", isLast: isLast) {
                    Text("Leica").font(theme.typography.body).foregroundStyle(colors.ink)
                        .fieldLine(isFocused: isFocused, isInvalid: isInvalid)
                }
                .environment(\.fieldArrangement, .beside)
                .frame(width: width),
                theme, size
            )
        }
        let rest = try row()
        // The edges of the value's letters are `muted` too.
        let above = CGRect(x: 0, y: 0, width: size == .large ? 112 : width, height: size == .large ? 46 : 70)
        let name = try #require(rest.box(of: colors.muted, in: above)), value = try #require(rest.box(of: colors.ink))
        if size == .large {
            #expect(rest.size.height == 48)
            #expect(name.minX < 2 && abs(value.minX - 129) < 1.5, "\(name), \(value)")
            #expect(abs(name.maxY - value.maxY) < 0.7, "the name and the value stand on two lines: \(name), \(value)")
        } else {
            #expect(value.minY > name.maxY && value.minX < 6, "\(name), \(value)")
        }

        let foot = CGRect(x: 0, y: rest.size.height - 2, width: width, height: 2)
        for (isFocused, isInvalid, isLast, expected) in [
            (false, false, false, colors.rule), (true, false, false, colors.brass), (false, true, false, colors.red),
            (true, true, false, colors.brass), (false, true, true, colors.red),
        ] {
            let state = "focused \(isFocused), rejected \(isInvalid), last \(isLast)"
            let drawing = try row(isFocused, isInvalid, isLast: isLast)
            let rule = try #require(drawing.box(of: expected, in: foot), "no such rule: \(state)")
            #expect(rule.minX == 0 && abs(rule.maxX - 0.62 * width) < 0.7 && rule.height == 1, "\(state): \(rule)")
            #expect(drawing.ink(on: colors.page, from: 0.62 * width + 1, to: width) == nil, "\(state): a second rule")
        }
        let last = try row(isLast: true)
        #expect(last.box(of: colors.rule, in: foot) == nil, "a last row has a rule at rest")
    }

    /// A category reads back as a path, whose arrow is smaller than its words.
    /// Its mutation: `WrapLayout`'s `explicitAlignment` removed → red.
    @Test func aPathStandsOnItsNamesLine() throws {
        let colors = ThemeColors.light
        let drawing = try Drawing(
            LabelledField("Name") {
                CategoryPathLabel(path: "Music/Amps").font(Theme.light.typography.body).foregroundStyle(colors.ink).fieldLine()
            }
            .environment(\.fieldArrangement, .beside)
            .frame(width: 338),
            .light, .large
        )
        let name = try #require(drawing.box(of: colors.muted, in: CGRect(x: 0, y: 0, width: 112, height: 46)))
        let path = try #require(drawing.box(of: colors.ink, in: CGRect(x: 128, y: 0, width: 38, height: 46)))
        #expect(abs(name.maxY - path.maxY) < 0.7, "\(name), \(path)")
    }
}
