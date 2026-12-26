import CoreGraphics
import Foundation
import ImageIO
import SwiftData
import UniformTypeIdentifiers

/// The example collection the Collection tab is looked at and measured with:
/// ninety pieces in seven categories, bought over nine years and valued several
/// times since, twelve sold, five wishes and three plans. The products are real;
/// every date, price, serial and note is invented.
///
/// Written through the app's own writers, so it holds nothing the app couldn't.
extension UITestSeed {
    static func collection(into context: ModelContext, now: Date) throws {
        try writeCollection(into: context, now: now)
        try context.save()
    }

    /// The same collection with renamed copies of its pieces, sold ones too, up
    /// to five hundred owned. Sixty of the copies have a photo as large as a
    /// phone's.
    static func largeCollection(into context: ModelContext, now: Date) throws {
        try writeCollection(into: context, now: now)

        let photos = try UITestSeedPicture.allCases.map { try $0.largeData() }
        var owned = ownedCount
        var photoCount = 0
        var index = 0
        while owned < 500 {
            defer { index += 1 }
            let (round, position) = index.quotientAndRemainder(dividingBy: examples.count)
            let example = examples[position]
            let copy = write(
                example, named: "\(example.name) (\(round + 2))",
                position: examples.count + 1 + index, into: context, now: now)
            if let sold = example.sold {
                try sell(copy, sold, toward: nil, in: context, now: now)
                continue
            }
            owned += 1
            if owned.isMultiple(of: 6), photoCount < 60 {
                copy.photos = [Photo(imageData: photos[photoCount % photos.count])]
                photoCount += 1
            }
        }
        try context.save()
    }

    // MARK: - Writing it

    /// Every owned example, and the one bought from a wish.
    private static let ownedCount = examples.count { $0.sold == nil } + 1

    private static func writeCollection(into context: ModelContext, now: Date) throws {
        var items: [String: Item] = [:]
        for (position, example) in examples.enumerated() {
            let item = write(example, named: example.name, position: position, into: context, now: now)
            item.photos = try example.photos.enumerated().map { try photo($1, sortOrder: $0) }
            items[example.name] = item
        }

        var wishes: [String: WishlistItem] = [:]
        for (position, example) in wishExamples.enumerated() {
            let wish = WishlistItem(
                name: example.name, categoryPath: example.path, estimatedCostCents: example.cost * 100,
                notes: example.notes, desireToOwn: example.howSoon, sortOrder: position,
                lookingFor: example.lookingFor)
            wish.createdAt = daysAgo(example.added, now)
            context.insert(wish)
            if let plan = example.plan {
                SellPlanStore.create(for: wish, at: daysAgo(plan.started, now))
                wish.plannedSaleItems = plan.setAside.compactMap { items[$0] }
            }
            wishes[example.name] = wish
        }

        for example in examples {
            guard let item = items[example.name], let sold = example.sold else { continue }
            try sell(item, sold, toward: sold.toward.flatMap { wishes[$0] }, in: context, now: now)
        }

        // The completed plan: two sales toward it, then bought.
        if let wish = wishes[harbeth] {
            let boughtOn = daysAgo(296, now)
            let item = try WishlistPurchaseStore.markBought(
                wish,
                purchase: Purchase(
                    date: boughtOn, priceCents: 185_000, location: "A local dealer",
                    condition: .excellent, bought: .new),
                at: boughtOn, in: context)
            item.desireToKeep = 4
            item.createdAt = boughtOn
            item.setCurrentValue(172_500, at: daysAgo(55, now))
            item.updatedAt = daysAgo(55, now)
        }
    }

    private static func write(
        _ example: Example, named name: String, position: Int, into context: ModelContext, now: Date
    ) -> Item {
        let item = Item(
            name: name,
            categoryPath: example.path,
            purchasePriceCents: example.paid * 100,
            purchaseDate: daysAgo(example.bought, now),
            serialNumber: example.serial,
            purchaseLocation: example.from,
            desireToKeep: example.keep,
            condition: example.condition,
            notes: example.notes,
            sortOrder: position,
            year: example.year,
            bought: example.newOrUsed)
        item.createdAt = item.purchaseDate
        item.updatedAt = item.purchaseDate
        context.insert(item)
        for (days, dollars) in example.values {
            let setAt = daysAgo(days, now)
            item.setCurrentValue(dollars.map { $0 * 100 }, at: setAt)
            item.updatedAt = setAt
        }
        return item
    }

    private static func sell(
        _ item: Item, _ sold: SoldFor, toward plan: WishlistItem?, in context: ModelContext, now: Date
    ) throws {
        let date = daysAgo(sold.on, now)
        try ItemSaleStore.markSold(
            item,
            sale: Sale(date: date, priceCents: sold.price * 100, location: sold.place, note: sold.note),
            toward: plan, at: date, in: context)
    }

