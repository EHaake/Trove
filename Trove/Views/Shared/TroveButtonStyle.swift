import SwiftUI

/// Every button Trove draws, in five kinds (`design/tokens.md`, "Buttons").
/// The caller's label is its words alone. A label that should fill the row
/// takes `.frame(maxWidth: .infinity)` itself.
struct TroveButtonStyle: ButtonStyle {
    enum Kind {
        /// The main action.
        case solid
        /// Any other action.
        case outline
        /// A destructive action.
        case danger
        /// An action beside a section or in a row.
        case small(solid: Bool)
        /// A quiet action: no shape.
        case text
    }

    /// The least height a tap reaches, however short the button is drawn.
    static let tapHeight: CGFloat = 44

    let kind: Kind

    init(_ kind: Kind) {
        self.kind = kind
    }

    func makeBody(configuration: Configuration) -> some View {
        TroveButtonBody(kind: kind, configuration: configuration)
    }
}

private struct TroveButtonBody: View {
    let kind: TroveButtonStyle.Kind
    let configuration: ButtonStyleConfiguration

    @Environment(\.theme) private var theme
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        configuration.label
            .font(font)
            .multilineTextAlignment(.center)
            .foregroundStyle(ink)
            .padding(padding)
            .frame(minHeight: height)
            .background { ground }
            .tapReach(pastHeight: height)
            .pressFeedback(configuration.isPressed)
    }

    private var isSmall: Bool {
        if case .small = kind { true } else { false }
    }

    private var font: Font {
        switch kind {
        case .solid, .outline, .danger: theme.typography.button
        case .small: theme.typography.buttonSmall
        case .text: theme.typography.textButton
        }
    }

    private var height: CGFloat {
        switch kind {
        case .solid, .outline, .danger: theme.metrics.buttonHeight
        case .small: theme.metrics.smallButtonHeight
        case .text: TroveButtonStyle.tapHeight
        }
    }

    /// The vertical part only shows once the words are taller than the button.
    private var padding: EdgeInsets {
        switch kind {
        case .solid, .outline, .danger: EdgeInsets(top: 12, leading: 20, bottom: 12, trailing: 20)
        case .small: EdgeInsets(top: 8, leading: 15, bottom: 8, trailing: 15)
        case .text: EdgeInsets()
        }
    }

    private var ink: Color {
        guard isEnabled else { return theme.colors.onSoft }
        return switch kind {
        case .solid, .small(solid: true): theme.colors.onBrass
        case .outline, .small(solid: false): theme.colors.ink
        case .danger: theme.colors.red
        case .text: theme.colors.brass
        }
    }

    @ViewBuilder
    private var ground: some View {
        // Half circles at the ends: the default corner runs further along the
        // sides and flattens them.
        let shape = RoundedRectangle(
            cornerRadius: isSmall ? theme.metrics.smallButtonRadius : theme.metrics.buttonRadius, style: .circular
        )
        switch kind {
        case .text:
            EmptyView()
        case _ where !isEnabled:
            shape.fill(theme.colors.soft)
        case .solid, .small(solid: true):
            shape.fill(theme.colors.brass)
        case .outline, .small(solid: false):
            shape.strokeBorder(theme.colors.rule, lineWidth: theme.metrics.hairline)
        case .danger:
            shape.strokeBorder(theme.colors.red, lineWidth: theme.metrics.dangerOutline)
        }
    }
}

// MARK: - What buttons and chips share

extension View {
    /// Makes the whole box respond, and as much above and below it as it takes
    /// to reach `TroveButtonStyle.tapHeight`. It takes no room: nothing around
    /// the box moves.
    ///
    /// The shape is what catches the tap, because an outline leaves the box's
    /// inside clear and a clear inside catches nothing (`009` T014a).
    func tapReach(pastHeight height: CGFloat) -> some View {
        let reach = TroveButtonStyle.tapReach(pastHeight: height)
        return padding(.vertical, reach)
            .contentShape(Rectangle())
            .padding(.vertical, -reach)
    }

    /// What a finger on a button does: it shrinks a little, or dims under
    /// Reduce Motion.
    func pressFeedback(_ isPressed: Bool) -> some View {
        modifier(PressFeedback(isPressed: isPressed))
    }
}

extension TroveButtonStyle {
    static func tapReach(pastHeight height: CGFloat) -> CGFloat {
        max(0, (tapHeight - height) / 2)
    }
}

private struct PressFeedback: ViewModifier {
    let isPressed: Bool

    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .scaleEffect(isPressed && !reduceMotion ? 0.97 : 1)
            .opacity(isPressed && reduceMotion ? 0.7 : 1)
            .animation(theme.metrics.motion(reduceMotion: reduceMotion), value: isPressed)
    }
}

#Preview {
    ZStack {
        Theme.dark.colors.page.ignoresSafeArea()
        VStack(spacing: 14) {
            Button("Save item") {}.buttonStyle(TroveButtonStyle(.solid))
            Button("Find a photo…") {}.buttonStyle(TroveButtonStyle(.outline))
            Button("Delete") {}.buttonStyle(TroveButtonStyle(.danger))
            Button("Refresh") {}.buttonStyle(TroveButtonStyle(.small(solid: true)))
            Button("Refresh") {}.buttonStyle(TroveButtonStyle(.small(solid: false)))
            Button("Change match…") {}.buttonStyle(TroveButtonStyle(.text))
            Button("Refresh") {}.buttonStyle(TroveButtonStyle(.outline)).disabled(true)
        }
    }
    .environment(\.theme, .dark)
}
