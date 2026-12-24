import SwiftUI

/// The Overview's Sell plans section (`009` plan §12), in `SoldCard`'s shape:
/// how many plans are active, and the arrow that says the whole section is a way
/// through to the Plans tab's Active side.
///
/// Only composed when there is something to count — the caller gates it on
/// `DashboardViewModel.showsPlansCard` inside the screen's non-empty branch
/// (spec Decision 12), so this view never draws a zero. The line arrives
/// already made by the view model out of `SellPlanCopy`.
///
/// One element to VoiceOver, with one hint.
struct PlansCard: View {
    /// "2 active sell plans" — `DashboardViewModel.plansLine`.
    let line: String
    let action: () -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        Button(action: action) {
            DetailSection(title: SellPlanCopy.cardHeader) {
                Text(line)
                    .font(theme.typography.rowTitle)
                    .foregroundStyle(theme.colors.ink)
            } aside: {
                OnwardArrow()
            }
            // With no ground, only the words would take a tap (009 T014a).
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint(SellPlanCopy.cardHint)
        .accessibilityIdentifier("dashboard.plansCard")
    }
}

#Preview {
    ZStack {
        Theme.dark.colors.page.ignoresSafeArea()
        VStack(spacing: 24) {
            PlansCard(line: SellPlanCopy.activeCount(1)) {}
            PlansCard(line: SellPlanCopy.activeCount(3)) {}
        }
        .padding(Theme.dark.metrics.gutter)
    }
    .environment(\.theme, .dark)
    .preferredColorScheme(.dark)
}
