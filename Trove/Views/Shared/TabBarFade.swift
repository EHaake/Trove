import SwiftUI

extension View {
    /// Fades what scrolls to the page before it reaches the tab bar (`025` plan
    /// §14 D10). It goes under the + button, on every scrolling screen above the
    /// tab bar and on no sheet. What scrolls ends `TabBarFade.contentEnd` above
    /// the bar at least, clear of it.
    func tabBarFade() -> some View {
        modifier(TabBarFade())
    }
}

struct TabBarFade: ViewModifier {
    static let contentEnd: CGFloat = 48

    /// Where it begins, above the bar's top, and where it is solid, below it.
    private static let start: CGFloat = 45
    private static let solid: CGFloat = 23

    @Environment(\.theme) private var theme

    func body(content: Content) -> some View {
        content.overlay {
            GeometryReader { proxy in
                let bar = proxy.safeAreaInsets.bottom
                LinearGradient(
                    stops: [
                        .init(color: theme.colors.page.opacity(0), location: 0),
                        .init(color: theme.colors.page, location: (Self.start + Self.solid) / (Self.start + bar)),
                    ],
                    startPoint: .top, endPoint: .bottom
                )
                .frame(height: Self.start + bar)
                .frame(maxHeight: .infinity, alignment: .bottom)
                .offset(y: bar)
            }
            // The keyboard covers the bar, and nothing needs to fade above it.
            .ignoresSafeArea(.keyboard, edges: .bottom)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}
