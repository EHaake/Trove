# Store fixtures

`pre-016.store` is a collection written by the app's code as it stood before
`016` gave items a value history, and `pre-016-items.csv` is the items export
of the same rows. They are the evidence that an earlier Trove's collection
still opens and exports the same, so they must never be edited or regenerated:
the code that wrote them is gone from the tree. A later schema gets its own
fixture beside them.

Recorded 2026-12-22 at commit `b878e95943796ddfb0cdc91fcdc8242c89a0055b`, on an
iOS 27.0 simulator reporting no iCloud identity, by the temporary test at the
end of this note. The test was then deleted. CloudKit had not set up its own
`ANSCK…` tables in the file, which a synced device's store would have. The write-ahead log was folded in with
`sqlite3 default.store "PRAGMA wal_checkpoint(TRUNCATE)"`, so the one file is
the whole store. Copy it to a scratch folder before opening it.

Every row is invented. Every date set on a row is noon UTC. The ids below are
the last digits of `016F0000-0000-4000-8000-000000000000`.

## Items (9)

| Id | Name | Value (cents) | Paid (cents) | Purchased | Created | Last edit (`updatedAt`) | Sold | Sale (cents) |
|---|---|---|---|---|---|---|---|---|
| 1 | Fixture Rangefinder | 135100 | 120000 | 2025-01-06 | 2025-02-03 | 2026-03-02 | | |
| 2 | Fixture Offset Guitar | 74250 | 90000 | 2025-01-07 | 2025-02-04 | 2026-03-05 | | |
| 3 | Fixture Practice Amp | none | 21000 | 2025-01-08 | 2025-02-05 | 2026-03-08 | | |
| 4 | Fixture Portrait Lens | 58300 | 64000 | 2025-01-09 | 2025-02-06 | 2026-04-14 | 2026-03-11 | 56000 |
| 5 | Fixture Open Headphones | 39500 | 48000 | 2025-01-10 | 2025-02-07 | 2026-03-14 | 2026-05-19 | 41000 |
| 6 | Fixture Twin Pedal A | 12800 | 15000 | 2025-01-13 | 2025-02-10 | 2026-03-17 | | |
| 6 | Fixture Twin Pedal B | 17300 | 16000 | 2025-01-14 | 2025-02-11 | 2026-03-20 | | |
| 8 | Fixture Turntable | 81500 | 70000 | 2025-01-15 | 2025-02-12 | 2026-03-23 | | |
| 9 | Fixture Tube Preamp | 96500 | 96500 | 2026-03-25 | 2026-03-27 | 2026-03-30 | | |

- 4 was sold before its last edit, 5 after it.
- The two pedals share id 6 on purpose; there is no id 7.
- 8 has one photo (id 801), an 82-byte PNG held in the file itself.
- 9 was bought from the wanted entry 901.

The CSV lists the owned items in Custom order, then the sold ones latest sale
first, as the app's full export does, with its days in UTC.

## Wishlist entries (2)

| Id | Name | Estimated (cents) | Created | Plan checked | Bought |
|---|---|---|---|---|---|
| 901 | Fixture Tube Preamp | 100000 | 2025-02-13 | 2025-02-14 | 2026-03-26 |
| 902 | Fixture Wide Lens | 142500 | 2025-02-17 | 2025-02-18 | still wanted |

## The test that recorded them

