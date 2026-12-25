import SwiftUI

/// Spacing, sizes and corner radii, from the "Metrics" table in
/// `design/tokens.md`. A size that holds text is a least height, never a
/// fixed one.
struct ThemeMetrics: Sendable, Equatable {
    /// From the screen's edge to its content.
    let gutter: CGFloat

    /// Above and below a row's content.
    let rowPadding: CGFloat
    let rowMinHeight: CGFloat
    /// Thumbnail to text.
    let rowGap: CGFloat
    /// How far short of its trailing edge a row's rule stops.
    let rowRuleInset: CGFloat

    /// Above a section.
    let sectionGap: CGFloat
    /// Between a section's rule and its content.
    let sectionRuleGap: CGFloat
    /// The share of the width a detail row's rule crosses.
    let detailRuleShare: CGFloat

    /// Rules and outlines.
    let hairline: CGFloat

    let buttonHeight: CGFloat
    let buttonRadius: CGFloat
    let smallButtonHeight: CGFloat
    let smallButtonRadius: CGFloat
    let chipHeight: CGFloat
    let chipRadius: CGFloat

    let thumbnailSize: CGSize
    let thumbnailRadius: CGFloat
    /// The photo, or the drawing, at the head of a page.
    let photoHeight: CGFloat
    let photoRadius: CGFloat
    let barHeight: CGFloat
    let barRadius: CGFloat
    let checkboxSize: CGFloat

    /// The + button above the tab bar. Its trailing inset is `gutter`.
    let addButtonBottom: CGFloat
    /// Under an empty state, so it sits a little above the true center.
    let emptyStateFoot: CGFloat

    /// The app's one animation curve. Read it through
    /// `motion(reduceMotion:)`.
    private let curve: Animation

    /// The one curve, or nothing under Reduce Motion.
    func motion(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : curve
    }
}

extension ThemeMetrics {
    static let standard = ThemeMetrics(
        gutter: 26,
        rowPadding: 12,
        rowMinHeight: 66,
        rowGap: 13,
        rowRuleInset: 100,
        sectionGap: 38,
        sectionRuleGap: 14,
        detailRuleShare: 0.62,
        hairline: 1,
        buttonHeight: 48,
        buttonRadius: 24,
        smallButtonHeight: 36,
        smallButtonRadius: 18,
        chipHeight: 38,
        chipRadius: 19,
        thumbnailSize: CGSize(width: 56, height: 42),
        thumbnailRadius: 8,
        photoHeight: 236,
        photoRadius: 12,
        barHeight: 5,
        barRadius: 3,
        checkboxSize: 24,
        addButtonBottom: 24,
        emptyStateFoot: 48,
        curve: .timingCurve(0.2, 0.7, 0.2, 1, duration: 0.2)
    )
}
