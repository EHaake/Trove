import SwiftUI

/// The one large figure of a page: a piece's value, or everything's.
struct PageFigure: View {
    let text: String
    /// Its gain or loss color, for a difference. `ink` for a value.
    var color: Color?

    @Environment(\.theme) private var theme

    var body: some View {
        Text(text)
            .serif(.total)
            .foregroundStyle(color ?? theme.colors.ink)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
    }
}
