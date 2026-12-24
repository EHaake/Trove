import SwiftUI

/// One of two or three figures side by side: its label over a rule, then the
/// figure.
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
            figure
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
