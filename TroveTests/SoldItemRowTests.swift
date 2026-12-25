import Foundation
import Testing
@testable import Trove

/// T015. What a Sold-side row says — criterion 7's "each row making unmistakable
/// whether it sold at a gain or at a loss and by how much". It says it in words
/// alone: that it takes no color is `GainOrLossTests`' to guard.
///
/// The words are read off the row's own composed lines rather than off
/// `SaleCopy` directly, so a row that started composing its own wording fails
/// here.
@Suite("Sold item row")
@MainActor
struct SoldItemRowTests {
    // MARK: - What the row says (Decision 11)

    /// A sale under what was paid reads the loss and its amount, in words.
    ///
    /// **Mutation:** gate `SaleCopy.rowOutcome` on `deltaCents > 0` only
    /// (rather than `!= 0`) → a loss reads "At cost" → red.
    @Test func aRowOverALossReadsTheLossAndItsAmount() throws {
        let row = SoldItemRow(item: sold(paid: 69_000, price: 54_000))

        #expect(row.outcomeText == "Loss $150 vs paid")
    }

    @Test func aRowOverAGainReadsTheGainAndItsAmount() throws {
        let row = SoldItemRow(item: sold(paid: 85_000, price: 120_000))

        #expect(row.outcomeText == "Gain $350 vs paid")
    }

    /// In the item's own currency, as its price is and as its page has it.
    /// **Mutation:** the row not handing its currency on → red.
    @Test func aRowKeepsToTheItemsCurrency() {
        let item = sold(paid: 85_000, price: 120_000)
        item.currencyCode = "EUR"
        let row = SoldItemRow(item: item)

        #expect(row.priceText == "€1,200" && row.outcomeText == "Gain €350 vs paid")
    }

    /// The one outcome with no figure in it — breaking even is not a loss
    /// (`GainOrLoss`'s boundary), and the row says so in words.
    @Test func aRowOverEqualFiguresReadsAtCost() throws {
        let row = SoldItemRow(item: sold(paid: 66_000, price: 66_000))

        #expect(row.outcomeText == "At cost")
    }

    /// Among sales alone it is short and signed, in the item's currency. One that
    /// rounds to nothing is no gain and no loss.
    ///
    /// Its mutation: "+$0" for one of 40 cents → red.
    @Test(arguments: [
        (85_000, "USD", "+$350", GainOrLoss.gain), (135_000, "EUR", "\u{2212}\u{2060}€150", GainOrLoss.loss),
        (120_000, "USD", "At cost", GainOrLoss.neither), (119_960, "USD", "At cost", GainOrLoss.neither),
    ])
    func amongSalesTheOutcomeIsSigned(paid: Int, currency: String, text: String, kind: GainOrLoss) {
        let item = sold(paid: paid, price: 120_000)
        item.currencyCode = currency
        #expect(SoldItemRow(item: item, isAmongSales: true).signedOutcome == .init(text: text, kind: kind))
    }

    /// The sale's month and place, and not the purchase's, years before. Without
    /// a place the month stands alone.
    ///
    /// Its mutations: the purchase's date → red; the comma left with no place →
    /// red.
    @Test(arguments: [("eBay", "Sold Jun 2026, eBay"), ("A friend", "Sold Jun 2026, A friend"), (nil, "Sold Jun 2026"), ("", "Sold Jun 2026")])
    func theRowSaysWhenAndWhereItSold(place: String?, line: String) throws {
        let row = SoldItemRow(item: sold(
            paid: 85_000,
            price: 120_000,
            purchased: date(year: 2019, month: 4, day: 2),
            soldOn: date(year: 2026, month: 6, day: 12),
            place: place
        ))

        #expect(row.saleLine == line)
    }

    /// The figure is what it sold for. The item also carries a current value,
    /// which is the figure an Owned row would show and the wrong one here.
    @Test func theRowShowsTheSalePriceAndNotTheValueOrTheCost() throws {
        let item = sold(paid: 85_000, price: 120_000)
        item.setCurrentValue(99_900, at: item.updatedAt)

        #expect(SoldItemRow(item: item).priceText == "$1,200")
    }

    /// An item with no sale has no business on this side, and reaching the row
    /// with one anyway draws the name alone rather than inventing a sale —
    /// `Item.sale` is optional by type, so the case exists whether or not the
    /// list can produce it.
    @Test func anUnsoldItemDrawsNoSaleLines() throws {
        let row = SoldItemRow(item: Item(name: "Leica M6", purchasePriceCents: 290_000))

        #expect(row.saleLine == nil)
        #expect(row.priceText == nil)
        #expect(row.outcomeText == nil)
    }

    // MARK: - Fixtures

    private func sold(
        paid: Int,
        price: Int,
        purchased: Date = Date(timeIntervalSince1970: 1_500_000_000),
        soldOn: Date = Date(timeIntervalSince1970: 1_780_000_000),
        name: String = "Technics SL-1200",
        place: String? = "eBay"
    ) -> Item {
        let item = Item(
            name: name,
            categoryPath: "Audio/Turntables",
            purchasePriceCents: paid,
            purchaseDate: purchased
        )
        item.sale = Sale(date: soldOn, priceCents: price, location: place, note: nil)
        return item
    }

    private func date(year: Int, month: Int, day: Int) -> Date {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        components.hour = 12
        return Calendar.current.date(from: components) ?? Date(timeIntervalSince1970: 0)
    }
}
