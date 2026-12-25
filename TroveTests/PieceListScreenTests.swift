import SwiftData
import SwiftUI
import Testing
import UIKit
@testable import Trove

/// The two lists Collection opens, driven as VoiceOver does: a row's swipes are
/// actions of its element. What each action stores is
/// `PieceActionsViewModelTests`'.
@Suite("Piece list screen", .serialized)
struct PieceListScreenTests {
    private struct Refused: LocalizedError { var errorDescription: String? { "The store refused." } }

    private final class Store {
        let container: ModelContainer
        var refuses = false

        init() throws { container = try makeInMemoryContainer() }

        var context: ModelContext { container.mainContext }

        func names() throws -> [String] {
            try ModelContext(container).fetch(FetchDescriptor<Item>()).map(\.name).sorted()
        }
    }

    private func open(_ kind: PieceListView.Kind, over store: Store, router: AppRouter = AppRouter()) throws -> ScreenHost {
        try store.context.save()
        return try ScreenHost(over: store.container, router: router, height: 812) {
            NavigationStack {
                PieceListView(
                    kind, library: CollectionLibrary(modelContext: store.context), modelContext: store.context,
                    saveContext: { context in
                        if store.refuses { throw Refused() }
                        try context.save()
                    }
                )
            }
        }
    }

    private func unvalued() throws -> Store {
        let store = try Store()
        for name in ["Contax T2", "Vox AC15"] {
            store.context.insert(Item(name: name, categoryPath: "Photo/Cameras", purchasePriceCents: 80_000))
        }
        store.context.insert(Item(name: "Leica M6", purchasePriceCents: 80_000, currentValueCents: 90_000))
        return store
    }

