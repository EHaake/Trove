import SwiftData
import SwiftUI
import Testing
@testable import Trove

/// What `ScreenHost` can see, shown before any screen is judged by it.
@Suite("Screen host", .serialized)
struct ScreenHostTests {
    /// A `List` and a sheet are the two places a recorder might not reach
    /// (`025` plan §6), so each holds one name that must be cut and the same
    /// name free to wrap.
    ///
    /// Its mutations: `isShortened` always false → red, both; the recorder put
    /// around the sheet instead of in it → red, the sheet.
    @Test(arguments: [false, true])
    func aShortenedLineIsSeenInAListAndInASheet(inSheet: Bool) async throws {
        let name = UITestSeed.lookLongName
        let host = try ScreenHost(over: makeInMemoryContainer(), inSheet: inSheet) {
            NavigationStack {
                List {
                    Text(name).lineLimit(1)
                    Text(name)
                    Text("Contax T2").lineLimit(1)
                }
            }
        }
        defer { host.close() }

        let texts = try await host.texts()

        #expect(texts.map(\.string) == ["Contax T2", name, name])
        #expect(texts.filter { $0.string == name }.filter(\.isShortened).count == 1, "only one of the two names is held to a line")
        #expect(texts.first?.isShortened == false, "a name that fits its line isn't shortened")
    }

    /// The two ways a text can't be read that the system's own flag misses: its
    /// neighbor left it no width, or it runs past the phone's edge.
    ///
    /// Its mutations: `isSqueezedOut` always false → red, the name;
    /// `isWiderThanThePhone` always false → red, the long one.
    @Test func aTextWithNoRoomOrPastTheEdgeIsSeen() async throws {
        let wide = UITestSeed.lookLongName
        let host = try ScreenHost(over: makeInMemoryContainer()) {
            List {
                HStack(spacing: 0) {
                    Text("Contax T2").lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
                    Text(wide).fixedSize()
                }
            }
        }
        defer { host.close() }

        let texts = try await host.texts()

        #expect(texts.first { $0.string == "Contax T2" }?.isShortened == true, "squeezed to nothing")
        #expect(texts.first { $0.string == wide }?.isShortened == true, "wider than the phone")
    }

    /// G7 (criterion 10): the text size changes under an open screen, and the
    /// screen follows without being built again. Its mutation: `fixedSize:` in
    /// `ThemeTypography`'s font builder → red.
    @Test func anOpenScreenFollowsATextSizeChange() async throws {
        let host = try await HostedScreen.items.host()
        defer { host.close() }

        func nameHeight() async throws -> CGFloat {
            let texts = try await host.texts(awaiting: ["Contax T2"])
            return try #require(texts.first { $0.string == "Contax T2" }, "the Items list didn't draw the name").lineHeight
        }
        let normal = try await nameHeight()
        host.set(.accessibility5)
        let largest = try await nameHeight()
        host.set(.large)
        let back = try await nameHeight()

        #expect(largest > normal * 2, "the open list drew a name \(normal) pt tall, and \(largest) at the largest size")
        #expect(back == normal, "back at the default size the name is \(back) pt tall, not \(normal)")
    }
}

/// `025` plan §6, G8 (spec criteria 8 and 9): on a 375 pt phone, no screen
/// shortens a text at the default size, the largest ordinary size or the
/// largest of all, in light or in dark.
///
/// Each screen is opened once and its size and mode are changed while it is
/// open. What `ScreenHost` can't see applies here too.
///
/// Its mutations: `lineLimit(1)` on a name that wraps → red; a screen drawn over an empty store → red; a sheet's
/// content held at the default size → red, every sheet. G20: `lineLimit(1)` on
/// `FieldStyle`'s resting text → red, the item form with the long name.
@Suite("Screen fit", .serialized)
struct ScreenFitTests {
    @Test(arguments: HostedScreen.allCases)
    func nothingIsShortened(on screen: HostedScreen) async throws {
        let host = try await screen.host()
        defer { host.close() }
        var normalHeights: [String: CGFloat] = [:]

        for size in HostedScreen.sizes {
            for (mode, name) in [(UIUserInterfaceStyle.light, "light"), (.dark, "dark")] {
                host.set(size, mode)
                let texts = try await host.texts(awaiting: screen.expected)
                let place = "\(screen), \(size), \(name)"

                // A screen that drew nothing has nothing shortened either.
                let missing = Set(screen.expected).subtracting(texts.map(\.string))
                #expect(missing.isEmpty, "\(place): not drawn")

                // Nor has one the new size never reached.
                let heights = Dictionary(texts.map { ($0.string, $0.lineHeight) }, uniquingKeysWith: max)
                if size == .large { normalHeights = heights }
                if size == .accessibility5 {
                    let hasGrown = screen.expected.contains { heights[$0, default: 0] > normalHeights[$0, default: .infinity] }
                    #expect(hasGrown, "\(place): drawn no taller than at the default size")
                }

                #expect(texts.filter(\.isShortened).map(\.string) == [], "\(place): shortened")
            }
        }
    }
}

