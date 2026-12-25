import SwiftData
import SwiftUI

/// The Plans tab (009 plan §11): every sell plan, split into the ones still
/// waiting on their purchase and the ones whose wanted item has been bought.
///
/// The Items list's arrangement (`TabList`) with only what the spec asks for:
/// a count, the Active / Completed tabs, then the rows or the empty state. The
/// "…" holds Settings alone (plan QA3, Amendment A's criterion 21 — every tab
/// reaches Settings). No search, no category chips, and no money anywhere
/// (plan Q8, criterion 8). The row value alone doesn't guarantee that — a row's
/// photos reach their item, and so its prices, through `Photo.item` — so
/// what keeps money off the screen is `PlansWiringTests`'
/// `theScreenDrawsNoMoneyAndReachesNoStore`.
struct PlansView: View {
    @State private var viewModel: PlansViewModel

    /// The row whose Buy swipe is open in the purchase sheet (plan Q13) —
    /// `WishlistView`'s `itemBeingBought` staging, over the plan's row.
    @State private var planBeingBought: PlansViewModel.PlanRow?

    /// The row a swipe has asked to delete, held until the alert resolves it
    /// — the swipe stages, the alert commits through the view model (Q12).
    @State private var pendingDeletion: PlansViewModel.PlanRow?

    /// Amendment A (plan QA3): the "…" opens Settings, as on the other tabs.
    @State private var isShowingSettings = false

    /// Whether a request from another tab still has to take the list to its top.
    @State private var returnsToTop = false

    @State private var scroll = HeaderScroll()

    @Environment(\.theme) private var theme
    @Environment(\.modelContext) private var modelContext
    @Environment(AppRouter.self) private var router
    @Environment(\.storageMode) private var storageMode
    @Environment(\.storageFallbackReason) private var storageFallbackReason
    /// 004: threaded into the Settings sheet — see `ItemListView`'s twin.
    @Environment(AppearanceStore.self) private var appearanceStore
    /// 004 (T009): the resolved scheme under `ThemedRoot` — see `ItemListView`'s twin.
    @Environment(\.colorScheme) private var systemColorScheme

    /// Kept for the Sell Plan screens this tab pushes and for the Settings
    /// sheet, which take the monitor the way this screen does.
    private let syncMonitor: SyncMonitor

    init(modelContext: ModelContext, syncMonitor: SyncMonitor = .notSyncing) {
        self.syncMonitor = syncMonitor
        _viewModel = State(
            initialValue: PlansViewModel(modelContext: modelContext, syncMonitor: syncMonitor)
        )
    }

