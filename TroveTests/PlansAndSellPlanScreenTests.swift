import SwiftData
import SwiftUI
import Testing
import UIKit
@testable import Trove

/// The Plans tab and the Sell Plan as whole screens (`025` T017). Both have
/// their arrangement from pieces other suites measure; this is what is their
/// own.
@Suite("Plans and Sell Plan screens", .serialized)
struct PlansAndSellPlanScreenTests {
    private static let gutter = ThemeMetrics.standard.gutter

    // MARK: - Plans

    /// A row on either side starts with a picture at the gutter: a wish's outline
    /// on Active, and on the tint, as every owned item, on Completed.
    ///
    /// Its mutations: `isWanted` always true → red, Completed; no thumbnail on a
    /// completed row → red.
    @Test(arguments: [false, true], [UIUserInterfaceStyle.light, .dark])
    func aRowStartsWithItsPicture(isCompleted: Bool, mode: UIUserInterfaceStyle) async throws {
        let colors = mode == .light ? ThemeColors.light : .dark
        let host = try Self.plans()
        defer { host.close() }
        host.set(.large, mode)
        _ = try await host.texts(awaiting: ["3 ACTIVE"])
        if isCompleted { try await Self.showCompleted(on: host) }

        let row = try await Self.element(isCompleted ? "Hasselblad 80mm," : "Fuji X100V,", on: host).accessibilityFrame
        let picture = try Drawing(host.picture())
        // Just inside the tile's top edge, where no drawing reaches.
        let ground = picture.pixel(atX: Self.gutter + 28, y: row.midY - 21 + 3)
        #expect((Perceptual.distance(ground, colors.page) < 0.004) == !isCompleted, "the ground is \(ground)")
        let edge = picture.pixel(atX: Self.gutter + 28, y: row.midY - 21 + 0.5)
        #expect(Perceptual.distance(edge, colors.page) > 0.01, "nothing is drawn at the tile's edge")
    }

    /// A row is spoken as one: the name, its category, then each of the view
    /// model's lines.
    ///
    /// Its mutations: the lines dropped → red; the row as separate elements → red.
    @Test func aRowSaysItsNameAndItsCounts() async throws {
        let host = try Self.plans()
        defer { host.close() }
        host.set(.large)
        _ = try await host.texts(awaiting: ["3 ACTIVE"])
        let label = try await Self.element("Vox AC15,", on: host).accessibilityLabel
        #expect(label == "Vox AC15, Amps, 1 sold toward it, Covered")
    }

    /// Scrolled and switched, each side opens at its own first row, right under
    /// tabs that haven't moved.
    ///
    /// Its mutation: the list built anew for each side → red.
    @Test func eachSideOpensAtItsFirstRow() async throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        for number in 1...30 {
            let wanted = WishlistItem(name: "Mamiya \(number)")
            context.insert(wanted)
            SellPlanStore.create(for: wanted, at: .now + Double(number))
            guard number > 15 else { continue }
            try WishlistPurchaseStore.markBought(
                wanted, purchase: Purchase(date: .now + Double(number), priceCents: 100, location: nil, condition: .good), at: .now + Double(number), in: context
            )
        }
        let host = try ScreenHost(over: container, height: 812) {
            NavigationStack { PlansView(modelContext: context) }
        }
        defer { host.close() }
        host.set(.large)
        _ = try await host.texts(awaiting: ["15 ACTIVE"])

