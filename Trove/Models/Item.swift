import Foundation
import SwiftData

/// A piece of gear the user owns.
///
/// Every property is optional or carries a default, and nothing uses
/// `@Attribute(.unique)` — both are hard requirements for the CloudKit sync
/// this schema is built to accept later (see plan.md).
@Model
final class Item {
    /// The Trove ID: `021` exports this as the row's code and an import that
    /// keeps a code assigns it here. That relies on four things, each tested
    /// in `TroveIDTests` and the suites it names: it is stored, so a value
    /// assigned **before insert** is what a later read finds; an edit, a sale
    /// and a return to the collection never reassign it; a Copy and an item
    /// made by Mark as bought get a new one of their own. It is **not
    /// guaranteed unique** — CloudKit forbids `@Attribute(.unique)`, so two
    /// rows can share one and the app has to cope when they do.
    var id: UUID = UUID()
    var name: String = ""

    /// Slash-delimited, user-defined, e.g. `"Photography/Cameras"`. A plain
    /// string rather than an enum so a future auto-categorization feature can
    /// fill it in without a schema change.
    var categoryPath: String = ""

    var serialNumber: String?

    /// Money is stored in minor units to avoid floating-point rounding
    /// entirely; formatting happens at the view-model/view boundary.
    var purchasePriceCents: Int = 0

    /// ISO 4217. v1 only ever writes `"USD"` and has no currency picker — the
    /// field exists so international support is additive rather than a
    /// CloudKit migration after real data exists.
    var currencyCode: String = "USD"

    var purchaseDate: Date = Date.now
    var purchaseLocation: String?

    /// `nil` means "not yet estimated", which is distinct from zero: the
    /// dashboard excludes these from its total and counts them separately, and
    /// the Sell Plan leaves them out of the candidate pool entirely.
    ///
    /// 016: written only by ``setCurrentValue(_:at:timeZone:)``, so a change
    /// that skips the history does not compile.
    private(set) var currentValueCents: Int?

    /// 1 (ready to sell) to 5 (absolutely keeping it). The valid range is
    /// enforced in the view model, not the schema.
    var desireToKeep: Int = 3

    /// Backing store for ``condition`` — one of the five grades an app older
    /// than 020 knows. **Not** `condition.rawValue` for Very Good, which is
    /// stored here as `"good"`: read `condition`. See plan.md's naming
    /// convention: predicates and sort descriptors can only see this, not
    /// `condition`.
    var conditionRawValue: String = Condition.excellent.rawValue

    /// 020 (plan Q2, spec P4): "very good" beside a `conditionRawValue` of
    /// "good", nil otherwise. An older app never sees it, reads Good, and writes
    /// Good back, so its edits cannot reset the grade.
    var conditionRefinement: String?

    /// 020: `NewOrUsed.rawValue`, or nil — not recorded. Every item that
    /// predates 020 reads nil (Decision 3).
    var boughtRawValue: String?

    var conditionNotes: String?
    var notes: String?

    /// User-adjustable manual ordering of the item list — the same concept
    /// `WishlistItem.sortOrder` has represented since `001`, added here by
    /// `010`. A scalar with a default needs no optionality for CloudKit.
    /// Rows that predate this field all sit at 0 until the one-time launch
    /// backfill (`010`'s T005) assigns them a real order.
    var sortOrder: Int = 0

    /// 002: the Reverb catalog product this item is matched to; nil is
    /// unmatched. The person's own data, so it syncs (spec P1). Reverb's
    /// identifier is an integer and the product endpoint takes one — `Int`,
    /// not a string that could quietly start holding slugs. Everything the
    /// device learns *about* the product lives in the local store, never
    /// here.
    var reverbProductID: Int?

    /// 002, Decision 29: the instrument's year, when the person gives one —
    /// four digits, optional, distinct from `purchaseDate`. Narrows the
    /// market listings a figure is computed from; never leaves the device.
    var year: Int?

