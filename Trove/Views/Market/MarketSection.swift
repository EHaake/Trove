import SwiftUI

/// What the five market intents do, handed over as one value so the two
/// detail screens wire the section the same way and the compiler checks
/// that they did (plan §6). Change match… is `find` over an existing
/// match — the view models make it one intent, and the two identifiers
/// stay separate only because they are separate targets on screen.
struct MarketSectionActions {
    let find: () -> Void
    /// `async` because the refresh awaits the network; the button drives it
    /// from a `Task`, which is the only place this view does anything but
    /// draw.
    let refresh: () async -> Void
    let adopt: () -> Void
    let changeMatch: () -> Void
    let removeMatch: () -> Void
}

/// The Market block on both detail screens (spec 002, plan §6;
/// `design/tokens.md`, "Market section").
///
/// A section like the others, with a figure smaller than the page's own:
/// Reverb's asking price must never out-shout the person's (spec P1).
///
/// Every state it can be in comes from the view model as
/// `MarketSectionState` — nothing here decides what a reading *is*, only
/// how it is set. Every word comes from `MarketCopy`; this file may not
/// contain a string literal with a space in it, and `MarketVocabularyTests`
/// holds it to that, so no copy can reach the screen without passing the
/// vocabulary scan.
///
/// `now` is a parameter rather than `Date.now` read inside, so the age
/// lines are pinnable by a test and by the render harness.
struct MarketSection: View {
    let state: MarketSectionState
    var activity: MarketActivity?
    var notice: MarketNotice?
    /// The item's own year (spec Decision 29) — the source line's third
    /// part, and the year the all-years line names when it has no other.
    var year: Int?
    /// A wanted item adopts an *estimated cost* and reads the "used" wording
    /// — or "new", when the figure shown was read from new stock (020, Q4:
    /// the figure says which, not the item); an owned one adopts its value
    /// (spec P6, plan Q7).
    let isWanted: Bool
    let canRefresh: Bool
    let canAdopt: Bool
    var now: Date = .now
    let actions: MarketSectionActions

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize

    /// The section's own rhythm, from `tokens.md`'s Market table: the gap
    /// between reading rows, the one between things side by side, the tighter
    /// one under the source line, the tap target every action carries, and
    /// the overhangs that keep those 44pt targets from stretching the rhythm
    /// they sit in.
    fileprivate static let rowGap: CGFloat = 12
    fileprivate static let gap: CGFloat = 8
    fileprivate static let tightGap: CGFloat = 4
    fileprivate static let hitHeight: CGFloat = TroveButtonStyle.tapHeight
    fileprivate static let linkGap: CGFloat = 5
    fileprivate static let linkOverhang: CGFloat = 8
    fileprivate static let textButtonOverhang: CGFloat = 6
    fileprivate static let proseLineSpacing: CGFloat = 3

