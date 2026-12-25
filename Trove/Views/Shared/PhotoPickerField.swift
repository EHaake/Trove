import PhotosUI
import SwiftUI

/// Multi-photo selection from the user's own library: a strip of tiles, then
/// the one that adds more (`025` plan §14 D8).
///
/// This field only ever *adds* device photos — every `Photo` it makes is
/// `.device`. An item may already hold a fetched stock photo (spec 005), and
/// adding a device photo to such an item asks the person whether to replace the
/// stock photo or keep both (Decision 4a); the field never fetches a stock
/// photo itself — that is the separate Find a photo… sheet the host presents.
///
/// It stands a gutter in from the screen's edges, which its tiles reach.
struct PhotoPickerField: View {
    /// Nil where the strip leads the form and needs no name.
    var label: String? = "Photos"
    @Binding var photos: [Photo]
    /// What stands in for a photo, where there is none or it can't be read.
    let drawing: GearDrawing
    /// The drawing's tint is this category's.
    let categoryPath: String

    @Environment(\.theme) private var theme
    @State private var pickerItems: [PhotosPickerItem] = []
    @State private var isLoading = false
    @State private var unreadableCount = 0
    /// The picked device bytes held while the replace/keep prompt is up, since
    /// the alert's buttons decide what to do with them (Decision 4a).
    @State private var pendingDeviceData: [Data] = []
    @State private var isPromptingReplaceKeep = false

    /// So wide that the second tile starts where the item form's values do.
    static let tileSize = CGSize(width: 118, height: 88.5)

    private var orderedPhotos: [Photo] { PhotoSelection.inDisplayOrder(photos) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let label {
                HStack {
                    Text(label).eyebrow()
                    Spacer()
                    if !photos.isEmpty {
                        Text("\(photos.count)").eyebrow()
                    }
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: RemovePhotoButton.tileGap) {
                    if photos.isEmpty {
                        tile { drawn }
                    }
                    ForEach(orderedPhotos, id: \.id, content: thumbnail)
                    AddPhotoButton(selection: $pickerItems)
                        .accessibilityLabel(photos.isEmpty ? "Add photos" : "Add more photos")
                }
                // A scroll view catches no tap outside its frame, so that holds
                // the remove buttons, which sit proud of the tiles, and the
                // form's margins.
                .padding(.top, RemovePhotoButton.overhang)
                .padding(.horizontal, theme.metrics.gutter)
            }
            .padding(.top, -RemovePhotoButton.overhang)
            .padding(.horizontal, -theme.metrics.gutter)

            statusLine
        }
        .onChange(of: pickerItems) { _, items in
            Task { await load(items) }
        }
        // Adding a device photo to an item that already holds a stock photo
        // asks first (Decision 4a). SwiftUI shows a two-button alert's title as
        // its message, and the spec pins only the question, so no separate
        // message is drawn. The spec pins two choices, but SwiftUI adds a
        // Cancel of its own whenever a `.destructive` button is present, so
        // the alert shows three (as the device pass saw): Keep both, Replace,
        // Cancel. Cancel runs neither closure — nothing is added, and the
        // pending device bytes are dropped, since only these two buttons ever
        // read them and the next pick overwrites them. Keep both leads with
        // the owned photo; Replace is destructive.
        .alert(
            StockPhotoCopy.replaceKeepMessage,
            isPresented: $isPromptingReplaceKeep
        ) {
            Button(StockPhotoCopy.keepBoth) {
                photos = PhotoSelection.addingKeepingStock(pendingDeviceData, to: photos)
                pendingDeviceData = []
            }
            Button(StockPhotoCopy.replace, role: .destructive) {
                photos = PhotoSelection.addingReplacingStock(pendingDeviceData, to: photos)
                pendingDeviceData = []
            }
        }
    }

    @ViewBuilder
    private var statusLine: some View {
        if isLoading {
            Text("Adding photos…")
                .font(theme.typography.note)
                .foregroundStyle(theme.colors.muted)
        } else if unreadableCount > 0 {
            Text(unreadableCount == 1
                 ? "One photo couldn't be read."
                 : "\(unreadableCount) photos couldn't be read.")
                .font(theme.typography.note)
                .foregroundStyle(theme.colors.red)
        }
    }

    private func thumbnail(_ photo: Photo) -> some View {
        ZStack(alignment: .topTrailing) {
            tile {
                if let image = Image(imageData: photo.imageData) {
                    image
                        .resizable()
                        .scaledToFill()
                } else {
                    // A photo whose data won't decode still occupies its slot,
                    // so the strip doesn't silently renumber around it.
                    drawn
                }
            }

            RemovePhotoButton { photos = PhotoSelection.removing(photo, from: photos) }
                .offset(x: RemovePhotoButton.tileGap, y: -RemovePhotoButton.overhang)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Photo \(photo.sortOrder + 1) of \(photos.count)")
    }

    private func tile(@ViewBuilder content: () -> some View) -> some View {
        content()
            .frame(width: Self.tileSize.width, height: Self.tileSize.height)
            .clipShape(RoundedRectangle(cornerRadius: theme.metrics.thumbnailRadius))
    }

    private var drawn: some View {
        GearDrawingView(drawing: drawing, categoryPath: categoryPath, size: Self.tileSize.width)
    }

    /// Each picker session adds to what's already there, rather than replacing
    /// it — `pickerItems` is cleared afterwards so the next session starts
    /// fresh instead of re-importing everything.
    private func load(_ items: [PhotosPickerItem]) async {
        guard !items.isEmpty else { return }

        isLoading = true
        defer { isLoading = false }

        var loaded: [Data] = []
        for item in items {
            if let data = try? await item.loadTransferable(type: Data.self) {
                loaded.append(data)
            }
        }

        unreadableCount = items.count - loaded.count
        if PhotoSelection.shouldPromptReplaceOrKeep(addingCount: loaded.count, to: photos) {
            // A stock photo is present: hold the bytes and ask whether to
            // replace it or keep both (Decision 4a) rather than appending.
            pendingDeviceData = loaded
            isPromptingReplaceKeep = true
        } else if !loaded.isEmpty {
            photos = PhotoSelection.appending(loaded, to: photos)
        }
        pickerItems = []
    }
}

