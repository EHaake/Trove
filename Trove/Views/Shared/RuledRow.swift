import SwiftUI

/// A row in a list: its content, a rule that stops short of the right edge,
/// and its number in the margin (`025` plan §3), two digits at least.
///
/// Its leading edge is the screen's gutter. The number hangs to the left of
/// that edge, so whatever holds the row has to leave the gutter empty and not
/// clip it.
struct RuledRow<Content: View>: View {
    /// The row's place in the list as shown, or nil in a list without numbers.
    let number: Int?
    let isLast: Bool
    /// The prototype's lower row, for one without a picture.
    var isSlim = false
    @ViewBuilder let content: Content

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize

    /// From the content's edge back to the left of the number's room.
    private let numberOutset: CGFloat = 21
    private let numberWidth: CGFloat = 15

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            // The margin has no room for a number anyone could read at these
            // sizes, so it takes a line of its own.
            if typeSize.isAccessibilitySize, let number {
                numeral(number)
            }
            content
        }
        .padding(.vertical, isSlim ? 9 : theme.metrics.rowPadding)
        .frame(maxWidth: .infinity, minHeight: isSlim ? 58 : theme.metrics.rowMinHeight, alignment: .leading)
        // With no card behind it, the space between a row's texts would take
        // no tap.
        .contentShape(Rectangle())
        // An overlay takes no room, so no number can push the content.
        .overlay(alignment: Alignment(horizontal: .leading, vertical: .rowNumber)) {
            if !typeSize.isAccessibilitySize, let number {
                numeral(number)
                    .lineLimit(1)
                    .minimumScaleFactor(0.2)
                    .frame(width: numberWidth, alignment: .trailing)
                    .offset(x: -numberOutset)
            }
        }
        .rowRule(isLast: isLast)
    }

    /// Hidden from VoiceOver, because it says nothing about the item.
    private func numeral(_ number: Int) -> some View {
        Text(verbatim: number < 10 ? "0\(number)" : "\(number)")
            .font(theme.typography.marginNumber)
            .foregroundStyle(theme.colors.brass)
            .accessibilityHidden(true)
    }
}

extension VerticalAlignment {
    private enum RowNumber: AlignmentID {
        static func defaultValue(in context: ViewDimensions) -> CGFloat { context[VerticalAlignment.center] }
    }

    /// Where a row's number stands: its middle, unless its content says
    /// otherwise.
    static let rowNumber = VerticalAlignment(RowNumber.self)
}

extension View {
    /// The rule under a row, which stops short of its right edge.
    func rowRule(isLast: Bool) -> some View {
        modifier(RowRule(isLast: isLast))
    }
}

private struct RowRule: ViewModifier {
    let isLast: Bool

    @Environment(\.theme) private var theme

    func body(content: Content) -> some View {
        // Invisible on the last row, never removed: a row whose structure
        // changes while a drag settles redraws in the old order (`001` T029b).
        content.overlay(alignment: .bottom) {
            theme.colors.rule
                .frame(height: theme.metrics.hairline)
                .padding(.trailing, theme.metrics.rowRuleInset)
                .opacity(isLast ? 0 : 1)
        }
    }
}

extension ThemeMetrics {
    /// A `List` row's insets around a `RuledRow`: the gutter on both sides,
    /// which leaves the margin to the number. The row brings its own padding
    /// above and below.
    var ruledRowInsets: EdgeInsets {
        EdgeInsets(top: 0, leading: gutter, bottom: 0, trailing: gutter)
    }
}

/// Views side by side that stack at the accessibility text sizes.
///
/// Money beside a name takes `.layoutPriority(1)`, which keeps its width and
/// leaves the wrapping to the name. A `Spacer` doesn't belong in here: stacked,
/// it would stretch downwards.
struct StackingRow<Content: View>: View {
    var alignment: VerticalAlignment = .center
    /// Between the views while they are side by side.
    let spacing: CGFloat
    @ViewBuilder let content: Content

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(alignment: alignment, spacing: spacing))
        layout { content }
    }
}

#Preview {
    ZStack {
        Theme.dark.colors.page.ignoresSafeArea()
        VStack(spacing: 0) {
            ForEach([1, 12, 1284], id: \.self) { number in
                RuledRow(number: number, isLast: number == 1284) {
                    StackingRow(spacing: Theme.dark.metrics.rowGap) {
                        RowThumbnail(photos: [], drawing: .lens, categoryPath: "Photography")
                        Text("Leica Noctilux-M 50mm f/0.95 ASPH.")
                            .font(Theme.dark.typography.rowTitle)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text("$12,400")
                            .font(Theme.dark.typography.rowFigure)
                            .layoutPriority(1)
                    }
                }
            }
        }
        .foregroundStyle(Theme.dark.colors.ink)
        .padding(.horizontal, Theme.dark.metrics.gutter)
    }
    .environment(\.theme, .dark)
}
