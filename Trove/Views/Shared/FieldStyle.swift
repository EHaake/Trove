import SwiftUI

/// Draws a `TextField` as one of Trove's (`design/tokens.md`, "Fields"): its
/// words over a rule, with the whole of them shown while nobody is typing.
///
/// The field itself stays the system's, so typing, Return, focus, the keyboard
/// and what VoiceOver says are too. It has one line, but for the notes. A
/// one-line field cuts a long value or hint off, so at rest its own text is
/// clear and the same words are drawn as wrapping `Text` in the same place.
///
/// Clear ink, not zero opacity: a view at zero opacity is gone for VoiceOver
/// and the UI tests. The caller's `prompt:` is `FieldStyle.prompt(hint, theme)`, never
/// blank, because an empty field reports its prompt as its value.
struct FieldStyle: ViewModifier {
    let value: String
    let hint: String
    /// Before the figure. Only `MoneyField` has one.
    fileprivate var symbol: String?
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
        isInvalid: Bool = false,
        focus: FocusState<Bool>.Binding? = nil
    ) -> some View {
        modifier(FieldStyle(value: value, hint: hint, isInvalid: isInvalid, focus: focus))
    }
}

/// An amount to type in, after its currency sign. Every amount is in dollars
/// until there is a currency to choose.
///
/// Text that isn't an amount, a pasted "$1,200" say, is kept by an `entry` and
/// leaves an `amount` nil, so while the field is focused only the system knows
/// whether it is empty. Then the hint is the system's to draw, and our words are
/// hidden.
struct MoneyField: View {
    /// `amount` loses what it can't read. `025` T014 and T016 move the forms
    /// that still have one to `entry`.
    private enum Value {
        case amount(Binding<Decimal?>)
        case entry(Binding<MoneyEntry?>)
    }

    /// What VoiceOver calls it: a name printed above the field isn't joined to
    /// it, and without this it is called by its hint.
    private let label: String
    private let value: Value
    private let hint: String
    private let identifier: String?
    private let isInvalid: Bool

    @FocusState private var isFocused: Bool
    @Environment(\.theme) private var theme

    init(label: String, amount: Binding<Decimal?>, hint: String = "0", identifier: String? = nil, isInvalid: Bool = false) {
        self.init(label: label, value: .amount(amount), hint: hint, identifier: identifier, isInvalid: isInvalid)
    }

    init(label: String, entry: Binding<MoneyEntry?>, hint: String = "0", identifier: String? = nil, isInvalid: Bool = false) {
        self.init(label: label, value: .entry(entry), hint: hint, identifier: identifier, isInvalid: isInvalid)
    }

    private init(label: String, value: Value, hint: String, identifier: String?, isInvalid: Bool) {
        self.label = label
        self.value = value
        self.hint = hint
        self.identifier = identifier
        self.isInvalid = isInvalid
    }

    var body: some View {
        // Only the prompt's color follows the focus. The field is never
        // swapped (`RestingText`): which kind it is doesn't change.
        let prompt = Text(verbatim: hint).foregroundStyle(isFocused ? theme.colors.label : theme.colors.clearInk)
        Group {
            switch value {
            case .amount(let amount): TextField(hint, value: amount, format: .moneyInput, prompt: prompt)
            case .entry(let entry): TextField(hint, value: entry, format: MoneyEntryFormat(), prompt: prompt)
            }
        }
        .keyboardType(.decimalPad)
        .accessibilityLabel(label)
        .accessibilityIdentifier(identifier ?? "", isEnabled: identifier != nil)
        .modifier(FieldStyle(
            value: restingWords, hint: hint, symbol: Currency.symbol(for: "USD"),
            isInvalid: isInvalid, focus: $isFocused
        ))
    }

    private var restingWords: String {
        switch value {
        case .amount(let amount): amount.wrappedValue?.formatted(.moneyInput) ?? ""
        case .entry(let entry): entry.wrappedValue.map(MoneyEntryFormat().format) ?? ""
        }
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
    @Environment(\.fieldArrangement) private var arrangement

    func body(content: Content) -> some View {
        let isFocused = focus.wrappedValue
        let font = isMoney ? theme.typography.moneyInput : arrangement.font(in: theme)
        // Year has no hint, and a space still holds its line.
        let words = value.isEmpty ? (hint.isEmpty ? " " : hint) : value

        ZStack(alignment: isMoney ? .leadingFirstTextBaseline : .topLeading) {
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
            FieldPlace(keepsBaseline: isMoney) {
                content
                    .focused(focus)
                    .foregroundStyle(isFocused ? theme.colors.ink : theme.colors.clearInk)
                    .tint(theme.colors.brass)
            }
        }
        .font(font)
        .lineHeight(arrangement == .prose ? .multiple(factor: 1.45) : nil)
    }
}

/// A field where its resting words are. A growing field that is empty gives its
/// top as its baseline, which would draw its cursor under the hint and its name
/// over it. Only an amount needs the field's own, to stand beside its sign.
private struct FieldPlace: Layout {
    let keepsBaseline: Bool

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        subviews[0].sizeThatFits(proposal)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews[0].place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
    }