    var body: some View {
        ZStack {
            theme.colors.page.ignoresSafeArea()

            ScrollViewReader { proxy in
                TabList(SellPlanCopy.tab, tab: .plans, scroll: scroll, hasAddButton: false) {
                    Text(countLine).eyebrow()
                } controls: {
                    // Outside the sort's gate and the empty state, so a side
                    // with nothing on it keeps the way back. Never bound to
                    // `side`: a tap asks `show(_:)`, which reloads and clears
                    // nothing, so each side keeps its own sort.
                    SideTabs(side: viewModel.side, select: { viewModel.show($0) })
                        .padding(.horizontal, theme.metrics.gutter)
                        .padding(.top, 18)
                        .padding(.bottom, 10)
                } empty: {
                    if let reason = viewModel.emptyReason {
                        emptyState(reason)
                    }
                } rows: {
                    rows
                }
                // Both: a request can land before the list is there.
                .onAppear { returnToTop(using: proxy) }
                .onChange(of: returnsToTop) { returnToTop(using: proxy) }
            }
            .safeAreaInset(edge: .top, spacing: 0) { bar }
        }
        .tabBarFade()
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .navigationBar)
        // The one destination for this stack, and the only push mechanism:
        // row taps go through the router's bound `plansPath`, so the
        // Dashboard's `showActivePlans()` pop clears whatever is open —
        // `ItemListView`'s T039 lesson. The Sell Plan decides for itself
        // whether it is the live plan or the completed record.
        .tabDestination(for: UUID.self) { wishlistItemID in
            SellPlanView(modelContext: modelContext, wishlistItemID: wishlistItemID, syncMonitor: syncMonitor)
        }
        // The Buy swipe's sheet (plan Q13): the shared purchase form, seeded
        // by the view model exactly as the other three hosts seed theirs,
        // over the staged row so two rows can never both be being bought.
        // The write is `markBought`'s; the reload on dismiss moves the row to
        // Completed (criterion 14).
        .sheet(item: $planBeingBought, onDismiss: viewModel.load) { row in
            PurchaseFormView(
                viewModel: viewModel.makePurchaseFormViewModel(for: row),
                confirm: { purchase in
                    if viewModel.markBought(row, purchase: purchase) { planBeingBought = nil }
                    return viewModel.purchaseFailureMessage
                },
                cancel: { planBeingBought = nil }
            )
        }
        // Values change on the Sell Plan behind a row — a selection, a sale, a
        // purchase, a deleted plan — so the list refetches whenever it comes
        // back into view. The Dashboard's request is applied first, so the
        // load reads the side it asked for.
        .onAppear {
            applyActivePlansRequest()
            viewModel.load()
        }
        .onChange(of: router.wantsActivePlans) { applyActivePlansRequest() }
        // An import landing, or the carry-over finishing, changes what this
        // screen should show, and nothing else tells it (plan Q3).
        .onChange(of: viewModel.completedImports) { viewModel.load() }
        .onChange(of: viewModel.settledCount) { viewModel.load() }
        // Pull to refresh — the list screens' twin: the same load(), held
        // open by RefreshPacing so the list doesn't snap back under the
        // spinner.
        .refreshable {
            viewModel.load()
            await RefreshPacing.hold()
        }
        // The delete alert (Q12): one sentence frame whose one clause names
        // what stays — the wishlist entry on Active, the bought item on
        // Completed — read from the row being deleted.
        .alert(
            SellPlanCopy.deleteTitle(for: pendingDeletion?.name ?? SellPlanCopy.deleteTitleFallbackName),
            isPresented: Binding(
                get: { pendingDeletion != nil },
                set: { if !$0 { pendingDeletion = nil } }
            ),
            presenting: pendingDeletion
        ) { row in
            Button(SellPlanCopy.deleteConfirm, role: .destructive) {
                viewModel.deletePlan(rowID: row.rowID)
            }
            Button(SellPlanCopy.deleteCancel, role: .cancel) {}
        } message: { row in
            Text(SellPlanCopy.deleteMessage(isCompleted: row.isCompleted))
        }
        // The Settings sheet, reached from the "…" since Amendment A — the
        // Dashboard's block. The dismissal runs the same load appear does, so
        // a Delete all behind it empties this list at once.
        .sheet(isPresented: $isShowingSettings, onDismiss: viewModel.load) {
            NavigationStack {
                SettingsView(
                    modelContext: modelContext,
                    appearanceStore: appearanceStore,
                    syncMonitor: syncMonitor,
                    storageMode: storageMode,
                    storageFallbackReason: storageFallbackReason
                )
            }
            // 004 (T009): the sheet adopts the resolved scheme so a live
            // appearance switch follows — see `ItemListView`'s twin.
            .preferredColorScheme(appearanceStore.choice.sheetColorScheme(device: systemColorScheme))
        }
    }

    // MARK: - Header

    /// Sort hides over an empty side, as on the list screens; the "…" always
    /// shows, since Settings is never gated (plan QA3).
    private var bar: some View {
        HeaderBar(title: SellPlanCopy.tab, scroll: scroll) {
            if !viewModel.rows.isEmpty {
                sortControl
            }
        } trailing: {
            overflowControl
        }
    }

    /// "3 active", over the title as "3 wanted" is on the Wishlist.
    private var countLine: String {
        "\(viewModel.rows.count) \(viewModel.side == .active ? SellPlanCopy.active : SellPlanCopy.completed)"
    }

    /// Never busy: nothing runs from this tab. Settings alone (plan QA3):
    /// plans are in no export, so Export and Import stay the lists'. A
    /// one-row system menu since `018` (plan §2), as on the Dashboard.
    private var overflowControl: some View {
        OverflowMenu(isBusy: false) {
            Button("Settings") { isShowingSettings = true }
        }
        .accessibilityIdentifier("moreActions.plans")
    }

    /// Sort By as a system menu (`018` plan §1) — `ItemListView`'s twin: one
    /// `SortMenu` per side, each over that side's own orders and calling that
    /// side's own intent, which sets the order and reloads the rows. No row
    /// carries the reorder subtitle — a plan list has no manual order to drag
    /// into (009 plan P5). The spoken label and the identifier stay; the
    /// "Opens sort options" hint goes (criterion 11). The Active side's
    /// label is the order's short `badgeLabel` ("Wishlist" for
    /// "Wishlist order", Decision 23); the spoken label keeps the full name.
    @ViewBuilder private var sortControl: some View {
        Group {
            switch viewModel.side {
            case .active:
                SortMenu(options: PlansViewModel.ActiveSortOrder.allCases, selection: viewModel.activeSortOrder,
                         label: \.label, badgeLabel: \.badgeLabel) { viewModel.setActiveSort($0) }
            case .completed:
                SortMenu(options: PlansViewModel.CompletedSortOrder.allCases, selection: viewModel.completedSortOrder,
                         label: \.label) { viewModel.setCompletedSort($0) }
            }
        }
        .accessibilityLabel("Sort by \(viewModel.visibleSortLabel)")
        .accessibilityIdentifier("sortOptions.plans")
    }

    // MARK: - Rows

    private var rows: some View {
        PlanRows(
            rows: viewModel.rows,
            side: viewModel.side,
            // Pushed through the router's bound path, so a cross-tab pop can
            // clear it — `ItemListView`'s twin.
            openPlan: { router.plansPath.append($0.id) },
            askToDelete: { pendingDeletion = $0 },
            buy: { planBeingBought = $0 }
        )
    }

    private func returnToTop(using proxy: ScrollViewProxy) {
        guard returnsToTop else { return }
        proxy.scrollTo(TabListHeader.id, anchor: .top)
        returnsToTop = false
    }

    // MARK: - Empty

    /// The view model's four reasons (plan Q10), each saying what is actually
    /// missing (criterion 16). No action on any: the Plans tab adds nothing
    /// itself — a plan starts from a wishlist entry, which the copy names.
    @ViewBuilder
    private func emptyState(_ reason: PlansViewModel.EmptyReason) -> some View {
        switch reason {
        case .stillSyncing:
            EmptyStateView(
                mark: .stillSyncing,
                headline: "Catching up with iCloud",
                detail: SellPlanCopy.stillSyncingDetail
            )

        case .noPlans:
            EmptyStateView(
                mark: .asset("TabPlans"),
                headline: SellPlanCopy.noPlansHeadline,
                detail: SellPlanCopy.noPlansDetail
            )

        case .nothingWanted:
            EmptyStateView(
                mark: .asset("TabWishlist"),
                headline: SellPlanCopy.nothingWantedHeadline,
                detail: SellPlanCopy.nothingWantedDetail
            )

        case .nothingCompleted:
            EmptyStateView(
                mark: .asset("TabPlans"),
                headline: SellPlanCopy.nothingCompletedHeadline,
                detail: SellPlanCopy.nothingCompletedDetail
            )
        }
    }

    // MARK: - Requests

    /// The Dashboard's Plans card asks for the Active side; this screen owns
    /// the side, so it applies the request and clears it — a later visit then
    /// keeps whichever side the person has since chosen.
    private func applyActivePlansRequest() {
        guard router.wantsActivePlans else { return }
        viewModel.show(.active)
        returnsToTop = true
        router.clearPlansRequest()
    }
}

#Preview {
    let container = try! ModelContainer(
        for: TroveSchema.combinedSchema,
        configurations: ModelConfiguration(schema: TroveSchema.combinedSchema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    )
    let context = ModelContext(container)
    for (index, wanted) in [
        WishlistItem(name: "Leica Summicron 35mm f/2 (v4)", categoryPath: "Photography/Lenses",
                     estimatedCostCents: 240_000),
        WishlistItem(name: "Vox AC15 Custom", categoryPath: "Music/Amps",
                     estimatedCostCents: 105_000),
    ].enumerated() {
        wanted.sortOrder = index
        context.insert(wanted)
        _ = SellPlanStore.create(for: wanted, at: .now)
    }

    return NavigationStack {
        PlansView(modelContext: context)
    }
    .environment(\.theme, .dark)
    .environment(AppRouter())
    .environment(SyncMonitor.notSyncing)
    .environment(AppearanceStore())
    .preferredColorScheme(.dark)
}
