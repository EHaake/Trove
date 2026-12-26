import SwiftUI

/// Every color the app is allowed to draw with, named for what it means
/// rather than what it looks like. Transcribed from the "Colors" table in
/// `design/tokens.md`; `ThemeColorTokenTests` and `LightThemeColorTokenTests`
/// pin the values, and `ContrastTests` measures every pair the app draws.
///
/// Two palettes, Brass in light and Dusk in dark. No view reaches past this
/// type for a color: `NoHardcodedColorsTests` enforces that.
struct ThemeColors: Sendable {
    /// The screen.
    let page: Color
    /// Sheets and floating messages.
    let raise: Color
    /// A disabled button, the ground of a photo still loading, a bar's track.
    let soft: Color
    /// Text on `soft`. `muted`'s value under a name of its own, so the test
    /// measures the pair the pieces draw.
    let onSoft: Color
    /// Rules and thin outlines.
    let rule: Color

    /// Names and figures.
    let ink: Color
    /// Supporting text.
    let muted: Color
    /// Small caps, unchosen numerals, placeholders. Never on `soft` or `tint`,
    /// where it falls below 4.5 to 1.
    let label: Color

    /// The main action, links, the chosen underline.
    let brass: Color
    let onBrass: Color
    /// A chosen chip.
    let tint: Color
    let onTint: Color

    /// A gain, and the Sell Plan's covered total. Always with a sign or a word.
    let green: Color
    /// A loss, a deletion, a rejected field. The word beside it says which.
    let red: Color

    /// The three swipe fills. The system draws their labels white, so they are
    /// the same in both palettes: white on Dusk's own brass or red is near 2.3
    /// to 1.
    let redFill: Color
    let brassFill: Color
    let neutralFill: Color

    /// A gear drawing's ground and its lines, for each category. `CategoryTints`
    /// says which a category has, and only `GearDrawingView` draws them.
    let tints: [CategoryTint: (tile: Color, line: Color)]

    /// The category bar's swatches, in assignment order: brass and two paler
    /// steps of it. Every later category takes `label`. Green and red stay out,
    /// because they mean a gain and a loss.
    let categorySwatches: [Color]

    /// Never seen: a mask reads it as clear, so it is the same in both palettes.
    static let maskWhite = Color(hex: "#FFFFFF")

    /// The one place a gain or a loss gets its color. Breaking even is neither.
    func color(for difference: GainOrLoss) -> Color {
        switch difference {
        case .gain: green
        case .loss: red
        case .neither: muted
        }
    }
}

extension ThemeColors {
    static let dark = ThemeColors(
        page: Color(hex: "#25221D"),
        raise: Color(hex: "#302C26"),
        soft: Color(hex: "#322E27"),
        onSoft: Color(hex: "#B8AE9D"),
        rule: Color(hex: "#48423A"),

        ink: Color(hex: "#F2ECE1"),
        muted: Color(hex: "#B8AE9D"),
        label: Color(hex: "#A79C8A"),

        brass: Color(hex: "#DBA850"),
        onBrass: Color(hex: "#25221D"),
        tint: Color(hex: "#4D3F27"),
        onTint: Color(hex: "#F7E6C4"),

        green: Color(hex: "#76C892"),
        red: Color(hex: "#EE8D73"),

        redFill: Color(hex: "#A3412A"),
        brassFill: Color(hex: "#86581A"),
        neutralFill: Color(hex: "#6A6153"),

        tints: [
            .brass: (tile: Color(hex: "#383024"), line: Color(hex: "#DDB87A")),
            .slate: (tile: Color(hex: "#2E333A"), line: Color(hex: "#A9BCD8")),
            .green: (tile: Color(hex: "#2D362B"), line: Color(hex: "#A3CBA8")),
            .teal: (tile: Color(hex: "#263737"), line: Color(hex: "#82C6C8")),
            .rose: (tile: Color(hex: "#392D31"), line: Color(hex: "#DBAEBD")),
            .plum: (tile: Color(hex: "#312D39"), line: Color(hex: "#C9AFE5")),
            .olive: (tile: Color(hex: "#39372A"), line: Color(hex: "#CDD096")),
            .clay: (tile: Color(hex: "#3F302C"), line: Color(hex: "#E0A68E")),
            .neutral: (tile: Color(hex: "#302D28"), line: Color(hex: "#B8AE9D")),
        ],

        categorySwatches: [Color(hex: "#DBA850"), Color(hex: "#A07A3B"), Color(hex: "#6E5730")]
    )

    static let light = ThemeColors(
        page: Color(hex: "#FAF7F1"),
        raise: Color(hex: "#FFFDF9"),
        soft: Color(hex: "#F1EBDF"),
        onSoft: Color(hex: "#6A6153"),
        rule: Color(hex: "#DDD3C1"),

        ink: Color(hex: "#211D17"),
        muted: Color(hex: "#6A6153"),
        label: Color(hex: "#756A5A"),

        brass: Color(hex: "#86581A"),
        onBrass: Color(hex: "#FFFBF3"),
        tint: Color(hex: "#F0DFBB"),
        onTint: Color(hex: "#3A280B"),

        green: Color(hex: "#2E6B3F"),
        red: Color(hex: "#A3412A"),

        redFill: Color(hex: "#A3412A"),
        brassFill: Color(hex: "#86581A"),
        neutralFill: Color(hex: "#6A6153"),

        tints: [
            .brass: (tile: Color(hex: "#F4E8D3"), line: Color(hex: "#7A4E14")),
            .slate: (tile: Color(hex: "#E7E9EA"), line: Color(hex: "#44566F")),
            .green: (tile: Color(hex: "#E6ECDF"), line: Color(hex: "#3F6246")),
            .teal: (tile: Color(hex: "#D9ECE9"), line: Color(hex: "#0C6166")),
            .rose: (tile: Color(hex: "#F3E3E6"), line: Color(hex: "#7E475A")),
            .plum: (tile: Color(hex: "#E9E4F2"), line: Color(hex: "#644B76")),
            .olive: (tile: Color(hex: "#E6E7D0"), line: Color(hex: "#5B5813")),
            .clay: (tile: Color(hex: "#F5E1D6"), line: Color(hex: "#8E4E3D")),
            .neutral: (tile: Color(hex: "#F4EEE4"), line: Color(hex: "#6A6153")),
        ],

        categorySwatches: [Color(hex: "#86581A"), Color(hex: "#B98B4C"), Color(hex: "#DDC08E")]
    )
}
