import SwiftUI

/// A few choices as underlined words over one rule (`design/tokens.md`, "Side
/// tabs"): a screen's two sides, or the chart's period. Items has Owned and Sold,
/// Plans has Active and Completed: one `init(side:select:)` each, below.
///
/// It never writes the side. A tap asks `select`, and the screen's `show(_:)`
/// decides what that means.
///
/// The selected trait is how VoiceOver says which side is showing, and how a UI
/// test reads it.
struct SideTabs<Side: Hashable>: View {
    let side: Side
    let sides: [(side: Side, word: String)]
    let accessibilityLabel: String
    let identifier: String
    /// The smaller words that choose how something is shown.
    var isSmall = false
    /// Shares the whole width out in equal parts, and leaves the underline 22%
    /// in from each side of its part.
    var isEven = false
    /// What VoiceOver says for a word that is short for something.
    var spoken: ((Side) -> String)?
    let select: (Side) -> Void

    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Half of the 24 between the words. Each word answers that far to its
    /// sides, or "Sold" would be under 44 wide.
    private var reach: CGFloat { isEven ? 0 : 12 }

    private var height: CGFloat { isSmall ? 40 : TroveButtonStyle.tapHeight }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 0) { tabs(isEven: isEven) }
            VStack(alignment: .leading, spacing: 0) { tabs(isEven: false) }
        }
        .padding(.horizontal, -reach)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(alignment: .bottom) {
            theme.colors.rule.frame(height: theme.metrics.hairline)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityIdentifier(identifier)
    }

    private func tabs(isEven: Bool) -> some View {
        ForEach(sides, id: \.side) { tab($0.side, $0.word, isEven: isEven) }
    }

    private func font(isShowing: Bool) -> Font {
        if isSmall { return isShowing ? theme.typography.buttonSmall : theme.typography.bodySmall }
        return isShowing ? theme.typography.rowTitle : theme.typography.body
    }

    private func tab(_ tab: Side, _ word: String, isEven: Bool) -> some View {
        let isShowing = tab == side
        return Button {
            select(tab)
        } label: {
            Text(word)
                .font(font(isShowing: isShowing))
                .foregroundStyle(isShowing ? theme.colors.ink : theme.colors.muted)
                .padding(.vertical, 8)
                .frame(maxWidth: isEven ? .infinity : nil, minHeight: height)
                .overlay(alignment: .bottom) {
                    theme.colors.brass
                        .frame(height: 2)
                        .scaleEffect(x: isShowing ? (isEven ? 0.56 : 1) : 0)
                        .animation(theme.metrics.motion(reduceMotion: reduceMotion), value: isShowing)
                }
                .padding(.horizontal, reach)
                .tapReach(pastHeight: height)
        }
        // Explicit: under the default style one tap in a list's row fires every
        // button in it.
        .buttonStyle(.plain)
        .accessibilityLabel(spoken?(tab) ?? word)
        // Voice Control still answers to the word it shows.
        .accessibilityInputLabels([word] + (spoken.map { [$0(tab)] } ?? []))
        .accessibilityAddTraits(isShowing ? [.isButton, .isSelected] : .isButton)
    }
}

extension SideTabs where Side == ItemListViewModel.Side {
    init(side: Side, select: @escaping (Side) -> Void) {
        self.init(
            side: side,
            sides: [(.owned, SaleCopy.owned), (.sold, SaleCopy.sold)],
            accessibilityLabel: "Owned or sold",
            identifier: "items.sideSwitch",
            select: select
        )
    }
}

extension SideTabs where Side == PlansViewModel.Side {
    init(side: Side, select: @escaping (Side) -> Void) {
        self.init(
            side: side,
            sides: [(.active, SellPlanCopy.active), (.completed, SellPlanCopy.completed)],
            accessibilityLabel: SellPlanCopy.sideSwitchLabel,
            identifier: "plans.sideSwitch",
            select: select
        )
    }
}

#Preview {
    ZStack {
        Theme.dark.colors.page.ignoresSafeArea()
        VStack(spacing: 24) {
            SideTabs(side: ItemListViewModel.Side.owned, select: { _ in })
            SideTabs(side: PlansViewModel.Side.completed, select: { _ in })
            SideTabs(
                side: ChartPeriod.threeYears, sides: ChartPeriod.allCases.map { ($0, $0.rawValue) },
                accessibilityLabel: "", identifier: "", isSmall: true, isEven: true, select: { _ in }
            )
        }
        .padding(.horizontal, Theme.dark.metrics.gutter)
    }
    .environment(\.theme, .dark)
}
