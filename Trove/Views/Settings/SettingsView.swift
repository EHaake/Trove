import SwiftData
import SwiftUI

/// The Settings sheet (013): export-everything, the blank templates, the
/// iCloud row, Delete All for each list and for every sell plan (009
/// Amendment A), and About — reached from every tab's "…" menu, presented as a sheet, with the form sheets' chrome.
///
/// The detail screens' pieces rather than a system list: `DetailSection`s with
/// `RuledRow`s in them, red for the three destructive ones (`design/tokens.md`,
/// "Settings"). Everything it shows comes from `SettingsViewModel`; the view
/// decides only layout.
struct SettingsView: View {
    @State private var viewModel: SettingsViewModel

    /// The app-level appearance choice, threaded in like `syncMonitor` from
    /// its hosts (004): the chips below write to it directly, so a pick
    /// propagates by observation with no relaunch. Not routed through
    /// `SettingsViewModel` — there's no derivation to place there.
    let appearanceStore: AppearanceStore

    @State private var scroll = HeaderScroll()

    /// The screen's content, which the title's place is measured from.
    private static let pageID = "page"

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.dismiss) private var dismiss

    /// The presenting list view threads `appearanceStore`, `syncMonitor`, the
    /// storage mode and the fallback reason in — the way `ContentView` threads
    /// them into every screen — so the sheet never reads an observable from the
    /// environment it might not have.
    init(
        modelContext: ModelContext,
        appearanceStore: AppearanceStore,
        syncMonitor: SyncMonitor = .notSyncing,
        storageMode: StorageMode = .cloudKit,
        storageFallbackReason: String? = nil
    ) {
        self.appearanceStore = appearanceStore
        _viewModel = State(
            initialValue: SettingsViewModel(
                modelContext: modelContext,
                syncMonitor: syncMonitor,
                storageMode: storageMode,
                storageFallbackReason: storageFallbackReason
            )
        )
    }

    private static let title = "Settings"

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 30) {
                PageTitle(Self.title)
                    .accessibilityAddTraits(.isHeader)
                    .onGeometryChange(for: CGFloat.self) { $0.frame(in: .named(Self.pageID)).maxY } action: {
                        scroll.titleBottom = $0
                    }
                VStack(alignment: .leading, spacing: theme.metrics.sectionGap) {
                    appearanceSection
                    exportSection
                    templatesSection
                    marketSection
                    iCloudSection
                    deleteSection
                    aboutSection
                }
            }
            .padding(.horizontal, theme.metrics.gutter)
            // As far from the bar's words as the prototype's: its bar is lower.
            .padding(.top, -2)
            .padding(.bottom, theme.metrics.sectionGap)
            .coordinateSpace(.named(Self.pageID))
        }
        .scrollEdgeEffectHidden(true, for: .top)
        .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y + $0.contentInsets.top } action: { _, distance in
            scroll.distance = distance
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            Color.clear.frame(height: 0).barGround(scroll, on: theme.colors.raise)
        }
        .background(theme.colors.raise, ignoresSafeAreaEdges: .all)
        .navigationTitle(Self.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                BarTitle(text: Self.title, scroll: scroll)
            }
            // Never disabled (spec P4): leaving mid-export abandons the
            // sheet's state, and a delete completes regardless.
            ToolbarItem(placement: .topBarTrailing) {
                CancelButton(label: "Done") { dismiss() }
                    // The bar keeps its items nearer the edge than the gutter.
                    .fixedSize()
                    .padding(.trailing, 7)
            }
            .sharedBackgroundVisibility(.hidden)
        }
        .onAppear(perform: viewModel.load)
        // The share sheet presents over Settings and returns to it. One
        // sheet for one file or two — `StagedExport` is a set since T002.
        .sheet(item: $viewModel.stagedExport) { staged in
            ShareSheet(urls: staged.urls)
                .presentationDetents([.medium, .large])
        }
        // One alert off one optional (012's lesson), switching on the
        // case. The confirm button calls the intent *plainly*: the binding
        // below writes `alert` nil on any tap before a spawned task would
        // run, and the intent takes its target as a parameter for exactly
        // that reason (T017).
        .alert(
            viewModel.alertTitle,
            isPresented: Binding(
                get: { viewModel.alert != nil },
                set: { if !$0 { viewModel.alert = nil } }
            ),
            presenting: viewModel.alert
        ) { alert in
            switch alert {
            case .confirmDelete(let target, _):
                Button(DeleteAllCopy.confirm, role: .destructive) {
                    viewModel.confirmDeleteAll(target)
                }
                Button(DeleteAllCopy.cancel, role: .cancel) {
                    viewModel.cancelDeleteAll()
                }
            case .deleteFailed, .exportFailed:
                Button("OK", role: .cancel) {}
            }
        } message: { _ in
            Text(viewModel.alertMessage)
        }
    }

    // MARK: - Sections, in spec order

    /// 004: Automatic, Light and Dark, first on the screen. Chips, because the
    /// system's switch can't be tinted (`025` plan Q9). The words come from
    /// `AppearanceChoice.displayName`, never typed here.
    ///
    /// 004 (T009): the sheet hosting this view adopts the resolved colour scheme
    /// via `.preferredColorScheme` in each of its hosts, so a live switch
    /// re-colours the system's own parts too.
    private var appearanceSection: some View {
        DetailSection(title: "Appearance") {
            WrapLayout {
                ForEach(AppearanceChoice.allCases, id: \.self) { choice in
                    ChoiceChip(title: choice.displayName, isSelected: appearanceStore.choice == choice) {
                        appearanceStore.choice = choice
                    }
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Appearance")
        }
    }

    private var exportSection: some View {
        DetailSection(title: "Export") {
            rows {
                SettingsActionRow(
                    title: "Export All as CSV…",
                    isActing: viewModel.activity == .exportCSV,
                    isEnabled: viewModel.canExportEverything && !viewModel.isBusy,
                    opensShareSheet: true
                ) {
                    Task { await viewModel.exportEverythingAsCSV() }
                }
                SettingsActionRow(
                    title: "Export All as PDF…",
                    isActing: viewModel.activity == .exportPDF,
                    isEnabled: viewModel.canExportEverything && !viewModel.isBusy,
                    isLast: true,
                    opensShareSheet: true
                ) {
                    Task { await viewModel.exportEverythingAsPDF() }
                }
            }
        }
    }

    private var templatesSection: some View {
        DetailSection(title: "Templates") {
            rows {
                SettingsActionRow(
                    title: "Items Template…",
                    isActing: viewModel.activity == .itemsTemplate,
                    isEnabled: !viewModel.isBusy,
                    opensShareSheet: true
                ) {
                    Task { await viewModel.exportItemsTemplate() }
                }
                SettingsActionRow(
                    title: "Wishlist Template…",
                    isActing: viewModel.activity == .wishlistTemplate,
                    isEnabled: !viewModel.isBusy,
                    isLast: true,
                    opensShareSheet: true
                ) {
                    Task { await viewModel.exportWishlistTemplate() }
                }
            }
        }
    }

    /// 002: one row that walks every matched item, with the walk's position
    /// beside it and, when it stops early, one line saying why (Q12 — a
    /// status line, never an alert: Settings presents exactly one alert, and
    /// it belongs to Delete All).
    private var marketSection: some View {
        DetailSection(title: MarketCopy.settingsSectionTitle) {
            rows {
                SettingsActionRow(
                    title: MarketCopy.refreshAll,
                    isActing: viewModel.activity == .refreshMarket,
                    isEnabled: viewModel.canRefreshMarketValues && !viewModel.isBusy,
                    isLast: true,
                    detail: viewModel.marketRefreshProgress.map {
                        MarketCopy.progress(done: $0.done, total: $0.total)
                    }
                ) {
                    Task { await viewModel.refreshMarketValues() }
                }
                .accessibilityIdentifier("settings.refreshMarket")
                // Every status this screen shows is a stopped walk, so the
                // line is always the failure colour.
                if let status = viewModel.marketRefreshStatus {
                    Text(status)
                        .font(theme.typography.italic)
                        .foregroundStyle(theme.colors.red)
                        .fixedSize(horizontal: false, vertical: true)
                }
                // Decision 38: a walk that found nothing due says so — the
                // same line shape, in the quiet colour, since nothing failed.
                if let note = viewModel.marketRefreshNote {
                    Text(note)
                        .font(theme.typography.italic)
                        .foregroundStyle(theme.colors.muted)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("settings.refreshMarket.note")
                }
            }
        }
    }

    /// Read-only and live: the view model reads the monitor's phase, so a
    /// sync finishing changes this without leaving the screen.
    private var iCloudSection: some View {
        DetailSection(title: "iCloud", aside: viewModel.syncStatus.headline) {
            prose(viewModel.syncStatus.detail)
        }
        .accessibilityElement(children: .combine)
    }

    private var deleteSection: some View {
        DetailSection(title: "Delete") {
            VStack(alignment: .leading, spacing: 14) {
                rows {
                    SettingsActionRow(
                        title: "Delete All Items…",
                        isActing: viewModel.activity == .deleteItems,
                        isEnabled: viewModel.canDeleteItems && !viewModel.isBusy,
                        isDestructive: true,
                        accessibilityHint: "Permanently deletes every item in your library."
                    ) {
                        viewModel.requestDeleteAll(.items)
                    }
                    SettingsActionRow(
                        title: "Delete All Wishlist Items…",
                        isActing: viewModel.activity == .deleteWishlist,
                        isEnabled: viewModel.canDeleteWishlist && !viewModel.isBusy,
                        isDestructive: true,
                        accessibilityHint: "Permanently deletes every item on your wishlist."
                    ) {
                        viewModel.requestDeleteAll(.wishlist)
                    }
                    // 009 Amendment A (Decision 18, plan QA4): the plans only,
                    // dimmed when there are none.
                    SettingsActionRow(
                        title: "Delete All Sell Plans…",
                        isActing: viewModel.activity == .deleteSellPlans,
                        isEnabled: viewModel.canDeleteSellPlans && !viewModel.isBusy,
                        isLast: true,
                        isDestructive: true,
                        accessibilityHint: "Permanently deletes every sell plan, active and completed."
                    ) {
                        viewModel.requestDeleteAll(.sellPlans)
                    }
                }
                // The mitigation sits on the same screen, and says so.
                prose(DeleteAllCopy.footer)
            }
        }
    }

    private var aboutSection: some View {
        DetailSection(title: "About") {
            VStack(alignment: .leading, spacing: 0) {
                Text("Trove")
                    .serif(.heading)
                    .foregroundStyle(theme.colors.ink)
                Text("Your Gear, Valued.")
                    .font(theme.typography.italic)
                    .foregroundStyle(theme.colors.muted)
                    .padding(.top, 2)
                Text(viewModel.versionLine)
                    .font(theme.typography.rowItalic)
                    .foregroundStyle(theme.colors.muted)
                    .padding(.top, 2)
                // 002 (Decisions 12, 13, 18, 25): Reverb's attribution
                // verbatim, the contact address, and the policy the notice
                // links to — every string and both destinations from
                // `MarketCopy`, so nothing here is typed twice.
                prose(MarketCopy.attribution)
                    .padding(.top, 14)
                    .padding(.bottom, 8)
                Link(destination: MarketCopy.contactURL) {
                    Text(MarketCopy.contactAddress).multilineTextAlignment(.leading)
                }
                .buttonStyle(TroveButtonStyle(.text))
                .accessibilityIdentifier("about.contact")
                Link(destination: MarketCopy.privacyPolicyURL) {
                    Text(MarketCopy.privacyPolicyTitle).multilineTextAlignment(.leading)
                }
                .buttonStyle(TroveButtonStyle(.text))
                .padding(.top, typeSize.isAccessibilitySize ? 16 : 0)
                .accessibilityIdentifier("about.privacy")
            }
        }
    }

    /// A row of one line is as low as the prototype's of two, which leaves more
    /// air around its words. This puts the first as far under the rule.
    private func rows(@ViewBuilder _ content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 0, content: content)
            .padding(.vertical, -10)
    }

    private func prose(_ text: String) -> some View {
        Text(text)
            .font(theme.typography.body)
            .foregroundStyle(theme.colors.muted)
            .lineSpacing(3.5)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// One action row: red for the three destructive ones, dimmed when there's
/// nothing to act on, with the compact spinner trailing while it is the acting
/// row.
///
/// The destructive rows carry the role *and* an explicit hint:
/// `ButtonRole.destructive` isn't documented to announce anything outside
/// alerts and menus, and with `.plain` styling it draws nothing either, so
/// criterion 18's "announced as destructive" rests on the hint.
private struct SettingsActionRow: View {
    let title: String
    let isActing: Bool
    let isEnabled: Bool
    var isLast = false
    /// 002's "3 of 12", ahead of the spinner.
    var detail: String?
    /// The prototype's chevron: the row leads somewhere. The others act here.
    var opensShareSheet = false
    var isDestructive = false
    var accessibilityHint: String?
    let action: () -> Void

    @Environment(\.theme) private var theme
    @ScaledMetric(relativeTo: .subheadline) private var chevronSize: CGFloat = 12

    var body: some View {
        Button(role: isDestructive ? .destructive : nil, action: action) {
            RuledRow(number: nil, isLast: isLast, isSlim: true) {
                HStack(spacing: theme.metrics.rowGap) {
                    StackingRow(spacing: theme.metrics.rowGap) {
                        Text(title)
                            .font(theme.typography.rowTitle)
                            .foregroundStyle(color)
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        if let detail {
                            Text(detail)
                                .font(theme.typography.italic)
                                .foregroundStyle(theme.colors.muted)
                        }
                    }
                    if isActing {
                        ProgressView()
                            .controlSize(.small)
                            .tint(theme.colors.brass)
                    } else if opensShareSheet {
                        Image(systemName: "chevron.right")
                            .font(.system(size: chevronSize))
                            .foregroundStyle(color)
                            .accessibilityHidden(true)
                    }
                }
            }
        }
        .buttonStyle(SettingsRowStyle())
        .disabled(!isEnabled)
        .accessibilityHint(accessibilityHint ?? "")
    }

    private var color: Color {
        if !isEnabled && !isActing { return theme.colors.label }
        return isDestructive ? theme.colors.red : theme.colors.ink
    }
}

/// The system's plain style fades a disabled row, which already has a quieter
/// color of its own, to where it can't be read.
private struct SettingsRowStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.pressFeedback(configuration.isPressed)
    }
}

