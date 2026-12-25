import SwiftUI

/// What a menu of orders is opened by: the current one's name with a small
/// chevron, plain on the page (`025` plan §14 D4).
struct MenuWord: View {
    let word: String
    /// How far the tap area starts before the word.
    let reach: CGFloat

    @Environment(\.theme) private var theme
    /// On the word's own curve.
    @ScaledMetric(relativeTo: .subheadline) private var chevronSize: CGFloat = 10

    init(_ word: String, reach: CGFloat = 0) {
        self.word = word
        self.reach = reach
    }

    var body: some View {
        HStack(spacing: 6) {
            Text(word)
                .font(theme.typography.body)
                // At the largest size "Alphabetical" is a little too long for a
                // small phone, and broke inside the word.
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Image(systemName: "chevron.down")
                .font(.system(size: chevronSize, weight: .medium))
        }
        .foregroundStyle(theme.colors.ink)
        .frame(minHeight: 44)
        .padding(.leading, reach)
        .contentShape(Rectangle())
    }
}
