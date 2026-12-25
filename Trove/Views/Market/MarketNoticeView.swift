import SwiftUI

/// The one-time notice that stands in front of the picker the first time a
/// match is found on this device (spec Decision 14, P15; plan §6, Q5). It has
/// the picker's title, so the two read as one sheet.
///
/// A sheet rather than an alert, because an alert can hold no link (Q9),
/// and the first phase of the *same* sheet the picker uses, so no
/// presentation binding is written mid-flight.
///
/// **Continue is the only thing that acknowledges it.** Not now — and the
/// swipe-down the detail screens treat as Not now — leave the flag alone,
/// so the notice comes back next time. This view decides none of that: it
/// calls the view model's two intents and nothing else.
///
/// Every word comes from `MarketCopy`; this file may not contain a string
/// literal with a space in it, and `MarketVocabularyTests` holds it to that.
struct MarketNoticeView: View {
    let continueAction: () -> Void
    let declineAction: () -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        SheetStep(title: MarketCopy.pickerTitle) {
            VStack(alignment: .leading, spacing: 4) {
                Text(MarketCopy.noticeBody)
                    .font(theme.typography.italic)
                    .foregroundStyle(theme.colors.muted)
                    .lineSpacing(3)

                // On a line of its own: a `Link` is a view, and can't flow
                // inside a `Text`.
                Link(destination: MarketCopy.privacyPolicyURL) {
                    Text(MarketCopy.noticeLinkTitle).multilineTextAlignment(.leading)
                }
                .buttonStyle(TroveButtonStyle(.text))
                .accessibilityIdentifier("market.notice.privacy")
            }
            .padding(.top, 14)
        } buttons: {
            Button(action: continueAction) {
                Text(MarketCopy.noticeContinue).frame(maxWidth: .infinity)
            }
            .buttonStyle(TroveButtonStyle(.solid))
            .accessibilityIdentifier("market.notice.continue")

            Button(action: declineAction) {
                Text(MarketCopy.noticeNotNow).frame(maxWidth: .infinity)
            }
            .buttonStyle(TroveButtonStyle(.outline))
            .accessibilityIdentifier("market.notice.notNow")
        }
    }
}

#Preview {
    MarketNoticeView(continueAction: {}, declineAction: {})
        .environment(\.theme, .dark)
}