    /// Only the pieces without a value, and only what was sold, newest first. A
    /// sale's row has its delete alone.
    ///
    /// Its mutations: either list showing the other's, or every piece → red; any
    /// of the four actions off its row → red; either kind of row no button → red.
    @Test func eachListHasItsRowsAndTheirActions() async throws {
        let store = try unvalued()
        for (name, days) in [("Older", 20.0), ("Newer", 10)] {
            let item = Item(name: name, purchasePriceCents: 80_000)
            item.sale = Sale(date: .now - days * 86_400, priceCents: 90_000, location: nil, note: nil)
            store.context.insert(item)
        }
        for (kind, names, actions) in [
            (PieceListView.Kind.unvalued, ["Contax T2", "Vox AC15"], ["Copy", "Delete", "Edit", "Sell"]), (.sales, ["Newer", "Older"], ["Delete"]),
        ] {
            let host = try open(kind, over: store)
            defer { host.close() }
            _ = try await host.texts(awaiting: names)
            let rows = await host.elements().filter { $0.accessibilityCustomActions?.isEmpty == false }
            #expect(rows.map { $0.accessibilityLabel?.prefix { $0 != "," }.description } == names)
            for row in rows { #expect(row.accessibilityCustomActions?.map(\.name).sorted() == actions) }
            #expect(rows.allSatisfy { $0.accessibilityTraits.contains(.button) }, "a row isn't said to be a button")
            guard kind == .sales else { continue }
            // Its color and its sign say it to the eye, and words to the ear.
            #expect(rows.allSatisfy { $0.accessibilityLabel?.hasSuffix(", $900, Gain $100 vs paid") == true }, "\(rows.map(\.accessibilityLabel))")
            let drawn = try await host.texts().map(\.string)
            #expect(drawn.filter { $0 == "+$100" }.count == 2 && !drawn.contains { $0.contains("vs paid") }, "drawn are \(drawn)")
        }
    }

    /// The row acted on is the one the action is about: the second of two.
    @Test func editOpensThatPiecesForm() async throws {
        let host = try open(.unvalued, over: unvalued())
        defer { host.close() }
        try await act("Edit", on: "Vox AC15", of: host)
        try await waitFor("Edit item", on: host)
        #expect(host.textFields.contains { $0.text == "Vox AC15" })
    }

    @Test func copyAddsARowUnderneath() async throws {
        let store = try unvalued()
        let host = try open(.unvalued, over: store)
        defer { host.close() }
        try await act("Copy", on: "Vox AC15", of: host)
        let texts = try await host.texts(awaiting: ["3 PIECES"]).map(\.string)
        #expect(texts.contains("3 PIECES") && texts.filter { $0 == "Vox AC15" }.count == 2, "drawn are \(texts)")
        #expect(try store.names() == ["Contax T2", "Leica M6", "Vox AC15", "Vox AC15"])
    }

    /// Refused, the sheet stays and says why. Stored, it goes, and so does the row.
    ///
    /// Its mutations: the sheet closed over a refusal → red; its answer dropped →
    /// red.
    @Test func aSaleIsRefusedAndThenRecorded() async throws {
        let store = try unvalued()
        let host = try open(.unvalued, over: store)
        defer { host.close() }
        try await act("Sell", on: "Vox AC15", of: host)
        try await waitFor("Sold at", on: host)
        let price = try #require(host.textField)
        price.typeWithoutTheSystemKeyboard()
        try #require(price.becomeFirstResponder())
        price.insertText("900")

        store.refuses = true
        try await tapButton("Mark as sold", on: host)
        try await waitFor("Couldn't save. Nothing was changed. The store refused.", on: host)
        #expect(try ModelContext(store.container).fetch(FetchDescriptor<Item>()).allSatisfy { !$0.isSold })

        store.refuses = false
        try await tapButton("Mark as sold", on: host)
        let texts = try await host.texts(awaiting: ["1 PIECE"]).map(\.string)
        #expect(texts.contains("1 PIECE") && !texts.contains("Vox AC15"), "drawn are \(texts)")
        #expect(try ModelContext(store.container).fetch(FetchDescriptor<Item>()).filter(\.isSold).map(\.name) == ["Vox AC15"])
    }

    /// Delete asks. Refused, the row stays, and a second alert says so where the
    /// first one was. Then it goes, and only that one. That the row stays in the
    /// list through "Keep" and a refusal shows only with a finger's swipe.
    ///
    /// Its mutations: a delete without its question → red; no alert for a refusal
    /// → red.
    @Test func aDeleteAsksAndARefusedOneSaysSo() async throws {
        let store = try unvalued()
        let host = try open(.unvalued, over: store)
        defer { host.close() }
        let all = ["Contax T2", "Leica M6", "Vox AC15"]

        store.refuses = true
        try await act("Delete", on: "Vox AC15", of: host)
        try await waitFor("Delete Vox AC15?", on: host)
        #expect(try store.names() == all)
        try await tapAlert("Delete", on: host)
        try await waitFor("Couldn't delete Vox AC15", on: host)
        try await waitFor("Nothing was changed. The store refused.", on: host)
        #expect(try store.names() == all)
        try await tapAlert("OK", on: host)

        store.refuses = false
        try await act("Delete", on: "Vox AC15", of: host)
        try await waitFor("Delete Vox AC15?", on: host)
        try await tapAlert("Delete", on: host)
        let texts = try await host.texts(awaiting: ["1 PIECE"]).map(\.string)
        #expect(texts.contains("1 PIECE") && texts.contains("Contax T2") && !texts.contains("Vox AC15"), "drawn are \(texts)")
        #expect(try store.names() == ["Contax T2", "Leica M6"])
    }

    /// A piece's own page and a wish's say it as the lists do.
    @Test(arguments: [false, true])
    func aPagesRefusedDeleteSaysSo(isWish: Bool) async throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        let item = Item(name: "Vox AC15", purchasePriceCents: 80_000), wish = WishlistItem(name: "Vox AC15")
        context.insert(item)
        context.insert(wish)
        try context.save()
        let refuse: (ModelContext) throws -> Void = { _ in throw Refused() }
        let host = try ScreenHost(over: container, height: 812) {
            NavigationStack {
                if isWish {
                    WishlistDetailView(modelContext: context, itemID: wish.id, saveContext: refuse)
                } else {
                    ItemDetailView(modelContext: context, itemID: item.id, saveContext: refuse)
                }
            }
        }
        defer { host.close() }
        _ = try await host.texts(awaiting: ["Vox AC15"])
        try await host.choose("Delete")
        try await waitFor("Delete Vox AC15?", on: host)
        try await tapAlert("Delete", on: host)
        try await waitFor("Couldn't delete Vox AC15", on: host)
        try await waitFor("Nothing was changed. The store refused.", on: host)
        try await tapAlert("OK", on: host)
        let texts = try await host.texts().map(\.string)
        #expect(texts.contains("Vox AC15"), "the page stays: \(texts)")
    }

