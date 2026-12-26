import SwiftUI

/// The candidate picker — the second phase of the match sheet (spec 002
/// criterion 3, plan §6, Q10), in the shape `SearchSheet` gives it. The search
/// starts with the item's name.
///
/// Candidate thumbnails are drawn by `AsyncImage`, straight from Reverb's
/// URL through the OS's shared URL cache (P14, Q17) — transport, never app
/// storage. A candidate's body picks; the link under it leaves the app (Decision
/// 28), so a person can check it on Reverb before committing to it.
///
/// Every word comes from `MarketCopy`; this file may not contain a string
/// literal with a space in it, and `MarketVocabularyTests` holds it to that.
struct MarketMatchView: View {
    @State private var viewModel: MarketMatchViewModel
    /// Async since Amendment B: the pick now runs that product's refresh in
    /// the same sheet (spec Decision 33), so the row's button awaits it.
    private let pick: (MarketCandidate) async -> Void
    private let cancel: () -> Void

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .subheadline) private var arrowSize: CGFloat = 11

    /// The view model is made by the detail screen's own (its
    /// `makeMatchViewModel()`), so the seed and the service both come from
    /// there. Held in `@State`, so the sheet's body being re-evaluated
    /// doesn't throw away a search in flight.
    init(
        viewModel: MarketMatchViewModel,
        pick: @escaping (MarketCandidate) async -> Void,
        cancel: @escaping () -> Void
    ) {
        _viewModel = State(initialValue: viewModel)
        self.pick = pick
        self.cancel = cancel
    }

    var body: some View {
        SearchSheet(
            title: MarketCopy.pickerTitle,
            placeholder: MarketCopy.searchPlaceholder,
            identifier: "market.search",
            query: $viewModel.query,
            status: viewModel.phase == .searching ? MarketCopy.searching : nil,
            emptyState: emptyState,
            search: viewModel.search,
            cancelLabel: MarketCopy.cancel,
            cancel: cancel
        ) {
            if case .results(let candidates) = viewModel.phase {
                LazyVStack(spacing: 0) {
                    ForEach(Array(candidates.enumerated()), id: \.element.id) { index, candidate in
                        row(candidate, number: index + 1, isLast: index == candidates.count - 1)
                    }
                }
            }
        }
    }

    private var emptyState: EmptyStateView? {
        switch viewModel.phase {
        case .empty(let query):
            EmptyStateView(
                mark: .system("magnifyingglass"),
                headline: MarketCopy.noCandidates(query: query),
                detail: MarketCopy.noCandidatesDetail
            )
        case .failed(let failure):
            EmptyStateView(
                mark: .system("magnifyingglass"),
                headline: message(for: failure),
                action: .init(label: MarketCopy.tryAgain) { Task { await viewModel.search() } }
            )
        case .idle, .searching, .results: nil
        }
    }

    /// The rate limit says to come back later; everything else says Reverb
    /// couldn't be reached. Neither has a figure standing behind it here,
    /// so neither dates itself the way the section's line does.
    private func message(for failure: MarketMatchViewModel.Failure) -> String {
        switch failure {
        case .rateLimited: MarketCopy.rateLimited
        case .unreachable: MarketCopy.unreachableNoFigure
        }
    }

    // MARK: - A candidate

    /// Two targets in one row: the candidate, and the way out to Reverb.
    private func row(_ candidate: MarketCandidate, number: Int, isLast: Bool) -> some View {
        RuledRow(number: number, isLast: isLast) {
            VStack(alignment: .leading, spacing: 0) {
                Button {
                    Task { await pick(candidate) }
                } label: {
                    MarketCandidateCard(candidate: candidate)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("market.candidate")

                link(candidate)
                    // Under the name.
                    .padding(.leading, typeSize.isAccessibilitySize ? 0 : theme.metrics.thumbnailSize.width + theme.metrics.rowGap)
                    .padding(.bottom, typeSize.isAccessibilitySize ? 0 : -8)
            }
        }
    }

    /// Decision 28: every candidate carries its own way out to Reverb. A real
    /// `Link`, for the reason `MarketReverbLink` records.
    private func link(_ candidate: MarketCandidate) -> some View {
        Link(destination: ReverbAPI.productURL(slug: candidate.slug)) {
            HStack(spacing: 5) {
                Text(MarketCopy.viewOnReverb).multilineTextAlignment(.leading)
                Image(systemName: "arrow.up.right")
                    .font(.system(size: arrowSize, weight: .medium))
                    .accessibilityHidden(true)
            }
        }
        .buttonStyle(TroveButtonStyle(.text))
        .accessibilityLabel(MarketCopy.viewOnReverb)
        .accessibilityHint(MarketCopy.reverbLinkHint)
        .accessibilityIdentifier("market.candidate.link")
    }
}

/// One candidate: its photo, its name, which is never cut, its brand, and the
/// catalog's used reading.
///
/// Its own view since T024, because the fetching phase stands the *picked*
/// candidate in the same sheet while its listings are fetched (plan Amendment
/// B) — the person keeps seeing what they chose. It stays in this file so
/// `onlyThePickerFetchesAnImageFromTheNetwork` still names one file:
/// `AsyncImage` lives here and nowhere else under `Trove/Views/Market`.
struct MarketCandidateCard: View {
    let candidate: MarketCandidate

    @Environment(\.theme) private var theme

    var body: some View {
        StackingRow(alignment: .top, spacing: theme.metrics.rowGap) {
            photo
                // A row's number stands beside it, whatever is under the name.
                .alignmentGuide(.rowNumber) { $0[VerticalAlignment.center] }

            VStack(alignment: .leading, spacing: 1) {
                // Whole: the title is how the person tells two variants of the
                // same instrument apart (criterion 3).
                RowName(candidate.title)

                Group {
                    if let brand = candidate.brand, !brand.isEmpty {
                        Text(brand)
                    }
                    reading
                }
                .font(theme.typography.italic)
                .foregroundStyle(theme.colors.muted)
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .contentShape(Rectangle())
    }

    /// The price and the count, on a line each where one doesn't hold both: the
    /// break takes the dot's place.
    private var reading: some View {
        let reading = MarketCopy.candidateReading(usedLowCents: candidate.usedLowCents, usedTotal: candidate.usedTotal)
        return ViewThatFits(in: .horizontal) {
            Text(reading)
            VStack(alignment: .leading, spacing: 1) {
                ForEach(reading.components(separatedBy: MarketCopy.separator), id: \.self) { part in
                    Text(part.trimmingCharacters(in: .whitespaces))
                }
            }
        }
    }

    /// `RowThumbnail`'s slot over a URL, with a drawing where there is no photo.
    /// Hidden from VoiceOver: the words beside it say what the candidate is.
    private var photo: some View {
        AsyncImage(url: candidate.imageURL) { phase in
            if let image = phase.image {
                image.resizable().scaledToFill()
            } else if candidate.imageURL == nil || phase.error != nil {
                GearDrawingView(
                    drawing: .matching(categoryPath: "", name: candidate.title), categoryPath: "",
                    size: theme.metrics.thumbnailSize.width
                )
            } else {
                theme.colors.soft
            }
        }
        .frame(width: theme.metrics.thumbnailSize.width, height: theme.metrics.thumbnailSize.height)
        .clipShape(RoundedRectangle(cornerRadius: theme.metrics.thumbnailRadius))
        .accessibilityHidden(true)
    }
}
