import SwiftData
import SwiftUI
import Testing
import UIKit
@testable import Trove

/// The item form as the phone draws it (`025` plan §14 D8). The numbers are the
/// prototype's (`style.css`), from the top of the sheet.
@Suite("Item form screen", .serialized)
struct ItemFormScreenTests {
    private static let window: CGFloat = 844

    private func open(_ item: Item?, height: CGFloat = window) throws -> ScreenHost {
        let container = try makeInMemoryContainer()
        if let item { container.mainContext.insert(item) }
        return try ScreenHost(over: container, inSheet: true, height: height) {
            NavigationStack { ItemFormView(modelContext: container.mainContext, editing: item) }
        }
    }

    private func item() -> Item {
        Item(name: "Leica M6", categoryPath: "Photography/Cameras", purchasePriceCents: 222_200, notes: "Meter serviced in 2023.")
    }

    private func scrolled(_ host: ScreenHost, to distance: CGFloat) async throws -> Drawing {
        try host.scroll(to: min(distance, host.scrollRoom()))
        _ = try await host.texts()
        return try Drawing(host.picture())
    }

    /// Where the sheet starts, once it has stopped coming up: the first of its
    /// ground in the middle of the phone. Its last points take it many frames
    /// each, more of them on a busy machine, so it has to hold still for a second.
    private func top(of host: ScreenHost, on ground: Color) async throws -> CGFloat {
        let heights = stride(from: 1.0 / 6, to: Self.window / 2, by: 1.0 / 3)
        let clock = ContinuousClock()
        var previous: CGFloat?, since = clock.now
        for _ in 0..<200 {
            let drawing = try Drawing(host.picture())
            let top = heights.first { Perceptual.distance(drawing.pixel(atX: 187.5, y: $0), ground) < 0.01 }
            if top != previous { (previous, since) = (top, clock.now) }
            if let top, clock.now - since >= .seconds(1) { return top - 1.0 / 6 }
            try await Task.sleep(for: .milliseconds(50))
        }
        throw NeverAtRest()
    }

    private struct NeverAtRest: Error {}

    /// Editing leads with the photos: a 118 × 88.5 tile, 10, and the outlined one
    /// that adds, which starts where the values do. The bar stands still while the form scrolls, and gets its line
    /// then. Save is 22 under Notes' rule, the one that crosses the page.
    ///
    /// Its mutations: the photos under More details → red; the tile at its old
    /// size → red, against the values too; the line at rest → red; the header scrolled with the form →
    /// red; Notes laid out as a row → red; a rule of the bar's own → red; the
    /// chips' or the tiles' margin left out of their scroll → red.
    @Test(arguments: [UIUserInterfaceStyle.light, .dark])
    func editingLooksAsThePrototypeDoes(mode: UIUserInterfaceStyle) async throws {
        let colors: ThemeColors = mode == .light ? .light : .dark
        let gutter: CGFloat = 26, right = ScreenHost.width - gutter
        let host = try open(item())
        defer { host.close() }
        host.set(.large, mode)
        _ = try await host.texts(awaiting: ["Edit item", "Save"])

        let top = try await top(of: host, on: colors.raise)
        let rest = try await scrolled(host, to: 0)
        func part(_ x: ClosedRange<CGFloat>, _ y: ClosedRange<CGFloat>) -> CGRect {
            CGRect(x: x.lowerBound, y: top + y.lowerBound, width: x.upperBound - x.lowerBound, height: y.upperBound - y.lowerBound)
        }
        let title = try #require(rest.box(of: colors.ink, in: part(0...200, 20...54)), "no title")
        #expect(abs(title.minX - gutter) < 1.5 && abs(title.minY - top - 30.5) < 1, "the title is at \(title)")
        let cancel = try #require(rest.box(of: colors.ink, in: part(250...375, 20...60)), "no Cancel")
        #expect(abs(cancel.maxX - right) < 2 && abs(cancel.midY - top - 40.75) < 1.5, "Cancel is at \(cancel)")

        let brass = try #require(colors.tints[.brass])
        let tile = try #require(rest.box(of: brass.tile, in: part(0...149, 85...195)), "no drawing")
        #expect(abs(tile.minX - gutter) < 0.7 && abs(tile.width - 118) < 0.7 && abs(tile.height - 88.5) < 0.7, "the tile is \(tile)")
        #expect(abs(tile.minY - top - 99) < 1, "the tile is \(tile.minY - top) down the sheet")
        let add = try #require(rest.box(of: colors.rule, in: part(149...300, 85...195)), "no Add photo")
        #expect(abs(add.minX - tile.maxX - 10) < 0.7 && abs(add.width - tile.width) < 0.7 && abs(add.height - tile.height) < 0.7, "Add photo is \(add)")
        let field = try #require(host.textField, "no Name field")
        let values = field.convert(field.bounds, to: nil).minX
        #expect(abs(add.minX - values) <= 0.5, "Add photo starts at \(add.minX), and the values at \(values)")

        // The one chip, chosen. Its row reaches the screen's edges.
        let chip = try #require(rest.box(of: colors.tint, in: part(0...ScreenHost.width, 240...440)), "no chip")
        #expect(abs(chip.minX - gutter) < 0.7, "the first chip is at \(chip)")

        // Beside the name, in the gutter.
        let line = part(0...24, 60...85)
        #expect(rest.box(of: colors.rule, in: line) == nil, "a line under the header at rest")
        let started = try await scrolled(host, to: 200)
        let hairline = try #require(started.box(of: colors.rule, in: line), "no line under the header once scrolled")
        let across = stride(from: 0.5, to: ScreenHost.width, by: 1).allSatisfy {
            Perceptual.distance(started.pixel(atX: $0, y: hairline.midY), colors.rule) < 0.02
        }
        #expect(across && hairline.height < 1.1, "it is \(hairline)")
        #expect(started.box(of: colors.ink, in: part(0...200, 20...54)) == title, "the title moved with the form, from \(title) to \(String(describing: started.box(of: colors.ink, in: part(0...200, 20...54))))")

        let end = try await scrolled(host, to: .infinity)
        let save = try #require(end.box(of: colors.brass, in: part(0...20 + right, 500...Self.window - top)), "no Save")
        #expect(abs(save.minX - gutter) < 0.7 && abs(save.maxX - right) < 0.7 && abs(save.height - 48) < 0.7, "Save is \(save)")
        let above = CGRect(x: 0, y: save.minY - 60, width: ScreenHost.width, height: 59)
        let rule = try #require(end.box(of: colors.rule, in: above), "Notes has no rule")
        #expect(rule.minX == gutter && rule.maxX == right && rule.height < 1.1, "Notes' rule is \(rule)")
        #expect(abs(save.minY - rule.maxY - 22) < 0.7, "Save is \(save.minY - rule.maxY) under it")
    }

