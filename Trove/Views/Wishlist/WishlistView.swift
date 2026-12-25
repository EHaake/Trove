import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// Browse the wishlist, in the Items list's own arrangement (`TabList`).
///
/// **Design's per-row "59% / $990 short / $360 surplus" progress bars, and the
/// "SELLABLE VALUE AGAINST WISHLIST" card above them, are deliberately not
/// built.** spec.md rules out exactly that framing three times over: the Sell
/// Plan is "advisory, not a target to hit", "full cost covered, or explicitly
/// falling short" is named as the thing it must not imply, and an acceptance
/// criterion forbids text implying the user is expected to cover the full
/// cost. The mock's arithmetic also measures one sellable pool against every
/// wishlist item independently, so the same gear reads as funding all four.
struct WishlistView: View {
    @State private var viewModel: WishlistViewModel
    @State private var isAddingItem = false

    /// Whether 012's file picker is up — see `ItemListView`'s twin.
    @State private var isPickingImportFile = false

    /// Whether 013's Settings sheet is up — see `ItemListView`'s twin.
    @State private var isShowingSettings = false

    /// The row whose Edit swipe action is open in the form sheet — a
    /// shortcut into the same flow the detail screen offers (T024).
    @State private var itemBeingEdited: WishlistItem?

    /// The row whose Buy swipe action is open in the purchase sheet (015 plan
    /// §8). The same optional-entry staging the Edit sheet above uses, and the
    /// same sheet the wanted entry's own page presents — the swipe is a
    /// shortcut into that flow, never a second way to record a purchase.
    @State private var itemBeingBought: WishlistItem?

    /// The row a swipe has asked to delete, held until the alert resolves it.
    /// The swipe-then-tap gesture is a fine two-step on its own; what it
    /// can't do is *say* anything — and every other delete path in the app
    /// states the cascade/nullify asymmetry before committing, so this one
    /// does too.
    ///
    /// Until T016 this was fed by `.onDelete`, which also powered the
    /// edit-mode minus button; `.swipeActions` doesn't — and since T028a
    /// removed edit mode from this screen entirely, the swipe is simply the
    /// list's one delete gesture. T001's finding records the ordering call.
    @State private var pendingDeletion: WishlistItem?

    @State private var scroll = HeaderScroll()

    @Environment(\.theme) private var theme
    @Environment(\.modelContext) private var modelContext
    @Environment(AppRouter.self) private var router
    @Environment(\.storageMode) private var storageMode
    @Environment(\.storageFallbackReason) private var storageFallbackReason
    @Environment(\.seededImportFiles) private var seededImportFiles
    /// 004: threaded into the Settings sheet — see `ItemListView`'s twin.
    @Environment(AppearanceStore.self) private var appearanceStore
    /// 004 (T009): the resolved scheme under `ThemedRoot` — see `ItemListView`'s twin.
    @Environment(\.colorScheme) private var systemColorScheme

    /// Kept for the Settings sheet — see `ItemListView`'s twin.
    private let syncMonitor: SyncMonitor

    init(modelContext: ModelContext, syncMonitor: SyncMonitor = .notSyncing) {
        self.syncMonitor = syncMonitor
        _viewModel = State(
            initialValue: WishlistViewModel(modelContext: modelContext, syncMonitor: syncMonitor)
        )
    }

