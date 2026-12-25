import Foundation
import SwiftData
import Testing
@testable import Trove

/// `025` G57 (plan §14 D15, criterion 17): a price as people paste it. What is
/// read is written out here, so nothing asks the code what it should say.
@Suite("Money entry")
struct MoneyEntryTests {
    private nonisolated static let us = "en_US", germany = "de_DE"

    private func read(_ text: String, in currencyCode: String = "USD", locale: String = us) throws -> MoneyEntry {
        try MoneyEntryFormat(currencyCode: currencyCode).locale(Locale(identifier: locale)).parse(text)
    }

    /// Its mutations: the sign not taken off → red; taken off in front alone →
    /// red; the spaces around it kept → red; a grouping separator read as the
    /// system does, and not dropped → red; the field's locale dropped → red, the
    /// German ones.
    @Test(arguments: [
        (us, "$1,200", "1200"), (us, "1,200 $", "1200"), (us, " $1,200.50 ", "1200.5"), (us, "1200", "1200"),
        (us, "$ 1,200", "1200"), (us, "\u{A0}$1,200\u{202F}", "1200"), (us, "1,200\u{A0}$", "1200"), (us, "$0", "0"),
        // Digits deleted from "1,200", from either end.
        (us, "1,20", "120"), (us, "$1,20", "120"), (us, "1,2", "12"), (us, "1,", "1"), (us, ",200", "200"), (us, "1,2,3", "123"),
        (us, "1,20.5", "120.5"), (us, "1.20", "1.2"),
        (us, "-5", "-5"), (us, "\u{2212}5", "-5"), (us, ".5", "0.5"), (us, "1.", "1"),
        (germany, "1.200 $", "1200"), (germany, "$1.200", "1200"), (germany, " 1.200,50 $ ", "1200.5"), (germany, "1200", "1200"),
        (germany, "1,20", "1.2"), (germany, "1.20", "120"), (germany, "1.2", "12"), (germany, "$1,20", "1.2"), (germany, "-5", "-5"),
        // A key stands for the separator none has.
        ("fr_FR", "1 200,50", "1200.5"), ("fr_FR", "1\u{202F}200", "1200"), ("de_CH", "1'200.50", "1200.5"), ("de_CH", "1\u{2019}200", "1200"),
    ])
    func whatIsPastedIsReadAsItsAmount(locale: String, text: String, amount: String) throws {
        #expect(try read(text, locale: locale) == .amount(try #require(Decimal(string: amount))))
    }

    /// Written as another country does. Read by the phone's own rules, each would
    /// save a wrong amount without a word.
    ///
    /// Its mutations: a grouping separator dropped after the decimal one too →
    /// red; three decimals taken → red; a separator that isn't the locale's
    /// dropped → red, the last two.
    @Test(arguments: [
        (us, "1.200,50"), (us, "$1.200,50"), (us, "1.2,3"), (us, "1.2.3"), (us, "1.200"), (us, "$1.200"), (us, "1.239"),
        (germany, "1,200.50"), (germany, "$1,200"), (germany, "1,200 $"), (germany, "1,200,000"),
        (us, "1 200"), ("fr_FR", "1.200"),
    ])
    func aFigureInAnotherCountrysHandIsKeptAsItIs(locale: String, text: String) throws {
        #expect(try read(text, locale: locale) == .unreadable(text))
    }

    /// What the field itself writes is always read back, wherever the phone is
    /// set to: a digit, a separator or a minus of its own must not be refused.
    ///
    /// Its mutations: the marks beside a minus kept → red; the digits held to 0
    /// to 9 → red; the grouping separators held to a comma and a dot → red.
    @Test func whateverTheFieldWritesItReads() throws {
        let amounts = ["0", "5", "0.05", "0.5", "12.3", "999.99", "1200", "1200.5", "1234567.89", "123456789", "-5", "-1200.25"]
            .compactMap { Decimal(string: $0) }
        #expect(amounts.count == 12)
        var refused: [String] = []
        for identifier in Locale.availableIdentifiers.sorted() {
            let format = MoneyEntryFormat(currencyCode: "USD", locale: Locale(identifier: identifier))
            for amount in amounts {
                let written = format.format(.amount(amount))
                if try format.parse(written) != .amount(amount) { refused.append("\(identifier) \(written)") }
            }
        }
        #expect(refused.isEmpty, "\(refused.count): \(refused.prefix(20))")
    }

    /// Kept as it was typed.
    ///
    /// Its mutations: what isn't part of a figure passed over → red; any currency's sign taken
    /// off → red, the euro and the pound; one sign taken off each end → red.
    @Test(arguments: [us, germany], [
        "€5", "1200 €", "€1,200", "£5", "5 £", "CA$5", "5 CA$", "US$5", "$", " $ ", "$$5", "$5$", "$€5",
        "12 or 13", "$1,200 obo", "1200 obo", "abc", "12abc", "1e3", "5%", "(5)", "$-", "-",
    ])
    func whatIsNoAmountInTheRecordsCurrencyIsKeptAsItIs(locale: String, text: String) throws {
        #expect(try read(text, locale: locale) == .unreadable(text))
    }

