import SwiftData
import SwiftUI

/// A single item (`design/tokens.md`, "Item detail"): its name, its photos, what
/// it's worth against what it cost, how much its owner wants to keep it, then
/// the remaining fields.
struct ItemDetailView: View {
    @State private var viewModel: ItemDetailViewModel
    @State private var selectedPhotoIndex = 0
    @State private var isEditing = false
    @State private var isConfirmingDelete = false
    /// Return to collection…'s confirmation. View state, since it is nothing
    /// but whether an alert is up; the intent behind it is the view model's.
    @State private var isConfirmingReturn = false
    /// The match sheet's detent, driven by which phase it is showing.
    @State private var matchDetent: PresentationDetent = .medium
    @State private var scroll = HeaderScroll()

    /// The page's content, which the title's place is measured from.
    private static let pageID = "page"

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    init(modelContext: ModelContext, itemID: UUID) {
        _viewModel = State(initialValue: ItemDetailViewModel(modelContext: modelContext, itemID: itemID))
    }

    var body: some View {
        ZStack {
            theme.colors.page.ignoresSafeArea()

            if let item = viewModel.item {
                content(for: item)
            } else if viewModel.hasLoaded {
                missingItem
            }
        }
        .tabBarFade()
        // The bar is the system's, with its back button: hiding either one costs
        // the drag back to the list (`025` T013e tried both). Its ground and its
        // hairline are the Items list's.
        .safeAreaInset(edge: .top, spacing: 0) {
            Color.clear.frame(height: 0).barGround(scroll)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // Only once there is a name: the bar keeps an item that starts out
            // empty at no width.
            if let name = viewModel.item?.name {
                ToolbarItem(placement: .principal) {
                    BarTitle(text: name, scroll: scroll)
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                overflowMenu
            }
            .sharedBackgroundVisibility(.hidden)
        }
        .sheet(isPresented: $isEditing, onDismiss: viewModel.load) {
            NavigationStack {
                if let item = viewModel.item {
                    ItemFormView(modelContext: modelContext, editing: item)
                }
            }
        }
        // 002 (plan §6, Q9): one sheet, two phases. An alert can hold no
        // link, and branching the *content* rather than swapping
        // presentations means no binding is written mid-flight. Swipe-down
        // over the notice is Not now by construction — only
        // `continueFromNotice()` acknowledges anything.
        .sheet(isPresented: $viewModel.isFindingMatch, onDismiss: viewModel.load) {
            matchSheet
        }
        // 005 (plan §6): a second sheet, two phases — the one-time notice in
        // front of the picker, or the picker itself. Modelled on the market
        // sheet above but simpler, and a separate `isPresented` flag so the
        // two never fight over one binding.
        .sheet(isPresented: $viewModel.isFindingPhoto, onDismiss: viewModel.load) {
            photoSheet
        }
        // 006 (plan §5): the shared sale sheet, in whichever mode the menu
        // asked for. `.sheet(item:)` over the optional rather than a flag and
        // a mode, so Mark as sold… and Edit sale… can never both be up; the
        // sheet writes nothing itself, so what a confirmed sale *means* is
        // decided here.
        .sheet(item: $viewModel.saleSheet, onDismiss: viewModel.load) { sheet in
            SaleFormView(
                viewModel: viewModel.makeSaleFormViewModel(),
                confirm: { sale in record(sale, from: sheet) },
                cancel: { viewModel.saleSheet = nil }
            )
        }
        // The one action on this page that asks first without being a
        // deletion (criterion 9): returning drops the sale details, which is
        // not guessable from the words "Return to collection".
        .alert(
            SaleCopy.returnTitle(viewModel.item?.name ?? "this item"),
            isPresented: $isConfirmingReturn
        ) {
            Button(SaleCopy.returnConfirm) { viewModel.returnToCollection() }
            Button(SaleCopy.returnCancel, role: .cancel) {}
        } message: {
            Text(SaleCopy.returnMessage)
        }
        // An alert rather than a confirmation dialog: presented from a toolbar
        // button, the dialog renders as an anchored popover that drops the
        // cancel button entirely, leaving "Delete" as the only thing to press
        // on a destructive, irreversible action.
        .alert(
            ItemDeleteCopy.title(for: viewModel.item?.name ?? "this item"),
            isPresented: $isConfirmingDelete
        ) {
            Button(ItemDeleteCopy.confirm, role: .destructive) {
                if viewModel.delete() { dismiss() }
            }
            Button(ItemDeleteCopy.cancel, role: .cancel) {}
        } message: {
            // Shared with the list's swipe path (T017) — one source, so the
            // two entry points can't drift, and the sell-plan consequence
            // T002 found missing here arrives with it.
            Text(ItemDeleteCopy.message(isSold: viewModel.item?.isSold ?? false,
                                        picturesACompletedPlan: viewModel.picturesACompletedPlan))
        }
        .onAppear(perform: viewModel.load)
    }

    // MARK: - The overflow menu (006)

    /// One menu, two sets of rows (criteria 1 and 8): Edit / Mark as sold… /
    /// Delete while the item is owned, Edit sale… / Return to collection… /
    /// Delete once it is sold. Composed once with the rows swapped rather
    /// than branched into two menus, so the screen's "…" stays one system
    /// `Menu` (`SoldStateWiringTests`).
    private var overflowMenu: some View {
        DetailOverflowMenu(
            noun: "item",
            edit: viewModel.isSold ? editSaleRow : editItemRow,
            middle: viewModel.isSold ? returnRow : markAsSoldRow,
            isPlain: true,
            delete: { isConfirmingDelete = true }
        )
    }

    private var editItemRow: DetailOverflowMenu.Row {
        DetailOverflowMenu.Row(
            title: "Edit",
            systemImage: "pencil",
            action: { isEditing = true }
        )
    }

    private var editSaleRow: DetailOverflowMenu.Row {
        DetailOverflowMenu.Row(
            title: SaleCopy.editSale,
            systemImage: "pencil",
            action: { viewModel.saleSheet = .edit }
        )
    }

    private var markAsSoldRow: DetailOverflowMenu.Row {
        DetailOverflowMenu.Row(
            title: SaleCopy.markAsSold,
            systemImage: "tag",
            action: { viewModel.saleSheet = .mark }
        )
    }

    private var returnRow: DetailOverflowMenu.Row {
        DetailOverflowMenu.Row(
            title: SaleCopy.returnToCollection,
            systemImage: "arrow.uturn.backward",
            action: { isConfirmingReturn = true }
        )
    }

    /// What a confirmed sheet means, by the mode it was opened in: a first
    /// sale, or a correction to the one already recorded. Edit never routes
    /// through `markSold`, which would unfund the plan the sale was recorded
    /// toward (plan §5, G21). The sheet is dismissed here, by the host that
    /// presented it, unless the store refused: then it stays and says why.
    private func record(_ sale: Sale, from sheet: SaleSheet) -> String? {
        switch sheet {
        case .mark: viewModel.markSold(sale)
        case .edit: viewModel.editSale(sale)
        }
        if let message = viewModel.saleFailureMessage { return message }
        viewModel.saleSheet = nil
        return nil
    }

    /// The notice first, once per device, then the picker (spec Decision
    /// 14), then — since Amendment B — the pick's fetch and the value step
    /// (Decisions 33–34). The detent follows the phase: the notice and the
    /// value step are short reads, the picker and the fetch want the whole
    /// sheet.
    private var matchSheet: some View {
        Group {
            switch viewModel.sheetStep {
            case .notice:
                MarketNoticeView(
                    continueAction: viewModel.continueFromNotice,
                    declineAction: viewModel.declineNotice
                )
            case .pick:
                MarketMatchView(
                    viewModel: viewModel.makeMatchViewModel(),
                    pick: viewModel.setMatch,
                    cancel: { viewModel.isFindingMatch = false }
                )
            case .fetching(let candidate, _):
                // The picked card, held still under the picker's own bar,
                // so the sheet doesn't go blank while the fetch runs
                // (Decision 33). The token is the view model's business.
                MarketFetchingView(candidate: candidate)
            case .value(let step):
                MarketValueStepView(
                    step: step,
                    isWanted: false,
                    productTitle: viewModel.marketState.matchedTitle,
                    year: viewModel.item?.year ?? nil,
                    actions: MarketValueStepActions(
                        choose: viewModel.setChosen,
                        // The amount comes back from the step the view is
                        // holding; the write and its refusal are the view
                        // model's, as the section's adopt was.
                        use: { _ = viewModel.adopt(cents: $0) },
                        notNow: viewModel.dismissValueStep
                    )
                )
            }
        }
        .presentationDetents([.medium, .large], selection: $matchDetent)
        // The phase, not the whole step: the step carries the value
        // step's payload, which the slider rewrites on every tick of a
        // drag, so observing the step itself would re-decide a detent that
        // cannot have changed (T022's third review). The detent depends on
        // the phase alone.
        .onChange(of: viewModel.sheetStep.phase, initial: true) { _, phase in
            matchDetent = switch phase {
            case .notice, .value: .medium
            case .pick, .fetching: .large
            }
        }
    }

    /// The stock-photo sheet's two phases (plan §6): the one-time notice, or
    /// the picker. Branching the content rather than swapping presentations
    /// means no binding is written mid-flight; swipe-down over the notice is
    /// Not now by construction, since only `continuePhotoNotice()` acknowledges.
    private var photoSheet: some View {
        Group {
            switch viewModel.photoSheetStep {
            case .notice:
                PhotoNoticeView(
                    continueAction: viewModel.continuePhotoNotice,
                    declineAction: viewModel.declinePhotoNotice
                )
            case .pick:
                PhotoPickerSheetView(
                    viewModel: viewModel.makePhotoFetchViewModel(),
                    store: { viewModel.store($0) },
                    cancel: { viewModel.isFindingPhoto = false }
                )
            }
        }
        .presentationDetents([.medium, .large])
    }

    /// Find a photo…, directly beneath the hero and only while `canFindPhoto`
    /// (no owned photo yet). A plain text button, though it fetches: it belongs
    /// to the picture above it (`025` plan §14 D7).
    private var findPhotoAction: some View {
        Button(StockPhotoCopy.findAPhoto, action: viewModel.findPhoto)
            .buttonStyle(TroveButtonStyle(.text))
            .accessibilityIdentifier("stockphoto.find")
    }

    /// The page, in its two states (006 plan §5, Q8). The sold one is the
    /// same page with its sale where its value was and everything that
    /// would *act* left out: no Find a photo…, no Market section — a sold
    /// item has no market value to track — and the keep rating along for the
    /// read only.
    ///
    /// The two are spelled out as two branches rather than one flow with
    /// gates sprinkled through it, so "what a sold page shows" is a span
    /// something can be scanned against (`SoldStateWiringTests`) instead of
    /// a rule assembled from four places.
    private func content(for item: Item) -> some View {
        let headGap: CGFloat = 22, figureGap: CGFloat = 32

        return ScrollView {
            VStack(alignment: .leading, spacing: theme.metrics.sectionGap) {
                if viewModel.isSold {
                    VStack(alignment: .leading, spacing: 0) {
                        titleBlock(for: item)
                        photoHero(for: item)
                            .padding(.top, headGap)

                        if let sale = viewModel.sale, let outcome = viewModel.saleOutcome {
                            SoldMark(sale: sale, outcome: outcome, currencyCode: item.currencyCode)
                                .padding(.top, figureGap)
                        }

                        statPair(for: item)
                            .padding(.top, 26)
                    }

                    keepSection(for: item, isInteractive: false)
                    details(for: item)
                } else {
                    VStack(alignment: .leading, spacing: 0) {
                        titleBlock(for: item)
                        photoHero(for: item)
                            .padding(.top, headGap)

                        if viewModel.canFindPhoto {
                            findPhotoAction
                                .padding(.top, 4)
                        }

                        valueSection(for: item)
                            .padding(.top, viewModel.canFindPhoto ? 24 : figureGap)
                    }

                    keepSection(for: item, isInteractive: true)
                    details(for: item)
                    marketSection(for: item)
                }

                if let notes = item.notes, !notes.isEmpty {
                    DetailSection(title: "Notes") { DetailProse(text: notes) }
                }
            }
            .padding(.horizontal, theme.metrics.gutter)
            .padding(.bottom, TabBarFade.contentEnd)
            .coordinateSpace(.named(Self.pageID))
        }
        .scrollEdgeEffectHidden(true, for: .top)
        .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y + $0.contentInsets.top } action: { _, distance in
            scroll.distance = distance
        }
    }

