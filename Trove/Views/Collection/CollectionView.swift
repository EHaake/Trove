import SwiftData
import SwiftUI

/// Collection, the first tab, and everything it pushes. The old list of items is
/// behind a button at the foot until its replacements are built.
struct CollectionView: View {
    @State private var viewModel: CollectionViewModel
    /// For the pages it pushes.
    private let library: CollectionLibrary
    private let choices: BrowseChoices
    /// For the list it pushes and for the Settings sheet, which take the monitor
    /// the way this screen does.
    private let syncMonitor: SyncMonitor

    @State private var isShowingSettings = false
    /// False under a page it pushed and behind another tab, where it waits.
    @State private var isShowing = false
    /// One of a category's four pictures.
    @State private var pictureWidth = CategoryRow.widestPicture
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

    init(library: CollectionLibrary, choices: BrowseChoices, syncMonitor: SyncMonitor) {
        _viewModel = State(initialValue: CollectionViewModel(library: library, choices: choices))
        self.library = library
        self.choices = choices
        self.syncMonitor = syncMonitor
    }

    var body: some View {
        ZStack {
            theme.colors.page.ignoresSafeArea()

            TabList(CollectionCopy.title, tab: .collection, scroll: scroll) {
                Text(viewModel.page?.summary ?? "").eyebrow()
            } controls: {
                EmptyView()
            } empty: {
                EmptyView?.none
            } rows: {
                if let page = viewModel.page, !page.isEmpty {
                    sections(page)
                }
                Button("All items (temporary)") { router.collectionPath.append(.oldItems) }
                    .buttonStyle(TroveButtonStyle(.text))
                    .listRow(top: theme.metrics.sectionGap)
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
            case .category(let key):
                CategoryView(key: key, library: library, choices: choices, modelContext: modelContext)
            case .piece(let id):
                ItemDetailView(modelContext: modelContext, itemID: id)
            case .wish(let id):
                WishlistDetailView(modelContext: modelContext, itemID: id)
            case .unvalued:
                PieceListView(.unvalued, library: library, modelContext: modelContext)
            case .sales:
                PieceListView(.sales, library: library, modelContext: modelContext)
            case .oldItems:
                ItemListView(modelContext: modelContext, syncMonitor: syncMonitor)
            }
        }
        .onAppear {
            isShowing = true
            viewModel.load()
        }
        .onDisappear { isShowing = false }
        .onChange(of: viewModel.changes) { if isShowing { viewModel.load() } }
        .onGeometryChange(for: CGFloat.self, of: \.size.width) { width in
            pictureWidth = CategoryRow.pictureWidth(in: width - 2 * theme.metrics.gutter)
        }
        .refreshable {
            viewModel.refresh()
            await RefreshPacing.hold()
        }
        // The dismissal reads the library again, since Delete all is in there.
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

    /// Each a row of the one list. They get plain values and closures, and never
    /// the view model (`OwnedRows`).
    @ViewBuilder
    private func sections(_ page: CollectionViewModel.Page) -> some View {
        VStack(alignment: .leading, spacing: 34) {
            ValueSection(
                title: CollectionCopy.totalValue, figure: page.value, line: page.line,
                period: page.period, choose: viewModel.choose
            )
            if page.paid != nil || page.sales != nil {
                ValueStats(paid: page.paid, gain: page.gain, sales: page.sales) {
                    router.collectionPath.append(.sales)
                }
            }
        }
        .listRow(top: 30)

        if let unvalued = page.unvalued {
            keepingCurrent(unvalued)
                .listRow(top: theme.metrics.sectionGap)
        }

        DetailSection(title: CollectionCopy.categories) {}
            .listRow(top: theme.metrics.sectionGap)

        ForEach(Array(page.categories.enumerated()), id: \.element.id) { index, category in
            CategoryRow(
                category: category, number: index + 1, pictureWidth: pictureWidth, item: viewModel.item,
                open: { router.collectionPath.append(.category(category.id)) }
            )
            .listRow(top: index == 0 ? theme.metrics.sectionRuleGap + 4 : 30)
        }
    }

    private func keepingCurrent(_ unvalued: CollectionViewModel.Unvalued) -> some View {
        DetailSection(title: CollectionCopy.keepingCurrent) {
            VStack(alignment: .leading, spacing: 2) {
                Text(CollectionCopy.unvalued(unvalued.count))
                    .font(theme.typography.rowTitle)
                    .foregroundStyle(theme.colors.ink)
                Text(CollectionCopy.unvaluedDetail(unvalued.count))
                    .font(theme.typography.italic)
                    .foregroundStyle(theme.colors.muted)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, 4)
            .accessibilityElement(children: .combine)
        } aside: {
            Button(CollectionCopy.showUnvalued(unvalued.count)) {
                switch unvalued.destination {
                case .piece(let id): router.collectionPath.append(.piece(id))
                case .list: router.collectionPath.append(.unvalued)
                }
            }
            .buttonStyle(TroveButtonStyle(.small(solid: true)))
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

/// A category as Collection lists it: its name and value, its part of the whole
/// and its gain, its most valuable pieces and its main types.
private struct CategoryRow: View {
    let category: CollectionViewModel.Category
    let number: Int
    let pictureWidth: CGFloat
    /// The row behind a picture, or nil once it is deleted.
    let item: (PersistentIdentifier) -> Item?
    let open: () -> Void

    @Environment(\.theme) private var theme

    static let widestPicture: CGFloat = 78
    private static let pictureGap: CGFloat = 8

    /// Four fit side by side, and no picture is wider than the prototype's.
    static func pictureWidth(in room: CGFloat) -> CGFloat {
        max(0, min(widestPicture, (room - 3 * pictureGap) / 4))
    }

    var body: some View {
        Button(action: open) {
            VStack(alignment: .leading, spacing: 0) {
                heading
                supporting.padding(.top, 3)
                if !category.isAllSold {
                    pictures.padding(.top, 12)
                }
                if !category.types.isEmpty {
                    Text(category.types.joined(separator: "\u{A0}\u{B7} "))
                        .font(theme.typography.bodySmall)
                        .foregroundStyle(theme.colors.muted)
                        .fixedSize(horizontal: false, vertical: true)
                        // Its line is 2 taller in the prototype, here and on
                        // the line above, than the type's own.
                        .padding(.top, 11)
                        .padding(.bottom, 1)
                        .accessibilityLabel(category.types.joined(separator: ", "))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .marginNumber(number)
            .contentShape(Rectangle())
        }
        // Explicit, for `SideTabs`' reason.
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    private var heading: some View {
        StackingRow(alignment: .firstTextBaseline, spacing: 12) {
            Text(category.name)
                .serif(.heading)
                .foregroundStyle(theme.colors.ink)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            Group {
                if let value = category.value {
                    Text(value)
                        .serif(.stat)
                        .foregroundStyle(theme.colors.ink)
                        .oneLine()
                } else if !category.isAllSold {
                    Text(ValueCopy.notYetValued)
                        .font(theme.typography.italic)
                        .foregroundStyle(theme.colors.muted)
                }
            }
            .layoutPriority(1)
        }
        // Level with the name's small letters, wherever the row's middle is.
        .alignmentGuide(.rowNumber) { $0[VerticalAlignment.center] + 2 }
    }

    private var supporting: some View {
        StackingRow(alignment: .firstTextBaseline, spacing: 12) {
            Text(category.line)
                .foregroundStyle(theme.colors.muted)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let gain = category.gain {
                Text(gain.text)
                    .foregroundStyle(theme.colors.color(for: gain.kind))
                    .oneLine()
                    .layoutPriority(1)
            }
        }
        .font(theme.typography.italic)
    }

    private var pictures: some View {
        HStack(spacing: Self.pictureGap) {
            ForEach(category.topPieces, id: \.self) { id in
                if let item = item(id) {
                    RowThumbnail(
                        photos: item.photos ?? [], drawing: .matching(categoryPath: item.categoryPath, name: item.name),
                        categoryPath: item.categoryPath,
                        width: pictureWidth
                    )
                }
            }
        }
        .accessibilityHidden(true)
    }
}

extension View {
    /// Money too long for its line is drawn smaller. At its own height, or a
    /// stacked row short of room would shrink it too.
    func oneLine() -> some View {
        lineLimit(1)
            .minimumScaleFactor(0.5)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// A row of a page's list: `top` above it, the gutters beside it, and
    /// nothing of the list's own.
    func listRow(top: CGFloat) -> some View {
        modifier(CollectionListRow(top: top))
    }
}

private struct CollectionListRow: ViewModifier {
    let top: CGFloat

    @Environment(\.theme) private var theme

    func body(content: Content) -> some View {
        content
            .listRowBackground(theme.colors.page)
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets(
                top: top, leading: theme.metrics.gutter, bottom: 0, trailing: theme.metrics.gutter
            ))
    }
}

#Preview {
    let container = try! ModelContainer(
        for: TroveSchema.combinedSchema,
        configurations: ModelConfiguration(schema: TroveSchema.combinedSchema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    )

    try! UITestSeed.look(into: container.mainContext, now: .now)

    return NavigationStack {
        CollectionView(
            library: CollectionLibrary(modelContext: container.mainContext),
            choices: BrowseChoices(defaults: UserDefaults(suiteName: "preview")!), syncMonitor: .notSyncing
        )
    }
    .modelContainer(container)
    .environment(\.theme, .dark)
    .environment(AppRouter())
    .environment(AppearanceStore())
    .preferredColorScheme(.dark)
}
