import SwiftUI

/// The list of a tab: Items, the Wishlist or Plans (`025` plan §14 D5). A line of
/// small caps, the title and the controls, then the rows, or what stands there
/// when there are none. A `List` for its swipe actions and its drag reordering,
/// with everything it draws itself switched off.
///
/// One list holds the header with the rows, or with the empty state, so the
/// search field is the same view, and keeps the keyboard, when a search stops
/// matching. Only the bar stays put, which the screen puts over this.
struct TabList<Meta: View, Controls: View, Empty: View, Rows: View>: View {
    private let tab: AppRouter.Tab
    private let title: String
    private let scroll: HeaderScroll
    private let hasAddButton: Bool
    private let meta: Meta
    private let controls: Controls
    private let empty: Empty?
    private let rows: Rows

    /// What the empty state needs to stand in the middle of the room under the
    /// header.
    @State private var listHeight: CGFloat = 0
    @State private var headerHeight: CGFloat = 0

    @Environment(\.theme) private var theme

    /// All of it is built here, in the screen's own body. A closure kept for
    /// later would read the view model from inside the list (`OwnedRows`).
    init(
        _ title: String, tab: AppRouter.Tab, scroll: HeaderScroll, hasAddButton: Bool = true,
        @ViewBuilder meta: () -> Meta,
        @ViewBuilder controls: () -> Controls,
        @ViewBuilder empty: () -> Empty?,
        @ViewBuilder rows: () -> Rows
    ) {
        self.title = title
        self.tab = tab
        self.scroll = scroll
        self.hasAddButton = hasAddButton
        self.meta = meta()
        self.controls = controls()
        self.empty = empty()
        self.rows = rows()
    }

    var body: some View {
        List {
            bareRow(header)
                .id(TabListHeader.id)
            if let empty {
                bareRow(centered(empty))
            }
            rows
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        // An empty state brings a part of it as its own foot.
        .contentMargins(
            .bottom, empty == nil ? foot : foot - theme.metrics.emptyStateFoot,
            for: .scrollContent
        )
        // The bar is solid, and has its own hairline.
        .scrollEdgeEffectHidden(true, for: .top)
        .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y + $0.contentInsets.top } action: { _, distance in
            scroll.distance = distance
        }
        .onGeometryChange(for: CGFloat.self, of: \.size.height) { listHeight = $0 }
        // No `\.editMode` here, deliberately. An interim build wired it to
        // `canReorder`, which put drag handles on every row and silenced the
        // swipe actions whenever Custom was active — spec.md's reorder flow
        // records why that left: Custom only *allows* the long-press drag.
        // VoiceOver reorders through the rows' named actions instead.
        .returnsToTop(on: tab, to: TabListHeader.id)
    }

    /// What the list ends with, so the last row can scroll clear of the +
    /// button. `001` had no margin here, on purpose, when the button hid the
    /// keep dial. Now a row's money sits there (025 Q11). It is the button, its
    /// distance from the tab bar, and a little air. On a tab without the button
    /// it is what clears the fade.
    private var foot: CGFloat {
        hasAddButton ? AddButton.size + theme.metrics.addButtonBottom + 12 : TabBarFade.contentEnd
    }

    /// Scrolls with the rows. The controls bring their own margins, since the
    /// chips reach the screen's edges.
    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                meta
                    .frame(minHeight: 14)
                    .padding(.top, 4)
                PageTitle(title)
                    .padding(.top, 8)
                    .onGeometryChange(for: CGFloat.self) { $0.frame(in: .named(TabListHeader.id)).maxY } action: {
                        scroll.titleBottom = $0
                    }
            }
            .padding(.horizontal, theme.metrics.gutter)

            controls
        }
        .coordinateSpace(.named(TabListHeader.id))
        .onGeometryChange(for: CGFloat.self, of: \.size.height) { headerHeight = $0 }
    }

    /// The header or the empty state as a row of the list: edge to edge, and
    /// nothing of the list's own.
    private func bareRow(_ content: some View) -> some View {
        content
            .listRowBackground(theme.colors.page)
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets())
    }

    /// In the middle of what the header leaves, up to the tab bar or the
    /// keyboard, and as tall as it is where that is too little. The space above
    /// matches the list's own under it.
    private func centered(_ emptyState: some View) -> some View {
        let margin = foot - theme.metrics.emptyStateFoot
        return emptyState
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, margin)
            .frame(minHeight: max(0, listHeight - headerHeight - margin))
    }
}

/// The row a `TabList` starts with, for a screen that scrolls to it.
enum TabListHeader {
    static let id = "header"
}
