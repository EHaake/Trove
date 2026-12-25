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

        func tap(_ label: String) async throws {
            var found: NSObject?
            for _ in 0..<20 where found == nil {
                found = await host.elements().first { $0.accessibilityLabel == label }
            }
            #expect(try #require(found, "no \(label)").accessibilityActivate())
        }
        _ = try await host.texts(awaiting: ["All items (temporary)"])
        #expect(await !host.elements().contains { $0.accessibilityLabel == "Back" })

        try await tap("All items (temporary)")
        let list = try await host.texts(awaiting: ["Items", "Contax T2", "Back"]).map(\.string)
        #expect(Set(["Items", "Contax T2", "Back"]).isSubset(of: list), "drawn are \(list)")

        try await tap("Back")
        var spoken: [String] = []
        for _ in 0..<20 where !spoken.contains("All items (temporary)") {
            spoken = await host.elements().compactMap(\.accessibilityLabel)
        }
        #expect(spoken.contains("All items (temporary)") && spoken.contains("Settings"), "spoken are \(spoken)")
    }
}
