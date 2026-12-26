import SwiftData
import SwiftUI

/// A category's Overview, as rows of its page's list: its value and chart, each
/// type's part of it, the next wish, and the pieces furthest from what was paid.
struct CategoryOverview: View {
    let overview: CategoryViewModel.Overview
    /// The row behind the wish, or nil once it is deleted.
    let wish: (PersistentIdentifier) -> WishlistItem?
    let choosePeriod: (ChartPeriod) -> Void
    let showSales: () -> Void
    let showType: (String) -> Void
    let openWish: (UUID) -> Void
    let openPiece: (AppRouter.CollectionRoute) -> Void

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 34) {
            ValueSection(
                title: CollectionCopy.value, figure: overview.value, line: overview.line,
                period: overview.period, choose: choosePeriod
            )
            if overview.paid != nil || overview.sales != nil {
                ValueStats(paid: overview.paid, gain: overview.gain, sales: overview.sales, showSales: showSales)
            }
        }
        .listRow(top: 30)

        if !overview.types.isEmpty {
            DetailSection(title: CollectionCopy.byType) {
                VStack(alignment: .leading, spacing: 17) {
                    ForEach(overview.types) { type in
                        Button { showType(type.id) } label: { typeRow(type) }
                            // Explicit, for `SideTabs`' reason.
                            .buttonStyle(.plain)
                    }
                }
            }
            .listRow(top: theme.metrics.sectionGap)
        }

        if let next = overview.wish, let item = wish(next.id) {
            nextWish(next, item)
                .listRow(top: theme.metrics.sectionGap)
        }

        if overview.up != nil || overview.down != nil {
            StackingRow(alignment: .statRule, spacing: 18) {
                if let up = overview.up {
                    mover(CollectionCopy.upTheMost, up)
                }
                if let down = overview.down {
                    mover(CollectionCopy.downTheMost, down)
                        // As `ValueStats` stands its figures under each other.
                        .padding(.top, typeSize.isAccessibilitySize && overview.up != nil ? 16 : 0)
                }
            }
            .listRow(top: theme.metrics.sectionGap)
        }
    }

    private func typeRow(_ type: CategoryViewModel.TypeShare) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            StackingRow(alignment: .firstTextBaseline, spacing: 12) {
                // One text, so that a long name wraps with its count after it.
                Text("""
                    \(Text(type.name).font(theme.typography.rowTitle).foregroundStyle(theme.colors.ink))  \
                    \(Text(type.count).font(theme.typography.italic).foregroundStyle(theme.colors.muted))
                    """)
                    .accessibilityLabel("\(type.name), \(type.count)")
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Group {
                    if let value = type.value {
                        Text(value)
                            .serif(.smallFigure)
                            .foregroundStyle(theme.colors.ink)
                            .oneLine()
                    } else {
                        Text(CollectionCopy.noValueYet)
                            .font(theme.typography.italic)
                            .foregroundStyle(theme.colors.muted)
                    }
                }
                .layoutPriority(1)
            }
            MeterBar(fraction: type.share)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private func nextWish(_ next: CategoryViewModel.Wish, _ item: WishlistItem) -> some View {
        DetailSection(title: CollectionCopy.nextWish) {
            VStack(alignment: .leading, spacing: 16) {
                Button { openWish(next.itemID) } label: {
                    StackingRow(spacing: theme.metrics.rowGap) {
                        RowThumbnail(
                            photos: item.photos ?? [], drawing: .matching(categoryPath: item.categoryPath, name: item.name),
                            categoryPath: item.categoryPath, isWanted: true, width: 78
                        )
                        VStack(alignment: .leading, spacing: 1) {
                            RowName(next.name)
                            Text(next.line)
                                .font(theme.typography.italic)
                                .foregroundStyle(theme.colors.muted)
                        }
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Text(next.cost)
                            .serif(.rowFigure)
                            .foregroundStyle(theme.colors.ink)
                            .oneLine()
                            .accessibilityLabel("Estimated cost \(next.cost)")
                            .layoutPriority(1)
                    }
                    .contentShape(Rectangle())
                    .accessibilityElement(children: .combine)
                }
                .buttonStyle(.plain)

                if let readyToSell = next.readyToSell {
                    Text(readyToSell)
                        .font(theme.typography.italic)
                        .foregroundStyle(theme.colors.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func mover(_ label: String, _ mover: CategoryViewModel.Mover) -> some View {
        Button { openPiece(mover.route) } label: {
            StatColumn(label: label) {
                VStack(alignment: .leading, spacing: 1) {
                    RowName(mover.name)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(mover.percent.text)
                        .font(theme.typography.italic)
                        .foregroundStyle(theme.colors.color(for: mover.percent.kind))
                }
            }
            .contentShape(Rectangle())
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(.plain)
    }
}
