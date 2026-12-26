import SwiftData
import SwiftUI

/// The two lists Collection opens: the pieces with no value yet, and every sale.
struct PieceListView: View {
    enum Kind { case unvalued, sales }

    private let kind: Kind
    private let library: CollectionLibrary
    @State private var actions: PieceActionsViewModel

    /// False under a page it pushed, where it waits.
    @State private var isShowing = false
    @State private var scroll = HeaderScroll()

    @Environment(\.theme) private var theme
    @Environment(AppRouter.self) private var router

    /// - Parameter saveContext: the actions' own, for a test whose store refuses.
    init(
        _ kind: Kind, library: CollectionLibrary, modelContext: ModelContext,
        saveContext: @escaping (ModelContext) throws -> Void = { try $0.save() }
    ) {
        self.kind = kind
        self.library = library
        _actions = State(initialValue: PieceActionsViewModel(
            library: library, modelContext: modelContext, saveContext: saveContext
        ))
    }

    private var pieces: [CollectionLibrary.Piece] {
        switch kind {
        case .unvalued: library.owned.filter { $0.valueCents == nil }
        case .sales: library.sold
        }
    }

    private var title: String {
        switch kind {
        case .unvalued: CollectionCopy.noValueYet
        case .sales: CollectionCopy.sales
        }
    }

    var body: some View {
        let pieces = pieces

        ZStack {
            theme.colors.page.ignoresSafeArea()

            TabList(title, tab: .collection, scroll: scroll) {
                Text(kind == .sales ? CollectionCopy.sales(pieces.count) : CollectionCopy.pieces(pieces.count)).eyebrow()
            } controls: {
                EmptyView()
            } empty: {
                // A reading that failed has no pieces either, and says nothing.
                if pieces.isEmpty, !library.hasFailed { nothingLeft }
            } rows: {
                rows(pieces)
            }
        }
        .tabBarFade()
        // The bar is the system's, as on a piece's page.
        .safeAreaInset(edge: .top, spacing: 0) {
            Color.clear.frame(height: 0).barGround(scroll)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) { BarTitle(text: title, scroll: scroll) }
        }
        .pieceActions(actions)
        .onAppear {
            isShowing = true
            library.loadIfStale()
        }
        .onDisappear { isShowing = false }
        .onChange(of: library.changes) { if isShowing { library.loadIfStale() } }
        .refreshable {
            library.load()
            await RefreshPacing.hold()
        }
    }

    @ViewBuilder
    private func rows(_ pieces: [CollectionLibrary.Piece]) -> some View {
        let open = { (piece: CollectionLibrary.Piece) in router.collectionPath.append(piece.route) }
        switch kind {
        case .unvalued:
            PieceRows(
                pieces: pieces, item: library.item, open: open,
                edit: { actions.editing = $0 }, sell: { actions.selling = $0 },
                copy: actions.duplicate, askToDelete: actions.askToDelete
            )
        case .sales:
            SaleRows(sales: pieces, item: library.item, open: open, askToDelete: actions.askToDelete)
        }
    }

    /// What valuing the last piece, or deleting the last sale, leaves.
    private var nothingLeft: EmptyStateView {
        switch kind {
        case .unvalued:
            EmptyStateView(
                mark: .system("checkmark.circle"),
                headline: CollectionCopy.allValuedHeadline,
                detail: CollectionCopy.allValuedDetail
            )
        case .sales:
            EmptyStateView(
                mark: .system("tag"),
                headline: SaleCopy.nothingSoldHeadline,
                detail: SaleCopy.nothingSoldDetail
            )
        }
    }
}

// MARK: - Rows

/// Owned pieces as rows of a list, numbered as shown. Given plain values and
/// closures, and never the view model (`OwnedRows`).
struct PieceRows: View {
    let pieces: [CollectionLibrary.Piece]
    /// Where the count is, in a page with other rows above.
    var firstNumber = 1
    /// The row behind a piece, or nil once it is deleted.
    let item: (PersistentIdentifier) -> Item?
    let open: (CollectionLibrary.Piece) -> Void
    let edit: (PersistentIdentifier) -> Void
    let sell: (PersistentIdentifier) -> Void
    let copy: (PersistentIdentifier) -> Void
    let askToDelete: (PersistentIdentifier) -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        ForEach(Array(pieces.enumerated()), id: \.element.id) { index, piece in
            if let item = item(piece.id) {
                ItemRow(item: item, number: firstNumber + index, isLast: index == pieces.count - 1)
                    .listRowBackground(theme.colors.page)
                    .listRowSeparator(.hidden)
                    .listRowInsets(theme.metrics.ruledRowInsets)
                    .onTapGesture { open(piece) }
                    // A button to VoiceOver, as a square is.
                    .accessibilityAddTraits(.isButton)
                    .swipeActions(edge: .trailing) {
                        DeleteSwipe { askToDelete(piece.id) }
                    }
                    // Edit is nearest the edge, so a full swipe edits. Each has a
                    // color of its own, or the app's brass would take them all.
                    .swipeActions(edge: .leading) {
                        Button { edit(piece.id) } label: {
                            Label { Text("Edit") } icon: { Image("ActionEdit") }
                        }
                        .tint(theme.colors.neutralFill)
                        Button { sell(piece.id) } label: {
                            Label { Text(SaleCopy.swipeSell) } icon: { Image("ActionSell") }
                        }
                        .tint(theme.colors.brassFill)
                        .accessibilityLabel(SaleCopy.markAsSold)
                        Button { copy(piece.id) } label: {
                            Label { Text("Copy") } icon: { Image("ActionDuplicate") }
                        }
                        .tint(theme.colors.neutralFill)
                    }
            }
        }
    }
}

