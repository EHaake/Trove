import SwiftUI

/// The add action on a list screen — a prominent Liquid Glass button tinted
/// brass, floating over the content at the bottom-right.
///
/// **What `018` made it, and why** (spec Decision 14, plan §5 Q4): it is the
/// one control in the app that floats over scrolling content — where Apple
/// puts glass, and where the material actually refracts the rows passing
/// beneath it — and iOS 26's own compose buttons are glass discs in the same
/// corner. So the drawn brass disc and its shadow went, and the system's
/// `.glassProminent` style is the surface: a circle border shape, tinted
/// `brass`, with the plus in `onBrass` (`025`). It kept
/// its size (56 × 56), its place, its plus and its label —
/// `testTheAddButtonKeepsItsSizeAndPlace` measured the disc before the
/// restyle and holds the glass to the same frame on both lists.
///
/// Brass rather than the header badges' `ink` tint: this is the one
/// prominent action on the screen, and the brass fill is what says so.
///
/// Bottom-right rather than the centre slot of a five-tab bar Design drew:
/// v1 ships without that slot, and bottom-right beats a top-corner toolbar
/// button for one-handed reach. See `001`'s plan.md, Navigation section.
///
/// Positioning is the caller's: this is just the button, so each screen
/// states its own `.overlay(alignment: .bottomTrailing)` and insets.
struct AddButton: View {
    /// The circle's width and height, which a list leaves room for.
    static let size: CGFloat = 56

    /// What the button adds, for VoiceOver — "Add item", "Add wanted item".
    let label: String
    let action: () -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        Button(action: action) {
            // The prominent glass circle adds 7 pt around its label (measured
            // on the iOS 27.0 simulator: 42 comes out at 56, 60 at 74).
            Image(systemName: "plus")
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(theme.colors.onBrass)
                .frame(width: Self.size - 14, height: Self.size - 14)
        }
        .buttonStyle(.glassProminent)
        .buttonBorderShape(.circle)
        .tint(theme.colors.brass)
        .accessibilityLabel(label)
    }
}

#Preview {
    ZStack {
        Theme.dark.colors.page.ignoresSafeArea()
        AddButton(label: "Add item") {}
    }
    .environment(\.theme, .dark)
}
