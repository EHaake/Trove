import SwiftUI

/// A sheet that looks a name up somewhere else and offers what came back: the
/// forms' header, the search line, then one of three things. Reverb's matches
/// and Wikimedia's photos both stand in it.
///
/// It searches as it opens, with the words it was given, and after that only on
/// Return. As-you-type would send pieces of the name as requests of their own
/// (`002` criterion 3, `005` criterion 10).
///
/// Only the header is pinned, and at the accessibility sizes nothing is.
struct SearchSheet<Results: View>: View {
    let title: String
    let placeholder: String
    /// The search line's, for the UI tests.
    let identifier: String
    @Binding var query: String
    /// What is running, in place of the results.
    let status: String?
    /// In the middle of the room under the search line, in place of the results.
    let emptyState: EmptyStateView?
    let search: () async -> Void
    let cancelLabel: String
    let cancel: () -> Void
    @ViewBuilder let results: Results

    @State private var scroll = HeaderScroll()
    /// What an empty state needs to stand in the middle.
    @State private var scrollHeight: CGFloat = 0
    @State private var topHeight: CGFloat = 0

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize

    private var isLargest: Bool { typeSize.isAccessibilitySize }

    var body: some View {
        VStack(spacing: 0) {
            if !isLargest { header }
            ScrollView {
                VStack(spacing: 0) {
                    VStack(spacing: 0) {
                        if isLargest { header }
                        SearchField(placeholder: placeholder, text: $query)
                            .accessibilityIdentifier(identifier)
                            .padding(EdgeInsets(
                                top: 10, leading: theme.metrics.gutter, bottom: 14, trailing: theme.metrics.gutter
                            ))
                    }
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { topHeight = $0 }

                    if let status {
                        StatusLine(text: status)
                            .padding(.top, 8)
                            .padding(.horizontal, theme.metrics.gutter)
                    } else if let emptyState {
                        emptyState
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(minHeight: max(0, scrollHeight - topHeight))
                    } else {
                        results
                            .padding(.horizontal, theme.metrics.gutter)
                            .padding(.bottom, 24)
                    }
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.immediately)
            .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y + $0.contentInsets.top } action: { _, distance in
                scroll.distance = distance
            }
            .onScrollGeometryChange(for: CGFloat.self) {
                $0.containerSize.height - $0.contentInsets.top - $0.contentInsets.bottom
            } action: { _, height in
                scrollHeight = height
            }
        }
        .background(theme.colors.raise, ignoresSafeAreaEdges: .all)
        .onSubmit(of: .text) { Task { await search() } }
        .task { await search() }
    }

    private var header: some View {
        ItemFormHeader(title: title, cancelLabel: cancelLabel, scroll: scroll, cancel: cancel)
    }
}

/// A small spinner and a line saying what is running.
struct StatusLine: View {
    let text: String

    @Environment(\.theme) private var theme

    var body: some View {
        HStack(spacing: 8) {
            ProgressView()
                .controlSize(.small)
                .tint(theme.colors.brass)
            Text(text)
                .font(theme.typography.italic)
                .foregroundStyle(theme.colors.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
