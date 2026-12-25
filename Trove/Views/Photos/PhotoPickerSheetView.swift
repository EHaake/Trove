import SwiftUI

/// The stock-photo candidate picker — the second phase of the sheet (spec 005
/// criterion 2, plan §6), in the shape `SearchSheet` gives it. The search starts
/// with the item's name.
///
/// Candidate thumbnails are drawn by `AsyncImage`, straight from Wikimedia's
/// URL through the OS's shared URL cache — transport, never app storage, and
/// the one place in `Trove/Views/Photos` that fetches an image over the
/// network. The whole cell is the tap target; picking it downloads the
/// storage-size image.
///
/// Every word comes from `StockPhotoCopy`; this file contains no string
/// literal with a space in it. The host `.sheet` (T009/T010) applies the
/// detents.
struct PhotoPickerSheetView: View {
    @State private var viewModel: PhotoFetchViewModel
    private let store: (StockPhotoDownload) -> Void
    private let cancel: () -> Void

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize

    /// The view model is made by the host screen, so the seed and the service
    /// both come from there. Held in `@State`, so the sheet's body being
    /// re-evaluated doesn't throw away a search in flight.
    ///
    /// The download runs inside the sheet's own view model (so `isDownloading`
    /// drives the spinner here); the resulting bytes are handed to the host's
    /// `store` to persist. A failed download hands back nothing and stores
    /// nothing (spec criterion 7).
    init(
        viewModel: PhotoFetchViewModel,
        store: @escaping (StockPhotoDownload) -> Void,
        cancel: @escaping () -> Void
    ) {
        _viewModel = State(initialValue: viewModel)
        self.store = store
        self.cancel = cancel
    }

    var body: some View {
        SearchSheet(
            title: StockPhotoCopy.pickerTitle,
            placeholder: StockPhotoCopy.searchPlaceholder,
            identifier: "stockphoto.search",
            query: $viewModel.query,
            status: viewModel.phase == .searching ? StockPhotoCopy.searching : nil,
            emptyState: emptyState,
            search: viewModel.search,
            cancelLabel: StockPhotoCopy.cancel,
            cancel: cancel
        ) {
            if case .results(let candidates) = viewModel.phase {
                grid(candidates)
            }
        }
        // Over the sheet and not the grid, whose middle can be out of sight.
        .overlay {
            if viewModel.isDownloading {
                ProgressView()
                    .controlSize(.large)
                    .tint(theme.colors.brass)
            }
        }
    }

    private var emptyState: EmptyStateView? {
        let headline: String? = switch viewModel.phase {
        case .empty: StockPhotoCopy.emptyState
        case .failed: StockPhotoCopy.failure
        case .idle, .searching, .results: nil
        }
        return headline.map {
            EmptyStateView(
                mark: .system("magnifyingglass"), headline: $0,
                action: .init(label: StockPhotoCopy.searchAgain) { Task { await viewModel.search() } }
            )
        }
    }

    /// Two columns, and one where the credit's words would break in half. Faint
    /// while a pick is being fetched.
    private func grid(_ candidates: [StockPhotoCandidate]) -> some View {
        let column = GridItem(.flexible(), spacing: 18, alignment: .top)
        return LazyVGrid(
            columns: Array(repeating: column, count: typeSize.isAccessibilitySize ? 1 : 2), alignment: .leading, spacing: 20
        ) {
            ForEach(candidates) { cell($0) }
        }
        .padding(.top, 4)
        .opacity(viewModel.isDownloading ? 0.42 : 1)
        .allowsHitTesting(!viewModel.isDownloading)
    }

    /// One candidate: the photo and, beneath it, whose it is and its license.
    /// Tapping downloads the storage-size image and, on success, hands its
    /// bytes to the host to store. A failed download (a nil result) stores
    /// nothing (spec criterion 7).
    private func cell(_ candidate: StockPhotoCandidate) -> some View {
        Button {
            Task {
                if let download = await viewModel.download(candidate) {
                    store(download)
                }
            }
        } label: {
            VStack(alignment: .leading, spacing: 9) {
                image(candidate)
                StockPhotoCredit(attribution: candidate.attribution, style: .compact)
            }
            // A wide photo reaches past its frame, and would take its neighbor's
            // taps.
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("stockphoto.candidate")
    }

    /// 4:3, as every picture of a piece is, and `soft` while it loads. The one
    /// `AsyncImage` under `Trove/Views/Photos` — transport, never storage.
    private func image(_ candidate: StockPhotoCandidate) -> some View {
        theme.colors.soft
            .aspectRatio(4 / 3, contentMode: .fit)
            .overlay {
                AsyncImage(url: candidate.thumbnailURL) { phase in
                    if let image = phase.image {
                        image.resizable().scaledToFill()
                    } else if phase.error != nil {
                        Image(systemName: "photo")
                            .font(.system(size: 28, weight: .light))
                            .foregroundStyle(theme.colors.onSoft)
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: theme.metrics.thumbnailRadius))
            .accessibilityLabel(candidate.title)
    }
}
