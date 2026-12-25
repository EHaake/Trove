import SwiftData
import SwiftUI
import Testing
import UIKit
@testable import Trove

/// Collection and what it opens, as `ContentView` shows them.
@Suite("Collection screen", .serialized)
struct CollectionScreenTests {
    /// The old list opens from its button, a piece from the list, and Back in the
    /// list's own header leads to Collection: it hides the system's.
    @Test func theOldListOpensAndLeadsBack() async throws {
        let container = try makeInMemoryContainer()
        container.mainContext.insert(Item(name: "Contax T2", categoryPath: "Photo/Cameras", purchasePriceCents: 80_000))
        try container.mainContext.save()
        let host = try ScreenHost(over: container, height: 812) { ContentView() }
        defer { host.close() }

        _ = try await host.texts(awaiting: ["All items (temporary)"])
        #expect(await !host.elements().contains { $0.accessibilityLabel == "Back" })

        try await Self.tap("All items (temporary)", on: host)
        let list = try await host.texts(awaiting: ["Items", "Contax T2", "Back"]).map(\.string)
        #expect(Set(["Items", "Contax T2", "Back"]).isSubset(of: list), "drawn are \(list)")

        try await Self.tap("Back", on: host)
        var spoken: [String] = []
        for _ in 0..<20 where !spoken.contains("All items (temporary)") {
            spoken = await host.elements().compactMap(\.accessibilityLabel)
        }
        #expect(spoken.contains("All items (temporary)") && spoken.contains("Settings"), "spoken are \(spoken)")
    }

    /// A piece added with + opens its page once the form has gone, over what it
    /// came from.
    ///
    /// Its mutations: `onSaved` not handed on → red; `openAdded` never called →
    /// red.
    @Test func aPieceAddedWithPlusOpensItsPage() async throws {
        let container = try makeInMemoryContainer()
        let host = try ScreenHost(over: container, height: 812) { ContentView() }
        defer { host.close() }
        _ = try await host.texts(awaiting: ["All items (temporary)"])

        try await Self.tap("Add a piece", on: host)
        for _ in 0..<50 where host.textFields.count < 3 { try await Task.sleep(for: .milliseconds(20)) }
        let fields = host.textFields
        try #require(fields.count == 3, "the form's fields are \(fields.map(\.accessibilityLabel))")
        for (field, text) in zip(fields, ["Contax T2", "Photo/Cameras", "800"]) {
            field.typeWithoutTheSystemKeyboard()
            try #require(field.becomeFirstResponder())
            field.insertText(text)
            _ = await host.elements()
        }
        try await Self.tap("Save item", on: host)

        let page = try await host.texts(awaiting: ["Contax T2", "YOUR VALUE"]).map(\.string)
        #expect(Set(["Contax T2", "YOUR VALUE"]).isSubset(of: page), "drawn are \(page)")
        #expect(try ModelContext(container).fetch(FetchDescriptor<Item>()).map(\.categoryPath) == ["Photo/Cameras"])
    }

    private static func tap(_ label: String, on host: ScreenHost) async throws {
        var found: NSObject?
        for _ in 0..<20 where found == nil {
            found = await host.elements().first { $0.accessibilityLabel == label }
        }
        #expect(try #require(found, "no \(label)").accessibilityActivate())
    }
}
