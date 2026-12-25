import SwiftUI

/// A share of a whole as a bar, for the eye only: whatever stands beside it says
/// the same in words.
struct MeterBar: View {
    /// 0–1.
    let fraction: Double

    @Environment(\.theme) private var theme

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: theme.metrics.barRadius)

        shape
            .fill(theme.colors.soft)
            .overlay(alignment: .leading) {
                GeometryReader { proxy in
                    shape
                        .fill(theme.colors.brass)
                        .frame(width: proxy.size.width * fraction)
                }
            }
            .frame(height: theme.metrics.barHeight)
            .accessibilityHidden(true)
    }
}

#Preview {
    ZStack {
        Theme.dark.colors.page.ignoresSafeArea()
        VStack(alignment: .leading, spacing: 28) {
            MeterBar(fraction: 1)
            MeterBar(fraction: 0.786)
            MeterBar(fraction: 0)
        }
        .padding(Theme.dark.metrics.gutter)
    }
    .environment(\.theme, .dark)
}
