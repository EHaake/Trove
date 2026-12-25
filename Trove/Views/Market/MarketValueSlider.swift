import SwiftUI

/// The adopt sheet's value slider (spec `002` Decisions 34 and 36, plan
/// Amendment B).
///
/// **Trove's own control, not a system `Slider`** — the spec's Design line:
/// it sits inside the page, in the app's instrument language, beside the
/// figure it came from. A thin `rule` track with the reached portion in
/// `brass`, the two trimmed ends and the median marked, the ends'
/// amounts beneath, and a knob the drag carries between them.
///
/// **The geometry is a pure seam.** `cents(atX:trackWidth:lower:upper:median:)`
/// and its inverse `x(forCents:trackWidth:lower:upper:)` are `nonisolated`
/// statics, so the drag mapping, the median's snap and the whole-currency
/// rounding are driven directly by tests rather than through a gesture no
/// unit test can send: the `DragGesture` closure does nothing but call the
/// seam and hand the result to `onChange`. It is the piece with the
/// off-by-one in it, and a wrong answer's only symptom is a control that
/// writes the wrong number.
///
/// Nothing here decides what an amount *means*: `onChange` is the view
/// model's `setChosen`, which rounds to whole currency and clamps to the
/// bounds, so this file can never write an amount the step wouldn't allow.
/// Every word comes from `MarketCopy`; this file may carry no string
/// literal containing a space, and `MarketVocabularyTests` holds it to that.
struct MarketValueSlider: View {
    let step: MarketValueStep
    /// A wanted item slides an *estimated cost*, an owned one its value
    /// (spec P6) — the only thing the control says about itself.
    let isWanted: Bool
    /// The amount the drag or the adjustable action lands on, in cents,
    /// handed to the step's `setChosen` — which rounds and clamps it.
    let onChange: (Int) -> Void

    @Environment(\.theme) private var theme

    // MARK: - Geometry (`tokens.md`, "The value step and the slider")

    /// How far from the median's own x a drag still counts as the median.
    nonisolated static let snapTolerance: CGFloat = 6

