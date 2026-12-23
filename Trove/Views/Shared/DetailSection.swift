import SwiftUI

/// A section of a screen: its label over a rule, then its content (`010`,
/// redrawn by `025` plan §3).
///
/// Shared by both detail screens and Settings, so they can't drift apart on
/// the shape they all draw. The space above a section is the screen's.
struct DetailSection<Content: View>: View {
    let title: String
    /// An italic word at the label's right, under it when the two don't fit on
    /// one line.
    var aside: String?
    @ViewBuilder let content: Content

    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: theme.metrics.sectionRuleGap) {
            heading
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, 8)
                .overlay(alignment: .bottom) {
                    theme.colors.rule.frame(height: theme.metrics.hairline)
                }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var heading: some View {
        let label = Text(title).eyebrow()

        if let aside {
            let word = Text(aside)
                .font(theme.typography.italic)
                .foregroundStyle(theme.colors.muted)

            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    label
                    Spacer(minLength: 0)
                    word
                }
                VStack(alignment: .leading, spacing: 4) {
                    label
                    word
                }
            }
        } else {
            label
        }
    }
}

/// One row of a detail screen's field table: label left, value right, a rule
/// under it. At the accessibility sizes the value goes under its label.
///
/// Values right-align because the column they form reads down the edge. No
/// money is shown here.
struct DetailRow: View {
    let label: String
    let value: String
    /// A section's last row has no rule.
    let isLast: Bool

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let isStacked = typeSize.isAccessibilitySize

        StackingRow(alignment: .firstTextBaseline, spacing: 16) {
            Text(label)
                .foregroundStyle(theme.colors.muted)
                .layoutPriority(1)
            Text(value)
                .foregroundStyle(theme.colors.ink)
                .multilineTextAlignment(isStacked ? .leading : .trailing)
                .frame(maxWidth: .infinity, alignment: isStacked ? .leading : .trailing)
        }
        .font(theme.typography.body)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, theme.metrics.rowPadding)
        .overlay(alignment: .bottom) {
            theme.colors.rule
                .frame(height: theme.metrics.hairline)
                .scaleEffect(x: theme.metrics.detailRuleShare, anchor: .leading)
                .opacity(isLast ? 0 : 1)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Body prose on a detail screen — the NOTES block on both.
struct DetailProse: View {
    let text: String

    @Environment(\.theme) private var theme

    var body: some View {
        Text(text)
            .font(theme.typography.note)
            .foregroundStyle(theme.colors.ink)
            .lineSpacing(4)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
