import SwiftUI
import Testing
@testable import Trove

/// What is left of the Overview: its value bar, until Collection has its own.
@Suite("Overview screen", .serialized)
struct OverviewScreenTests {
    private static let colors = ThemeColors.light

    /// The bar's brass is the share of the items with a value.
    ///
    /// Its mutation: the whole bar filled → red.
    @Test(arguments: [(0.0, 0.0), (0.25, 50), (1, 200)])
    func theValueBarIsAsLongAsItsShare(fraction: Double, width: Double) throws {
        let bar = try Drawing(ValueRuler(fraction: fraction).frame(width: 200), .light, .large)
        #expect(abs((bar.box(of: Self.colors.brass)?.width ?? 0) - width) < 1)
        #expect((bar.box(of: Self.colors.soft) != nil) == (width < 200))
    }
}
