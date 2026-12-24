import Foundation
import Observation
import SwiftData

/// Backs the shared add/edit item form.
///
/// Money is held as `Decimal` here rather than as the model's `Int` cents:
/// this is the boundary where a user types "1299.00", so the conversion —
/// and its rounding — belongs on this side of it.
@Observable
final class ItemFormViewModel {
    enum ValidationError: Hashable {
        case nameMissing
        case categoryMissing
        /// Left blank. Distinct from `priceNegative`, and distinct from a
        /// deliberate zero — price is a required field, so "untouched" has to
        /// be rejected even though "free" is a legitimate answer.
        case priceMissing
        case priceNegative
        /// Something was typed that no amount can be read from (`025` plan §14
        /// D13). Never saved as if the field were empty.
        case priceUnreadable
        case currentValueNegative
        case currentValueUnreadable
        /// 002 Amendment A (P18): something was typed in the year field that
        /// isn't four digits between 1900 and next year. Blank is not this —
        /// the field is optional, and blank means "any year".
        case yearInvalid

        fileprivate var field: Field {
            switch self {
            case .nameMissing: .name
            case .categoryMissing: .category
            case .priceMissing, .priceNegative, .priceUnreadable: .price
            case .currentValueNegative, .currentValueUnreadable: .currentValue
            case .yearInvalid: .year
            }
        }
    }

    /// The fields a Save can refuse, in the form's order.
    enum Field: CaseIterable {
        case name, category, price, currentValue, year

        fileprivate var isInMoreDetails: Bool { self == .currentValue || self == .year }
    }

    /// One refused Save. Two in a row differ, so the form moves again.
    struct Refusal: Equatable {
        let first: Field
        fileprivate let number: Int
    }

    static let desireToKeepRange = 1...5

    var name: String = "" {
        didSet { if name != oldValue { clearMark(on: .name) } }
    }
    var categoryPath: String = "" {
        didSet { if categoryPath != oldValue { clearMark(on: .category) } }
    }
    /// Optional so a new form starts blank rather than pre-filled with `0`.
    /// A pre-filled zero can't be typed over — the digits append to it, so
    /// every new item began "$0…" until the user deleted the zero, which is at
    /// odds with the quick-add bar the spec sets.
    ///
    /// Blank is rejected rather than quietly saved as zero: price is required
    /// alongside name, category and date. A typed `0` still saves, because a
    /// gift is a real thing to own — the difference is deliberate zero versus
    /// untouched field.
    var purchasePrice: Decimal? {
        get { priceEntry?.amount }
        set { priceEntry = newValue.map(MoneyEntry.amount) }
    }
    /// The price as its field holds it, with text that can't be read.
    var priceEntry: MoneyEntry? {
        didSet { if priceEntry != oldValue { clearMark(on: .price) } }
    }
    var purchaseDate: Date = .now
    var serialNumber: String = ""
    /// Held as text, not `Int?`, so a half-typed "19" is a state the field can
    /// be in and be told about, rather than something the binding silently
    /// discards. Parsed at save time into `Item.year`.
    var yearText: String = "" {
        didSet { if yearText != oldValue { clearMark(on: .year) } }
    }
    var purchaseLocation: String = ""
    var currentValue: Decimal? {
        get { currentValueEntry?.amount }
        set { currentValueEntry = newValue.map(MoneyEntry.amount) }
    }
    /// As `priceEntry`. Blank means no value.
    var currentValueEntry: MoneyEntry? {
        didSet { if currentValueEntry != oldValue { clearMark(on: .currentValue) } }
    }
    var condition: Condition = .excellent
    var conditionNotes: String = ""
    /// 020: bought new or used. nil is "not recorded" — where a new form
    /// starts, and a state it may be saved in: there is deliberately no
    /// validation case for it (spec Decision 3).
    var bought: NewOrUsed?
    var notes: String = ""
    var photos: [Photo] = []

    private var storedDesireToKeep = 3

    /// Clamped on assignment rather than at save time, so the invariant holds
    /// for anything reading it mid-edit — a stepper bound straight to this
    /// can't drive it out of range.
    var desireToKeep: Int {
        get { storedDesireToKeep }
        set {
            storedDesireToKeep = min(
                max(newValue, Self.desireToKeepRange.lowerBound),
                Self.desireToKeepRange.upperBound
            )
        }
    }

    private(set) var validationErrors: Set<ValidationError> = []
    private(set) var saveFailureMessage: String?

    /// The last Save, if it was refused (`025` plan §14 D11). It outlives the
    /// marks: the sentence stays while the person types.
    private(set) var refusal: Refusal?
    /// The fields it refused that haven't been changed since.
    private(set) var refusedFields: Set<Field> = []

    /// Open from the start on an item being edited, whose optional fields are
    /// usually filled in, and would look lost behind a closed row.
    var showsMoreDetails: Bool

    /// Category paths already in use, for the picker's autocomplete. Fetched
    /// here rather than by the field so the view stays free of store access.
    private(set) var categorySuggestions: [String] = []

