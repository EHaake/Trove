import SwiftUI

/// The bar under the Overview's total: how much of the collection that total
/// accounts for. Full when every item has a value, short by whatever the callout
/// underneath is about to name.
struct ValueRuler: View {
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
            .accessibilityElement()
            // All in the label: the section reads as one, without its parts' values.
            .accessibilityLabel("\(Int(fraction * 100))% of items have a value")
    }
}

#Preview {
    ZStack {
        Theme.dark.colors.page.ignoresSafeArea()
        VStack(alignment: .leading, spacing: 28) {
            ValueRuler(fraction: 1)
            ValueRuler(fraction: 0.786)
            ValueRuler(fraction: 0)
        }
        .padding(Theme.dark.metrics.gutter)
    }
    .environment(\.theme, .dark)
}
