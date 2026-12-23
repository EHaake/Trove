import CoreGraphics
import Foundation
import ImageIO
import SwiftData
import UniformTypeIdentifiers

/// The collection one UI test needs and no device can have yet (spec 003,
/// Decision 9): a Sell Plan whose candidates are one rising, one flat, one
/// neutral and one falling, so the ranking, the arrow and the reason line can
/// be exercised on screen before any real device has accrued a week of market
/// history.
///
/// This is the constitution's sanctioned test-only branch, on the two
/// conditions its 2026-09-06 amendment adds:
///
/// - The in-memory bound is **structural**. `shouldSeed` is gated on the mode
///   of the store the app actually built, not on a second read of
///   `-uiTesting` — so a persistent store refuses the seed even with every
///   flag set, and a test can show it refusing rather than trusting the
///   launch argument to have been read the same way twice.
/// - It takes its **own** argument. `-uiTesting` alone still starts from an
///   empty collection, so every UI test written before this one keeps the
///   starting state it was written against.
///
/// The only thing it can do is add rows to one launch's in-memory stores.
enum UITestSeed {
    /// The second launch argument, spelled exactly once in the project — the
    /// app never names it, it asks `shouldSeed`.
    static let argument = "-seedSellPlan"

    /// Whether this launch should be seeded: the store that was actually
    /// built is the in-memory one, **and** the argument is present.
    static func shouldSeed(mode: StorageMode, arguments: [String]) -> Bool {
        mode == .ephemeral && arguments.contains(argument)
    }

    /// `006`'s own launch argument, spelled exactly once in the project for
    /// the same reason `argument` is — the app asks `shouldSeedSold`, it
    /// never names the flag.
    static let soldArgument = "-seedSold"

    /// Whether this launch should be seeded with the sold collection: the
    /// store that was actually built is the in-memory one, **and** this
    /// seed's own argument is present. Structurally gated on the built store
    /// rather than on a second read of `-uiTesting`, and keyed to its own
    /// argument so `-uiTesting` and `-seedSellPlan` keep the starting states
    /// every UI test before this one was written against (plan Q10).
    static func shouldSeedSold(mode: StorageMode, arguments: [String]) -> Bool {
        mode == .ephemeral && arguments.contains(soldArgument)
    }

    /// One wishlist item and the four owned candidates its Sell Plan offers.
    ///
    /// The person's own values are chosen so the trend order disagrees with
    /// the value order at *both* ends: by value alone the list would read
    /// Blues Junior, Telecaster, NT1-A, Squier, and only the trend key gives
    /// Telecaster, Blues Junior, Squier, NT1-A. A seed the ranking's group key
    /// didn't change would prove nothing about the ranking.
    ///
    /// Every market row is written through `MarketLocalStore.record`, twice
    /// per matched item — the older reading, then the current one — so the
    /// figure, both history points, the stored trend and the match snapshot
    /// are exactly what two refreshes would have left behind, rather than
    /// values asserted into place beside each other.
    static func sellPlan(into context: ModelContext, now: Date) throws {
        let fortnightAgo = now.addingTimeInterval(-14 * 24 * 60 * 60)

        context.insert(WishlistItem(
            name: "Summicron 35mm f/2",
            categoryPath: "Photography/Lenses",
            estimatedCostCents: 240_000
        ))

        // Rising: $1,250 a fortnight ago against $1,400 now, +12 %.
        try seed(
            owned("Telecaster", categoryPath: "Music/Guitars", purchasePriceCents: 90_000, valueCents: 60_000, product: telecaster, into: context),
            product: telecaster,
            medians: [(125_000, fortnightAgo), (140_000, now)],
            in: context
        )
        // Flat: unchanged across the same fortnight.
        try seed(
            owned("Blues Junior", categoryPath: "Music/Amps", purchasePriceCents: 70_000, valueCents: 64_000, product: bluesJunior, into: context),
            product: bluesJunior,
            medians: [(60_000, fortnightAgo), (60_000, now)],
            in: context
        )
        // Neutral: unmatched, so it has no market line at all — the same rank
        // as flat, and nothing to say.
        _ = owned("Squier Classic Vibe", categoryPath: "Music/Guitars", purchasePriceCents: 45_000, valueCents: 38_000, product: nil, into: context)
        // Falling: $200 to $170, −15 %.
        try seed(
            owned("NT1-A", categoryPath: "Music/Microphones", purchasePriceCents: 30_000, valueCents: 40_000, product: nt1a, into: context),
            product: nt1a,
            medians: [(20_000, fortnightAgo), (17_000, now)],
            in: context
        )

        try context.save()
    }

