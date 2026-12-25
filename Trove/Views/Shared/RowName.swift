import SwiftUI

/// The name of a thing in a list's row (`design/tokens.md`, "Typography").
struct RowName: View {
    let name: String

    @Environment(\.theme) private var theme

    init(_ name: String) {
        self.name = name
    }

    var body: some View {
        Text(Self.holdingSlashes(in: name))
            .font(theme.typography.rowTitle)
            .lineSpacing(0.9)
            .foregroundStyle(theme.colors.ink)
            .accessibilityLabel(name)
    }

    /// Keeps "f/2.8" and "500C/M" on one line. A longer part may still break
    /// after its slash, or it would break inside a word instead.
    static func holdingSlashes(in name: String) -> String {
        name.split(separator: " ", omittingEmptySubsequences: false)
            .map { $0.count <= 10 ? $0.replacingOccurrences(of: "/", with: "/\u{2060}") : String($0) }
            .joined(separator: " ")
    }
}
