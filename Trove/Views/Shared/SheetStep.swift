import SwiftUI

/// One step of a sheet that asks or shows something, as the prototype's sheets
/// are: a serif title at the left, what it says, and its buttons at the foot.
///
/// Between the two it scrolls, since most of these stand at half height. At the
/// accessibility sizes all of it does: half a phone can't hold the buttons and
/// the words both.
struct SheetStep<Content: View, Buttons: View>: View {
    let title: String
    /// What the step is about, in italic under the title.
    var subject: String?
    @ViewBuilder let content: Content
    @ViewBuilder let buttons: Buttons

    @State private var scroll = HeaderScroll()

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize

    private var isLargest: Bool { typeSize.isAccessibilitySize }

    var body: some View {
        VStack(spacing: 0) {
            if !isLargest {
                header
                    .barGround(scroll, on: theme.colors.raise)
                    .zIndex(1)
            }
            ScrollView {
                VStack(spacing: 0) {
                    if isLargest { header }
                    content
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(EdgeInsets(
                            top: 4, leading: theme.metrics.gutter, bottom: 8, trailing: theme.metrics.gutter
                        ))
                    if isLargest { foot }
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y + $0.contentInsets.top } action: { _, distance in
                scroll.distance = distance
            }
            if !isLargest { foot }
        }
        .background(theme.colors.raise, ignoresSafeAreaEdges: .all)
        // Each part keeps a label of its own.
        .accessibilityElement(children: .contain)
    }

    /// Where `ItemFormHeader` puts its own, so a title that stays through a
    /// sheet's steps doesn't move.
    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .serif(.heading)
                .foregroundStyle(theme.colors.ink)
                .accessibilityAddTraits(.isHeader)
            if let subject {
                Text(subject)
                    .font(theme.typography.italic)
                    .foregroundStyle(theme.colors.muted)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(EdgeInsets(top: 26, leading: theme.metrics.gutter, bottom: 4, trailing: theme.metrics.gutter))
    }

    private var foot: some View {
        VStack(spacing: 8) { buttons }
            .padding(EdgeInsets(top: 14, leading: theme.metrics.gutter, bottom: 10, trailing: theme.metrics.gutter))
    }
}

#Preview {
    SheetStep(title: "Find on Reverb") {
        Text("Finding a match sends this item's name to Reverb.")
    } buttons: {
        Button {} label: { Text("Continue").frame(maxWidth: .infinity) }
            .buttonStyle(TroveButtonStyle(.solid))
        Button {} label: { Text("Not now").frame(maxWidth: .infinity) }
            .buttonStyle(TroveButtonStyle(.outline))
    }
    .environment(\.theme, .dark)
}
