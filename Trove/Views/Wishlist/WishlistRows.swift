import SwiftUI

/// The Wishlist's rows, numbered by place in the list as shown, and identified
/// by the store row. Items' owned rows with Buy for Sell (`OwnedRows`), and
/// like them given everything and never the view model, for the reason there.
struct WishlistRows: View {
    let rows: [(item: WishlistItem, trend: MarketTrend?)]
    let canReorder: Bool
    let openPage: (WishlistItem) -> Void
    let askToDelete: (WishlistItem) -> Void
    let edit: (WishlistItem) -> Void
    let buy: (WishlistItem) -> Void
    let copy: (WishlistItem) -> Void
    let move: (IndexSet, Int) -> Void
    let moveUp: (WishlistItem) -> Void
    let moveDown: (WishlistItem) -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        ForEach(Array(rows.enumerated()), id: \.element.item.persistentModelID) { index, row in
            let item = row.item
            WishlistRow(item: item, trend: row.trend, number: index + 1, isLast: index == rows.count - 1)
                // Not `.clear`: a row lifted to be moved would stand on black.
                .listRowBackground(theme.colors.page)
                .listRowSeparator(.hidden)
                .listRowInsets(theme.metrics.ruledRowInsets)
                // Opens the item, not the form, which is one step further in.
                .onTapGesture { openPage(item) }
                // Stages, never deletes: the alert commits through the view
                // model.
                .swipeActions(edge: .trailing) {
                    Button(role: .destructive) {
                        askToDelete(item)
                    } label: {
                        Label { Text(WishlistDeleteCopy.confirm) } icon: { Image("ActionDelete") }
                    }
                    // Explicit, not redundant: the root's brass .tint would
                    // override the destructive role's red.
                    .tint(theme.colors.redFill)
                }
                // Edit nearest the edge, so a full swipe edits.
                .swipeActions(edge: .leading) {
                    Button {
                        edit(item)
                    } label: {
                        Label { Text("Edit") } icon: { Image("ActionEdit") }
                    }
                    .tint(theme.colors.neutralFill)
                    // "Buy" is what fits beside a glyph. VoiceOver says the menu
                    // row's own name, so the action is announced the same way
                    // from both places (015 plan Q14).
                    Button {
                        buy(item)
                    } label: {
                        Label { Text(PurchaseCopy.swipeBuy) } icon: { Image("ActionBuy") }
                    }
                    .tint(theme.colors.brassFill)
                    .accessibilityLabel(PurchaseCopy.markAsBought)
                    Button {
                        copy(item)
                    } label: {
                        Label { Text("Copy") } icon: { Image("ActionDuplicate") }
                    }
                    .tint(theme.colors.neutralFill)
                }
                // VoiceOver's route into reordering, gated on `canReorder`
                // alone and never on the row's position: this block must not
                // change while a drag settles (T029b). The ends of the list are
                // handled inside `moveUp` and `moveDown`.
                .accessibilityActions {
                    if canReorder {
                        Button("Move up") { moveUp(item) }
                        Button("Move down") { moveDown(item) }
                    }
                }
        }
        // `nil` detaches the gesture, so reordering is hidden, not just
        // disabled, wherever it would mean nothing.
        .onMove(perform: canReorder ? move : nil)
    }
}
