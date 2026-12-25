import SwiftUI

/// A page's title on a line of its own: `title` on up to two lines, and
/// `titleLong` when it would take more or a word is wider than the page
/// (`025` plan §14 D3). Never cut at either size, and a heading to VoiceOver.
struct PageTitle: View {
    let text: String

    @Environment(\.theme) private var theme

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        PageTitleLayout {
            ViewThatFits(in: .vertical) {
                Text(text)
                    .serif(.title)
                    .fixedSize(horizontal: false, vertical: true)
                Text(text)
                    .serif(.titleLong)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(theme.colors.ink)
            // Not on the layout: that brings the hidden measuring texts back
            // as blank headings with no place on the screen.
            .accessibilityAddTraits(.isHeader)

            measure("A\nA")
            measure(text.split(whereSeparator: \.isWhitespace).joined(separator: "\n"))
        }
    }

    private func measure(_ text: String) -> some View {
        Text(text).serif(.title).hidden().accessibilityHidden(true)
    }
}

/// Offers the title the height of two lines of the larger type, or none when a
/// word is too wide for the page, and takes whatever height it then has.
///
/// Its subviews are the title, two lines of the larger type, and the title
/// with one word to a line.
private struct PageTitleLayout: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        subviews[0].sizeThatFits(offer(for: proposal, subviews: subviews))
    }

    /// From `proposal` and not from `bounds`: offered anything else than when
    /// it was measured, the title could pick the other size.
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews[0].place(at: bounds.origin, proposal: offer(for: proposal, subviews: subviews))
    }

    private func offer(for proposal: ProposedViewSize, subviews: Subviews) -> ProposedViewSize {
        let widestWord = subviews[2].sizeThatFits(.unspecified).width
        let breaksAWord = widestWord > proposal.width ?? .infinity
        return ProposedViewSize(
            width: proposal.width,
            height: breaksAWord ? 0 : subviews[1].sizeThatFits(.unspecified).height
        )
    }
}
