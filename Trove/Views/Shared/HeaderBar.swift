import SwiftUI

/// How far the content under a `HeaderBar` has scrolled. An object of its own
/// that only the bar reads: as state of the screen, a change would draw the
/// whole list again in the middle of a scroll.
@Observable
final class HeaderScroll {
    private(set) var isScrolled = false
    private(set) var isTitleGone = false

    /// How far the content has moved up from its resting place.
    @ObservationIgnored var distance: CGFloat = 0 { didSet { update() } }
    /// The lower edge of the page's title, from the top of the content.
    @ObservationIgnored var titleBottom: CGFloat = .infinity { didSet { update() } }

    private func update() {
        let isScrolled = distance > 0.5, isTitleGone = distance >= titleBottom
        if self.isScrolled != isScrolled { self.isScrolled = isScrolled }
        if self.isTitleGone != isTitleGone { self.isTitleGone = isTitleGone }
    }
}

/// The one pinned part of a page: its controls, solid up through the clock
/// (`025` plan §14 D5). Once the content has scrolled it has a hairline, and
/// once the page's title is under it, that title, small.
///
/// It goes in a `safeAreaInset` at the top edge.
struct HeaderBar<Leading: View, Trailing: View>: View {
    let title: String
    let scroll: HeaderScroll
    @ViewBuilder let leading: Leading
    @ViewBuilder let trailing: Trailing

    @Environment(\.theme) private var theme

    var body: some View {
        HeaderBarLayout {
            // What is drawn stands at the gutter. `SortMenu`'s area reaches out
            // from there, to the 14 the "…" has at the other side.
            HStack(spacing: 0) { leading }
                .padding(.leading, theme.metrics.gutter)
            BarTitle(text: title, scroll: scroll)
            HStack(spacing: 0) { trailing }
                .padding(.trailing, 14)
        }
        .barGround(scroll)
    }
}

/// The page's title, small, once the large one is under the bar. The item's
/// page puts it in the system's bar.
///
/// Left out where it doesn't fit at 0.8 of its size. The page's own title has
/// said it, so VoiceOver doesn't hear it again.
struct BarTitle: View {
    let text: String
    let scroll: HeaderScroll

    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ViewThatFits(in: .horizontal) {
            ForEach([1, 0.9, 0.8], id: \.self) { scale in
                Text(text)
                    .font(theme.typography.barTitle.scaled(by: scale))
                    .fixedSize()
            }
            Color.clear.frame(width: 0, height: 0)
        }
        // The system lets nothing in its own bars grow past this.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .foregroundStyle(theme.colors.ink)
        // A serif line's letters stand lower in it than the controls' do.
        .offset(y: -2)
        .opacity(scroll.isTitleGone ? 1 : 0)
        .animation(theme.metrics.motion(reduceMotion: reduceMotion), value: scroll.isTitleGone)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

extension View {
    /// What a bar stands on: solid up through the clock, with a hairline under
    /// it once the content has scrolled.
    ///
    /// - Parameter ground: the screen's own, where that isn't `page`.
    func barGround(_ scroll: HeaderScroll, on ground: Color? = nil) -> some View {
        modifier(BarGround(scroll: scroll, ground: ground))
    }
}

private struct BarGround: ViewModifier {
    let scroll: HeaderScroll
    let ground: Color?

    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .background(ground ?? theme.colors.page, ignoresSafeAreaEdges: .top)
            .overlay(alignment: .bottom) {
                theme.colors.rule
                    .frame(height: theme.metrics.hairline)
                    .offset(y: theme.metrics.hairline)
                    .opacity(scroll.isScrolled ? 1 : 0)
                    .animation(theme.metrics.motion(reduceMotion: reduceMotion), value: scroll.isScrolled)
            }
    }
}

/// The controls at the two sides, and the title in the middle of the whole bar,
/// in the room that leaves it there.
private struct HeaderBarLayout: Layout {
    /// The prototype's: 44 of controls with 2 above and below.
    private let minHeight: CGFloat = 48
    private let gap: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.replacingUnspecifiedDimensions().width
        let sizes = offers(within: width, subviews: subviews).enumerated().map { subviews[$0].sizeThatFits($1) }
        return CGSize(width: width, height: max(minHeight, sizes.map(\.height).max() ?? 0))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let offers = offers(within: bounds.width, subviews: subviews)
        subviews[0].place(at: CGPoint(x: bounds.minX, y: bounds.midY), anchor: .leading, proposal: offers[0])
        subviews[1].place(at: CGPoint(x: bounds.midX, y: bounds.midY), anchor: .center, proposal: offers[1])
        subviews[2].place(at: CGPoint(x: bounds.maxX, y: bounds.midY), anchor: .trailing, proposal: offers[2])
    }

    private func offers(within width: CGFloat, subviews: Subviews) -> [ProposedViewSize] {
        let trailing = subviews[2].sizeThatFits(.unspecified).width
        let leading = ProposedViewSize(width: max(0, width - trailing - gap), height: nil)
        let widerSide = max(subviews[0].sizeThatFits(leading).width, trailing)
        return [leading, ProposedViewSize(width: max(0, width - 2 * (widerSide + gap)), height: nil), .unspecified]
    }
}