/// Every screen Trove has, over the example collections (`UITestSeed.look`, and
/// `UITestSeed.collection` for Collection), the ones with asking prices (`UITestSeed.sellPlan`) and with plans
/// (`UITestSeed.plans`), or nothing.
enum HostedScreen: CaseIterable {
    case collection, collectionUnvalued, collectionAllSold
    case unvaluedList, unvaluedListDone, salesList, salesListEmpty
    case category, categoryPieces, categorySquares, categorySold, categoryUnvalued, categoryNoneSold, categoryEmptied
    case items, itemsWithAskingPrices, itemsEmpty, itemsNoMatch, itemsAllSold, itemsSyncing
    case itemPage, itemPageUnvalued, itemPagePaidNothing, itemPageSold, itemPageWithAskingPrice, itemPageRefreshDue, itemPageStockPhoto, itemPageLongName
    case itemForm, itemFormLongName, itemFormNew, itemFormRejected
    case saleSheet, saleSheetEmpty, saleSheetRejected, purchaseSheet, purchaseSheetEmpty, purchaseSheetRejected
    case wishlist, wishlistByHowSoon, wishlistEmpty, wishlistNoMatch, wishlistWithAskingPrice
    case wantedPage, wantedPageWithAskingPrice
    case wantedForm, wantedFormNew, wantedFormRejected
    case plans, plansCompleted, plansEmpty, plansNoneCompleted, planStart, planStartNoneLeft
    case sellPlan, sellPlanWithSales, sellPlanWithAskingPrices, sellPlanOfKeepers, sellPlanAllSold, sellPlanCompleted, sellPlanNothingSold
    case settings, importReview
    case marketNotice, marketSearch, marketSearchEmpty, marketSearchFailed, marketFetching, marketValue
    case photoNotice, photoSearch, photoSearchEmpty

    static let sizes: [DynamicTypeSize] = [.large, .xxxLarge, .accessibility5]

