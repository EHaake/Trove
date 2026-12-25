import SwiftData
import SwiftUI

/// A category's page: its Overview, its pieces and what was sold from it, in one
/// list, whichever of the three is showing.
struct CategoryView: View {
    @State private var viewModel: CategoryViewModel
    @State private var actions: PieceActionsViewModel

    /// False under a page it pushed, where it waits.
    @State private var isShowing = false
    @State private var scroll = HeaderScroll()

    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(AppRouter.self) private var router

    /// - Parameters:
    ///   - key: `CategoryPlace.categoryKey`.
    ///   - saveContext: the actions' own, for a test whose store refuses.
    init(
        key: String, library: CollectionLibrary, choices: BrowseChoices, modelContext: ModelContext,
        saveContext: @escaping (ModelContext) throws -> Void = { try $0.save() }
    ) {
        _viewModel = State(initialValue: CategoryViewModel(key: key, library: library, choices: choices))
        _actions = State(initialValue: PieceActionsViewModel(
            library: library, modelContext: modelContext, saveContext: saveContext
        ))
    }

    var body: some View {
        ZStack {
            theme.colors.page.ignoresSafeArea()

            ScrollViewReader { proxy in
                TabList(viewModel.page?.name ?? "", tab: .collection, scroll: scroll) {
                    Text(viewModel.page?.count ?? "").eyebrow()
                } controls: {
                    controls
                } empty: {
                    EmptyView?.none
                } rows: {
                    if let page = viewModel.page { rows(page) }
                }
                .onChange(of: viewModel.scrollTarget) {
                    guard let target = viewModel.scrollTarget else { return }
                    proxy.scrollTo(target, anchor: .top)
                    viewModel.scrollTarget = nil
                }
            }
        }
        .tabBarFade()
        // The bar is the system's, as on a piece's page.
        .safeAreaInset(edge: .top, spacing: 0) {
            Color.clear.frame(height: 0).barGround(scroll)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // Only once there is a name, as on a piece's page.
            if let name = viewModel.page?.name {
                ToolbarItem(placement: .principal) { BarTitle(text: name, scroll: scroll) }
            }
        }
        .pieceActions(actions)
        .onAppear {
            isShowing = true
            viewModel.load()
        }
        .onDisappear { isShowing = false }
        .onChange(of: viewModel.changes) { if isShowing { viewModel.load() } }
        .refreshable {
            viewModel.refresh()
            await RefreshPacing.hold()
        }
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 8) {
            SideTabs(
                side: viewModel.side,
                sides: [
                    (.overview, CollectionCopy.overview), (.pieces, CollectionCopy.pieces), (.sold, CollectionCopy.sold),
                ],
                accessibilityLabel: CollectionCopy.view, identifier: "category.side", select: viewModel.show
            )
            if viewModel.side == .pieces, let page = viewModel.page, !page.sections.isEmpty {
                PieceChoices(
                    organize: page.organize, layout: page.layout, setOrganize: viewModel.organize,
                    setLayout: viewModel.show(as:)
                )
            }
        }
        .padding(.horizontal, theme.metrics.gutter)
        .padding(.top, 18)
    }

    // MARK: - Rows

    /// They get plain values and closures, and never the view model
    /// (`OwnedRows`).
    @ViewBuilder
    private func rows(_ page: CategoryViewModel.Page) -> some View {
        switch viewModel.side {
        case .overview:
            if let overview = page.overview {
                CategoryOverview(
                    overview: overview, wish: viewModel.wish, choosePeriod: viewModel.choose,
                    showSales: { viewModel.show(.sold) }, showType: viewModel.showPieces,
                    openWish: { router.collectionPath.append(.wish($0)) },
                    openPiece: { router.collectionPath.append(.piece($0)) }
                )
            } else if !page.hasFailed {
                nothingHere(page.name)
            }
        case .pieces:
            if !page.sections.isEmpty {
                PieceSections(
                    sections: page.sections, layout: page.layout, item: viewModel.item,
                    toggle: { section in
                        withAnimation(theme.metrics.motion(reduceMotion: reduceMotion)) { viewModel.toggle(section) }
                    },
                    open: open, edit: { actions.editing = $0 }, sell: { actions.selling = $0 },
                    copy: actions.duplicate, askToDelete: actions.askToDelete
                )
            } else if !page.hasFailed {
                nothingHere(page.name)
            }
        case .sold:
            if let sold = page.sold {
                madeOnSales(sold)
                SaleRows(sales: sold.sales, item: viewModel.item, open: open, askToDelete: actions.askToDelete)
            } else if !page.hasFailed {
                sentence(CollectionCopy.nothingSold).listRow(top: 28)
            }
        }
    }

    private func open(_ piece: CollectionLibrary.Piece) {
        router.collectionPath.append(.piece(piece.itemID))
    }

    private func madeOnSales(_ sold: CategoryViewModel.Sold) -> some View {
        DetailSection(title: CollectionCopy.madeOnSales) {
            VStack(alignment: .leading, spacing: 8) {
                PageFigure(text: sold.made.text, color: theme.colors.color(for: sold.made.kind))
                Text(sold.line)
                    .font(theme.typography.italic)
                    .foregroundStyle(theme.colors.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
        .padding(.bottom, 16)
        .listRow(top: 30)
    }

    // MARK: - Nothing to show

    private func nothingHere(_ name: String) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            // An empty key is the pieces without a category.
            sentence(CollectionCopy.nothing(in: viewModel.key.isEmpty ? nil : name))
            Button(CollectionCopy.addPiece, action: router.add)
                .buttonStyle(TroveButtonStyle(.solid))
        }
        .listRow(top: 28)
    }

    private func sentence(_ text: String) -> some View {
        Text(text)
            .font(theme.typography.lead)
            .lineHeight(.multiple(factor: 1.45))
            .foregroundStyle(theme.colors.muted)
            .fixedSize(horizontal: false, vertical: true)
    }
}

#Preview {
    let container = try! ModelContainer(
        for: TroveSchema.combinedSchema,
        configurations: ModelConfiguration(schema: TroveSchema.combinedSchema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    )

    try! UITestSeed.collection(into: container.mainContext, now: .now)

    return NavigationStack {
        CategoryView(
            key: "photo", library: CollectionLibrary(modelContext: container.mainContext),
            choices: BrowseChoices(defaults: UserDefaults(suiteName: "preview")!), modelContext: container.mainContext
        )
    }
    .modelContainer(container)
    .environment(\.theme, .dark)
    .environment(AppRouter())
    .preferredColorScheme(.dark)
}
