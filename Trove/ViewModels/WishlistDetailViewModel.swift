import Foundation
import Observation
import SwiftData

/// A single wishlist item, for the plain detail screen.
///
/// Holds the item's `id` and re-fetches on `load()`, the same as
/// `ItemDetailViewModel` and for the same reason: once sync is on, an entry can
/// disappear out from under this screen because another device deleted it.
/// Looking it up by id surfaces that as `item == nil`, which the view can
/// handle, rather than as a stale reference.
///
/// **No ranking lives here, and the only Sell Plan write is creating one.**
/// `plannedSaleItems` belongs to `SellPlanViewModel`, one screen further in —
/// plan.md is explicit that the plan is reached by a deliberate tap rather
/// than shown alongside the item, and a detail model that quietly computed
/// candidates would undo that by making them available to render here. Since
/// 009 the tap itself creates the plan (`openSellPlan()`), through
/// `SellPlanStore` — the one writer of plan state — and the page reads the
/// plan's counts through `SellPlanSummary` for the entry point's label: how
/// many items are set aside or were sold toward it, never which ones or in
/// what order. It still computes no candidates.
@Observable
final class WishlistDetailViewModel {
    private(set) var item: WishlistItem?
    /// Why a delete was refused, for the page's alert, which writes nil when it goes.
    var deleteFailureMessage: String?

    /// A refused purchase (015 plan Q10), which the purchase sheet shows. Its
    /// own property rather than a share of `deleteFailureMessage`, which
    /// `delete()` clears on entry. The three other hosts have one of this name
    /// and shape.
    private(set) var purchaseFailureMessage: String?

    /// R2: a detail screen already pushed onto an entry that has since been
    /// bought takes itself off the stack rather than offering to buy it again.
    /// Set by `load()`; the view reads it in `.onAppear`.
    private(set) var hasBeenBought = false

    /// Distinguishes "not loaded yet" from "loaded, and it's gone".
    private(set) var hasLoaded = false

    /// The stored plan's counts, for the entry point's second line (009 plan
    /// §7). Set by `load()` from the fetched entry, exactly as `hasBeenBought`
    /// is, and nil when nothing is loaded or the entry has no stored plan.
    ///
    /// Counts only, never the items themselves or their order — the boundary
    /// this type's own doc comment draws. `loadingDoesNotTouchTheSellPlan`
    /// pins the neighbouring fact, that loading leaves the relationship and
    /// its items alone.
    private(set) var sellPlanSummary: SellPlanSummary?

    private let modelContext: ModelContext
    private let itemID: UUID
    private let marketService: any MarketService
    private let photoService: any StockPhotoService
    private let noticeStore: any PhotoNoticeStore
    private let now: () -> Date
    private let saveContext: (ModelContext) throws -> Void

    /// `saveContext` makes the delete's save, and is there for the tests, as the
    /// wishlist form's is.
    init(
        modelContext: ModelContext,
        itemID: UUID,
        marketService: (any MarketService)? = nil,
        photoService: (any StockPhotoService)? = nil,
        noticeStore: (any PhotoNoticeStore)? = nil,
        now: @escaping () -> Date = Date.init,
        saveContext: @escaping (ModelContext) throws -> Void = { try $0.save() }
    ) {
        self.modelContext = modelContext
        self.itemID = itemID
        self.marketService = marketService ?? ReverbMarketService()
        self.photoService = photoService ?? WikimediaPhotoService()
        self.noticeStore = noticeStore ?? UserDefaultsPhotoNoticeStore()
        self.now = now
        self.saveContext = saveContext
    }

    func load() {
        // By id, unchanged by 015 (plan §4): R2 gets this screen off a bought
        // entry rather than making the fetch miss the row it was pushed onto.
        let id = itemID
        var descriptor = FetchDescriptor<WishlistItem>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        item = try? modelContext.fetch(descriptor).first
        hasBeenBought = item?.isBought == true
        sellPlanSummary = item.flatMap { $0.hasSellPlan ? SellPlanSummary($0) : nil }
        hasLoaded = true
        loadMarket()
    }