    /// At the largest size the bar at the bottom is Save alone and the header
    /// goes up with the form, so a small phone has room left for a field.
    ///
    /// Its mutations: the header pinned at every size → red; the sentence left
    /// in the bar → red.
    @Test func onlySaveIsPinnedAtTheLargestSize() async throws {
        let colors = ThemeColors.light
        let host = try open(item(), height: 667)
        defer { host.close() }
        host.set(.accessibility5)
        _ = try await host.texts(awaiting: ["Edit item", "Save"])

        func place(of label: String) async throws -> CGFloat {
            try #require(await host.elements().first { $0.accessibilityLabel == label }, "no \(label)").accessibilityFrame.minY
        }
        let before = (try await place(of: "Cancel"), try await place(of: "Save changes"))
        let drawing = try await scrolled(host, to: 100)
        let after = (try await place(of: "Cancel"), try await place(of: "Save changes"))
        #expect(abs(before.0 - after.0 - 100) < 1, "Cancel went from \(before.0) to \(after.0)")
        #expect(before.1 == after.1)

        let save = try #require(drawing.box(of: colors.brass, in: CGRect(x: 26, y: 400, width: 300, height: 267)))
        let foot = drawing.size.height - host.safeArea.bottom - save.maxY
        #expect(abs(foot - 10) < 1, "\(foot) pt under Save")
    }

    /// A new item has no photos in the way: they are under More details.
    /// Its mutation: the photos first in both → red.
    @Test func addingStartsWithTheName() async throws {
        let host = try open(nil)
        defer { host.close() }
        let closed = try await host.texts(awaiting: ["Add item", "Leica M6"]).map(\.string)
        #expect(!closed.contains("Add photo") && !closed.contains(StockPhotoCopy.findAPhoto))

        let more = try #require(await host.elements().first { $0.accessibilityLabel == "Show more details" })
        #expect(more.accessibilityActivate())
        let open = try await host.texts(awaiting: ["Add photo"]).map(\.string)
        #expect(open.contains("Add photo") && open.contains("PHOTOS") && open.contains(StockPhotoCopy.findAPhoto))
    }

