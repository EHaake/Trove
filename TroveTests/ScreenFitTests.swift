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
/// A screen not yet converted lists the texts it shortens as known issues, by
/// name, so a new one is red, and so is one that has been fixed and not taken
/// off. Its mutations: `lineLimit(1)` on a name that wraps → red; the Overview's
/// total without its scale factor → red; a row's `lineLimit(1)`
/// removed → red, as fixed; a screen drawn over an empty store → red; a sheet's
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

                let shortened = Set(texts.filter(\.isShortened).map(\.string))
                let issues = screen.knownIssues.filter { $0.sizes.contains(size) }
                let known = Set(issues.flatMap(\.texts))
                let new = shortened.subtracting(known)
                let fixed = known.subtracting(shortened)
                #expect(new.isEmpty, "\(place): shortened")
                #expect(fixed.isEmpty, "\(place): no longer shortened, so take it off the known issues")
                if !issues.isEmpty {
                    withKnownIssue("\(place): \(issues.map(\.description).joined(separator: "; "))") {
                        #expect(shortened.isEmpty)
                    }
                }
            }
        }
    }
}

/// Every screen Trove has, over the example collection (`UITestSeed.look`),
/// the one with asking prices (`UITestSeed.sellPlan`), or nothing.
///
/// The Plans tab's Completed side isn't here: the tab always opens on Active
/// and only a tap changes it. Its rows are the Active side's.
enum HostedScreen: CaseIterable {
    case overview, overviewOfACategory, overviewWithAskingPrices, overviewEmpty
    case items, itemsSold, itemsWithAskingPrices, itemsEmpty
    case itemsNoMatch, itemsNoneInCategory, itemsAllValued, itemsNoneSold, itemsAllSold, itemsSyncing
    case itemPage, itemPageUnvalued, itemPagePaidNothing, itemPageSold, itemPageWithAskingPrice, itemPageRefreshDue, itemPageStockPhoto, itemPageLongName
    case itemForm, itemFormLongName, itemFormNew, itemFormRejected
    case saleSheet, saleSheetEmpty, saleSheetRejected, purchaseSheet, purchaseSheetEmpty, purchaseSheetRejected
    case wishlist, wishlistByHowSoon, wishlistEmpty, wishlistNoMatch, wishlistWithAskingPrice
    case wantedPage, wantedPageWithAskingPrice
    case wantedForm, wantedFormNew, wantedFormRejected
    case plans, plansEmpty, sellPlan, sellPlanCompleted, sellPlanWithAskingPrices, sellPlanOfKeepers
    case settings, importReview
    case marketNotice, marketSearch, marketSearchEmpty, marketSearchFailed, marketFetching, marketValue
    case photoNotice, photoSearch, photoSearchEmpty

    static let sizes: [DynamicTypeSize] = [.large, .xxxLarge, .accessibility5]

