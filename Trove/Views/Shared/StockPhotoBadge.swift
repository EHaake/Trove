import SwiftUI

/// The **Stock photo** mark that flags a fetched image as representative,
/// never an owned one (spec criterion 3). One shared component, placed by the
/// picker (T008), the carousel (T009) and the rows (T011) — never rebuilt per
/// screen.
///
/// Two styles, one component:
/// - `.full` — the labeled capsule (glyph + "STOCK PHOTO"), for the hero and
///   the detail carousel where there is room for words.
/// - `.mark` — a tiny glyph-only corner square, for list-row thumbnails where
///   the capsule would swamp the slot (the approved list-row artboard).
///
/// Both sit on a `PhotoGround`, so they hold over both a light and a dark
/// image. Placement over the photo belongs to the caller; the mark itself is
/// all this view draws.
///
/// The full label reads `StockPhotoCopy.badge` ("Stock photo") in small caps;
/// the casing is style, the stored string is unchanged. Its VoiceOver label is
/// `StockPhotoCopy.badgeAccessibilityLabel` ("Representative stock image"). The
/// `.mark` variant is `.accessibilityHidden(true)`: the list row it sits on
/// carries the spoken announcement, so the mark must not add a second element.
struct StockPhotoBadge: View {
    enum Style { case full; case mark }

    var style: Style = .full

    @Environment(\.theme) private var theme
    @ScaledMetric(relativeTo: EyebrowStyle.growsLike) private var glyphSize: CGFloat = 12

    var body: some View {
        switch style {
        case .full: fullBadge
        case .mark: markBadge
        }
    }

    private var fullBadge: some View {
        HStack(spacing: 5) {
            glyph(size: glyphSize)
            Text(StockPhotoCopy.badge).eyebrow(color: theme.colors.ink)
        }
        .padding(EdgeInsets(top: 5, leading: 8, bottom: 5, trailing: 9))
        .background { PhotoGround(shape: Capsule()) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(StockPhotoCopy.badgeAccessibilityLabel)
    }

    /// The glyph-only corner mark for list rows. Sized to sit at the
    /// thumbnail's top-left corner (the caller insets it 4pt), so it doesn't
    /// grow with the text. Hidden from accessibility — the row announces the
    /// stock image itself.
    private var markBadge: some View {
        glyph(size: 10)
            .frame(width: 16, height: 16)
            .background { PhotoGround(shape: RoundedRectangle(cornerRadius: 3)) }
            .accessibilityHidden(true)
    }

    private func glyph(size: CGFloat) -> some View {
        Image(systemName: "photo.on.rectangle")
            .font(.system(size: size, weight: .regular))
            .foregroundStyle(theme.colors.ink)
    }
}

/// What anything drawn over a photo sits on, so it shows on a light one and on
/// a dark one: these badges and the pager's dots.
struct PhotoGround<S: InsettableShape>: View {
    let shape: S

    @Environment(\.theme) private var theme

    var body: some View {
        shape
            .fill(theme.colors.page.opacity(0.9))
            .strokeBorder(theme.colors.rule, lineWidth: theme.metrics.hairline)
    }
}

#Preview {
    ZStack {
        Theme.dark.colors.page.ignoresSafeArea()
        VStack(spacing: 16) {
            StockPhotoBadge()
            StockPhotoBadge(style: .mark)
        }
    }
    .environment(\.theme, .dark)
}
