import SwiftUI

/// The app's tab bar: three words, the chosen one on pale brass (`025` plan §14
/// D14), and + beside them. iOS gives no way to color the chosen shape in the
/// system's bar, so that one is hidden and this stands in its place.
struct WordTabBar: View {
    static let height: CGFloat = 56
    /// Above the screen's bottom edge, which puts the bar's top where the
    /// system's was.
    static let bottom: CGFloat = 27
    /// What the bar takes from the bottom of every screen.
    static let room = height + bottom

    @Environment(AppRouter.self) private var router
    @Environment(\.theme) private var theme
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 10) {
            // On a narrow phone the words stand closer. They never get smaller.
            ViewThatFits(in: .horizontal) {
                words(padding: 17)
                words(padding: 14)
                words(padding: 11)
            }
            .padding(5)
            .background(theme.colors.raise, in: .capsule)
            .overlay { Capsule().strokeBorder(theme.colors.rule, lineWidth: 1) }
            .accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isTabBar)
            .accessibilityLabel("Tab Bar")

            // Not a tab, so it stands outside that container.
            AddButton(label: Self.addLabel(on: router.selectedTab), action: router.add)
        }
        .shadow(color: .black.opacity(colorScheme == .dark ? 0.36 : 0.1), radius: 14, y: 10)
        .padding(.horizontal, 16)
    }

    private func words(padding: CGFloat) -> some View {
        HStack(spacing: 0) {
            ForEach(AppRouter.Tab.allCases, id: \.self) { tab in
                let name = Self.name(of: tab), isChosen = router.selectedTab == tab
                Button {
                    router.tapTab(tab)
                } label: {
                    // One size at every text size, as in the system's bar. The
                    // large-content viewer shows it bigger.
                    Text(name)
                        .font(.custom(FontFace.sansMedium.rawValue, fixedSize: 14.5))
                        .foregroundStyle(isChosen ? theme.colors.onTint : theme.colors.ink)
                        .fixedSize()
                        .padding(.horizontal, padding)
                        .frame(height: Self.height - 10)
                        .background(theme.colors.tint.opacity(isChosen ? 1 : 0), in: .capsule)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isChosen ? .isSelected : [])
                .accessibilityShowsLargeContentViewer { Text(name) }
            }
        }
        .animation(theme.metrics.motion(reduceMotion: reduceMotion), value: router.selectedTab)
    }

    private static func name(of tab: AppRouter.Tab) -> String {
        switch tab {
        case .collection: CollectionCopy.title
        case .wishlist: "Wishlist"
        case .plans: SellPlanCopy.tab
        }
    }

    private static func addLabel(on tab: AppRouter.Tab) -> String {
        switch tab {
        case .collection: CollectionCopy.addPiece
        case .wishlist: SellPlanCopy.addWish
        case .plans: SellPlanCopy.startPlan
        }
    }
}

// MARK: - What the screens above the bar need

extension View {
    /// Room for the bar at the foot of a tab's first screen. A pushed screen gets
    /// it from `tabDestination`: an inset around the stack doesn't reach either.
    func roomForTabBar() -> some View {
        // Read as it lays out. Kept in state, it would be wrong for one frame,
        // and the fade would jump.
        GeometryReader { proxy in
            // None above the keyboard, which covers the bar.
            safeAreaPadding(.bottom, max(0, WordTabBar.room - proxy.safeAreaInsets.bottom))
        }
    }

    /// `navigationDestination(for:)`, with room for the bar. Every push inside a
    /// tab goes through this or the one below.
    ///
    /// The page takes its value's identity. Without it, a value put in another's
    /// place, as + does over an open piece, shows the old page.
    func tabDestination<Value: Hashable>(
        for value: Value.Type, @ViewBuilder destination: @escaping (Value) -> some View
    ) -> some View {
        navigationDestination(for: value) { destination($0).roomForTabBar().id($0) }
    }

    /// `navigationDestination(item:)`, with room for the bar.
    func tabDestination<Item: Hashable>(
        item: Binding<Item?>, @ViewBuilder destination: @escaping (Item) -> some View
    ) -> some View {
        navigationDestination(item: item) { destination($0).roomForTabBar().id($0) }
    }

    /// Scrolls to the view whose id is `top` when `tab` is tapped again at its
    /// first screen.
    func returnsToTop(on tab: AppRouter.Tab, to top: (some Hashable)?) -> some View {
        modifier(ReturnsToTop(tab: tab, top: top))
    }
}

private struct ReturnsToTop<ID: Hashable>: ViewModifier {
    let tab: AppRouter.Tab
    let top: ID?

    @Environment(AppRouter.self) private var router
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        ScrollViewReader { proxy in
            content.onChange(of: router.topRequests[tab]) {
                // Unwrapped, since an optional id matches no row.
                guard let top else { return }
                withAnimation(theme.metrics.motion(reduceMotion: reduceMotion)) { proxy.scrollTo(top, anchor: .top) }
            }
        }
    }
}
