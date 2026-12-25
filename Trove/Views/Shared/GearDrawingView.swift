import SwiftUI

/// A line drawing of the kind of thing this is, on its own ground, where there
/// is no photo (`025` plan §14 D2). The only file that names the assets, or the
/// colors `tile` and `drawing`.
///
/// It says nothing about the thing itself, so VoiceOver passes over it.
struct GearDrawingView: View {
    let drawing: GearDrawing
    /// How wide the drawing is. The ground fills the frame it is given.
    let size: CGFloat
    /// A sold thing's drawing is fainter; its ground isn't.
    var isSold = false
    /// A wanted thing's stands on the page, in an outline with these corners,
    /// and is a little fainter.
    var wantedRadius: CGFloat?

    @Environment(\.theme) private var theme

    var body: some View {
        (wantedRadius == nil ? theme.colors.tile : theme.colors.page)
            .overlay { lines.frame(width: size, height: size * 3 / 4) }
            .overlay {
                if let wantedRadius {
                    RoundedRectangle(cornerRadius: wantedRadius)
                        .strokeBorder(theme.colors.rule, lineWidth: theme.metrics.hairline)
                }
            }
            .accessibilityHidden(true)
    }

    /// The assets are black lines, part-strength shading and, behind a lens, a
    /// white shape that hides the lines under it. Turned over and read as
    /// opacity, black at 12% is the theme's color at 12% and the white shape is
    /// clear, so one asset serves both modes.
    private var lines: some View {
        theme.colors.drawing.opacity(isSold ? 0.6 : wantedRadius == nil ? 1 : 0.72).mask {
            Image("Gear/\(drawing.rawValue)-\(size < 90 ? "small" : "large")")
                .resizable()
                .scaledToFit()
                .background(ThemeColors.maskWhite)
                // Without it each filter reads the image and the white apart,
                // and everything but the white shape comes out solid.
                .compositingGroup()
                .colorInvert()
                .luminanceToAlpha()
        }
    }
}

#Preview {
    ScrollView {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 56))], spacing: 10) {
            ForEach(GearDrawing.allCases, id: \.self) { drawing in
                GearDrawingView(drawing: drawing, size: 56).frame(width: 56, height: 42)
            }
        }
        GearDrawingView(drawing: .range, size: 286).frame(height: 236)
    }
    .background(Theme.dark.colors.page)
    .environment(\.theme, .dark)
}