    /// The cents of ninety thousand of the greatest amount can be summed, and
    /// anything past it is kept as typed, up to figures no `Decimal` holds.
    ///
    /// Its mutations: no limit → red; the limit itself taken → red; only
    /// amounts over zero held to it → red.
    @Test func anAmountTooGreatToStoreIsKeptAsItIs() throws {
        #expect(try read("999,999,999,999.99") == .amount(Decimal(string: "999999999999.99")!))
        #expect(try read("-999,999,999,999.99") == .amount(Decimal(string: "-999999999999.99")!))
        let tooGreat = ["1,000,000,000,000", "$1,000,000,000,000", "-1,000,000,000,000"]
            + [17, 40, 200, 400].map { String(repeating: "9", count: $0) }
        for text in tooGreat {
            #expect(try read(text) == .unreadable(text))
        }

        let greatest = Money.cents(from: Decimal(string: "999999999999.99")!)
        #expect(greatest == 99_999_999_999_999)
        #expect(!greatest.multipliedReportingOverflow(by: 90_000).overflow)
    }

    /// The sign is the record's own, as its amounts are written.
    ///
    /// Its mutation: the dollar's sign for every currency → red.
    @Test(arguments: [
        ("EUR", "€1,200", true), ("EUR", "1,200 €", true), ("EUR", "$1,200", false), ("EUR", "1200 $", false),
        ("GBP", "£1,200", true), ("GBP", "€1,200", false), ("JPY", "¥1,200", true), ("JPY", "$1,200", false),
        ("CAD", "CA$1,200", true), ("CAD", "$1,200", false), ("CHF", "CHF 1,200", true), ("CHF", "€1,200", false),
        ("EUR", "1,200", true),
    ])
    func onlyTheRecordsOwnSignIsTaken(currencyCode: String, text: String, isRead: Bool) throws {
        #expect(try read(text, in: currencyCode) == (isRead ? .amount(1_200) : .unreadable(text)))
    }

    /// Nothing, and nothing but spaces, is an empty field.
    @Test(arguments: ["", " ", "\u{A0}"])
    func aBlankFieldIsEmpty(text: String) {
        #expect(throws: CocoaError.self) { try read(text) }
    }

    @Test func anAmountIsWrittenAsThePlainFigure() throws {
        let format = MoneyEntryFormat(currencyCode: "USD")
        #expect(format.locale(Locale(identifier: Self.us)).format(try read("$1,200.50")) == "1,200.5")
        #expect(format.locale(Locale(identifier: Self.germany)).format(.amount(1_200.5)) == "1.200,5")
        #expect(format.format(.unreadable("€5")) == "€5")
    }

    // MARK: - The record's currency reaches the form

    /// Every screen that opens a sale or a purchase hands on what the record is
    /// in, or a dollar sign would be taken for a euro price.
    ///
    /// Its mutation: `currencyCode:` dropped from any one factory → red, that one.
    @Test func everyFormIsInItsRecordsCurrency() throws {
        let container = try makeInMemoryContainer(), context = container.mainContext
        let item = Item(name: "Leica M6", purchasePriceCents: 290_000, currencyCode: "EUR", currentValueCents: 345_000)
        let wanted = WishlistItem(name: "Summicron", estimatedCostCents: 210_000, currencyCode: "EUR")
        context.insert(item)
        context.insert(wanted)
        SellPlanStore.create(for: wanted, at: .now)
        try context.save()

        let items = ItemListViewModel(modelContext: context), page = ItemDetailViewModel(modelContext: context, itemID: item.id)
        let plan = SellPlanViewModel(modelContext: context, wishlistItemID: wanted.id)
        let wishlist = WishlistViewModel(modelContext: context), wantedPage = WishlistDetailViewModel(modelContext: context, itemID: wanted.id)
        let plans = PlansViewModel(modelContext: context)
        items.load()
        page.load()
        plan.load()
        wishlist.load()
        wantedPage.load()
        plans.load()
        let row = try #require(plans.activeRows.first)

        #expect(ItemFormViewModel(modelContext: context, editing: item).currencyCode == "EUR")
        #expect(ItemFormViewModel(modelContext: context).currencyCode == "USD")
        #expect(WishlistFormViewModel(modelContext: context, editing: wanted).currencyCode == "EUR", "the wishlist's form")
        #expect(items.makeSaleFormViewModel(for: item).currencyCode == "EUR", "the Items list")
        #expect(page.makeSaleFormViewModel().currencyCode == "EUR", "the item's page")
        #expect(plan.makeSaleFormViewModel(for: item).currencyCode == "EUR", "a sale from the Sell Plan")
        #expect(plan.makePurchaseFormViewModel().currencyCode == "EUR", "a purchase from the Sell Plan")
        #expect(wishlist.makePurchaseFormViewModel(for: wanted).currencyCode == "EUR", "the Wishlist")
        #expect(wantedPage.makePurchaseFormViewModel().currencyCode == "EUR", "the wanted page")
        #expect(plans.makePurchaseFormViewModel(for: row).currencyCode == "EUR", "Plans")
    }

    /// The line under the price is in the price's currency.
    @Test func theComparisonIsInTheEntrysCurrency() {
        let form = PurchaseFormViewModel(estimatedCostCents: 240_000, lookingFor: nil, currencyCode: "EUR")
        form.price = 2_280
        #expect(form.comparisonLine == "€120 less than you estimated")
        form.priceEntry = .unreadable("$2,280")
        #expect(form.comparisonLine == nil, "text that can't be read is no price of nothing")
    }
}