    private static func daysAgo(_ days: Int, _ now: Date) -> Date {
        now.addingTimeInterval(-Double(days) * 24 * 60 * 60)
    }

    // MARK: - The tables

    /// A piece. Days are counted back from the launch, and money is in dollars.
    private struct Example {
        let name: String
        let path: String
        let keep: Int
        let condition: Condition
        let bought: Int
        let paid: Int
        /// The days each value was set on, oldest first; nil where it was cleared.
        let values: [(Int, Int?)]
        let year: Int?
        let serial: String?
        let from: String?
        let newOrUsed: NewOrUsed?
        let photos: [UITestSeedPicture]
        let notes: String?
        let sold: SoldFor?

        init(
            _ name: String, _ path: String, keep: Int, _ condition: Condition, bought: Int, paid: Int,
            values: [(Int, Int?)] = [], year: Int? = nil, serial: String? = nil, from: String? = nil,
            newOrUsed: NewOrUsed? = nil, photos: [UITestSeedPicture] = [], sold: SoldFor? = nil,
            notes: String? = nil
        ) {
            self.name = name
            self.path = path
            self.keep = keep
            self.condition = condition
            self.bought = bought
            self.paid = paid
            self.values = values
            self.year = year
            self.serial = serial
            self.from = from
            self.newOrUsed = newOrUsed
            self.photos = photos
            self.notes = notes
            self.sold = sold
        }
    }

    private struct SoldFor {
        let on: Int
        let price: Int
        let place: String
        /// The wish whose plan it was sold for.
        let toward: String?
        let note: String?

        init(_ on: Int, _ price: Int, _ place: String, toward: String? = nil, note: String? = nil) {
            self.on = on
            self.price = price
            self.place = place
            self.toward = toward
            self.note = note
        }
    }

    private struct WishExample {
        let name: String
        let path: String
        let cost: Int
        let howSoon: Int
        let added: Int
        var lookingFor: NewOrUsed?
        var notes: String?
        var plan: (started: Int, setAside: [String])?
    }

    private static let harbeth = "Harbeth P3ESR XD"
    private static let summilux = "Leica Summilux-M 35mm f/1.4 ASPH."

    private static let wishExamples = [
        WishExample(
            name: summilux, path: "Photo/Lenses/Leica M", cost: 4_900, howSoon: 3, added: 130,
            lookingFor: .used, notes: "The version with the close focus. Black, with its box if there is one.",
            plan: (started: 46, setAside: ["Sony FE 135mm f/1.8 GM", "Profoto B10 flash"])),
        WishExample(
            name: "Moog Subsequent 37", path: "Instruments/Keyboards", cost: 1_350, howSoon: 3, added: 75,
            lookingFor: .used,
            plan: (started: 19, setAside: ["Strymon BigSky", "Marshall SV20H Studio Vintage"])),
        WishExample(name: "HiFiMan Susvara", path: "Audio/Headphones", cost: 3_600, howSoon: 2, added: 210, lookingFor: .used),
        WishExample(name: "Coles 4038", path: "Microphones/Ribbon", cost: 1_250, howSoon: 2, added: 58),
        WishExample(
            name: "Hasselblad 907X & CFV 100C", path: "Photo/Cameras", cost: 8_200, howSoon: 1, added: 400,
            notes: "The back fits the 500C/M."),
        WishExample(
            name: harbeth, path: "Audio/Speakers", cost: 1_990, howSoon: 3, added: 420,
            plan: (started: 361, setAside: [])),
    ]

    /// By category, so the lines stay short. The sold ones are together at the end.
    private static let examples: [Example] =
        photoPieces + audioPieces + instrumentsPieces + microphonesPieces
        + displaysPieces + pcComponentsPieces + computersPieces + soldPieces

