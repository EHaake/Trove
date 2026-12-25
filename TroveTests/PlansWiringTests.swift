import Foundation
import Testing
@testable import Trove

/// How the Plans tab is wired (spec `009`). T010 opened it with G18 (gone
/// with the bespoke switch at `018` T007); T011
/// adds G19, the screen's view-body facts, as source scans that each
/// `#require` their anchor.
@Suite("Plans wiring")
@MainActor
struct PlansWiringTests {
    // MARK: - The screen (plan §11, G19)

    private static let view = "Trove/Views/Plans/PlansView.swift"
    private static let rows = "Trove/Views/Plans/PlanRows.swift"

    /// G19, Q13: Buy from a row is the leading swipe on Active rows only.
    /// The whole leading block must be one `if side == .active`
    /// and nothing else — compared whole, so a button moved outside the gate
    /// (a completed row offering Buy) or an `else` beside it fails — and the
    /// gated button is the Wishlist's Buy: its word, its glyph, the menu row's
    /// spoken name, and the staging it writes.
    ///
    /// Mutation (T011): the Buy button moved outside the gate → red.
    @Test func theBuySwipeIsTheLeadingBlockOnActiveRowsOnly() throws {
        let code = try SourceScan.production(Self.rows)

        let blocks = SourceScan.closureBodies(after: ".swipeActions(edge: .leading)", in: code)
        try #require(blocks.count == 1, "the plan rows carry \(blocks.count) leading swipe blocks, expected exactly 1")
        let leading = blocks[0].trimmingCharacters(in: .whitespacesAndNewlines)

        let gate = "if side == .active"
        let gated = SourceScan.closureBodies(after: gate, in: leading)
        try #require(gated.count == 1, "the leading swipe holds \(gated.count) Active gates, expected exactly 1: \(leading)")
        #expect(
            leading == "\(gate) {\(gated[0])}",
            "the leading swipe composes something outside its Active gate — a completed row would offer it (Q13): \(leading)"
        )