    func explicitAlignment(
        of guide: VerticalAlignment, in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()
    ) -> CGFloat? {
        guard keepsBaseline else { return nil }
        return subviews[0].dimensions(in: ProposedViewSize(bounds.size))[explicit: guide].map { bounds.minY + $0 }
    }
}

struct FieldLine: ViewModifier {
    static let minHeight: CGFloat = 44

    let isFocused: Bool
    let isInvalid: Bool
    let minHeight: CGFloat
    let fillsHeight: Bool

    @Environment(\.theme) private var theme
    @Environment(\.fieldArrangement) private var arrangement
    @Environment(\.fieldRefusal) private var refusal

    func body(content: Content) -> some View {
        let fillsHeight = fillsHeight && arrangement == .stacked
        let state = FieldState(isFocused: isFocused, isInvalid: isInvalid, isMarked: refusal.isMarked)

        content
            .padding(padding)
            .frame(
                maxWidth: .infinity, minHeight: leastHeight, maxHeight: fillsHeight ? .infinity : nil,
                alignment: arrangement == .prose ? .topLeading : .leading
            )
            // A pinned header short of room would press its words out of it.
            .fixedSize(horizontal: false, vertical: !fillsHeight)
            .overlay(alignment: .bottom) {
                // Beside its name the rule starts under the name, so the row
                // draws it.
                if arrangement != .beside {
                    state.rule(in: theme.colors).frame(height: theme.metrics.hairline)
                }
            }
            .preference(key: FieldState.self, value: state)
    }

    /// One line of text and what is above and below it come to the least
    /// height, so a second line adds its own and leaves the first where it was.
    private var padding: EdgeInsets {
        switch arrangement {
        case .stacked: EdgeInsets(top: (minHeight - 22) / 2, leading: 0, bottom: (minHeight - 22) / 2, trailing: 0)
        // Money is the taller of the two kinds, at 26.
        case .beside: EdgeInsets(top: 11, leading: 0, bottom: 11, trailing: 0)
        case .prose: EdgeInsets(top: 1, leading: 0, bottom: 9, trailing: 0)
        }
    }

    private var leastHeight: CGFloat {
        switch arrangement {
        case .stacked: minHeight
        case .beside: 48
        // Three lines, and the rule 8 under them.
        case .prose: 75
        }
    }
}

/// What a field's rule says, handed up to whatever draws it.
private struct FieldState: PreferenceKey, Equatable {
    static let defaultValue = FieldState()

    var isFocused = false
    var isInvalid = false
    /// Refused, and not changed since.
    var isMarked = false

    static func reduce(value: inout FieldState, nextValue: () -> FieldState) {
        let next = nextValue()
        value = FieldState(
            isFocused: value.isFocused || next.isFocused, isInvalid: value.isInvalid || next.isInvalid,
            isMarked: value.isMarked || next.isMarked
        )
    }

    /// Focus wins over a rejection once the person has begun to fix the field:
    /// telling them it is still wrong is noise. Until then the refusal wins,
    /// or a Save tapped from the very field it refuses would show nothing.
    func rule(in colors: ThemeColors) -> Color {
        if isMarked { return colors.red }
        if isFocused { return colors.brass }
        return isInvalid ? colors.red : colors.rule
    }
}

/// What a refused Save puts on a field (`025` plan §14 D11).
struct FieldRefusal {
    /// What a form scrolls to, to show the sentence and the field above it.
    static let sentenceID = "refusal.sentence"

    /// Until the field's text changes.
    var isMarked = false
    /// Right under the field, when it stands there and not under Save.
    var sentence: String?
}

extension EnvironmentValues {
    @Entry var fieldRefusal = FieldRefusal()
}

extension View {
    /// Around a field and its name, whatever kind of field it is.
    ///
    /// - Parameter id: what the form scrolls to, to show the field.
    func refusable(_ refusal: FieldRefusal, id: some Hashable) -> some View {
        environment(\.fieldRefusal, refusal).id(id)
    }
}

// MARK: - A note that grows

extension View {
    /// On the scroll view of a form with growing notes: the one that is typed in
    /// stays clear of what stands at the form's foot. The system doesn't see to
    /// it as a note grows.
    func keepsNotesInView() -> some View {
        modifier(NotesInView())
    }

    /// On a growing note and its name, inside `keepsNotesInView`.
    func staysInView(whileFocused isFocused: Bool, id: String) -> some View {
        modifier(NoteInView(isFocused: isFocused, id: id))
    }
}

private struct NoteScroll {
    var show: (String) -> Void = { _ in }
    var move: (CGFloat) -> Void = { _ in }
}

private extension EnvironmentValues {
    @Entry var noteScroll = NoteScroll()
}

private struct NotesInView: ViewModifier {
    @State private var position = ScrollPosition()
    @State private var offset = Offset()

    /// Not observed: it changes with every frame of a scroll.
    private final class Offset { var y: CGFloat = 0 }