    private func photoHero(for item: Item) -> some View {
        PhotoCarousel(
            photos: viewModel.photos,
            drawing: .matching(categoryPath: item.categoryPath, name: item.name),
            selectedIndex: $selectedPhotoIndex,
            isSold: viewModel.isSold
        )
    }

    private func titleBlock(for item: Item) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(item.categorySegments.joined(separator: " · "))
                .eyebrow()
                .frame(minHeight: 14)
                // As far from the clock as on the Items list, whose bar is 6
                // lower than the system's.
                .padding(.top, -2)
            PageTitle(item.name)
                .onGeometryChange(for: CGFloat.self) { $0.frame(in: .named(Self.pageID)).maxY } action: {
                    scroll.titleBottom = $0
                }
        }
    }

    // MARK: - Value

    /// What it is worth, and that against what it cost. VoiceOver reads it as
    /// one (`design/tokens.md`, "Item detail").
    private func valueSection(for item: Item) -> some View {
        let copy = ValueCopy(
            valueCents: item.currentValueCents, paidCents: item.purchasePriceCents, currencyCode: item.currencyCode
        )
        var sentence = AttributedString(copy.sentence)
        if let change = copy.change, let delta = item.valueDeltaCents {
            // Only the amount takes the color of a gain or a loss.
            var amount = AttributedString(change)
            amount.foregroundColor = theme.colors.color(for: GainOrLoss(deltaCents: delta))
            sentence = amount + sentence
        }
        return DetailSection(title: ValueCopy.label) {
            VStack(alignment: .leading, spacing: 8) {
                if let figure = copy.figure {
                    PageFigure(text: figure)
                } else {
                    // A value is optional at creation, so most items start here.
                    Text(ValueCopy.notYetValued)
                        .serif(.heading)
                        .foregroundStyle(theme.colors.ink)
                }

                Text(sentence)
                    .font(theme.typography.italic)
                    .foregroundStyle(theme.colors.muted)
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// On a sold page, what it was worth and what it cost, side by side.
    /// VoiceOver reads each with its label as one.
    private func statPair(for item: Item) -> some View {
        StackingRow(alignment: .top, spacing: 18) {
            StatColumn(label: "Worth now") {
                if let worth = item.currentValueCents {
                    stat(worth, in: item.currencyCode)
                } else {
                    // The words stand on the line the figure beside them does.
                    ZStack(alignment: .leadingFirstTextBaseline) {
                        stat(0, in: item.currencyCode).hidden()
                        Text(ValueCopy.notYetValued)
                            .font(theme.typography.italic)
                            .foregroundStyle(theme.colors.muted)
                    }
                }
            }
            .accessibilityElement(children: .combine)

            StatColumn(label: "Paid") {
                stat(item.purchasePriceCents, in: item.currencyCode)
            }
            .accessibilityElement(children: .combine)
            // Under the other figure it needs more room than a stacked row gives.
            .padding(.top, typeSize.isAccessibilitySize ? 16 : 0)
        }
    }

    private func stat(_ cents: Int, in currencyCode: String) -> some View {
        Text(cents.formattedAsWholeCurrency(currencyCode: currencyCode))
            .serif(.stat)
            .foregroundStyle(theme.colors.ink)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
    }

    // MARK: - Keep

    /// - Parameter isInteractive: false on a sold page (`006` plan Q8). The
    ///   numerals are then fixed, and the hint goes, because every hint says
    ///   whether to sell the thing. The rating also gets a constant binding,
    ///   so nothing can write to a sold item.
    private func keepSection(for item: Item, isInteractive: Bool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            RatingField(
                title: "Keep",
                count: DesireLevel.allCases.count,
                value: isInteractive ? desireBinding(for: item) : .constant(item.desireToKeep),
                word: { DesireLevel(clamping: $0).summary },
                isInteractive: isInteractive
            )

            if isInteractive {
                Text(DesireLevel(clamping: item.desireToKeep).detail(isValued: item.currentValueCents != nil))
                    .font(theme.typography.italic)
                    .foregroundStyle(theme.colors.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    /// A tap on a numeral writes straight through to the item and saves, so the
    /// rating behaves like the quick adjustment the brief describes rather
    /// than something needing a trip through the form.
    private func desireBinding(for item: Item) -> Binding<Int> {
        Binding(
            get: { item.desireToKeep },
            set: { newValue in
                guard newValue != item.desireToKeep else { return }
                item.desireToKeep = newValue
                item.updatedAt = .now
                try? modelContext.save()
            }
        )
    }

    // MARK: - Remaining fields

    /// No money in here: the figures above already say it.
    @ViewBuilder
    private func details(for item: Item) -> some View {
        let rows: [(label: String, value: String)] = [
            ("Condition", item.condition.title),
            ("Condition notes", item.conditionNotes ?? ""),
            (
                NewOrUsedCopy.detailDateRowLabel(bought: item.bought),
                item.purchaseDate.formatted(date: .abbreviated, time: .omitted)
            ),
            ("Bought from", item.purchaseLocation ?? ""),
            ("Serial number", item.serialNumber ?? ""),
        ].filter { !$0.value.isEmpty }

        if !rows.isEmpty {
            DetailSection(title: "Details") {
                VStack(spacing: 0) {
                    ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                        DetailRow(label: row.label, value: row.value, isLast: index == rows.count - 1)
                    }
                }
            }
        }
    }

    // MARK: - Market (002)

    /// Reverb's asking price beside the person's own figure — never in
    /// place of it (spec 002, plan §6). Placed after DETAILS and before
    /// NOTES, and given the view model's state rather than any derivation
    /// of its own.
    private func marketSection(for item: Item) -> some View {
        MarketSection(
            state: viewModel.marketState,
            activity: viewModel.marketActivity,
            notice: viewModel.marketNotice,
            year: item.year,
            isWanted: false,
            canRefresh: viewModel.canRefresh,
            canAdopt: viewModel.canAdopt,
            actions: MarketSectionActions(
                find: viewModel.findMatch,
                refresh: viewModel.refresh,
                // Use as my value opens the value step rather than
                // writing (Amendment B): one adopt control, one flow, and
                // the write happens in the sheet where the amount is
                // chosen. `canAdopt` already gates the button.
                adopt: viewModel.openValueStep,
                // Change match… is Find on Reverb… over an existing match.
                changeMatch: viewModel.findMatch,
                removeMatch: viewModel.removeMatch
            )
        )
    }

    /// Reachable once sync is on and another device deletes the item while
    /// this screen is open.
    private var missingItem: some View {
        VStack(spacing: 8) {
            Text("This item is gone")
                .font(theme.typography.rowTitle)
                .foregroundStyle(theme.colors.ink)
            Text("It was deleted somewhere else.")
                .font(theme.typography.body)
                .foregroundStyle(theme.colors.muted)
        }
        .padding(theme.metrics.gutter)
    }
}