    /// 006: when this item was sold, or nil while it is owned. **The one sold
    /// predicate** — `soldDate == nil` is "owned" everywhere, in `#Predicate`
    /// and in memory alike (plan Q2). Written together with `salePriceCents`
    /// by `ItemSaleStore` and the import commit, never alone.
    var soldDate: Date?

    /// The sale price in minor units, as every money field is. Nil while owned.
    var salePriceCents: Int?

    /// Where it sold ("eBay, Reverb, a friend…"), optional as `purchaseLocation` is.
    var saleLocation: String?

    var saleNote: String?

    /// 006 (spec P5): the wishlist item this sale was recorded toward, set only
    /// when sold from that item's Sell Plan. `.nullify` both ways: deleting the
    /// wishlist item leaves the sale standing with no plan (P10); deleting the
    /// item drops it from the wishlist item's list. Distinct from
    /// `plannedForWishlistItems`, which is a *selection* and is emptied at the
    /// sale (P6).
    @Relationship(deleteRule: .nullify, inverse: \WishlistItem.itemsSoldToward)
    var soldTowardWishlistItem: WishlistItem?

    /// 009 Amendment A: the wanted entry whose purchase created this item —
    /// the inverse CloudKit requires of `WishlistItem.boughtItem`. The three
    /// delete alerts' view models read it (009 T021a) — item page, Items list,
    /// Settings — to say a completed plan loses its picture. `.nullify`, never
    /// `.cascade`: deleting this item must leave the completed plan on the
    /// Completed side (criterion 13), and deleting the entry must never delete
    /// owned gear.
    @Relationship(deleteRule: .nullify, inverse: \WishlistItem.boughtItem)
    var boughtFromWishlistItem: WishlistItem?

    /// Optional, not `[Photo]`, because CloudKit rejects non-optional
    /// relationships outright — see the note in plan.md. Read it as
    /// `photos ?? []`; nil and empty mean the same thing here.
    @Relationship(deleteRule: .cascade, inverse: \Photo.item)
    var photos: [Photo]? = []

    /// 016: every value this item has been given, as stored: in no order, and
    /// with any repeats. Read ``valueEntries`` instead. Optional for the same
    /// CloudKit reason as `photos`.
    ///
    /// `.cascade`: the history is deleted with its item. An entry belongs to
    /// this object, never to an `id`, which two items can share.
    @Relationship(deleteRule: .cascade, inverse: \ValueEntry.item)
    private(set) var valueHistory: [ValueEntry]? = []

    var createdAt: Date = Date.now

    /// Bumped on every edit by the view models that own mutation.
    var updatedAt: Date = Date.now

    /// Every Sell Plan this item currently appears on. Optional for the same
    /// CloudKit reason as `photos`.
    ///
    /// `.nullify`, never `.cascade`: removing an item from a Sell Plan — or
    /// deleting the wishlist item entirely — must not touch the owned gear.
    @Relationship(deleteRule: .nullify, inverse: \WishlistItem.plannedSaleItems)
    var plannedForWishlistItems: [WishlistItem]? = []

    var condition: Condition {
        get { Self.condition(raw: conditionRawValue, refinement: conditionRefinement) }
        set { (conditionRawValue, conditionRefinement) = Self.storage(for: newValue) }
    }

    var bought: NewOrUsed? {
        get { boughtRawValue.flatMap(NewOrUsed.init(rawValue:)) }
        set { boughtRawValue = newValue?.rawValue }
    }

    /// The storage rule, both directions — the one place it is written.
    /// Very Good is Good plus a refinement; every other grade is its own raw
    /// value and no refinement.
    static func storage(for condition: Condition) -> (raw: String, refinement: String?) {
        switch condition {
        case .veryGood: (Condition.good.rawValue, Condition.veryGood.rawValue)
        case .new, .excellent, .good, .fair, .broken: (condition.rawValue, nil)
        }
    }

    /// An unknown raw value reads Excellent, as it always has. The refinement
    /// counts **only** over a base of Good and only when it is exactly Very
    /// Good's raw value — so an older app that moves the item to Fair is read
    /// as Fair whatever refinement it left behind, and an unknown refinement
    /// over Good reads Good.
    static func condition(raw: String, refinement: String?) -> Condition {
        let base = Condition(rawValue: raw) ?? .excellent
        if base == .good, refinement == Condition.veryGood.rawValue { return .veryGood }
        return base
    }