    nonisolated static let trackRowHeight: CGFloat = 36
    nonisolated static let trackHeight: CGFloat = 2
    nonisolated static let trackRadius: CGFloat = 1
    nonisolated static let trackTop: CGFloat = 17
    nonisolated static let endMarkWidth: CGFloat = 1
    nonisolated static let endMarkHeight: CGFloat = 12
    nonisolated static let endMarkTop: CGFloat = 12
    nonisolated static let medianMarkWidth: CGFloat = 1.5
    nonisolated static let medianMarkHeight: CGFloat = 18
    nonisolated static let medianMarkTop: CGFloat = 9
    nonisolated static let knobDiameter: CGFloat = 20
    nonisolated static let knobRing: CGFloat = 3
    nonisolated static let knobRadius: CGFloat = knobDiameter / 2
    nonisolated static let knobOuterRadius: CGFloat = knobRadius + knobRing
    nonisolated static let knobTop: CGFloat = trackTop + trackHeight / 2 - knobOuterRadius
    nonisolated static let rowGap: CGFloat = 4

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: Self.rowGap) {
            GeometryReader { proxy in
                trackRow(width: proxy.size.width)
            }
            .frame(height: Self.trackRowHeight)
            captions
        }
    }

    // MARK: - The track

    /// The track, the reached portion, the marks and the knob, stacked from
    /// the row's top-left corner so every offset is the frame's own number.
    private func trackRow(width: CGFloat) -> some View {
        let knobX = Self.x(
            forCents: step.chosenCents,
            trackWidth: width,
            lower: step.lowerCents,
            upper: step.upperCents
        )
        return ZStack(alignment: .topLeading) {
            Color.clear
                .frame(width: width, height: Self.trackRowHeight)
            RoundedRectangle(cornerRadius: Self.trackRadius)
                .fill(theme.colors.rule)
                .frame(width: width, height: Self.trackHeight)
                .offset(y: Self.trackTop)
            RoundedRectangle(cornerRadius: Self.trackRadius)
                .fill(theme.colors.brass)
                .frame(width: knobX, height: Self.trackHeight)
                .offset(y: Self.trackTop)
            ForEach(
                Self.marks(
                    trackWidth: width,
                    lower: step.lowerCents,
                    upper: step.upperCents,
                    median: step.medianCents
                ),
                id: \.self
            ) { mark in
                markShape(mark)
            }
            knob.offset(x: knobX - Self.knobOuterRadius, y: Self.knobTop)
        }
        // The whole row takes the touch, not the 20pt knob.
        .tapReach(pastHeight: Self.trackRowHeight)
        .onTapGesture { onChange(cents(atX: $0.x, width: width)) }
        .gesture(drag(width: width))
        // The marks are decoration: what they say is spoken once, by the
        // label row beneath, which combines the three into one element.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(MarketCopy.yourValue(wanted: isWanted))
        .accessibilityValue(MarketCopy.median(cents: step.chosenCents))
        .accessibilityHint(MarketCopy.sliderHint)
        .accessibilityAdjustableAction { direction in
            let stride = Self.adjustableStep(lower: step.lowerCents, upper: step.upperCents)
            switch direction {
            case .increment: onChange(step.chosenCents + stride)
            case .decrement: onChange(step.chosenCents - stride)
            @unknown default: break
            }
        }
    }

    private func markShape(_ mark: Mark) -> some View {
        let markWidth = mark.isMedian ? Self.medianMarkWidth : Self.endMarkWidth
        return Rectangle()
            .fill(mark.isMedian ? theme.colors.brass : theme.colors.rule)
            .frame(width: markWidth, height: mark.isMedian ? Self.medianMarkHeight : Self.endMarkHeight)
            .offset(x: mark.x - markWidth / 2, y: mark.isMedian ? Self.medianMarkTop : Self.endMarkTop)
    }

    /// Ringed in the sheet's own ground, so it reads clear of the track.
    private var knob: some View {
        Circle()
            .fill(theme.colors.brass)
            .frame(width: Self.knobDiameter, height: Self.knobDiameter)
            .padding(Self.knobRing)
            .background(theme.colors.raise, in: Circle())
    }

    /// The gestures call the seam and nothing else. The step scrolls, so a drag
    /// starts later than a scroll does (10 pt), and leaves one that begins here to
    /// the scroll.
    private func drag(width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 15)
            .onChanged { onChange(cents(atX: $0.location.x, width: width)) }
    }

    private func cents(atX x: CGFloat, width: CGFloat) -> Int {
        Self.cents(
            atX: x, trackWidth: width, lower: step.lowerCents, upper: step.upperCents, median: step.medianCents
        )
    }

    // MARK: - The captions

    /// The two ends' amounts and the median's caption, combined into the one
    /// element that speaks the marks. A zero-width range has one mark, so it
    /// says one thing: the amount both ends stand on.
    private var captions: some View {
        Group {
            if step.lowerCents == step.upperCents {
                amount(step.lowerCents, spoken: MarketCopy.medianAskingPriceLabel(cents: step.medianCents))
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                SliderCaptions(medianShare: Self.x(
                    forCents: step.medianCents, trackWidth: 1, lower: step.lowerCents, upper: step.upperCents
                )) {
                    amount(step.lowerCents, spoken: MarketCopy.typicalLowLabel(cents: step.lowerCents))
                    Text(MarketCopy.medianMark)
                        .accessibilityLabel(MarketCopy.medianAskingPriceLabel(cents: step.medianCents))
                    amount(step.upperCents, spoken: MarketCopy.typicalHighLabel(cents: step.upperCents))
                }
            }
        }
        .font(theme.typography.rowItalic)
        .foregroundStyle(theme.colors.muted)
        .accessibilityElement(children: .combine)
    }

    private func amount(_ cents: Int, spoken: String) -> some View {
        Text(MarketCopy.median(cents: cents))
            .lineLimit(1)
            .accessibilityLabel(spoken)
    }

    // MARK: - The seam

    /// One mark on the track, by its centre. The median's is the taller one.
    nonisolated struct Mark: Hashable, Sendable {
        let x: CGFloat
        let isMedian: Bool
    }

    /// The two ends and the median — or, when the bounds have no width at
    /// all (three identical asking prices, plan Amendment B), the single
    /// mark all three collapse into. It is drawn as the median's, because
    /// that is what the amount under it is.
    nonisolated static func marks(trackWidth: CGFloat, lower: Int, upper: Int, median: Int) -> [Mark] {
        let medianX = x(forCents: median, trackWidth: trackWidth, lower: lower, upper: upper)
        guard upper > lower else { return [Mark(x: medianX, isMedian: true)] }
        return [
            Mark(x: endMarkWidth / 2, isMedian: false),
            Mark(x: medianX, isMedian: true),
            Mark(x: trackWidth - endMarkWidth / 2, isMedian: false),
        ]
    }

    /// An amount's place on the track. A zero-width range sits at the left
    /// end rather than dividing by nothing — the guard that keeps a NaN out
    /// of the layout.
    nonisolated static func x(forCents cents: Int, trackWidth: CGFloat, lower: Int, upper: Int) -> CGFloat {
        guard upper > lower else { return 0 }
        let clamped = min(max(cents, lower), upper)
        return CGFloat(clamped - lower) / CGFloat(upper - lower) * trackWidth
    }

    /// A drag's x as an amount: linear between the bounds, rounded to whole
    /// currency through `MarketAdoption` — the app's one rounding — and
    /// snapped to the median within `snapTolerance` of its mark, so the
    /// default is a position the hand can find again.
    ///
    /// A zero-width range answers with its one amount, whatever the drag
    /// does: the control is inert rather than undefined.
    nonisolated static func cents(
        atX x: CGFloat,
        trackWidth: CGFloat,
        lower: Int,
        upper: Int,
        median: Int
    ) -> Int {
        guard upper > lower, trackWidth > 0 else { return lower }

        let snapped = min(max(median, lower), upper)
        let medianX = Self.x(forCents: snapped, trackWidth: trackWidth, lower: lower, upper: upper)
        if abs(x - medianX) <= snapTolerance {
            return MarketAdoption.wholeCurrencyCents(from: snapped)
        }

        let fraction = min(max(x / trackWidth, 0), 1)
        let raw = Double(lower) + Double(upper - lower) * Double(fraction)
        let whole = MarketAdoption.wholeCurrencyCents(from: Int(raw.rounded()))
        return min(max(whole, lower), upper)
    }

    /// What one VoiceOver adjustment moves: 1 % of the range in whole
    /// currency, never less than a single unit — so a narrow range still
    /// moves, and a wide one doesn't take four hundred swipes to cross.
    nonisolated static func adjustableStep(lower: Int, upper: Int) -> Int {
        let onePercent = Int((Double(upper - lower) / 100).rounded())
        return max(MarketAdoption.wholeCurrencyCents(from: onePercent), 100)
    }
}

