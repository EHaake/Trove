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

/// The plate's ground alone — no corner radius, no outline.
///
/// For cells that sit *inside* a plate rather than being one: the item
/// detail's WORTH NOW / PAID pair is two cells split by a hairline seam,
/// clipped and outlined once as a unit.
struct PlateBevel: ViewModifier {
    @Environment(\.theme) private var theme

    func body(content: Content) -> some View {
        content.background { theme.colors.raise }
    }
}

extension View {
    /// The card/row background — see `PlateSurface`.
    func extrudedPlate() -> some View { modifier(ExtrudedPlate()) }

    /// The plate's ground without its radius or outline — see `PlateBevel`.
    func plateBevel() -> some View { modifier(PlateBevel()) }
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
