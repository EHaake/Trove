import SwiftUI

/// The Sold side's rows, given everything as `OwnedRows` is: the same `List`
/// chrome and the same delete staging, and nothing else (plan §4, P16). No
/// leading swipe — there is no Edit or Copy for a sale on this screen, both of
/// which live on the item's own page — and no `onMove`, because Sold-side order
/// is the sale dates', not the person's.
struct SoldRows: View {
    let items: [Item]
    let openPage: (Item) -> Void
    let askToDelete: (Item) -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        // Keyed on the store row, not the Trove ID: two sold items can
        // share an id, and SwiftUI draws the first one's content in every
        // row that repeats it (`021` plan §1).
        ForEach(Array(items.enumerated()), id: \.element.persistentModelID) { index, item in
            SoldItemRow(item: item, number: index + 1, isLast: index == items.count - 1)
                .listRowBackground(theme.colors.page)
                .listRowSeparator(.hidden)
                .listRowInsets(theme.metrics.ruledRowInsets)
                // The sold item's page is the same page, read-only (T014).
                .onTapGesture { openPage(item) }
                // Stages into the same alert the Owned side stages into,
                // which says what a sold item's deletion costs through
                // `ItemDeleteCopy.message(isSold:)`.
                .swipeActions(edge: .trailing) {
                    Button(role: .destructive) {
                        askToDelete(item)
                    } label: {
                        Label { Text(ItemDeleteCopy.confirm) } icon: { Image("ActionDelete") }
                    }
                    .tint(theme.colors.redFill)
                }
        }
    }
}
