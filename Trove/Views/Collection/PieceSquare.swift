import SwiftData
import SwiftUI

/// Pieces as squares, two to a row of the list, or one at the accessibility text
/// sizes. Each row of squares is one of the list's own, so a long list draws only
/// what shows.
struct PieceSquares: View {
    let pieces: [CollectionLibrary.Piece]
    /// The row behind a piece, or nil once it is deleted.
    let item: (PersistentIdentifier) -> Item?
    let open: (CollectionLibrary.Piece) -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let columns = typeSize.isAccessibilitySize ? 1 : 2

        ForEach(rows(of: columns), id: \.first?.id) { row in
            HStack(alignment: .top, spacing: 18) {
                ForEach(row) { piece in
                    if let item = item(piece.id) {
                        PieceSquare(item: item) { open(piece) }
                    }
                }
                // The last one keeps to its column.
                if row.count < columns { Color.clear.frame(height: 0) }
            }
            .listRow(top: row.first?.id == pieces.first?.id ? 4 : 20)
        }
    }

    private func rows(of columns: Int) -> [[CollectionLibrary.Piece]] {
        stride(from: 0, to: pieces.count, by: columns).map { start in
            Array(pieces[start..<min(start + columns, pieces.count)])
        }
    }
}

/// One owned piece as a square: its picture over what its row says.
struct PieceSquare: View {
    let item: Item
    let open: () -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        Button(action: open) {
            VStack(alignment: .leading, spacing: 9) {
                // As wide as its column.
                Color.clear
                    .aspectRatio(4 / 3, contentMode: .fit)
                    .overlay {
                        GeometryReader { column in
                            RowThumbnail(
                                photos: item.photos ?? [],
                                drawing: .matching(categoryPath: item.categoryPath, name: item.name),
                                categoryPath: item.categoryPath, width: column.size.width
                            )
                        }
                    }
                VStack(alignment: .leading, spacing: 0) {
                    RowName(item.name)
                    KeepLine(item: item)
                    worth
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            }
            .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .accessibilityElement(children: .combine)
            // As on its row.
            .accessibilityValue(PhotoSelection.leadsWithStock(item.photos ?? [])
                ? StockPhotoCopy.badgeAccessibilityLabel : "")
        }
        // Explicit, for `SideTabs`' reason.
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var worth: some View {
        if let value = item.currentValueCents {
            Text(value.formattedAsWholeCurrency(currencyCode: item.currencyCode))
                .serif(.smallFigure)
                .foregroundStyle(theme.colors.ink)
                .oneLine()
        } else {
            Text(ValueCopy.notYetValued)
                .font(theme.typography.italic)
                .foregroundStyle(theme.colors.muted)
        }
    }
}
