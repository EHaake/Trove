import SwiftData
import SwiftUI

/// The Overview (`design/tokens.md`): what the collection is worth, what it
/// cost, what's missing from that figure, and how it splits by category.
///
/// Also serves the category drill-down spec.md asks for — "the same numbers
/// scoped to it". Tapping a breakdown row pushes this same view with a
/// narrower scope, so "what have I spent on guitars specifically" is the
/// overview again rather than a second screen that could drift from it.
struct DashboardView: View {
    @State private var viewModel: DashboardViewModel
    /// 013 Amendment A: the "…" the mock always drew, holding Settings.
    @State private var isShowingSettings = false
    @State private var scroll = HeaderScroll()
    /// What the empty state needs to stand in the middle of the room under the
    /// title.
    @State private var scrollHeight: CGFloat = 0

    /// The page's content, which the title's place is measured from.
    private static let pageID = "page"

    /// From a line's baseline up to the middle of its small letters.
    @ScaledMetric(relativeTo: .subheadline) private var swatchLift: CGFloat = 3.5

    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.modelContext) private var modelContext
    @Environment(AppRouter.self) private var router
    @Environment(\.storageMode) private var storageMode
    @Environment(\.storageFallbackReason) private var storageFallbackReason
    /// 004: threaded into the Settings sheet — see `ItemListView`'s twin.
    @Environment(AppearanceStore.self) private var appearanceStore
    /// 004 (T009): the resolved scheme under `ThemedRoot` — see `ItemListView`'s twin.
    @Environment(\.colorScheme) private var systemColorScheme

    /// Kept for the Settings sheet as well as the view model: constructor-
    /// injected the way `ContentView` injects this screen — one delivery
    /// mechanism for the monitor, never a sheet reading an observable it
    /// might not have.
    private let syncMonitor: SyncMonitor

    init(modelContext: ModelContext, scope: String = "", syncMonitor: SyncMonitor = .notSyncing) {
        self.syncMonitor = syncMonitor
        _viewModel = State(
            initialValue: DashboardViewModel(modelContext: modelContext, scope: scope, syncMonitor: syncMonitor)
        )
    }

    private var isRoot: Bool { viewModel.scope.isEmpty }

    var body: some View {
        ZStack {
            theme.colors.page.ignoresSafeArea()

            // The title scrolls with what is under it, the empty state
            // included. Only the bar stays put (025 plan §14 D5).
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    titleBlock
                        .padding(.horizontal, theme.metrics.gutter)

                    if viewModel.isEmpty {
                        emptyState
                            .fixedSize(horizontal: false, vertical: true)
                            // Where it fills the page, nothing else keeps its
                            // mark off the title.
                            .padding(.top, typeSize.isAccessibilitySize ? 30 : 0)
                            .frame(maxHeight: .infinity)
                    } else {
                        VStack(alignment: .leading, spacing: theme.metrics.sectionGap) {
                            VStack(alignment: .leading, spacing: 0) {
                                headline
                                // Both figures cover valued items only, so with
                                // nothing valued they are "$0 spent, $0 gain" —
                                // two false statements where the honest answer is
                                // that there's nothing to compare yet. The callout
                                // below says so.
                                if viewModel.hasAnyValues {
                                    spentAndGain
                                        .padding(.top, 26)
                                }
                                if viewModel.unvaluedCount > 0 {
                                    unvaluedCallout
                                        .padding(.top, 20)
                                }
                            }
                            // 006 §6: a ledger of its own, below the collection's
                            // figures and above the breakdown — never inside
                            // `spentAndGain` or the headline, which is what "sits
                            // apart" means structurally. It follows the scope,
                            // like every other figure here, and is simply absent
                            // when nothing in scope has been sold.
                            if viewModel.hasSales {
                                SoldCard(
                                    line: viewModel.soldLine,
                                    deltaLine: viewModel.soldDeltaLine,
                                    realisedDeltaCents: viewModel.soldTotals.realisedDeltaCents
                                ) {
                                    router.showSoldItems()
                                }
                            }
                            // 009 §12: directly below the Sold card, and inside
                            // this non-empty branch like it — the first-run
                            // Dashboard shows no card even with a plan on file
                            // (spec Decision 12). The gate itself hides it at
                            // zero and in a drill-down.
                            if viewModel.showsPlansCard {
                                PlansCard(line: viewModel.plansLine) {
                                    router.showActivePlans()
                                }
                            }
                            breakdown
                        }
                        .padding(.horizontal, theme.metrics.gutter)
                        // The prototype's, under its title.
                        .padding(.top, 30)
                        .padding(.bottom, TabBarFade.contentEnd)
                    }
                }
                .frame(minHeight: viewModel.isEmpty ? scrollHeight : nil, alignment: .top)
                .coordinateSpace(.named(Self.pageID))
                .id(Self.pageID)
            }
            .scrollEdgeEffectHidden(true, for: .top)
            .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y + $0.contentInsets.top } action: { _, distance in
                scroll.distance = distance
            }
            .onGeometryChange(for: CGFloat.self, of: \.size.height) { scrollHeight = $0 }
            .returnsToTop(on: .overview, to: Self.pageID)
            .safeAreaInset(edge: .top, spacing: 0) { bar }
        }
        .tabBarFade()
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(isRoot ? .hidden : .automatic, for: .navigationBar)
        .toolbar {
            if !isRoot {
                ToolbarItem(placement: .principal) {
                    BarTitle(text: title, scroll: scroll)
                }
            }
        }
        .tabDestination(for: DashboardScope.self) { destination in
            DashboardView(modelContext: modelContext, scope: destination.path, syncMonitor: syncMonitor)
        }
        // Values change on the item screens, so the figures refetch whenever
        // this comes back into view.
        .onAppear(perform: viewModel.load)
        // An import landing while this screen is open changes what it should
        // show, and nothing else tells it — the view models fetch on appear
        // and hold an array rather than observing the store.
        .onChange(of: viewModel.completedImports) { viewModel.load() }
        // 009 Q3: a carry-over that landed on a failed setup moves no import
        // count, so the launch tab would keep a stale zero without this.
        .onChange(of: viewModel.settledCount) { viewModel.load() }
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
        // 013's Settings sheet, reached from the root "…" since Amendment A.
        // Owned here like the lists own theirs, for the same reason: a
        // Delete All behind it has to show on this screen the moment it
        // comes back — the sheet's dismissal runs the same load appear does.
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

    /// The root's own bar holds the "…" and is there over an empty collection
    /// too. A category's page is pushed, so its bar is the system's, on the same
    /// ground, as an item's page has it: hiding it costs the drag back (`025`
    /// T013e).
    @ViewBuilder
    private var bar: some View {
        if isRoot {
            HeaderBar(title: title, scroll: scroll) {} trailing: {
                overflowControl
            }
        } else {
            Color.clear.frame(height: 0).barGround(scroll)
        }
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(headerMeta)
                .eyebrow()
                .frame(minHeight: 14)
                // As far from the clock on both: the system's bar is 6 taller.
                .padding(.top, isRoot ? 4 : -2)
            PageTitle(title)
                // Read as a path, not as words and arrows.
                .accessibilityLabel(isRoot ? title : scopeSegments.joined(separator: ", "))
                .onGeometryChange(for: CGFloat.self) { $0.frame(in: .named(Self.pageID)).maxY } action: {
                    scroll.titleBottom = $0
                }
        }
    }

    /// The app's name, or the category's path. The no-break space keeps an arrow
    /// from starting a line, unless a name leaves it no room at the end of one.
    private var title: String {
        isRoot ? "Trove" : scopeSegments.joined(separator: "\u{00A0}\u{2192} ")
    }

    private var scopeSegments: [String] {
        viewModel.scope.split(separator: "/").map(String.init)
    }

    /// Never busy: nothing runs from the Dashboard. One row, deliberately a
    /// menu rather than a direct button (spec P13): the roadmap's Dashboard
    /// exports land here. A system menu since `018` (plan §2).
    private var overflowControl: some View {
        OverflowMenu(isBusy: false) {
            Button("Settings") { isShowingSettings = true }
        }
        .accessibilityIdentifier("moreActions.dashboard")
    }

    /// Design's "34 ITEMS · 4 CATEGORIES".
    private var headerMeta: String {
        let items = viewModel.totalItemCount
        var parts = ["\(items) \(items == 1 ? "item" : "items")"]

        let categories = viewModel.categoryCount
        if categories > 0 {
            parts.append("\(categories) \(categories == 1 ? "category" : "categories")")
        }
        return parts.joined(separator: " · ")
    }

    // MARK: - Headline figure

    /// With nothing valued there is no figure to print, and "$0" would be a
    /// claim rather than a gap — the same distinction `ItemRow` and the sort
    /// order already make between un-valued and worthless. The bar goes with
    /// it: it measures how much of the collection the figure accounts for.
    ///
    /// VoiceOver reads it as one, as on an item's page.
    private var headline: some View {
        DetailSection(title: "Current value") {
            VStack(alignment: .leading, spacing: 0) {
                if viewModel.hasAnyValues {
                    PageFigure(text: viewModel.totalCurrentValueCents.formattedAsWholeCurrency(currencyCode: "USD"))

                    ValueRuler(fraction: viewModel.valuedShare)
                        .padding(.top, 14)
                } else {
                    Text(ValueCopy.notYetValued)
                        .serif(.heading)
                        .foregroundStyle(theme.colors.ink)
                }

                // Under the bar either way: the asking-price figure exists
                // whether or not the person has priced anything, so a matched,
                // refreshed collection still says so under "Not yet valued".
                if viewModel.hasMarketFigures {
                    marketLine(viewModel.marketLine)
                        .padding(.top, 10)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// 002 criterion 15: the market variant, one supporting line.
    ///
    /// One `Text` over one string, so the amount can never be read — or
    /// selected, or spoken — apart from the coverage it covers (spec P5). It
    /// shrinks rather than wraps for the same reason, up to the sizes where
    /// that would leave it too small to read. Deliberately quiet and never
    /// brass or a figure: this is an asking price on Reverb, and nothing about
    /// it may read as the total above.
    private func marketLine(_ line: String) -> some View {
        Text(attributedMarketLine(line))
            .font(theme.typography.italic)
            .foregroundStyle(theme.colors.muted)
            .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
            .minimumScaleFactor(0.6)
    }

    /// The line with its amount in `ink`. Found by searching for the formatted
    /// amount rather than composed from parts, so the view still renders the
    /// view model's string; a line whose amount can't be found renders uniform,
    /// which is legible rather than wrong.
    private func attributedMarketLine(_ line: String) -> AttributedString {
        var attributed = AttributedString(line)
        if let amount = attributed.range(of: MarketCopy.median(cents: viewModel.marketTotalCents)) {
            attributed[amount].foregroundColor = theme.colors.ink
        }
        return attributed
    }

    // MARK: - Spent / gain

    /// The sold page's pair. The sign says a gain or a loss, and the color
    /// repeats it.
    private var spentAndGain: some View {
        StackingRow(alignment: .top, spacing: 18) {
            figure(
                label: "Spent",
                value: viewModel.totalSpentCents.formattedAsWholeCurrency(currencyCode: "USD"),
                color: theme.colors.ink
            )
            figure(
                label: "Gain",
                value: viewModel.valueDeltaCents.formattedAsSignedWholeCurrency(currencyCode: "USD"),
                color: theme.colors.color(for: GainOrLoss(deltaCents: viewModel.valueDeltaCents))
            )
            // Under the other figure it needs more room than a stacked row gives.
            .padding(.top, typeSize.isAccessibilitySize ? 16 : 0)
        }
    }

    private func figure(label: String, value: String, color: Color) -> some View {
        StatColumn(label: label) {
            Text(value)
                .serif(.stat)
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: - Un-valued callout

    /// What the figures above it are missing. The copy covers Spent and Gain
    /// too, because those exclude the same items — saying only "your total"
    /// would leave two of the three figures unaccounted for. Brass and not red,
    /// because nothing is lost (`025` Q8).
    ///
    /// One un-valued item goes straight to that item; two or more go to the
    /// list narrowed to them.
    private var unvaluedCallout: some View {
        Button(action: followUnvaluedCallout) {
            VStack(alignment: .leading, spacing: 2) {
                StackingRow(alignment: .firstTextBaseline, spacing: 12) {
                    Text("\(viewModel.unvaluedCount) \(viewModel.unvaluedCount == 1 ? "item" : "items") not yet valued")
                        .font(theme.typography.rowTitle)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("Value")
                            .font(theme.typography.textButton)
                        OnwardArrow()
                    }
                    .layoutPriority(1)
                    // Said between the two sentences. The button's hint says it.
                    .accessibilityHidden(true)
                }
                .foregroundStyle(theme.colors.brass)

                Text(ValueCopy.leftOut(count: viewModel.unvaluedCount))
                    .font(theme.typography.italic)
                    .foregroundStyle(theme.colors.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, minHeight: TroveButtonStyle.tapHeight, alignment: .leading)
            // With no ground, only the words and the arrow would take a tap
            // (009 T014a).
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint(viewModel.unvaluedCount == 1
                           ? "Opens the item so you can value it"
                           : "Shows the items that still need a value")
    }

    private func followUnvaluedCallout() {
        switch viewModel.unvaluedDestination {
        case .none: break
        case .item(let id): router.showItem(id)
        case .filteredList: router.showUnvaluedItems()
        }
    }

    // MARK: - Breakdown

    /// A category, and its share of the value when anything has one.
    private typealias BreakdownRow = (slice: DashboardViewModel.CategorySlice, share: Double?)

    /// The rows are read once, here, and never from inside one (`OwnedRows`).
    private var breakdown: some View {
        let hasAnyValues = viewModel.hasAnyValues
        let rows: [BreakdownRow] = viewModel.breakdown.map { ($0, hasAnyValues ? viewModel.valueShare(of: $0) : nil) }

        return DetailSection(title: "By category") {
            VStack(alignment: .leading, spacing: 4) {
                // Every segment's width is its share of the total value, so with
                // no values the bar is a blank track under a heading promising a
                // proportion. The rows below still carry real information — how
                // many items sit where — so only the bar goes.
                if hasAnyValues {
                    categoryBar(rows)
                        // Clear of the order control over it.
                        .padding(.top, 8)
                }

                VStack(spacing: 0) {
                    ForEach(Array(rows.enumerated()), id: \.element.slice.id) { index, row in
                        breakdownRow(row, at: index, isLast: index == rows.count - 1)
                    }
                }
            }
        } aside: {
            orderControl
                // Beside the label its area hangs over the rule and the gap under
                // it, and moves nothing. Under the label it needs its height.
                .padding(.vertical, typeSize.isAccessibilitySize ? 0 : -12)
        }
    }

    /// The breakdown's order, plain as `SortMenu` is, opening the system menu
    /// every other control opens (`018` spec Decision 12) — one "Order by"
    /// header over checkmark rows, the current order checked. A `Toggle` row is
    /// what iOS draws checked and announces as selected (plan Q8); its setter
    /// re-selects on any tap, so there is no turning an order off.
    private var orderControl: some View {
        Menu {
            Section("Order by") {
                ForEach(DashboardViewModel.BreakdownOrder.allCases) { order in
                    Toggle(isOn: Binding(get: { viewModel.breakdownOrder == order },
                                         set: { _ in viewModel.breakdownOrder = order; viewModel.load() })) {
                        Text(order.label)
                    }
                }
            }
        } label: {
            MenuWord(viewModel.breakdownOrder.label)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Order categories \(viewModel.breakdownOrder.label)")
        .accessibilityIdentifier("orderOptions.dashboard")
    }

    /// Widths track each category's share of value, so the bar and the
    /// percentages beneath it can't disagree.
    private func categoryBar(_ rows: [BreakdownRow]) -> some View {
        let gap: CGFloat = 2

        return GeometryReader { proxy in
            let usable = max(proxy.size.width - gap * CGFloat(max(rows.count - 1, 0)), 0)

            HStack(spacing: gap) {
                ForEach(Array(rows.enumerated()), id: \.element.slice.id) { index, row in
                    swatch(at: index)
                        .frame(width: usable * CGFloat(row.share ?? 0))
                }
                Spacer(minLength: 0)
            }
        }
        .frame(height: theme.metrics.barHeight)
        .accessibilityHidden(true)
    }

    /// Three steps of brass for the largest categories, then `label` for the
    /// tail. Cycling the steps instead would put the same colour on two rows
    /// of one chart.
    private func swatch(at index: Int) -> some View {
        let swatches = theme.colors.categorySwatches
        return RoundedRectangle(cornerRadius: theme.metrics.barRadius)
            .fill(index < swatches.count ? swatches[index] : theme.colors.label)
    }

    /// A row with a level beneath it drills further into the dashboard; a leaf
    /// leaves the dashboard entirely for the Items tab, narrowed to it.
    ///
    /// Until T042 a leaf rendered as plain content, because the only
    /// alternative — a disabled `NavigationLink` — dims its whole content,
    /// which reads as "this data is unavailable" when the figures are real and
    /// it's only the destination that was missing. Now it has one.
    @ViewBuilder
    private func breakdownRow(_ row: BreakdownRow, at index: Int, isLast: Bool) -> some View {
        if row.slice.canDrillIn {
            NavigationLink(value: DashboardScope(path: row.slice.path)) {
                breakdownRowContent(row, at: index, isLast: isLast)
            }
            .buttonStyle(.plain)
        } else {
            Button {
                router.showItems(inCategory: row.slice.path)
            } label: {
                breakdownRowContent(row, at: index, isLast: isLast)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Shows this category in Items")
        }
    }

    /// The category as a heading over its line, as the prototype lists them. The
    /// piece of the bar beside the line says which part of it this is.
    private func breakdownRowContent(_ row: BreakdownRow, at index: Int, isLast: Bool) -> some View {
        let slice = row.slice

        return RuledRow(number: index + 1, isLast: isLast) {
            StackingRow(alignment: .firstTextBaseline, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(slice.label)
                        .serif(.heading)
                        .foregroundStyle(theme.colors.ink)

                    HStack(alignment: .firstTextBaseline, spacing: 7) {
                        if row.share != nil {
                            swatch(at: index)
                                .frame(width: 14, height: theme.metrics.barHeight)
                                .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + swatchLift }
                        }
                        Text(rowMeta(row))
                            .font(theme.typography.italic)
                            .foregroundStyle(theme.colors.muted)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Group {
                    if slice.hasAnyValues {
                        Text(slice.currentValueCents.formattedAsWholeCurrency(currencyCode: "USD"))
                            .serif(.stat)
                            .foregroundStyle(theme.colors.ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                    } else {
                        Text(ValueCopy.notYetValued)
                            .font(theme.typography.rowItalic)
                            .foregroundStyle(theme.colors.muted)
                    }
                }
                .layoutPriority(1)
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// Design's "14 items · 45%", plus this category's own un-valued count
    /// when it has one — the percentage is a share of value, so a category
    /// carrying un-valued items reads lower than it really is.
    ///
    /// The percentage drops out entirely when nothing is valued — every row
    /// would read "0%", which looks like a measurement and isn't one.
    private func rowMeta(_ row: BreakdownRow) -> String {
        let slice = row.slice
        var parts = ["\(slice.itemCount) \(slice.itemCount == 1 ? "item" : "items")"]
        if let share = row.share {
            parts.append("\(Int((share * 100).rounded()))%")
        }
        if slice.unvaluedCount > 0 {
            parts.append("\(slice.unvaluedCount) unvalued")
        }
        return parts.joined(separator: " · ")
    }

    // MARK: - Empty

    /// Two states, and only the first gets an action.
    ///
    /// At the root, nothing tracked means nothing anywhere, so this is the
    /// app's first-run screen and the brief asks it to point at adding. The add
    /// form lives on the Items tab, so it goes through `AppRouter` rather than
    /// growing a second entry point here.
    ///
    /// A scoped dashboard is a different situation: the user drilled into a
    /// category from a row that had items in it, so an empty one means they've
    /// since been deleted or refiled. There's nothing to invite — adding an
    /// item wouldn't put it in this category — so it explains and stops.
    ///
    /// **Neither is where the dashboard's zero state actually bites.** With no
    /// items the whole figure stack is replaced by this, so the breakdown,
    /// value bar and callout never render at all. The state that degrades is items
    /// with no *values*, which is handled up in `headline`, `breakdown` and
    /// `spentAndGain` rather than here — see plan.md's Empty states section.
    private var emptyState: some View {
        Group {
            // Ahead of both, because this is the launch tab: on a new device
            // it's the first screen anyone sees, and "Nothing tracked yet" is
            // the wrong greeting for someone whose two hundred items are
            // three minutes from arriving. Scoped copies inherit it — a
            // category that looks emptied might just not be here yet.
            if viewModel.isStillSyncing {
                EmptyStateView(
                    mark: .stillSyncing,
                    headline: "Catching up with iCloud",
                    detail: "Your collection is on its way to this device. The figures fill in as it arrives."
                )
            } else if isRoot {
                EmptyStateView(
                    mark: .asset("TabDashboard"),
                    headline: "Nothing tracked yet",
                    detail: "Add your first piece of gear and this fills in: what it's worth, what you paid, and how it splits by category.",
                    action: .init(label: "Add an item", isProminent: true) { router.startAddingItem() }
                )
            } else {
                EmptyStateView(
                    mark: .system("tray"),
                    headline: "Nothing in this category",
                    detail: "Everything filed here has been moved or removed."
                )
            }
        }
    }
}

/// Wraps the drill-down path so the dashboard's `navigationDestination` can't
/// collide with the item list's, which routes on `UUID`.
struct DashboardScope: Hashable {
    let path: String
}

#Preview {
    let container = try! ModelContainer(
        for: TroveSchema.combinedSchema,
        configurations: ModelConfiguration(schema: TroveSchema.combinedSchema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    )
    let context = ModelContext(container)
    for item in [
        Item(name: "Leica M6", categoryPath: "Photography/Cameras",
             purchasePriceCents: 290_000, currentValueCents: 345_000),
        Item(name: "Hasselblad 500C/M", categoryPath: "Photography/Cameras",
             purchasePriceCents: 125_000, currentValueCents: 178_000),
        Item(name: "Nikon 105mm", categoryPath: "Photography/Lenses",
             purchasePriceCents: 24_000, currentValueCents: 31_000),
        Item(name: "Blues Junior", categoryPath: "Music/Amps",
             purchasePriceCents: 69_000, currentValueCents: 54_000),
        Item(name: "Squier CV50s", categoryPath: "Music/Guitars",
             purchasePriceCents: 34_900, currentValueCents: 38_000),
        Item(name: "HD 600", categoryPath: "Audio/Headphones",
             purchasePriceCents: 39_900, currentValueCents: nil),
        Item(name: "Gig bag", categoryPath: "Accessories",
             purchasePriceCents: 8_000, currentValueCents: 5_000),
    ] {
        context.insert(item)
    }

    return NavigationStack {
        DashboardView(modelContext: context)
    }
    .environment(\.theme, .dark)
    .preferredColorScheme(.dark)
}