    /// What the item is worth now against what it cost, or `nil` while it
    /// hasn't been valued — which is not the same as having broken even.
    var valueDeltaCents: Int? {
        guard let currentValueCents else { return nil }
        return currentValueCents - purchasePriceCents
    }

    /// The value history to read: oldest day first, without entries a better one
    /// replaces (`ValueHistory.superseded`) or that repeat the value before them.
    /// An opening "no value" is a repeat too, since an item with no history has
    /// no value either.
    ///
    /// Repeats are left out here and never deleted: with 400, 500, 400 recorded
    /// and the 500 not synced yet, the second 400 counts again once it lands.
    /// Never used to decide a write: the recorder works on what is stored.
    var valueEntries: [ValueEntry] {
        let all = valueHistory ?? []
        let superseded = Set(ValueHistory.superseded(in: all).map { ObjectIdentifier($0) })
        // One entry per day is left, so the day alone orders them.
        let stored = all
            .filter { !superseded.contains(ObjectIdentifier($0)) }
            .sorted { $0.day < $1.day }
        var kept: [ValueEntry] = []
        for entry in stored where entry.valueCents != kept.last?.valueCents {
            kept.append(entry)
        }
        return kept
    }

    /// 016: the only way the value changes, and it takes the history with it.
    /// Does nothing when the value isn't different.
    ///
    /// Call it **before** stamping `updatedAt`, which the catch-up reads as the
    /// previous edit's date, and stamp that with the same `now`. **Callers
    /// save**, so the value and its entry commit together or not at all.
    ///
    /// If the edit changes anything else on the item first, call
    /// ``loadRelationships()`` before that change, or a refused save can stop
    /// the app.
    func setCurrentValue(_ cents: Int?, at now: Date, timeZone: TimeZone = .current) {
        guard cents != currentValueCents else { return }
        // The old value first, at its own date, if nothing has recorded it yet.
        catchUpValueHistory(timeZone: timeZone)
        currentValueCents = cents
        record(cents, on: ExportSchema.day(from: now, timeZone: timeZone), setAt: now)
    }

    /// 016: deletes superseded entries, then adds the current value if the
    /// history doesn't end with it and isn't newer than the item. Writes the
    /// history and nothing else, and a second run adds nothing. **Callers save.**
    func catchUpValueHistory(timeZone: TimeZone = .current) {
        loadRelationships()
        for entry in ValueHistory.superseded(in: valueHistory ?? []) { remove(entry) }

        let recordedAt: Date
        if let last = storedValueEntries.last {
            // An entry newer than the item's last edit is left alone: the
            // item's own change may not have arrived yet, or may have lost to
            // another device's (plan R2).
            guard last.valueCents != currentValueCents, last.setAt <= updatedAt else { return }
            recordedAt = updatedAt
        } else {
            guard currentValueCents != nil else { return }
            // A sale moves `updatedAt`, and the item had its value by then.
            recordedAt = min(updatedAt, soldDate ?? updatedAt)
        }
        record(
            currentValueCents,
            on: ExportSchema.day(from: recordedAt, timeZone: timeZone),
            setAt: recordedAt
        )
    }

    /// 016: loads every relationship, so a `rollback()` after a refused save is
    /// safe. **Call it before the first change to the item, scalars included**,
    /// in any edit that can change its value. A save in between undoes it.
    ///
    /// Without it, SwiftData (seen on iOS 27.0) aborts the process or misreads.
    /// A list first loaded once the item has unsaved changes, and then changed,
    /// aborts inside `rollback()`. After a rollback that undid a change to one
    /// relationship, a list never loaded aborts when it is read, and a single
    /// link never loaded reads as nil.
    func loadRelationships() {
        _ = valueHistory?.count
        _ = photos?.count
        _ = plannedForWishlistItems?.count
        _ = soldTowardWishlistItem
        _ = boughtFromWishlistItem
    }

