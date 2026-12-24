import Foundation
import Testing
@testable import Trove

/// T039d. The reorder design's three load-bearing wiring claims, pinned as
/// source scans — the same shape as `PullToRefreshTests`, and for the same
/// reason: no unit test can drag a row or run VoiceOver, so what a test *can*
/// catch is the wiring quietly changing out from under a decision that
/// reversed three times on the way here.
@Suite("Reorder wiring")
struct ReorderWiringTests {
    /// Each list, and how it spells the gate. Items' rows are given it (`025`
    /// plan §14 D12).
    private nonisolated static let lists = [
        ("Trove/Views/Items/OwnedRows.swift", "canReorder"),
        ("Trove/Views/Wishlist/WishlistView.swift", "viewModel.canReorder"),
    ]

    /// T028a's final decision: no edit-mode UI — drag handles, Reorder
    /// buttons, formal `editMode` — ever appears on either screen. The
    /// decision reversed three times (T028 → T028a), and until now its only
    /// enforcement was a prose note that a one-time grep found nothing.
    @Test func noEditModeUIAnywhereInTheAppTarget() throws {
        for path in try SourceScan.swiftFiles(under: "Trove", minimum: 21) {
            let code = try SourceScan.production(path)
            #expect(!code.contains("editMode"), "\(path) touches editMode")
            #expect(!code.contains("EditButton"), "\(path) uses EditButton")
        }
    }

    /// The drag itself is offered exactly when the view model says reordering
    /// is on — `.onMove` handed a nil action detaches the gesture entirely,
    /// which is what keeps swipe actions working under every other sort.
    @Test(arguments: lists)
    func theDragGatesOnCanReorder(path: String, gate: String) throws {
        let code = try SourceScan.production(path)
        let gated = code.ranges(of: ".onMove(perform: \(gate) ?").count
        let any = code.ranges(of: ".onMove").count

        #expect(any == 1, "\(path) has \(any) .onMove modifiers, expected exactly 1")
        #expect(gated == 1, "\(path)'s .onMove is not gated on \(gate)")
        if gate == "canReorder" {
            let list = try SourceScan.production("Trove/Views/Items/ItemListView.swift")
            #expect(list.ranges(of: "canReorder: viewModel.canReorder").count == 1, "\(path)'s gate isn't the view model's")
        }
    }

    /// T029b's invariant, the actual cause of a shipped defect: the
    /// `.accessibilityActions` block is gated on `canReorder` alone and its
    /// structure never depends on the row's position — restructuring a row's
    /// AX content while a drag settles makes the List repaint the pre-drag
    /// order. The ends of the list are handled by `moveUp`/`moveDown`'s own
    /// no-ops, so both actions are always offered together.
    @Test(arguments: lists)
    func accessibilityActionsAreNotPositionConditional(path: String, gate: String) throws {
        let bodies = SourceScan.closureBodies(after: ".accessibilityActions", in: try SourceScan.production(path))

        #expect(bodies.count == 1, "\(path) has \(bodies.count) .accessibilityActions blocks, expected exactly 1")
        for body in bodies {
            #expect(body.contains("if \(gate) {"), "\(path)'s AX actions aren't gated on \(gate)")
            #expect(body.contains("Move up") && body.contains("Move down"),
                    "\(path) doesn't offer both move actions")
            #expect(!body.contains("canMoveUp") && !body.contains("canMoveDown") && !body.contains("firstIndex"),
                    """
                    \(path)'s .accessibilityActions block looks position-conditional, \
                    which is exactly what T029b removed: \(body)
                    """)
        }
    }
}
