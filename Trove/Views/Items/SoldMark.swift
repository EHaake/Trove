import SwiftUI

/// What a sold item's page says about its sale, under the photo where an owned
/// one says what it is worth (`design/tokens.md`, "Mark as sold"; `025` plan §14
/// D7): the price as the page's figure, with the SOLD tag at the section's
/// right, then the outcome, when and where, and the sale's note if it has one
/// (`006` spec Decision 11).
///
/// The words come from `SaleCopy` — the same `pageOutcome` the Sold side's row
/// reads, so the two can't drift apart. The *colour* is `GainOrLoss`'s, as on
/// every other gain or loss. A sale at cost takes neither.
///
/// One element to VoiceOver (`006` criterion 16).
struct SoldMark: View {
    let sale: Sale
    let outcome: SaleOutcome
    let currencyCode: String

    @Environment(\.theme) private var theme

    var body: some View {
        DetailSection(title: SaleCopy.soldFor) {
            VStack(alignment: .leading, spacing: 8) {
                PageFigure(text: sale.priceCents.formattedAsWholeCurrency(currencyCode: currencyCode))

                VStack(alignment: .leading, spacing: 2) {
                    Text(SaleCopy.pageOutcome(deltaCents: outcome.deltaCents))
                        .foregroundStyle(theme.colors.color(for: GainOrLoss(deltaCents: outcome.deltaCents)))
                    Text(SaleCopy.saleLine(sale))
                        .foregroundStyle(theme.colors.muted)
                }
                .font(theme.typography.italic)

                if let note = sale.note, !note.isEmpty {
                    Text(note)
                        .font(theme.typography.note)
                        .foregroundStyle(theme.colors.muted)
                }
            }
        } aside: {
            // "Sold for" has said it.
            Text(SaleCopy.soldMark).soldTag().accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("sold.mark")
    }
}

/// The one large figure of an item's page.
struct PageFigure: View {
    let text: String

    @Environment(\.theme) private var theme

    var body: some View {
        Text(text)
            .serif(.total)
            .foregroundStyle(theme.colors.ink)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
    }
}

/// One of two or three figures side by side: its label over a rule, then the
/// figure.
struct StatColumn<Figure: View>: View {
    let label: String
    @ViewBuilder let figure: Figure

    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(theme.typography.statLabel)
                .foregroundStyle(theme.colors.muted)
            theme.colors.rule
                .frame(height: theme.metrics.hairline)
            figure
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension View {
    /// The ground behind the word Sold, on an item's page and in a Sell Plan's
    /// rows. The trailing side is a point tighter because the small caps'
    /// tracking leaves a gap after the last letter.
    func soldTag() -> some View {
        modifier(SoldTag())
    }
}

private struct SoldTag: ViewModifier {
    @Environment(\.theme) private var theme

    func body(content: Content) -> some View {
        content
            .eyebrow(color: theme.colors.onTint)
            .padding(EdgeInsets(top: 3, leading: 7, bottom: 3, trailing: 6))
            .background {
                RoundedRectangle(cornerRadius: theme.metrics.thumbnailRadius).fill(theme.colors.tint)
            }
    }
}

#Preview {
    VStack(alignment: .leading, spacing: 24) {
        SoldMark(
            sale: Sale(date: .now, priceCents: 120_000, location: "eBay", note: nil),
            outcome: SaleOutcome(salePriceCents: 120_000, purchasePriceCents: 85_000),
            currencyCode: "USD"
        )
        SoldMark(
            sale: Sale(date: .now, priceCents: 54_000, location: nil, note: "Kept the footswitch."),
            outcome: SaleOutcome(salePriceCents: 54_000, purchasePriceCents: 69_000),
            currencyCode: "USD"
        )
        SoldMark(
            sale: Sale(date: .now, priceCents: 66_000, location: nil, note: nil),
            outcome: SaleOutcome(salePriceCents: 66_000, purchasePriceCents: 66_000),
            currencyCode: "USD"
        )
    }
    .padding(24)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    .background(Theme.dark.colors.page)
    .environment(\.theme, .dark)
    .preferredColorScheme(.dark)
}
