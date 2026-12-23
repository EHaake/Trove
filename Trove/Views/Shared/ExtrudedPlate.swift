import SwiftUI

/// The card a screen not yet converted to the new look still draws: `raise`
/// with a thin `rule` outline (`025` plan §7). The new look has no cards, so
/// this file goes once the last screen is converted.
///
/// This type is the card as a drawable surface; `.extrudedPlate()` is the
/// same thing as a wrapper. Both exist because the form screens hand their
/// field chrome to `.background(_:)` and compose a validity border on top —
/// they need the plate as a thing, not as a modifier.
struct PlateSurface: View {
    @Environment(\.theme) private var theme

    var body: some View {
        RoundedRectangle(cornerRadius: theme.metrics.cardRadius)
            .fill(theme.colors.raise)
            .overlay {
                RoundedRectangle(cornerRadius: theme.metrics.cardRadius)
                    .strokeBorder(theme.colors.rule, lineWidth: theme.metrics.hairline)
            }
    }
}

struct ExtrudedPlate: ViewModifier {
    func body(content: Content) -> some View {
        content.background { PlateSurface() }
    }
}

extension View {
    /// The card/row background — see `PlateSurface`.
    func extrudedPlate() -> some View { modifier(ExtrudedPlate()) }
}

#Preview {
    ZStack {
        Theme.dark.colors.page.ignoresSafeArea()
        VStack(spacing: 10) {
            Text("A plate")
                .foregroundStyle(Theme.dark.colors.ink)
                .padding(Theme.dark.metrics.rowPadding)
                .frame(maxWidth: .infinity, alignment: .leading)
                .extrudedPlate()
        }
        .padding(24)
    }
    .environment(\.theme, .dark)
}
