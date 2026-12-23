import SwiftUI

/// One choice among a few: pale brass when chosen, a thin outline when not
/// (`design/tokens.md`, "Chips").
///
/// The selected trait is load-bearing twice over: it is how VoiceOver says
/// which chip is chosen, and how a UI test reads the selection.
struct ChoiceChip<Content: View>: View {
    let isSelected: Bool
    let action: () -> Void
    @ViewBuilder let content: Content

    var body: some View {
        Button(action: action) { content }
            .buttonStyle(ChipStyle(isSelected: isSelected))
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}

extension ChoiceChip where Content == Text {
    init(title: String, isSelected: Bool, action: @escaping () -> Void) {
        self.init(isSelected: isSelected, action: action) { Text(title) }
    }
}

private struct ChipStyle: ButtonStyle {
    let isSelected: Bool

    @Environment(\.theme) private var theme

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: theme.metrics.chipRadius)
        configuration.label
            .font(theme.typography.chip)
            .multilineTextAlignment(.center)
            .foregroundStyle(isSelected ? theme.colors.onTint : theme.colors.ink)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .frame(minHeight: theme.metrics.chipHeight)
            .background {
                if isSelected {
                    shape.fill(theme.colors.tint)
                } else {
                    shape.strokeBorder(theme.colors.rule, lineWidth: theme.metrics.hairline)
                }
            }
            .tapReach(pastHeight: theme.metrics.chipHeight)
            .pressFeedback(configuration.isPressed)
    }
}

/// A category as a chip, for the two lists' filters and the forms' suggestions.
struct CategoryChip: View {
    let path: String
    let isSelected: Bool
    let action: () -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        ChoiceChip(isSelected: isSelected, action: action) {
            // The arrow's own quiet color falls below 4.5 to 1 on the tint.
            CategoryPathLabel(path: path, separatorColor: isSelected ? theme.colors.onTint : nil)
        }
    }
}

/// One sideways-scrolling row of chips, drawn past its own edges.
///
/// A scroll view catches no tap outside its frame, so the frame holds the reach
/// above and below the chips, and the row still takes only their height.
struct ChipScroll<Content: View>: View {
    /// Inside the scroll, before the first chip and after the last.
    var inset: CGFloat = 0
    @ViewBuilder let content: Content

    @Environment(\.theme) private var theme

    var body: some View {
        let reach = TroveButtonStyle.tapReach(pastHeight: theme.metrics.chipHeight)
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) { content }
                .padding(.horizontal, inset)
                .padding(.vertical, reach)
        }
        .scrollClipDisabled()
        .padding(.vertical, -reach)
    }
}

/// The condition row: a mono label over ONE sideways-scrolling row of one
/// chip per case (020 spec Decision 11, plan Amendment A) —
/// `CategoryPickerField`'s row, copied. Not a picker: the capsules are the
/// form's design.
///
/// The row's frame stays inside the gutter, so at offset 0 the first chip
/// lines up with the label. `.scrollClipDisabled()` lets chips draw through
/// the gutter to the screen edge, and because `chipSpacing` is less than the
/// gutter a chip is always visible there on any side that has more to scroll
/// to — the cut-off chip that says the row scrolls — with the field knowing
/// nothing of the gutter.
struct ConditionField: View {
    static let chipSpacing: CGFloat = 8

    let label: String
    @Binding var selection: Condition

    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: theme.metrics.fieldGap) {
            Text(label).monoLabel()

            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: Self.chipSpacing) {
                        ForEach(Condition.allCases, id: \.self) { condition in
                            ChoiceChip(
                                title: condition.rawValue.capitalized,
                                isSelected: selection == condition
                            ) {
                                selection = condition
                            }
                            .id(condition)
                        }
                    }
                }
                .scrollClipDisabled()
                // An item saved as Fair or Broken opens with its grade off to
                // the right, where a single row hides it. On appear only,
                // never on a selection change, and without an animation.
                .onAppear {
                    proxy.scrollTo(selection, anchor: .center)
                }
            }
        }
    }
}

/// Bought / Looking for: a mono label over two chips (two need no wrapping,
/// and the row does not scroll). Tapping goes through
/// `NewOrUsed.selection(afterTapping:current:)`, so tapping the selected chip
/// clears the field.
///
/// Each chip is identified "<identifier>.new" / "<identifier>.used" — the
/// condition row has a "New" chip too, so a label cannot address it. The
/// field is an accessibility container labelled with its field label, so
/// VoiceOver announces "Bought" before the two words it shares with the
/// condition row.
struct NewOrUsedField: View {
    let label: String
    let identifier: String
    @Binding var selection: NewOrUsed?

    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: theme.metrics.fieldGap) {
            Text(label).monoLabel()

            HStack(spacing: 8) {
                ForEach(NewOrUsed.allCases, id: \.self) { value in
                    ChoiceChip(
                        title: NewOrUsedCopy.chip(value),
                        isSelected: selection == value
                    ) {
                        selection = NewOrUsed.selection(afterTapping: value, current: selection)
                    }
                    .accessibilityIdentifier("\(identifier).\(value.rawValue)")
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(label)
    }
}