    /// The collection `006`'s Sold-side UI test needs: one owned item, two
    /// sold, and the wanted item one of the two sales was recorded toward.
    ///
    /// The figures the tests read — 2 sold, $1,800 of proceeds, +$200 against
    /// what those two cost, the Telecaster's "Gain $350" above the Blues
    /// Junior's "Loss $150" — fall out of these four numbers rather than being
    /// asserted beside them: the seed's own test reads them back through
    /// `SaleOutcome.totals`, which is the same sum the card and the Sold
    /// side's summary read.
    ///
    /// The two sales are written through `ItemSaleStore.markSold` — the app's
    /// one writer of a sale — so the seed cannot produce a shape the app
    /// itself can't: the plan link, the dropped plan selections and the
    /// cleared market rows are that function's contract, not this one's.
    /// The dates are three and twelve days back, so the Sold side's
    /// most-recent-first order has something to get wrong.
    static func sold(into context: ModelContext, now: Date) throws {
        let day: TimeInterval = 24 * 60 * 60

        // The plan the Telecaster's sale was toward. Same wanted item the
        // Sell Plan seed uses, so the two seeds read as one collection's
        // worth of gear rather than two unrelated fixtures.
        let wanted = WishlistItem(
            name: "Summicron 35mm f/2",
            categoryPath: "Photography/Lenses",
            estimatedCostCents: 240_000
        )
        context.insert(wanted)

        // What is still owned — so the Owned side has a row, the Dashboard
        // has collection figures beside the Sold card, and neither side's
        // empty state is what the test ends up reading.
        let leica = Item(
            name: "Leica M6",
            categoryPath: "Photography/Cameras",
            purchasePriceCents: 220_000,
            currentValueCents: 260_000,
            desireToKeep: 5
        )
        context.insert(leica)

        // Sold at a gain, most recently, toward the plan.
        let telecaster = Item(
            name: "Telecaster",
            categoryPath: "Music/Guitars",
            purchasePriceCents: 90_000,
            desireToKeep: 2,
            sortOrder: 1
        )
        context.insert(telecaster)
        try ItemSaleStore.markSold(
            telecaster,
            sale: Sale(
                date: now - 3 * day,
                priceCents: 125_000,
                location: "eBay",
                note: "Sold with the hard case"
            ),
            toward: wanted,
            at: now,
            in: context
        )

        // Sold at a loss, longer ago, toward no plan — so the Sold side has
        // one of each outcome and an order that isn't the insertion order.
        let bluesJunior = Item(
            name: "Blues Junior",
            categoryPath: "Music/Amps",
            purchasePriceCents: 70_000,
            desireToKeep: 2,
            sortOrder: 2
        )
        context.insert(bluesJunior)
        try ItemSaleStore.markSold(
            bluesJunior,
            sale: Sale(
                date: now - 12 * day,
                priceCents: 55_000,
                location: "Reverb",
                note: nil
            ),
            toward: nil,
            at: now,
            in: context
        )

        try context.save()
    }

    /// `009`'s own launch argument, spelled exactly once in the project for
    /// the same reason the other two are — the app asks `shouldSeedPlans`, it
    /// never names the flag.
    static let plansArgument = "-seedPlans"

    /// Whether this launch should be seeded with the Plans collection: the
    /// store that was actually built is the in-memory one, **and** this
    /// seed's own argument is present. Gated on the built store rather than
    /// on a second read of `-uiTesting`, and keyed to its own argument so
    /// every UI test before this one keeps the starting state it was written
    /// against (plan Q18).
    static func shouldSeedPlans(mode: StorageMode, arguments: [String]) -> Bool {
        mode == .ephemeral && arguments.contains(plansArgument)
    }

