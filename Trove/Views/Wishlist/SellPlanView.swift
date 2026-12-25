import SwiftData
import SwiftUI

/// The Sell Plan for one wishlist item, in the item page's arrangement (`025`
/// plan §14 D7) — with two elements of the first mock
/// (`design/screens/Trove Sell Plan.png`) deliberately not built.
///
/// **"Mark 3 for sale" is out.** spec.md and plan.md both rule out sale
/// tracking in v1 in as many words: no marking as sold, no removal from
/// inventory, no transaction history. The Sell Plan is for deciding, not for
/// bookkeeping a sale. The button also implies a commit step that doesn't
/// exist — every toggle already persists on its own, which is the behaviour the
/// spec asks for.
///
/// **"Nothing is listed or sold until you say so" goes with it.** It's
/// reassurance about the button above it; with no button, it answers a question
/// the screen never raises, while implying listing and selling are things this
/// app does.
///
/// What the mock gets exactly right, and what's kept: the selected total and
/// the estimated cost as two figures side by side, with nothing derived
/// between them.
///
/// **006 reopens the first paragraph and leaves the second standing.** Marking
/// one candidate sold, from the row it belongs to, is something this screen now
/// does (spec Decision 4) — but there is still no batch commit step, and the
/// Sold figure it grows joins the other two on the same terms: read side by
/// side, never subtracted from the cost (Decision 5). The sold items are listed
/// under the candidates so the plan reads as a record of what was actually done
/// toward it (P15).
///
/// **009 gives a bought plan a second face** (plan §9, R1): once its wanted
/// item has been bought the screen reads as a record — the heading, the date
/// it was bought, and what sold toward it — with no figures, no candidates
/// and nothing that acts. The one thing either face can still do is delete
/// the plan, from a Delete button of its own in the bar.
struct SellPlanView: View {
    @State private var viewModel: SellPlanViewModel
    /// Whether the purchase sheet is up (015 plan §8). A flag rather than the
    /// Wishlist row's `.sheet(item:)` staging, for the reason the wanted
    /// entry's page holds one too: this screen has one subject, so there is
    /// nothing to choose between.
    @State private var isMarkingBought = false
    /// Whether the delete confirmation is up — `WishlistDetailView`'s flag,
    /// for the same one-subject reason.
    @State private var isConfirmingDelete = false
    @State private var scroll = HeaderScroll()
    /// What an empty plan needs to stand in the middle of the room under it.
    @State private var scrollHeight: CGFloat = 0

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.dismiss) private var dismiss

    init(modelContext: ModelContext, wishlistItemID: UUID, syncMonitor: SyncMonitor = .notSyncing) {
        _viewModel = State(
            initialValue: SellPlanViewModel(
                modelContext: modelContext,
                wishlistItemID: wishlistItemID,
                syncMonitor: syncMonitor
            )
        )
    }

    var body: some View {
        ZStack {
            theme.colors.page.ignoresSafeArea()

            if let wanted = viewModel.wishlistItem {
                page {
                    if viewModel.isCompleted {
                        record(for: wanted)
                    } else {
                        content(for: wanted)
                    }
                }
            } else if viewModel.hasLoaded {
                missingItem
            }
        }
        .tabBarFade()
        // As the item page's, bar and all.
        .safeAreaInset(edge: .top, spacing: 0) {
            Color.clear.frame(height: 0).barGround(scroll)
        }
        // Not drawn while there is a plan, whose own small title takes its
        // place. The UI tests find the screen by it.
        .navigationTitle("Sell plan")
        .navigationBarTitleDisplayMode(.inline)
        // 015 (plan §8, criterion 3): Mark as bought… for the wanted item this
        // plan belongs to, as a bar button rather than a menu — this screen has
        // no Edit for it to sit beside, and a menu of Buy and Delete would put
        // the screen's one forward action behind a tap. It lands in the same
        // top-right corner the wanted entry's "…" occupies, so "the action is
        // top-right" is true on both screens.
        //
        // The gate is not decoration, and since 009 it is the view model's
        // `offersPurchase` (plan Q11): this screen draws `missingItem` when its
        // entry has gone (deleted on another device), and the record when it
        // has already been bought — an ungated button would confirm a purchase
        // of nothing in the first case and a second purchase in the other.
        //
        // The button wears the word, not a glyph (T012a, the person's decision
        // at the device pass): a bare outline bag alone in a toolbar reads as
        // *cart*, and it sits on the one screen in the app whose whole subject
        // is selling. The word is `PurchaseCopy.swipeBuy` rather than a new
        // constant — it is already the short form of this exact action on the
        // wishlist's swipe, so one short word covers one action in both
        // places; "Bought" would read as a state rather than an action, and
        // would be a second short form for the same thing. The spoken name
        // stays the full `markAsBought`, as it does on the swipe.
        .toolbar {
            if let name = viewModel.wishlistItem?.name {
                ToolbarItem(placement: .principal) {
                    BarTitle(text: name, scroll: scroll)
                }
            }
            if viewModel.offersPurchase {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isMarkingBought = true
                    } label: {
                        barWord(Text(PurchaseCopy.swipeBuy), in: theme.colors.brass)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(PurchaseCopy.markAsBought)
                    .accessibilityIdentifier("purchase.sellPlan")
                }
                .sharedBackgroundVisibility(.hidden)
            }
            // 009 (plan Q12, as amended at the Phase 3 walkthrough): deleting
            // the plan is a bar button of its own, the word Delete in `red`
            // — not a "…", which holding one row read as a
            // menu with nothing in it. Still two taps: the button only raises
            // the alert below.
            // Offered on both faces — on an active plan after Buy, and on the
            // record, where it is the only thing left to do.
            //
            // The fixed spacer ahead of it is what keeps it physically apart
            // from Buy.
            if viewModel.offersDelete {
                ToolbarSpacer(.fixed, placement: .topBarTrailing)
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .destructive) {
                        isConfirmingDelete = true
                    } label: {
                        // Colored here: the role alone draws brass on a control
                        // the app draws — tokens.md, "Destructive actions".
                        barWord(Text(SellPlanCopy.deleteConfirm), in: theme.colors.red)
                    }
                    .buttonStyle(.plain)
                    // The bar keeps its items nearer the edge than the gutter.
                    .padding(.trailing, 9)
                }
                .sharedBackgroundVisibility(.hidden)
            }
        }
        .onAppear(perform: viewModel.load)
        // An import landing while this screen is open changes what it should
        // show, and nothing else tells it — the view models fetch on appear
        // and hold an array rather than observing the store.
        .onChange(of: viewModel.completedImports) { viewModel.load() }
        // `.sheet(item:)` over the row itself, the shape the item detail
        // presents its own sale sheet with (T014): one component, one seeding
        // rule — `makeSaleFormViewModel(for:)` seeds exactly as the detail
        // seeds `.mark` — and the sheet writes nothing, so what a confirmed
        // sale *means* is decided here. From this host it means a sale toward
        // this plan (spec P5); the view model's `markSold` reloads, so the row
        // leaves the candidates and the figures re-derive.
        .sheet(item: $viewModel.saleCandidate) { item in
            SaleFormView(
                viewModel: viewModel.makeSaleFormViewModel(for: item),
                confirm: { sale in
                    viewModel.markSold(item, sale: sale)
                    if let message = viewModel.saveFailureMessage { return message }
                    viewModel.saleCandidate = nil
                    return nil
                },
                cancel: { viewModel.saleCandidate = nil }
            )
        }
        // 015 (plan §8): a second sheet, beside the sale sheet above — the
        // shared purchase form, seeded by the view model exactly as the
        // Wishlist row's and the wanted entry's page are, so all three hosts
        // open on the same defaults. The sheet writes nothing itself: what a
        // confirmed purchase means is decided here, through `markBought`, the
        // one path into the store. A purchase that took pops this screen (R2),
        // since the plan's subject is no longer wanted.
        //
        // Only one that took. A refused save rolls back, so the entry and its
        // plan are still exactly as they were, and popping would move the
        // person off a screen that is still correct. The sheet stays, and says
        // why: `markBought` records the reason in `purchaseFailureMessage`.
        .sheet(isPresented: $isMarkingBought) {
            PurchaseFormView(
                viewModel: viewModel.makePurchaseFormViewModel(),
                confirm: { purchase in
                    if viewModel.markBought(purchase: purchase) {
                        isMarkingBought = false
                        dismiss()
                    }
                    return viewModel.purchaseFailureMessage
                },
                cancel: { isMarkingBought = false }
            )
        }
        // 009: an alert rather than a confirmation dialog, for the reason the
        // wanted entry's page gives — from a toolbar button the dialog renders
        // as a popover that drops the cancel button. A delete that took pops
        // the screen, since the plan it showed is gone; a refused one rolls
        // back and leaves it standing (plan §5), exactly as it was.
        .alert(
            SellPlanCopy.deleteTitle(for: viewModel.wishlistItem?.name ?? SellPlanCopy.deleteTitleFallbackName),
            isPresented: $isConfirmingDelete
        ) {
            Button(SellPlanCopy.deleteConfirm, role: .destructive) {
                if viewModel.deletePlan() { dismiss() }
            }
            Button(SellPlanCopy.deleteCancel, role: .cancel) {}
        } message: {
            Text(SellPlanCopy.deleteMessage(isCompleted: viewModel.isCompleted))
        }
    }

    /// A word in the bar, plain as every control in a header is.
    private func barWord(_ word: Text, in color: Color) -> some View {
        word
            .font(theme.typography.button)
            .foregroundStyle(color)
            .fixedSize()
            .frame(minWidth: TroveButtonStyle.tapHeight, minHeight: TroveButtonStyle.tapHeight)
            .contentShape(Rectangle())
    }

    /// Everything under the bar, which all scrolls, at every text size.
    private func page(@ViewBuilder _ content: () -> some View) -> some View {
        // With nothing under an empty state it takes the room there is.
        let isBare = viewModel.emptyReason != nil && !viewModel.hasSales && !viewModel.isCompleted

        return ScrollView {
            VStack(alignment: .leading, spacing: 0, content: content)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, theme.metrics.gutter)
                .padding(.bottom, isBare ? 0 : TabBarFade.contentEnd)
                .frame(minHeight: isBare ? scrollHeight : nil, alignment: .top)
                .coordinateSpace(.named(DetailTitle.page))
        }
        .scrollEdgeEffectHidden(true, for: .top)
        .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y + $0.contentInsets.top } action: { _, distance in
            scroll.distance = distance
        }
        .onGeometryChange(for: CGFloat.self, of: \.size.height) { scrollHeight = $0 }
    }

    @ViewBuilder
    private func content(for wanted: WishlistItem) -> some View {
        heading("Wanted", for: wanted)

        figures(for: wanted)
            .padding(.top, 30)

        DetailSection(title: "Sell candidates", aside: "Lowest Keep first") {
            if let reason = viewModel.emptyReason {
                emptyState(reason)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxHeight: .infinity)
            } else {
                candidateList
            }
        }
        .padding(.top, theme.metrics.sectionGap)

        // Under the empty state too: selling the last candidate must not take
        // the record with it (`006` spec Decision 14).
        if viewModel.hasSales {
            soldSection
        }
    }

    /// The title block: the plan's state and the wanted item's category in small
    /// caps, over its name. One shape for both faces — "Wanted" on an active
    /// plan, `SellPlanCopy.completed` on the record.
    private func heading(_ state: String, for wanted: WishlistItem) -> some View {
        DetailTitle(
            category: [state] + CategoryPathHelper.trailingSegments(of: wanted.categoryPath, limit: 1),
            name: wanted.name, scroll: scroll
        )
    }

    // MARK: - The record (009)

    /// A bought plan, read as a record (plan §9, R1): the heading, the day it
    /// was bought, and what sold toward it — each sale with its date and
    /// price, from the same `soldSection` the active face lists — or one quiet
    /// line when nothing did. No figures: the first is Selected, which reads
    /// "$0 · 0 of 0 items" once the purchase has released the selection. No
    /// candidates and no rows, so nothing here can act; the view model refuses
    /// the writes as well (plan Q11), and the bar's Delete is the only thing
    /// left to do.
    @ViewBuilder
    private func record(for wanted: WishlistItem) -> some View {
        heading(SellPlanCopy.completed, for: wanted)

        VStack(alignment: .leading, spacing: 2) {
            if let boughtOn = viewModel.boughtDate {
                Text(SellPlanCopy.bought(on: boughtOn))
            }
            if !viewModel.hasSales {
                Text(SellPlanCopy.nothingSoldToward)
            }
        }
        .font(theme.typography.italic)
        .foregroundStyle(theme.colors.muted)
        .padding(.top, 12)

        if viewModel.hasSales {
            soldSection
        }
    }

    // MARK: - The figures

    /// Two figures until something has been sold toward this plan, three after
    /// — side by side either way, and nothing subtracted from the cost by
    /// either. See `SellPlanViewModel` for why no figure here is derived from
    /// the others: the comparison is the user's to make.
    private func figures(for wanted: WishlistItem) -> some View {
        StackingRow(alignment: .statRule, spacing: 18) {
            figureCell(
                "Selected", cents: viewModel.selectedValueCents, of: wanted,
                // The quiet color cue for a covered plan. It is never the only
                // sign: the caption turns over with it and says "Covered"
                // (`025` Q7).
                color: viewModel.selectedValueMeetsCost ? theme.colors.green : theme.colors.ink,
                caption: viewModel.selectedCaption,
                // Room for the word before it is there, so that nothing under
                // the figures moves when the plan becomes covered.
                tallest: viewModel.selectedValueMeetsCost
                    ? viewModel.selectedCaption : "\(SellPlanCopy.covered) · \(viewModel.selectedCaption)"
            )

            if viewModel.hasSales {
                figureCell(
                    SaleCopy.sellPlanFigureHeader, cents: viewModel.soldValueCents, of: wanted,
                    caption: SaleCopy.sellPlanSoldCaption(count: viewModel.soldCount)
                )
                .padding(.top, stackedGap)
                .accessibilityIdentifier("sellPlan.soldFigure")
            }

            figureCell("Estimated cost", cents: viewModel.estimatedCostCents, of: wanted, caption: "Your estimate")
                .padding(.top, stackedGap)
        }
    }

    /// Under another figure one needs more room than a stacked row gives.
    private var stackedGap: CGFloat { typeSize.isAccessibilitySize ? 16 : 0 }

    /// One figure under its label, with a caption: one stop for VoiceOver.
    /// Three share a phone's width at a smaller size than two do.
    private func figureCell(
        _ label: String, cents: Int, of wanted: WishlistItem,
        color: Color? = nil, caption: String, tallest: String? = nil
    ) -> some View {
        StatColumn(label: label) {
            VStack(alignment: .leading, spacing: 3) {
                Text(cents.formattedAsWholeCurrency(currencyCode: wanted.currencyCode))
                    .serif(viewModel.hasSales ? .stat : .figure)
                    .foregroundStyle(color ?? theme.colors.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)

                ZStack(alignment: .topLeading) {
                    if let tallest {
                        Text(inLines(tallest)).hidden().accessibilityHidden(true)
                    }
                    Text(inLines(caption))
                }
                .font(viewModel.hasSales ? theme.typography.rowItalic : theme.typography.italic)
                .foregroundStyle(theme.colors.muted)
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// "Covered · 3 of 5 items" is wider than a third of a phone, where the
    /// count takes a line of its own and needs no dot. No line starts with one.
    private func inLines(_ caption: String) -> String {
        caption.replacingOccurrences(
            of: " · ", with: viewModel.hasSales && !typeSize.isAccessibilitySize ? "\n" : "\u{00A0}· "
        )
    }

    // MARK: - Candidates

    /// The rows are read once, here, and never from inside one (`OwnedRows`).
    private var candidateList: some View {
        let candidates = viewModel.candidates.map {
            (item: $0, isSelected: viewModel.isSelected($0),
             summary: viewModel.summary(for: $0.id), rise: viewModel.rise(for: $0.id), now: viewModel.loadedAt)
        }

        return LazyVStack(spacing: 0) {
            ForEach(Array(candidates.enumerated()), id: \.element.item.persistentModelID) { index, candidate in
                let item = candidate.item
                SellPlanRow(
                    item: item,
                    number: index + 1,
                    isLast: index == candidates.count - 1,
                    isSelected: candidate.isSelected,
                    toggle: { viewModel.toggle(item) },
                    markAsSold: { viewModel.saleCandidate = item },
                    summary: candidate.summary,
                    rise: candidate.rise,
                    now: candidate.now
                )
            }
        }
    }

    // MARK: - What was actually sold toward this plan

    /// Under the candidates, and with nothing to act on: what each was, when it
    /// went and what it brought in, so the plan reads as a record of what was
    /// done as well as a list of what might be (`006` spec P15). Nothing here is
    /// added up — the total is the Sold figure at the top, and it is still
    /// beside the cost rather than against it.
    ///
    /// Drawn on both faces: since 009 it is most of what a bought plan shows.
    private var soldSection: some View {
        let items = viewModel.soldItems

        return DetailSection(title: SaleCopy.sellPlanSectionTitle) {
            VStack(spacing: 0) {
                // Keyed on the store row, not the Trove ID — the Items Sold
                // list's reason (`021` plan §1).
                ForEach(Array(items.enumerated()), id: \.element.persistentModelID) { index, item in
                    soldRow(item, number: index + 1, isLast: index == items.count - 1)
                }
            }
        }
        .padding(.top, theme.metrics.sectionGap)
    }

    /// One sale. The date and the price are the sale's own — never a current
    /// value, which a sold item no longer has an opinion about — and the row is
    /// one VoiceOver stop (`006` criterion 16).
    private func soldRow(_ item: Item, number: Int, isLast: Bool) -> some View {
        RuledRow(number: number, isLast: isLast) {
            StackingRow(spacing: theme.metrics.rowGap) {
                RowThumbnail(
                    photos: item.photos ?? [],
                    drawing: .matching(categoryPath: item.categoryPath, name: item.name),
                    isSold: true
                )

                VStack(alignment: .leading, spacing: 4) {
                    RowName(item.name)

                    WrapLayout {
                        // Heard first, before the name: each row says it is
                        // sold on its own (`006` spec Decision 14).
                        Text(SaleCopy.soldMark).soldTag()
                            .accessibilitySortPriority(1)

                        if let sale = item.sale {
                            Text(sale.date.formatted(date: .abbreviated, time: .omitted))
                                .font(theme.typography.italic)
                                .foregroundStyle(theme.colors.muted)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                if let sale = item.sale {
                    Text(sale.priceCents.formattedAsWholeCurrency(currencyCode: item.currencyCode))
                        .serif(.rowFigure)
                        .foregroundStyle(theme.colors.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .layoutPriority(1)
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(PhotoSelection.leadsWithStock(item.photos ?? [])
            ? StockPhotoCopy.badgeAccessibilityLabel : "")
    }

    // MARK: - Nothing to pick from

    /// Reachable with a real collection, and which way decides what to say —
    /// qualifying takes a desire-to-keep of 3 or lower *and* a current value,
    /// so reciting both rules to someone missing only one is noise.
    ///
    /// No action button on any of them, unlike the list screens. What each one
    /// asks for happens on a different screen — rate something lower, or go and
    /// value it — and there's no single item to send the user to. Naming the
    /// rule is the invitation; the toolbar behind this screen is the way back.
    @ViewBuilder
    private func emptyState(_ reason: SellPlanViewModel.EmptyReason) -> some View {
        switch reason {
        case .stillSyncing:
            EmptyStateView(
                mark: .stillSyncing,
                headline: "Catching up with iCloud",
                detail: "Your gear is on its way to this device. Anything you'd part with turns up here as it arrives."
            )

        case .nothingOwned:
            EmptyStateView(
                mark: .asset("TabItems"),
                headline: "Nothing to sell yet",
                detail: "Add the gear you own and anything you'd part with turns up here."
            )

        // The plan emptied by selling (spec Decision 15). It keeps the Items
        // mark the first-launch state above carries — the gear is still what
        // this screen is about — and, like every other case here, offers no
        // action: the sales are already on screen beneath it, and there is
        // nothing to send the person off to do.
        case .everythingSold:
            EmptyStateView(
                mark: .asset("TabItems"),
                headline: SaleCopy.planEverythingSoldHeadline,
                detail: SaleCopy.planEverythingSoldDetail
            )

        case .everythingIsAKeeper:
            EmptyStateView(
                mark: .system("lock"),
                headline: "Everything's a keeper",
                detail: "Sell plans draw from gear you've rated Keep 3 or lower. Nothing is, right now."
            )

        case .nothingValued:
            EmptyStateView(
                mark: .system("questionmark.circle"),
                headline: "Nothing has a value yet",
                detail: "There's gear you'd part with, but a plan needs to know what it's worth. Add current values and it'll fill in."
            )
        }
    }

    private var missingItem: some View {
        EmptyStateView(
            mark: .system("tray"),
            headline: "This item is gone",
            detail: "It was removed somewhere else."
        )
    }
}

/// One candidate: a checkbox, its picture, its name over its category and keep
/// rating, and what it's worth. Under the rating, the market line when there is
/// a current median, and why it is rising when it is (`003`).
///
/// **The checkbox, the picture and the value stay level** whether a row carries
/// those two lines or neither (`003` criterion 11), so they are centered on the
/// picture's height at the top of the row and not on the row.
///
/// 006 splits the row in two tap targets (spec Decision 4): the body is the
/// toggle, and Mark as sold… sits under it. Two targets rather than one — a
/// single `Button` wrapping both would have to guess which of a selection and
/// a sale the tap meant.
///
/// Internal rather than private so the render tests can build one.
struct SellPlanRow: View {
    let item: Item
    /// Its place in the list as shown.
    var number: Int?
    var isLast = false
    let isSelected: Bool
    let toggle: () -> Void
    /// Opens the sale sheet for this row. The row records nothing itself: the
    /// screen owns `saleCandidate` and what confirming the sheet means.
    let markAsSold: () -> Void
    /// The item's figure, from the screen's own view model — nil when it is
    /// unmatched, withheld or no longer current.
    let summary: MarketSummary?
    /// Set only for a rising row; the reason line's whole condition.
    let rise: MarketRise?
    /// When the screen loaded, so the reason line's date reads relative to
    /// the same instant the trend was derived at.
    let now: Date

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: 0) {
            Button(action: toggle) {
                card
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            .accessibilityValue(PhotoSelection.leadsWithStock(item.photos ?? [])
                ? StockPhotoCopy.badgeAccessibilityLabel : "")

            markAsSoldStrip
        }
        // Under both halves, so not `RuledRow`'s own.
        .rowRule(isLast: isLast)
    }

    /// The half that toggles, out to the row's edges: `RuledRow` answers a tap
    /// on its padding too (009 T009c), and ends where the strip begins.
    private var card: some View {
        let level = theme.metrics.thumbnailSize.height

        return RuledRow(number: number, isLast: true) {
            StackingRow(alignment: .top, spacing: theme.metrics.rowGap) {
                HStack(spacing: theme.metrics.rowGap) {
                    checkbox

                    RowThumbnail(
                        photos: item.photos ?? [], drawing: .matching(categoryPath: item.categoryPath, name: item.name)
                    )
                }
                .alignmentGuide(.rowNumber) { $0[VerticalAlignment.center] }

                VStack(alignment: .leading, spacing: 1) {
                    RowName(item.name)

                    KeepLine(item: item)
                    // Never instead of the person's own figure, which keeps its
                    // place on the right. The non-optional median is what keeps
                    // `003` criterion 6 true by construction: withheld and
                    // stale both read nil here.
                    if let median = summary?.medianCents {
                        SellPlanMarketLine(medianCents: median, trend: summary?.currentTrend)
                    }
                    if let rise {
                        SellPlanReasonLine(rise: rise, now: now)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: level, alignment: .leading)

                value
                    .frame(minHeight: level)
                    .layoutPriority(1)
            }
        }
    }

    @ViewBuilder
    private var value: some View {
        if let value = item.currentValueCents {
            Text(value.formattedAsWholeCurrency(currencyCode: item.currencyCode))
                .serif(.rowFigure)
                .foregroundStyle(theme.colors.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        } else {
            // Only reachable for something already on the plan whose
            // value was cleared afterwards — it stays switchable off.
            Text("No value")
                .font(theme.typography.rowItalic)
                .foregroundStyle(theme.colors.muted)
        }
    }

    /// The row's other half, as wide as the row. Its words start where the name
    /// does, and stand nearer to it than to the rule.
    private var markAsSoldStrip: some View {
        let picture = theme.metrics.checkboxSize + theme.metrics.thumbnailSize.width + 2 * theme.metrics.rowGap

        return Button(action: markAsSold) {
            Text(SaleCopy.markAsSold)
                .padding(.leading, typeSize.isAccessibilitySize ? 0 : picture)
                .padding(.bottom, 26)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(TroveButtonStyle(.text))
        .accessibilityIdentifier("sellPlan.row.markAsSold")
    }

    /// The check, and not the color alone, says it is chosen.
    private var checkbox: some View {
        Circle()
            .strokeBorder(theme.colors.label, lineWidth: 1.5)
            .opacity(isSelected ? 0 : 1)
            .overlay {
                if isSelected {
                    Circle().fill(theme.colors.brass)
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(theme.colors.onBrass)
                }
            }
            .frame(width: theme.metrics.checkboxSize, height: theme.metrics.checkboxSize)
            // The row's selected trait says it.
            .accessibilityHidden(true)
    }
}

#Preview {
    let container = try! ModelContainer(
        for: TroveSchema.combinedSchema,
        configurations: ModelConfiguration(schema: TroveSchema.combinedSchema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    )
    let context = ModelContext(container)
    let wanted = WishlistItem(
        name: "Leica Summicron 35mm f/2 (v4)",
        categoryPath: "Photography/Lenses",
        estimatedCostCents: 240_000
    )
    context.insert(wanted)
    for item in [
        Item(name: "Squier Classic Vibe 50s", categoryPath: "Music/Guitars/Electric",
             currentValueCents: 38_000, desireToKeep: 1),
        Item(name: "Fender Blues Junior IV", categoryPath: "Music/Amps",
             currentValueCents: 64_000, desireToKeep: 2),
        Item(name: "Rode NT1-A", categoryPath: "Audio/Microphones",
             currentValueCents: 14_000, desireToKeep: 2),
        Item(name: "Leica M6", categoryPath: "Photography/Cameras",
             currentValueCents: 345_000, desireToKeep: 5),
    ] {
        context.insert(item)
    }

    return NavigationStack {
        SellPlanView(modelContext: context, wishlistItemID: wanted.id)
    }
    .environment(\.theme, .dark)
    .preferredColorScheme(.dark)
}