    /// Texts the screen has at every size, from its top to its end.
    var expected: [String] {
        let longName = UITestSeed.lookLongName
        return switch self {
        case .overview: ["8 ITEMS · 3 CATEGORIES", "Trove", "$21,680", "$19,748", "+$1,932", "1 item not yet valued", "2 items · $2,050", "−\u{2060}$899 vs paid", "1 active sell plan", "By value", "Photography", "Audio", "03"]
        case .overviewOfACategory: ["Photography\u{00A0}→ Cameras\u{00A0}→ Medium format", "$1,234,567", "$1,102,950", "+$131,617", "Digital backs"]
        case .overviewWithAskingPrices: ["Trove", "Market · $2,170 · 3 of 4 items", "Music"]
        case .overviewEmpty: ["Trove", "Nothing tracked yet", "Add an item"]
        case .items:
            ["Items", "Search name or serial", longName, "Hasselblad 500C/M", "Olympus OM-1", "Sennheiser HD 800 S", "Vox AC15 Custom",
             "Rega Planar 3", "Leica Noctilux-M 50mm f/0.95 ASPH.", "Contax T2", "$12,400", "Not yet valued",
             "Medium format, Keep\u{00A0}5", "Headphones, Keep\u{00A0}1", "+$1,500 vs paid", "−\u{2060}$749 vs paid", "01", "07"]
        case .itemsSold: ["Items", "Fender Blues Junior IV", "$600", "Sold Apr 28, 2026", "Gain $150 vs paid", "Canon EOS R6", "$1,450", "01", "02"]
        case .itemsWithAskingPrices: ["Items", "Telecaster", "Blues Junior", "Squier Classic Vibe", "NT1-A"]
        case .itemsEmpty: ["Items", "No gear yet", "Add an item"]
        case .itemsNoMatch: ["Items", "All", "No matches for \u{201C}nikon\u{201D}", "Clear search"]
        case .itemsNoneInCategory: ["Items", "All", "Nothing in this category", "Show all items"]
        case .itemsAllValued: ["Items", "Not yet valued", "Everything has a value"]
        case .itemsNoneSold: ["Items", "0 SOLD · $0", SaleCopy.nothingSoldHeadline, SaleCopy.nothingSoldDetail]
        case .itemsAllSold: ["Items", SaleCopy.everythingSoldHeadline, SaleCopy.everythingSoldDetail]
        case .itemsSyncing: ["Items", "Catching up with iCloud"]
        case .itemPage: ["PHOTOGRAPHY\u{00A0}· CAMERAS\u{00A0}· MEDIUM FORMAT", "Hasselblad 500C/M", "YOUR VALUE", "$3,850", "+$900 since you paid $2,950", "KEEP", "Never selling", "1", "5", "Never offered up. This one stays.",
                          "UP 1 348 221", "A camera fair, from its second owner"]
        case .itemPageUnvalued: ["Olympus OM-1", "Find a photo…", "YOUR VALUE", "Not yet valued", "You paid $180", "On the fence", "Won't appear in a sell plan until it has a value."]
        case .itemPagePaidNothing: ["Kodak Retina IIIc", "YOUR VALUE", "$300", "You paid nothing for it"]
        case .itemPageSold: ["Fender Blues Junior IV", "SOLD FOR", "SOLD", "$600", "Gain $150 vs paid", "Apr 28, 2026 · Reverb", "Worth now", "Not yet valued", "Paid", "$450", "KEEP", "Leaning sell", "2", "Sold with the cover and the footswitch."]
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
            ["3 WANTED · $6,159", "Wishlist", "Search wishlist", "Leica M6", "$3,100", "Nikon NIKKOR Z 70-200mm f/2.8 VR S", "$2,299", "Roland JC-120",
             "Cameras, Next", "Lenses, Soon", "Amps, Someday", "01", "03"]
        case .wishlistByHowSoon: ["Wishlist", "How soon", "Leica M6", "Nikon NIKKOR Z 70-200mm f/2.8 VR S", "Roland JC-120"]
        case .wishlistEmpty: ["Wishlist", "Nothing on the list yet", "Add something you want"]
        case .wishlistNoMatch: ["Wishlist", "All", "No matches for \u{201C}nikon d\u{201D}", "Clear search"]
        case .wishlistWithAskingPrice: ["1 WANTED · $2,400", "Summicron 35mm f/2", "Lenses, Soon", "$2,400"]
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
        case .plans: ["Plans", "Leica M6", "3 items set aside"]
        case .plansEmpty: ["Plans", "Nothing on your wishlist"]
        case .sellPlan:
            ["Leica M6", "$3,100", "$3,330", "LOWEST KEEP FIRST", longName, "Electric, Keep\u{00A0}2", "Sennheiser HD 800 S", "Vox AC15 Custom", "Rega Planar 3", "Contax T2"]
        case .sellPlanCompleted: ["Contax T2", "Fender Blues Junior IV", "$600"]
        case .sellPlanWithAskingPrices: ["Summicron 35mm f/2", "Telecaster", "$1,400 on Reverb", "NT1-A"]
        case .sellPlanOfKeepers: ["Leica M6", "Everything's a keeper", "Sell plans draw from gear you've rated Keep 3 or lower. Nothing is, right now."]
        case .settings:
            ["Settings", "APPEARANCE", "Automatic", "Light", "Dark", "Export All as CSV…", "Wishlist Template…", MarketCopy.refreshAll,
             "ICLOUD", "iCloud isn't available", "Delete All Items…", DeleteAllCopy.footer, "Trove", MarketCopy.attribution, "Privacy policy"]
        case .importReview:
            [ImportCopy.noticeMessage(for: .collectionChanged), "Import this file?", "UPDATED", longName, "Current value", "Was $1,650", "Now $1,700",
             "ADDED", "Minolta CLE", "Row 7 — no name", "Not used: Shelf."]
        case .marketNotice: ["Find on Reverb", MarketCopy.noticeBody, "Continue", "Not now", "See the privacy policy"]
        case .marketSearch: ["Find on Reverb", "Cancel", "Telecaster", longName, "Fender", "Lowest used asking price $1,200", "24 listed", "View on Reverb"]
        case .marketSearchEmpty: ["Find on Reverb", "Cancel", "No matches for “Telecaster” on Reverb", MarketCopy.noCandidatesDetail]
        case .marketSearchFailed: ["Find on Reverb", "Cancel", MarketCopy.rateLimited, "Try again"]
        case .marketFetching: ["Find on Reverb", longName, "Fetching asking prices…"]
        case .marketValue:
            ["Set your value", "On Reverb · \(longName) · 1975", "$12,400", "34 listed", "$10,100–$14,850", "$10,800", "median", "$13,900",
             MarketCopy.valueGuidance, "Use $12,400 as my value", "Not now"]
        case .photoNotice: ["Choose a photo", StockPhotoCopy.noticeBody, "Continue", "Not now", "See the privacy policy"]
        case .photoSearch: ["Choose a photo", "Cancel", "Leica M6", "An Example Photographer", "CC BY-SA 4.0"]
        case .photoSearchEmpty: ["Choose a photo", "Cancel", StockPhotoCopy.emptyState, "Search again"]
        }
    }

