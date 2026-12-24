import SwiftUI

/// The one large figure of a page: an item's, or the Overview's.
struct PageFigure: View {
    let text: String

    @Environment(\.theme) private var theme

    var body: some View {
        Text(text)
            .serif(.total)
            .foregroundStyle(theme.colors.ink)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
    }
}