    private let modelContext: ModelContext
    private let editingItem: Item?
    private let photoService: any StockPhotoService
    private let noticeStore: any PhotoNoticeStore
    private let announcer: any Announcer
    private let now: () -> Date
    private let saveContext: (ModelContext) throws -> Void

    var isEditing: Bool { editingItem != nil }

    /// The year field's upper bound, and the number the validation message
    /// names. Read from the calendar each time rather than captured at init,
    /// so a form left open across midnight on 31 December isn't stale.
    var maximumYear: Int { Calendar.current.component(.year, from: .now) + 1 }

    /// `saveContext` is there for the tests: the test store never refuses a
    /// save, and what a refused one leaves behind has to be checked.
    init(
        modelContext: ModelContext,
        editing item: Item? = nil,
        photoService: (any StockPhotoService)? = nil,
        noticeStore: (any PhotoNoticeStore)? = nil,
        announcer: (any Announcer)? = nil,
        now: @escaping () -> Date = Date.init,
        saveContext: @escaping (ModelContext) throws -> Void = { try $0.save() }
    ) {
        self.modelContext = modelContext
        self.editingItem = item
        self.photoService = photoService ?? WikimediaPhotoService()
        self.noticeStore = noticeStore ?? UserDefaultsPhotoNoticeStore()
        self.announcer = announcer ?? VoiceOverAnnouncer()
        self.now = now
        self.saveContext = saveContext
        showsMoreDetails = item != nil
        if let item {
            populate(from: item)
        }
    }

    func loadCategorySuggestions() {
        let helper = CategoryPathHelper(modelContext: modelContext)
        categorySuggestions = (try? helper.allCategoryPaths()) ?? []
    }

    /// Validates, then creates or updates. Returns whether anything was
    /// written; on `false`, `validationErrors` or `saveFailureMessage` says why.
    @discardableResult
    func save() -> Bool {
        saveFailureMessage = nil
        validationErrors = validate()
        guard validationErrors.isEmpty else {
            refuse()
            return false
        }
        refusal = nil

        let item = editingItem ?? Item()
        // Before the first change, so a `rollback()` is safe.
        item.loadRelationships()
        // One instant for the value's history entry and `updatedAt`.
        let now = self.now()
        item.name = FieldNormalization.trimmed(name)
        item.categoryPath = canonicalCategoryPath()
        item.purchasePriceCents = Money.cents(from: purchasePrice ?? 0)
        item.purchaseDate = purchaseDate
        item.serialNumber = FieldNormalization.nilIfBlank(serialNumber)
        item.year = parsedYear
        item.purchaseLocation = FieldNormalization.nilIfBlank(purchaseLocation)
        item.setCurrentValue(currentValue.map(Money.cents(from:)), at: now)
        item.desireToKeep = desireToKeep
        item.condition = condition
        item.conditionNotes = FieldNormalization.nilIfBlank(conditionNotes)
        item.bought = bought
        item.notes = FieldNormalization.nilIfBlank(notes)
        // Dropped photos are deleted, not just unlinked — see
        // PhotoSelection.orphaned. Captured before the reassignment,
        // which is what replaces the old set.
        for orphan in PhotoSelection.orphaned(previous: item.photos ?? [], current: photos) {
            modelContext.delete(orphan)
        }
        // Numbered again: a refused save's `rollback()` puts stored photos back
        // to their old positions, which can tie with a newly added one's.
        item.photos = PhotoSelection.renumbered(photos)
        item.updatedAt = now

        if editingItem == nil {
            // New items go to the end of the manual order, same as the
            // wishlist form — see ManualOrderHelper.nextPosition for why the
            // end is max + 1 rather than a count. Editing never touches the
            // position the user arranged.
            item.sortOrder = ManualOrderHelper.nextPosition(
                after: (try? modelContext.fetch(FetchDescriptor<Item>())) ?? []
            )
            modelContext.insert(item)
        }

        do {
            try saveContext(modelContext)
            return true
        } catch {
            // Nothing of the edit stays pending, or a later save would keep it
            // and a retry would store a new item twice. The form's own fields
            // keep what was typed.
            modelContext.rollback()
            saveFailureMessage = error.localizedDescription
            return false
        }
    }

    // MARK: - A refused Save

    /// What is missing or wrong, in one sentence, or nil when nothing is.
    var refusalSentence: String? {
        let errors = validationErrors
        guard !errors.isEmpty else { return nil }

        var missing: [String] = []
        if errors.contains(.nameMissing) { missing.append("name") }
        if errors.contains(.categoryMissing) { missing.append("category") }
        if errors.contains(.priceMissing) { missing.append("a price") }
        if errors.contains(.priceNegative) { missing.append("a price of zero or more") }
        if errors.contains(.priceUnreadable) { missing.append("a price in numbers only") }
        if errors.contains(.currentValueNegative) { missing.append("a value of zero or more") }
        if errors.contains(.currentValueUnreadable) { missing.append("a value in numbers only") }

        // The year's message is a whole sentence from MarketCopy rather than
        // one more item for the "Needs" list, so it's appended instead of
        // folded into it.
        let needs = missing.isEmpty ? nil : "Needs \(missing.formatted(.list(type: .and)))"
        let year = errors.contains(.yearInvalid)
            ? MarketCopy.yearValidationError(nextYear: maximumYear)
            : nil
        return [needs, year].compactMap { $0 }.joined(separator: " ")
    }

