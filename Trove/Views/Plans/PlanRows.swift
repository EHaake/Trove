import SwiftUI

/// The Plans tab's rows, numbered by place in the list as shown, and
/// identified by the store row. Given everything and never the view model, for
/// the reason `OwnedRows` gives.
struct PlanRows: View {
    let rows: [PlansViewModel.PlanRow]
    let side: PlansViewModel.Side
    let openPlan: (PlansViewModel.PlanRow) -> Void
    let askToDelete: (PlansViewModel.PlanRow) -> Void
    let buy: (PlansViewModel.PlanRow) -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        // Keyed on the store row, not the Trove ID: two entries can share an
        // id, and SwiftUI draws the first one's content in every row that
        // repeats it (`021` plan §1).
        ForEach(Array(rows.enumerated()), id: \.element.rowID) { index, row in
            PlanRowView(row: row, number: index + 1, isLast: index == rows.count - 1)
                .listRowBackground(theme.colors.page)
                .listRowSeparator(.hidden)
                .listRowInsets(theme.metrics.ruledRowInsets)
                .onTapGesture { openPlan(row) }
                // Both sides delete the same way (Q12). Stages, never deletes;
                // the alert commits through the view model.
                .swipeActions(edge: .trailing) {
                    Button(role: .destructive) {
                        askToDelete(row)
                    } label: {
                        Label { Text(SellPlanCopy.deleteConfirm) } icon: { Image("ActionDelete") }
                    }
                    // Explicit, not redundant: the root brass .tint
                    // cascades in here and overrides the destructive
                    // role's red (tokens.md, "Destructive actions").
                    .tint(theme.colors.redFill)
                }
                // Buy from a row, Active rows only (Q13) — a completed
                // plan's item is already bought, so its row has no
                // leading swipe at all. The Wishlist's Buy button exactly.
                .swipeActions(edge: .leading) {
                    if side == .active {
                        Button {
                            buy(row)
                        } label: {
                            Label { Text(PurchaseCopy.swipeBuy) } icon: { Image("ActionBuy") }
                        }
                        .tint(theme.colors.brassFill)
                        .accessibilityLabel(PurchaseCopy.markAsBought)
                    }
                }
        }
    }
}

/// One plan: the photo of what it is for, its name over its category, and the
/// plan's counts, a line each.
///
/// **The view decides nothing about which lines show**: `row.lines` is
/// `SellPlanSummary.rowLines`, chosen in the view model (plan Q5). No figure at
/// the right, as the other lists have — a plan row shows counts, never money
/// (criterion 8).
struct PlanRowView: View {
    let row: PlansViewModel.PlanRow
    let number: Int
    let isLast: Bool

    @Environment(\.theme) private var theme

    var body: some View {
        RuledRow(number: number, isLast: isLast) {
            StackingRow(spacing: theme.metrics.rowGap) {
                // Every row, on both sides (Amendment A, criterion 20): the view
                // model chose whose photos these are. On Active the thing is
                // still a wish, so its drawing is in a wish's outline.
                RowThumbnail(
                    photos: row.photos, drawing: .matching(categoryPath: row.categoryPath, name: row.name),
                    categoryPath: row.categoryPath, isWanted: !row.isCompleted
                )

                VStack(alignment: .leading, spacing: 1) {
                    RowName(row.name)

                    ForEach(CategoryPathHelper.trailingSegments(of: row.categoryPath, limit: 1) + row.lines, id: \.self) { line in
                        Text(line)
                            .font(theme.typography.italic)
                            .foregroundStyle(theme.colors.muted)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        // One element, as the wishlist row is.
        .accessibilityElement(children: .combine)
        // A stock-leading thumbnail is announced as representative, as on
        // the wishlist row. Same predicate as the visible mark.
        .accessibilityValue(PhotoSelection.leadsWithStock(row.photos)
            ? StockPhotoCopy.badgeAccessibilityLabel : "")
    }
}