    /// Texts the screen has at every size, from its top to its end.
    var expected: [String] {
        let longName = UITestSeed.lookLongName
        return switch self {
        case .collection:
            ["90 PIECES IN 7 CATEGORIES", "Collection", "TOTAL VALUE", "$117,265", "\u{2212}\u{2060}$10,664 in value over the past 3 years", "May 2023", "Now", "1M", "All",
             "Paid", "$130,356", "Gain", "\u{2212}\u{2060}$13,091", "From sales", "6 pieces have no value yet", "They aren't in the total.", "Show them",
             "CATEGORIES", "01", "Photo", "$52,200", "30 pieces, 45% of the collection", "+$1,951", "Cameras\u{A0}\u{B7} Lenses\u{A0}\u{B7} Accessories", "07"]
        case .collectionUnvalued:
            ["1 PIECE IN 1 CATEGORY", "Collection", "Not yet valued", "1 piece has no value yet", "It isn't in the total.", "Show it", "Photography", "1 piece", "Cameras"]
        case .collectionAllSold: ["0 PIECES", "Collection", "$0", "From sales", "+$150", "No category", "Nothing here now, 1 sold"]
        case .unvaluedList:
            ["6 PIECES", "No value yet", "Boss CE-2W Chorus", "Pedals, Keep\u{00A0}3", "Not yet valued", "Peak Design Everyday Backpack 20L", "ThinkPad X1 Carbon Gen 11", "01", "06"]
        case .unvaluedListDone: ["0 PIECES", "No value yet", "Everything has a value", CollectionCopy.allValuedDetail]
        case .salesList:
            ["12 SALES", "Sales", "Gibson ES-335", "$3,050", "Sold May 2026, Reverb", "Gain $550 vs paid", "Sold Feb 2026, Audiogon",
             "MacBook Pro 16-inch Intel", "Loss $1,349 vs paid", "Canon EOS 5D Mark IV", "Sold Feb 2020, eBay"]
        case .salesListEmpty: ["0 SALES", "Sales", SaleCopy.nothingSoldHeadline, SaleCopy.nothingSoldDetail]
        case .category:
            ["8 PIECES", "Microphones", "Overview", "Pieces", "Sold", "VALUE", "$6,680", "3Y", "Paid", "$7,975", "\u{2212}\u{2060}$1,295", "From sales", "\u{2212}\u{2060}$69",
             "BY TYPE", "Condenser  4 pieces", "$4,920", "Ribbon  1 piece", "Dynamic  3 pieces", "$700", "NEXT ON YOUR WISHLIST", "Coles 4038", "Ribbon, Soon", "$1,250",
             "Pieces here you rated 1 or 2 are worth $345.", "Up the most", "Royer R-121", "+8%", "Down the most", "Rode NT1 5th Generation", "\u{2212}\u{2060}38%"]
        case .categoryPieces:
            ["8 PIECES", "Microphones", "Type", "Keep", "Value", "Condenser", "Type, 4 pieces", "$4,920", "01", "Neumann U 87 Ai", "Condenser, Keep\u{00A0}5", "$2,725",
             "\u{2212}\u{2060}$475 vs paid", "Dynamic", "Type, 3 pieces", "Electro-Voice RE20", "08"]
        case .categorySquares:
            ["8 PIECES", "Condenser", "Type, 4 pieces", "Neumann U 87 Ai", "Condenser, Keep\u{00A0}5", "$2,725", "Dynamic", "Shure SM57", "$65"]
        case .categorySold:
            ["8 PIECES", "MADE ON SALES", "\u{2212}\u{2060}$69", "On 1 sale for $110", "Rode NT1-A", "Sold Jun 2023, Craigslist", "$110", "Loss $69 vs paid"]
        case .categoryUnvalued: ["1 PIECE", "Photography", "Cameras", "Type, 1 piece", "No value yet", "Contax T2", "Not yet valued"]
        case .categoryNoneSold: ["1 PIECE", "Photography", CollectionCopy.nothingSold]
        case .categoryEmptied: ["0 PIECES", "Photography", "Overview", "Nothing in Photography yet.", "Add a piece"]
        case .items:
            ["Items", "Search name or serial", longName, "Hasselblad 500C/\u{2060}M", "Olympus OM-1", "Sennheiser HD 800 S", "Vox AC15 Custom",
             "Rega Planar 3", "Leica Noctilux-M 50mm f/\u{2060}0.95 ASPH.", "Contax T2", "$12,400", "Not yet valued",
             "Medium format, Keep\u{00A0}5", "Headphones, Keep\u{00A0}1", "+$1,500 vs paid", "−\u{2060}$749 vs paid", "01", "07"]
        case .itemsWithAskingPrices: ["Items", "Telecaster", "Blues Junior", "Squier Classic Vibe", "NT1-A"]
        case .itemsEmpty: ["Items", "No gear yet", "Add an item"]
        case .itemsNoMatch: ["Items", "All", "No matches for \u{201C}nikon\u{201D}", "Clear search"]
        case .itemsAllSold: ["Items", SaleCopy.everythingSoldHeadline, SaleCopy.everythingSoldDetail]
        case .itemsSyncing: ["Items", "Catching up with iCloud"]
        case .itemPage: ["PHOTOGRAPHY\u{00A0}· CAMERAS\u{00A0}· MEDIUM FORMAT", "Hasselblad 500C/M", "YOUR VALUE", "$3,850", "+$900 since you paid $2,950", "KEEP", "Never selling", "1", "5", "Never offered up. This one stays.",
                          "UP 1 348 221", "A camera fair, from its second owner"]
        case .itemPageUnvalued: ["Olympus OM-1", "Find a photo…", "YOUR VALUE", "Not yet valued", "You paid $180", "On the fence", "Won't appear in a sell plan until it has a value."]
        case .itemPagePaidNothing: ["Kodak Retina IIIc", "YOUR VALUE", "$300", "You paid nothing for it"]
        case .itemPageSold: ["Fender Blues Junior IV", "SOLD FOR", "SOLD", "$600", "Gain $150 vs paid", "Apr 28, 2026\u{00A0}· Reverb", "Worth now", "Not yet valued", "Paid", "$450", "KEEP", "Leaning sell", "2", "Sold with the cover and the footswitch."]
        case .itemPageWithAskingPrice: ["Telecaster", "$600", "−\u{2060}$300 since you paid $900", "$1,400", "12 listed", "$1,120–$1,680", "View on Reverb", "Use as my value", "Change match…", "Remove match"]
        case .itemPageRefreshDue: ["Telecaster", "A refresh is due.", "as of 40 days ago", "View on Reverb", "Refresh", "Change match…", "Remove match"]
        // The arrow after the credit's source is a character of its own.
        case .itemPageStockPhoto: ["Leica Noctilux-M 50mm f/0.95 ASPH.", "STOCK PHOTO", "Photo: An Example Photographer ·\u{00A0}CC\u{00A0}BY\u{00A0}4.0", "Wikimedia Commons\u{FFFC}",
                                   "Find a photo…", "$12,400", "+$1,500 since you paid $10,900", "Find on Reverb…"]
        case .itemPageLongName: [longName, "MUSIC\u{00A0}· GUITARS\u{00A0}· ELECTRIC", "$1,650", "Very Good"]
        case .itemForm:
            ["Edit item", "Name", "Hasselblad 500C/M", "Add photo", "Price paid", "2,950", "KEEP", "Never selling", "1", "5", "Current value", "3,850",
             "CONDITION", "Good", "6", "NOTES", "A camera fair, from its second owner", "Save"]
        // An empty field's hint is drawn as a text of its own, so this one has
        // the longest name over the longest hints.
        case .itemFormLongName:
            [longName, "1,450", "1,650", "Any specifics", "If it has one", "Reverb, a shop, a person", "Anything worth remembering"]
        case .itemFormNew: ["Add item", "Name", "Leica M6", "Photography/Cameras", "Price paid", "0", "More details", "Save"]
        case .itemFormRejected:
            ["Leica M6", "Photography/Cameras", "-1", "12",
             "Needs name, category, a price of zero or more, and a value of zero or more \(MarketCopy.yearValidationError(nextYear: Calendar.current.component(.year, from: .now) + 1))".uppercased()]
        // A sold item's, with a long place and a note.
        case .saleSheet:
            ["Edit sale", "Sale price", "1,650", "Sold on", "Sold at", Self.longPlace, "NOTE", "Sold with the cover and the footswitch.", "Save"]
        case .saleSheetEmpty: ["Mark as sold", "Sale price", "0", "Sold on", SaleCopy.soldAtPlaceholder, "NOTE", SaleCopy.notePlaceholder]
        case .saleSheetRejected: ["Mark as sold", "Sale price", "$1,650 obo", "NEEDS A PRICE IN NUMBERS ONLY"]
        case .purchaseSheet:
            ["Purchase price", "2,950", "$150 less than you estimated", "Purchase date", "Bought from", Self.longPlace,
             "BOUGHT", "Used", "CONDITION", "Excellent", "1", "6", "Mark as bought"]
        case .purchaseSheetEmpty: ["Purchase price", "0", "Bought from", PurchaseCopy.boughtFromPlaceholder, "CONDITION", "Mark as bought"]
        case .purchaseSheetRejected: ["Purchase price", "€3,100", "NEEDS A PRICE IN NUMBERS ONLY", "CONDITION", "Mark as bought"]
        case .wishlist:
            ["3 WANTED · $6,159", "Wishlist", "Search wishlist", "Leica M6", "$3,100", "Nikon NIKKOR Z 70-200mm f/\u{2060}2.8 VR S", "$2,299", "Roland JC-120",
             "Cameras, Next", "Lenses, Soon", "Amps, Someday", "01", "03"]
        case .wishlistByHowSoon: ["Wishlist", "How soon", "Leica M6", "Nikon NIKKOR Z 70-200mm f/\u{2060}2.8 VR S", "Roland JC-120"]
        case .wishlistEmpty: ["Wishlist", "Nothing on the list yet", "Add something you want"]
        case .wishlistNoMatch: ["Wishlist", "All", "No matches for \u{201C}nikon d\u{201D}", "Clear search"]
        case .wishlistWithAskingPrice: ["1 WANTED · $2,400", "Summicron 35mm f/\u{2060}2", "Lenses, Soon", "$2,400"]
        case .wantedPage:
            ["PHOTOGRAPHY\u{00A0}· CAMERAS", "Leica M6", "ESTIMATED COST", "$3,100", "Your estimate · Added Apr 8, 2026", "HOW MUCH YOU WANT IT",
             "Someday", "Soon", "Next", "Looking for", "Used", "Find on Reverb…", "NOTES",
             "A 0.72 finder, and a service record if there is one. No engraving.", "View your sell plan", "3 items set aside"]
        case .wantedPageWithAskingPrice:
            ["Summicron 35mm f/2", "Find a photo…", "$2,400", "$2,150", "12 listed", "Refresh", "Use as estimated cost", "Change match…", "Remove match", "Create a sell plan"]
        case .wantedForm:
            ["Edit wanted item", "What do you want", "Leica M6", "Estimated cost", "3,100", "$2,500", "HOW MUCH DO YOU WANT IT", "Someday", "Soon", "Next",
             "LOOKING FOR", "PHOTOS", "Add photo", "Year", "1986", "NOTES", "A 0.72 finder, and a service record if there is one. No engraving.", "Save"]
        case .wantedFormNew:
            ["Add wanted item", "What do you want", "Summicron 35mm f/2", "Photography/Cameras", "Estimated cost", "0", "Find a photo…",
             "Version, seller, condition you'd accept.", "Save"]
        case .wantedFormRejected:
            ["Summicron 35mm f/2", "Photography/Cameras", "-1", "12",
             "Needs a name, category, and a cost of zero or more \(MarketCopy.yearValidationError(nextYear: Calendar.current.component(.year, from: .now) + 1))".uppercased()]
        case .plans: ["1 ACTIVE", "Plans", "Active", "Completed", "01", "Leica M6", "Cameras", "3 items set aside"]
        case .plansCompleted: ["1 COMPLETED", "Plans", "01", "Contax T2", "Cameras", "1 was sold toward it", "Bought May 8, 2026"]
        case .plansEmpty: ["0 ACTIVE", "Plans", "Nothing on your wishlist", SellPlanCopy.nothingWantedDetail]
        case .plansNoneCompleted: ["0 COMPLETED", "Plans", SellPlanCopy.nothingCompletedHeadline, SellPlanCopy.nothingCompletedDetail]
        case .planStart:
            [SellPlanCopy.startTitle, "Cancel", UITestSeed.lookLongName, "Next", "$12,400", "Nikon NIKKOR Z 70-200mm f/\u{2060}2.8 VR S", "Soon", "$2,299", "Roland JC-120", "Someday"]
        case .planStartNoneLeft: [SellPlanCopy.startTitle, "Cancel", SellPlanCopy.startNeedsAWish, SellPlanCopy.addWish]
        case .sellPlan:
            ["WANTED\u{00A0}· CAMERAS", "Leica M6", "Selected", "Estimated cost", "$3,100", "$3,330", "Covered\u{00A0}· 3 of 5 items", "Your estimate",
             "SELL CANDIDATES", "Lowest Keep first", longName, "Electric, Keep\u{00A0}2", "Sennheiser HD 800 S", "Vox AC15 Custom", "Rega Planar 3", "Contax T2",
             "05", "Mark as sold…"]
        case .sellPlanWithSales:
            ["WANTED\u{00A0}· AMPS", "Vox AC15", "$0", "$1,100", "$1,050", "1 item", "Your estimate", "Telecaster", "SOLD", "Blues Junior"]
        case .sellPlanWithAskingPrices: ["Summicron 35mm f/2", "Telecaster", "$1,400 on Reverb", "NT1-A"]
        case .sellPlanOfKeepers: ["Leica M6", "Everything's a keeper", "Sell plans draw from gear you've rated Keep 3 or lower. Nothing is, right now."]
        case .sellPlanAllSold: ["Leica M6", "$600", SaleCopy.planEverythingSoldHeadline, SaleCopy.planEverythingSoldDetail, "Fender Blues Junior IV"]
        case .sellPlanCompleted: ["COMPLETED\u{00A0}· CAMERAS", "Contax T2", "Bought May 8, 2026", "01", "Fender Blues Junior IV", "SOLD", "Apr 28, 2026", "$600"]
        case .sellPlanNothingSold: ["Leica M6", "Bought May 28, 2026", SellPlanCopy.nothingSoldToward]
        case .settings:
            ["Settings", "APPEARANCE", "Automatic", "Light", "Dark", "Export All as CSV…", "Wishlist Template…", MarketCopy.refreshAll,
             "ICLOUD", "iCloud isn't available", "Delete All Items…", DeleteAllCopy.footer, "Trove", MarketCopy.attribution, "Privacy policy"]
        case .importReview:
            [ImportCopy.noticeMessage(for: .collectionChanged), "Import this file?", "UPDATED", longName, "Current value", "Was $1,650", "Now $1,700",
             "ADDED", "Minolta CLE", "Row 7 — no name", "Not used: Shelf."]
        case .marketNotice: ["Find on Reverb", MarketCopy.noticeBody, "Continue", "Not now", "See the privacy policy"]
        case .marketSearch: ["Find on Reverb", "Cancel", "Telecaster", longName, "Fender", "Lowest used asking price $1,200", "24 listed", "View on Reverb", "01"]
        case .marketSearchEmpty: ["Find on Reverb", "Cancel", "No matches for “Telecaster” on Reverb", MarketCopy.noCandidatesDetail]
        case .marketSearchFailed: ["Find on Reverb", "Cancel", MarketCopy.rateLimited, "Try again"]
        case .marketFetching: ["Find on Reverb", longName, "Fetching asking prices…"]
        case .marketValue:
            ["Set your value", "On Reverb\u{00A0}· \(longName)\u{00A0}· 1975", "$12,400", "34 listed", "$10,100–$14,850", "$10,800", "median", "$13,900",
             MarketCopy.valueGuidance, "Use $12,400 as my value", "Not now"]
        case .photoNotice: ["Choose a photo", StockPhotoCopy.noticeBody, "Continue", "Not now", "See the privacy policy"]
        case .photoSearch: ["Choose a photo", "Cancel", "Leica M6", "An Example Photographer", "CC BY-SA 4.0"]
        case .photoSearchEmpty: ["Choose a photo", "Cancel", StockPhotoCopy.emptyState, "Search again"]
        }
    }