    var body: some View {
        ZStack {
            theme.colors.page.ignoresSafeArea()

            TabList("Wishlist", tab: .wishlist, scroll: scroll) {
                Text(summaryLine).eyebrow()
            } controls: {
                controls
            } empty: {
                if let reason = viewModel.emptyReason {
                    emptyState(reason)
                }
            } rows: {
                rows
            }
            .safeAreaInset(edge: .top, spacing: 0) { bar }
        }
        .tabBarFade()
        // Floats over the rows on purpose — see `ItemListView`'s twin.
        .overlay(alignment: .bottomTrailing) {
            AddButton(label: "Add wanted item") { isAddingItem = true }
                .padding(.trailing, theme.metrics.gutter)
                .padding(.bottom, theme.metrics.addButtonBottom)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .navigationBar)
        // The item's own screen is the only thing this list pushes. The Sell
        // Plan is reached from there, not from here — `WishlistDetailView`
        // declares that destination.
        .tabDestination(item: Bindable(router).wishlistItemID) { itemID in
            WishlistDetailView(modelContext: modelContext, itemID: itemID)
        }
        .sheet(isPresented: $isAddingItem, onDismiss: viewModel.load) {
            NavigationStack { WishlistFormView(modelContext: modelContext) }
        }
        // The Edit swipe's sheet (T024), refetching on dismiss like the add
        // sheet above.
        .sheet(item: $itemBeingEdited, onDismiss: viewModel.load) { item in
            NavigationStack {
                WishlistFormView(modelContext: modelContext, editing: item)
            }
        }
        // The Buy swipe's sheet (015 T008, plan §8): the shared purchase
        // form, seeded by the view model exactly as the wanted entry's page
        // and the Sell Plan's are. `.sheet(item:)` over the row's entry rather
        // than a flag, so two rows can never both be being bought; the sheet
        // writes nothing itself, so what a confirmed purchase means is decided
        // here — through `markBought`, which is the one path into the store.
        .sheet(item: $itemBeingBought, onDismiss: viewModel.load) { item in
            PurchaseFormView(
                viewModel: viewModel.makePurchaseFormViewModel(for: item),
                confirm: { purchase in
                    if viewModel.markBought(item, purchase: purchase) { itemBeingBought = nil }
                    return viewModel.purchaseFailureMessage
                },
                cancel: { itemBeingBought = nil }
            )
        }
        // 013's Settings sheet — ItemListView's twin, refetching on dismiss
        // so a Delete All behind it shows here at once.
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
        // Values can change on the detail screen — an edit, the chips, or a
        // deletion — so the list refetches whenever it comes back into view.
        .onAppear(perform: viewModel.load)
        // An import landing while this screen is open changes what it should
        // show, and nothing else tells it — the view models fetch on appear
        // and hold an array rather than observing the store.
        .onChange(of: viewModel.completedImports) { viewModel.load() }
        // Pull to refresh, per plan.md's CloudKit sync section: the user says
        // when a screen should look again, rather than the screen watching the
        // store continuously. Straight into the same load() everything else
        // calls — no second fetch path to keep in step with this one.
        .refreshable {
            viewModel.load()
            // Holds the refresh open so the list doesn't snap back up
            // underneath the still-animating spinner — see RefreshPacing.
            await RefreshPacing.hold()
        }
        // The same alert, word for word, that the detail screen shows for the
        // same action — both read from WishlistDeleteCopy, so they can't
        // drift. An alert rather than a confirmation dialog for the same
        // reason the detail screens chose one.
        .alert(
            WishlistDeleteCopy.title(for: pendingDeletion?.name ?? "this item"),
            isPresented: Binding(
                get: { pendingDeletion != nil },
                set: { if !$0 { pendingDeletion = nil } }
            ),
            presenting: pendingDeletion
        ) { item in
            Button(WishlistDeleteCopy.confirm, role: .destructive) {
                viewModel.delete(id: item.id, row: item.persistentModelID)
            }
            Button(WishlistDeleteCopy.cancel, role: .cancel) {}
        } message: { _ in
            Text(WishlistDeleteCopy.message)
        }
        .onChange(of: viewModel.searchText) { viewModel.load() }
        // 011's share sheet and failure alert — ItemListView's twins, off
        // the same view-model state shape.
        .sheet(item: $viewModel.stagedExport) { staged in
            ShareSheet(urls: staged.urls)
                .presentationDetents([.medium, .large])
        }
        .alert(
            ExportCopy.failureTitle,
            isPresented: Binding(
                get: { viewModel.exportFailureMessage != nil },
                set: { if !$0 { viewModel.exportFailureMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.exportFailureMessage ?? ExportCopy.failureMessage)
        }
        // 012's file picker, 021's review and the import failure alert —
        // ItemListView's twins; see the notes there.
        .fileImporter(
            isPresented: $isPickingImportFile,
            allowedContentTypes: [.commaSeparatedText, .plainText]
        ) { result in
            if case .success(let url) = result {
                Task { await viewModel.importCSV(from: url) }
            }
        }
        .fullScreenCover(item: Binding(
            get: { viewModel.importReview },
            set: { if $0 == nil { viewModel.cancelImport() } }
        )) { staged in
            ImportReviewView(
                content: viewModel.importReview ?? staged,
                liveNotice: viewModel.importReview?.notice,
                isImporting: viewModel.isImportingFile,
                confirm: { viewModel.confirmImport() },
                cancel: { viewModel.cancelImport() }
            )
        }
        .alert(
            ImportCopy.failureTitle,
            isPresented: Binding(
                get: { viewModel.importFailureMessage != nil },
                set: { if !$0 { viewModel.cancelImport() } }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.importFailureMessage ?? "")
        }
    }

    // MARK: - Header

    /// The "…" shows over an empty list too (012 criterion 1); Sort hides with
    /// the search field and the chips.
    private var bar: some View {
        HeaderBar(title: "Wishlist", scroll: scroll) {
            if viewModel.totalCount > 0 {
                sortControl
            }
        } trailing: {
            overflowControl
        }
    }

    /// Controls for narrowing a list need a list to narrow. On a first run they
    /// were a search field over nothing and a lone "All" chip, both of which
    /// made the screen look like it had lost something rather than not started
    /// yet.
    @ViewBuilder
    private var controls: some View {
        if viewModel.totalCount > 0 {
            SearchField(placeholder: "Search wishlist", text: $viewModel.searchText)
                .padding(.horizontal, theme.metrics.gutter)
                .padding(.top, 14)

            categoryChips
                .padding(.top, 14)
                .padding(.bottom, 10)
        }
    }

    /// 012's overflow — ItemListView's twin, a system menu since `018` (plan
    /// §2). The two export rows export directly and keep their ellipsis
    /// (spec P2): a wishlist has no sold half, so there is no scope to
    /// choose, and one flag gates both — its CSV and its PDF cover exactly
    /// the same rows.
    private var overflowControl: some View {
        OverflowMenu(isBusy: viewModel.isBusy) {
            Button("Export as CSV…") { Task { await viewModel.exportCSV() } }
                .disabled(!viewModel.canExport)
            Button("Export as PDF…") { Task { await viewModel.exportPDF() } }
                .disabled(!viewModel.canExport)
            Divider()
            Button("Import from CSV…") {
                if let file = seededImportFiles[.wishlist] {
                    Task { await viewModel.importCSV(from: file) }
                } else {
                    isPickingImportFile = true
                }
            }
            Divider()
            Button("Settings") { isShowingSettings = true }
        }
        .accessibilityIdentifier("moreActions.wishlist")
    }

    /// Design's "4 WANTED · $4,740".
    private var summaryLine: String {
        let count = viewModel.items.count
        return "\(count) wanted · "
            + viewModel.totalEstimatedCostCents.formattedAsWholeCurrency(currencyCode: "USD")
    }

    /// Sort By as a system menu (`018` plan §1) — `ItemListView`'s Owned
    /// side: one `SortMenu` over the wishlist's orders, Custom's row carrying
    /// the reorder subtitle. The spoken label and the identifier stay; the
    /// "Opens sort options" hint goes — a system menu's button announces
    /// itself as a pop-up button (criterion 11).
    private var sortControl: some View {
        SortMenu(options: WishlistViewModel.SortOrder.allCases, selection: viewModel.sortOrder,
                 label: \.label, manualOrder: .custom) { viewModel.sortOrder = $0; viewModel.load() }
            .accessibilityLabel("Sort by \(viewModel.sortOrder.label)")
            .accessibilityIdentifier("sortOptions.wishlist")
    }

    // MARK: - Rows

    private var rows: some View {
        WishlistRows(
            rows: viewModel.items.map { (item: $0, trend: viewModel.trend(for: $0.id)) },
            canReorder: viewModel.canReorder,
            openPage: { router.wishlistItemID = $0.id },
            askToDelete: { pendingDeletion = $0 },
            edit: { itemBeingEdited = $0 },
            buy: { itemBeingBought = $0 },
            copy: { viewModel.duplicate(id: $0.id) },
            move: { viewModel.move(fromOffsets: $0, toOffset: $1) },
            moveUp: { viewModel.moveUp(id: $0.id) },
            moveDown: { viewModel.moveDown(id: $0.id) }
        )
    }

    // MARK: - Filter

    private var categoryChips: some View {
        ChipScroll(inset: theme.metrics.gutter) {
            chip(label: "All", path: "")
            ForEach(viewModel.categoryOptions, id: \.self) { path in
                chip(label: viewModel.categoryLabels[path] ?? path, path: path)
            }
        }
    }

    private func chip(label: String, path: String) -> some View {
        let isSelected = viewModel.categoryFilter == path

        return CategoryChip(path: label, isSelected: isSelected) {
            viewModel.categoryFilter = path
            viewModel.load()
        }
    }

    // MARK: - Empty

    /// See `ItemListView.detail(_:)` — the filtered cases keep their context
    /// mid-import and say they may be incomplete, rather than being replaced.
    private func detail(_ base: String) -> String {
        ListEmptyReason.detail(base, mayStillBeImporting: viewModel.mayStillBeImporting)
    }

    /// Every case the item list has except the un-valued one and the two sold
    /// ones, none of which can arise here — nothing on a wishlist is owned yet,
    /// so nothing on it has a value to be missing or a sale to have happened.
    /// They fold into the first-launch invitation anyway, so an unreachable
    /// case can never leave this screen blank. The
    /// shared `ListEmptyReason` is still what decides
    /// which, so the two screens can't end up disagreeing about what "empty"
    /// means.
    ///
    /// The copy differs from the item list's throughout, because the wishlist
    /// is about wanting rather than owning and "no gear yet" would be the wrong
    /// sentence on a screen that never holds gear.
    @ViewBuilder
    private func emptyState(_ reason: ListEmptyReason) -> some View {
        switch reason {
        case .stillSyncing:
            EmptyStateView(
                mark: .stillSyncing,
                headline: "Catching up with iCloud",
                detail: "Your list is on its way to this device. It'll appear here as it arrives."
            )

        case .nothingAdded, .everythingIsValued, .nothingSold, .everythingSold:
            EmptyStateView(
                mark: .asset("TabWishlist"),
                headline: "Nothing on the list yet",
                detail: "Keep track of what you're after, and Trove can work out which gear could fund it.",
                action: .init(label: "Add something you want", isProminent: true) { isAddingItem = true }
            )

        case .searchMatchedNothing(let query):
            EmptyStateView(
                mark: .system("magnifyingglass"),
                headline: "No matches for \u{201C}\(query)\u{201D}",
                detail: detail("Only names are searched here."),
                action: .init(label: "Clear search") {
                    viewModel.searchText = ""
                    viewModel.load()
                }
            )

        case .categoryMatchedNothing:
            EmptyStateView(
                mark: .system("line.3.horizontal.decrease"),
                headline: "Nothing in this category",
                detail: detail("The rest of your list is still here — the filter is just narrow."),
                action: .init(label: "Show the whole list") {
                    viewModel.categoryFilter = ""
                    viewModel.load()
                }
            )
        }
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
                     estimatedCostCents: 240_000, notes: "v4 only", desireToOwn: 3),
        WishlistItem(name: "Vox AC15 Custom", categoryPath: "Music/Amps",
                     estimatedCostCents: 105_000),
        WishlistItem(name: "Hasselblad 80mm f/2.8 CF", categoryPath: "Photography/Lenses",
                     estimatedCostCents: 95_000),
    ].enumerated() {
        wanted.sortOrder = index
        context.insert(wanted)
    }

    return NavigationStack {
        WishlistView(modelContext: context)
    }
    .environment(\.theme, .dark)
    .environment(SyncMonitor.notSyncing)
    .preferredColorScheme(.dark)
}
