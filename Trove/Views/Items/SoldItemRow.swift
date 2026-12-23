import SwiftUI

/// One sold item on the Items tab's Sold side: the Owned row's shape, with the
/// sale where the category and the current value would be.
///
/// No keep rating and no trend arrow, deliberately (plan §4): both speak about
/// gear you still own. A sold item has no desire to keep and no market line,
/// and drawing either would be the page asserting something it withdrew when
/// the sale was recorded.
///
/// The words are `SaleCopy`'s — `rowOutcome` is the string the sold page shows
/// too, so a row and the page cannot drift (Decision 11). The *colour* is not
/// `SaleCopy`'s business: the rule is `SaleOutcome.isLoss`, which this view
/// maps to `red` / `green` exactly as `SoldMark` does, and
/// the words carry the meaning on their own — the colour only repeats them
/// (Decision 10).
///
/// One element to VoiceOver (criterion 16): name, sold date, price and outcome
/// arrive as one announcement rather than four stops.
struct SoldItemRow: View {
    let item: Item

    /// Its place in the list as shown.
    var number: Int?
    var isLast = false

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize

    private var sale: Sale? { item.sale }
    private var outcome: SaleOutcome? { item.saleOutcome }

    // The three composed lines below are internal rather than private so
    // `SoldItemRowTests` can read what the row says — a rendered `Text` can be
    // measured for colour but not for words, and "a loss row reads Loss $150"
    // is exactly the claim worth guarding.

    /// "Sold Sep 12, 2026" — the sale's own date, through the `formatted(date: .abbreviated, time: .omitted)` every
    /// other date in the app goes through, so it follows the device's format.
    /// The word is `SaleCopy.soldMark` rather than a literal typed here
    /// (plan Q11): the row's date line and the page's tag say the same thing
    /// about the same fact.
    var dateLine: String? {
        guard let sale else { return nil }
        return "\(SaleCopy.soldMark) \(sale.date.formatted(date: .abbreviated, time: .omitted))"
    }

    /// What it sold for — never what it is worth now, which a sold item no
    /// longer has an opinion about.
    var priceText: String? {
        guard let sale else { return nil }
        return sale.priceCents.formattedAsWholeCurrency(currencyCode: item.currencyCode)
    }

    /// "Gain $350 vs paid" / "Loss $150 vs paid" / "At cost".
    var outcomeText: String? {
        guard let outcome else { return nil }
        return SaleCopy.rowOutcome(deltaCents: outcome.deltaCents)
    }

    var body: some View {
        RuledRow(number: number, isLast: isLast) {
            StackingRow(spacing: theme.metrics.rowGap) {
                RowThumbnail(photos: item.photos ?? [])

                VStack(alignment: .leading, spacing: 3) {
                    Text(item.name)
                        .font(theme.typography.rowTitle)
                        .foregroundStyle(theme.colors.ink)

                    if let dateLine {
                        Text(dateLine)
                            .font(theme.typography.rowItalic)
                            .foregroundStyle(theme.colors.muted)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                proceeds.layoutPriority(1)
            }
        }
        .accessibilityElement(children: .combine)
        // The `005` corner mark rides a sold row too (Design pass), so it
        // carries the same announcement `ItemRow` gives it — same predicate,
        // so the visible mark and the spoken one can't drift.
        .accessibilityValue(PhotoSelection.leadsWithStock(item.photos ?? [])
            ? StockPhotoCopy.badgeAccessibilityLabel : "")
    }

    /// The price over the outcome in words, "vs paid" measured against the
    /// sale rather than against today.
    private var proceeds: some View {
        VStack(alignment: typeSize.isAccessibilitySize ? .leading : .trailing, spacing: 3) {
            if let priceText {
                Text(priceText)
                    .font(theme.typography.rowFigure)
                    .foregroundStyle(theme.colors.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }

            if let outcomeText {
                // The money comes before the name. The words don't: at the
                // largest ordinary size their one line left the name too little
                // for "Sennheiser", which broke inside the word.
                ShareOfWidth(share: typeSize.isAccessibilitySize ? 1 : 0.5) {
                    Text(outcomeText)
                        .font(theme.typography.rowItalic)
                        .foregroundStyle(outcomeColor)
                        .multilineTextAlignment(typeSize.isAccessibilitySize ? .leading : .trailing)
                }
            }
        }
    }

    /// The green/red rule from the model's `isLoss`, not from the sign of a
    /// figure re-derived here. A sale at exactly what was paid is neither, so
    /// it takes the row's quiet tone and lets the word "At cost" say it.
    private var outcomeColor: Color {
        guard let outcome, outcome.deltaCents != 0 else { return theme.colors.muted }
        return outcome.isLoss ? theme.colors.red : theme.colors.green
    }
}

/// Offers its one view a share of the width there is, and is as wide as that
/// view turns out.
private struct ShareOfWidth: Layout {
    let share: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        subviews[0].sizeThatFits(ProposedViewSize(width: proposal.width.map { $0 * share }, height: proposal.height))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews[0].place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
    }
}

#Preview {
    ZStack {
        Theme.dark.colors.page.ignoresSafeArea()
        VStack(spacing: 0) {
            SoldItemRow(item: sold(
                name: "Technics SL-1200",
                paid: 85_000,
                price: 120_000,
                daysAgo: 2
            ), number: 1)
            SoldItemRow(item: sold(
                name: "Vox AC15C1",
                paid: 66_000,
                price: 66_000,
                daysAgo: 11
            ), number: 2)
            SoldItemRow(item: sold(
                name: "Fender Blues Junior IV",
                paid: 69_000,
                price: 54_000,
                daysAgo: 15
            ), number: 3, isLast: true)
        }
        .padding(.horizontal, Theme.dark.metrics.gutter)
    }
    .environment(\.theme, .dark)
    .preferredColorScheme(.dark)
}

@MainActor
private func sold(name: String, paid: Int, price: Int, daysAgo: Int) -> Item {
    let item = Item(name: name, categoryPath: "Music/Amps", purchasePriceCents: paid)
    item.sale = Sale(
        date: .now.addingTimeInterval(TimeInterval(-daysAgo * 24 * 60 * 60)),
        priceCents: price,
        location: "eBay",
        note: nil
    )
    return item
}
