import SwiftUI

/// One of two or three figures side by side: its label over a rule, then the
/// figure. Where a label may wrap, line the row up on `.statRule`.
struct StatColumn<Figure: View>: View {
    let label: String
    @ViewBuilder let figure: Figure

    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(theme.typography.statLabel)
                .foregroundStyle(theme.colors.muted)
            theme.colors.rule
                .frame(height: theme.metrics.hairline)
                .alignmentGuide(.statRule) { $0[VerticalAlignment.center] }
            figure
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension VerticalAlignment {
    private enum StatRule: AlignmentID {
        static func defaultValue(in context: ViewDimensions) -> CGFloat { context[VerticalAlignment.center] }
    }

    /// The rule under a `StatColumn`'s label.
    static let statRule = VerticalAlignment(StatRule.self)
}
