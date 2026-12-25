import SwiftUI

/// Says that a part of the Overview is a way through to another screen. The
/// part's hint says which, so VoiceOver doesn't hear the arrow.
struct OnwardArrow: View {
    @Environment(\.theme) private var theme
    @ScaledMetric(relativeTo: .subheadline) private var size: CGFloat = 11

    var body: some View {
        Image(systemName: "arrow.right")
            .font(.system(size: size, weight: .medium))
            .foregroundStyle(theme.colors.brass)
            // A line's height, as the word that can stand at a section's right.
            .frame(minHeight: 20)
            .accessibilityHidden(true)
    }
}