    private static let photoPieces: [Example] = [
        Example("Leica M6", "Photo/Cameras", keep: 5, .veryGood, bought: 3_390, paid: 1_750,
                values: [(3_390, 1_750), (2_543, 2_125), (2_112, 2_425), (1_516, 2_650), (880, 2_825), (34, 3_150)],
                year: 1985, serial: "1679304", from: "A camera fair", newOrUsed: .used,
                photos: [.rangefinder],
                notes: "Meter reads a third of a stop low. Shutter serviced in Portland."),
        Example("Olympus OM-1", "Photo/Cameras", keep: 3, .fair, bought: 3_260, paid: 95,
                values: [(2_621, 115), (1_605, 135), (410, 165)],
                year: 1974, from: "A neighbor", newOrUsed: .used),
        Example("Hasselblad 500C/M", "Photo/Cameras", keep: 5, .good, bought: 3_105, paid: 1_150,
                values: [(3_105, 1_150), (2_297, 1_500), (1_520, 1_700), (1_002, 1_775), (34, 1_975)],
                year: 1978, serial: "UP 1348221", from: "KEH", newOrUsed: .used,
                photos: [.boxCamera, .boxCameraCloser, .boxCameraOtherLight],
                notes: "With the 80mm, two A12 backs and the waist-level finder. The second back reads one frame ahead."),
        Example("Nikon F3 HP", "Photo/Cameras", keep: 4, .veryGood, bought: 2_990, paid: 240,
                values: [(2_990, 240), (1_977, 325), (1_234, 375), (120, 430)],
                year: 1986, serial: "1812467", from: "eBay", newOrUsed: .used),
        Example("Contax T2", "Photo/Cameras", keep: 2, .excellent, bought: 2_870, paid: 620,
                values: [(2_614, 670), (2_093, 780), (1_382, 930), (705, 970), (61, 1_075)],
                serial: "094417", newOrUsed: .used),
        Example("Fujifilm X100V", "Photo/Cameras", keep: 3, .excellent, bought: 2_478, paid: 1_399,
                values: [(2_478, 1_399), (1_585, 1_550), (846, 1_500), (90, 1_180)],
                serial: "0B731952", from: "B&H", newOrUsed: .new),
        Example("Mamiya 7 II", "Photo/Cameras", keep: 4, .excellent, bought: 2_410, paid: 2_300,
                values: [(2_410, 2_300), (1_820, 3_075), (1_117, 3_575), (596, 4_075), (34, 4_300)],
                serial: "2025831", from: "A shop in Osaka", newOrUsed: .used),
        Example("Leica M11", "Photo/Cameras", keep: 4, .excellent, bought: 1_702, paid: 8_995,
                values: [(1_702, 8_995), (1_223, 7_850), (922, 7_875), (530, 7_800), (12, 7_400)],
                serial: "5561208", from: "Leica Store", newOrUsed: .new),
        Example("Sony A7R V", "Photo/Cameras", keep: 4, .excellent, bought: 1_381, paid: 3_898,
                values: [(1_381, 3_898), (1_119, 3_275), (717, 3_050), (331, 2_850), (12, 2_675)],
                serial: "4418067", from: "B&H", newOrUsed: .new),
        Example("Nikon Zf", "Photo/Cameras", keep: 3, .new, bought: 1_012, paid: 1_997,
                values: [(1_012, 1_997), (619, 1_650), (395, 1_575), (75, 1_560)],
                serial: "6022913", newOrUsed: .new),
        Example("Rolleiflex 2.8F", "Photo/Cameras", keep: 4, .good, bought: 204, paid: 1_250,
                values: [(204, 1_250), (34, 1_480)],
                year: 1962, serial: "2449716", from: "An estate sale", newOrUsed: .used),
        Example("Ricoh GR IV", "Photo/Cameras", keep: 3, .excellent, bought: 151, paid: 1_497,
                values: [(151, 1_497), (28, 1_420)],
                newOrUsed: .new),
        Example("Leica Summicron-M 35mm f/2 ASPH.", "Photo/Lenses/Leica M", keep: 5, .excellent, bought: 3_310, paid: 2_050,
                values: [(3_156, 2_200), (2_319, 2_450), (1_682, 2_575), (643, 2_800), (34, 2_900)],
                serial: "3987142", newOrUsed: .used),
        Example("Carl Zeiss Planar T* 50mm f/2 ZM", "Photo/Lenses/Leica M", keep: 3, .veryGood, bought: 2_790, paid: 640,
                values: [(2_272, 660), (1_206, 720), (240, 715)],
                newOrUsed: .used),
        Example("Leica Noctilux-M 50mm f/0.95 ASPH.", "Photo/Lenses/Leica M", keep: 5, .excellent, bought: 2_251, paid: 8_200,
                values: [(2_047, 8_150), (1_429, 9_200), (1_116, 9_700), (557, 10_350), (34, 10_400)],
                serial: "4310556", from: "Leica Store", newOrUsed: .used,
                photos: [.lens]),
        Example("Voigtländer Nokton 40mm f/1.4", "Photo/Lenses/Leica M", keep: 3, .excellent, bought: 26, paid: 380,
                values: [(26, 380), (4, 395)],
                from: "A forum", newOrUsed: .used),
        Example("Nikon Nikkor 105mm f/2.5 AI-S", "Photo/Lenses", keep: 4, .veryGood, bought: 2_960, paid: 140,
                values: [(2_960, 140), (1_751, 175), (330, 195)],
                from: "eBay", newOrUsed: .used),
        Example("Mamiya N 43mm f/4.5 L", "Photo/Lenses", keep: 3, .excellent, bought: 2_190, paid: 1_250,
                values: [(2_190, 1_250), (1_508, 1_525), (843, 1_625), (61, 1_790)],
                newOrUsed: .used),
        Example("Sigma 35mm f/1.4 DG DN Art", "photo/lenses/sony e", keep: 2, .excellent, bought: 1_502, paid: 899,
                values: [(1_232, 780), (854, 670), (558, 630), (90, 610)],
                newOrUsed: .new),
        Example("Sony FE 24-70mm f/2.8 GM II", "Photo/Lenses/Sony E", keep: 4, .excellent, bought: 1_366, paid: 2_298,
                values: [(1_175, 2_175), (952, 1_900), (622, 1_775), (342, 1_800), (12, 1_720)],
                serial: "1840375", from: "B&H", newOrUsed: .new),
        Example("Sony FE 70-200mm f/2.8 GM OSS II", "Photo/Lenses/Sony E", keep: 3, .excellent, bought: 1_290, paid: 2_798,
                values: [(1_290, 2_798), (778, 2_300), (467, 2_125), (12, 2_075)],
                serial: "1922640", newOrUsed: .new),
        Example("Sony FE 135mm f/1.8 GM", "Photo/Lenses/Sony E", keep: 2, .excellent, bought: 1_212, paid: 1_650,
                values: [(987, 1_625), (691, 1_425), (376, 1_400), (45, 1_390)],
                from: "MPB", newOrUsed: .used),
        Example("Sony FE 20mm f/1.8 G", "Photo/Lenses/Sony E", keep: 3, .veryGood, bought: 902, paid: 898,
                values: [(686, 760), (332, 720), (45, 680)],
                newOrUsed: .new),
        Example("Nikon Nikkor Z 85mm f/1.8 S", "Photo/Lenses/Nikon Z", keep: 3, .excellent, bought: 641, paid: 640,
                values: [(641, 640), (320, 550), (75, 535)],
                from: "MPB", newOrUsed: .used),
        Example("Billingham Hadley Pro bag", "Photo/Accessories", keep: 4, .veryGood, bought: 2_702, paid: 265,
                values: [(2_702, 265), (480, 180)],
                newOrUsed: .new),
        Example("Gitzo GT2545T Traveler tripod", "Photo/Accessories", keep: 4, .good, bought: 2_052, paid: 780,
                values: [(2_052, 780), (912, 560), (210, 525)],
                newOrUsed: .new),
        Example("Really Right Stuff BH-55 ball head", "Photo/Accessories", keep: 4, .veryGood, bought: 2_052, paid: 475,
                values: [(2_052, 475), (1_181, 430), (210, 390)],
                newOrUsed: .new),
        Example("Peak Design Everyday Backpack 20L", "Photo/Accessories", keep: 3, .good, bought: 1_621, paid: 280,
                newOrUsed: .new),
        Example("Profoto B10 flash", "Photo/Accessories", keep: 1, .veryGood, bought: 1_475, paid: 1_695,
                values: [(1_475, 1_695), (977, 1_225), (602, 1_000), (150, 890)],
                from: "B&H", newOrUsed: .new),
        Example("Novoflex quick release clamp", "Photo/Accessories", keep: 3, .excellent, bought: 598, paid: 89),
    ]

