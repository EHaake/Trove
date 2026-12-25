import SwiftUI

/// The photo slot a list row reserves: the first photo, or a drawing of the
/// kind of thing it is.
///
/// The same size either way, so a list has one left edge to read down.
///
/// Shared by the rows of Items, the Wishlist and Plans so they can't drift.
struct RowThumbnail: View {
    let photos: [Photo]
    let drawing: GearDrawing
    /// Fades the drawing. A photo is never dimmed.
    var isSold = false
    /// Puts the drawing in an outline. A photo has none.
    var isWanted = false

    @Environment(\.theme) private var theme

    /// The first photo in the user's own order, not whichever one the
    /// relationship happens to hand back — SwiftData guarantees no ordering,
    /// so reading `photos.first` directly would let a row's thumbnail change
    /// between launches.
    private var first: Photo? { PhotoSelection.inDisplayOrder(photos).first }

    var body: some View {
        Group {
            if let first, let image = Image(imageData: first.imageData) {
                image.resizable().scaledToFill()
            } else {
                GearDrawingView(
                    drawing: drawing, size: theme.metrics.thumbnailSize.width, isSold: isSold,
                    wantedRadius: isWanted ? theme.metrics.thumbnailRadius : nil
                )
            }
        }
        .frame(width: theme.metrics.thumbnailSize.width, height: theme.metrics.thumbnailSize.height)
        .clipShape(RoundedRectangle(cornerRadius: theme.metrics.thumbnailRadius))
        // The stock mark rides the row only when the leading photo — the one
        // shown above — is a fetched stock image (spec criterion 3). An owned
        // photo leading turns it off, even if a stock photo trails.
        .overlay(alignment: .topLeading) {
            if PhotoSelection.leadsWithStock(photos) {
                StockPhotoBadge(style: .mark)
                    .padding(4)
            }
        }
    }
}

#Preview {
    ZStack {
        Theme.dark.colors.page.ignoresSafeArea()
        HStack(spacing: Theme.dark.metrics.rowGap) {
            RowThumbnail(photos: [], drawing: .range)
            RowThumbnail(photos: [], drawing: .range, isSold: true)
            RowThumbnail(photos: [], drawing: .range, isWanted: true)
        }
    }
    .environment(\.theme, .dark)
}