    /// 016: loads the history entries and photos a delete takes with it. **Call it
    /// just before deleting the item.**
    ///
    /// Without it, a `rollback()` after the delete and before any save stops the
    /// app, on an item with an entry or a photo (seen on iOS 27.0). Reading the
    /// lists isn't enough: one property of each entry and photo has to be read.
    /// `sortOrder` rather than the image, so the image stays on disk.
    func loadForDeletion() {
        for entry in valueHistory ?? [] { _ = entry.setAt }
        for photo in photos ?? [] { _ = photo.sortOrder }
    }

    /// Makes `cents` the value from `day` on, replacing what that day held.
    private func record(_ cents: Int?, on day: String, setAt: Date) {
        let stored = storedValueEntries
        // Never before the last entry, or the history would end on a value the
        // item no longer has (plan R1).
        let day = max(day, stored.last?.day ?? day)
        // No earlier entry and "no value" are the same here.
        let valueBefore = stored.last { $0.day < day }?.valueCents
        let replaced = stored.filter { $0.day == day }
        for entry in replaced { remove(entry) }

        // Back at the value before: the day leaves no mark (plan R3).
        guard cents != valueBefore else { return }
        // At least a second after what it replaces, so it outranks that entry on
        // a device that sees both.
        let earliest = replaced.map { $0.setAt.addingTimeInterval(1) }.max() ?? setAt
        let entry = ValueEntry(valueCents: cents, day: day, setAt: max(setAt, earliest))
        valueHistory = (valueHistory ?? []) + [entry]
    }

    /// Every stored entry, repeats included, oldest first.
    private var storedValueEntries: [ValueEntry] {
        (valueHistory ?? []).sorted { ($0.day, $0.setAt, $0.id) < ($1.day, $1.setAt, $1.id) }
    }

    /// Deleted, not just unlinked: an entry with no item would stay in the store.
    private func remove(_ entry: ValueEntry) {
        valueHistory?.removeAll { $0 === entry }
        entry.modelContext?.delete(entry)
    }

    /// The category path split for display, e.g. `["Photography", "Cameras"]`.
    var categorySegments: [String] {
        categoryPath.split(separator: "/").map(String.init)
    }

    /// 016: an item created with a value starts its history here, whoever creates
    /// it. `valueCountsFrom` is the day that value counts from, today when nil.
    init(
        name: String = "",
        categoryPath: String = "",
        purchasePriceCents: Int = 0,
        purchaseDate: Date = .now,
        currencyCode: String = "USD",
        serialNumber: String? = nil,
        purchaseLocation: String? = nil,
        currentValueCents: Int? = nil,
        desireToKeep: Int = 3,
        condition: Condition = .excellent,
        conditionNotes: String? = nil,
        notes: String? = nil,
        sortOrder: Int = 0,
        photos: [Photo]? = [],
        reverbProductID: Int? = nil,
        year: Int? = nil,
        bought: NewOrUsed? = nil,
        valueCountsFrom: Date? = nil
    ) {
        let now = Date.now
        self.name = name
        self.categoryPath = categoryPath
        self.purchasePriceCents = purchasePriceCents
        self.purchaseDate = purchaseDate
        self.currencyCode = currencyCode
        self.serialNumber = serialNumber
        self.purchaseLocation = purchaseLocation
        self.currentValueCents = currentValueCents
        self.desireToKeep = desireToKeep
        (self.conditionRawValue, self.conditionRefinement) = Self.storage(for: condition)
        self.conditionNotes = conditionNotes
        self.notes = notes
        self.sortOrder = sortOrder
        self.photos = photos
        self.reverbProductID = reverbProductID
        self.year = year
        self.boughtRawValue = bought?.rawValue
        self.createdAt = now
        self.updatedAt = now
        if let currentValueCents {
            self.valueHistory = [ValueEntry(
                valueCents: currentValueCents,
                day: ExportSchema.day(from: valueCountsFrom ?? now),
                setAt: now
            )]
        }
    }
}