    /// Deleted elsewhere while its sheet is up, a piece takes the sheet with it.
    ///
    /// Its mutation: without the `onChange` → red, an empty sheet stays.
    @Test(arguments: [("Edit", "Edit item"), ("Sell", "Sold at")])
    func aSheetClosesWhenItsPieceIsDeleted(action: String, words: String) async throws {
        let store = try unvalued()
        let host = try open(.unvalued, over: store)
        defer { host.close() }
        try await act(action, on: "Vox AC15", of: host)
        try await waitFor(words, on: host)
        store.context.delete(try #require(try store.context.fetch(FetchDescriptor<Item>()).first { $0.name == "Vox AC15" }))
        try store.context.save()
        var isUp = true
        for _ in 0..<50 where isUp {
            isUp = host.hasSheet
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(!isUp)
        let texts = try await host.texts(awaiting: ["1 PIECE"]).map(\.string)
        #expect(texts.contains("1 PIECE") && !texts.contains("Vox AC15"), "drawn are \(texts)")
    }

    /// The last one valued leaves a list that says so.
    ///
    /// Its mutation: without the `onChange` of the library's changes → red.
    @Test func theLastPieceValuedLeavesNothingToDo() async throws {
        let store = try Store()
        let item = Item(name: "Contax T2", purchasePriceCents: 80_000)
        store.context.insert(item)
        let host = try open(.unvalued, over: store)
        defer { host.close() }
        _ = try await host.texts(awaiting: ["1 PIECE"])
        item.setCurrentValue(90_000, at: .now)
        try store.context.save()
        let texts = try await host.texts(awaiting: ["0 PIECES"]).map(\.string)
        #expect(texts.contains("0 PIECES") && texts.contains("Everything has a value") && !texts.contains("Contax T2"), "drawn are \(texts)")
    }

    // MARK: - Driving it

    private func row(_ name: String, of host: ScreenHost) async throws -> NSObject {
        for _ in 0..<20 {
            if let row = await host.elements().first(where: { $0.accessibilityLabel?.hasPrefix("\(name),") == true }) { return row }
        }
        throw Missing(what: name)
    }

    private struct Missing: Error { let what: String }

    private func act(_ action: String, on name: String, of host: ScreenHost) async throws {
        let actions = try await row(name, of: host).accessibilityCustomActions ?? []
        let found = try #require(actions.first { $0.name == action }, "\(name) offers \(actions.map(\.name))")
        guard let perform = found.actionHandler else { throw Missing(what: action) }
        _ = perform(found)
    }

    private func waitFor(_ label: String, on host: ScreenHost) async throws {
        var spoken: [String] = []
        for _ in 0..<30 {
            // The caption is drawn in capitals, and heard so.
            spoken = await host.elements().compactMap(\.accessibilityLabel)
            if spoken.contains(where: { $0.caseInsensitiveCompare(label) == .orderedSame }) { return }
        }
        Issue.record("nothing says \"\(label)\", only \(spoken)")
        throw Missing(what: label)
    }

    private func tapButton(_ label: String, on host: ScreenHost) async throws {
        let found = await host.elements().first { $0.accessibilityLabel == label && $0.accessibilityTraits.contains(.button) }
        #expect(try #require(found, "no button \(label)").accessibilityActivate())
    }

    /// An alert's button takes no activation from here, so it is told what a tap
    /// tells it.
    private func tapAlert(_ title: String, on host: ScreenHost) async throws {
        let alert = try #require(host.alert, "no alert is up")
        let action = try #require(alert.actions.first { $0.title == title }, "it offers \(alert.actions.map(\.title))")
        typealias Handler = @convention(block) (UIAlertAction) -> Void
        let handler = try #require(action.value(forKey: "handler"))
        unsafeBitCast(handler as AnyObject, to: Handler.self)(action)
        await withCheckedContinuation { done in alert.dismiss(animated: true) { done.resume() } }
    }
}
