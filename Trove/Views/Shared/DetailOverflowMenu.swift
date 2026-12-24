import SwiftUI

/// Edit and Delete on a detail screen, behind one circular "..." button —
/// with an optional row between them (`006` plan §5).
///
/// Replaces the permanent `Edit` `Delete` pair both detail screens carried
/// through Phase 7. Two always-visible words in the nav bar — one of them a
/// destructive action a thumb-width from the other — read as dated against the
/// rest of the app's iOS 26 treatment: the floating `AddButton`, the
/// translucent tab bar, the circular back chevron this sits opposite.
///
/// **Delete keeps its `.destructive` role**, which is what makes the system
/// draw it in red and separate it from the rest of the menu. That's the only
/// signal a menu row has, so it isn't decorative.
///
/// **A system menu, like every menu in the app** (`018` criterion 10): it
/// lives in the navigation bar beside the system back chevron, drawn in the
/// system's circle. Until `018` it was the app's one system menu (013
/// Amendment A, Decision 17: bespoke inside the page, system in the bars);
/// `018` reversed that rule and made the header's "…" and Sort By system
/// menus too (`OverflowMenu`, `SortMenu`). `MenuPolicyTests` pins that
/// this file still composes a `Menu`.
///
/// This changes how Edit and Delete are *reached*, and nothing else. Each
/// screen still owns its own edit sheet and its own delete confirmation —
/// including `WishlistDetailView`'s alert about the cascade/nullify asymmetry,
/// which says something this component has no way to know.
///
/// `006` gave the first row a title of its own and added the middle one, so
/// one item's page can offer Edit / **Mark as sold…** / Delete while it is
/// owned and **Edit sale…** / **Return to collection…** / Delete once it is
/// sold. The original `(noun:edit:delete:)` initializer is kept and still
/// means "Edit"/pencil with nothing between, which was what the wishlist's
/// page asked for through `006` — that spec left it untouched.
///
/// **`015` reversed that** (plan §8, criterion 2): the wanted entry's page
/// takes the middle row too, offering Edit / **Mark as bought…** / Delete
/// through the same `(noun:edit:middle:delete:)` initializer, so both detail
/// screens now build their rows themselves and the sentence above holds only
/// as history (`specs/006-mark-as-sold/plan.md` carries the pointer). The
/// two-argument initializer stays all the same, and is not dead: the preview
/// at the foot of this file calls it, and a preview is invisible to the
/// source scans that read this file (they stop at it), so a scan reporting
/// the initializer unused would be wrong — removing it is no part of what
/// `015` set out to do, and would break that preview.
struct DetailOverflowMenu: View {
    /// One row of the menu: what it says, the SF Symbol beside it, and what
    /// it does. Delete is not a `Row` — its `.destructive` role and its word
    /// are the component's own, not a caller's choice.
    struct Row {
        let title: String
        let systemImage: String
        let action: () -> Void
    }

    /// What the menu acts on, for VoiceOver — "item", "wanted item". Reads as
    /// "More actions for this item".
    let noun: String
    let edit: Row
    /// The row between Edit and Delete, or nothing.
    var middle: Row?
    let delete: () -> Void
    /// Dots on the page, with no glass around them (`025` plan §14 D4). The
    /// wishlist's page keeps the system's circle until `025` T016.
    var isPlain = false

    /// The shape both detail screens used through `005`: Edit, then Delete.
    init(noun: String, edit: @escaping () -> Void, delete: @escaping () -> Void) {
        self.init(
            noun: noun,
            edit: Row(title: "Edit", systemImage: "pencil", action: edit),
            middle: nil,
            delete: delete
        )
    }

    init(noun: String, edit: Row, middle: Row?, isPlain: Bool = false, delete: @escaping () -> Void) {
        self.noun = noun
        self.edit = edit
        self.middle = middle
        self.isPlain = isPlain
        self.delete = delete
    }

    @Environment(\.theme) private var theme
    /// `OverflowMenu`'s, for the plain dots.
    @ScaledMetric(relativeTo: .largeTitle) private var glyphSize: CGFloat = 15.5

    var body: some View {
        Menu {
            Button(edit.title, systemImage: edit.systemImage, action: edit.action)
            if let middle {
                Button(middle.title, systemImage: middle.systemImage, action: middle.action)
            }
            Button("Delete", systemImage: "trash", role: .destructive, action: delete)
        } label: {
            if isPlain {
                Image(systemName: "ellipsis")
                    .font(.system(size: glyphSize))
                    // The bar would draw it a size larger.
                    .imageScale(.medium)
                    .foregroundStyle(theme.colors.ink)
                    // The system keeps its bar's items further from the edge
                    // than the gutter the last dot lines up with.
                    .offset(x: 8)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            } else {
                Image(systemName: "ellipsis")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(theme.colors.textBody)
                    // A square frame, so the circle the system draws around it in
                    // the nav bar is a circle rather than an oval.
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())
            }
        }
        .accessibilityLabel("More actions for this \(noun)")
    }
}

#Preview {
    NavigationStack {
        ZStack {
            Theme.dark.colors.background.ignoresSafeArea()
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                DetailOverflowMenu(noun: "item", edit: {}, delete: {})
            }
        }
    }
    .environment(\.theme, .dark)
    .preferredColorScheme(.dark)
}
