import SwiftUI

/// One owned item in the list (`design/tokens.md`, "Rows, rules and margin
/// numbers"): its photo, its name over its category and keep rating, and what
/// it's worth over the difference from what it cost.
struct ItemRow: View {
    let item: Item

    /// The market trend for this item, from the list's own view model
    /// (002/T012). Defaults to nothing so a caller with no market summaries
    /// reads as "no trend yet".
    var trend: MarketTrend?

    /// Its place in the list as shown.
    var number: Int?
    var isLast = false

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        RuledRow(number: number, isLast: isLast) {
            StackingRow(spacing: theme.metrics.rowGap) {
                RowThumbnail(photos: item.photos ?? [], drawing: .matching(categoryPath: item.categoryPath, name: item.name))

                VStack(alignment: .leading, spacing: 3) {
                    Text(item.name)
                        .font(theme.typography.rowTitle)
                        .foregroundStyle(theme.colors.ink)

                    KeepLine(item: item)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                worth.layoutPriority(1)
            }
        }
        .accessibilityElement(children: .combine)
        // A stock-leading row announces its thumbnail as representative, not as
        // the person's own (criterion 11). An empty value adds nothing to a
        // normal row's combined label. Same predicate as the visible mark, so
        // the two can't drift.
        .accessibilityValue(PhotoSelection.leadsWithStock(item.photos ?? [])
            ? StockPhotoCopy.badgeAccessibilityLabel : "")
    }

    private var worth: some View {
        VStack(alignment: typeSize.isAccessibilitySize ? .leading : .trailing, spacing: 3) {
            if let currentValueCents = item.currentValueCents {
                Text(currentValueCents.formattedAsWholeCurrency(currencyCode: item.currencyCode))
                    .font(theme.typography.rowFigure)
                    .foregroundStyle(theme.colors.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }

            // The arrow is outside the branch: it describes the market, not the
            // person's own figure, so an item they haven't valued still shows
            // where the asking prices went.
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                difference
                TrendArrow(trend: trend)
            }
        }
    }

    private var difference: some View {
        Group {
            if let delta = item.valueDeltaCents {
                Text("\(delta.formattedAsSignedWholeAmount) vs paid")
                    .foregroundStyle(theme.colors.color(for: GainOrLoss(deltaCents: delta)))
            } else {
                // Most items start here: a value is optional at creation.
                // Saying so plainly beats showing $0, which would read as
                // worthless.
                Text("Not yet valued")
                    .foregroundStyle(theme.colors.muted)
            }
        }
        .font(theme.typography.rowItalic)
    }
}

#Preview {
    ZStack {
        Theme.dark.colors.page.ignoresSafeArea()
        VStack(spacing: 0) {
            ItemRow(item: Item(
                name: "Leica M6 (0.72x)",
                categoryPath: "Photography/Cameras",
                purchasePriceCents: 290_000,
                currentValueCents: 345_000,
                desireToKeep: 5
            ), trend: .up, number: 1)
            ItemRow(item: Item(
                name: "Fender Blues Junior IV",
                categoryPath: "Music/Amps",
                purchasePriceCents: 69_000,
                currentValueCents: 54_000,
                desireToKeep: 2
            ), number: 2)
            ItemRow(item: Item(
                name: "Squier Classic Vibe 50s",
                categoryPath: "Music/Guitars/Electric",
                purchasePriceCents: 38_000,
                desireToKeep: 1
            ), number: 3, isLast: true)
        }
        .padding(.horizontal, Theme.dark.metrics.gutter)
    }
    .environment(\.theme, .dark)
}
