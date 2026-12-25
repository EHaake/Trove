import SwiftUI

/// The match sheet's third phase — the picked candidate's listings being
/// fetched (spec Decision 33, plan Amendment B).
///
/// A pick runs that product's refresh inside the same sheet, and the sheet
/// must not go blank while it does. So this keeps the picker's title and shows
/// what was picked, then what is running: the first answers "what did I tap?",
/// the line "what is happening now?".
///
/// No Cancel: the fetch has no cancel intent, and the swipe-down the detail
/// screens already handle is the way out — an outcome landing after it
/// updates the section and never re-presents the sheet (plan Amendment B,
/// the landing rule). Nothing here is a control at all.
///
/// Every word comes from `MarketCopy`; this file may not contain a string
/// literal with a space in it, and `MarketVocabularyTests` holds it to that.
struct MarketFetchingView: View {
    let candidate: MarketCandidate

    var body: some View {
        SheetStep(title: MarketCopy.pickerTitle) {
            VStack(alignment: .leading, spacing: 18) {
                MarketCandidateCard(candidate: candidate)
                StatusLine(text: MarketCopy.fetchingAskingPrices)
            }
            .padding(.top, 18)
        } buttons: {}
    }
}

#Preview {
    MarketFetchingView(
        candidate: MarketCandidate(
            id: 126_161,
            slug: "fender-american-professional-ii-telecaster",
            title: "Fender American Professional II Telecaster",
            brand: "Fender",
            imageURL: nil,
            usedLowCents: 110_000,
            usedTotal: 12
        )
    )
    .environment(\.theme, .dark)
}