    private static let audioPieces: [Example] = [
        Example("Etymotic ER4XR", "Audio/Headphones", keep: 2, .good, bought: 3_012, paid: 349,
                newOrUsed: .new),
        Example("Sennheiser HD 800 S", "Audio/Headphones", keep: 4, .excellent, bought: 2_331, paid: 1_699,
                values: [(2_200, 1_675), (1_539, 1_300), (1_091, 1_125), (511, 1_075), (55, 985)],
                serial: "30418", newOrUsed: .new),
        Example("Audeze LCD-X", "Audio/Headphones", keep: 2, .veryGood, bought: 2_148, paid: 1_199,
                values: [(2_002, 1_150), (1_378, 870), (625, 780), (180, 740)],
                newOrUsed: .new),
        Example("Focal Utopia", "Audio/Headphones", keep: 5, .excellent, bought: 1_484, paid: 4_999,
                values: [(1_324, 4_425), (1_050, 4_075), (749, 3_525), (414, 3_225), (55, 3_050)],
                serial: "B4XUT0871", from: "Headphones.com", newOrUsed: .new),
        Example("Sony WH-1000XM5", "Audio/Headphones", keep: 3, .good, bought: 1_398, paid: 398,
                values: [(1_175, 290), (702, 200), (370, 165)],
                newOrUsed: .new),
        Example("Genelec 8030C pair", "Audio/Speakers", keep: 3, .excellent, bought: 2_704, paid: 1_200,
                values: [(2_524, 1_150), (1_588, 930), (1_030, 880), (260, 870)],
                from: "Sweetwater", newOrUsed: .new),
        Example("KEF LS50 Meta", "Audio/Speakers", keep: 3, .excellent, bought: 2_101, paid: 1_499,
                values: [(1_819, 1_350), (1_225, 1_000), (618, 940), (180, 860)],
                newOrUsed: .new),
        Example("REL T/5x subwoofer", "Audio/Speakers", keep: 2, .excellent, bought: 1_733, paid: 679,
                values: [(1_733, 679), (955, 490), (180, 455)],
                newOrUsed: .new),
        Example("Chord Hugo 2", "Audio/Hi-Fi", keep: 2, .veryGood, bought: 2_540, paid: 1_950,
                values: [(2_540, 1_950), (1_932, 1_525), (1_140, 1_350), (130, 1_150)],
                from: "Audiogon", newOrUsed: .used),
        Example("Schiit Bifrost 2 DAC", "Audio/Hi-Fi", keep: 3, .excellent, bought: 2_098, paid: 699,
                values: [(1_666, 610), (1_138, 530), (260, 480)],
                newOrUsed: .new),
        Example("Naim Nait XS 3", "Audio/Hi-Fi", keep: 4, .excellent, bought: 1_930, paid: 2_600,
                values: [(1_930, 2_600), (1_149, 2_050), (521, 1_750), (55, 1_690)],
                serial: "427190", from: "A local dealer", newOrUsed: .new),
        Example("Technics SL-1200GR", "Audio/Hi-Fi/Turntables", keep: 4, .excellent, bought: 2_860, paid: 1_450,
                values: [(2_860, 1_450), (1_900, 1_475), (914, 1_400), (130, 1_375)],
                serial: "GE7KA01163", newOrUsed: .used),
        Example("Rega Planar 8", "Audio/Hi-Fi/Turntables", keep: 4, .excellent, bought: 968, paid: 2_895,
                values: [(968, 2_895), (707, 2_600), (440, 2_275), (55, 2_150)],
                from: "A local dealer", newOrUsed: .new),
    ]

