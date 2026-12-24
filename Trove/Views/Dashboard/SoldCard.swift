import SwiftUI

/// The Overview's Sold section (`design/tokens.md`, "Overview"; `006` plan §6):
/// how many and for how much, the realised gain or loss beneath, and the arrow
/// that says the whole section is a way through to the Items tab's Sold side.
///
/// A ledger apart from the collection's totals: sold money and collection money
/// are never added together (spec, Non-goals). It is only composed when
/// something in scope has been sold; "0 items · $0" is the claim the screen's
/// other gates exist to avoid, so the caller hides it.
///
/// The words are not composed here: both lines arrive already made by
/// `DashboardViewModel` out of `SaleCopy`, which is the same table the Sold
/// side's summary reads, so the two cannot drift (AC7). The *colour* is
/// `GainOrLoss`'s, as in `SoldMark` — so a ledger that broke even is neither
/// green nor red.
///
/// One element to VoiceOver (criterion 16), with one hint.
struct SoldCard: View {
    /// "3 items · $2,400" — `DashboardViewModel.soldLine`.
    let line: String
    /// "+$200 vs paid" — `DashboardViewModel.soldDeltaLine`.
    let deltaLine: String
    /// The sign behind that second line, for the colour alone. The figure
    /// itself is already inside `deltaLine`; this is never formatted here,
    /// where it could drift from the string the view model made.
    let realisedDeltaCents: Int
    let action: () -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        Button(action: action) {
            DetailSection(title: SaleCopy.cardHeader) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(figures)
                        .serif(.rowFigure)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)

                    Text(deltaLine)
                        .font(theme.typography.italic)
                        .foregroundStyle(theme.colors.color(for: GainOrLoss(deltaCents: realisedDeltaCents)))
                }
            } aside: {
                OnwardArrow()
            }
            // With no ground, only the words would take a tap (009 T014a).
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Shows what you've sold in Items")
        .accessibilityIdentifier("dashboard.soldCard")
    }

    /// The count and the proceeds in one line with the money in `ink`, applied
    /// to the composed string's second component rather than by formatting a
    /// second copy of the figure here, where it could drift from the one the
    /// Sold side shows. A line whose second component can't be found renders
    /// uniform, which is legible rather than wrong.
    private var figures: AttributedString {
        var attributed = AttributedString(line)
        attributed.foregroundColor = theme.colors.muted

        let parts = line.components(separatedBy: SaleCopy.separator)
            .map { $0.trimmingCharacters(in: .whitespaces) }
        guard parts.count > 1, let proceeds = attributed.range(of: parts[1]) else { return attributed }
        attributed[proceeds].foregroundColor = theme.colors.ink
        return attributed
    }
}

#Preview {
    ZStack {
        Theme.dark.colors.page.ignoresSafeArea()
        VStack(spacing: 24) {
            SoldCard(
                line: SaleCopy.dashboardSummary(
                    SaleTotals(count: 3, proceedsCents: 240_000, realisedDeltaCents: 20_000)
                ),
                deltaLine: SaleCopy.realised(deltaCents: 20_000),
                realisedDeltaCents: 20_000
            ) {}

            SoldCard(
                line: SaleCopy.dashboardSummary(
                    SaleTotals(count: 1, proceedsCents: 120_000, realisedDeltaCents: -15_000)
                ),
                deltaLine: SaleCopy.realised(deltaCents: -15_000),
                realisedDeltaCents: -15_000
            ) {}
        }
        .padding(Theme.dark.metrics.gutter)
    }
    .environment(\.theme, .dark)
    .preferredColorScheme(.dark)
}
