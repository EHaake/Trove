import SwiftUI

/// A list screen's two sides as underlined words over one rule (`design/tokens.md`,
/// "Side tabs"). Items has Owned and Sold, Plans has Active and Completed: one
/// `init(side:select:)` each, below.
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
    let select: (Side) -> Void

    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Half of the 24 between the words. Each word answers that far to its
    /// sides, or "Sold" would be under 44 wide.
    private let reach: CGFloat = 12

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 0) { tabs }
            VStack(alignment: .leading, spacing: 0) { tabs }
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

    private var tabs: some View {
        ForEach(sides, id: \.side) { tab($0.side, $0.word) }
    }

    private func tab(_ tab: Side, _ word: String) -> some View {
        let isShowing = tab == side
        return Button {
            select(tab)
        } label: {
            Text(word)
                .font(isShowing ? theme.typography.rowTitle : theme.typography.body)
                .foregroundStyle(isShowing ? theme.colors.ink : theme.colors.muted)
                .padding(.vertical, 8)
                .frame(minHeight: TroveButtonStyle.tapHeight)
                .overlay(alignment: .bottom) {
                    theme.colors.brass
                        .frame(height: 2)
                        .scaleEffect(x: isShowing ? 1 : 0)
                        .animation(theme.metrics.motion(reduceMotion: reduceMotion), value: isShowing)
                }
                .padding(.horizontal, reach)
                .contentShape(Rectangle())
        }
        // Explicit: under the default style one tap in a list's row fires every
        // button in it.
        .buttonStyle(.plain)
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
        }
        .padding(.horizontal, Theme.dark.metrics.gutter)
    }
    .environment(\.theme, .dark)
}