    private static let instrumentsPieces: [Example] = [
        Example("1965 Fender Jazzmaster", "Instruments/Guitars/Electric", keep: 5, .good, bought: 3_182, paid: 5_400,
                values: [(3_182, 5_400), (2_440, 6_250), (2_036, 6_900), (1_423, 7_350), (498, 8_050), (40, 8_250)],
                year: 1965, serial: "L88214", from: "Reverb", newOrUsed: .used,
                notes: "Refretted once. All original finish, with the case and the strap it came with."),
        Example("Gibson Les Paul Standard '60s", "Instruments/Guitars/Electric", keep: 4, .excellent, bought: 2_338, paid: 2_499,
                values: [(2_338, 2_499), (1_698, 2_350), (1_125, 2_325), (644, 2_200), (100, 2_175)],
                serial: "208390114", from: "Sweetwater", newOrUsed: .new),
        Example("Fender American Professional II Telecaster", "Instruments/Guitars/Electric", keep: 3, .veryGood, bought: 2_079, paid: 1_599,
                values: [(1_944, 1_575), (1_157, 1_375), (559, 1_325), (100, 1_275)],
                serial: "US210047318", newOrUsed: .new),
        Example("Rickenbacker 330 Jetglo", "Instruments/Guitars/Electric", keep: 3, .excellent, bought: 1_561, paid: 1_850,
                values: [(1_561, 1_850), (1_028, 2_025), (659, 2_050), (40, 2_240)],
                serial: "1907723", from: "Reverb", newOrUsed: .used),
        Example("Gibson SG Standard '61", "Instruments/Guitars/Electric", keep: 3, .veryGood, bought: 13, paid: 1_350,
                values: [(13, 1_350), (2, 1_425)],
                from: "A local shop", newOrUsed: .used),
        Example("Martin D-18", "Instruments/Guitars/Acoustic", keep: 5, .veryGood, bought: 2_803, paid: 2_299,
                values: [(2_280, 2_200), (1_725, 2_000), (791, 1_925), (100, 1_950)],
                serial: "2134876", newOrUsed: .new),
        Example("Taylor 814ce", "Instruments/Guitars/Acoustic", keep: 3, .excellent, bought: 88, paid: 2_650,
                values: [(88, 2_650), (40, 2_800)],
                serial: "1208123044", from: "Reverb", newOrUsed: .used),
        Example("Fender '65 Deluxe Reverb Reissue", "Instruments/Amps", keep: 4, .veryGood, bought: 2_497, paid: 1_099,
                values: [(2_054, 1_075), (1_362, 1_100), (915, 1_150), (160, 1_125)],
                newOrUsed: .used),
        Example("Vox AC15 Custom", "Instruments/Amps", keep: 2, .good, bought: 1_684, paid: 699,
                values: [(1_684, 699), (1_284, 650), (528, 580), (160, 575)],
                newOrUsed: .new,
                photos: [.amp]),
        Example("Marshall SV20H Studio Vintage", "Instruments/Amps", keep: 2, .excellent, bought: 1_177, paid: 1_299,
                values: [(1_177, 1_299), (541, 1_025), (160, 940)],
                from: "Reverb", newOrUsed: .used),
        Example("Klon KTR", "Instruments/Pedals", keep: 4, .veryGood, bought: 2_951, paid: 269,
                values: [(2_530, 340), (1_976, 410), (1_351, 430), (742, 520), (40, 560)],
                serial: "3207", newOrUsed: .new),
        Example("Strymon BigSky", "Instruments/Pedals", keep: 2, .excellent, bought: 2_621, paid: 479,
                values: [(2_621, 479), (1_925, 365), (981, 330), (290, 300)],
                newOrUsed: .new),
        Example("Analog Man King of Tone", "Instruments/Pedals", keep: 5, .excellent, bought: 2_012, paid: 285,
                values: [(1_830, 320), (1_081, 395), (290, 475)],
                newOrUsed: .new,
                notes: "Four years on the waiting list."),
        Example("Boss CE-2W Chorus", "Instruments/Pedals", keep: 3, .good, bought: 1_889, paid: 219,
                newOrUsed: .new),
        Example("Chase Bliss Mood MkII", "Instruments/Pedals", keep: 3, .excellent, bought: 741, paid: 399,
                values: [(620, 370), (493, 340), (290, 335)],
                newOrUsed: .new),
    ]