    /// The collection `009`'s Plans tab UI tests need (plan §13): every kind
    /// of wanted item the tab has to sort onto a side, or leave off both.
    ///
    /// - **Summicron 35mm f/2**: a plan three days old, the Telecaster set
    ///   aside — Active.
    /// - **Vox AC15**: a plan two days old whose one candidate, the Blues
    ///   Junior, was then sold toward it for more than it costs — Active and
    ///   covered, with the selection emptied by the sale (criterion 2's case).
    /// - **Hasselblad 80mm**: a plan five days old, the NT1-A sold toward it,
    ///   then bought — Completed, and not covered.
    /// - **Rode NT5**: wanted, no plan — on neither side.
    /// - **Nikon FM2**: bought with no plan — on neither side (criterion 3).
    /// - **Fuji X100V**: the Telecaster set aside and never checked — the
    ///   shape only an app from before `009` writes. The launch's carry-over
    ///   makes it a plan, so it is Active by the launch wiring alone.
    ///
    /// Owned: the Telecaster and the Leica M6, which is kept at desire 5 so the
    /// Dashboard has collection figures to draw beside the Plans card.
    ///
    /// Every row goes through the app's own writers — `SellPlanStore.create`,
    /// `ItemSaleStore.markSold`, `WishlistPurchaseStore.markBought` — so the
    /// seed cannot produce a shape the app itself can't, with the one
    /// exception the Fuji row documents. The plan dates are days before
    /// `now`, so none of them coincides with a row's `createdAt`, and the
    /// three Active plans' newest-first order is not their insertion order.
    static func plans(into context: ModelContext, now: Date) throws {
        let day: TimeInterval = 24 * 60 * 60

        // What is owned, or was until it was sold toward a plan.
        let telecaster = Item(
            name: "Telecaster",
            categoryPath: "Music/Guitars",
            purchasePriceCents: 90_000,
            currentValueCents: 60_000,
            desireToKeep: 2,
            sortOrder: 0
        )
        let bluesJunior = Item(
            name: "Blues Junior",
            categoryPath: "Music/Amps",
            purchasePriceCents: 70_000,
            currentValueCents: 64_000,
            desireToKeep: 2,
            sortOrder: 1
        )
        let nt1a = Item(
            name: "NT1-A",
            categoryPath: "Music/Microphones",
            purchasePriceCents: 30_000,
            currentValueCents: 40_000,
            desireToKeep: 2,
            sortOrder: 2
        )
        let leica = Item(
            name: "Leica M6",
            categoryPath: "Photography/Cameras",
            purchasePriceCents: 220_000,
            currentValueCents: 260_000,
            desireToKeep: 5,
            sortOrder: 3
        )
        for item in [telecaster, bluesJunior, nt1a, leica] {
            context.insert(item)
        }

        let summicron = WishlistItem(name: "Summicron 35mm f/2", categoryPath: "Photography/Lenses", estimatedCostCents: 240_000, sortOrder: 0)
        let vox = WishlistItem(name: "Vox AC15", categoryPath: "Music/Amps", estimatedCostCents: 105_000, sortOrder: 1)
        let hasselblad = WishlistItem(name: "Hasselblad 80mm", categoryPath: "Photography/Lenses", estimatedCostCents: 95_000, sortOrder: 2)
        let rode = WishlistItem(name: "Rode NT5", categoryPath: "Music/Microphones", estimatedCostCents: 43_000, sortOrder: 3)
        let nikon = WishlistItem(name: "Nikon FM2", categoryPath: "Photography/Cameras", estimatedCostCents: 38_000, sortOrder: 4)
        let fuji = WishlistItem(name: "Fuji X100V", categoryPath: "Photography/Cameras", estimatedCostCents: 160_000, sortOrder: 5)
        for wanted in [summicron, vox, hasselblad, rode, nikon, fuji] {
            context.insert(wanted)
        }

        // Summicron: a plan with the Telecaster set aside.
        SellPlanStore.create(for: summicron, at: now - 3 * day)
        summicron.plannedSaleItems = [telecaster]

        // Vox: a plan whose one candidate was sold toward it for $1,100
        // against a $1,050 estimate. The sale empties the selection, so the
        // plan has nothing set aside and must still read as a plan.
        SellPlanStore.create(for: vox, at: now - 2 * day)
        vox.plannedSaleItems = [bluesJunior]
        try ItemSaleStore.markSold(
            bluesJunior,
            sale: Sale(date: now - 1 * day, priceCents: 110_000, location: "Reverb", note: nil),
            toward: vox,
            at: now,
            in: context
        )

        // Hasselblad: a plan, $300 sold toward it, then bought — Completed.
        SellPlanStore.create(for: hasselblad, at: now - 5 * day)
        hasselblad.plannedSaleItems = [nt1a]
        try ItemSaleStore.markSold(
            nt1a,
            sale: Sale(date: now - 4 * day, priceCents: 30_000, location: "eBay", note: nil),
            toward: hasselblad,
            at: now,
            in: context
        )
        try WishlistPurchaseStore.markBought(
            hasselblad,
            purchase: Purchase(date: now - 1 * day, priceCents: 92_000, location: nil, condition: .excellent),
            at: now - 1 * day,
            in: context
        )

        // Nikon: bought with no plan, so it is on neither side.
        try WishlistPurchaseStore.markBought(
            nikon,
            purchase: Purchase(date: now - 6 * day, priceCents: 36_000, location: nil, condition: .good),
            at: now - 6 * day,
            in: context
        )

        // Fuji: the one row no writer made. `WishlistItem.init` stamps every
        // row checked, and no writer ever un-stamps one, so the only way to
        // put the legacy shape — a selection with no stored plan, unchecked —
        // in front of the launch's carry-over is to clear the stamp here. It
        // is what an app from before 009 leaves behind, and the one way any
        // automated test can see that the carry-over is actually wired at
        // launch (plan Q18): the row is Active only if it ran.
        fuji.plannedSaleItems = [telecaster]
        fuji.sellPlanCheckedAt = nil

        try context.save()
    }

