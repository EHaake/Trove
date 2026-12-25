import SwiftUI

/// The + beside the tab bar: a solid brass circle, as the prototype draws it.
/// `WordTabBar` places it and gives it the bar's shadow.
struct AddButton: View {
    static let size: CGFloat = 56

    /// What it adds, for VoiceOver and the large-content viewer.
    let label: String
    let action: () -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        Button(action: action) {
            // One size at every text size, as the words beside it.
            Image(systemName: "plus")
                .font(.system(size: 19, weight: .medium))
                .foregroundStyle(theme.colors.onBrass)
                .frame(width: Self.size, height: Self.size)
                .background(theme.colors.brass, in: .circle)
                // Around the circle, which stays whole.
                .overlay { Circle().strokeBorder(theme.colors.rule, lineWidth: 1).padding(-1) }
                .contentShape(.circle)
        }
        .buttonStyle(Pressed())
        .accessibilityLabel(label)
        .accessibilityShowsLargeContentViewer { Label(label, systemImage: "plus") }
    }

    private struct Pressed: ButtonStyle {
        func makeBody(configuration: Configuration) -> some View {
            configuration.label.pressFeedback(configuration.isPressed, scale: 0.94)
        }
    }
}

#Preview {
    ZStack {
        Theme.dark.colors.page.ignoresSafeArea()
        AddButton(label: CollectionCopy.addPiece) {}
    }
    .environment(\.theme, .dark)
}