    /// Deletes the loaded item.
    ///
    /// Its photos go with it, by the cascade rule on `WishlistItem.photos`.
    /// Whatever sits on its Sell Plan does **not** — that's `.nullify`, and the
    /// distinction is the whole reason the two rules differ: abandoning
    /// something you wanted must never delete gear you own.
    @discardableResult
    func delete() -> Bool {
        deleteFailureMessage = nil
        guard let item else { return false }

        // 002: the device's market rows for this item go with it, in the
        // same save (plan §1, "who clears").
        item.loadForDeletion()
        modelContext.delete(item)
        do {
            try MarketLocalStore.clear(subjectID: item.id, in: modelContext)
            try saveContext(modelContext)
            self.item = nil
            return true
        } catch {
            // Left pending, the next save would carry the delete out.
            modelContext.rollback()
            load()
            deleteFailureMessage = CollectionCopy.nothingChanged(error.localizedDescription)
            return false
        }
    }

    // MARK: - Marking this entry bought (015)

    /// The purchase sheet, seeded exactly as the Wishlist row's and the Sell
    /// Plan's are (plan Q10): the price from this entry's estimated cost when
    /// it has one and blank when it doesn't — never a pre-filled $0, the 006
    /// P1 rule — and today's date from this screen's injected clock. No
    /// argument: the subject is the entry this screen holds.
    /// `everyHostSeedsThePurchaseSheetIdentically` pins the four hosts equal.
    func makePurchaseFormViewModel() -> PurchaseFormViewModel {
        PurchaseFormViewModel(
            estimatedCostCents: item?.estimatedCostCents ?? 0, lookingFor: item?.lookingFor,
            currencyCode: item?.currencyCode ?? "USD", now: now
        )
    }

    /// Mark as bought…: the entry becomes an owned item, and this screen's
    /// reload is what sets `hasBeenBought` so R2 can pop it.
    ///
    /// `WishlistPurchaseStore` is the one writer (015 plan Q4) and callers
    /// save — the `store(_:)` shape, one intent, one immediate save.
    ///
    /// Returns false on a refused save, which rolls back and says so in
    /// `purchaseFailureMessage`, for the sheet to show.
    @discardableResult
    func markBought(purchase: Purchase) -> Bool {
        purchaseFailureMessage = nil
        guard let item else {
            // T012e: not silent. R2 takes this page off the stack when the
            // entry has been bought — but an entry deleted on another device
            // while the sheet is open leaves this page holding nothing, and a
            // confirm that closes the sheet saying nothing is exactly the
            // state T012b existed to remove. `failureMessage` rather than
            // `alreadyBought`: nothing is known about why the entry is gone,
            // and "Nothing was changed" is true of this path — it returns
            // ahead of every write.
            purchaseFailureMessage = PurchaseCopy.failureMessage
            return false
        }
        do {
            try WishlistPurchaseStore.markBought(item, purchase: purchase, at: now(), in: modelContext)
            try modelContext.save()
        } catch {
            // `rollback()` discards every pending change on the shared context
            // — the same recovery the market and photo intents use — so the
            // entry is still wanted and no item was created. The message is
            // set straight after it and before the reload, the one ordering
            // all three hosts share since T012b: no host's `load()` clears
            // `purchaseFailureMessage`, so none of them has to get this
            // right separately.
            modelContext.rollback()
            // Which refusal it was, since the two read nothing alike: an
            // entry bought on another device mid-screen (B1, the one a
            // person can actually meet) against a failed write.
            purchaseFailureMessage = error as? WishlistPurchaseStore.PurchaseError == .alreadyBought
                ? PurchaseCopy.alreadyBought
                : PurchaseCopy.failureMessage
            load()
            return false
        }
        load()
        return true
    }

    // MARK: - Display

    /// The item's photos in the user's own order.
    ///
    /// Sorted here rather than at the call site: the relationship comes back
    /// unordered from SwiftData, so this is a correctness rule rather than a
    /// layout choice, and CLAUDE.md keeps those out of views. `ItemDetailViewModel`
    /// exposes the same property for the same reason — the two are checked
    /// against each other in `ItemDetailViewModelTests`.
    var photos: [Photo] {
        PhotoSelection.inDisplayOrder(item?.photos ?? [])
    }

    /// The full category path, split for display. The detail screen shows every
    /// segment, unlike list rows, which show only the trailing two.
    var categorySegments: [String] {
        item?.categoryPath.split(separator: "/").map(String.init) ?? []
    }