    /// `021`'s own launch argument, spelled exactly once in the project for
    /// the same reason the others are — the app asks `shouldSeedSharedID`, it
    /// never names the flag.
    static let sharedIDArgument = "-seedSharedID"

    /// Whether this launch should be seeded with the twins collection: the
    /// store that was actually built is the in-memory one, **and** this
    /// seed's own argument is present. Gated on the built store rather than
    /// on a second read of `-uiTesting`, and keyed to its own argument so
    /// every UI test before this one keeps the starting state it was written
    /// against (plan §11).
    static func shouldSeedSharedID(mode: StorageMode, arguments: [String]) -> Bool {
        mode == .ephemeral && arguments.contains(sharedIDArgument)
    }

    /// The collection `021`'s twins UI test needs (plan §11, criterion 42):
    /// rows that share a Trove ID, the shape a synced original and an
    /// import's copy of it leave behind.
    ///
    /// - **Rickenbacker 330** and **Rick 330 Jetglo**: two owned items with
    ///   one `id`. The first is the "synced original" — matched, with the one
    ///   figure row filed under the shared id; the second is the copy, with
    ///   no match of its own. Both sit at desire 2, inside the Sell Plan's
    ///   candidate pool, and their purchase dates differ so the Items list
    ///   has an order to put them in.
    /// - **Mamiya 7 II** and **Mamiya Seven**: two wanted entries with
    ///   another shared `id`, each with a sell plan, so the Plans tab lists
    ///   two rows under one id. The first's plan sets both owned twins aside;
    ///   the second's sets aside a candidate of its own, the **Hasselblad
    ///   500C/M**, and leaves the twins to the first.
    /// - **Leica M6** and **M6 Classic**, sold toward the first wanted twin,
    ///   and **Gibson ES-335** and **ES-335 Dot**, sold toward the second:
    ///   two sold pairs, each sharing an `id` of its own, so the Items Sold
    ///   list holds twins and so does a plan's Sold section. One pair per
    ///   plan because a plan's page is opened by `id` and shows whichever
    ///   wanted twin the fetch returns (`021` plan §1) — either way, the page
    ///   opened has a pair of sold twins to draw.
    ///
    /// Every name differs from every other, so a screen that drew one twin's
    /// row twice — rather than each twin once — reads as a missing name.
    static func sharedID(into context: ModelContext, now: Date) throws {
        let day: TimeInterval = 24 * 60 * 60
        let ownedID = UUID()
        let wantedID = UUID()

        let original = Item(
            name: "Rickenbacker 330",
            categoryPath: "Music/Guitars",
            purchasePriceCents: 180_000,
            purchaseDate: now - 30 * day,
            currentValueCents: 210_000,
            desireToKeep: 2,
            sortOrder: 0,
            reverbProductID: rickenbacker.id
        )
        original.id = ownedID
        let copy = Item(
            name: "Rick 330 Jetglo",
            categoryPath: "Music/Guitars",
            purchasePriceCents: 180_000,
            purchaseDate: now - 10 * day,
            currentValueCents: 205_000,
            desireToKeep: 2,
            sortOrder: 1
        )
        copy.id = ownedID
        context.insert(original)
        context.insert(copy)

        // One figure row, filed under the shared id — the market rows are
        // keyed by the Trove ID, so both twins read it.
        try seed(original, product: rickenbacker, medians: [(200_000, now)], in: context)

        let planned = WishlistItem(name: "Mamiya 7 II", categoryPath: "Photography/Cameras", estimatedCostCents: 320_000, sortOrder: 0)
        planned.id = wantedID
        let other = WishlistItem(name: "Mamiya Seven", categoryPath: "Photography/Cameras", estimatedCostCents: 310_000, sortOrder: 1)
        other.id = wantedID
        context.insert(planned)
        context.insert(other)

        SellPlanStore.create(for: planned, at: now - 2 * day)
        planned.plannedSaleItems = [original, copy]

        let hasselblad = Item(
            name: "Hasselblad 500C/M",
            categoryPath: "Photography/Cameras",
            purchasePriceCents: 150_000,
            purchaseDate: now - 60 * day,
            currentValueCents: 170_000,
            desireToKeep: 2,
            sortOrder: 2
        )
        context.insert(hasselblad)
        SellPlanStore.create(for: other, at: now - 3 * day)
        other.plannedSaleItems = [hasselblad]

        try soldTwins(("Leica M6", 210_000), ("M6 Classic", 195_000), toward: planned, soldDaysAgo: 5, now: now, into: context)
        try soldTwins(("Gibson ES-335", 280_000), ("ES-335 Dot", 265_000), toward: other, soldDaysAgo: 8, now: now, into: context)

        try context.save()
    }