```swift
import Foundation
import SwiftData
import Testing
@testable import Trove

/// Temporary: records `pre-016.store` and `pre-016-items.csv` with the code
/// as it stood before `016` changed the models, then is deleted.
@Suite("Record the pre-016 store")
struct RecordPre016StoreTests {
    private func noon(_ day: String) throws -> Date {
        try #require(ISO8601DateFormatter().date(from: "\(day)T12:00:00Z"))
    }

    private func fixedID(_ suffix: Int) throws -> UUID {
        try #require(UUID(uuidString: "016F0000-0000-4000-8000-" + String(format: "%012d", suffix)))
    }

    @Test func record() throws {
        // With no iCloud account the .cloudKit configuration has nobody to
        // sync as, so nothing leaves the simulator.
        try #require(FileManager.default.ubiquityIdentityToken == nil)

        let directory = URL.temporaryDirectory.appending(path: "pre-016-recording", directoryHint: .isDirectory)
        try? FileManager.default.removeItem(at: directory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        let container = try TroveStore.buildContainer(TroveStore.configurations(for: .cloudKit, directory: directory))
        let context = ModelContext(container)

        // 1 and 2: owned, with values.
        let camera = Item(
            name: "Fixture Rangefinder", categoryPath: "Photography/Cameras",
            purchasePriceCents: 1_200_00, purchaseDate: try noon("2025-01-06"),
            serialNumber: "FX-0001", purchaseLocation: "Example Camera Shop",
            currentValueCents: 1_351_00, desireToKeep: 5, condition: .veryGood,
            conditionNotes: "Light wear on the base plate", notes: "Invented row, with a comma",
            sortOrder: 0, year: 1998, bought: .used
        )
        camera.id = try fixedID(1)
        camera.createdAt = try noon("2025-02-03")
        camera.updatedAt = try noon("2026-03-02")
        context.insert(camera)

        let guitar = Item(
            name: "Fixture Offset Guitar", categoryPath: "Music/Guitars",
            purchasePriceCents: 900_00, purchaseDate: try noon("2025-01-07"),
            currentValueCents: 742_50, desireToKeep: 2, condition: .good,
            sortOrder: 1, reverbProductID: 160_016, year: 2011, bought: .new
        )
        guitar.id = try fixedID(2)
        guitar.createdAt = try noon("2025-02-04")
        guitar.updatedAt = try noon("2026-03-05")
        context.insert(guitar)

        // 3: owned, no value.
        let amp = Item(
            name: "Fixture Practice Amp", categoryPath: "Music/Amps",
            purchasePriceCents: 210_00, purchaseDate: try noon("2025-01-08"),
            desireToKeep: 1, condition: .fair, sortOrder: 2
        )
        amp.id = try fixedID(3)
        amp.createdAt = try noon("2025-02-05")
        amp.updatedAt = try noon("2026-03-08")
        context.insert(amp)

        // 4: sold before its last edit.
        let lens = Item(
            name: "Fixture Portrait Lens", categoryPath: "Photography/Lenses",
            purchasePriceCents: 640_00, purchaseDate: try noon("2025-01-09"),
            currentValueCents: 583_00, condition: .excellent, sortOrder: 3
        )
        lens.id = try fixedID(4)
        lens.createdAt = try noon("2025-02-06")
        context.insert(lens)
        try ItemSaleStore.markSold(
            lens,
            sale: Sale(date: try noon("2026-03-11"), priceCents: 560_00, location: "Example Market", note: "Invented sale"),
            toward: nil, at: try noon("2026-04-14"), in: context
        )

        // 5: sold after its last edit.
        let headphones = Item(
            name: "Fixture Open Headphones", categoryPath: "Audio/Headphones",
            purchasePriceCents: 480_00, purchaseDate: try noon("2025-01-10"),
            currentValueCents: 395_00, condition: .new, sortOrder: 4
        )
        headphones.id = try fixedID(5)
        headphones.createdAt = try noon("2025-02-07")
        context.insert(headphones)
        try ItemSaleStore.markSold(
            headphones,
            sale: Sale(date: try noon("2026-05-19"), priceCents: 410_00),
            toward: nil, at: try noon("2026-03-14"), in: context
        )

        // 6 and 7: two items sharing one id, with different values.
        let firstTwin = Item(
            name: "Fixture Twin Pedal A", categoryPath: "Music/Pedals",
            purchasePriceCents: 150_00, purchaseDate: try noon("2025-01-13"),
            currentValueCents: 128_00, sortOrder: 5
        )
        firstTwin.id = try fixedID(6)
        firstTwin.createdAt = try noon("2025-02-10")
        firstTwin.updatedAt = try noon("2026-03-17")
        context.insert(firstTwin)

        let secondTwin = Item(
            name: "Fixture Twin Pedal B", categoryPath: "Music/Pedals",
            purchasePriceCents: 160_00, purchaseDate: try noon("2025-01-14"),
            currentValueCents: 173_00, sortOrder: 6
        )
        secondTwin.id = try fixedID(6)
        secondTwin.createdAt = try noon("2025-02-11")
        secondTwin.updatedAt = try noon("2026-03-20")
        context.insert(secondTwin)

        // 8: one small photo, an 8 by 8 checkerboard PNG.
        let turntable = Item(
            name: "Fixture Turntable", categoryPath: "Audio/Turntables",
            purchasePriceCents: 700_00, purchaseDate: try noon("2025-01-15"),
            currentValueCents: 815_00, desireToKeep: 4, sortOrder: 7
        )
        turntable.id = try fixedID(8)
        turntable.createdAt = try noon("2025-02-12")
        turntable.updatedAt = try noon("2026-03-23")
        context.insert(turntable)
        let png = try #require(Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAAgAAAAICAIAAABLbSncAAAAGUlEQVR42mNQU5Lb0BuOSTJgFQWSDINSBwDDUD9BNaC3jAAAAABJRU5ErkJggg=="))
        let photo = Photo(imageData: png)
        photo.id = try fixedID(801)
        photo.item = turntable
        context.insert(photo)

        // 9: bought from a wanted entry.
        let boughtEntry = WishlistItem(
            name: "Fixture Tube Preamp", categoryPath: "Audio/Preamps",
            estimatedCostCents: 1_000_00, notes: "Invented wish", desireToOwn: 3, sortOrder: 0
        )
        boughtEntry.id = try fixedID(901)
        boughtEntry.createdAt = try noon("2025-02-13")
        boughtEntry.sellPlanCheckedAt = try noon("2025-02-14")
        context.insert(boughtEntry)
        let preamp = try WishlistPurchaseStore.markBought(
            boughtEntry,
            purchase: Purchase(
                date: try noon("2026-03-25"), priceCents: 965_00,
                location: "Example Hi-Fi", condition: .excellent, bought: .used
            ),
            at: try noon("2026-03-26"), in: context
        )
        preamp.id = try fixedID(9)
        preamp.createdAt = try noon("2026-03-27")
        preamp.updatedAt = try noon("2026-03-30")

        // An entry still wanted.
        let wanted = WishlistItem(
            name: "Fixture Wide Lens", categoryPath: "Photography/Lenses",
            estimatedCostCents: 1_425_00, desireToOwn: 1, sortOrder: 1, lookingFor: .used
        )
        wanted.id = try fixedID(902)
        wanted.createdAt = try noon("2025-02-17")
        wanted.sellPlanCheckedAt = try noon("2025-02-18")
        context.insert(wanted)

        try context.save()

        // The order the app's own full export uses: owned, then sold.
        let items = try ModelContext(container).fetch(FetchDescriptor<Item>())
        #expect(items.count == 9)
        let owned = items.filter { !$0.isSold }.sorted(by: ManualOrderHelper.areInCustomOrder)
        let sold = items.filter(\.isSold).sorted(by: ItemListViewModel.areInSoldOrder)
        let table = ExportSchema.itemsTable(
            (owned + sold).map { ItemExportRecord(item: $0) },
            timeZone: try #require(TimeZone(identifier: "UTC"))
        )
        try Data(CSVWriter.write(table).utf8).write(to: directory.appending(path: "pre-016-items.csv"))
    }
}
```