    /// Clamped on the way out, so a value stored before the view model's range
    /// rule — or by a future import — still renders as a real level.
    var desireLevel: DesireToOwnLevel? {
        item.map { DesireToOwnLevel(clamping: $0.desireToOwn) }
    }

    /// Whether there's anything to show under a "Notes" heading, so the view
    /// can drop the heading too rather than leaving a label over blank space.
    var hasNotes: Bool {
        item?.notes?.isEmpty == false
    }

    // MARK: - The Sell Plan entry point (015 T012c, 009)

    /// Whether this entry has a stored Sell Plan — the stored plan **only**
    /// (009 plan §7, Q2), never `awaitsCarryOver`: a row the carry-over has yet
    /// to reach reads "Create a sell plan", so the plan it would have become is
    /// made by the person's own tap rather than by a button pressed only to
    /// look.
    ///
    /// Read off `sellPlanSummary` rather than the live model, so the title and
    /// the subtitle come from the one snapshot `load()` takes and can never
    /// disagree between loads. The stored-plan-only rule is `load()`'s: the
    /// summary is built for a stored plan and for nothing else.
    var hasSellPlan: Bool { sellPlanSummary != nil }

    /// The entry point's first line: create a plan when there is none, view it
    /// once one exists. Both from `SellPlanCopy`, this spec's one string table
    /// (plan Q7).
    var sellPlanEntryTitle: String {
        hasSellPlan ? SellPlanCopy.viewPlan : SellPlanCopy.createPlan
    }

    /// The entry point's second line.
    ///
    /// **Why a count is allowed here where a figure is not.** The button's
    /// doc comment in `WishlistDetailView` records `003`'s rule: this label
    /// names the task, *not a target* — nothing here says how much is needed
    /// or how close the person is. That rule still binds. A count is a fact
    /// about what the person themselves set aside or sold; "$840 of $3,900" is
    /// a target and a completion figure, and it is exactly what was refused.
    ///
    /// With a plan it is `SellPlanSummary.entrySubtitle` (plan Q5) — what is
    /// set aside, else what was sold toward it, else that nothing is set aside
    /// yet — and so never "0 items set aside".
    var sellPlanEntrySubtitle: String {
        guard let sellPlanSummary else {
            // True today: `SellPlanViewModel.rank` really does put the
            // least-wanted gear first.
            return SellPlanCopy.noPlanSubtitle
        }
        return sellPlanSummary.entrySubtitle
    }

