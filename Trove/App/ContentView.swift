import SwiftData
import SwiftUI

/// The app's root: three tabs, each its own `NavigationStack`, so none ends up on
/// another's. `AppRouter` holds their paths, which is how one tab opens a page on
/// another.
struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.theme) private var theme
    @Environment(SyncMonitor.self) private var syncMonitor

    @State private var router = AppRouter()
    /// Made once the page has the store, which comes from the environment.
    @State private var library: CollectionLibrary?

    var body: some View {
        // The system's bar is hidden on every tab, and `WordTabBar` lies where it
        // was. The tabs carry no label: nothing would draw it.
        TabView(selection: $router.selectedTab) {
            Tab(value: AppRouter.Tab.collection) {
                NavigationStack(path: $router.collectionPath) {
                    if let library {
                        CollectionView(library: library, syncMonitor: syncMonitor).roomForTabBar()
                    }
                }
                .toolbarVisibility(.hidden, for: .tabBar)
            }
            Tab(value: AppRouter.Tab.wishlist) {
                NavigationStack {
                    WishlistView(modelContext: modelContext, syncMonitor: syncMonitor).roomForTabBar()
                }
                .toolbarVisibility(.hidden, for: .tabBar)
            }
            Tab(value: AppRouter.Tab.plans) {
                NavigationStack(path: $router.plansPath) {
                    PlansView(modelContext: modelContext, syncMonitor: syncMonitor).roomForTabBar()
                }
                .toolbarVisibility(.hidden, for: .tabBar)
            }
        }
        .overlay {
            WordTabBar()
                .padding(.bottom, WordTabBar.bottom)
                .frame(maxHeight: .infinity, alignment: .bottom)
                // To the screen's edge, and under the keyboard. The screens
                // themselves still make way for it.
                .ignoresSafeArea(edges: .bottom)
        }
        // The app's own brass, where a control would be the system's blue.
        .tint(theme.colors.brass)
        .environment(router)
        .environment(\.categoryTints, library?.tints ?? CategoryTints(keys: []))
        .onAppear {
            let library = library ?? CollectionLibrary(modelContext: modelContext, syncMonitor: syncMonitor)
            library.loadIfStale()
            self.library = library
        }
    }
}

#Preview {
    ContentView()
        .environment(\.theme, .dark)
        .environment(SyncMonitor.notSyncing)
        .modelContainer(for: TroveSchema.allModels, inMemory: true)
}