/// Sales as rows of a list, without numbers. Deleting is all a sale's row offers;
/// the rest is on its page.
struct SaleRows: View {
    let sales: [CollectionLibrary.Piece]
    /// The row behind a sale, or nil once it is deleted.
    let item: (PersistentIdentifier) -> Item?
    let open: (CollectionLibrary.Piece) -> Void
    let askToDelete: (PersistentIdentifier) -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        ForEach(sales) { sale in
            if let item = item(sale.id) {
                SoldItemRow(item: item, isLast: sale.id == sales.last?.id, isAmongSales: true)
                    .listRowBackground(theme.colors.page)
                    .listRowSeparator(.hidden)
                    .listRowInsets(theme.metrics.ruledRowInsets)
                    .onTapGesture { open(sale) }
                    // As above.
                    .accessibilityAddTraits(.isButton)
                    .swipeActions(edge: .trailing) {
                        DeleteSwipe { askToDelete(sale.id) }
                    }
            }
        }
    }
}

/// Asks, and never deletes: a full swipe gets the same alert.
///
/// It has no destructive role. With one, the list takes the row out as soon as
/// the button is tapped, and after "Keep" or a refused save the row stays away
/// until the list is next drawn.
private struct DeleteSwipe: View {
    let ask: () -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        Button(action: ask) {
            Label { Text(ItemDeleteCopy.confirm) } icon: { Image("ActionDelete") }
        }
        .tint(theme.colors.redFill)
    }
}

// MARK: - What the actions show

extension View {
    /// The edit and sale sheets, the delete alert and the alert for a refused
    /// save, over whatever lists the pieces.
    func pieceActions(_ actions: PieceActionsViewModel) -> some View {
        modifier(PieceActions(actions: actions))
    }
}

private struct PieceActions: ViewModifier {
    @Bindable var actions: PieceActionsViewModel

    @Environment(\.modelContext) private var modelContext

    func body(content: Content) -> some View {
        content
            .onChange(of: actions.hasSheetOfDeletedRow) { actions.closeSheetOfDeletedRow() }
            .sheet(item: $actions.editing) { row in
                if let item = actions.item(row) {
                    NavigationStack {
                        ItemFormView(modelContext: modelContext, editing: item)
                    }
                }
            }
            .sheet(item: $actions.selling) { row in
                if let form = actions.makeSaleFormViewModel(for: row) {
                    SaleFormView(
                        viewModel: form,
                        confirm: { actions.markSold(row, sale: $0) },
                        cancel: { actions.selling = nil }
                    )
                }
            }
            .alert(
                actions.deleting?.title ?? "",
                isPresented: isUp($actions.deleting),
                presenting: actions.deleting
            ) { pending in
                Button(ItemDeleteCopy.confirm, role: .destructive) { actions.delete(pending.row) }
                Button(ItemDeleteCopy.cancel, role: .cancel) {}
            } message: { pending in
                Text(pending.message)
            }
            .alert(
                actions.failure?.title ?? "",
                isPresented: isUp($actions.failure),
                presenting: actions.failure
            ) { _ in
                Button("OK", role: .cancel) {}
            } message: { failure in
                Text(failure.message)
            }
    }

    private func isUp(_ subject: Binding<(some Any)?>) -> Binding<Bool> {
        Binding(get: { subject.wrappedValue != nil }, set: { if !$0 { subject.wrappedValue = nil } })
    }
}

#Preview {
    let container = try! ModelContainer(
        for: TroveSchema.combinedSchema,
        configurations: ModelConfiguration(schema: TroveSchema.combinedSchema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    )

    try! UITestSeed.collection(into: container.mainContext, now: .now)

    return NavigationStack {
        PieceListView(
            .sales, library: CollectionLibrary(modelContext: container.mainContext), modelContext: container.mainContext
        )
    }
    .modelContainer(container)
    .environment(\.theme, .dark)
    .environment(AppRouter())
    .preferredColorScheme(.dark)
}
