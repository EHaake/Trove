import SwiftUI

/// The name of a thing in a list's row (`design/tokens.md`, "Typography").
struct RowName: View {
    let name: String

    @Environment(\.theme) private var theme

    init(_ name: String) {
        self.name = name
    }

    var body: some View {
        Text(name)
            .font(theme.typography.rowTitle)
            .lineSpacing(0.9)
            .foregroundStyle(theme.colors.ink)
    }
}