/// The low end's amount, the median's word and the high end's amount, each under
/// its own mark. One that would run into another takes the next line: the word
/// when the median is near an end, or an amount at a large text size.
private struct SliderCaptions: Layout {
    /// The median's place, as a share of the track.
    let medianShare: CGFloat
    private let gap: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.replacingUnspecifiedDimensions().width
        return CGSize(width: width, height: frames(within: width, subviews: subviews).map(\.maxY).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (subview, frame) in zip(subviews, frames(within: bounds.width, subviews: subviews)) {
            subview.place(
                at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY), proposal: ProposedViewSize(frame.size)
            )
        }
    }

    private func frames(within width: CGFloat, subviews: Subviews) -> [CGRect] {
        let sizes = subviews.map { $0.sizeThatFits(ProposedViewSize(width: width, height: nil)) }
        let lineHeight = sizes.map(\.height).max() ?? 0
        let last = width - sizes[2].width
        let places = [0, min(max(medianShare * width - sizes[1].width / 2, 0), width - sizes[1].width), last]

        var frames = [CGRect](repeating: .zero, count: 3)
        var placed: [CGRect] = []
        for index in [0, 2, 1] {
            var frame = CGRect(origin: CGPoint(x: places[index], y: 0), size: sizes[index])
            while placed.contains(where: { $0.insetBy(dx: -gap, dy: 0).intersects(frame) }) {
                frame.origin.y += lineHeight
            }
            frames[index] = frame
            placed.append(frame)
        }
        return frames
    }
}

#Preview {
    @Previewable @State var chosen = 145_000

    let record = MarketFigureRecord(
        subjectID: UUID(),
        subjectKind: .owned,
        productID: 126_161,
        fetchedAt: .now
    )
    record.medianCents = 145_000
    record.lowCents = 110_000
    record.highCents = 200_000
    record.p10Cents = 115_000
    record.p90Cents = 190_000
    record.count = 12
    var step = MarketValueStep(figure: MarketSnapshotValue(record: record))
    step.setChosen(chosen)

    return ZStack {
        Theme.dark.colors.raise.ignoresSafeArea()
        MarketValueSlider(step: step, isWanted: false, onChange: { chosen = $0 })
            .padding(.horizontal, 24)
    }
    .environment(\.theme, .dark)
}
