import SwiftUI

/// Which tint each category has, set from the library by `ContentView`. Until
/// that has loaded, and in previews, a category gets the one it prefers.
extension EnvironmentValues {
    @Entry var categoryTints = CategoryTints(keys: [])
}

/// A line drawing of the kind of thing this is, on its own ground, where there
/// is no photo (`025` plan §14 D2), in its category's tint. The only file that
/// names the assets, or the colors in `tints`.
///
/// It says nothing about the thing itself, so VoiceOver passes over it.
struct GearDrawingView: View {
    let drawing: GearDrawing
    /// Says which category's tint it has. No default, so that nothing is drawn
    /// in the wrong one unseen.
    let categoryPath: String
    /// How wide the drawing is. The ground fills the frame it is given.
    let size: CGFloat
    /// A sold thing's drawing is fainter; its ground isn't.
    var isSold = false
    /// A wanted thing's stands on the page, in an outline with these corners,
    /// and is a little fainter.
    var wantedRadius: CGFloat?

    @Environment(\.theme) private var theme
    @Environment(\.categoryTints) private var categoryTints

    var body: some View {
        // Both palettes have every tint, which `ContrastTests` holds.
        if let (tile, line) = theme.colors.tints[categoryTints.tint(for: CategoryPlace(path: categoryPath).categoryKey)] {
            (wantedRadius == nil ? tile : theme.colors.page)
                .overlay { lines(in: line).frame(width: size, height: size * 3 / 4) }
                .overlay {
                    if let wantedRadius {
                        RoundedRectangle(cornerRadius: wantedRadius)
                            .strokeBorder(theme.colors.rule, lineWidth: theme.metrics.hairline)
                    }
                }
                .accessibilityHidden(true)
        }
    }

    /// The smaller it is, the heavier its lines, or they would come out too thin.
    private var weight: String {
        switch size {
        case ..<90: "small"
        case ..<200: "medium"
        default: "large"
        }
    }

    /// The assets are black lines, part-strength shading and, behind a lens, a
    /// white shape that hides the lines under it. Turned over and read as
    /// opacity, black at 12% is the tint's line at 12% and the white shape is
    /// clear, so one asset serves both modes.
    private func lines(in color: Color) -> some View {
        color.opacity(isSold ? 0.6 : wantedRadius == nil ? 1 : 0.72).mask {
            Image("Gear/\(drawing.rawValue)-\(weight)")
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
                GearDrawingView(drawing: drawing, categoryPath: "Photography", size: 56).frame(width: 56, height: 42)
            }
        }
        GearDrawingView(drawing: .range, categoryPath: "Photography", size: 286).frame(height: 236)
    }
    .background(Theme.dark.colors.page)
    .environment(\.theme, .dark)
}
