import SwiftUI

/// A rating as a row of numerals, the chosen one underlined, with what it means
/// in words at the right of the heading (`025` plan §5 and §14 D6).
///
/// VoiceOver gets the numerals as one adjustable element, so a UI test finds
/// them by `rating.<title>` and taps a numeral by its position.
struct RatingField: View {
    let title: String
    let count: Int
    @Binding var value: Int
    let word: (Int) -> String
    /// False on a sold item's page: the same numerals, not tappable or
    /// adjustable.
    var isInteractive = true

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Stops at both ends of the scale.
    static func stepped(_ value: Int, by change: Int, count: Int) -> Int {
        min(max(value + change, 1), count)
    }

    /// A stored value can predate the rule that keeps it on the scale.
    private var chosen: Int { Self.stepped(value, by: 0, count: count) }

    var body: some View {
        DetailSection(title: title, aside: word(chosen)) {
            let rating = numerals
                // The same width for five grades and six. A tap is found by its
                // share of this frame.
                .frame(width: 306)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(title)
                .accessibilityValue("\(chosen) of \(count), \(word(chosen))")
                .accessibilityIdentifier("rating.\(title.lowercased())")

            Group {
                if isInteractive {
                    rating
                        .accessibilityAdjustableAction { direction in
                            switch direction {
                            case .increment: value = Self.stepped(chosen, by: 1, count: count)
                            case .decrement: value = Self.stepped(chosen, by: -1, count: count)
                            @unknown default: break
                            }
                        }
                        // Without one, VoiceOver answers a double tap by touching
                        // the middle numeral, which sets it.
                        .accessibilityAction {}
                        // Which makes it a button, and there is nothing to press.
                        .accessibilityRemoveTraits(.isButton)
                } else {
                    rating
                }
            }
            // The first numeral stands in the middle of its share, so the
            // grid starts in the gutter for it to line up with the label.
            .padding(EdgeInsets(top: -6, leading: -14, bottom: 0, trailing: 0))
        }
    }

    private var numerals: some View {
        let perLine = typeSize.isAccessibilitySize ? 3 : count
        let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: perLine)
        return LazyVGrid(columns: columns, spacing: 0) {
            ForEach(1...count, id: \.self) { number in
                Button { value = number } label: { numeral(number) }
                    .buttonStyle(.plain)
            }
        }
        .allowsHitTesting(isInteractive)
        .animation(theme.metrics.motion(reduceMotion: reduceMotion), value: chosen)
    }

    private func numeral(_ number: Int) -> some View {
        let isChosen = number == chosen
        return Text(verbatim: "\(number)")
            .font(theme.typography.numeral)
            .foregroundStyle(isChosen ? theme.colors.ink : theme.colors.label)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: 50)
            .overlay(alignment: .bottom) {
                theme.colors.brass
                    .frame(width: 22, height: 2)
                    .scaleEffect(x: isChosen ? 1 : 0)
                    .padding(.bottom, 4)
            }
            .contentShape(Rectangle())
    }
}

/// An owned item's supporting line in a row: its category, then its keep
/// rating.
///
/// The path is cut to its last part, which says the most. The item's own page
/// shows all of it.
struct KeepLine: View {
    let item: Item

    @Environment(\.theme) private var theme

    var body: some View {
        let level = DesireLevel(clamping: item.desireToKeep)
        let category = CategoryPathHelper.trailingSegments(of: item.categoryPath, limit: 1)

        // The number never starts a line without its word.
        Text((category + ["Keep\u{00A0}\(level.rawValue)"]).joined(separator: ", "))
            .font(theme.typography.italic)
            .foregroundStyle(theme.colors.muted)
            .accessibilityLabel(
                (category + ["Keep \(level.rawValue) of \(DesireLevel.allCases.count)", level.summary])
                    .joined(separator: ", ")
            )
    }
}

#Preview {
    @Previewable @State var keep = 4
    @Previewable @State var condition = Condition.excellent

    ZStack {
        Theme.dark.colors.page.ignoresSafeArea()
        VStack(spacing: Theme.dark.metrics.sectionGap) {
            RatingField(title: "Keep", count: 5, value: $keep) { DesireLevel(clamping: $0).summary }
            RatingField(
                title: "Keep", count: 5, value: $keep, word: { DesireLevel(clamping: $0).summary }, isInteractive: false
            )
            RatingField(title: "Condition", count: 6, value: $condition.grade) { Condition(grade: $0)?.title ?? "" }
        }
        .padding(.horizontal, Theme.dark.metrics.gutter)
    }
    .environment(\.theme, .dark)
}
