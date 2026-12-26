import SwiftUI

extension View {
    /// Hangs a row's place in its list in the margin to its left, two digits at
    /// least. Nothing for nil.
    ///
    /// The content's leading edge is the screen's gutter, so whatever holds it
    /// has to leave the gutter empty and not clip it.
    func marginNumber(_ number: Int?) -> some View {
        modifier(MarginNumber(number: number))
    }
}

private struct MarginNumber: ViewModifier {
    let number: Int?

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize

    /// From the content's edge back to the left of the number's room.
    private let outset: CGFloat = 21
    private let width: CGFloat = 15

    func body(content: Content) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            // The margin has no room for a number anyone could read at these
            // sizes, so it takes a line of its own.
            if typeSize.isAccessibilitySize, let number {
                numeral(number)
            }
            content
        }
        // An overlay takes no room, so no number can push the content.
        .overlay(alignment: Alignment(horizontal: .leading, vertical: .rowNumber)) {
            if !typeSize.isAccessibilitySize, let number {
                numeral(number)
                    .lineLimit(1)
                    .minimumScaleFactor(0.2)
                    .frame(width: width, alignment: .trailing)
                    .offset(x: -outset)
            }
        }
    }

    /// Hidden from VoiceOver, because it says nothing about the row.
    private func numeral(_ number: Int) -> some View {
        Text(verbatim: number < 10 ? "0\(number)" : "\(number)")
            .font(theme.typography.marginNumber)
            .foregroundStyle(theme.colors.brass)
            .accessibilityHidden(true)
    }
}

extension VerticalAlignment {
    private enum RowNumber: AlignmentID {
        static func defaultValue(in context: ViewDimensions) -> CGFloat { context[VerticalAlignment.center] }
    }

    /// Where a row's number stands: its middle, unless its content says
    /// otherwise.
    static let rowNumber = VerticalAlignment(RowNumber.self)
}
