import Foundation
import Testing
@testable import Trove

/// 012's load-bearing wiring claims, pinned as source scans — the
/// `ExportWiringTests` shape, for the same reason: no unit test can tap a
/// menu item, but a scan catches the wiring quietly changing out from under
/// the spec. Grows at T014 with the view-layer wiring; this slice is
/// T011's commit-path guard.
@Suite("Import wiring")
struct ImportWiringTests {
    private nonisolated static let viewModels = [
        "Trove/ViewModels/ItemListViewModel.swift",
        "Trove/ViewModels/WishlistViewModel.swift",
    ]

    /// Criterion 14's never-a-partial-batch, on the commit side: the
    /// catch in `confirmImport` must roll the context back before staging
    /// the failure. This scan is the falsifiable half of the guard — the
    /// rollback *mechanism* is tested in the commit suites, and forcing a
    /// real SwiftData save failure deterministically is not practical
    /// (plan §The commit path records that honestly).
    @Test(arguments: viewModels)
    func confirmImportRollsBackOnSaveFailure(path: String) throws {
        let code = try SourceScan.production(path)
        let bodies = SourceScan.closureBodies(after: "func confirmImport", in: code)
        try #require(bodies.count == 1, "\(path) should define exactly one confirmImport")
        #expect(
            bodies[0].contains("modelContext.rollback()"),
            "\(path) confirmImport's failure path must roll back the context"
        )
    }

    private nonisolated static let lists = [
        "Trove/Views/Items/ItemListView.swift",
        "Trove/Views/Wishlist/WishlistView.swift",
    ]

    /// The empty-collection gate each list screen hides its narrowing
    /// controls behind. The Items screen's changed at 014 — both sides
    /// narrow now, so the gate reads the view model's rule rather than the
    /// Owned side's count (014 plan Q10) — while the wishlist, which has
    /// one side, still counts. The anchor travels with the screen so this
    /// scan keeps looking at a real header on both.
    private nonisolated static let listGates = [
        ("Trove/Views/Items/ItemListView.swift", "if viewModel.offersNarrowingControls"),
        ("Trove/Views/Wishlist/WishlistView.swift", "if viewModel.totalCount > 0"),
    ]

    /// 012 criterion 1's structural half: the overflow control lives
    /// OUTSIDE every empty-collection gate, on both screens — the badge
    /// must exist on a fresh install. The sort badge staying *inside* one
    /// of those gates proves the scan is looking at the real header, not
    /// an empty span. The empty-collection UI test is this guard's
    /// behavioral twin; re-nesting the control must turn both red.
    @Test(arguments: listGates)
    func theOverflowControlSitsOutsideEveryEmptyCollectionGate(path: String, gate: String) throws {
        let code = try SourceScan.production(path)
        try #require(code.contains("overflowControl"), "\(path) doesn't build the overflow control")

        let gatedSpans = SourceScan.closureBodies(after: gate, in: code)
        try #require(!gatedSpans.isEmpty, "\(path) has no `\(gate)` gates — wrong scan target?")
        #expect(
            gatedSpans.contains { $0.contains("sortControl") },
            "\(path): the sort badge should still hide when empty — did the header move?"
        )
        for span in gatedSpans {
            #expect(
                !span.contains("overflowControl"),
                "\(path) nests the overflow control inside an empty-collection gate — criterion 1 broken"
            )
        }
    }

    /// The picker's contract: attached on both screens, offering both
    /// content types — `.plainText` deliberately, since mailed CSVs are
    /// routinely `.txt` and the header gate is the real filter.
    @Test(arguments: lists)
    func theFileImporterIsAttachedWithBothContentTypes(path: String) throws {
        let code = try SourceScan.production(path)
        #expect(code.contains(".fileImporter("), "\(path) doesn't attach the file picker")
        #expect(code.contains("$isPickingImportFile"), "\(path) picker not driven by the badge's state")
        #expect(code.contains(".commaSeparatedText"), "\(path) picker missing the CSV type")
        #expect(code.contains(".plainText"), "\(path) picker missing the plain-text type")
        #expect(
            code.contains("viewModel.importCSV(from: url)"),
            "\(path) a picked URL must start the view-model flow"
        )
    }

    /// The import's two presentations, each off its own accessor of the one
    /// optional: the review as a full screen, with the confirm and cancel
    /// intents, and the alert for a file that couldn't be read. (021 T019: until
    /// then one alert did both.)
    @Test(arguments: lists)
    func theReviewAndTheFailureAlertPresentOffTheSinglePresentation(path: String) throws {
        let code = try SourceScan.production(path)
        #expect(code.contains("get: { viewModel.importReview }"), "\(path) screen not driven by the review")
        #expect(code.contains(".fullScreenCover(item:"), "\(path) review isn't a full screen")
        #expect(
            code.contains("content: viewModel.importReview ?? staged"),
            "\(path) screen not worded by the VM, or won't show a review replaced in place"
        )
        #expect(
            code.contains("viewModel.importFailureMessage != nil"), "\(path) alert not driven by the failure alone"
        )
        #expect(code.contains("Text(viewModel.importFailureMessage"), "\(path) alert message not composed by the VM")
        #expect(code.contains("viewModel.confirmImport()"), "\(path) Import button doesn't commit")
        #expect(code.contains("viewModel.cancelImport()"), "\(path) Cancel doesn't clear the staging")
        // The T017 device finding, pinned: the Import button must call the
        // intent SYNCHRONOUSLY. A `Task { await ... }` wrapper leaves a gap
        // between the tap and `isImportingFile` going up, in which a Cancel
        // or a dismissal clears the presentation, the guard reads nil, and
        // Import silently does nothing.
        #expect(
            !code.contains("await viewModel.confirmImport"),
            "\(path) wraps confirmImport in a Task — a dismissal will race the capture"
        )
    }
}
