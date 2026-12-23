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
    /// No role on screen: every serif role is an italic, a Subhead or a
    /// Display. It is for the PDF, which takes the new faces at `025` T019.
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
    /// Page titles: the lists, an item, a category's Overview.
    let title: Font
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
}

extension ThemeTypography {
    /// Each style is chosen for how fast it grows, not for its own size: the
    /// largest figures take `largeTitle`, which grows least, so money still
    /// fits a phone at the largest text size. `eyebrow` takes `title2` because
    /// tracked capitals are wide.
    ///
    /// Source Serif's digits are one width already. Inter's are only when
    /// asked, and three Inter roles ask: `body` for the dates on a detail
    /// page, `eyebrow` for the dates and totals down a list, and `button` for
    /// the amount that changes under the market slider. The others don't,
    /// because the same switch widens Inter's hyphen, which shows in a name
    /// like "NT1-A".
    static let standard = ThemeTypography(
        total: font(.serifDisplay, size: 58, relativeTo: .largeTitle),
        title: font(.serifDisplay, size: 36, relativeTo: .largeTitle),
        figure: font(.serifSubhead, size: 26, relativeTo: .title),
        heading: font(.serifSubhead, size: 25, relativeTo: .title),
        numeral: font(.serifSubhead, size: 27, relativeTo: .title),
        stat: font(.serifSubhead, size: 23, relativeTo: .title2),
        rowFigure: font(.serifSubhead, size: 19, relativeTo: .title3),
        moneyInput: font(.serifSubhead, size: 19, relativeTo: .title3),
        italic: font(.serifItalic, size: 14.5, relativeTo: .subheadline),
        rowItalic: font(.serifItalic, size: 13, relativeTo: .footnote),
        marginNumber: font(.serifItalic, size: 11, relativeTo: .caption2),
        rowTitle: font(.sansMedium, size: 15, relativeTo: .subheadline),
        button: font(.sansMedium, size: 15, relativeTo: .subheadline).monospacedDigit(),
        buttonSmall: font(.sansMedium, size: 13.5, relativeTo: .footnote),
        textButton: font(.sansMedium, size: 14.5, relativeTo: .subheadline),
        body: font(.sansRegular, size: 15, relativeTo: .subheadline).monospacedDigit(),
        chip: font(.sansRegular, size: 14, relativeTo: .subheadline),
        note: font(.sansRegular, size: 14.5, relativeTo: .subheadline),
        input: font(.sansRegular, size: 17, relativeTo: .body),
        eyebrow: font(.sansSemiBold, size: EyebrowStyle.size, relativeTo: EyebrowStyle.growsLike).monospacedDigit(),
        glassLabel: font(.sansMedium, size: 11, relativeTo: .caption2)
    )
}

// MARK: - Interim aliases (025)

/// The names the screens not yet converted still use, each drawing a new
/// role. `025` T019 deletes this extension, so the compiler proves no use is
/// left. New code never names one.
extension ThemeTypography {
    /// A category's Overview takes `title` once its path can wrap. At `title`'s
    /// size today, "Music, Guitars, Electric" breaks in the middle of a word.
    var screenTitle: Font { heading }
    var listTitle: Font { title }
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

    /// The dial's numeral, sized from the dial itself: a 40 pt dial in a row
    /// and a 130 pt one on the detail screen can't share one size.
    func dialNumeral(diameter: CGFloat) -> Font {
        Self.font(.serifSubhead, size: max(diameter * 0.30, 11), relativeTo: .title)
    }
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