    /// Two sold items sharing one fresh `id`, both sold toward `plan` through
    /// the app's own writer, a day apart.
    private static func soldTwins(
        _ first: (name: String, priceCents: Int),
        _ second: (name: String, priceCents: Int),
        toward plan: WishlistItem,
        soldDaysAgo: Int,
        now: Date,
        into context: ModelContext
    ) throws {
        let day: TimeInterval = 24 * 60 * 60
        let shared = UUID()
        for (offset, twin) in [first, second].enumerated() {
            let item = Item(
                name: twin.name,
                categoryPath: "Photography/Cameras",
                purchasePriceCents: twin.priceCents - 40_000,
                purchaseDate: now - 200 * day,
                currentValueCents: twin.priceCents,
                desireToKeep: 2,
                sortOrder: 3 + offset
            )
            item.id = shared
            context.insert(item)
            let soldOn = now - Double(soldDaysAgo + offset) * day
            try ItemSaleStore.markSold(
                item,
                sale: Sale(date: soldOn, priceCents: twin.priceCents, location: "Reverb", note: nil),
                toward: plan,
                at: soldOn,
                in: context
            )
        }
    }

    /// `021`'s second launch argument, spelled exactly once in the project for
    /// the same reason the others are — the app asks `shouldSeedImport`, it
    /// never names the flag.
    static let importArgument = "-seedImport"

    /// Whether this launch should be seeded with the import collection and its
    /// files: the store that was actually built is the in-memory one, **and**
    /// this seed's own argument is present, for the reasons the seeds above
    /// give (plan §14).
    static func shouldSeedImport(mode: StorageMode, arguments: [String]) -> Bool {
        mode == .ephemeral && arguments.contains(importArgument)
    }

    /// What `021`'s import review UI test needs (plan §14, criterion 48): one
    /// owned item, one wanted entry, and a CSV for each list, handed to its
    /// Import row in place of the file picker, which a UI test can't drive.
    /// Nothing in a file reaches the store until the test taps Import.
    ///
    /// Each file holds, in this order:
    ///
    /// - the seeded row with a new value (the wishlist's, a new cost) and with
    ///   notes, which it had none of — so the review shows an amount changing
    ///   and a field that was empty;
    /// - one new row with a Trove ID of its own, so importing the file a
    ///   second time finds it there and has nothing to do;
    /// - forty rows with neither a name nor a Trove ID, all skipped: enough
    ///   that the last is well below the first screenful.
    ///
    /// And one column Trove doesn't know, so the review has a note to show
    /// below the skipped rows.
    static func importFiles(into context: ModelContext, now: Date) throws -> [ImportTarget: URL] {
        func camera(_ name: String, valueCents: Int, notes: String? = nil) -> Item {
            Item(
                name: name,
                categoryPath: "Photography/Cameras",
                purchasePriceCents: 90_000,
                purchaseDate: now,
                currentValueCents: valueCents,
                notes: notes
            )
        }
        let owned = camera("Rolleiflex 2.8F", valueCents: 120_000)
        context.insert(owned)
        // The edited and new rows are never inserted: they only lend the
        // export its columns.
        let editedCamera = camera(owned.name, valueCents: 145_000, notes: "Serviced in May")
        editedCamera.id = owned.id
        var namelessCamera = ItemExportRecord(item: camera("", valueCents: 50_000), includingPhoto: false)
        namelessCamera.troveID = nil
        let itemsTable = ExportSchema.itemsTable(
            [editedCamera, camera("Minolta CLE", valueCents: 80_000)]
                .map { ItemExportRecord(item: $0, includingPhoto: false) }
                + Array(repeating: namelessCamera, count: 40)
        )

        func amp(_ name: String, costCents: Int, notes: String? = nil) -> WishlistItem {
            let wish = WishlistItem(
                name: name, categoryPath: "Music/Amps", estimatedCostCents: costCents, notes: notes
            )
            wish.createdAt = now
            return wish
        }
        let wanted = amp("Vox AC15", costCents: 105_000)
        context.insert(wanted)
        let editedAmp = amp(wanted.name, costCents: 98_000, notes: "Hand-wired model only")
        editedAmp.id = wanted.id
        var namelessAmp = WishlistExportRecord(item: amp("", costCents: 50_000), includingPhoto: false)
        namelessAmp.troveID = nil
        let wishlistTable = ExportSchema.wishlistTable(
            [editedAmp, amp("Roland JC-120", costCents: 76_000)]
                .map { WishlistExportRecord(item: $0, includingPhoto: false) }
                + Array(repeating: namelessAmp, count: 40)
        )

        try context.save()
        return [
            .items: try importFile(itemsTable, named: "SeededImportItems.csv"),
            .wishlist: try importFile(wishlistTable, named: "SeededImportWishlist.csv"),
        ]
    }

