import SwiftUI

/// The one-time notice that stands in front of the stock-photo picker the
/// first time Find a photo… is used on this device (spec 005 criterion 1,
/// §5; plan §6). It has the picker's title, so the two read as one sheet.
///
/// A sheet's first phase rather than an alert, because an alert can hold no
/// link, and the first phase of the *same* sheet the picker uses, so no
/// presentation binding is written mid-flight — 002's `MarketNoticeView`
/// shape, with 005's copy.
///
/// **Continue is the only thing that acknowledges it.** Not now — and the
/// swipe-down the host screens treat as Not now — leave the flag alone, so the
/// notice comes back next time. This view decides none of that: it calls the
/// two closures it is handed and nothing else. The once-only gating is the
/// host's (T009/T010).
///
/// Every word comes from `StockPhotoCopy`; this file contains no string
/// literal with a space in it.
struct PhotoNoticeView: View {
    let continueAction: () -> Void
    let declineAction: () -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        SheetStep(title: StockPhotoCopy.pickerTitle) {
            VStack(alignment: .leading, spacing: 4) {
                Text(StockPhotoCopy.noticeBody)
                    .font(theme.typography.italic)
                    .foregroundStyle(theme.colors.muted)
                    .lineSpacing(3)

                // On a line of its own: a `Link` is a view, and can't flow
                // inside a `Text`.
                Link(destination: StockPhotoCopy.privacyPolicyURL) {
                    Text(StockPhotoCopy.noticeLinkTitle).multilineTextAlignment(.leading)
                }
                .buttonStyle(TroveButtonStyle(.text))
                .accessibilityIdentifier("stockphoto.notice.privacy")
            }
            .padding(.top, 14)
        } buttons: {
            Button(action: continueAction) {
                Text(StockPhotoCopy.noticeContinue).frame(maxWidth: .infinity)
            }
            .buttonStyle(TroveButtonStyle(.solid))
            .accessibilityIdentifier("stockphoto.notice.continue")

            Button(action: declineAction) {
                Text(StockPhotoCopy.noticeNotNow).frame(maxWidth: .infinity)
            }
            .buttonStyle(TroveButtonStyle(.outline))
            .accessibilityIdentifier("stockphoto.notice.notNow")
        }
    }
}

#Preview {
    PhotoNoticeView(continueAction: {}, declineAction: {})
        .environment(\.theme, .dark)
}