    private static let longPlace = "A camera fair in Leipzig, from its second owner"

}

// MARK: - Opening each one

extension HostedScreen {
    /// Fixed, so the dates on a screen are the same length on every run, and at
    /// the machine's own noon, so they are the same days in any time zone. The
    /// asking prices are read against the real clock, so their seed is too.
    private static let now = Calendar(identifier: .gregorian)
        .date(from: DateComponents(year: 2026, month: 5, day: 28, hour: 12))!

    @MainActor
    func host() async throws -> ScreenHost {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        let router = AppRouter()

        switch self {
        case .unvaluedListDone, .salesListEmpty, .itemsEmpty, .itemsSyncing, .wishlistEmpty, .plansEmpty, .plansNoneCompleted, .planStartNoneLeft: break
        case .itemsAllSold, .collectionAllSold:
            let item = Item(name: "Fender Blues Junior IV", purchasePriceCents: 45_000)
            context.insert(item)
            try ItemSaleStore.markSold(
                item, sale: Sale(date: Self.now, priceCents: 60_000, location: nil, note: nil), toward: nil, at: Self.now, in: context
            )
        case .collection, .unvaluedList, .salesList, .category, .categoryPieces, .categorySquares, .categorySold: try UITestSeed.collection(into: context, now: Self.now)
        case .collectionUnvalued, .categoryUnvalued, .categoryNoneSold, .categoryEmptied:
            context.insert(Item(name: "Contax T2", categoryPath: "Photography/Cameras", purchasePriceCents: 80_000))
            try context.save()
        case .itemPagePaidNothing:
            context.insert(Item(name: "Kodak Retina IIIc", categoryPath: "Photography/Cameras", purchasePriceCents: 0, currentValueCents: 30_000))
            try context.save()
        case .sellPlanOfKeepers:
            context.insert(Item(name: "Contax T2", purchasePriceCents: 80_000, currentValueCents: 120_000, desireToKeep: 5))
            context.insert(WishlistItem(name: "Leica M6", estimatedCostCents: 310_000))
            try context.save()
        case .sellPlanAllSold, .sellPlanNothingSold:
            let wanted = WishlistItem(name: "Leica M6", categoryPath: "Photography/Cameras", estimatedCostCents: 310_000)
            context.insert(wanted)
            SellPlanStore.create(for: wanted, at: Self.now)
            if self == .sellPlanAllSold {
                let item = Item(name: "Fender Blues Junior IV", currentValueCents: 60_000, desireToKeep: 2)
                context.insert(item)
                try ItemSaleStore.markSold(
                    item, sale: Sale(date: Self.now, priceCents: 60_000, location: nil, note: nil), toward: wanted, at: Self.now, in: context
                )
            } else {
                try WishlistPurchaseStore.markBought(
                    wanted, purchase: Purchase(date: Self.now, priceCents: 300_000, location: nil, condition: .good), at: Self.now, in: context
                )
            }
        case .sellPlanWithSales: try UITestSeed.plans(into: context, now: Self.now)
        case .itemsWithAskingPrices, .itemPageWithAskingPrice, .sellPlanWithAskingPrices, .wishlistWithAskingPrice, .wantedPageWithAskingPrice:
            try UITestSeed.sellPlan(into: context, now: .now)
            if self == .wishlistWithAskingPrice || self == .wantedPageWithAskingPrice { try Self.recordAnAskingPrice(in: context) }
        // Past the thirty days a figure is shown for.
        case .itemPageRefreshDue: try UITestSeed.sellPlan(into: context, now: .now - 40 * 24 * 60 * 60)
        default: try UITestSeed.look(into: context, now: Self.now)
        }

        func item(_ name: String) throws -> Item {
            try #require(try context.fetch(FetchDescriptor<Item>()).first { $0.name == name })
        }
        func wanted(_ name: String) throws -> WishlistItem {
            try #require(try context.fetch(FetchDescriptor<WishlistItem>()).first { $0.name == name })
        }
        func page(_ screen: some View) throws -> ScreenHost {
            try ScreenHost(over: container, router: router) { NavigationStack { screen } }
        }
        func sheet(_ screen: some View) throws -> ScreenHost {
            try ScreenHost(over: container, router: router, inSheet: true) { screen }
        }
        func itemPage(_ name: String) throws -> ScreenHost {
            try page(ItemDetailView(modelContext: context, itemID: item(name).id))
        }
        func sellPlan(_ name: String) throws -> ScreenHost {
            try page(SellPlanView(modelContext: context, wishlistItemID: wanted(name).id))
        }

        switch self {
        case .collection, .collectionUnvalued, .collectionAllSold:
            // The seed's own day, or the chart would end on the real one.
            let library = CollectionLibrary(modelContext: context, now: { Self.now })
            return try page(CollectionView(library: library, choices: ScreenHost.freshChoices(), syncMonitor: .notSyncing))
        case .category, .categoryPieces, .categorySquares, .categorySold, .categoryUnvalued, .categoryNoneSold, .categoryEmptied:
            let library = CollectionLibrary(modelContext: context, now: { Self.now })
            let choices = ScreenHost.freshChoices()
            if self == .categorySquares { choices.setLayout(.squares, in: "microphones") }
            if self == .categoryEmptied {
                // Its last piece goes while the page is open.
                library.load()
                try context.delete(model: Item.self)
                try context.save()
                library.load()
            }
            let key = [.categoryUnvalued, .categoryNoneSold, .categoryEmptied].contains(self) ? "photography" : "microphones"
            let host = try page(CategoryView(key: key, library: library, choices: choices, modelContext: context))
            switch self {
            case .categoryPieces, .categorySquares, .categoryUnvalued: try await host.tap("Pieces")
            case .categorySold, .categoryNoneSold: try await host.tap("Sold")
            default: break
            }
            return host
        case .unvaluedList, .unvaluedListDone, .salesList, .salesListEmpty:
            let library = CollectionLibrary(modelContext: context, now: { Self.now })
            let kind = self == .unvaluedList || self == .unvaluedListDone ? PieceListView.Kind.unvalued : .sales
            return try page(PieceListView(kind, library: library, modelContext: context))
        case .items, .itemsWithAskingPrices, .itemsEmpty, .itemsAllSold:
            return try page(ItemListView(modelContext: context))
        case .itemsNoMatch:
            let host = try page(ItemListView(modelContext: context))
            _ = try await host.texts(awaiting: ["Items"])
            try await host.type("nikon")
            host.textField?.resignFirstResponder()
            return host
        // Not heard from iCloud yet, as on a first launch.
        case .itemsSyncing:
            return try page(ItemListView(modelContext: context, syncMonitor: SyncMonitor(mode: .cloudKit)))

        case .itemPage: return try itemPage("Hasselblad 500C/M")
        case .itemPageUnvalued: return try itemPage("Olympus OM-1")
        case .itemPagePaidNothing: return try itemPage("Kodak Retina IIIc")
        case .itemPageSold: return try itemPage("Fender Blues Junior IV")
        case .itemPageWithAskingPrice, .itemPageRefreshDue: return try itemPage("Telecaster")
        case .itemPageStockPhoto: return try itemPage("Leica Noctilux-M 50mm f/0.95 ASPH.")
        case .itemPageLongName: return try itemPage(UITestSeed.lookLongName)

        case .itemForm, .itemFormLongName:
            let edited = try item(self == .itemForm ? "Hasselblad 500C/M" : UITestSeed.lookLongName)
            return try sheet(NavigationStack { ItemFormView(modelContext: context, editing: edited) })
        case .itemFormNew:
            return try sheet(NavigationStack { ItemFormView(modelContext: context) })
        case .itemFormRejected:
            // Every kind of field, each holding something that can't be saved.
            let edited = Item(name: "", purchasePriceCents: -100, currentValueCents: -100, year: 12)
            context.insert(edited)
            let host = try sheet(NavigationStack { ItemFormView(modelContext: context, editing: edited) })
            _ = try await host.texts(awaiting: ["Save"])
            let save = try #require(await host.elements().first { $0.accessibilityLabel == "Save changes" })
            #expect(save.accessibilityActivate())
            return host
        case .saleSheet, .saleSheetEmpty, .saleSheetRejected:
            let form = SaleFormViewModel(
                mode: self == .saleSheet ? .edit : .mark,
                prefill: Sale(date: Self.now, priceCents: 165_000, location: Self.longPlace, note: "Sold with the cover and the footswitch."),
                currentValueCents: nil
            )
            if self == .saleSheetRejected {
                form.priceEntry = .unreadable("$1,650 obo")
                _ = form.sale()
            }
            return try sheet(SaleFormView(viewModel: form, confirm: { _ in nil }, cancel: {}))
        case .purchaseSheet, .purchaseSheetEmpty, .purchaseSheetRejected:
            let form = PurchaseFormViewModel(estimatedCostCents: self == .purchaseSheetEmpty ? 0 : 310_000, lookingFor: .used)
            if self == .purchaseSheet {
                form.price = 2_950
                form.location = Self.longPlace
            }
            if self == .purchaseSheetRejected {
                form.priceEntry = .unreadable("€3,100")
                _ = form.purchase()
            }
            return try sheet(PurchaseFormView(viewModel: form, confirm: { _ in nil }, cancel: {}))

        case .wishlist, .wishlistEmpty: return try page(WishlistView(modelContext: context))
        case .wishlistByHowSoon:
            let host = try page(WishlistView(modelContext: context))
            _ = try await host.texts(awaiting: ["Custom"])
            try await host.choose("How soon")
            return host
        case .wishlistNoMatch:
            let host = try page(WishlistView(modelContext: context))
            _ = try await host.texts(awaiting: ["Wishlist"])
            try await host.type("nikon d")
            host.textField?.resignFirstResponder()
            return host
        case .wantedPage: return try page(WishlistDetailView(modelContext: context, itemID: wanted("Leica M6").id))
        case .wishlistWithAskingPrice: return try page(WishlistView(modelContext: context))
        case .wantedPageWithAskingPrice:
            return try page(WishlistDetailView(modelContext: context, itemID: wanted("Summicron 35mm f/2").id))
        case .wantedForm:
            let edited = try wanted("Leica M6")
            return try sheet(NavigationStack { WishlistFormView(modelContext: context, editing: edited) })
        case .wantedFormNew:
            return try sheet(NavigationStack { WishlistFormView(modelContext: context) })
        case .wantedFormRejected:
            let edited = WishlistItem(name: "", estimatedCostCents: -100, year: 12)
            context.insert(edited)
            let host = try sheet(NavigationStack { WishlistFormView(modelContext: context, editing: edited) })
            _ = try await host.texts(awaiting: ["Save"])
            let save = try #require(await host.elements().first { $0.accessibilityLabel == "Save changes" })
            #expect(save.accessibilityActivate())
            return host

        case .plans, .plansEmpty: return try page(PlansView(modelContext: context))
        case .plansCompleted, .plansNoneCompleted:
            let host = try page(PlansView(modelContext: context))
            _ = try await host.texts(awaiting: ["Plans"])
            let completed = try #require(await host.elements().first { $0.accessibilityLabel == SellPlanCopy.completed })
            #expect(completed.accessibilityActivate())
            return host
        case .planStart, .planStartNoneLeft:
            if self == .planStart {
                context.insert(WishlistItem(name: UITestSeed.lookLongName, estimatedCostCents: 1_240_000, desireToOwn: 3))
                try context.save()
            }
            let start = PlanStartViewModel(library: CollectionLibrary(modelContext: context), modelContext: context)
            return try sheet(PlanStartView(viewModel: start, addWish: {}, onStarted: { _ in }))
        case .sellPlan, .sellPlanOfKeepers, .sellPlanAllSold, .sellPlanNothingSold: return try sellPlan("Leica M6")
        case .sellPlanCompleted: return try sellPlan("Contax T2")
        case .sellPlanWithSales: return try sellPlan("Vox AC15")
        case .sellPlanWithAskingPrices: return try sellPlan("Summicron 35mm f/2")

        case .settings:
            let appearanceStore = try ScreenHost.automaticAppearance()
            return try sheet(NavigationStack { SettingsView(modelContext: context, appearanceStore: appearanceStore) })
        case .importReview:
            return try sheet(ImportReviewView(
                content: ImportReviewContent(review: Self.review, target: .items, notice: .collectionChanged),
                liveNotice: nil, isImporting: false, confirm: {}, cancel: {}
            ))

        case .marketNotice: return try sheet(MarketNoticeView(continueAction: {}, declineAction: {}))
        case .marketSearch, .marketSearchEmpty, .marketSearchFailed:
            let service = MarketServiceSpy(search: [
                self == .marketSearchFailed ? .failure(.rateLimited) : .success(self == .marketSearch ? [Self.candidate] : [])
            ])
            return try sheet(MarketMatchView(
                viewModel: MarketMatchViewModel(seed: "Telecaster", service: service), pick: { _ in }, cancel: {}
            ))
        case .marketFetching: return try sheet(MarketFetchingView(candidate: Self.candidate))
        case .marketValue:
            return try sheet(MarketValueStepView(
                step: Self.valueStep, isWanted: false, productTitle: UITestSeed.lookLongName, year: 1975,
                actions: MarketValueStepActions(choose: { _ in }, use: { _ in }, notNow: {})
            ))

        case .photoNotice: return try sheet(PhotoNoticeView(continueAction: {}, declineAction: {}))
        case .photoSearch, .photoSearchEmpty:
            let service = StockPhotoServiceSpy(search: [.success(self == .photoSearch ? [Self.stockPhoto] : [])])
            return try sheet(PhotoPickerSheetView(
                viewModel: PhotoFetchViewModel(seed: "Leica M6", service: service), store: { _ in }, cancel: {}
            ))
        }
    }

