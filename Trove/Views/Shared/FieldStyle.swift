import SwiftUI

/// Draws a `TextField` as one of Trove's (`design/tokens.md`, "Fields"): its
/// words over a rule, with the whole of them shown while nobody is typing.
///
/// The field itself stays the system's one-line field, so typing, Return,
/// focus, the keyboard and what VoiceOver says are the system's. A one-line
/// field cuts a long value or hint off, so at rest its own text is clear and
/// the same words are drawn as wrapping `Text` in the same place.
///
/// Clear ink, not zero opacity: a view at zero opacity is gone for VoiceOver
/// and the UI tests. The caller's `prompt:` is `FieldStyle.prompt(hint, theme)`, never
/// blank, because an empty field reports its prompt as its value.
struct FieldStyle: ViewModifier {
    let value: String
    let hint: String
    /// `MoneyField`'s, before the figure.
    var symbol: String?
    var isInvalid = false
    /// The caller's own, when it has to move the focus or know about it.
    var focus: FocusState<Bool>.Binding?

    @FocusState private var ownFocus: Bool
    @Environment(\.theme) private var theme

    static func prompt(_ hint: String, _ theme: Theme) -> Text {
        Text(verbatim: hint).foregroundStyle(theme.colors.clearInk)
    }

    func body(content: Content) -> some View {
        let focus = focus ?? $ownFocus

        HStack(alignment: .firstTextBaseline, spacing: 6) {
            if let symbol {
                Text(verbatim: symbol)
                    .font(theme.typography.moneyInput)
                    .foregroundStyle(theme.colors.label)
                    .allowsHitTesting(false)
            }
            content.restingText(value, hint: hint, isMoney: symbol != nil, focus: focus)
        }
        .fieldLine(isFocused: focus.wrappedValue, isInvalid: isInvalid, fillsHeight: symbol != nil)
        .focusOnTap(focus)
    }
}

private extension ThemeColors {
    /// Not `.clear`: Xcode's contrast audit reads that as black, on a dark page.
    var clearInk: Color { ink.opacity(0) }
}

extension View {
    /// - Parameters:
    ///   - value: what the field holds, as the field writes it.
    ///   - hint: what an empty field says, the same words as its `prompt:`.
    ///     It leaves with the first key. An amount goes in a `MoneyField`: what
    ///     it can't read never reaches `value`, so this can't tell it from empty.
    func fieldStyle(
        _ value: String,
        hint: String,
        symbol: String? = nil,
        isInvalid: Bool = false,
        focus: FocusState<Bool>.Binding? = nil
    ) -> some View {
        modifier(FieldStyle(value: value, hint: hint, symbol: symbol, isInvalid: isInvalid, focus: focus))
    }
}

/// A money field's format, and the same figure for its resting text.
extension FormatStyle where Self == Decimal.FormatStyle {
    static var moneyInput: Decimal.FormatStyle { .number.precision(.fractionLength(0...2)) }
}

/// An amount to type in, after its currency sign.
///
/// Text that isn't an amount, a pasted "$1,200" say, leaves `amount` nil, so
/// while the field is focused only the system knows whether it is empty. Then
/// the hint is the system's to draw, and our words are hidden.
struct MoneyField: View {
    /// What VoiceOver calls it: a name printed above the field isn't joined to
    /// it, and without this it is called by its hint.
    let label: String
    @Binding var amount: Decimal?
    var hint = "0"
    var symbol = "$"
    var identifier: String?
    var isInvalid = false

    @FocusState private var isFocused: Bool
    @Environment(\.theme) private var theme

    var body: some View {
        // Only the prompt's color follows the focus. The field is never
        // swapped (`RestingText`).
        TextField(
            hint, value: $amount, format: .moneyInput,
            prompt: Text(verbatim: hint).foregroundStyle(isFocused ? theme.colors.label : theme.colors.clearInk)
        )
        .keyboardType(.decimalPad)
        .accessibilityLabel(label)
        .accessibilityIdentifier(identifier ?? "", isEnabled: identifier != nil)
        .fieldStyle(
            amount?.formatted(.moneyInput) ?? "", hint: hint, symbol: symbol, isInvalid: isInvalid, focus: $isFocused
        )
    }
}

// MARK: - The pieces search shares

extension View {
    /// The words of a field at rest, over the field, and its colors.
    func restingText(
        _ value: String,
        hint: String,
        isMoney: Bool = false,
        focus: FocusState<Bool>.Binding
    ) -> some View {
        modifier(RestingText(value: value, hint: hint, isMoney: isMoney, focus: focus))
    }

    /// The rule under a field, and the room around its words.
    ///
    /// - Parameter fillsHeight: for two fields side by side, whose rules have
    ///   to be level when one is taller.
    func fieldLine(
        isFocused: Bool = false,
        isInvalid: Bool = false,
        minHeight: CGFloat = FieldLine.minHeight,
        fillsHeight: Bool = false
    ) -> some View {
        modifier(FieldLine(isFocused: isFocused, isInvalid: isInvalid, minHeight: minHeight, fillsHeight: fillsHeight))
    }

