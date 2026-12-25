import SwiftUI

/// The Owned side's rows (`025` plan §14 D12), numbered by place in the list as
/// shown, and identified by the store row: two items can share an id (`021`).
///
/// It is given everything, and never the view model. A row that reads
/// `viewModel.items` itself is redrawn on its own when a drag changes them,
/// ahead of the list, which then moves the rows a second time and leaves them
/// in the wrong order (measured at `025` T011). No test shows it any more.
struct OwnedRows: View {
    let rows: [(item: Item, trend: MarketTrend?)]
    let canReorder: Bool
    let openPage: (Item) -> Void
    let askToDelete: (Item) -> Void
    let edit: (Item) -> Void
    let sell: (Item) -> Void
    let copy: (Item) -> Void
    let move: (IndexSet, Int) -> Void
    let moveUp: (Item) -> Void
    let moveDown: (Item) -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        ForEach(Array(rows.enumerated()), id: \.element.item.persistentModelID) { index, row in
            let item = row.item
            ItemRow(item: item, trend: row.trend, number: index + 1, isLast: index == rows.count - 1)
                // The screen's own background, not `.clear`, and not
                // decoration: at rest they're pixel-identical (the screen
                // shows through either way), but the reorder lift
                // snapshots the row *with* this background. Clear-backed,
                // UIKit substitutes an opaque black plateau behind the
                // snapshot and the row floats as an edge-to-edge black
                // slab. Verified on film both ways (2026-08-30).
                .listRowBackground(theme.colors.page)
                .listRowSeparator(.hidden)
                .listRowInsets(theme.metrics.ruledRowInsets)
                // Tap-gesture navigation, same as the wishlist: inside a
                // List a `NavigationLink` row brings its own styling, and
                // the row is already the whole tap target.
                .onTapGesture { openPage(item) }
                // Stages, never deletes — the alert commits through the
                // view model (T015). A full swipe triggers the same
                // staging, so the farthest gesture still can't skip the
                // consequence line.
                .swipeActions(edge: .trailing) {
                    Button(role: .destructive) {
                        askToDelete(item)
                    } label: {
                        // Design's own glyphs (T036), not SF Symbols —
                        // template-rendered from `design/icons/`.
                        Label { Text(ItemDeleteCopy.confirm) } icon: { Image("ActionDelete") }
                    }
                    // Explicit, not redundant: ContentView's brass .tint
                    // cascades into swipe buttons and overrides the
                    // destructive role's default red. Every swipe action
                    // must color itself from tokens.md's "Swipe-action
                    // rows" table for the same reason — red stays the
                    // one consequential color on a swiped-open row.
                    .tint(theme.colors.redFill)
                }
                // Edit nearest the edge, Copy second — the design mock's
                // order, and Edit is what a full swipe triggers. Neutral
                // tints per tokens.md, so red keeps the only
                // consequential color on a swiped-open row.
                .swipeActions(edge: .leading) {
                    Button {
                        edit(item)
                    } label: {
                        Label { Text("Edit") } icon: { Image("ActionEdit") }
                    }
                    .tint(theme.colors.neutralFill)
                    // 014 criterion 1: Mark as sold… between Edit and
                    // Copy, so Edit stays nearest the edge and a full
                    // swipe still edits (spec Decision 2). "Sell" is the
                    // visible word — "Mark as sold" doesn't fit the 76 pt
                    // action beside a glyph — and `markAsSold`, the menu
                    // row's own name, is what VoiceOver says, so the same
                    // action is announced the same way from both places
                    // (criterion 12). The brass swipe fill, which its
                    // white glyph reads on in both modes: not red, which stays
                    // the only consequential colour on a swiped-open row,
                    // and not a third neutral, which would leave three grey
                    // buttons with no legible middle.
                    Button {
                        sell(item)
                    } label: {
                        Label { Text(SaleCopy.swipeSell) } icon: { Image("ActionSell") }
                    }
                    .tint(theme.colors.brassFill)
                    .accessibilityLabel(SaleCopy.markAsSold)
                    // "Copy" on screen, "Duplicate" in code — Design's
                    // chosen string, per plan.md's Resolved decisions
                    // (the refreshed export's DUPLICATE is outdated
                    // text, confirmed at the Phase 7 review).
                    Button {
                        copy(item)
                    } label: {
                        Label { Text("Copy") } icon: { Image("ActionDuplicate") }
                    }
                    .tint(theme.colors.neutralFill)
                }
                // VoiceOver's route into reordering. The drag gesture
                // below has no accessible equivalent of its own, and the
                // edit mode that natively carries Move Up/Move Down left
                // at T028a — these named actions are what keeps spec.md's
                // "reordering is VoiceOver-reachable on both lists"
                // criterion true, invisibly. Gated on `canReorder` alone,
                // never on the row's position: an earlier position-aware
                // version changed this block's structure while a drag
                // settled, and the List answered by painting the
                // pre-drag order over the committed move (T029b's
                // bisect pinned it). The ends of the list are handled
                // inside `moveUp`/`moveDown`, which no-op there.
                .accessibilityActions {
                    if canReorder {
                        Button("Move up") { moveUp(item) }
                        Button("Move down") { moveDown(item) }
                    }
                }
        }
        // Attached only while Custom is the active, unnarrowed view —
        // `nil` detaches the gesture entirely, so reordering is hidden,
        // not just disabled, everywhere it wouldn't be meaningful (T027).
        // The view model's own guard stays as the second line of defense.
        .onMove(perform: canReorder ? move : nil)
    }
}
