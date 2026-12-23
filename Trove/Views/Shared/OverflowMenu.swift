import SwiftUI

/// The header's "…": three plain dots opening the system menu the screen writes
/// (`018` plan §2; drawn plain since `025` plan §14 D4). Spinner and inert
/// while an export or import runs.
///
/// **No shared row set**: the screen writes its own rows in the
/// `@ViewBuilder` — the Items list's export rows are submenus, the
/// Wishlist's are buttons, and the Dashboard's and Plans' menus are one row —
/// so a shared four-row view would be a switch over rows that differ in kind.
/// Group breaks are `Divider()`s and a gated row is `.disabled(…)`, the
/// system's own separator and disabled row; the system menu dismisses itself
/// before a row's action runs.
///
/// No accessibility hint (criterion 11): a menu's button announces itself as
/// a pop-up button.
struct OverflowMenu<Content: View>: View {
    var isBusy = false
    @ViewBuilder let content: Content

    @Environment(\.theme) private var theme
    /// Draws the dots as wide as the prototype's 22 pt glyph does. The slowest
    /// curve, so they stay inside the 44 pt at the largest size.
    @ScaledMetric(relativeTo: .largeTitle) private var glyphSize: CGFloat = 15.5

    var body: some View {
        Menu {
            content
        } label: {
            Group {
                if isBusy {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Image(systemName: "ellipsis")
                        .font(.system(size: glyphSize))
                }
            }
            .foregroundStyle(theme.colors.ink)
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(isBusy)
        .accessibilityLabel(isBusy ? "Working" : "More actions")
    }
}