    private static let microphonesPieces: [Example] = [
        Example("Neumann KM 184 pair", "Microphones/Condenser", keep: 4, .excellent, bought: 2_282, paid: 1_500,
                values: [(1_959, 1_450), (960, 1_225), (200, 1_180)],
                serial: "A084291", from: "Vintage King", newOrUsed: .used),
        Example("Neumann U 87 Ai", "Microphones/Condenser", keep: 5, .excellent, bought: 1_976, paid: 3_200,
                values: [(1_976, 3_200), (1_179, 2_775), (872, 2_750), (70, 2_725)],
                serial: "163025", from: "Vintage King", newOrUsed: .used),
        Example("AKG C414 XLII", "Microphones/Condenser", keep: 3, .veryGood, bought: 1_821, paid: 1_099,
                values: [(1_821, 1_099), (1_158, 910), (200, 860)],
                newOrUsed: .new),
        Example("Rode NT1 5th Generation", "Microphones/Condenser", keep: 3, .excellent, bought: 1_081, paid: 249,
                values: [(1_081, 249), (440, 155)],
                newOrUsed: .new),
        Example("Shure SM57", "Microphones/Dynamic", keep: 4, .fair, bought: 3_121, paid: 99,
                values: [(3_121, 99), (520, 65)],
                newOrUsed: .new),
        Example("Shure SM7B", "Microphones/Dynamic", keep: 3, .veryGood, bought: 2_441, paid: 399,
                values: [(1_820, 350), (1_123, 310), (200, 290)],
                newOrUsed: .new),
        Example("Electro-Voice RE20", "Microphones/Dynamic", keep: 2, .excellent, bought: 1_649, paid: 449,
                values: [(1_510, 430), (706, 350), (200, 345)],
                newOrUsed: .new),
        Example("Royer R-121", "Microphones/Ribbon", keep: 4, .excellent, bought: 242, paid: 980,
                values: [(242, 980), (70, 1_060)],
                serial: "21844", from: "Reverb", newOrUsed: .used),
    ]

    private static let displaysPieces: [Example] = [
        Example("Apple Studio Display", "Displays/Monitors", keep: 4, .excellent, bought: 1_641, paid: 1_599,
                values: [(1_440, 1_425), (1_043, 1_250), (474, 1_100), (48, 1_090)],
                from: "Apple", newOrUsed: .new),
        Example("Dell UltraSharp U2723QE", "Displays/Monitors", keep: 2, .veryGood, bought: 1_409, paid: 620,
                values: [(1_409, 620), (958, 430), (220, 305)],
                newOrUsed: .new),
        Example("Eizo ColorEdge CG2700S", "Displays/Monitors", keep: 4, .excellent, bought: 1_183, paid: 2_650,
                values: [(964, 2_225), (722, 2_075), (304, 1_775), (48, 1_720)],
                serial: "28817061", from: "B&H", newOrUsed: .new),
        Example("BenQ SW272U", "Displays/Monitors", keep: 2, .excellent, bought: 879, paid: 1_599,
                values: [(879, 1_599), (551, 1_075), (220, 960)],
                newOrUsed: .new),
        Example("LG C3 55-inch OLED", "Displays/TVs", keep: 3, .veryGood, bought: 1_052, paid: 1_299,
                values: [(954, 1_200), (711, 920), (465, 820), (220, 730)],
                newOrUsed: .new),
        Example("Sony Bravia A95L 65-inch", "Displays/TVs", keep: 3, .excellent, bought: 481, paid: 2_799,
                values: [(481, 2_799), (311, 2_375), (48, 2_150)],
                from: "Best Buy", newOrUsed: .new),
    ]