    private func refuse() {
        refusedFields = Set(validationErrors.map(\.field))
        guard let first = Field.allCases.first(where: refusedFields.contains), let refusalSentence else { return }
        if refusedFields.contains(where: \.isInMoreDetails) { showsMoreDetails = true }
        refusal = Refusal(first: first, number: (refusal?.number ?? 0) + 1)
        announcer.announce(refusalSentence)
    }

    private func clearMark(on field: Field) {
        if refusedFields.contains(field) { refusedFields.remove(field) }
    }

    // MARK: - Stock photo (005)

    /// Settable by the view: the photo sheet's `isPresented` binding writes
    /// false back on dismissal, exactly as `ItemDetailViewModel.isFindingPhoto`
    /// does for the detail screen's sheet.
    var isFindingPhoto = false

    /// Which phase the photo sheet is showing — the notice in front of the
    /// picker, or the picker itself (plan §6). Decided when the sheet
    /// opens, not while it is open.
    private(set) var photoSheetStep: PhotoSheetStep = .pick

    /// Whether Find a photo… is offered: true until an owned (`.device`) photo
    /// exists, a stock-only set still qualifying so it can be replaced (spec
    /// Decision 6). Delegates to `PhotoSelection`, unit-tested at T005.
    var canFindPhoto: Bool { PhotoSelection.canFindPhoto(photos) }

    /// The picker's view model, seeded with the form's current **name** and
    /// nothing else — the whole of what a search may send (spec P1) — mirroring
    /// how `ItemDetailViewModel.makePhotoFetchViewModel` seeds it.
    func makePhotoFetchViewModel() -> PhotoFetchViewModel {
        PhotoFetchViewModel(seed: FieldNormalization.trimmed(name), service: photoService)
    }

    /// Find a photo…: the notice stands in front the first time on this
    /// device, the picker directly after. The flag lives in `UserDefaults` via
    /// `PhotoNoticeStore`, shared with the detail screen's sheet.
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

    /// The pick's landing on the form — the in-memory variant of the detail
    /// screen's `store`. The downloaded bytes become a `.fetched` photo, added
    /// through `PhotoSelection.addingFetched` so at most one stock photo is
    /// kept (spec P5) and it sits after the owned photos (Decision 4a). Nothing
    /// is persisted or inserted here: the form's own `save()` writes `photos`
    /// into the item and runs `PhotoSelection.orphaned(...)` to delete any
    /// replaced fetched photo — device photos ride into the store the same way.
    func store(_ download: StockPhotoDownload) {
        let photo = Photo.fetched(
            imageData: download.imageData,
            attribution: download.attribution,
            sortOrder: photos.count
        )
        photos = PhotoSelection.addingFetched(photo, to: photos)
        isFindingPhoto = false
        photoSheetStep = .pick
    }

    // MARK: - Private

    private func validate() -> Set<ValidationError> {
        var errors: Set<ValidationError> = []
        if FieldNormalization.trimmed(name).isEmpty { errors.insert(.nameMissing) }
        if FieldNormalization.trimmed(categoryPath).isEmpty { errors.insert(.categoryMissing) }
        switch priceEntry {
        case .amount(let price): if price < 0 { errors.insert(.priceNegative) }
        case .unreadable: errors.insert(.priceUnreadable)
        case nil: errors.insert(.priceMissing)
        }
        switch currentValueEntry {
        case .amount(let value): if value < 0 { errors.insert(.currentValueNegative) }
        case .unreadable: errors.insert(.currentValueUnreadable)
        case nil: break
        }
        if !FieldNormalization.trimmed(yearText).isEmpty, parsedYear == nil { errors.insert(.yearInvalid) }
        return errors
    }

    /// The typed year. Blank and unusable both read as `nil` here;
    /// `validate()` is what tells the two apart.
    private var parsedYear: Int? {
        FieldNormalization.parsedYear(yearText, maximum: maximumYear)
    }

    /// Canonicalized at save time, per plan.md — reusing an existing path's
    /// casing rather than correcting the user's typing as they go.
    private func canonicalCategoryPath() -> String {
        CategoryPathHelper.canonicalOrTyped(categoryPath, in: modelContext)
    }

    private func populate(from item: Item) {
        name = item.name
        categoryPath = item.categoryPath
        purchasePrice = Money.amount(fromCents: item.purchasePriceCents)
        purchaseDate = item.purchaseDate
        serialNumber = item.serialNumber ?? ""
        yearText = item.year.map(String.init) ?? ""
        purchaseLocation = item.purchaseLocation ?? ""
        currentValue = item.currentValueCents.map(Money.amount(fromCents:))
        desireToKeep = item.desireToKeep
        condition = item.condition
        conditionNotes = item.conditionNotes ?? ""
        bought = item.bought
        notes = item.notes ?? ""
        // The relationship comes back unordered, and `save()` numbers the photos
        // in the order held here.
        photos = PhotoSelection.inDisplayOrder(item.photos ?? [])
    }
}