    /// `025`'s own launch argument, spelled exactly once in the project for
    /// the same reason the others are — the app asks `shouldSeedLook`, it
    /// never names the flag.
    static let lookArgument = "-seedLook"

    /// Whether this launch should be seeded with the example collection: the
    /// store that was actually built is the in-memory one, **and** this
    /// seed's own argument is present, for the reasons the seeds above give
    /// (`025` plan §10).
    static func shouldSeedLook(mode: StorageMode, arguments: [String]) -> Bool {
        mode == .ephemeral && arguments.contains(lookArgument)
    }

    /// The longest name in the example collection: 52 characters, which no
    /// phone fits on one line.
    static let lookLongName = "Fender American Vintage II 1975 Telecaster Deluxe HH"

    /// The collection the redesign is looked at and measured against (`025`
    /// plan §10). It holds one of everything a screen has to draw, and it is
    /// the only seed with photos and notes. As the app shows it:
    ///
    /// - **Eight owned**, over all five keep levels and all six conditions:
    ///   the 52-character name, the Olympus un-valued, the Sennheiser worth
    ///   less than it cost, and the Hasselblad with every field filled.
    /// - **Two sold**: the Blues Junior at a gain, toward the Contax, and the
    ///   Canon at a loss, toward nothing.
    /// - **Three wanted**. The Leica M6 has the active plan: three of its five
    ///   candidates are set aside and are worth more than it costs.
    /// - **One completed plan**: the Contax, bought, which is also the eighth
    ///   owned item.
    ///
    /// Nothing is matched on Reverb, so no screen drawn from it has a figure
    /// to refresh. `sellPlan` is the seed with market rows.
    static func look(into context: ModelContext, now: Date) throws {
        let day: TimeInterval = 24 * 60 * 60

        let telecaster = Item(
            name: lookLongName,
            categoryPath: "Music/Guitars/Electric",
            purchasePriceCents: 145_000,
            purchaseDate: now - 420 * day,
            currentValueCents: 165_000,
            desireToKeep: 2,
            condition: .veryGood,
            sortOrder: 0,
            photos: [try photo(.disc, 0.55, 0.30, 0.18)]
        )
        let hasselblad = Item(
            name: "Hasselblad 500C/M",
            categoryPath: "Photography/Cameras/Medium format",
            purchasePriceCents: 295_000,
            purchaseDate: now - 900 * day,
            serialNumber: "UP 1 348 221",
            purchaseLocation: "A camera fair, from its second owner",
            currentValueCents: 385_000,
            desireToKeep: 5,
            condition: .good,
            conditionNotes: "Light brassing on the winding crank and one small mark inside the hood. The mirror and the body shutter are clean, and the light seals were replaced last spring.",
            notes: """
            Came with the 80mm f/2.8, two A12 backs and the waist-level finder. The second back has a sticky counter that reads one frame ahead, so load it a frame late.

            Serviced with a year's guarantee. The lens was cleaned and its slow speeds were set again at the same time. The receipt is in the case.

            Keep the original strap lugs: the replacements are a size too large.
            """,
            sortOrder: 1,
            photos: [
                try photo(.square, 0.20, 0.24, 0.30),
                try photo(.disc, 0.42, 0.46, 0.50, sortOrder: 1),
                try photo(.triangle, 0.62, 0.52, 0.34, sortOrder: 2),
            ],
            year: 1978,
            bought: .used
        )
        let olympus = Item(
            name: "Olympus OM-1",
            categoryPath: "Photography/Cameras",
            purchasePriceCents: 18_000,
            purchaseDate: now - 60 * day,
            desireToKeep: 3,
            condition: .fair,
            sortOrder: 2,
            photos: [try photo(.triangle, 0.36, 0.40, 0.28)]
        )
        let sennheiser = Item(
            name: "Sennheiser HD 800 S",
            categoryPath: "Audio/Headphones",
            purchasePriceCents: 169_900,
            purchaseDate: now - 700 * day,
            currentValueCents: 95_000,
            desireToKeep: 1,
            condition: .excellent,
            sortOrder: 3
        )
        let vox = Item(
            name: "Vox AC15 Custom",
            categoryPath: "Music/Amps",
            purchasePriceCents: 69_900,
            purchaseDate: now - 510 * day,
            currentValueCents: 78_000,
            desireToKeep: 2,
            condition: .broken,
            sortOrder: 4,
            photos: [try photo(.square, 0.48, 0.20, 0.16)]
        )
        let rega = Item(
            name: "Rega Planar 3",
            categoryPath: "Audio/Turntables",
            purchasePriceCents: 90_000,
            purchaseDate: now - 330 * day,
            currentValueCents: 90_000,
            desireToKeep: 3,
            condition: .excellent,
            sortOrder: 5
        )
        let noctilux = Item(
            name: "Leica Noctilux-M 50mm f/0.95 ASPH.",
            categoryPath: "Photography/Lenses",
            purchasePriceCents: 1_090_000,
            purchaseDate: now - 1_200 * day,
            currentValueCents: 1_240_000,
            desireToKeep: 4,
            condition: .new,
            sortOrder: 6,
            photos: [.fetched(
                imageData: try drawing(.disc, 0.16, 0.18, 0.22),
                attribution: StockPhotoAttribution(
                    author: "An Example Photographer",
                    licenseName: "CC BY 4.0",
                    sourceURL: URL(string: "https://commons.wikimedia.org")!
                ),
                sortOrder: 0
            )],
            bought: .new
        )
        for item in [telecaster, hasselblad, olympus, sennheiser, vox, rega, noctilux] {
            context.insert(item)
        }

        let leica = WishlistItem(
            name: "Leica M6",
            categoryPath: "Photography/Cameras",
            estimatedCostCents: 310_000,
            notes: "A 0.72 finder, and a service record if there is one. No engraving.",
            desireToOwn: 3,
            sortOrder: 0,
            photos: [try photo(.square, 0.12, 0.12, 0.14)],
            year: 1986,
            lookingFor: .used
        )
        let nikkor = WishlistItem(
            name: "Nikon NIKKOR Z 70-200mm f/2.8 VR S",
            categoryPath: "Photography/Lenses",
            estimatedCostCents: 229_900,
            desireToOwn: 2,
            sortOrder: 1,
            lookingFor: .new
        )
        let roland = WishlistItem(
            name: "Roland JC-120",
            categoryPath: "Music/Amps",
            estimatedCostCents: 76_000,
            desireToOwn: 1,
            sortOrder: 2
        )
        let contax = WishlistItem(
            name: "Contax T2",
            categoryPath: "Photography/Cameras",
            estimatedCostCents: 120_000,
            desireToOwn: 3,
            sortOrder: 3,
            photos: [try photo(.disc, 0.58, 0.54, 0.44)]
        )
        for wanted in [leica, nikkor, roland, contax] {
            // Before either plan, which can't be older than its entry.
            wanted.createdAt = now - 50 * day
            context.insert(wanted)
        }

        // Active: $1,650, $780 and $900 set aside against $3,100.
        SellPlanStore.create(for: leica, at: now - 9 * day)
        leica.plannedSaleItems = [telecaster, vox, rega]

        // Completed: one sale toward it, then bought.
        SellPlanStore.create(for: contax, at: now - 40 * day)
        try sell(
            Item(
                name: "Fender Blues Junior IV",
                categoryPath: "Music/Amps",
                purchasePriceCents: 45_000,
                purchaseDate: now - 640 * day,
                desireToKeep: 2,
                sortOrder: 7
            ),
            for: Sale(date: now - 30 * day, priceCents: 60_000, location: "Reverb", note: "Sold with the cover and the footswitch."),
            toward: contax, now: now, into: context
        )
        try WishlistPurchaseStore.markBought(
            contax,
            purchase: Purchase(date: now - 20 * day, priceCents: 115_000, location: "A friend", condition: .excellent, bought: .used),
            at: now - 20 * day,
            in: context
        )
        try sell(
            Item(
                name: "Canon EOS R6",
                categoryPath: "Photography/Cameras",
                purchasePriceCents: 249_900,
                purchaseDate: now - 800 * day,
                desireToKeep: 1,
                sortOrder: 8,
                photos: [try photo(.square, 0.26, 0.26, 0.28)]
            ),
            for: Sale(date: now - 75 * day, priceCents: 145_000, location: "eBay", note: nil),
            toward: nil, now: now, into: context
        )

        try context.save()
    }

