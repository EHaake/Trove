import SwiftUI

/// What the collection was worth, day by day, as one line that ends in a point.
/// To VoiceOver it is one element that says what the line shows.
struct ValueChart: View {
    let line: ValueLine
    let period: ChartPeriod

    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let spoken = CollectionCopy.spoken(line, over: period)

        // Fades from one period to the next: their lines have no points in common
        // to move.
        ZStack {
            drawing
                .id(period)
                .transition(.opacity)
        }
        .frame(height: 124)
        .animation(theme.metrics.motion(reduceMotion: reduceMotion), value: period)
        .accessibilityElement()
        .accessibilityLabel(spoken.label)
        .accessibilityValue(spoken.value)
    }

    private var drawing: some View {
        let brass = theme.colors.brass
        return ZStack {
            LineShape(line: line, isFilled: true)
                .fill(brass.opacity(0.085))
            LineShape(line: line, isFilled: false)
                .stroke(brass, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
            EndShape(line: line, radius: 8)
                .fill(brass.opacity(0.18))
            EndShape(line: line, radius: 3.5)
                .fill(brass)
        }
    }
}

/// Where the line's points are in the chart's box.
private nonisolated struct Plot {
    private let line: ValueLine
    private let rect: CGRect
    private let lowest: Double
    private let highest: Double

    init(_ line: ValueLine, in rect: CGRect) {
        self.line = line
        self.rect = rect
        let cents = line.points.map { Double($0.cents) }
        let low = cents.min() ?? 0, high = cents.max() ?? 0
        // A flat line has no height of its own to share out. A dollar, so that
        // one at $0 has some too.
        let room = high > low ? (high - low) * 0.14 : max(high * 0.05, 100)
        lowest = max(0, low - room)
        highest = high + room
    }

    /// Two at least: a line of one day is drawn flat, across the whole chart.
    var points: [CGPoint] {
        guard line.start < line.end, line.points.count > 1 else {
            let y = y(line.endCents)
            return [CGPoint(x: left, y: y), CGPoint(x: right, y: y)]
        }
        let days = Double(line.end.number - line.start.number)
        return line.points.map { point in
            CGPoint(
                x: left + (right - left) * Double(point.day.number - line.start.number) / days,
                y: y(point.cents)
            )
        }
    }

    /// The room at the right is the end point's.
    private var left: CGFloat { rect.minX + 3 }
    private var right: CGFloat { rect.maxX - 7 }

    private func y(_ cents: Int) -> CGFloat {
        let share = (Double(cents) - lowest) / (highest - lowest)
        return rect.maxY - 8 - share * (rect.height - 14)
    }
}

private nonisolated struct LineShape: Shape {
    let line: ValueLine
    /// Closed along the foot, for the area under it.
    let isFilled: Bool

    func path(in rect: CGRect) -> Path {
        let points = Plot(line, in: rect).points
        var path = Path()
        path.addLines(points)
        if isFilled, let first = points.first, let last = points.last {
            path.addLine(to: CGPoint(x: last.x, y: rect.maxY - 1))
            path.addLine(to: CGPoint(x: first.x, y: rect.maxY - 1))
            path.closeSubpath()
        }
        return path
    }
}

/// The disk at the line's end.
private nonisolated struct EndShape: Shape {
    let line: ValueLine
    let radius: CGFloat

    func path(in rect: CGRect) -> Path {
        guard let end = Plot(line, in: rect).points.last else { return Path() }
        return Path(ellipseIn: CGRect(x: end.x - radius, y: end.y - radius, width: 2 * radius, height: 2 * radius))
    }
}

#Preview {
    let today = Day("2026-12-22")!
    let pieces = [(-900, 400_000, 420_000), (-600, 250_000, 230_000), (-90, 180_000, 200_000)].compactMap { bought, paid, value in
        PieceWorth(ItemFacts(
            boughtOn: Day(number: today.number + bought), paidCents: paid,
            valueCents: value, history: [.init(day: today, cents: value)], sale: nil
        ), today: today)
    }

    return ZStack {
        Theme.dark.colors.page.ignoresSafeArea()
        VStack(spacing: 40) {
            ForEach([ChartPeriod.month, .threeYears], id: \.self) { period in
                if let line = ValueLine(pieces, period: period, today: today) {
                    ValueChart(line: line, period: period)
                }
            }
        }
        .padding(.horizontal, Theme.dark.metrics.gutter)
    }
    .environment(\.theme, .dark)
}
