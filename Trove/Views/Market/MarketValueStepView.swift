import SwiftUI

/// The three intents the value step has, handed over as one value so the
/// two detail screens wire the step the same way and the compiler checks
/// that they did — `MarketSectionActions`' shape, for its reason.
///
/// `use` carries the amount rather than reading it back from the step: the
/// view holds the step, so the number the button names and the number it
/// writes are the same expression, and no caller can capture a stale copy.
struct MarketValueStepActions {
    /// The slider's write — the view model's `setChosen`, which rounds to
    /// whole currency and clamps to the bounds.
    let choose: (Int) -> Void
    /// The filled button: adopt this amount and close the sheet.
    let use: (Int) -> Void
    /// Not now: close without writing.
    let notNow: () -> Void
}

/// The match sheet's fourth phase — the value step (spec Decisions 34 and
/// 36, criterion 23, plan Amendment B).
///
/// What it was read from under the title, then the figure, drawn in the section's own registers
/// (`MarketFigureRow`, `MarketSpreadLine` — the same
/// pieces `MarketSection` draws, so the two can't drift), then the slider
/// between the trimmed bounds, the guidance line, and the two buttons.
/// The spread is the **true** low–high, deliberately not the slider's ends
/// (Decision 36).
///
/// It decides nothing: the step arrives whole from the view model,
/// `chosenCents` is the view model's to move through `choose`, and the
/// button hands that amount straight back. No rounding, no clamping and no
/// derivation happen here — `MarketValueStep` owns all three.
///
/// Every word comes from `MarketCopy`; this file may not contain a string
/// literal with a space in it, and `MarketVocabularyTests` holds it to that.
struct MarketValueStepView: View {
    let step: MarketValueStep
    /// A wanted item sets an *estimated cost*, an owned one its value
    /// (spec P6): the title and the button both read from it.
    let isWanted: Bool
    /// The matched product's title, for the source line — the section's own
    /// line, minus the age it has no room for here.
    let productTitle: String?
    /// The item's own year (spec Decision 29), the source line's third part.
    let year: Int?
    let actions: MarketValueStepActions

    var body: some View {
        SheetStep(
            title: MarketCopy.valueStepTitle(wanted: isWanted),
            subject: MarketCopy.sourceLine(title: productTitle, year: year).holdingDots
        ) {
            VStack(alignment: .leading, spacing: 0) {
                // Side by side, so that at the usual sizes the whole step
                // fits at half height.
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        figure
                        Spacer(minLength: 0)
                        spread
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        figure
                        spread
                    }
                }
                MarketValueSlider(step: step, isWanted: isWanted, onChange: actions.choose)
                    .accessibilityIdentifier("market.value.slider")
                    .padding(.top, 12)
                MarketQuietLine(text: MarketCopy.valueGuidance)
                    .padding(.top, 12)
            }
            .padding(.top, 14)
        } buttons: {
            Button {
                actions.use(step.chosenCents)
            } label: {
                Text(MarketCopy.useAmount(cents: step.chosenCents, wanted: isWanted))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(TroveButtonStyle(.solid))
            .accessibilityIdentifier("market.value.use")

            Button(action: actions.notNow) {
                Text(MarketCopy.noticeNotNow).frame(maxWidth: .infinity)
            }
            .buttonStyle(TroveButtonStyle(.outline))
            .accessibilityIdentifier("market.value.notNow")
        }
    }

    private var figure: some View {
        MarketFigureRow(medianCents: step.medianCents, count: step.count)
    }

    private var spread: some View {
        MarketSpreadLine(lowCents: step.lowCents, highCents: step.highCents)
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

    return MarketValueStepView(
        step: step,
        isWanted: false,
        productTitle: "Fender American Professional II Telecaster",
        year: nil,
        actions: MarketValueStepActions(choose: { chosen = $0 }, use: { _ in }, notNow: {})
    )
    .environment(\.theme, .dark)
}
