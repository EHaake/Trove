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

    @Environment(\.theme) private var theme

    var body: some View {
        NavigationStack {
            ZStack {
                theme.colors.background.ignoresSafeArea()

                VStack(alignment: .leading, spacing: 0) {
                    if let notice = content.notice {
                        pinnedNotice(notice)
                    }
                    ScrollView {
                        // Flat, a row per update or line: a stack per section
                        // would build every row of the file at once. Keyed by
                        // position, as two items can share a name. Rows went
                        // missing once, in a scratch copy where several
                        // `ForEach`es here reused the same positions; it hasn't
                        // been reproduced since. One array with unique ids
                        // avoids the question.
                        LazyVStack(alignment: .leading, spacing: theme.metrics.fieldGap) {
                            ForEach(Array(Self.rows(for: content).enumerated()), id: \.offset) { _, row in
                                view(for: row)
                            }
                        }
                        .padding(.horizontal, theme.metrics.screenGutter)
                        .padding(.vertical, theme.metrics.sectionGap)
                    }
                }
            }
            .navigationTitle(content.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(content.offersImport ? ImportCopy.cancelButton : ImportCopy.closeButton, action: cancel)
                        .foregroundStyle(color(.body))
                        .disabled(isImporting)
                }
                if content.offersImport {
                    ToolbarItem(placement: .confirmationAction) { importButton }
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
            if isImporting {
                ProgressView().tint(color(.action))
            } else {
                Text(ImportCopy.importButton)
            }
        }
        .fontWeight(.semibold)
        .foregroundStyle(color(.action))
        .disabled(isImporting)
        .accessibilityLabel(ImportCopy.importButton)
    }

    private func pinnedNotice(_ notice: String) -> some View {
        Text(notice)
            .font(theme.typography.rowTitle)
            .foregroundStyle(color(.primary))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, theme.metrics.screenGutter)
            .padding(.vertical, theme.metrics.fieldPaddingVertical)
            .overlay(alignment: .bottom) {
                theme.colors.divider.frame(height: theme.metrics.hairline)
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
                .monoLabel(color: color(.body))
                .accessibilityAddTraits(.isHeader)
        case .line(let text, let ink):
            Text(text)
                .font(theme.typography.body)
                .foregroundStyle(color(ink))
        case .update(let update):
            updateRow(update)
        case .itemRule:
            rule(height: theme.metrics.hairline, gap: theme.metrics.rowPadding)
        case .sectionRule:
            rule(height: theme.metrics.hairline * 2, gap: theme.metrics.sectionGap)
        }
    }

    /// `gap` is the whole space above and below, the stack's own spacing
    /// included. The entries around a rule add none, so it sits evenly.
    private func rule(height: CGFloat, gap: CGFloat) -> some View {
        theme.colors.divider
            .frame(height: height)
            .padding(.vertical, gap - theme.metrics.fieldGap)
            .accessibilityHidden(true)
    }

    // MARK: - One update

    private func updateRow(_ update: ImportReview.Update) -> some View {
        VStack(alignment: .leading, spacing: theme.metrics.listRowGap) {
            Text(update.name)
                .font(theme.typography.rowTitle)
                .foregroundStyle(color(.primary))
                .accessibilityAddTraits(.isHeader)
            ForEach(Array(update.fields.enumerated()), id: \.offset) { _, field in
                fieldChange(field)
            }
        }
    }

    /// Old above new, whole and with no line limit, so a price and a long note
    /// take the same shape. The words say which is which; no colour or arrow
    /// has to.
    private func fieldChange(_ field: ImportReview.Field) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(field.label)
                .font(theme.typography.secondary)
                .foregroundStyle(color(.body))
            Text(ImportCopy.was(field.old))
                .font(theme.typography.body)
                .foregroundStyle(color(.body))
            Text(ImportCopy.now(field.new))
                .font(theme.typography.body)
                .foregroundStyle(color(.primary))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(field.spoken)
    }

    // MARK: - Ink

    /// The colours this screen sets type in, all read straight on
    /// `background`.
    enum Ink: CaseIterable {
        /// Names, new values and the notice.
        case primary
        /// Everything else that is read, the headings included.
        case body
        /// Import.
        case action
    }

    /// Every text colour in this file comes from here, so
    /// `ImportReviewContrastTests` measures what is drawn. The headings are
    /// `textBody` because `monoLabel`'s own `textLabel` falls short of 4.5:1
    /// on the light background.
    static func ink(_ role: Ink, in colors: ThemeColors) -> Color {
        switch role {
        case .primary: colors.textPrimary
        case .body: colors.textBody
        case .action: colors.accentBrass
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