    /// The entry point's tap (009 P9): with a stored plan, true; otherwise the
    /// plan is created here, through `SellPlanStore.create` — an explicit
    /// create whether or not the row awaits the carry-over — in one save, and
    /// the page reloads so its label reads the plan.
    ///
    /// False, and the view doesn't navigate, when there is no entry, when the
    /// store refuses (a bought entry), or when the save is refused — which
    /// rolls back, the `markBought` recovery, so no half-made plan is left on
    /// the shared context.
    @discardableResult
    func openSellPlan() -> Bool {
        guard let item else { return false }
        if item.hasSellPlan { return true }
        guard SellPlanStore.create(for: item, at: now()) else { return false }
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            load()
            return false
        }
        load()
        return true
    }

    // MARK: - Market (002)

    /// What the Market section shows, derived from the device's own rows on
    /// every `load()` — never from a fetch (spec criterion 9).
    private(set) var marketState: MarketSectionState = .unmatched
    private(set) var marketActivity: MarketActivity?
    private(set) var marketNotice: MarketNotice?

    /// Only "Use as estimated cost" reports its failure: it is the one
    /// market intent whose whole point is a number the person expects to see
    /// change. A match, a change of match and an unmatch re-derive from the
    /// store instead, so a refused save simply leaves the section as it was.
    private(set) var adoptFailureMessage: String?

    /// Which phase the match sheet is showing (spec Decisions 14, 33–34,
    /// plan Amendment B). Whether the notice stands in front of the picker
    /// is decided when the sheet opens, not while it is open, so continuing
    /// can't reshuffle the sheet under the person; the two phases after the
    /// pick are driven by `setMatch(_:)` and by `openValueStep()`.
    private(set) var sheetStep: MarketSheetStep = .pick

    /// Settable by the view: the sheet's `isPresented` binding writes false
    /// back on dismissal, the way `SettingsViewModel.stagedExport` does.
    var isFindingMatch = false

    /// **The generation rule** (plan Amendment B, T022's second review):
    /// every fetch this view model starts — a pick's and the section's own
    /// Refresh alike — takes the next value of this counter, and a landing
    /// may write the notice or clear the activity flag only while its token
    /// is still the current one. An older fetch landing after a newer one
    /// has begun re-derives the section and nothing else: it may neither
    /// paint a failure line over the match that replaced it nor re-enable
    /// Refresh and the adopt button while the newest fetch is still
    /// running. The newest fetch always lands, so the flag can't be left
    /// set by the rule.
    private var marketFetchGeneration = 0

    private func nextGeneration() -> Int {
        marketFetchGeneration += 1
        return marketFetchGeneration
    }

    /// Matched, idle, and nothing fetched here within the hour (spec P7,
    /// Q8) — the same window the refresher enforces, so a disabled button
    /// and a skipped fetch can't disagree.
    var canRefresh: Bool {
        guard case .matched = marketState, marketActivity == nil else { return false }
        guard let fetchedAt = marketState.lastFetchedAt else { return true }
        return now().timeIntervalSince(fetchedAt) >= MarketRefresher.freshnessWindow
    }

    /// A withheld or stale reading offers no figure to adopt (spec P6).
    var canAdopt: Bool {
        guard case .matched(let display) = marketState, marketActivity == nil else { return false }
        if case .current = display.reading { return true }
        return false
    }

    /// Find on Reverb… and Change match… — one intent, since the second is
    /// the first over an existing match.
    func findMatch() {
        sheetStep = MarketLocalStore.hasAcknowledgedNotice(in: modelContext) ? .pick : .notice
        isFindingMatch = true
    }

    /// Continue: the notice is done with on this device, and the picker
    /// takes over the sheet. A refused save only means it shows once more.
    func continueFromNotice() {
        do {
            try MarketLocalStore.acknowledgeNotice(at: now(), in: modelContext)
            try modelContext.save()
        } catch {
            // `rollback()` discards every pending change on the shared
            // context, not only this intent's — the same recovery
            // `SettingsViewModel.confirmDeleteAll` uses. Here it costs no
            // more than the notice standing there once again.
            modelContext.rollback()
        }
        sheetStep = .pick
    }

    /// Not now: the sheet closes and the flag is left unacknowledged (Q5),
    /// so the notice comes back the next time Find on Reverb… is tapped.
    func declineNotice() {
        sheetStep = .pick
        isFindingMatch = false
    }

    /// The picker's view model, seeded with the item's **name** — the whole
    /// of what a search sends (spec criterion 3). Change match… seeds the
    /// same way, not from the matched product's title (Q10), so a bad match
    /// can't narrow the next search after itself.
    func makeMatchViewModel() -> MarketMatchViewModel {
        MarketMatchViewModel(seed: item?.name ?? "", service: marketService)
    }

    /// The pick, and the refresh it now runs (spec Decision 33, plan
    /// Amendment B). A *different* product's figure and history describe
    /// something else, so they go first (spec Decision 26); re-picking the
    /// same product keeps them.
    ///
    /// One `save()` covers the item and the local rows — but the two live in
    /// different stores (plan §1), so atomicity is not claimed: a failure
    /// between them could leave the match written with the old figure still
    /// present, or the rows cleared with the old match still on the item.
    /// Either way the next `loadMarket()` shows what is actually stored, and
    /// a refresh re-derives the figure from the match.
    ///
    /// Guarded so two quick taps on candidate cards produce one save and one
    /// request: a second pick while the first is fetching is dropped, and a
    /// pick can only come from the picker phase in the first place. The step
    /// alone is enough — everything up to `sheetStep = .fetching` runs
    /// synchronously on the MainActor — and it is deliberately *not* joined
    /// by `marketActivity == nil` (plan Amendment B), which would silently
    /// drop a pick made while the section's own Refresh is in flight; the
    /// refresher's supersede rule already drops the older fetch's result.
    func setMatch(_ candidate: MarketCandidate) async {
        guard let item, case .pick = sheetStep else { return }
        do {
            if item.reverbProductID != candidate.id {
                try MarketLocalStore.clear(subjectID: item.id, in: modelContext)
            }
            item.reverbProductID = candidate.id
            // No `updatedAt` to bump, unlike the owned mirror: `WishlistItem`
            // has no such field (002 Decision 24).
            try MarketLocalStore.recordMatch(candidate, for: item.id, at: now(), in: modelContext)
            try modelContext.save()
        } catch {
            // `rollback()` discards every pending change on the shared
            // context, not only this intent's — the same recovery
            // `SettingsViewModel.confirmDeleteAll` uses; `loadMarket()`
            // below then shows whatever is actually stored. Nothing is
            // fetched over a match that wasn't written (the T009 rule): the
            // sheet closes to the section as it did before Amendment B.
            // The notice is left exactly as it was: the match it describes
            // is still the item's, since this pick was never written (plan
            // Amendment B).
            modelContext.rollback()
            closeSheet()
            loadMarket()
            return
        }
        // The notice described the match this pick has just replaced, so it
        // goes with it (plan §6's deviation) — before the fetch, so the
        // section behind the sheet isn't standing under a dead failure line.
        marketNotice = nil
        // This fetch's place in line (the generation rule): the token names
        // the presentation as well as the landing, so the same product
        // picked again after a swipe-down is a second fetch and the first
        // has no claim on the second's sheet.
        let token = nextGeneration()
        sheetStep = .fetching(candidate, token: token)
        // `canRefresh` and `canAdopt` are false throughout, so a second
        // refresh can't start underneath the sheet.
        marketActivity = .refreshing

        let target = MarketRefreshTarget(
            key: MarketSubjectKey(subjectID: item.id, kind: .wanted),
            productID: candidate.id,
            subject: .wanted(lookingFor: item.lookingFor),
            year: item.year
        )
        let refresher = MarketRefresher(modelContext: modelContext, service: marketService, now: now)
        let outcome = await refresher.refresh(target)

        // Re-derived first, so the unreachable line dates itself by the
        // figure that is actually showing *after* the save — a changed
        // product's figure is cleared, and can never date this failure.
        loadMarket()
        // The generation rule: only the newest fetch speaks for the section.
        if token == marketFetchGeneration {
            marketActivity = nil
            marketNotice = MarketNotice.notice(for: outcome, lastFetchedAt: marketState.currentFigureFetchedAt)
        }

        // **The landing rule** (plan Amendment B), stated once: the outcome
        // may only move the sheet it is *this fetch's* presentation of —
        // `sheetStep` still `.fetching` carrying **this fetch's token**.
        // The token is what is compared, not the candidate: candidate
        // equality is not fetch identity, and the same product picked again
        // after a swipe-down is a second fetch whose sheet the first may
        // not move. The step is named as well as the flag because a bare
        // `isFindingMatch` cannot tell this presentation from a picker the
        // person re-opened after swiping this fetch away, and that picker
        // is theirs: an outcome must neither replace it with a value step
        // for a fetch they walked away from nor close it under them.
        //
        // Within this fetch's own sheet: a figure in hand and the sheet
        // still up is the value step; anything else — a withheld reading, a
        // failure, or a person who swiped the fetching sheet away — closes
        // to the section, which says what it says today. An outcome landing
        // after the dismissal never re-presents the sheet.
        if case .fetching(_, let inFlight) = sheetStep, inFlight == token {
            if isFindingMatch, let figure = currentFigure {
                sheetStep = .value(MarketValueStep(figure: figure))
            } else {
                closeSheet()
            }
        }
    }

    /// The section's adopt action from T024 on (spec Decision 34): the same
    /// value step, opened over a figure already in hand. A no-op when there
    /// is no current reading or a refresh is running — `canAdopt` gates the
    /// button, and this repeats the gate rather than trusting it.
    func openValueStep() {
        guard canAdopt, let figure = currentFigure else { return }
        sheetStep = .value(MarketValueStep(figure: figure))
        isFindingMatch = true
    }

    /// The slider's write, forwarded to the step the sheet is holding, so
    /// the view binds to this view model rather than to a copy of the step.
    /// Whole currency and the bounds are `MarketValueStep`'s own invariant.
    func setChosen(_ cents: Int) {
        guard case .value(var step) = sheetStep else { return }
        step.setChosen(cents)
        sheetStep = .value(step)
    }

    /// Not now, and the swipe-down: the sheet closes and nothing is written.
    func dismissValueStep() {
        closeSheet()
    }

    /// The figure the section is showing, when it is showing one — the one
    /// reading a value step may be built over (plan Amendment B, B4).
    private var currentFigure: MarketSnapshotValue? {
        guard case .matched(let display) = marketState, case .current(let figure) = display.reading else { return nil }
        return figure
    }

    private func closeSheet() {
        isFindingMatch = false
        sheetStep = .pick
    }

    /// One item's refresh. The refresher owns the hour budget, the writes
    /// and the save; this maps its outcome to the notice line and re-reads
    /// the section (spec P8: a failure leaves the last figure alone).
    func refresh() async {
        guard canRefresh, let item, let productID = item.reverbProductID else { return }
        // This refresh's place in line (the generation rule, plan Amendment
        // B): what it may write when it lands turns on whether a pick has
        // started a newer fetch in the meantime.
        let token = nextGeneration()
        marketActivity = .refreshing

        let target = MarketRefreshTarget(
            key: MarketSubjectKey(subjectID: item.id, kind: .wanted),
            productID: productID,
            subject: .wanted(lookingFor: item.lookingFor),
            year: item.year
        )
        // Only a `.current` reading shows a figure, and the unreachable
        // line dates the figure it is standing over (plan §6) — a stale or
        // withheld reading passes no date and reads "Couldn't reach Reverb."
        let lastFetchedAt = marketState.currentFigureFetchedAt
        let refresher = MarketRefresher(modelContext: modelContext, service: marketService, now: now)
        let outcome = await refresher.refresh(target)

        // The generation rule: an older refresh landing after a pick's
        // fetch has begun re-derives the section and nothing else.
        if token == marketFetchGeneration {
            marketActivity = nil
            marketNotice = MarketNotice.notice(for: outcome, lastFetchedAt: lastFetchedAt)
        }
        loadMarket()
    }

    /// The value step's one filled button (spec criterion 8, Decisions
    /// 34–35): the amount the person chose on the slider, written to what
    /// this is expected to cost. No fetch, and no history point — the
    /// market's record of itself is the median whatever is adopted.
    ///
    /// The amount arrives whole: `MarketValueStep` rounds its default and
    /// every move through `MarketAdoption`. It is routed through the same
    /// rounding again here so the invariant holds for any caller, not only
    /// for the one path that happens to hold a step.
    ///
    /// No `updatedAt` to bump, unlike the owned side: `WishlistItem` has no
    /// such field (002 Decision 24), which is why the two adopt intents
    /// differ by that one line and nothing else.
    @discardableResult
    func adopt(cents: Int) -> Bool {
        adoptFailureMessage = nil
        // The sheet closes on every path out of here (plan Amendment B):
        // the write, a refused save — the section then carries the message
        // over the cost left as it was — and a gate that refuses the write
        // altogether, since a value step standing over a reading that has
        // gone stale or withheld under it has nothing left to offer.
        defer { closeSheet() }
        guard canAdopt, let item else { return false }

        item.estimatedCostCents = MarketAdoption.wholeCurrencyCents(from: cents)
        // No `updatedAt` to bump, unlike the owned mirror: `WishlistItem`
        // has no such field (002 Decision 24).
        do {
            try modelContext.save()
        } catch {
            // `rollback()` discards every pending change on the shared
            // context, not only this intent's — the same recovery
            // `SettingsViewModel.confirmDeleteAll` uses — so the expected
            // cost is left exactly as it was stored, and the message says so.
            modelContext.rollback()
            adoptFailureMessage = error.localizedDescription
            return false
        }
        return true
    }

    /// Remove match: the match and everything the device knows about it go
    /// together — spec criterion 16, "unmatching clears the item's history
    /// and figure" — in one save, with the same two-store caveat `setMatch`
    /// describes. A single tap, no confirmation: re-matching costs one more.
    func removeMatch() {
        guard let item else { return }
        do {
            item.reverbProductID = nil
            // No `updatedAt` to bump, unlike the owned mirror: `WishlistItem`
            // has no such field (002 Decision 24).
            try MarketLocalStore.clear(subjectID: item.id, in: modelContext)
            try modelContext.save()
        } catch {
            // `rollback()` discards every pending change on the shared
            // context, not only this intent's — the same recovery
            // `SettingsViewModel.confirmDeleteAll` uses; `loadMarket()`
            // then re-derives from the store, so the match survives.
            modelContext.rollback()
        }
        marketNotice = nil
        loadMarket()
    }

    private func loadMarket() {
        marketState = MarketSectionState.resolve(subjectID: itemID, productID: item?.reverbProductID, in: modelContext, now: now())
    }

    // MARK: - Stock photo (005)

    /// Settable by the view: the photo sheet's `isPresented` binding writes
    /// false back on dismissal, exactly as `isFindingMatch` does for the
    /// market sheet. A separate flag so the two sheets never fight over one.
    var isFindingPhoto = false

    /// Which phase the photo sheet is showing — the notice in front of the
    /// picker, or the picker itself (plan §6). Decided when the sheet
    /// opens, not while it is open.
    private(set) var photoSheetStep: PhotoSheetStep = .pick

    /// Whether Find a photo… is offered: true until an owned (`.device`) photo
    /// exists, a stock-only set still qualifying so it can be replaced (spec
    /// Decision 6). Delegates to `PhotoSelection`, unit-tested at T005.
    var canFindPhoto: Bool { PhotoSelection.canFindPhoto(photos) }

    /// The picker's view model, seeded with the item's **name** and nothing
    /// else — the whole of what a search may send (spec P1) — mirroring how
    /// `makeMatchViewModel` seeds the market picker.
    func makePhotoFetchViewModel() -> PhotoFetchViewModel {
        PhotoFetchViewModel(seed: item?.name ?? "", service: photoService)
    }

    /// Find a photo…: the notice stands in front the first time on this
    /// device, the picker directly after. Unlike the market notice, the flag
    /// lives in `UserDefaults` via `PhotoNoticeStore`, not the model context.
    func findPhoto() {
        photoSheetStep = noticeStore.hasAcknowledged ? .pick : .notice
        isFindingPhoto = true
    }

    /// Continue: the notice is done with on this device, and the picker takes
    /// over the sheet. `acknowledge()` persists itself, so there is no save or
    /// rollback around it.
    func continuePhotoNotice() {
        noticeStore.acknowledge()
        photoSheetStep = .pick
    }

    /// Not now, and the swipe-down the view treats as Not now: the sheet
    /// closes and the flag is left unacknowledged, so the notice comes back
    /// next time Find a photo… is tapped.
    func declinePhotoNotice() {
        photoSheetStep = .pick
        isFindingPhoto = false
    }

    /// The pick's landing: the downloaded bytes become a `.fetched` photo,
    /// added through `PhotoSelection.addingFetched` so at most one stock photo
    /// is kept (spec P5) and it sits after the owned photos (Decision 4a). Any
    /// replaced stock photo is an orphan — dropped from the set but still in
    /// the store holding its external-storage blob — so it is deleted in the
    /// same save, the leaked-blob invariant `PhotoSelection.orphaned`
    /// documents. A refused save rolls back and stores nothing (spec P8).
    ///
    /// No `updatedAt` to bump, unlike the owned mirror: `WishlistItem` has no
    /// such field (002 Decision 24) — the one line by which the two `store`s
    /// differ.
    @discardableResult
    func store(_ download: StockPhotoDownload) -> Bool {
        guard let item else { return false }
        let existing = item.photos ?? []
        let photo = Photo.fetched(
            imageData: download.imageData,
            attribution: download.attribution,
            sortOrder: existing.count
        )
        let updated = PhotoSelection.addingFetched(photo, to: existing)
        let orphans = PhotoSelection.orphaned(previous: existing, current: updated)
        modelContext.insert(photo)
        item.photos = updated
        for orphan in orphans { modelContext.delete(orphan) }
        do {
            try modelContext.save()
        } catch {
            // `rollback()` discards every pending change on the shared context
            // — the same recovery the market intents use — so a refused save
            // leaves the item's photos exactly as they were.
            modelContext.rollback()
            load()
            return false
        }
        closePhotoSheet()
        load()
        return true
    }

    private func closePhotoSheet() {
        isFindingPhoto = false
        photoSheetStep = .pick
    }
}