// MARK: - Previews

@MainActor
private func previewContainer(populated: Bool) -> ModelContainer {
    let configuration = ModelConfiguration(schema: TroveSchema.combinedSchema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let container = try! ModelContainer(for: TroveSchema.combinedSchema, configurations: configuration)
    if populated {
        let context = container.mainContext
        context.insert(Item(name: "Telecaster", categoryPath: "Music/Guitars", purchasePriceCents: 1_200_00, currentValueCents: 1_450_00))
        context.insert(Item(name: "Deluxe Amp", categoryPath: "Music/Amps", purchasePriceCents: 900_00))
        context.insert(WishlistItem(name: "Pedal Steel", categoryPath: "Music/Guitars", estimatedCostCents: 2_500_00))
        try? context.save()
    }
    return container
}

#Preview("Populated, syncing") {
    let container = previewContainer(populated: true)
    NavigationStack {
        SettingsView(modelContext: container.mainContext, appearanceStore: AppearanceStore(), storageMode: .cloudKit)
    }
    .modelContainer(container)
    .environment(\.theme, .dark)
    .preferredColorScheme(.dark)
}

#Preview("Empty") {
    let container = previewContainer(populated: false)
    NavigationStack {
        SettingsView(modelContext: container.mainContext, appearanceStore: AppearanceStore())
    }
    .modelContainer(container)
    .environment(\.theme, .dark)
    .preferredColorScheme(.dark)
}

#Preview("Local-only fallback") {
    let container = previewContainer(populated: true)
    NavigationStack {
        SettingsView(
            modelContext: container.mainContext,
            appearanceStore: AppearanceStore(),
            storageMode: .localOnly,
            storageFallbackReason: "The operation couldn't be completed. (CKErrorDomain error 1.)"
        )
    }
    .modelContainer(container)
    .environment(\.theme, .dark)
    .preferredColorScheme(.dark)
}
