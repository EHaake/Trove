import SwiftData
import SwiftUI

/// What a category's pieces are organized by, and whether they are a list or
/// squares.
struct PieceChoices: View {
    let organize: BrowseChoices.Organize
    let layout: BrowseChoices.Layout
    let setOrganize: (BrowseChoices.Organize) -> Void
    let setLayout: (BrowseChoices.Layout) -> Void

    @Environment(\.theme) private var theme

    /// The slowest curve, so they stay inside their buttons at the largest size.
    @ScaledMetric(relativeTo: .largeTitle) private var glyphSize: CGFloat = 21

    var body: some View {
        // The rule under the words stops short of the buttons.
        HStack(alignment: .bottom, spacing: 10) {
            SideTabs(
                side: organize,
                sides: [(.type, CollectionCopy.type), (.keep, CollectionCopy.keep), (.value, CollectionCopy.value)],
                accessibilityLabel: CollectionCopy.organizeBy, identifier: "category.organize",
                isSmall: true, select: setOrganize
            )
            HStack(spacing: 0) {
                button(.list, CollectionCopy.showAsList)
                button(.squares, CollectionCopy.showAsSquares)
            }
            // The glyph, and not its button's edge, stands near the gutter.
            .padding(.trailing, -8)
        }
    }

    private func button(_ choice: BrowseChoices.Layout, _ label: String) -> some View {
        let isChosen = layout == choice
        return Button { setLayout(choice) } label: {
            LayoutGlyph(layout: choice)
                .stroke(style: StrokeStyle(lineWidth: glyphSize * 1.7 / 24, lineCap: .round, lineJoin: .round))
                .frame(width: glyphSize, height: glyphSize)
                .foregroundStyle(isChosen ? theme.colors.brass : theme.colors.label)
                .frame(width: 40, height: 40)
                // 44 to the finger.
                .padding(2)
                .contentShape(Rectangle())
                .padding(-2)
        }
        // Explicit, for `SideTabs`' reason.
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}

/// The prototype's glyphs, on its box of 24. The system's lines stand closer
/// together.
private nonisolated struct LayoutGlyph: Shape {
    let layout: BrowseChoices.Layout

    func path(in rect: CGRect) -> Path {
        var path = Path()
        switch layout {
        case .list:
            for y in [7, 12, 17] {
                path.move(to: CGPoint(x: 5, y: y))
                path.addLine(to: CGPoint(x: 19, y: y))
            }
        case .squares:
            for x in [5, 13.5] {
                for y in [5, 13.5] {
                    path.addRoundedRect(in: CGRect(x: x, y: y, width: 5.5, height: 5.5), cornerSize: CGSize(width: 1, height: 1))
                }
            }
        }
        return path.applying(CGAffineTransform(scaleX: rect.width / 24, y: rect.height / 24))
    }
}

/// A category's pieces in sections that close, as rows of its page's list. Given
/// plain values and closures, and never the view model (`OwnedRows`).
struct PieceSections: View {
    let sections: [CategoryViewModel.Section]
    let layout: BrowseChoices.Layout
    /// The row behind a piece, or nil once it is deleted.
    let item: (PersistentIdentifier) -> Item?
    let toggle: (String) -> Void
    let open: (CollectionLibrary.Piece) -> Void
    let edit: (PersistentIdentifier) -> Void
    let sell: (PersistentIdentifier) -> Void
    let copy: (PersistentIdentifier) -> Void
    let askToDelete: (PersistentIdentifier) -> Void

    var body: some View {
        ForEach(Array(sections.enumerated()), id: \.element.id) { index, section in
            PieceSectionHeader(section: section) { toggle(section.id) }
                .listRow(top: gap(above: index))
                .id(section.id)
            if section.isOpen {
                switch layout {
                case .list:
                    PieceRows(
                        pieces: section.pieces, firstNumber: section.firstNumber, item: item, open: open,
                        edit: edit, sell: sell, copy: copy, askToDelete: askToDelete
                    )
                case .squares:
                    PieceSquares(pieces: section.pieces, item: item, open: open)
                }
            }
        }
    }

    /// Under the words above, or under the last section's pieces.
    private func gap(above index: Int) -> CGFloat {
        guard index > 0 else { return 10 }
        guard sections[index - 1].isOpen else { return 0 }
        return layout == .list ? 12 : 10
    }
}

/// A section's name over what it holds, its value, and whether it is open.
private struct PieceSectionHeader: View {
    let section: CategoryViewModel.Section
    let toggle: () -> Void

    @Environment(\.theme) private var theme
    @ScaledMetric(relativeTo: .largeTitle) private var chevronSize: CGFloat = 12

    var body: some View {
        Button(action: toggle) {
            HStack(spacing: 12) {
                StackingRow(spacing: 12) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(section.name)
                            .serif(.sectionHeading)
                            .foregroundStyle(theme.colors.ink)
                        Text(section.line)
                            .font(theme.typography.italic)
                            .foregroundStyle(theme.colors.muted)
                    }
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)

                    value.layoutPriority(1)
                }
                Image(systemName: "chevron.down")
                    .font(.system(size: chevronSize, weight: .medium))
                    .foregroundStyle(theme.colors.label)
                    .rotationEffect(.degrees(section.isOpen ? 0 : -90))
                    .frame(width: 18)
            }
            .padding(.top, 14)
            .padding(.bottom, 10)
            .contentShape(Rectangle())
            .accessibilityElement(children: .combine)
        }
        // Explicit, for `SideTabs`' reason.
        .buttonStyle(.plain)
        .accessibilityAddTraits(.isHeader)
        .accessibilityValue(section.isOpen ? CollectionCopy.expanded : CollectionCopy.collapsed)
    }

    @ViewBuilder
    private var value: some View {
        if let value = section.value {
            Text(value)
                .serif(.rowFigure)
                .foregroundStyle(theme.colors.ink)
                .oneLine()
        } else {
            Text(CollectionCopy.noValueYet)
                .font(theme.typography.italic)
                .foregroundStyle(theme.colors.muted)
        }
    }
}