    /// The seed's one wanted item, matched: $2,000 on Reverb a fortnight ago and
    /// $2,150 now.
    private static func recordAnAskingPrice(in context: ModelContext) throws {
        let wanted = try #require(try context.fetch(FetchDescriptor<WishlistItem>()).first)
        let product = MarketProduct(
            id: 1, slug: "summicron", title: "Leica Summicron-M 35mm f/2 ASPH.", usedLowCents: 180_000, usedTotal: 24, listingsURL: URL(filePath: "/dev/null")
        )
        wanted.reverbProductID = product.id
        for (cents, daysAgo) in [(200_000, 14), (215_000, 0)] {
            let reading = MarketReading.figure(MarketFigure(
                medianCents: cents, lowCents: cents * 4 / 5, highCents: cents * 6 / 5, p10Cents: cents * 9 / 10, p90Cents: cents * 11 / 10,
                count: 12, fetchedAt: .now - Double(daysAgo) * 24 * 60 * 60, isTruncated: false, yearScope: .any
            ))
            try MarketLocalStore.record(reading, product: product, for: MarketSubjectKey(subjectID: wanted.id, kind: .wanted), in: context)
        }
        try context.save()
    }

    private static let review = ImportReview(
        summary: ImportSummary(
            added: 1, updated: 1, skipped: [SkippedRow(rowNumber: 7, reason: "no name")], unusedColumns: ["Shelf"]
        ),
        updates: [ImportReview.Update(name: UITestSeed.lookLongName, fields: [
            ImportReview.Field(label: "Current value", old: "$1,650", new: "$1,700"),
            ImportReview.Field(label: "Notes", old: nil, new: "Refretted in the spring by the shop that sold it"),
        ])],
        addedNames: ["Minolta CLE"]
    )

    /// No picture: a candidate's is fetched as it is drawn.
    private static let candidate = MarketCandidate(
        id: 1, slug: "telecaster", title: UITestSeed.lookLongName, brand: "Fender",
        imageURL: nil, usedLowCents: 120_000, usedTotal: 24
    )

    private static var valueStep: MarketValueStep {
        let record = MarketFigureRecord(subjectID: UUID(), subjectKind: .owned, productID: 1, fetchedAt: now)
        record.medianCents = 1_240_000
        record.lowCents = 1_010_000
        record.highCents = 1_485_000
        record.p10Cents = 1_080_000
        record.p90Cents = 1_390_000
        record.count = 34
        return MarketValueStep(figure: MarketSnapshotValue(record: record))
    }

    /// Its picture is fetched as it is drawn, so the address is a local one.
    private static let stockPhoto = StockPhotoCandidate(
        id: 1, title: "File:Example.jpg",
        thumbnailURL: URL(filePath: "/dev/null"), storageURL: URL(filePath: "/dev/null"),
        attribution: StockPhotoAttribution(
            author: "An Example Photographer", licenseName: "CC BY-SA 4.0", sourceURL: URL(filePath: "/dev/null")
        )
    )
}