        let buy = gated[0]
        #expect(buy.contains("Text(PurchaseCopy.swipeBuy)"), "the Buy button doesn't read the swipe's own word: \(buy)")
        #expect(buy.contains("Image(\"ActionBuy\")"), "the Buy button wears no bag glyph: \(buy)")
        #expect(
            buy.contains(".accessibilityLabel(PurchaseCopy.markAsBought)"),
            "the Buy button doesn't say the menu row's own name to VoiceOver: \(buy)"
        )
        #expect(buy.contains("buy(row)"), "the Buy button hands on no row: \(buy)")
        #expect(
            try SourceScan.production(Self.view).contains("buy: { planBeingBought = $0 }"),
            "the screen doesn't stage the row for the purchase sheet"
        )
    }

    /// G19, Q12: the trailing swipe stages the row for the delete alert and
    /// names nothing about buying.
    @Test func theTrailingSwipeStagesTheDeletionAndNamesNoPurchase() throws {
        let code = try SourceScan.production(Self.rows)

        let blocks = SourceScan.closureBodies(after: ".swipeActions(edge: .trailing)", in: code)
        try #require(blocks.count == 1, "the plan rows carry \(blocks.count) trailing swipe blocks, expected exactly 1")
        let trailing = blocks[0]

        #expect(trailing.contains("askToDelete(row)"), "the trailing swipe hands on no row: \(trailing)")
        #expect(
            try SourceScan.production(Self.view).contains("askToDelete: { pendingDeletion = $0 }"),
            "the screen doesn't stage the row for the delete alert"
        )
        #expect(!trailing.contains("PurchaseCopy"), "the trailing swipe names PurchaseCopy — buying is the leading swipe's: \(trailing)")
    }

    /// G19, criterion 14: one purchase sheet over the staged row, seeded by
    /// the view model's factory, confirming through `markBought` — and a
    /// cancel closure that clears the staging, read as that closure alone
    /// (the `015` T011a lesson: a count over the whole sheet is satisfied by
    /// the confirm closure's line while cancel does nothing).
    ///
    /// Mutation (T011): the cancel closure emptied → red.
    @Test func thePurchaseSheetIsHostedOnceAndCancelClearsTheStaging() throws {
        let code = try SourceScan.production(Self.view)

        let marker = ".sheet(item: $planBeingBought, onDismiss: viewModel.load)"
        #expect(
            code.ranges(of: ".sheet(item: $planBeingBought").count == 1,
            "the screen presents \(code.ranges(of: ".sheet(item: $planBeingBought").count) purchase sheets, expected exactly 1"
        )
        let bodies = SourceScan.closureBodies(after: marker, in: code)
        try #require(bodies.count == 1, "no `\(marker)` — the sheet must re-read the rows on dismiss, which moves a bought row to Completed")
        let sheet = bodies[0]

        #expect(sheet.contains("PurchaseFormView("), "the sheet composes something other than the shared purchase form: \(sheet)")
        #expect(
            sheet.contains("viewModel.makePurchaseFormViewModel(for: row)"),
            "the sheet seeds its own form instead of the view model's: \(sheet)"
        )
        #expect(sheet.contains("viewModel.markBought(row, purchase: purchase)"), "the sheet confirms into something other than `markBought`: \(sheet)")

        let confirm = try #require(SourceScan.closureBodies(after: "confirm:", in: sheet).first, "the sheet has no confirm closure: \(sheet)")
        #expect(confirm.contains("planBeingBought = nil"), "confirming leaves the sheet staged: \(confirm)")

        let cancel = try #require(SourceScan.closureBodies(after: "cancel:", in: sheet).first, "the sheet has no cancel closure: \(sheet)")
        #expect(
            cancel.trimmingCharacters(in: .whitespacesAndNewlines) == "planBeingBought = nil",
            "cancelling doesn't clear the staging, so the sheet stays up (criterion 14): {\(cancel)}"
        )
    }

    /// G19, criterion 8 and Q8: the screen draws no money. The row value
    /// could reach a figure (its photos reach their item through
    /// `Photo.item`), so this test is what keeps money off the row — no
    /// currency formatter, no `Cents` field, and no store reached past the
    /// view model.
    ///
    /// Mutation (T011): `formattedAsWholeCurrency` added to the row → red;
    /// a `.currency(` format added → red.
    @Test func theScreenDrawsNoMoneyAndReachesNoStore() throws {
        let code = try SourceScan.production(Self.view) + SourceScan.production(Self.rows)
        try #require(code.contains("struct PlanRowView"), "the scan read no PlanRowView — wrong file?")

        for forbidden in ["formattedAsWholeCurrency", ".currency(", "Cents", "SellPlanStore", "WishlistPurchaseStore"] {
            #expect(!code.contains(forbidden), "the Plans tab names `\(forbidden)` — a Plans row shows no money, and writes go through the view model (criterion 8)")
        }
    }

    /// G19 and Q5: the row draws the view model's lines and composes none of
    /// its own. What it draws, and that a row on either side has a picture, is
    /// `PlansAndSellPlanScreenTests`'.
    ///
    /// Mutation (T011): a `SellPlanCopy.setAside(` composed in the row → red.
    @Test func theRowComposesNoLineOfItsOwn() throws {
        let code = try SourceScan.production(Self.rows)
        let start = try #require(code.range(of: "struct PlanRowView"), "no PlanRowView in \(Self.rows)")
        let rowCode = String(code[start.lowerBound...])

        #expect(rowCode.contains("row.lines"), "the row doesn't draw `row.lines` — which counts show is the view model's call (Q5)")
        #expect(!rowCode.contains("SellPlanCopy."), "PlanRowView composes a line itself instead of drawing `row.lines` (Q5)")
    }

    /// G19, criterion 5: the tabs report through `show(_:)`, so changing side
    /// reloads and clears nothing, and stand outside the empty-state branch, so
    /// an emptied side keeps the way back. Their words, label and identifier
    /// are read off tabs built through Plans' own `init(side:select:)`.
    ///
    /// Mutations: the call moved into the empty-state branch → red; the
    /// `select:` closure emptied (`{ _ in }`) → red.
    @Test func theSideTabsReportThroughShow() throws {
        let code = try SourceScan.production(Self.view)

        let calls = SourceScan.argumentLists(of: "SideTabs", in: code)
        try #require(calls.count == 1, "the screen builds \(calls.count) pairs of tabs, expected exactly 1")
        #expect(calls[0].contains("viewModel.show($0)"), "the tabs don't report through `viewModel.show`: \(calls[0])")

        let branches = SourceScan.closureBodies(after: "if let reason = viewModel.emptyReason", in: code)
        try #require(branches.count == 1, "PlansView declares \(branches.count) empty-state branches, expected exactly 1")
        let branch = try #require(branches.first)
        #expect(branch.contains("emptyState(reason)"), "the empty-state branch no longer shows the empty state — wrong span?")
        #expect(!branch.contains("SideTabs("), "the tabs are composed inside the empty-state branch, so an emptied side would lose them")

        let tabs = SideTabs(side: PlansViewModel.Side.active, select: { _ in })
        #expect(tabs.sides.map(\.side) == [.active, .completed])
        #expect(tabs.sides.map(\.word) == [SellPlanCopy.active, SellPlanCopy.completed])
        #expect(tabs.accessibilityLabel == SellPlanCopy.sideSwitchLabel)
        #expect(tabs.identifier == "plans.sideSwitch", "the UI tests find the tabs by it")
    }

    /// `018` G7 (was 009's G19, P5): neither side's Sort By offers a manual
    /// order, so no row carries the "Drag rows to reorder" subtitle. Both
    /// menus are required, one per side, read from `sortControl`'s body.
    ///
    /// Mutation (T004): `manualOrder: .newest` on one menu → red.
    @Test func noSortMenuOffersAManualOrder() throws {
        let code = try SourceScan.production(Self.view)

        let controls = SourceScan.closureBodies(after: "private var sortControl: some View", in: code)
        try #require(controls.count == 1, "PlansView declares \(controls.count) `sortControl`s, expected exactly 1")
        let control = try #require(controls.first)
        let menus = SourceScan.argumentLists(of: "SortMenu", in: control)
        try #require(menus.count == 2, "`sortControl` builds \(menus.count) sort menus, expected 2 — one per side: \(control)")
        for menu in menus {
            #expect(
                !menu.contains("manualOrder:"),
                "a Plans sort menu gives a row the reorder subtitle — a plan list has no manual order (P5): \(menu)"
            )
        }
    }

    /// `018` spec Decision 23: the Active side's Sort By passes the order's
    /// short `badgeLabel` to its label, the Completed side's does not. The
    /// short label itself is `PlansViewModelTests`'; which menu is handed it is
    /// a view-body fact those can't reach, so it is scanned.
    ///
    /// Mutation (T009f): `badgeLabel:` dropped from the Active menu → red.
    @Test func theActiveSortReadsTheShortLabel() throws {
        let code = try SourceScan.production(Self.view)

        let controls = SourceScan.closureBodies(after: "private var sortControl: some View", in: code)
        try #require(controls.count == 1, "PlansView declares \(controls.count) `sortControl`s, expected exactly 1")
        let control = try #require(controls.first)
        let menus = SourceScan.argumentLists(of: "SortMenu", in: control)
        try #require(menus.count == 2, "`sortControl` builds \(menus.count) sort menus, expected 2 — one per side: \(control)")
        let active = try #require(menus.first { $0.contains("ActiveSortOrder") }, "no Active sort menu: \(control)")
        let completed = try #require(menus.first { $0.contains("CompletedSortOrder") }, "no Completed sort menu: \(control)")
        #expect(
            active.contains("badgeLabel: \\.badgeLabel"),
            "the Active side's label is no longer the order's short one (spec Decision 23): \(active)"
        )
        #expect(
            !completed.contains("badgeLabel:"),
            "the Completed side's label reads a short label it has no order for: \(completed)"
        )
    }

    /// Plan Q3 and §11: the screen reloads when an import lands and when the
    /// carry-over has run — the second is how carried-over plans appear on a
    /// screen already open. The view model's counters are its own tests';
    /// the subscription is a view-body fact.
    ///
    /// Mutation (T011): the `settledCount` reload dropped → red.
    @Test func theScreenReloadsOnImportsAndOnTheCarryOver() throws {
        let code = try SourceScan.production(Self.view)

        #expect(
            code.contains(".onChange(of: viewModel.completedImports) { viewModel.load() }"),
            "the screen doesn't reload when an import lands"
        )
        #expect(
            code.contains(".onChange(of: viewModel.settledCount) { viewModel.load() }"),
            "the screen doesn't reload when the carry-over has run, so carried-over plans wait for the next visit"
        )
    }
}