    /// A refused Save at an ordinary size brings the field into view, and moves
    /// the form no further than that. The sentence stays under Save.
    ///
    /// Its mutations: no scroll → red; the field brought to the middle → red.
    @Test func aRefusedSaveScrollsToItsFieldAndNoFurther() async throws {
        let item = item()
        item.name = ""
        let host = try open(item, height: 667)
        defer { host.close() }
        _ = try await host.texts(awaiting: ["Edit item", "Save"])
        func name() throws -> CGRect {
            let field = try #require(host.textField)
            return field.convert(field.bounds, to: nil)
        }
        let atTop = try name()
        try host.scroll(to: 40)
        _ = try await host.texts()
        let shown = try name()
        #expect(abs(atTop.minY - shown.minY - 40) < 1)

        let save = try #require(await host.elements().first { $0.accessibilityLabel == "Save changes" })
        #expect(save.accessibilityActivate())
        _ = try await host.texts(awaiting: ["NEEDS NAME"])
        #expect(try name() == shown, "the field was on the screen, and the form moved")

        try host.scroll(to: host.scrollRoom())
        _ = try await host.texts()
        #expect(try name().maxY < 0, "Name can't leave the screen, so this says nothing")
        #expect(save.accessibilityActivate())
        let texts = try await host.texts(awaiting: ["NEEDS NAME"]).map(\.string)
        #expect(texts.contains("NEEDS NAME") && !texts.contains("name"))
        let header = try #require(await host.elements().first { $0.accessibilityLabel == "Edit item" }).accessibilityFrame.maxY
        // The scroll is animated: read it once it has stopped.
        var end = try name()
        for _ in 0..<40 {
            try await Task.sleep(for: .milliseconds(100))
            let next = try name()
            if next == end { break }
            end = next
        }
        #expect(end.minY > header && end.minY < header + 40, "Name is at \(end), and the header ends at \(header)")
    }

    /// G52, through the field itself: text no amount can be read from stays in
    /// it, in use and at rest, and refuses the Save. It was dropped as the form
    /// drew itself again, and the Save took the stored value away.
    ///
    /// Its mutations: either field back on its `amount` → red, that one; the
    /// `isInvalid` of either without its unreadable case → red, once typed in.
    @Test(arguments: ["Price paid", "Current value"], ["abc", "€1,200"])
    func anAmountThatCantBeReadStaysInItsField(label: String, typed: String) async throws {
        let item = item()
        item.setCurrentValue(345_000, at: .now)
        let host = try open(item, height: 1_600)
        defer { host.close() }
        _ = try await host.texts(awaiting: ["2,222", "3,450", "Save"])
        let field = try #require(host.textFields.first { $0.text == (label == "Price paid" ? "2,222" : "3,450") })
        let name = try #require(host.textField)
        field.typeWithoutTheSystemKeyboard()
        #expect(field.becomeFirstResponder())
        field.selectAll(nil)
        field.insertText(typed)
        _ = try await host.texts()
        #expect(field.text == typed)

        let save = try #require(await host.elements().first { $0.accessibilityLabel == "Save changes" })
        #expect(save.accessibilityActivate())
        let sentence = label == "Price paid" ? "NEEDS A PRICE IN NUMBERS ONLY" : "NEEDS A VALUE IN NUMBERS ONLY"
        let refused = try await host.texts(awaiting: [sentence]).map(\.string)
        #expect(refused.contains(sentence))
        #expect(field.text == typed, "the refused field holds \(field.text ?? "")")
        #expect(item.purchasePriceCents == 222_200 && item.currentValueCents == 345_000)

        field.insertText("d")
        name.typeWithoutTheSystemKeyboard()
        #expect(name.becomeFirstResponder())
        let atRest = try await host.texts(awaiting: [typed + "d"]).map(\.string)
        #expect(atRest.contains(typed + "d") && field.text == typed + "d", "at rest it holds \(field.text ?? "")")
        let foot = field.convert(field.bounds, to: nil).maxY
        let rule = try Drawing(host.picture()).box(of: ThemeColors.light.red, in: CGRect(x: 30, y: foot, width: 60, height: 20))
        #expect(rule.map { $0.width == 60 } == true, "no red rule under it")
    }

    /// Text, category, both money fields and the year: a value that can't be
    /// saved turns that field's rule red, whatever kind it is.
    ///
    /// Its mutations: any one field's `isInvalid` dropped → red.
    @Test(arguments: [UIUserInterfaceStyle.light, .dark])
    func everyKindOfFieldTurnsRedWhenItIsRejected(mode: UIUserInterfaceStyle) async throws {
        let colors: ThemeColors = mode == .light ? .light : .dark
        let host = try open(Item(name: "", purchasePriceCents: -100, currentValueCents: -100, year: 12), height: 1_600)
        defer { host.close() }
        host.set(.large, mode)
        _ = try await host.texts(awaiting: ["Save"])

        func redRules() throws -> Int {
            let drawing = try Drawing(host.picture())
            // Past the first letters and before the rule's end, over the sentence.
            let isRed = stride(from: 1.0 / 6, to: 1_480, by: 1.0 / 3).map { y in
                [30.0, 90, 220].allSatisfy { Perceptual.distance(drawing.pixel(atX: $0, y: y), colors.red) < 0.02 }
            }
            return zip(isRed, isRed.dropFirst()).count { !$0 && $1 }
        }
        #expect(try redRules() == 0, "a field is red before Save")
        let save = try #require(await host.elements().first { $0.accessibilityLabel == "Save changes" })
        #expect(save.accessibilityActivate())
        _ = try await host.texts()
        #expect(try redRules() == 5)
    }
}