        func gap(to row: String) async throws -> CGFloat {
            let tab = try await Self.element("Completed", on: host).accessibilityFrame
            return try await Self.element(row, on: host).accessibilityFrame.minY - tab.maxY
        }
        let atRest = try await gap(to: "Mamiya 15")
        try host.scroll(to: 120)
        for (side, row, count) in [("Completed", "Mamiya 30", "15 COMPLETED"), ("Active", "Mamiya 15", "15 ACTIVE")] {
            _ = try await host.texts()
            let place = try await Self.element("Completed", on: host).accessibilityFrame
            #expect(try await Self.element(side, on: host).accessibilityActivate())
            _ = try await host.texts(awaiting: [count])
            let now = try await Self.element("Completed", on: host).accessibilityFrame
            #expect(abs(now.minY - place.minY) < 0.5, "\(side): the tabs moved from \(place) to \(now)")
            let opened = try await gap(to: row)
            #expect(abs(opened - atRest) < 0.5, "\(side): \(row) is \(opened) under the tabs, not \(atRest)")
        }
    }

    // MARK: - The figures

    /// Beside each other, the rules under the labels are level, though a label
    /// wraps, and 18 apart. At the largest size each is under the last.
    ///
    /// Its mutations: the columns aligned at their tops → red, three at
    /// `xxxLarge`; 18 as 12 → red; side by side at every size → red.
    @Test(arguments: [false, true], [DynamicTypeSize.large, .xxxLarge, .accessibility5])
    func theFiguresStandOnLevelRules(hasSales: Bool, size: DynamicTypeSize) async throws {
        let host = try Self.plan(hasSales: hasSales)
        defer { host.close() }
        host.set(size)
        _ = try await host.texts(awaiting: ["Vox AC15"])
        let labels = hasSales ? ["Selected, $", "Sold, $", "Estimated cost, $"] : ["Selected, $", "Estimated cost, $"]
        var frames: [CGRect] = []
        for label in labels {
            frames.append(try await Self.element(label, on: host).accessibilityFrame)
        }
        guard size != .accessibility5 else {
            #expect(zip(frames, frames.dropFirst()).allSatisfy { $1.minY >= $0.maxY + 15 && $1.minX == $0.minX }, "\(frames)")
            return
        }
        let picture = try Drawing(host.picture())
        let rules = frames.compactMap { frame in
            stride(from: frame.minY, to: frame.maxY, by: 1.0 / 3).first { y in
                stride(from: frame.minX + 1, to: frame.maxX - 1, by: 1).allSatisfy {
                    Perceptual.distance(picture.pixel(atX: $0, y: y), ThemeColors.light.rule) < 0.02
                }
            }
        }
        print("Sell Plan figures at \(size): \(frames), rules at \(rules)")
        // Read a third of a point at a time.
        #expect(rules.count == frames.count && rules.max()! - rules.min()! < 0.5, "the rules are at \(rules)")
        #expect(zip(frames, frames.dropFirst()).allSatisfy { abs($1.minX - $0.maxX - 18) < 0.5 }, "\(frames)")
    }

    /// Two figures are drawn large. Three are smaller, so that they fit without
    /// being shrunk.
    ///
    /// Its mutation: three at the size of two → red.
    @Test func threeFiguresAreSmallerThanTwo() async throws {
        var heights: [CGFloat] = []
        for hasSales in [false, true] {
            let host = try Self.plan(hasSales: hasSales)
            defer { host.close() }
            host.set(.large)
            let texts = try await host.texts(awaiting: ["$1,050"])
            heights.append(try #require(texts.first { $0.string == "$1,050" }).lineHeight)
        }
        #expect(abs(heights[1] / heights[0] - 23.0 / 36) < 0.03, "\(heights)")
    }

    /// Choosing the item that covers the cost turns the figure green, says so,
    /// checks the row, and moves nothing.
    ///
    /// Its mutations: no room kept for the longer caption → red, three figures;
    /// the figure in `ink` → red; the row given `false` → red.
    @Test(arguments: [false, true])
    func coveringTheCostMovesNothing(hasSales: Bool) async throws {
        let host = try Self.plan(hasSales: hasSales)
        defer { host.close() }
        host.set(.large)
        _ = try await host.texts(awaiting: ["Vox AC15"])

        func state() async throws -> (label: String, color: Color?, candidates: CGFloat, isChosen: Bool) {
            let selected = try await Self.element("Selected,", on: host)
            let picture = try Drawing(host.picture())
            let color = [ThemeColors.light.green, ThemeColors.light.ink].first { picture.box(of: $0, in: selected.accessibilityFrame) != nil }
            let row = try await Self.element("Contax T2,", on: host)
            return (
                selected.accessibilityLabel ?? "", color,
                try await Self.element("Sell candidates", on: host).accessibilityFrame.minY,
                row.accessibilityTraits.contains(.selected)
            )
        }
        let before = try await state()
        #expect(before.color == ThemeColors.light.ink && !before.label.contains("Covered") && !before.isChosen, "\(before)")

        #expect(try await Self.element("Contax T2,", on: host).accessibilityActivate())
        _ = try await host.texts(awaiting: ["$1,200"])
        let after = try await state()
        #expect(after.color == ThemeColors.light.green && after.label.contains("Covered") && after.isChosen, "\(after)")
        #expect(after.candidates == before.candidates, "\(before) became \(after)")
    }

    // MARK: - What was sold

    /// The section comes after the candidates, or after what an emptied plan
    /// says (`006` spec Decision 14), and in the record too. A row is spoken as
    /// one and says first that it is sold (criterion 16).
    ///
    /// Its mutations: the section over the candidates → red; the section only
    /// beside candidates → red, the emptied plan; the mark's sort priority gone
    /// → red.
    @Test(arguments: [HostedScreen.sellPlanWithSales, .sellPlanAllSold, .sellPlanCompleted])
    func whatWasSoldStandsLastAndSaysSoFirst(screen: HostedScreen) async throws {
        let (item, day, price, above) = switch screen {
        case .sellPlanWithSales: ("Blues Junior", "May 27, 2026", "$1,100", "Telecaster,")
        case .sellPlanAllSold: ("Fender Blues Junior IV", "May 28, 2026", "$600", SaleCopy.planEverythingSoldHeadline)
        default: ("Fender Blues Junior IV", "Apr 28, 2026", "$600", "Bought May 8, 2026")
        }
        let host = try await screen.host()
        defer { host.close() }
        host.set(.large)
        _ = try await host.texts(awaiting: [item])

        let row = try await Self.element("\(SaleCopy.soldMark), \(item), \(day), \(price)", on: host)
        let before = try await Self.element(above, on: host)
        #expect(before.accessibilityFrame.maxY <= row.accessibilityFrame.minY, "\(before.accessibilityFrame), \(row.accessibilityFrame)")
    }

    // MARK: - An empty plan

    /// With nothing to choose, what the plan says stands in the middle of the
    /// room under the section's title, and nothing scrolls.
    ///
    /// Its mutation: the page without its least height → red.
    @Test func anEmptyPlanStandsInTheMiddle() async throws {
        let container = try makeInMemoryContainer()
        let wanted = WishlistItem(name: "Leica M6", categoryPath: "Photography/Cameras", estimatedCostCents: 310_000)
        container.mainContext.insert(wanted)
        let host = try ScreenHost(over: container, height: 812) {
            NavigationStack { SellPlanView(modelContext: container.mainContext, wishlistItemID: wanted.id) }
        }
        defer { host.close() }
        host.set(.large)
        _ = try await host.texts(awaiting: ["Nothing to sell yet"])
        let title = try await Self.element("Sell candidates", on: host).accessibilityFrame
        let words = await host.elements().filter { $0.accessibilityFrame.minY > title.maxY }.map(\.accessibilityFrame)
        let last = try #require(words.map(\.maxY).max()), first = try #require(words.map(\.minY).min())
        let end = 812 - host.safeArea.bottom
        print("Empty plan: title \(title), words \(first) to \(last), room to \(end)")
        #expect(abs((first - title.maxY) - (end - last)) < 50, "\(first - title.maxY) over it, \(end - last) under it")
        #expect(try host.scrollRoom() < 1, "an empty plan scrolls")
    }

    // MARK: - Starting one with +

    /// + on Plans, a wish, and its plan is open once the sheet has gone. With no
    /// wish left the sheet gives way to the form for one, which ends on the
    /// Wishlist.
    ///
    /// Its mutations: `onStarted` not handed on → red, the first; `addWish` doing
    /// nothing → red, the second.
    @Test(arguments: [true, false])
    func plusStartsAPlanOrLeadsToAWish(hasWish: Bool) async throws {
        let container = try makeInMemoryContainer()
        if hasWish {
            container.mainContext.insert(WishlistItem(name: "Leica M6", categoryPath: "Photo/Cameras", estimatedCostCents: 310_000))
            try container.mainContext.save()
        }
        let host = try ScreenHost(over: container, height: 812) { ContentView() }
        defer { host.close() }
        func tap(_ start: String) async throws {
            var found: NSObject?
            for _ in 0..<30 where found == nil {
                found = await host.elements().first { $0.accessibilityLabel?.hasPrefix(start) == true && $0.accessibilityTraits.contains(.button) }
            }
            #expect(try #require(found, "no \(start)").accessibilityActivate())
        }

        try await tap("Plans")
        try await tap("Start a plan")
        if hasWish {
            try await tap("Leica M6, Soon")
            let texts = try await host.texts(awaiting: ["WANTED\u{00A0}· CAMERAS", "$3,100"]).map(\.string)
            #expect(texts.contains("WANTED\u{00A0}· CAMERAS"), "drawn are \(texts)")
        } else {
            try await tap("Add a wish")
            for _ in 0..<100 where host.textFields.count < 3 { try await Task.sleep(for: .milliseconds(20)) }
            let fields = host.textFields
            try #require(fields.count >= 3, "the form's fields are \(fields.map(\.accessibilityLabel))")
            for (field, text) in zip(fields, ["Leica M6", "Photo/Cameras", "3100"]) {
                field.typeWithoutTheSystemKeyboard()
                try #require(field.becomeFirstResponder())
                field.insertText(text)
                _ = await host.elements()
            }
            try await tap("Save to wishlist")
            let texts = try await host.texts(awaiting: ["1 WANTED · $3,100"]).map(\.string)
            #expect(texts.contains("1 WANTED · $3,100"), "drawn are \(texts)")
        }
    }

    // MARK: - Opening them

    private static func plans() throws -> ScreenHost {
        let container = try makeInMemoryContainer()
        try UITestSeed.plans(into: container.mainContext, now: .now)
        SellPlanStore.runCarryOver(in: container.mainContext, now: .now)
        return try ScreenHost(over: container, height: 812) {
            NavigationStack { PlansView(modelContext: container.mainContext) }
        }
    }

    private static func showCompleted(on host: ScreenHost) async throws {
        #expect(try await element("Completed", on: host).accessibilityActivate())
        _ = try await host.texts(awaiting: ["1 COMPLETED", "Hasselblad 80mm"])
    }

    /// One candidate, which alone covers the cost.
    private static func plan(hasSales: Bool) throws -> ScreenHost {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        let wanted = WishlistItem(name: "Vox AC15", categoryPath: "Music/Amps", estimatedCostCents: 105_000)
        context.insert(wanted)
        context.insert(Item(name: "Contax T2", categoryPath: "Photography/Cameras", currentValueCents: 120_000, desireToKeep: 2))
        SellPlanStore.create(for: wanted, at: .now)
        if hasSales {
            let sold = Item(name: "Blues Junior", categoryPath: "Music/Amps", currentValueCents: 30_000, desireToKeep: 2)
            context.insert(sold)
            try ItemSaleStore.markSold(
                sold, sale: Sale(date: .now, priceCents: 30_000, location: nil, note: nil), toward: wanted, at: .now, in: context
            )
        }
        try context.save()
        return try ScreenHost(over: container, height: 812) {
            NavigationStack { SellPlanView(modelContext: context, wishlistItemID: wanted.id) }
        }
    }

    private static func element(_ start: String, on host: ScreenHost) async throws -> NSObject {
        let elements = await host.elements()
        return try #require(
            elements.first { $0.accessibilityLabel?.hasPrefix(start) == true },
            "no \(start) in \(elements.compactMap(\.accessibilityLabel))"
        )
    }
}
