import SwiftUI

/// What the collection or a category is worth, how that changed over a period,
/// and the period's chart.
struct ValueSection: View {
    let title: String
    /// Nil when nothing has a value, which is no "$0". Then there is no chart.
    let figure: String?
    let line: ValueLine?
    let period: ChartPeriod
    let choose: (ChartPeriod) -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            DetailSection(title: title) {
                if let figure {
                    VStack(alignment: .leading, spacing: 8) {
                        PageFigure(text: figure)
                        if let line {
                            let change = CollectionCopy.change(line.changeCents, over: period)
                            italic(change.text, theme.colors.color(for: change.kind))
                        }
                    }
                } else {
                    Text(ValueCopy.notYetValued)
                        .serif(.heading)
                        .foregroundStyle(theme.colors.ink)
                }
            }
            .accessibilityElement(children: .combine)

            if figure != nil, let line {
                chart(line)
            }
        }
    }

    @ViewBuilder
    private func chart(_ line: ValueLine) -> some View {
        ValueChart(line: line, period: period)
            .padding(.top, 14)

        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(CollectionCopy.month(of: line.start))
            Spacer(minLength: 0)
            Text(CollectionCopy.now)
        }
        .font(theme.typography.axis)
        .foregroundStyle(theme.colors.label)
        // The prototype's line, which is taller than the type's own.
        .frame(minHeight: 16)
        .padding(.top, 7)
        // The chart says it.
        .accessibilityHidden(true)

        SideTabs(
            side: period, sides: ChartPeriod.allCases.map { ($0, $0.rawValue) },
            accessibilityLabel: CollectionCopy.period, identifier: "chart.period",
            isSmall: true, isEven: true, spoken: CollectionCopy.spoken, select: choose
        )
        .padding(.top, 6)

        italic(CollectionCopy.includes(buys: line.buys, sales: line.sales), theme.colors.muted)
            .padding(.top, 11)
            // The chart says this too.
            .accessibilityHidden(true)
    }

    private func italic(_ text: String, _ color: Color) -> some View {
        Text(text)
            .font(theme.typography.italic)
            .foregroundStyle(color)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// Paid, Gain and From sales side by side. A figure there is nothing to say of
/// is absent: "$0" would be a claim.
struct ValueStats: View {
    /// Of the pieces that have a value, as the gain is.
    let paid: String?
    let gain: CollectionCopy.Difference?
    let sales: CollectionCopy.Difference?
    let showSales: () -> Void

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        StackingRow(alignment: .statRule, spacing: 18) {
            if let paid {
                column(CollectionCopy.paid, paid, theme.colors.ink)
            }
            if let gain {
                column(CollectionCopy.gain, gain.text, theme.colors.color(for: gain.kind))
                    .padding(.top, stackedGap)
            }
            if let sales {
                Button(action: showSales) {
                    column(CollectionCopy.fromSales, sales.text, theme.colors.color(for: sales.kind))
                        .contentShape(Rectangle())
                }
                // Explicit, for `SideTabs`' reason.
                .buttonStyle(.plain)
                .padding(.top, paid == nil ? 0 : stackedGap)
            }
        }
    }

    /// Under another figure one needs more room than a stacked row gives.
    private var stackedGap: CGFloat { typeSize.isAccessibilitySize ? 16 : 0 }

    private func column(_ label: String, _ figure: String, _ color: Color) -> some View {
        StatColumn(label: label) {
            Text(figure)
                .serif(.stat)
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        }
        .accessibilityElement(children: .combine)
    }
}
