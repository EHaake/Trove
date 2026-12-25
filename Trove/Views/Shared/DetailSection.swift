import SwiftUI

/// A section of a screen: its label over a rule, then its content (`010`,
/// redrawn by `025` plan §14 D6).
///
/// Shared by both detail screens and Settings, so they can't drift apart on
/// the shape they all draw. The space above a section is the screen's.
struct DetailSection<Aside: View, Content: View>: View {
    private let title: String
    private let aside: Aside?
    private let asideDropsUnderRule: Bool
    private let content: Content

    @Environment(\.theme) private var theme

    /// - Parameters:
    ///   - asideDropsUnderRule: for a button, which would crowd the label.
    ///   - aside: what stands at the right, centered on the rule, which stops
    ///     short of it. When the two don't fit on one line it goes under the
    ///     label, or under the rule.
    init(
        title: String, asideDropsUnderRule: Bool = false, @ViewBuilder content: () -> Content, @ViewBuilder aside: () -> Aside
    ) {
        self.title = title
        self.aside = aside()
        self.asideDropsUnderRule = asideDropsUnderRule
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: theme.metrics.sectionRuleGap) {
            heading
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var heading: some View {
        let label = Text(title).eyebrow()

        if let aside {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .sectionRule, spacing: 14) {
                    ruled(label)
                    aside
                        .fixedSize()
                        // However tall, it hangs over what is above and under
                        // the rule, and moves neither.
                        .frame(height: 0)
                        .alignmentGuide(.sectionRule) { $0[VerticalAlignment.center] }
                }
                if asideDropsUnderRule {
                    VStack(alignment: .leading, spacing: theme.metrics.sectionRuleGap) {
                        ruled(label)
                        aside
                    }
                } else {
                    ruled(VStack(alignment: .leading, spacing: 4) {
                        label
                        aside
                    })
                }
            }
        } else {
            ruled(label)
        }
    }

    private func ruled(_ view: some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            view
            theme.colors.rule
                .frame(height: theme.metrics.hairline)
                .alignmentGuide(.sectionRule) { $0[VerticalAlignment.center] }
        }
    }
}

extension DetailSection where Aside == SectionWord {
    /// A section with an italic word at the right, or nothing there.
    init(title: String, aside word: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        aside = word.map(SectionWord.init)
        asideDropsUnderRule = false
        self.content = content()
    }
}

/// The italic word at the right of a section's rule.
struct SectionWord: View {
    let text: String

    @Environment(\.theme) private var theme

    var body: some View {
        Text(text)
            .font(theme.typography.italic)
            .foregroundStyle(theme.colors.muted)
    }
}

private extension VerticalAlignment {
    /// The middle of a section's rule.
    enum SectionRule: AlignmentID {
        static func defaultValue(in context: ViewDimensions) -> CGFloat { context[VerticalAlignment.center] }
    }

    static let sectionRule = VerticalAlignment(SectionRule.self)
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
        .padding(.vertical, 11)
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
