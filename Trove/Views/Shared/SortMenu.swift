import SwiftUI

/// 018: Sort By's two strings. Not on `SortMenu` — a generic type can't hold
/// stored statics (`009` Q14's finding).
enum SortMenuCopy {
    static let header = "Sort by"
    /// `SideToggle`'s label and the padding around it, which `025` T013d deletes
    /// with it.
    static let labelFont = ThemeTypography.standard.glassLabel
    static let labelPadding: CGFloat = 4.5
    /// P3: what the REORDER tag became — the manual-order row's subtitle,
    /// drawn by the system under the row's title whether or not it is the
    /// selected sort.
    static let reorderSubtitle = "Drag rows to reorder"
}

/// Sort By: the current order's name with a small chevron, plain on the page,
/// opening the system menu with one row per option under one "Sort by" header,
/// the current one checked (`018` plan §1; drawn plain since `025` plan §14
/// D4).
///
/// One per side on a two-sided screen, each over its side's own options and
/// selection, so the label is always the selection of the menu it opens.
/// Generic over `Hashable` rather than `Identifiable` so a render test can
/// build one over bare strings (plan Q1).
struct SortMenu<Option: Hashable>: View {
    let options: [Option]
    let selection: Option
    let label: (Option) -> String
    /// The option whose row carries "Drag rows to reorder" — nil where the
    /// list has no manual order (Items' Sold side, both Plans sides).
    var manualOrder: Option? = nil
    /// What the control calls the selection, where it must be shorter than
    /// the menu row's name — nil, the row's `label`, everywhere but Plans'
    /// Active side, whose "Wishlist order" left the page title too little
    /// room (`018` spec Decision 23). The menu rows keep `label`.
    var badgeLabel: ((Option) -> String)? = nil
    let select: (Option) -> Void

    @Environment(\.theme) private var theme
    /// On the word's own curve.
    @ScaledMetric(relativeTo: .subheadline) private var chevronSize: CGFloat = 10

    var body: some View {
        Menu {
            // Q8: one "Sort by" header over checkmark rows. A `Toggle` row is
            // what iOS draws checked and announces as selected; its setter
            // re-selects on any tap, so there is no turning a sort off. A
            // second `Text` is the row's subtitle.
            Section(SortMenuCopy.header) {
                ForEach(options, id: \.self) { option in
                    Toggle(isOn: Binding(get: { option == selection },
                                         set: { _ in select(option) })) {
                        Text(label(option))
                        if option == manualOrder { Text(SortMenuCopy.reorderSubtitle) }
                    }
                }
            }
        } label: {
            HStack(spacing: 6) {
                Text((badgeLabel ?? label)(selection))
                    .font(theme.typography.body)
                Image(systemName: "chevron.down")
                    .font(.system(size: chevronSize, weight: .medium))
            }
            .foregroundStyle(theme.colors.ink)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