    // MARK: - Private

    /// Inserts an item and sells it through the app's own writer.
    private static func sell(
        _ item: Item, for sale: Sale, toward plan: WishlistItem?, now: Date, into context: ModelContext
    ) throws {
        context.insert(item)
        try ItemSaleStore.markSold(item, sale: sale, toward: plan, at: now, in: context)
    }

    private enum Shape { case disc, square, triangle }

    /// One of the person's own photos: a plain shape on a plain ground, in the
    /// one color given.
    private static func photo(
        _ shape: Shape, _ red: CGFloat, _ green: CGFloat, _ blue: CGFloat, sortOrder: Int = 0
    ) throws -> Photo {
        Photo(imageData: try drawing(shape, red, green, blue), sortOrder: sortOrder)
    }

    /// The PNG behind an example photo, drawn here so that the app ships no
    /// picture only a test launch uses.
    private static func drawing(_ shape: Shape, _ red: CGFloat, _ green: CGFloat, _ blue: CGFloat) throws -> Data {
        let size = CGSize(width: 800, height: 600)
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(
                  data: nil, width: Int(size.width), height: Int(size.height),
                  bitsPerComponent: 8, bytesPerRow: 0, space: space,
                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              )
        else { throw DrawingFailure() }

        context.setFillColor(red: 0.86, green: 0.84, blue: 0.80, alpha: 1)
        context.fill(CGRect(origin: .zero, size: size))
        context.setFillColor(red: red, green: green, blue: blue, alpha: 1)
        let bounds = CGRect(x: 220, y: 120, width: 360, height: 360)
        switch shape {
        case .disc: context.fillEllipse(in: bounds)
        case .square: context.fill(bounds)
        case .triangle:
            context.addLines(between: [
                CGPoint(x: bounds.minX, y: bounds.minY),
                CGPoint(x: bounds.maxX, y: bounds.minY),
                CGPoint(x: bounds.midX, y: bounds.maxY),
            ])
            context.fillPath()
        }

        let data = NSMutableData()
        guard let image = context.makeImage(),
              let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil)
        else { throw DrawingFailure() }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else { throw DrawingFailure() }
        return data as Data
    }

    private struct DrawingFailure: Error {}

    /// `table` as a CSV in the temporary directory, with a last column of the
    /// person's own that Trove doesn't know.
    private static func importFile(_ table: CSVTable, named fileName: String) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appending(path: fileName)
        let shelved = CSVTable(headers: table.headers + ["Shelf"], rows: table.rows.map { $0 + ["B2"] })
        try Data(CSVWriter.write(shelved).utf8).write(to: url, options: .atomic)
        return url
    }

    private static func owned(
        _ name: String,
        categoryPath: String,
        purchasePriceCents: Int,
        valueCents: Int,
        product: MarketProduct?,
        into context: ModelContext
    ) -> Item {
        let item = Item(
            name: name,
            categoryPath: categoryPath,
            purchasePriceCents: purchasePriceCents,
            currentValueCents: valueCents,
            // "Would let it go" — inside the candidate pool, and the same for
            // all four, so the trend is what decides between them.
            desireToKeep: 2,
            reverbProductID: product?.id
        )
        context.insert(item)
        return item
    }

    /// The readings in order, each through the writer a refresh uses.
    private static func seed(
        _ item: Item,
        product: MarketProduct,
        medians: [(cents: Int, fetchedAt: Date)],
        in context: ModelContext
    ) throws {
        for median in medians {
            let reading = MarketReading.figure(MarketFigure(
                medianCents: median.cents,
                lowCents: median.cents * 4 / 5,
                highCents: median.cents * 6 / 5,
                p10Cents: median.cents * 9 / 10,
                p90Cents: median.cents * 11 / 10,
                count: 12,
                fetchedAt: median.fetchedAt,
                isTruncated: false,
                yearScope: .any
            ))
            try MarketLocalStore.record(reading, product: product, for: MarketSubjectKey(subjectID: item.id, kind: .owned), in: context)
        }
    }

    private static let telecaster = product(
        id: 126_161,
        slug: "fender-american-professional-ii-telecaster",
        title: "Fender American Professional II Telecaster",
        usedLowCents: 100_000
    )

    private static let bluesJunior = product(
        id: 61_927,
        slug: "fender-blues-junior-iv",
        title: "Fender Blues Junior IV",
        usedLowCents: 45_000
    )

    private static let nt1a = product(
        id: 40_318,
        slug: "rode-nt1-a",
        title: "Rode NT1-A",
        usedLowCents: 12_000
    )

    private static let rickenbacker = product(
        id: 77_412,
        slug: "rickenbacker-330-jetglo",
        title: "Rickenbacker 330 Jetglo",
        usedLowCents: 160_000
    )

    private static func product(id: Int, slug: String, title: String, usedLowCents: Int) -> MarketProduct {
        MarketProduct(
            id: id, slug: slug, title: title,
            usedLowCents: usedLowCents, usedTotal: 24,
            listingsURL: URL(string: "https://api.reverb.com/api/listings/all?cp_ids%5B%5D=\(id)")!
        )
    }
}
