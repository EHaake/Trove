import SwiftUI

/// One sold item in a list of sales: the Owned row's shape, with the
/// sale where the category and the current value would be.
///
/// No keep rating and no trend arrow, deliberately (plan §4): both speak about
/// gear you still own. A sold item has no desire to keep and no market line,
/// and drawing either would be the page asserting something it withdrew when
/// the sale was recorded.
///
/// The words are `SaleCopy`'s — `rowOutcome` is the string the sold page shows
/// too, so a row and the page cannot drift (Decision 11). They carry the meaning
/// on their own: a row takes no gain or loss color (`025` plan §14 D6), but
/// among sales alone, where it is short and VoiceOver still says the words.
///
/// One element to VoiceOver (criterion 16): name, sale, price and outcome
/// arrive as one announcement rather than four stops.
struct SoldItemRow: View {
    let item: Item

    /// Its place in the list as shown, or nil in a list without numbers.
    var number: Int?
    var isLast = false
    /// In a list of nothing but sales: the outcome is signed and in its color,
    /// and the picture isn't faded, which would say nothing there.
    var isAmongSales = false

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize

    private var sale: Sale? { item.sale }
    private var outcome: SaleOutcome? { item.saleOutcome }

    // The three composed lines below are internal rather than private so
    // `SoldItemRowTests` can read what the row says — a rendered `Text` can be
    // measured for colour but not for words, and "a loss row reads Loss $150"
    // is exactly the claim worth guarding.

    /// "Sold Jun 2026, eBay".
    var saleLine: String? { sale.map(SaleCopy.rowLine) }

    /// What it sold for — never what it is worth now, which a sold item no
    /// longer has an opinion about.
    var priceText: String? {
        guard let sale else { return nil }
        return sale.priceCents.formattedAsWholeCurrency(currencyCode: item.currencyCode)
    }

    /// "Gain $350 vs paid" / "Loss $150 vs paid" / "At cost".
    var outcomeText: String? {
        guard let outcome else { return nil }
        return SaleCopy.rowOutcome(deltaCents: outcome.deltaCents, currencyCode: item.currencyCode)
    }

    /// "+$350", among sales.
    var signedOutcome: CollectionCopy.Difference? {
        guard let outcome else { return nil }
        guard let change = ValueCopy.change(outcome.deltaCents, currencyCode: item.currencyCode) else {
            return CollectionCopy.Difference(text: SaleCopy.atCost, kind: .neither)
        }
        return CollectionCopy.Difference(text: change, kind: GainOrLoss(deltaCents: outcome.deltaCents))
    }

    var body: some View {
        RuledRow(number: number, isLast: isLast) {
            StackingRow(spacing: theme.metrics.rowGap) {
                RowThumbnail(
                    photos: item.photos ?? [],
                    drawing: .matching(categoryPath: item.categoryPath, name: item.name),
                    categoryPath: item.categoryPath,
                    isSold: !isAmongSales
                )

                VStack(alignment: .leading, spacing: 1) {
                    RowName(item.name)

                    if let saleLine {
                        Text(saleLine)
                            .font(theme.typography.italic)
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
        VStack(alignment: typeSize.isAccessibilitySize ? .leading : .trailing, spacing: 0) {
            if let priceText {
                Text(priceText)
                    .serif(.rowFigure)
                    .foregroundStyle(theme.colors.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }

            if isAmongSales, let signedOutcome {
                Text(signedOutcome.text)
                    .font(theme.typography.rowItalic)
                    .foregroundStyle(theme.colors.color(for: signedOutcome.kind))
                    .oneLine()
                    .accessibilityLabel(outcomeText ?? "")
            } else if let outcomeText {
                // The money comes before the name. The words don't: at the
                // largest ordinary size their one line left the name too little
                // for "Sennheiser", which broke inside the word.
                ShareOfWidth(share: typeSize.isAccessibilitySize ? 1 : 0.5) {
                    Text(outcomeText)
                        .font(theme.typography.rowItalic)
                        .foregroundStyle(theme.colors.muted)
                        .multilineTextAlignment(typeSize.isAccessibilitySize ? .leading : .trailing)
                }
            }
        }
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
