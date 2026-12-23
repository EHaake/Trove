import SwiftUI

/// The active look of the app, injected through the environment.
///
/// v1 ships `.dark` only (spec.md defers light mode and alternate palettes).
/// The whole point of the shape is that adding one later is
/// `.environment(\.theme, .someOtherTheme)` at the root rather than a sweep
/// through every view — which holds only as long as views read colors, type
/// and spacing from here instead of writing their own.
struct Theme: Sendable {
    let colors: ThemeColors
    let typography: ThemeTypography
    let metrics: ThemeMetrics

    static let dark = Theme(
        colors: .dark,
        typography: .standard,
        metrics: .standard
    )

    /// Light mode (spec `004`): the light colours over the shared typography
    /// and metrics. "Light mode is colour-only" is a checked claim, not a
    /// comment — `ThemeCompositionTests` asserts `light.metrics == dark.metrics`
    /// and `light.typography == dark.typography`.
    static let light = Theme(
        colors: .light,
        typography: .standard,
        metrics: .standard
    )
}

extension EnvironmentValues {
    @Entry var theme: Theme = .dark
}

// MARK: - Shared text treatments

/// Small caps: a section's or a field's label. The font, the capitals and the
/// tracking have to agree every time, so they are one modifier.
///
/// Tracking is a length, not a share of the type, so it grows here by hand, on
/// the font's own curve.
struct EyebrowStyle: ViewModifier {
    static let size: CGFloat = 11
    /// The gentle curve: at `caption2`'s rate "ACCESSORIES" would break in the
    /// middle on a 375 pt phone.
    static let growsLike: Font.TextStyle = .title2

    @Environment(\.theme) private var theme
    @ScaledMetric(relativeTo: EyebrowStyle.growsLike) private var tracking = EyebrowStyle.size * 0.115
    let color: Color?

    func body(content: Content) -> some View {
        content
            .font(theme.typography.eyebrow)
            .tracking(tracking)
            .textCase(.uppercase)
            .foregroundStyle(color ?? theme.colors.label)
    }
}

extension View {
    /// - Parameter color: overrides `label`, for the places a label picks up
    ///   an accent.
    func eyebrow(color: Color? = nil) -> some View {
        modifier(EyebrowStyle(color: color))
    }

    /// The old name, until `025` T019.
    func monoLabel(color: Color? = nil) -> some View {
        eyebrow(color: color)
    }
}
