import SwiftUI

/// The import review — everything an import would change, on a screen of its
/// own, before anything is written (021, plan §14; spec Decision 25). One view
/// for both lists: `ImportReviewContent` words every part, and this only lays
/// it out.
///
/// The bar and the notice don't scroll, so Import and Cancel stay in reach
/// however long the file is, and a notice raised by a tap on Import is seen
/// from the bottom of the list too.
struct ImportReviewView: View {
    let content: ImportReviewContent
    /// The notice on the review that is up now, for VoiceOver alone; nil once
    /// the import is through. Not read from `content`, which as the screen
    /// slides away may be an older review with a notice of its own.
    let liveNotice: String?
    /// True from the tap on Import until the write ends. The list's own busy
    /// badge is behind this screen, so Import carries the spinner.
    let isImporting: Bool
    let confirm: () -> Void
    let cancel: () -> Void

    @State private var scroll = HeaderScroll()

    /// The screen's content, which the title's place is measured from.
    private static let pageID = "page"

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    PageTitle(content.title)
                        .accessibilityAddTraits(.isHeader)
                        .onGeometryChange(for: CGFloat.self) { $0.frame(in: .named(Self.pageID)).maxY } action: {
                            scroll.titleBottom = $0
                        }
                    // Flat, a row per update or line: a stack per section
                    // would build every row of the file at once. Keyed by
                    // position, as two items can share a name. Rows went
                    // missing once, in a scratch copy where several
                    // `ForEach`es here reused the same positions; it hasn't
                    // been reproduced since. One array with unique ids
                    // avoids the question.
                    LazyVStack(alignment: .leading, spacing: Self.lineGap) {
                        ForEach(Array(Self.rows(for: content).enumerated()), id: \.offset) { _, row in
                            view(for: row)
                        }
                    }
                }
                .padding(.horizontal, theme.metrics.gutter)
                .padding(.top, content.notice == nil ? -2 : 18)
                .padding(.bottom, theme.metrics.sectionGap)
                .coordinateSpace(.named(Self.pageID))
            }
            .scrollEdgeEffectHidden(true, for: .top)
            .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y + $0.contentInsets.top } action: { _, distance in
                scroll.distance = distance
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                pinnedNotice.barGround(scroll)
            }
            .background(theme.colors.page, ignoresSafeAreaEdges: .all)
            .navigationTitle(content.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    CancelButton(
                        label: content.offersImport ? ImportCopy.cancelButton : ImportCopy.closeButton, action: cancel
                    )
                    .disabled(isImporting)
                    // The bar keeps its items nearer the edge than the gutter,
                    // and would break the word over two lines.
                    .fixedSize()
                    .padding(.leading, 10)
                }
                .sharedBackgroundVisibility(.hidden)
                ToolbarItem(placement: .principal) {
                    BarTitle(text: content.title, scroll: scroll)
                }
                if content.offersImport {
                    ToolbarItem(placement: .topBarTrailing) { importButton.fixedSize().padding(.trailing, 10) }
                        .sharedBackgroundVisibility(.hidden)
                }
            }
        }
        // The end of an import, not the notice's value: the same notice twice
        // running is still news.
        .onChange(of: isImporting) { _, isImporting in
            guard !isImporting, let liveNotice else { return }
            AccessibilityNotification.Announcement(liveNotice).post()
        }
    }

    private var importButton: some View {
        Button(action: confirm) {
            Group {
                if isImporting {
                    ProgressView().tint(color(.action))
                } else {
                    Text(ImportCopy.importButton)
                        .font(theme.typography.button)
                        .foregroundStyle(color(.action))
                }
            }
            .frame(minWidth: TroveButtonStyle.tapHeight, minHeight: TroveButtonStyle.tapHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(isImporting)
        .accessibilityLabel(ImportCopy.importButton)
    }

    @ViewBuilder
    private var pinnedNotice: some View {
        if let notice = content.notice {
            Text(notice)
                .font(theme.typography.rowTitle)
                .foregroundStyle(color(.primary))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, theme.metrics.gutter)
                .padding(.top, 2)
                .padding(.bottom, 12)
                // Where the bar's own comes once the review has scrolled.
                .overlay(alignment: .bottom) {
                    theme.colors.rule
                        .frame(height: theme.metrics.hairline)
                        .offset(y: theme.metrics.hairline)
                }
        } else {
            Color.clear.frame(height: 0)
        }
    }

    // MARK: - Rows

    enum Row: Equatable {
        case heading(String)
        case line(String, Ink)
        case update(ImportReview.Update)
        /// Between one entry of a section and the next.
        case itemRule
        /// Above a section's heading.
        case sectionRule
    }

    /// The whole screen in the spec's order. A section with nothing in it has
    /// no heading, and the first thing on the screen has no rule above it. The
    /// counts are one summary, so nothing divides their lines.
    static func rows(for content: ImportReviewContent) -> [Row] {
        var rows: [Row] = content.counts.map { .line($0, .body) }
        func addSection(_ title: String, _ entries: [Row]) {
            guard !entries.isEmpty else { return }
            if !rows.isEmpty { rows.append(.sectionRule) }
            rows.append(.heading(title))
            rows += entries.map { [$0] }.joined(separator: [.itemRule])
        }
        addSection(ImportCopy.updatedHeading, content.updates.map { .update($0) })
        addSection(ImportCopy.addedHeading, content.added.map { .line($0, .primary) })
        addSection(ImportCopy.skippedHeading, content.skipped.map { .line($0, .body) })
        // No rule above it: with one it would read as another skipped row.
        if let hint = content.skippedHint { rows.append(.line(hint, .body)) }
        addSection(ImportCopy.notesHeading, content.notes.map { .line($0, .body) })
        return rows
    }

    @ViewBuilder
    private func view(for row: Row) -> some View {
        switch row {
        case .heading(let title):
            Text(title)
                .eyebrow(color: color(.heading))
                .padding(.bottom, 4)
                .accessibilityAddTraits(.isHeader)
        case .line(let text, let ink):
            Text(text)
                .font(ink == .primary ? theme.typography.rowTitle : theme.typography.body)
                .foregroundStyle(color(ink))
        case .update(let update):
            updateRow(update)
        case .itemRule:
            rule(height: theme.metrics.hairline, above: theme.metrics.rowPadding, below: theme.metrics.rowPadding)
                .padding(.trailing, theme.metrics.rowRuleInset)
        case .sectionRule:
            // Twice an item's rule and the whole width, so that a section's end
            // shows at a glance.
            rule(height: theme.metrics.hairline * 2, above: theme.metrics.sectionGap, below: theme.metrics.sectionRuleGap)
        }
    }

    /// Between two lines that no rule divides.
    private static let lineGap: CGFloat = 8

    /// `above` and `below` are the whole spaces, the stack's own included.
    private func rule(height: CGFloat, above: CGFloat, below: CGFloat) -> some View {
        theme.colors.rule
            .frame(height: height)
            .padding(.top, above - Self.lineGap)
            .padding(.bottom, below - Self.lineGap)
            .accessibilityHidden(true)
    }

    // MARK: - One update

    private func updateRow(_ update: ImportReview.Update) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(update.name)
                .font(theme.typography.rowTitle)
                .foregroundStyle(color(.primary))
                .accessibilityAddTraits(.isHeader)
            ForEach(Array(update.fields.enumerated()), id: \.offset) { _, field in
                fieldChange(field)
            }
        }
    }

    /// The field at the left, as in the forms, and old above new beside it,
    /// whole and with no line limit, so a price and a long note take the same
    /// shape. The words say which is which; no colour or arrow has to.
    private func fieldChange(_ field: ImportReview.Field) -> some View {
        StackingRow(alignment: .firstTextBaseline, spacing: 16) {
            Text(field.label)
                .font(theme.typography.body)
                .foregroundStyle(color(.body))
                .frame(width: typeSize.isAccessibilitySize ? nil : 112, alignment: .leading)
            VStack(alignment: .leading, spacing: 2) {
                Text(ImportCopy.was(field.old))
                    .font(theme.typography.italic)
                    .foregroundStyle(color(.body))
                Text(ImportCopy.now(field.new))
                    .font(theme.typography.body)
                    .foregroundStyle(color(.primary))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(field.spoken)
    }

    // MARK: - Ink

    /// The colours this screen sets type in, all read straight on `page`.
    enum Ink: CaseIterable {
        /// Names, new values and the notice.
        case primary
        /// Everything else that is read.
        case body
        case heading
        /// Import.
        case action
    }

    /// Every text colour of the page comes from here, so
    /// `ImportReviewContrastTests` measures what is drawn. The title and Cancel
    /// are shared pieces with their own.
    static func ink(_ role: Ink, in colors: ThemeColors) -> Color {
        switch role {
        case .primary: colors.ink
        case .body: colors.muted
        case .heading: colors.label
        case .action: colors.brass
        }
    }

    private func color(_ role: Ink) -> Color { Self.ink(role, in: theme.colors) }
}

#Preview("Dark") {
    ImportReviewView(content: .preview, liveNotice: nil, isImporting: false, confirm: {}, cancel: {})
        .environment(\.theme, .dark)
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    ImportReviewView(content: .preview, liveNotice: nil, isImporting: false, confirm: {}, cancel: {})
        .environment(\.theme, .light)
        .preferredColorScheme(.light)
}

private extension ImportReviewContent {
    /// Every section, the notice, and a note long enough to wrap many times.
    static let preview = ImportReviewContent(
        review: ImportReview(
            summary: ImportSummary(
                added: 2, updated: 2, unchanged: 8,
                skipped: [SkippedRow(rowNumber: 7, reason: ImportSchema.SkipReason.noName)],
                unusedColumns: ["Shelf"], keptCodeAdds: 1
            ),
            updates: [
                ImportReview.Update(name: "Canon EOS R5", fields: [
                    ImportReview.Field(label: "Current Value", old: "$2,900", new: "$3,050"),
                    ImportReview.Field(
                        label: "Notes",
                        old: nil,
                        new: String(
                            repeating: "Shutter replaced and sensor cleaned; the grip has a small scuff. ", count: 8
                        ) + "\n\nBox, strap and both batteries are in the hall cupboard."
                    ),
                ]),
                ImportReview.Update(name: "Fender Jazzmaster", fields: [
                    ImportReview.Field(label: "Desire to Keep", old: "4 of 5", new: "2 of 5"),
                ]),
            ],
            addedNames: ["Rega Planar 3", "Vox AC15"]
        ),
        target: .items,
        notice: .collectionChanged
    )
}
