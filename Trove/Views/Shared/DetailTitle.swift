import SwiftUI

extension String {
    /// Keeps each dot with the word before it, so no line starts with one.
    var holdingDots: String { replacingOccurrences(of: " · ", with: "\u{00A0}· ") }
}

/// The top of an item's page and of a wanted item's: the whole category in
/// small caps over the name (`025` plan §14 D7).
///
/// The page names its content's coordinate space `page`, which the title's
/// place is measured in.
struct DetailTitle: View {
    static let page = "page"

    let category: [String]
    let name: String
    let scroll: HeaderScroll

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // The dot stays with the word before it, so no line starts with one.
            Text(category.joined(separator: "\u{00A0}· "))
                .eyebrow()
                .frame(minHeight: 14)
                // As far from the clock as on the Items list, whose bar is 6
                // lower than the system's.
                .padding(.top, -2)
            PageTitle(name)
                .onGeometryChange(for: CGFloat.self) { $0.frame(in: .named(Self.page)).maxY } action: {
                    scroll.titleBottom = $0
                }
        }
    }
}