    /// Focuses the field from a tap beside it: on its other lines, or on the
    /// room around them. Behind the field, so a tap on the field stays its own.
    func focusOnTap(_ focus: FocusState<Bool>.Binding) -> some View {
        background {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture { focus.wrappedValue = true }
                .accessibilityHidden(true)
        }
    }
}

private struct RestingText: ViewModifier {
    let value: String
    let hint: String
    let isMoney: Bool
    let focus: FocusState<Bool>.Binding

    @Environment(\.theme) private var theme

    func body(content: Content) -> some View {
        let isFocused = focus.wrappedValue
        let font = isMoney ? theme.typography.moneyInput : theme.typography.input
        // Year has no hint, and a space still holds its line.
        let words = value.isEmpty ? (hint.isEmpty ? " " : hint) : value

        ZStack(alignment: .leadingFirstTextBaseline) {
            // Always laid out, so the height is the same at rest and in use.
            Text(verbatim: words)
                .foregroundStyle(value.isEmpty ? theme.colors.label : theme.colors.ink)
                .lineLimit(isMoney ? 1 : nil)
                .minimumScaleFactor(isMoney ? 0.5 : 1)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .opacity(isFocused && (isMoney || !value.isEmpty) ? 0 : 1)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            // One view whether it has the focus or not: a focused field that is
            // swapped out loses what is being typed (`001` T044).
            content
                .focused(focus)
                .foregroundStyle(isFocused ? theme.colors.ink : theme.colors.clearInk)
                .tint(theme.colors.brass)
        }
        .font(font)
    }
}

struct FieldLine: ViewModifier {
    static let minHeight: CGFloat = 44

    let isFocused: Bool
    let isInvalid: Bool
    let minHeight: CGFloat
    let fillsHeight: Bool

    @Environment(\.theme) private var theme

    func body(content: Content) -> some View {
        content
            // One line of `input` is 22 pt, so a second one adds its own height
            // and leaves the first where it was.
            .padding(.vertical, (minHeight - 22) / 2)
            .frame(
                maxWidth: .infinity, minHeight: minHeight,
                maxHeight: fillsHeight ? .infinity : nil, alignment: .leading
            )
            // A pinned header short of room would press its words out of it.
            .fixedSize(horizontal: false, vertical: !fillsHeight)
            .overlay(alignment: .bottom) {
                color.frame(height: theme.metrics.hairline)
            }
    }

    /// Focus wins over a rejection: once the person is fixing the field,
    /// telling them it is still wrong is noise.
    private var color: Color {
        if isFocused { return theme.colors.brass }
        return isInvalid ? theme.colors.red : theme.colors.rule
    }
}

// MARK: - Around the fields

/// A field's small-caps name over the field.
struct LabelledField<Content: View>: View {
    let label: String
    @ViewBuilder let content: Content

    init(_ label: String, @ViewBuilder content: () -> Content) {
        self.label = label
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(label).eyebrow()
            content
        }
    }
}

/// What a form's date button shows: the date on a field's line, with a calendar.
///
/// Two digits each, in the reader's own order: "14/03/19" where the day comes
/// first, "03/14/19" where the month does.
struct FieldDate: View {
    let date: Date

    @Environment(\.theme) private var theme
    @ScaledMetric(relativeTo: .body) private var iconSize: CGFloat = 15

    var body: some View {
        HStack(spacing: 8) {
            Text(date, format: .dateTime.day(.twoDigits).month(.twoDigits).year(.twoDigits))
                .font(theme.typography.input)
                .foregroundStyle(theme.colors.ink)
                .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "calendar")
                .font(.system(size: iconSize))
                .foregroundStyle(theme.colors.label)
        }
        .fieldLine(fillsHeight: true)
        .contentShape(Rectangle())
    }
}

#Preview {
    @Previewable @State var name = "Fender American Vintage II 1975 Telecaster Deluxe HH"
    @Previewable @State var note = ""
    @Previewable @State var price: Decimal? = 1450

    ZStack {
        Theme.dark.colors.page.ignoresSafeArea()
        VStack(alignment: .leading, spacing: 38) {
            LabelledField("Name") {
                TextField("Name", text: $name, prompt: FieldStyle.prompt("Leica M6", .dark))
                    .fieldStyle(name, hint: "Leica M6")
            }
            LabelledField("Price paid") {
                MoneyField(label: "Price paid", amount: $price)
            }
            LabelledField("Note") {
                TextField("Note", text: $note, prompt: FieldStyle.prompt("Anything worth remembering", .dark))
                    .fieldStyle(note, hint: "Anything worth remembering", isInvalid: true)
            }
        }
        .padding(Theme.dark.metrics.gutter)
    }
    .environment(\.theme, .dark)
}
