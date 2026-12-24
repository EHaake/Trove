import SwiftUI

/// The list screens' search box: a line under the header and above the
/// category chips. On the Items list it scrolls with the rows (`025` plan §14
/// D5); on the Wishlist it stays put until that screen follows.
///
/// Design's placeholder reads "Search name, brand, serial". There is no brand
/// in the schema — the same gap `ItemRow`'s meta line works around — so the
/// placeholder names only the fields that are really searched. Promising brand
/// search in the one place the user would test it is worse than the gap.
///
/// Shared rather than written per screen: the wishlist list gets the same
/// control, and the two have to look and behave identically.
struct SearchField: View {
    var placeholder: String = "Search"
    @Binding var text: String

    @Environment(\.theme) private var theme
    @FocusState private var isFocused: Bool
    @ScaledMetric(relativeTo: .body) private var iconSize: CGFloat = 15

    var body: some View {
        // On the text's own line, so the marks stay beside the first one when
        // a long query wraps.
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: iconSize, weight: .medium))
                .foregroundStyle(theme.colors.label)
                .allowsHitTesting(false)

            TextField(placeholder, text: $text, prompt: FieldStyle.prompt(placeholder, theme))
                // Serial numbers are case-sensitive-looking strings the user is
                // copying off a body plate; autocapitalising the first character
                // would fight every one of them.
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
                // The placeholder covers an empty field, and then disappears the
                // moment anything is typed — leaving a field announcing its
                // contents with no name attached.
                .accessibilityLabel(placeholder)
                .restingText(text, hint: placeholder, focus: $isFocused)

            // Not in the mock, which only ever drew the empty state. Getting
            // back to the full list otherwise means holding backspace.
            if !text.isEmpty {
                Button {
                    text = ""
                    isFocused = false
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: iconSize))
                        .foregroundStyle(theme.colors.label)
                        .frame(width: TroveButtonStyle.tapHeight, height: TroveButtonStyle.tapHeight, alignment: .trailing)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                // The area takes no height from the line.
                .padding(.vertical, -TroveButtonStyle.tapHeight / 2)
                .accessibilityLabel("Clear search")
            }
        }
        .fieldLine(isFocused: isFocused, minHeight: theme.metrics.searchFieldHeight)
        .focusOnTap($isFocused)
    }
}

#Preview {
    @Previewable @State var empty = ""
    @Previewable @State var typed = "leica"

    return ZStack {
        Theme.dark.colors.background.ignoresSafeArea()
        VStack(spacing: 16) {
            SearchField(placeholder: "Search name or serial", text: $empty)
            SearchField(placeholder: "Search name or serial", text: $typed)
        }
        .padding(Theme.dark.metrics.screenGutter)
    }
    .environment(\.theme, .dark)
}
