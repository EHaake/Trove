import SwiftData
import SwiftUI

/// Collection, the first tab, and everything it pushes. A plain page for now:
/// the old list of items is behind a button until its replacements are built.
struct CollectionView: View {
    let library: CollectionLibrary
    /// For the list it pushes and for the Settings sheet, which take the monitor
    /// the way this screen does.
    let syncMonitor: SyncMonitor

    @State private var isShowingSettings = false
    @State private var scroll = HeaderScroll()

    /// Draws the glyph 22 pt wide. The slowest curve, as for the "…", so it stays
    /// inside the 44 pt at the largest size.
    @ScaledMetric(relativeTo: .largeTitle) private var glyphSize: CGFloat = 18

    @Environment(\.theme) private var theme
    @Environment(\.modelContext) private var modelContext
    @Environment(AppRouter.self) private var router
    @Environment(\.storageMode) private var storageMode
    @Environment(\.storageFallbackReason) private var storageFallbackReason
    /// 004: threaded into the Settings sheet — see `ItemListView`'s twin.
    @Environment(AppearanceStore.self) private var appearanceStore
    /// 004 (T009): the resolved scheme under `ThemedRoot` — see `ItemListView`'s twin.
    @Environment(\.colorScheme) private var systemColorScheme

    var body: some View {
        ZStack {
            theme.colors.page.ignoresSafeArea()

            TabList(CollectionCopy.title, tab: .collection, scroll: scroll, hasAddButton: false) {
                EmptyView()
            } controls: {
                EmptyView()
            } empty: {
                EmptyView?.none
            } rows: {
                Button("All items (temporary)") { router.collectionPath.append(.oldItems) }
                    .buttonStyle(TroveButtonStyle(.text))
                    .listRowBackground(theme.colors.page)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 10, leading: theme.metrics.gutter, bottom: 0, trailing: theme.metrics.gutter))
            }
            .safeAreaInset(edge: .top, spacing: 0) { bar }
        }
        .tabBarFade()
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .navigationBar)
        // The one destination for this stack, and the router's path the only way
        // to push, so a tap on the tab clears whatever is open.
        .tabDestination(for: AppRouter.CollectionRoute.self) { route in
            switch route {
            case .piece(let id):
                ItemDetailView(modelContext: modelContext, itemID: id)
            // A category has no page yet, and its pieces are in this list.
            case .category, .oldItems:
                ItemListView(modelContext: modelContext, syncMonitor: syncMonitor)
            }
        }
        .onAppear(perform: library.loadIfStale)
        .refreshable {
            library.load()
            await RefreshPacing.hold()
        }
        // The dismissal reads the library again, since Delete all is in there.
        .sheet(isPresented: $isShowingSettings, onDismiss: library.loadIfStale) {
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

    private var bar: some View {
        HeaderBar(title: CollectionCopy.title, scroll: scroll) {} trailing: {
            settingsButton
        }
    }

    private var settingsButton: some View {
        Button { isShowingSettings = true } label: {
            Image(systemName: "slider.horizontal.3")
                .font(.system(size: glyphSize))
                .foregroundStyle(theme.colors.ink)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Settings")
    }
}

#Preview {
    let container = try! ModelContainer(
        for: TroveSchema.combinedSchema,
        configurations: ModelConfiguration(schema: TroveSchema.combinedSchema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    )

    return NavigationStack {
        CollectionView(library: CollectionLibrary(modelContext: container.mainContext), syncMonitor: .notSyncing)
    }
    .modelContainer(container)
    .environment(\.theme, .dark)
    .environment(AppRouter())
    .environment(AppearanceStore())
    .preferredColorScheme(.dark)
}
