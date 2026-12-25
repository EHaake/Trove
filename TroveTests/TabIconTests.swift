import Testing
import UIKit
@testable import Trove

/// The four tabs' marks. Since `025` the tab bar has words alone, and these are
/// what the empty states draw.
///
/// They fail the way custom fonts do — silently, and looking like nothing more
/// than "the design isn't applied yet". Same reasoning as
/// `FontRegistrationTests`, so the same treatment.
///
/// Two ways to lose them without a compiler error. Misname an asset and
/// `Image(_:)` draws nothing: a gap above the headline, no warning. Lose the
/// template intent and the glyph can render in the black it was authored in —
/// invisible against a dark page, and identical to the misnamed case at a
/// glance.
///
/// **Uses `UIImage` deliberately**, a flagged exception under CLAUDE.md's
/// SwiftUI-only rule. `Image` has no way to ask whether an asset resolved or
/// how it renders; `UIImage(named:in:with:)` is the only API that can answer
/// either, the same shape of gap as `UIImage(data:)` in `PhotoSelection`.
/// Confined to this test file.
@Suite("Tab icons")
struct TabIconTests {
    /// The names the four tabs' screens pass to `EmptyStateView`.
    ///
    /// `nonisolated` because `@Test(arguments:)` evaluates its arguments
    /// outside the actor, and this target defaults to `MainActor` isolation.
    private nonisolated static let assetNames = ["TabDashboard", "TabItems", "TabWishlist", "TabPlans"]

    private func icon(_ name: String) -> UIImage? {
        UIImage(named: name, in: .main, with: nil)
    }

    @Test(arguments: assetNames)
    func theAssetResolves(name: String) throws {
        #expect(
            icon(name) != nil,
            "No asset named \"\(name)\" — the empty state draws a gap, not a failure"
        )
    }

    /// `EmptyStateView` colors these. A glyph that isn't template-rendered
    /// ignores that and keeps its authored black.
    @Test(arguments: assetNames)
    func theAssetIsTemplateRendered(name: String) throws {
        let image = try #require(icon(name), "No asset named \"\(name)\"")

        #expect(
            image.renderingMode == .alwaysTemplate,
            """
            \(name) renders as \(image.renderingMode), not alwaysTemplate. \
            Set "template-rendering-intent" to "template" in its Contents.json, \
            or it draws in its authored colour and ignores the brass tint.
            """
        )
    }

    /// Four distinct marks, not one asset wired up twice. Catches a
    /// copy-paste in `Contents.json`, or in the `.svg` beside it, that the two
    /// checks above can't see — each would resolve, each would be a template,
    /// and two empty screens would show the same glyph.
    @Test func theFourIconsAreFourDifferentMarks() throws {
        let data = try Self.assetNames.map { name in
            let image = try #require(icon(name), "No asset named \"\(name)\"")
            return try #require(image.pngData(), "\(name) has no raster representation")
        }

        #expect(Set(data).count == data.count, "Two or more tabs' screens are showing the same mark")
    }
}

/// The swipe actions' glyphs, guarded exactly as the tab icons above are and
/// for the same two silent failures: a misnamed asset draws an empty slot in
/// a swiped-open row, and a glyph that lost its template intent keeps the
/// black it was authored in — invisible on `redFill`'s or
/// `brassFill`'s fill, and indistinguishable from the misnamed case at a
/// glance. `TabIconTests`' own list is the tab bar's, so this is a sibling
/// suite rather than five more names in it.
///
/// `ActionSell` (014 G22) is the reason this suite exists; the three that
/// shipped in `001` come along because the same two failures were never
/// guarded for them either, and `ActionBuy` (015 G16) joins them as the
/// wishlist swipe's own glyph.
@Suite("Action icons")
struct ActionIconTests {
    /// The names `ItemListView`'s and the wishlist's swipe actions pass to
    /// `Image(_:)`. `nonisolated` for the same reason as the tab list above.
    private nonisolated static let assetNames = ["ActionEdit", "ActionDuplicate", "ActionDelete", "ActionSell", "ActionBuy"]

    private func icon(_ name: String) -> UIImage? {
        UIImage(named: name, in: .main, with: nil)
    }

    @Test(arguments: assetNames)
    func theAssetResolves(name: String) throws {
        #expect(
            icon(name) != nil,
            "No asset named \"\(name)\" — the swipe action draws an empty slot, not a failure"
        )
    }

    @Test(arguments: assetNames)
    func theAssetIsTemplateRendered(name: String) throws {
        let image = try #require(icon(name), "No asset named \"\(name)\"")

        #expect(
            image.renderingMode == .alwaysTemplate,
            """
            \(name) renders as \(image.renderingMode), not alwaysTemplate. \
            Set "template-rendering-intent" to "template" in its Contents.json, \
            or it draws in its authored black on the swipe button's fill.
            """
        )
    }

    /// Five distinct marks, not one asset wired up five times — the
    /// copy-paste in `Contents.json`, or in the `.svg` beside it, that both
    /// checks above would pass.
    @Test func theFiveIconsAreFiveDifferentMarks() throws {
        let data = try Self.assetNames.map { name in
            let image = try #require(icon(name), "No asset named \"\(name)\"")
            return try #require(image.pngData(), "\(name) has no raster representation")
        }

        #expect(Set(data).count == data.count, "Two or more swipe actions are showing the same mark")
    }
}
