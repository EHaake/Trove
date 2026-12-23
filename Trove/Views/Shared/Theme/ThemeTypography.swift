import SwiftUI

/// The seven faces the app ships, by PostScript name (`design/tokens.md`,
/// "Typography"). Source Serif's optical size follows the role: Display from
/// 36 pt, Subhead from 19 to 27, Regular and It below.
///
/// `Font.custom` falls back to the system font without a word when a name is
/// wrong or its file isn't in `UIAppFonts` (`Config/Info.plist`), so
/// `FontRegistrationTests` checks every case.
///
/// `nonisolated` because the PDF is composed off the main actor.
nonisolated enum FontFace: String, CaseIterable, Sendable {
    case sansRegular = "Inter-Regular"
    case sansMedium = "Inter-Medium"
    case sansSemiBold = "Inter-SemiBold"
    /// `barTitle` on screen, and the PDF, which takes the new faces at `025`
    /// T019.
    case serifRegular = "SourceSerif4-Regular"
    case serifItalic = "SourceSerif4-It"
    case serifSubhead = "SourceSerif4Subhead-Regular"
    case serifDisplay = "SourceSerif4Display-Regular"
}

/// Named type roles, from the "Typography" table in `design/tokens.md`. Views
/// ask for `theme.typography.rowTitle`, never for a point size. Every role
/// follows the iPhone's text-size setting (`TypeGrowthTests`).
struct ThemeTypography: Sendable, Equatable {
    /// The Overview's total, and only that.
    let total: Font
    /// A page's title, on up to two lines. Drawn through `PageTitle`.
    let title: Font
    /// A name too long for `title`, and the titles that share a line with
    /// their controls.
    let titleLong: Font
    /// The small title of a scrolled header.
    let barTitle: Font
    /// A large figure.
    let figure: Font
    /// A heading, and the TROVE wordmark.
    let heading: Font
    /// The rating numerals.
    let numeral: Font
    /// A figure in a pair.
    let stat: Font
    /// A row's money.
    let rowFigure: Font
    /// A money field.
    let moneyInput: Font

    /// Supporting lines.
    let italic: Font
    /// A row's supporting line.
    let rowItalic: Font
    /// The number beside a row.
    let marginNumber: Font

    /// Names in rows.
    let rowTitle: Font
    let button: Font
    let buttonSmall: Font
    /// Text buttons and links.
    let textButton: Font
    let body: Font
    let chip: Font
    let note: Font
    /// Text fields.
    let input: Font
    /// Small caps. Drawn through `eyebrow(color:)`, which adds the capitals
    /// and the tracking.
    let eyebrow: Font
    /// The labels on the glass header controls.
    let glassLabel: Font

    /// The one way a role is made. The size is the one at the default text
    /// size, and the font grows from there at `style`'s own rate. SwiftUI
    /// reads the setting itself, so an open screen updates.
    static func font(_ face: FontFace, size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        .custom(face.rawValue, size: size, relativeTo: style)
    }

    private static func font(_ face: FontFace, _ role: SerifRole) -> Font {
        font(face, size: role.size, relativeTo: role.growsLike)
    }
}

extension ThemeTypography {
    /// Each style is chosen for how fast it grows, not for its own size: the
    /// largest figures take `largeTitle`, which grows least, so money still
    /// fits a phone at the largest text size. `eyebrow` takes `title2` because
    /// tracked capitals are wide.
    ///
    /// Source Serif's digits are one width already. Inter's are only when
    /// asked, and two Inter roles ask: `eyebrow` for the dates and totals down
    /// a list, and `button` for the amount that changes under the market
    /// slider. The others don't, because the same switch widens Inter's
    /// hyphen, which shows in prose and in a name like "NT1-A".
    static let standard = ThemeTypography(
        total: font(.serifDisplay, .total),
        title: font(.serifDisplay, .title),
        titleLong: font(.serifDisplay, .titleLong),
        barTitle: font(.serifRegular, size: 18, relativeTo: .subheadline),
        figure: font(.serifSubhead, .figure),
        heading: font(.serifSubhead, .heading),
        numeral: font(.serifSubhead, size: 27, relativeTo: .title),
        stat: font(.serifSubhead, .stat),
        rowFigure: font(.serifSubhead, .rowFigure),
        moneyInput: font(.serifSubhead, size: 19, relativeTo: .title3),
        italic: font(.serifItalic, size: 14.5, relativeTo: .subheadline),
        rowItalic: font(.serifItalic, size: 13, relativeTo: .footnote),
        marginNumber: font(.serifItalic, size: 11, relativeTo: .caption2),
        rowTitle: font(.sansMedium, size: 15, relativeTo: .subheadline),
        button: font(.sansMedium, size: 15, relativeTo: .subheadline).monospacedDigit(),
        buttonSmall: font(.sansMedium, size: 13.5, relativeTo: .footnote),
        textButton: font(.sansMedium, size: 14.5, relativeTo: .subheadline),
        body: font(.sansRegular, size: 15, relativeTo: .subheadline),
        chip: font(.sansRegular, size: 14, relativeTo: .subheadline),
        note: font(.sansRegular, size: 14.5, relativeTo: .subheadline),
        input: font(.sansRegular, size: 17, relativeTo: .body),
        eyebrow: font(.sansSemiBold, size: EyebrowStyle.size, relativeTo: EyebrowStyle.growsLike).monospacedDigit(),
        glassLabel: font(.sansMedium, size: 11, relativeTo: .caption2)
    )
}

