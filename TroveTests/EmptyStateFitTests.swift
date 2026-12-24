import SwiftUI
import Testing
import UIKit
@testable import Trove

/// `025` plan §4 (spec criterion 9): an empty state that doesn't fit under a
/// pinned header scrolls, and one that does is still, as it was.
@Suite("Empty state fit", .serialized)
struct EmptyStateFitTests {
    /// Its mutations: the `ScrollView` branch without its scroll view → red, the
    /// largest size; the plain branch removed → red, the default size.
    @Test func itScrollsOnlyWhenItDoesntFit() async throws {
        let normal = try await scrollView(at: .large)
        #expect(normal == nil, "an empty state that fits must not scroll")

        let atTheLargest = try await scrollView(at: .accessibility5)
        let largest = try #require(atTheLargest, "one that doesn't fit must scroll")
        #expect(largest.contentSize.height > largest.bounds.height, "it scrolls over \(largest.contentSize) in \(largest.bounds)")
    }

    /// The Items list's first empty state, in what a 375 pt phone leaves under
    /// the header.
    private func scrollView(at size: DynamicTypeSize) async throws -> UIScrollView? {
        let window = try HostedWindow(CGRect(x: 0, y: 0, width: 375, height: 420)) {
            EmptyStateView(
                mark: .asset("TabItems"), headline: "No gear yet",
                detail: "Add what you own and Trove tracks what you paid against what it's worth now.",
                action: .init(label: "Add an item", isProminent: true) {}
            )
            .environment(\.dynamicTypeSize, size)
        }
        defer { window.close() }
        try await window.settle()
        return window.views(UIScrollView.self).first
    }
}

extension UITextField {
    /// Before a test focuses the field. The system's keyboard runs in a process
    /// of its own, which drops an app that is slow to answer. In a full run this
    /// one is, once, and the system then takes the focus from whichever field
    /// has it. With an input view of its own a field never asks for that
    /// keyboard, so only the app can take its focus.
    func typeWithoutTheSystemKeyboard() {
        inputView = UIView()
    }
}

/// A view in a real window, for what only UIKit's own views can say.
@MainActor
struct HostedWindow {
    private let window: UIWindow

    init(_ frame: CGRect, @ViewBuilder content: () -> some View) throws {
        let scene = try #require(
            UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first,
            "the test host has no window scene to put a view in"
        )
        window = UIWindow(windowScene: scene)
        window.frame = frame
        window.rootViewController = UIHostingController(rootView: content().environment(\.theme, .light))
        window.isHidden = false
    }

    /// For a test that types.
    func prepareToType() async throws {
        try await settle()
        views(UITextField.self).forEach { $0.typeWithoutTheSystemKeyboard() }
        views(UITextView.self).forEach { $0.inputView = UIView() }
        window.makeKey()
    }

    func close() {
        window.isHidden = true
        window.rootViewController = nil
    }

    /// At 3×.
    func picture() throws -> CGImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 3
        let image = UIGraphicsImageRenderer(bounds: window.bounds, format: format).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        return try #require(image.cgImage)
    }

    func settle() async throws {
        for _ in 0..<40 {
            window.layoutIfNeeded()
            CATransaction.flush()
            try await Task.sleep(for: .milliseconds(5))
        }
    }

    func views<V: UIView>(_ kind: V.Type) -> [V] {
        func found(in view: UIView) -> [V] {
            [view as? V].compactMap { $0 } + view.subviews.flatMap(found)
        }
        return found(in: window)
    }
}