    private static let pcComponentsPieces: [Example] = [
        Example("Leopold FC660C", "PC Components/Keyboards", keep: 4, .veryGood, bought: 3_052, paid: 239,
                values: [(3_052, 239), (1_434, 275), (300, 270)],
                newOrUsed: .new),
        Example("HHKB Professional Hybrid Type-S", "PC Components/Keyboards", keep: 5, .excellent, bought: 2_288, paid: 320,
                values: [(2_288, 320), (1_796, 280), (981, 265), (300, 260)],
                newOrUsed: .new),
        Example("Keychron Q1 Pro", "PC Components/Keyboards", keep: 1, .excellent, bought: 1_331, paid: 199,
                values: [(1_331, 199), (725, 130), (300, 110)],
                newOrUsed: .new),
        Example("Realforce R3 TKL", "PC Components/Keyboards", keep: 3, .excellent, bought: 47, paid: 245,
                values: [(47, 245), (17, 230)],
                from: "A friend", newOrUsed: .used),
        Example("Nvidia GeForce RTX 3080 Founders Edition", "PC Components/Graphics Cards", keep: 1, .veryGood, bought: 2_191, paid: 699,
                values: [(2_038, 620), (1_615, 500), (940, 345), (561, 305), (95, 285)],
                newOrUsed: .new),
        Example("Nvidia GeForce RTX 4090 Founders Edition", "PC Components/Graphics Cards", keep: 3, .excellent, bought: 1_443, paid: 1_599,
                values: [(1_287, 1_700), (1_003, 1_725), (622, 1_750), (261, 1_800), (17, 1_875)],
                from: "Best Buy", newOrUsed: .new),
        Example("Nvidia GeForce RTX 5080 Founders Edition", "PC Components/Graphics Cards", keep: 2, .excellent, bought: 618, paid: 999,
                values: [(618, 999), (470, 1_025), (259, 1_075), (17, 1_080)],
                from: "Best Buy", newOrUsed: .new),
        Example("AMD Ryzen 9 5950X", "PC Components/Processors", keep: 1, .excellent, bought: 2_036, paid: 749,
                values: [(2_036, 749), (1_534, 500), (897, 345), (95, 235)],
                newOrUsed: .new),
        Example("AMD Ryzen 9 7950X", "PC Components/Processors", keep: 2, .excellent, bought: 1_441, paid: 569,
                values: [(1_441, 569), (901, 380), (603, 335), (95, 310)],
                newOrUsed: .new),
        Example("AMD Ryzen 7 9800X3D", "PC Components/Processors", keep: 3, .excellent, bought: 618, paid: 479,
                values: [(618, 479), (337, 440), (95, 410)],
                newOrUsed: .new),
    ]

    private static let computersPieces: [Example] = [
        Example("Macintosh SE/30", "Computers/Desktops", keep: 5, .good, bought: 3_231, paid: 180,
                values: [(2_689, 235), (2_190, 300), (1_129, 385), (350, 425)],
                year: 1989, serial: "F9103KQB02", from: "A garage sale", newOrUsed: .used),
        Example("Mac Studio M2 Ultra", "Computers/Desktops", keep: 4, .excellent, bought: 1_238, paid: 3_999,
                values: [(1_238, 3_999), (870, 3_150), (564, 2_775), (297, 2_675), (22, 2_425)],
                serial: "J7QX04N2LM", from: "Apple", newOrUsed: .new),
        Example("Mac mini M4", "Computers/Desktops", keep: 3, .excellent, bought: 722, paid: 599,
                from: "Apple", newOrUsed: .new),
        Example("MacBook Air 13-inch M1", "Computers/Laptops", keep: 1, .good, bought: 2_199, paid: 999,
                values: [(2_199, 999), (1_563, 630), (1_182, 510), (658, 420), (140, 365)],
                from: "Apple", newOrUsed: .new),
        Example("ThinkPad X1 Carbon Gen 11", "Computers/Laptops", keep: 1, .broken, bought: 1_251, paid: 1_640,
                values: [(1_094, 1_300), (739, 900), (372, 690), (212, nil)],
                newOrUsed: .new,
                notes: "No picture since a spill. Value taken off until it is repaired."),
        Example("MacBook Pro 16-inch M3 Max", "Computers/Laptops", keep: 4, .excellent, bought: 1_103, paid: 3_999,
                values: [(1_027, 3_800), (706, 3_100), (568, 2_825), (215, 2_550), (22, 2_375)],
                serial: "K93VWT61QD", from: "Apple", newOrUsed: .new),
        Example("iPad Pro 11-inch M4", "Computers/Tablets", keep: 3, .excellent, bought: 921, paid: 999,
                values: [(806, 890), (621, 800), (333, 700), (140, 655)],
                from: "Apple", newOrUsed: .new),
    ]

