import SwiftUI

/// The credit beneath a stock photo (`005` criteria 3 and 11), on two lines of
/// its own: "Photo: {author} · {license}", then "Wikimedia Commons" with an arrow,
/// which opens the photo's page there. The words are `StockPhotoCopy`'s.
///
/// Nothing limits its lines: a long author wraps whole and is never cut, which
/// the license requires. The link is a run of its text, so it can wrap too, and
/// a run can't carry a hint. So VoiceOver gets the whole credit as one `Link`
/// instead, worded as the PDF has it.
struct StockPhotoCredit: View {
    /// Which credit this is. `.full` is the linked one under the photo;
    /// `.compact` is the grid cell's `author · licence`, with no link and no
    /// "Photo:" prefix.
    enum Style { case full; case compact }

    let attribution: StockPhotoAttribution
    var style: Style = .full

    @Environment(\.theme) private var theme

    var body: some View {
        switch style {
        case .full:
            full
        case .compact:
            compact
        }
    }

    private var full: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(Self.creditLine(attribution, theme: theme))
            Text("\(Text(Self.source(attribution)))\(Text(Image(systemName: "arrow.up.right")).foregroundStyle(theme.colors.brass))")
                .tint(theme.colors.brass)
        }
        // The arrow takes its size from this one too.
        .font(theme.typography.rowItalic)
        .accessibilityRepresentation {
            Link(destination: attribution.sourceURL) {
                Text(StockPhotoCopy.credit(author: attribution.author, licenseName: attribution.licenseName))
            }
            .accessibilityHint(StockPhotoCopy.creditLinkHint)
            .accessibilityIdentifier("stockphoto.credit.link")
        }
    }

    static func creditLine(_ attribution: StockPhotoAttribution, theme: Theme) -> AttributedString {
        var line = AttributedString(StockPhotoCopy.creditLine(author: attribution.author, licenseName: attribution.licenseName))
        line.foregroundColor = theme.colors.muted
        if let dot = line.range(of: StockPhotoCopy.creditSeparator, options: .backwards) {
            line[dot.upperBound...].foregroundColor = theme.colors.label
        }
        return line
    }

    /// The link, which takes the tint, and what its arrow's own margin leaves of
    /// the 4 pt between them.
    static func source(_ attribution: StockPhotoAttribution) -> AttributedString {
        var source = AttributedString(StockPhotoCopy.creditSource)
        source.link = attribution.sourceURL
        source[source.index(beforeCharacter: source.endIndex)...].kern = 1.5
        return source
    }

    /// The grid cell's credit: the author takes the slack and truncates, a
    /// quiet separator, and the licence in mono that never shrinks. No link,
    /// no "Photo:" prefix — the whole cell is the tap target, and the source
    /// link lives on the detail hero (item C of T008's brief). The `lineLimit`
    /// here is T008's deliberate call for the grid, not the hero's rule.
    private var compact: some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            Text(attribution.author)
                .font(theme.typography.secondary)
                .foregroundStyle(theme.colors.textLabelSecondary)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)

            Text(StockPhotoCopy.creditSeparator)
                .font(theme.typography.secondary)
                .foregroundStyle(theme.colors.textQuiet)
                .padding(.horizontal, Self.compactSeparatorPadding)

            Text(attribution.licenseName)
                .font(theme.typography.monoMeta)
                .foregroundStyle(theme.colors.textMonoMeta)
                .fixedSize(horizontal: true, vertical: false)
        }
    }

    /// The `·`'s side padding in the compact form (the artboard's `5px`).
    private static let compactSeparatorPadding: CGFloat = 5
}

#Preview {
    ZStack {
        Theme.dark.colors.background.ignoresSafeArea()
        StockPhotoCredit(
            attribution: StockPhotoAttribution(
                author: "Rama, Wikimedia Commons, Cc-by-sa-2.0-fr",
                licenseName: "CC BY-SA 2.0 FR",
                sourceURL: URL(string: "https://commons.wikimedia.org/wiki/File:Example.jpg")!
            )
        )
        .padding(Theme.dark.metrics.screenGutter)
    }
    .environment(\.theme, .dark)
}
