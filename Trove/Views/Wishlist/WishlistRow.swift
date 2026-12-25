import SwiftUI

/// One wanted thing in the list (`design/tokens.md`, "Rows, rules and margin
/// numbers"): its photo, or its drawing in an outline, its name over its
/// category and how soon it's wanted, and what it's expected to cost. The notes
/// are on its page.
///
/// **No per-row Sell Plan shortcut.** One was drawn by Design, built, and
/// removed after seeing it: a CTA repeated down every row pushes harder toward
/// the Sell Plan than the goal-completion framing that was already cut from
/// the plan screen itself — the same over-prominence in another form. The plan
/// is reached from `WishlistDetailView`'s button — the wishlist's only route
/// to it; the Plans tab's rows are the other — one tap further in, which is
/// the right trade for something meant to stay quietly available.
/// See spec.md's Sell Plan section.
struct WishlistRow: View {
    let item: WishlistItem

    /// The market trend for this wanted item, from the list's own view model
    /// (002/T012) — the row's only market mark (spec Decision 8).
    var trend: MarketTrend?

    /// Its place in the list as shown.
    var number: Int?
    var isLast = false

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        RuledRow(number: number, isLast: isLast) {
            StackingRow(spacing: theme.metrics.rowGap) {
                RowThumbnail(
                    photos: item.photos ?? [], drawing: .matching(categoryPath: item.categoryPath, name: item.name),
                    categoryPath: item.categoryPath, isWanted: true
                )

                VStack(alignment: .leading, spacing: 1) {
                    RowName(item.name)

                    desireLine
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                cost.layoutPriority(1)
            }
        }
        .accessibilityElement(children: .combine)
        // A stock-leading row announces its thumbnail as representative, not as
        // the person's own (criterion 11). An empty value adds nothing to a
        // normal row's combined label. Same predicate as the visible mark.
        .accessibilityValue(PhotoSelection.leadsWithStock(item.photos ?? [])
            ? StockPhotoCopy.badgeAccessibilityLabel : "")
    }

    /// The category, then how soon it's wanted, as `KeepLine` says an owned
    /// item's.
    private var desireLine: some View {
        let level = DesireToOwnLevel(clamping: item.desireToOwn)
        let category = CategoryPathHelper.trailingSegments(of: item.categoryPath, limit: 1)

        return Text((category + [level.summary]).joined(separator: ", "))
            .font(theme.typography.italic)
            .foregroundStyle(theme.colors.muted)
            .accessibilityLabel(
                (category + [level.summary, "\(level.rawValue) of \(DesireToOwnLevel.allCases.count)"])
                    .joined(separator: ", ")
            )
    }

    /// The arrow is under the figure, so the figures end on one line down the
    /// list, and after it, so the cost is heard first.
    private var cost: some View {
        let cost = item.estimatedCostCents.formattedAsWholeCurrency(currencyCode: item.currencyCode)

        return VStack(alignment: typeSize.isAccessibilitySize ? .leading : .trailing, spacing: 0) {
            Text(cost)
                .serif(.rowFigure)
                .foregroundStyle(theme.colors.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .accessibilityLabel("Estimated cost \(cost)")

            TrendArrow(trend: trend)
        }
    }
}

#Preview {
    ZStack {
        Theme.dark.colors.page.ignoresSafeArea()
        VStack(spacing: 0) {
            WishlistRow(item: WishlistItem(
                name: "Leica Summicron 35mm f/2 (v4)",
                categoryPath: "Photography/Lenses",
                estimatedCostCents: 240_000,
                desireToOwn: 3
            ), trend: .up, number: 1)
            WishlistRow(item: WishlistItem(
                name: "Vox AC15 Custom",
                categoryPath: "Music/Amps",
                estimatedCostCents: 105_000,
                desireToOwn: 1
            ), number: 2, isLast: true)
        }
        .padding(.horizontal, Theme.dark.metrics.gutter)
    }
    .environment(\.theme, .dark)
}
