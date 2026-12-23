import SwiftUI

/// 018: the header's "…" — a Liquid Glass button opening the system menu the
/// screen writes (spec "The '…' menus", plan §2). Spinner and inert while an
/// export or import runs.
///
/// Replaced the bespoke "…" badge and its dropdown (plan Q2). **No shared row
/// set**: the screen writes its own rows in the `@ViewBuilder` — the Items
/// list's export rows are submenus, the Wishlist's are buttons, and the
/// Dashboard's and Plans' menus are one row — so a shared four-row view would
/// be a switch over rows that differ in kind. Group breaks are `Divider()`s
/// and a gated row is `.disabled(…)`, the system's own separator and disabled
/// row; the system menu dismisses itself before a row's action runs.
///
/// **Styled exactly as `SortMenu` is, in the same order** (spec Decisions 15,
/// 16 and 17): the glass button style, then `ink` as the button's tint,
/// overriding the root brass tint, then the system's regular control size,
/// with `SortMenuCopy.labelPadding` above and below the label. The glyph row is one
/// hidden line of the sort badge's label type (`SortMenuCopy.labelFont`), so
/// the two badges render at one height (`ItemListHeaderLayoutTests`, G1).
///
/// **One difference, its shape** (spec Decision 18): the "…" is a glass
/// circle, like the one in an item's detail, where Sort By stays a capsule
/// sized to its text. The circle's border shape sits between the glass style
/// and the tint; its hidden glyph row is as wide as the label is tall, so
/// the circle comes out at the capsule's height at every text size (`HeaderControlsWiringTests`, G2, pins the shape;
/// G1 the height).
///
/// No accessibility hint (criterion 11): a menu's button announces itself as
/// a pop-up button, which is the job "Opens more actions" did for the bespoke
/// badge.
struct OverflowMenu<Content: View>: View {
    var isBusy = false
    @ViewBuilder let content: Content

    @Environment(\.theme) private var theme
    /// The label's line, grown as the label type grows. With the padding above
    /// and below, it is the label's height, and so the circle's width.
    @ScaledMetric(relativeTo: .caption2) private var line: CGFloat = 13

    private var width: CGFloat { line + 2 * SortMenuCopy.labelPadding }

    var body: some View {
        Menu {
            content
        } label: {
            // The glyph row is one line of the sort badge's own label type,
            // laid out hidden, so its height is the sort badge's content row
            // exactly rather than a rounded literal (a 14 pt frame left the
            // capsule a third of a point short). The glyph or the spinner is
            // an overlay on it, so neither can grow the row.
            //
            // 22 pt wide at the default text size, because the button is a circle (spec Decision 18): a
            // glass circle's diameter is the label's width + 14.67, so 22
            // gives 36.67 × 36.33 — the sort capsule's height to the pixel.
            // 18 gave 32.67, four points short.
            Text(verbatim: "0")
                .font(SortMenuCopy.labelFont)
                .hidden()
                .frame(width: width)
                .overlay {
                    if isBusy {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Image(systemName: "ellipsis")
                            // 15 pt at the default text size.
                            .font(.system(size: width * 15 / 22, weight: .semibold))
                    }
                }
                // `SortMenu`'s label padding (Decision 17).
                .padding(.vertical, SortMenuCopy.labelPadding)
        }
        .buttonStyle(.glass)
        // Decision 18: a full circle, as the "…" in an item's detail is.
        .buttonBorderShape(.circle)
        // Decision 17: `ink` as the tint, as on the sort badge beside it.
        .tint(theme.colors.ink)
        .controlSize(.regular)
        .disabled(isBusy)
        .accessibilityLabel(isBusy ? "Working" : "More actions")
    }
}
