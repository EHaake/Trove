import SwiftUI

/// The market trend as a small glyph beside a row's own figure (spec
/// criterion 13, Decision 8): pointing up, pointing down, and nothing at all
/// otherwise.
///
/// Flat draws nothing on purpose — a third mark for "it hasn't moved"
/// would put a symbol on almost every row and say the least of the three.
/// `nil` (no trend yet: one point, or two closer together than a week)
/// draws nothing for the same reason, so the two indistinguishable states
/// look indistinguishable.
///
/// It is `muted`, as the difference beside it is: only rows draw it, and a row
/// takes no gain or loss color (`025` plan §14 D6). The direction is in its
/// shape and its label. Its labels come from `MarketCopy` — nothing here is typed
/// (`MarketVocabularyTests` scans this file for it) — and both rows that
/// draw it are `.combine`d, so the label joins the row's own sentence
/// rather than becoming a stop of its own.
struct TrendArrow: View {
    let trend: MarketTrend?

    @Environment(\.theme) private var theme
    @ScaledMetric(relativeTo: .footnote) private var size: CGFloat = 9

    var body: some View {
        switch trend {
        case .up:
            arrow(named: "arrowtriangle.up.fill", label: MarketCopy.trendUp)
        case .down:
            arrow(named: "arrowtriangle.down.fill", label: MarketCopy.trendDown)
        case .flat, nil:
            EmptyView()
        }
    }

    private func arrow(named name: String, label: String) -> some View {
        Image(systemName: name)
            .font(.system(size: size))
            .foregroundStyle(theme.colors.muted)
            .accessibilityLabel(label)
    }
}

#Preview {
    ZStack {
        Theme.dark.colors.page.ignoresSafeArea()
        VStack(alignment: .leading, spacing: 10) {
            ForEach([MarketTrend.up, .down, .flat], id: \.self) { trend in
                HStack(spacing: 8) {
                    Text("$1,450")
                        .font(Theme.dark.typography.rowFigure)
                        .foregroundStyle(Theme.dark.colors.ink)
                    TrendArrow(trend: trend)
                }
            }
        }
        .padding(Theme.dark.metrics.gutter)
    }
    .environment(\.theme, .dark)
}