/// The outlined tile that opens the photo library. It grows with its words.
struct AddPhotoButton: View {
    @Binding var selection: [PhotosPickerItem]

    @Environment(\.theme) private var theme
    @ScaledMetric(relativeTo: .footnote) private var iconSize: CGFloat = 22

    var body: some View {
        // `PhotosPicker`'s label is `@Sendable`, so what it draws with is read
        // here, on the main actor.
        let theme = theme, iconSize = iconSize

        PhotosPicker(selection: $selection, selectionBehavior: .ordered, matching: .images, photoLibrary: .shared()) {
            VStack(spacing: 3) {
                Image(systemName: "camera")
                    .font(.system(size: iconSize * 0.64, weight: .medium))
                    .frame(height: iconSize)
                    .opacity(0.72)
                Text("Add photo")
                    .font(theme.typography.buttonSmall)
            }
            .foregroundStyle(theme.colors.brass)
            // The words look low in the middle of the tile.
            .padding(EdgeInsets(top: 12, leading: 12, bottom: 14, trailing: 12))
            .frame(minWidth: PhotoPickerField.tileSize.width, minHeight: PhotoPickerField.tileSize.height)
            .overlay {
                RoundedRectangle(cornerRadius: theme.metrics.thumbnailRadius)
                    .strokeBorder(theme.colors.rule, lineWidth: theme.metrics.hairline)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// The × on a photo's corner: 18 pt drawn, 44 to a tap.
///
/// The rest of its area lies over the photo, which nothing else answers a tap
/// on, and ends where the next tile starts.
struct RemovePhotoButton: View {
    /// Between two tiles.
    static let tileGap: CGFloat = 10
    /// How far the circle rises above the photo, and past its trailing edge.
    static let overhang: CGFloat = 6

    let action: () -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(theme.colors.ink)
                .frame(width: 18, height: 18)
                .background(Circle().fill(theme.colors.page))
                .overlay(
                    Circle().strokeBorder(theme.colors.rule, lineWidth: theme.metrics.hairline)
                )
                .padding(.trailing, Self.tileGap - Self.overhang)
                .frame(width: TroveButtonStyle.tapHeight, height: TroveButtonStyle.tapHeight, alignment: .topTrailing)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Remove photo")
    }
}

#Preview {
    @Previewable @State var photos: [Photo] = []

    return ZStack {
        Theme.dark.colors.page.ignoresSafeArea()
        PhotoPickerField(photos: $photos, drawing: .slr, categoryPath: "Photography")
            .padding(Theme.dark.metrics.gutter)
    }
    .environment(\.theme, .dark)
}