// MARK: - Serif roles

/// A serif role with what comes with its font: the tracking and the line
/// height, both shares of the type (`design/tokens.md`, "Typography").
struct SerifRole {
    let font: KeyPath<ThemeTypography, Font>
    let size: CGFloat
    let growsLike: Font.TextStyle
    let tracking: CGFloat
    let lineHeight: CGFloat
    /// How far the text starts left of its place. A large letter has room of
    /// its own at the left, and would stand inside the gutter.
    var hang: CGFloat = 0

    /// How far the letters move up in their line. SwiftUI puts the baseline of
    /// a line with a set height one type size under its top, so in a tight one
    /// the letters hang out at the bottom. The prototype centers them: half the
    /// line and half of Source Serif's ascent less its descent, 1.036 and 0.335.
    var rise: CGFloat { 1 - (lineHeight / 2 + (1.036 - 0.335) / 2) }

    static let total = SerifRole(font: \.total, size: 58, growsLike: .largeTitle, tracking: -0.03, lineHeight: 1, hang: 2)
    static let title = SerifRole(font: \.title, size: 47, growsLike: .largeTitle, tracking: -0.022, lineHeight: 1.02, hang: 2)
    static let titleLong = SerifRole(font: \.titleLong, size: 36, growsLike: .largeTitle, tracking: -0.022, lineHeight: 1.02, hang: 2)
    static let figure = SerifRole(font: \.figure, size: 26, growsLike: .title, tracking: -0.012, lineHeight: 1.1)
    static let heading = SerifRole(font: \.heading, size: 25, growsLike: .title, tracking: -0.012, lineHeight: 1.15)
    static let stat = SerifRole(font: \.stat, size: 23, growsLike: .title2, tracking: -0.012, lineHeight: 1.15)
    static let rowFigure = SerifRole(font: \.rowFigure, size: 19, growsLike: .title3, tracking: -0.012, lineHeight: 1.2)
}

private struct SerifStyle: ViewModifier {
    let role: SerifRole

    @Environment(\.theme) private var theme
    /// Tracking is a length, so it grows here by hand. The type is what is
    /// scaled, since a metric is rounded and the tracking is under a point.
    @ScaledMetric private var size: CGFloat

    init(role: SerifRole) {
        self.role = role
        _size = ScaledMetric(wrappedValue: role.size, relativeTo: role.growsLike)
    }

    func body(content: Content) -> some View {
        content
            .font(theme.typography[keyPath: role.font])
            .tracking(size * role.tracking)
            .lineHeight(.multiple(factor: role.lineHeight))
            // Padding, so that a row lined up on its baselines follows.
            .padding(.top, -size * role.rise)
            .padding(.bottom, size * role.rise)
            .padding(.leading, -role.hang)
    }
}

extension View {
    /// A serif title, heading or figure: the font, its tracking and its line
    /// height, as `eyebrow(color:)` is for small caps.
    func serif(_ role: SerifRole) -> some View {
        modifier(SerifStyle(role: role))
    }
}

// MARK: - Interim aliases (025)

/// The names the screens not yet converted still use, each drawing a new
/// role. `025` T019 deletes this extension, so the compiler proves no use is
/// left. New code never names one.
extension ThemeTypography {
    /// A category's Overview takes `title` once its path can wrap. At
    /// `titleLong`'s size today, "Music, Guitars, Electric" breaks in the middle of a word.
    var screenTitle: Font { heading }
    var listTitle: Font { titleLong }
    var heroFigureDashboard: Font { total }
    var heroFigureSymbol: Font { figure }
    var wordmark: Font { heading }
    var heroFigure: Font { figure }
    var heroFigureSecondary: Font { stat }
    var formInput: Font { input }
    var emptyStateTitle: Font { heading }
    var buttonProminent: Font { button }
    var buttonCompact: Font { textButton }
    var secondary: Font { note }
    var monoValue: Font { rowFigure }
    var monoMeta: Font { rowItalic }
    var monoLabel: Font { eyebrow }
}

/// The three old families, which only the PDF still draws with. `025` T019
/// moves it to `FontFace` and deletes this with the files.
///
/// `nonisolated` because `PDFComposer` resolves these names off the main
/// actor.
nonisolated enum FontFamily: Sendable {
    case display
    case body
    case mono

    /// The actual face for a weight, rather than one face with `.weight()`
    /// applied on top, which would draw an approximation.
    func postScriptName(for weight: Font.Weight) -> String {
        switch self {
        case .display:
            "Archivo-SemiBold"
        case .body:
            switch weight {
            case .semibold: "IBMPlexSans-SemiBold"
            case .medium: "IBMPlexSans-Medium"
            default: "IBMPlexSans-Regular"
            }
        case .mono:
            switch weight {
            case .medium: "IBMPlexMono-Medium"
            default: "IBMPlexMono-Regular"
            }
        }
    }
}
