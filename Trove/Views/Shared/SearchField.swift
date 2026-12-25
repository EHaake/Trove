import SwiftUI

/// The list screens' search box: a line under the header and above the
/// category chips, scrolling with the rows (`025` plan §14 D5). The two search
/// sheets have it too.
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
    @Environment(\.dynamicTypeSize) private var typeSize
    @FocusState private var isFocused: Bool
    @ScaledMetric(relativeTo: .body) private var iconSize: CGFloat = 15

    var body: some View {
        // At the accessibility sizes the marks go over the text: between them it
        // has no room for a word like "Telecaster". Else they stand on its
        // first line, also when a long query wraps.
        let isStacked = typeSize.isAccessibilitySize
        let layout = isStacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))

        layout {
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

            if !text.isEmpty, !isStacked {
                // The area takes no height from the line.
                clearButton.padding(.vertical, -TroveButtonStyle.tapHeight / 2)
            }
        }
        .overlay(alignment: .topTrailing) {
            if !text.isEmpty, isStacked { clearButton }
        }
        .fieldLine(isFocused: isFocused, minHeight: 40)
        .focusOnTap($isFocused)
    }

    /// Not in the mock, which only ever drew the empty state. Getting back to
    /// the full list otherwise means holding backspace.
    private var clearButton: some View {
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
        .accessibilityLabel("Clear search")
    }
}

#Preview {
    @Previewable @State var empty = ""
    @Previewable @State var typed = "leica"

    return ZStack {
        Theme.dark.colors.page.ignoresSafeArea()
        VStack(spacing: 16) {
            SearchField(placeholder: "Search name or serial", text: $empty)
            SearchField(placeholder: "Search name or serial", text: $typed)
        }
        .padding(Theme.dark.metrics.gutter)
    }
    .environment(\.theme, .dark)
}