    func body(content: Content) -> some View {
        ScrollViewReader { proxy in
            content
                .scrollPosition($position)
                .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y + $0.contentInsets.top } action: { offset.y = $1 }
                .environment(\.noteScroll, NoteScroll(
                    show: { proxy.scrollTo($0) }, move: { position.scrollTo(y: offset.y + $0) }
                ))
        }
    }
}

private struct NoteInView: ViewModifier {
    let isFocused: Bool
    let id: String

    /// The note, and what is on the screen in the note's own measure.
    private nonisolated struct Room: Equatable {
        var height: CGFloat = 0
        var form: CGFloat = 0
        var foot: CGFloat = 0
    }

    /// Less than any keyboard, and more than the longest sentence adds under
    /// Save. That one shortens the form too, on a refused Save, which has just
    /// scrolled it to another field.
    private static let leastKeyboard: CGFloat = 150

    @State private var room = Room()
    /// How tall the form was when it last showed this note, since the focus.
    @State private var formWhenShown: CGFloat?
    @Environment(\.noteScroll) private var scroll

    func body(content: Content) -> some View {
        content
            .id(id)
            .onGeometryChange(for: Room.self) {
                let shown = $0.bounds(of: .scrollView) ?? .zero
                return Room(height: $0.size.height, form: shown.height, foot: shown.maxY)
            } action: { old, new in
                room = new
                // One line more: what is above the cursor moves, wherever in the
                // note it stands.
                if isFocused, new.form == old.form, new.height != old.height, new.height > new.foot {
                    scroll.move(new.height - old.height)
                }
            }
            .task(id: Occasion(isFocused: isFocused, form: room.form)) {
                guard isFocused else {
                    formWhenShown = nil
                    return
                }
                if let form = formWhenShown, form - room.form < Self.leastKeyboard {
                    // The keyboard has gone, and its return is news again.
                    formWhenShown = max(form, room.form)
                    return
                }
                // Until the keyboard has stopped: a long note fits the form as
                // it was, and showing all of it there would leave the cursor.
                try? await Task.sleep(for: .milliseconds(300))
                guard !Task.isCancelled else { return }
                formWhenShown = room.form
                if room.height <= room.form { scroll.show(id) }
            }
    }

    private struct Occasion: Equatable {
        let isFocused: Bool
        let form: CGFloat
    }
}

// MARK: - Around the fields

/// Where a form puts a field's name (`025` plan §14 D8).
enum FieldArrangement {
    /// Small caps over the field: the forms not converted yet. `025` T016
    /// deletes it.
    case stacked
    /// At the left of the field, over a rule that stops short of the end.
    case beside
    /// Small caps over a few lines of prose.
    case prose

    /// What is typed, and what stands for it at rest.
    func font(in theme: Theme) -> Font {
        self == .stacked ? theme.typography.input : theme.typography.body
    }
}

extension EnvironmentValues {
    @Entry var fieldArrangement = FieldArrangement.stacked
}

/// A field with its name, over it or beside it as the form asks.
struct LabelledField<Content: View>: View {
    let label: String
    let isLast: Bool
    let content: Content

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.fieldArrangement) private var arrangement
    @Environment(\.fieldRefusal) private var refusal

    /// - Parameter isLast: a group's last row has no rule at rest.
    init(_ label: String, isLast: Bool = false, @ViewBuilder content: () -> Content) {
        self.label = label
        self.isLast = isLast
        self.content = content()
    }

    var body: some View {
        if arrangement == .beside {
            VStack(alignment: .leading, spacing: 0) {
                row
                if let sentence = refusal.sentence {
                    SaveCaption(text: sentence, isRejected: true, isUnderField: true).id(FieldRefusal.sentenceID)
                }
            }
        } else {
            VStack(alignment: .leading, spacing: 10) {
                Text(label).eyebrow()
                content
            }
        }
    }

    /// The name goes over the field at the accessibility sizes. The rule runs
    /// under both, and turns with the field's state.
    private var row: some View {
        let isStacked = typeSize.isAccessibilitySize

        return StackingRow(alignment: .firstTextBaseline, spacing: 16) {
            Text(label)
                .font(theme.typography.body)
                .foregroundStyle(theme.colors.muted)
                .fixedSize(horizontal: false, vertical: true)
                .padding(EdgeInsets(top: 11, leading: 0, bottom: isStacked ? 0 : 11, trailing: 0))
                .frame(width: isStacked ? nil : 112, alignment: .leading)
            content
        }
        .backgroundPreferenceValue(FieldState.self, alignment: .bottom) { state in
            state.rule(in: theme.colors)
                .frame(height: theme.metrics.hairline)
                .scaleEffect(x: theme.metrics.detailRuleShare, anchor: .leading)
                .opacity(isLast && state == FieldState() ? 0 : 1)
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
    @Environment(\.fieldArrangement) private var arrangement
    @ScaledMetric(relativeTo: .body) private var iconSize: CGFloat = 15

    var body: some View {
        HStack(spacing: 8) {
            Text(date, format: .dateTime.day(.twoDigits).month(.twoDigits).year(.twoDigits))
                .font(arrangement.font(in: theme))
                .foregroundStyle(theme.colors.ink)
                .frame(maxWidth: arrangement == .stacked ? .infinity : nil, alignment: .leading)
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