    private static let soldPieces: [Example] = [
        Example("Canon EOS 5D Mark IV", "Photo/Cameras", keep: 2, .veryGood, bought: 3_352, paid: 2_899,
                values: [(3_180, 2_475), (2_847, 1_875), (2_420, 1_500)],
                newOrUsed: .new,
                sold: SoldFor(2_289, 1_350, "eBay")),
        Example("Sony A7R IV", "Photo/Cameras", keep: 2, .excellent, bought: 2_351, paid: 3_198,
                values: [(2_351, 3_198), (1_808, 2_100), (1_450, 1_950)],
                serial: "3920118", newOrUsed: .new,
                sold: SoldFor(1_374, 1_900, "MPB", note: "Traded towards the A7R V.")),
        Example("Contax G2", "Photo/Cameras", keep: 2, .excellent, bought: 3_058, paid: 780,
                values: [(2_666, 990), (2_006, 1_175), (1_059, 1_375), (365, 1_600)],
                newOrUsed: .used,
                sold: SoldFor(330, 1_650, "Reddit", toward: harbeth)),
        Example("Leica Summilux-M 50mm f/1.4", "Photo/Lenses/Leica M", keep: 3, .veryGood, bought: 3_148, paid: 2_400,
                values: [(3_148, 2_400), (2_680, 2_525), (1_905, 2_950)],
                newOrUsed: .used,
                sold: SoldFor(1_829, 3_050, "Leica Store", note: "Towards the M11.")),
        Example("Focal Clear", "Audio/Headphones", keep: 2, .excellent, bought: 2_292, paid: 990,
                values: [(1_768, 800), (1_003, 690), (400, 650)],
                newOrUsed: .used,
                sold: SoldFor(312, 620, "Head-Fi", toward: harbeth)),
        Example("Linn Sondek LP12", "Audio/Hi-Fi/Turntables", keep: 3, .good, bought: 3_042, paid: 1_100,
                values: [(2_726, 1_175), (1_712, 1_350), (1_155, 1_525), (160, 1_600)],
                from: "A friend", newOrUsed: .used,
                sold: SoldFor(97, 1_750, "Audiogon")),
        Example("Fender Blues Junior IV", "Instruments/Amps", keep: 2, .veryGood, bought: 2_962, paid: 450,
                values: [(2_962, 450), (2_195, 480), (1_290, 500)],
                newOrUsed: .used,
                sold: SoldFor(1_228, 520, "Reverb", note: "With the cover and the footswitch.")),
        Example("Gibson ES-335", "Instruments/Guitars/Electric", keep: 3, .excellent, bought: 2_683, paid: 2_500,
                values: [(2_485, 2_650), (1_541, 2_625), (954, 2_875), (40, 2_900)],
                serial: "11870322", newOrUsed: .used,
                sold: SoldFor(21, 3_050, "Reverb", toward: summilux)),
        Example("Rode NT1-A", "Microphones/Condenser", keep: 2, .good, bought: 3_139, paid: 179,
                newOrUsed: .new,
                sold: SoldFor(1_086, 110, "Craigslist")),
        Example("Nvidia GeForce GTX 1080 Ti", "PC Components/Graphics Cards", keep: 1, .veryGood, bought: 3_288, paid: 699,
                values: [(3_079, 590), (2_775, 490), (2_300, 420)],
                newOrUsed: .new,
                sold: SoldFor(2_187, 430, "eBay")),
        Example("iMac 27-inch 5K", "Computers/Desktops", keep: 2, .veryGood, bought: 3_196, paid: 2_299,
                values: [(3_063, 1_925), (2_561, 1_500), (2_140, 1_250)],
                newOrUsed: .new,
                sold: SoldFor(2_010, 1_150, "Craigslist")),
        Example("MacBook Pro 16-inch Intel", "Computers/Laptops", keep: 1, .good, bought: 2_549, paid: 2_399,
                values: [(2_413, 2_125), (2_010, 1_600), (1_660, 1_375), (1_190, 1_150)],
                newOrUsed: .new,
                sold: SoldFor(1_128, 1_050, "Swappa")),
    ]
}

private struct PictureFailure: Error {}

private extension UITestSeedPicture {
    /// Drawn up to 4,000 by 3,000, which is what a photo from a phone costs to
    /// decode.
    func largeData() throws -> Data {
        let (width, height) = (4_000, 3_000)
        guard let source = CGImageSourceCreateWithData(try data() as CFData, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
              let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(
                  data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                  space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
        else { throw PictureFailure() }
        context.interpolationQuality = .high
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))

        let jpeg = NSMutableData()
        guard let large = context.makeImage(),
              let destination = CGImageDestinationCreateWithData(jpeg, UTType.jpeg.identifier as CFString, 1, nil)
        else { throw PictureFailure() }
        CGImageDestinationAddImage(destination, large, nil)
        guard CGImageDestinationFinalize(destination) else { throw PictureFailure() }
        return jpeg as Data
    }
}
