import SwiftUI

/// How a form stands on its sheet (`025` plan §14 D8 and D11): its header, its
/// fields, which scroll, and its one button with the sentence under it.
///
/// At the accessibility sizes only the button is pinned. The header and the
/// sentence scroll with the form.
struct FormLayout<Header: View, Fields: View, Save: View, Caption: View, Field: CaseIterable & Hashable>: View {
    /// The last Save, if it was refused. The form scrolls to it.
    let refusal: SaveRefusals<Field>.Refusal?
    let scroll: HeaderScroll
    /// Under the button and its sentence. A sentence that is always there
    /// brings its own.
    var foot: CGFloat = 10
    @ViewBuilder let header: Header
    @ViewBuilder let fields: Fields
    @ViewBuilder let save: Save
    /// For a refused field, the field itself shows it at the accessibility
    /// sizes.
    @ViewBuilder let caption: Caption

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isLargest: Bool { typeSize.isAccessibilitySize }

    var body: some View {
        VStack(spacing: 0) {
            if !isLargest {
                header
            }
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 0) {
                        if isLargest {
                            header
                        }
                        fields
                            // Not around the photo sheet, whose search field stands alone.
                            .environment(\.fieldArrangement, .beside)
                            .padding(EdgeInsets(
                                top: 4, leading: theme.metrics.gutter, bottom: 8, trailing: theme.metrics.gutter
                            ))
                        if isLargest, refusal?.first == nil {
                            caption.padding(.top, 24).id(FieldRefusal.sentenceID)
                        }
                    }
                }
                .keepsNotesInView()
                .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y + $0.contentInsets.top } action: { _, distance in
                    scroll.distance = distance
                }
                .onChange(of: refusal) { _, refusal in
                    guard let refusal else { return }
                    withAnimation(theme.metrics.motion(reduceMotion: reduceMotion)) {
                        if isLargest {
                            proxy.scrollTo(FieldRefusal.sentenceID, anchor: .bottom)
                        } else if let first = refusal.first {
                            proxy.scrollTo(first)
                        }
                    }
                }
            }
            VStack(spacing: 10) {
                save.padding(.horizontal, theme.metrics.gutter)

                if !isLargest {
                    caption
                }
            }
            .padding(.top, 14)
            .padding(.bottom, isLargest ? 10 : foot)
        }
        .background(theme.colors.raise, ignoresSafeAreaEdges: .all)
    }
}