    private static let longPlace = "A camera fair in Leipzig, from its second owner"

    /// Texts a screen shortens now, and why. The task that converts the screen
    /// takes them off; `025` T020 leaves none.
    struct KnownIssue: CustomStringConvertible {
        let reason: String
        let texts: [String]
        let sizes: [DynamicTypeSize]

        init(_ reason: String, _ texts: [String], at sizes: [DynamicTypeSize]) {
            self.reason = reason
            self.texts = texts
            self.sizes = sizes
        }

        var description: String { "\(reason) (\(texts.joined(separator: ", ")))" }
    }

    var knownIssues: [KnownIssue] {
        let longName = UITestSeed.lookLongName
        let all = Self.sizes
        let grown: [DynamicTypeSize] = [.xxxLarge, .accessibility5]
        let largest: [DynamicTypeSize] = [.accessibility5]

        let name = "a row holds its name to one line"
        let category = "a row holds its category to one line"

        return switch self {
        case .plans:
            [KnownIssue(category, ["PHOTOGRAPHY · CAMERAS"], at: largest)]
        case .sellPlan:
            [KnownIssue(name, [longName], at: all),
             KnownIssue(name, ["Sennheiser HD 800 S"], at: grown),
             KnownIssue(name, ["Vox AC15 Custom", "Contax T2", "Rega Planar 3"], at: largest)]
        case .sellPlanCompleted:
            [KnownIssue(name, ["Fender Blues Junior IV"], at: all),
             KnownIssue("a sale holds its price to one line", ["$600"], at: largest),
             KnownIssue("a sale holds its date to one line", ["Apr 28, 2026"], at: grown)]
        case .sellPlanWithAskingPrices:
            [KnownIssue(name, ["Squier Classic Vibe", "Blues Junior", "Telecaster"], at: largest),
             KnownIssue("the asking price is held to one line", ["$170 on Reverb", "$600 on Reverb", "$1,400 on Reverb"], at: largest)]
        default: []
        }
    }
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
        case .overviewEmpty, .itemsEmpty, .itemsNoneSold, .itemsSyncing, .wishlistEmpty, .plansEmpty: break
        case .itemsAllSold:
            let item = Item(name: "Fender Blues Junior IV", purchasePriceCents: 45_000)
            context.insert(item)
            try ItemSaleStore.markSold(
                item, sale: Sale(date: Self.now, priceCents: 60_000, location: nil, note: nil), toward: nil, at: Self.now, in: context
            )
        case .itemPagePaidNothing:
            context.insert(Item(name: "Kodak Retina IIIc", categoryPath: "Photography/Cameras", purchasePriceCents: 0, currentValueCents: 30_000))
            try context.save()
        case .sellPlanOfKeepers:
            context.insert(Item(name: "Contax T2", purchasePriceCents: 80_000, currentValueCents: 120_000, desireToKeep: 5))
            context.insert(WishlistItem(name: "Leica M6", estimatedCostCents: 310_000))
            try context.save()
        case .overviewWithAskingPrices, .itemsWithAskingPrices, .itemsAllValued, .itemPageWithAskingPrice, .sellPlanWithAskingPrices, .wishlistWithAskingPrice, .wantedPageWithAskingPrice:
            try UITestSeed.sellPlan(into: context, now: .now)
            if self == .wishlistWithAskingPrice || self == .wantedPageWithAskingPrice { try Self.recordAnAskingPrice(in: context) }
        // Past the thirty days a figure is shown for.
        case .itemPageRefreshDue: try UITestSeed.sellPlan(into: context, now: .now - 40 * 24 * 60 * 60)
        // With a total too long for its line at the largest size.
        case .overviewOfACategory:
            try UITestSeed.look(into: context, now: Self.now)
            context.insert(Item(
                name: "Phase One IQ4", categoryPath: "Photography/Cameras/Medium format/Digital backs",
                purchasePriceCents: 110_000_000, currentValueCents: 123_071_700
            ))
            try context.save()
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
        case .overview, .overviewWithAskingPrices, .overviewEmpty:
            return try page(DashboardView(modelContext: context))
        case .overviewOfACategory:
            return try page(DashboardView(modelContext: context, scope: "Photography/Cameras/Medium format"))
        case .items, .itemsWithAskingPrices, .itemsEmpty, .itemsAllSold:
            return try page(ItemListView(modelContext: context))
        case .itemsSold, .itemsNoneSold:
            router.showSoldItems()
            return try page(ItemListView(modelContext: context))
        case .itemsNoneInCategory:
            router.showItems(inCategory: "Music/Basses")
            return try page(ItemListView(modelContext: context))
        case .itemsAllValued:
            router.showUnvaluedItems()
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
        case .sellPlan, .sellPlanOfKeepers: return try sellPlan("Leica M6")
        case .sellPlanCompleted: return try sellPlan("Contax T2")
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