    var body: some View {
        DetailSection(title: MarketCopy.sectionTitle) {
            VStack(alignment: .leading, spacing: Self.rowGap) {
                switch state {
                case .unmatched:
                    findButton
                case .matched(let display):
                    matched(display)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        // `.contain`, not `.combine`: criterion 20 asks for the figure, the
        // count, the spread and the age to read as parts of one section,
        // each with its own label, rather than as a single run-on sentence
        // the way a list row reads.
        .accessibilityElement(children: .contain)
    }

    // MARK: - Matched

    @ViewBuilder
    private func matched(_ display: MarketMatchDisplay) -> some View {
        sourceBlock(display)
        reading(display)
        if let webURL = display.webURL {
            MarketReverbLink(url: webURL)
        }
        if let noticeLine {
            Text(noticeLine)
                .font(theme.typography.note)
                .foregroundStyle(theme.colors.red)
                .lineSpacing(Self.proseLineSpacing)
                .fixedSize(horizontal: false, vertical: true)
        }
        actionRows
    }

    /// "On Reverb · {title} · {year}", and — only over a figure that is
    /// actually shown — the all-years line beneath it (Amendment A). A
    /// withheld reading after the same fallback says "too few listings in
    /// this condition" already; stacking both would say it twice.
    private func sourceBlock(_ display: MarketMatchDisplay) -> some View {
        VStack(alignment: .leading, spacing: Self.tightGap) {
            MarketQuietLine(text: MarketCopy.sourceLine(title: display.title, year: year))
            if case .current(let figure) = display.reading,
               figure.isAllYearsFallback,
               let narrowedYear = figure.yearFilter ?? year {
                MarketQuietLine(text: MarketCopy.allYearsFallback(year: narrowedYear, basis: figure.listingBasis(isWanted: isWanted)))
            }
        }
    }

    @ViewBuilder
    private func reading(_ display: MarketMatchDisplay) -> some View {
        switch display.reading {
        case .none:
            sentence(MarketCopy.notRefreshedHere)

        case .current(let figure):
            if let medianCents = figure.medianCents {
                MarketFigureRow(medianCents: medianCents, count: figure.count)
            }
            StackingRow(alignment: .firstTextBaseline, spacing: Self.rowGap) {
                if let lowCents = figure.lowCents, let highCents = figure.highCents {
                    MarketSpreadLine(lowCents: lowCents, highCents: highCents)
                        .layoutPriority(1)
                }
                ageLine(fetchedAt: figure.fetchedAt)
            }

        case .withheld(let figure):
            sentence(MarketCopy.withheld(usedLowCents: figure.usedLowCents, basis: figure.listingBasis(isWanted: isWanted)))
            // At the right edge even with no spread to sit beside, so a
            // withheld reading still says when it was taken.
            ageLine(fetchedAt: figure.fetchedAt)

        case .stale(let fetchedAt):
            StackingRow(alignment: .firstTextBaseline, spacing: Self.rowGap) {
                sentence(MarketCopy.refreshDue)
                    .layoutPriority(1)
                ageLine(fetchedAt: fetchedAt)
            }
        }
    }

    private func ageLine(fetchedAt: Date) -> some View {
        Text(MarketCopy.age(fetchedAt: fetchedAt, at: now))
            .font(theme.typography.italic)
            .foregroundStyle(theme.colors.muted)
            .frame(maxWidth: .infinity, alignment: typeSize.isAccessibilitySize ? .leading : .trailing)
            .accessibilityLabel(MarketCopy.ageAccessibilityLabel(fetchedAt: fetchedAt, at: now))
    }

    /// A reading that says something instead of showing a figure.
    private func sentence(_ text: String) -> some View {
        Text(text)
            .font(theme.typography.body)
            .foregroundStyle(theme.colors.muted)
            .lineSpacing(Self.proseLineSpacing)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var noticeLine: String? {
        guard let notice else { return nil }
        switch notice {
        case .unreachable(let lastFetchedAt):
            guard let lastFetchedAt else { return MarketCopy.unreachableNoFigure }
            return MarketCopy.unreachable(fetchedAt: lastFetchedAt, at: now)
        case .rateLimited:
            return MarketCopy.rateLimited
        case .productGone:
            return MarketCopy.productGone
        }
    }

    // MARK: - Actions

    private var actionRows: some View {
        VStack(alignment: .leading, spacing: Self.gap) {
            StackingRow(spacing: Self.gap) {
                refreshButton
                if showsAdopt { adoptButton }
            }
            matchActions
        }
    }

    /// Whether the adopt button has a place in the row — a property of the
    /// *reading*, not of `canAdopt`, so a refresh in flight dims the button
    /// rather than removing it and relaying the row out mid-tap.
    private var showsAdopt: Bool {
        guard case .matched(let display) = state, case .current = display.reading else { return false }
        return true
    }

    private var isRefreshing: Bool { activity == .refreshing }

    private var findButton: some View {
        Button(MarketCopy.findOnReverb, action: actions.find)
            .buttonStyle(TroveButtonStyle(.small(solid: false)))
            .accessibilityIdentifier("market.find")
    }

    /// Outlined, because it fetches rather than writing anything of the
    /// person's (the button rule in `tokens.md`). Disabled inside the hour
    /// with the hint that says why — every state that disables it also
    /// draws an age line, so it never reads as broken (plan Q8).
    private var refreshButton: some View {
        Button {
            Task { await actions.refresh() }
        } label: {
            HStack(spacing: Self.gap) {
                if isRefreshing {
                    ProgressView()
                        .controlSize(.small)
                        .tint(theme.colors.onSoft)
                }
                Text(MarketCopy.refresh)
            }
            // Hugs its words beside the adopt button, and fills a row of its
            // own.
            .frame(maxWidth: showsAdopt && !typeSize.isAccessibilitySize ? nil : .infinity)
        }
        .buttonStyle(TroveButtonStyle(.outline))
        .disabled(!canRefresh)
        .accessibilityHint(refreshHint)
        .accessibilityIdentifier("market.refresh")
    }

    /// The only filled button in the section: it is the only one that
    /// writes the person's own number (`tokens.md`'s button rule).
    private var adoptButton: some View {
        Button(action: actions.adopt) {
            Text(isWanted ? MarketCopy.useAsEstimatedCost : MarketCopy.useAsMyValue)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(TroveButtonStyle(.solid))
        .disabled(!canAdopt)
        .accessibilityIdentifier("market.adopt")
    }

    /// Two plain text buttons, not a menu: two items don't earn a menu, and
    /// a menu here would put a destructive-ish action one tap further away
    /// than the design draws it.
    private var matchActions: some View {
        StackingRow(spacing: Self.gap) {
            Button(action: actions.changeMatch) {
                Text(MarketCopy.changeMatch).multilineTextAlignment(.leading)
            }
            .buttonStyle(TroveButtonStyle(.text))
            .accessibilityIdentifier("market.changeMatch")
            .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: actions.removeMatch) {
                Text(MarketCopy.removeMatch)
                    .foregroundStyle(theme.colors.red)
                    .multilineTextAlignment(.leading)
            }
            .buttonStyle(TroveButtonStyle(.text))
            .accessibilityIdentifier("market.removeMatch")
        }
        // At the accessibility sizes the words fill their height.
        .padding(.vertical, typeSize.isAccessibilitySize ? 0 : -Self.textButtonOverhang)
    }

    /// Only the within-the-hour refusal has something to explain: while a
    /// refresh is in flight the spinner says it, and an unmatched item
    /// draws no Refresh at all.
    private var refreshHint: String {
        !canRefresh && !isRefreshing ? MarketCopy.refreshWithinHourHint : ""
    }
}

/// The section's figure line — `$1,450 · 12 listed` — as three elements:
/// the figure in a row's size, below the person's own two (never brass), and
/// the dot hidden from VoiceOver so the count reads as its own phrase. Stacked
/// at the accessibility sizes, they need no dot.
///
/// Lifted out of `MarketSection` at T024, because the value step draws the
/// same figure above its slider (plan Amendment B, "the figure as the
/// section draws it"). It stays in this file so the section's own copy scan
/// still sees every `MarketCopy` symbol the figure reads.
struct MarketFigureRow: View {
    let medianCents: Int
    let count: Int

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        StackingRow(alignment: .firstTextBaseline, spacing: MarketSection.gap) {
            Text(MarketCopy.median(cents: medianCents))
                .font(theme.typography.rowFigure)
                .foregroundStyle(theme.colors.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .layoutPriority(1)
                .accessibilityLabel(MarketCopy.figureAccessibilityLabel(medianCents: medianCents))
            if !typeSize.isAccessibilitySize {
                Text(MarketCopy.separator)
                    .font(theme.typography.italic)
                    .foregroundStyle(theme.colors.muted)
                    .accessibilityHidden(true)
            }
            Text(MarketCopy.listed(count: count))
                .font(theme.typography.italic)
                .foregroundStyle(theme.colors.muted)
                .accessibilityLabel(MarketCopy.countAccessibilityLabel(count))
        }
    }
}

/// The **true** spread, `$1,100–$2,000` — the section's reading line and,
/// since T024, the value step's, where it is deliberately the true low and
/// high rather than the slider's trimmed ends (spec Decision 36).
struct MarketSpreadLine: View {
    let lowCents: Int
    let highCents: Int

    @Environment(\.theme) private var theme

    var body: some View {
        Text(MarketCopy.spread(lowCents: lowCents, highCents: highCents))
            .font(theme.typography.italic)
            .foregroundStyle(theme.colors.muted)
            .accessibilityLabel(
                MarketCopy.spreadAccessibilityLabel(lowCents: lowCents, highCents: highCents)
            )
    }
}

/// A line of quiet prose in the market's own register — the source line,
/// the all-years line, the value step's guidance.
struct MarketQuietLine: View {
    let text: String

    @Environment(\.theme) private var theme

    var body: some View {
        Text(text)
            .font(theme.typography.italic)
            .foregroundStyle(theme.colors.muted)
            .lineSpacing(MarketSection.proseLineSpacing)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// The link out to the matched product (spec criterion 4, Decision 28's
/// sibling on the picker's cards).
///
/// A SwiftUI `Link`, so VoiceOver announces it with the `.isLink` trait and
/// the hint says where it goes — a `Button` calling `openURL` would look
/// identical and read as an in-place action. Its own type so the render
/// test can sample its ink alone: whether `.buttonStyle(.plain)` or the
/// environment's tint would have styled it is measured, not assumed.
struct MarketReverbLink: View {
    let url: URL

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .subheadline) private var arrowSize: CGFloat = 11

    var body: some View {
        Link(destination: url) {
            HStack(spacing: MarketSection.linkGap) {
                Text(MarketCopy.viewOnReverb)
                    .font(theme.typography.textButton)
                    .multilineTextAlignment(.leading)
                Image(systemName: "arrow.up.right")
                    .font(.system(size: arrowSize, weight: .medium))
                    .accessibilityHidden(true)
            }
            .foregroundStyle(theme.colors.brass)
            .frame(minHeight: MarketSection.hitHeight)
            .contentShape(Rectangle())
        }
        .padding(.vertical, typeSize.isAccessibilitySize ? 0 : -MarketSection.linkOverhang)
        .accessibilityLabel(MarketCopy.viewOnReverb)
        .accessibilityHint(MarketCopy.reverbLinkHint)
        .accessibilityIdentifier("market.link")
    }
}
