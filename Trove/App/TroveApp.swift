import SwiftData
import SwiftUI

@main
struct TroveApp: App {
    private let store: TroveStore
    private let syncMonitor: SyncMonitor
    private let appearanceStore: AppearanceStore
    private let browseChoices: BrowseChoices
    /// 021: empty except on a launch that asked for the import seed.
    private let seededImportFiles: [ImportTarget: URL]

    /// Set by the UI test target so each run starts from a genuinely fresh
    /// install rather than whatever the last run left in the simulator.
    ///
    /// A test-only branch in shipping code is worth being uneasy about, so:
    /// the alternative is a UI test whose starting state is ambient, which
    /// would pass or fail depending on data no one in the test can see. That's
    /// the failure mode CLAUDE.md's "a passing test is not evidence it can
    /// fail" rule is about, arriving from the other direction. One flag, read
    /// in one place, is the smaller cost.
    ///
    /// It can only ever *lose* data, never expose any, and `ProcessInfo`
    /// launch arguments aren't settable on a shipped app.
    private static var isUITesting: Bool {
        ProcessInfo.processInfo.arguments.contains("-uiTesting")
    }

    init() {
        do {
            // Which of the three configurations this is, and what happens when
            // CloudKit won't load, lives in `TroveStore` — the decisions are
            // worth testing, and a `ModelContainer` built inline in an `App`
            // initialiser can't be.
            store = try TroveStore.make(isUITesting: Self.isUITesting)
            // 009: the UI-test seeds run here, above the monitor, rather than
            // at the end of this initialiser. They need only the store, and an
            // in-memory monitor settles — runs the sell plan's carry-over — the
            // moment it is built, so a seed written after it would miss the one
            // carry-over its launch gets. Seeded first, an in-memory launch
            // carries a seeded pre-009 row exactly as an upgrade would (plan
            // Q3, Q18).
            // 003: the Sell Plan's seeded market history, for the one UI test
            // that needs a rising, a flat, a neutral and a falling candidate.
            // Gated on the store that was actually built being the in-memory
            // one — not on a second read of the launch argument above — so it
            // can only ever add rows to a test launch's own stores.
            if UITestSeed.shouldSeed(mode: store.mode, arguments: ProcessInfo.processInfo.arguments) {
                // Loud on purpose, and reachable only on a test launch: a seed
                // that half-wrote would leave the test asserting against a
                // collection nobody described.
                do {
                    try UITestSeed.sellPlan(into: store.container.mainContext, now: .now)
                } catch {
                    fatalError("Could not seed the UI test's collection: \(error)")
                }
            }
            // 006: the sold collection, for the UI test that reads the
            // Dashboard's Sold card and the Items tab's Sold side. Its own
            // argument and its own guard, gated the same structural way on
            // the store that was actually built — so `-uiTesting` alone, and
            // `-seedSellPlan`, keep the starting states every UI test before
            // this one was written against (plan Q10).
            if UITestSeed.shouldSeedSold(mode: store.mode, arguments: ProcessInfo.processInfo.arguments) {
                do {
                    try UITestSeed.sold(into: store.container.mainContext, now: .now)
                } catch {
                    fatalError("Could not seed the UI test's sold collection: \(error)")
                }
            }
            // 009: the Plans collection, for the Plans tab's UI tests. Its own
            // argument and its own guard, gated on the store that was
            // actually built, like the two above — and above the monitor with
            // them, since its Fuji row is the one only the launch's
            // carry-over turns into a plan (plan Q18).
            if UITestSeed.shouldSeedPlans(mode: store.mode, arguments: ProcessInfo.processInfo.arguments) {
                do {
                    try UITestSeed.plans(into: store.container.mainContext, now: .now)
                } catch {
                    fatalError("Could not seed the UI test's plans collection: \(error)")
                }
            }
            // 021: the twins collection — rows sharing one Trove ID — for the
            // one UI test that lists and deletes them. Its own argument and
            // its own guard, gated on the store that was actually built, like
            // the three above (plan §11).
            if UITestSeed.shouldSeedSharedID(mode: store.mode, arguments: ProcessInfo.processInfo.arguments) {
                do {
                    try UITestSeed.sharedID(into: store.container.mainContext, now: .now)
                } catch {
                    fatalError("Could not seed the UI test's shared-ID collection: \(error)")
                }
            }
            // 021: the import review's two files, and the row on each list
            // they update, for the one UI test that opens that screen. Its
            // own argument and its own guard, gated on the store that was
            // actually built, like the four above (plan §14).
            var importFiles: [ImportTarget: URL] = [:]
            if UITestSeed.shouldSeedImport(mode: store.mode, arguments: ProcessInfo.processInfo.arguments) {
                do {
                    importFiles = try UITestSeed.importFiles(into: store.container.mainContext, now: .now)
                } catch {
                    fatalError("Could not seed the UI test's import files: \(error)")
                }
            }
            seededImportFiles = importFiles
            // 025: the collection the redesign's screenshots and largest-text
            // tests are taken from. Its own argument and its own guard, gated
            // on the store that was actually built, like the five above
            // (plan §10).
            if UITestSeed.shouldSeedLook(mode: store.mode, arguments: ProcessInfo.processInfo.arguments) {
                do {
                    try UITestSeed.look(into: store.container.mainContext, now: .now)
                } catch {
                    fatalError("Could not seed the example collection: \(error)")
                }
            }
            // 026: the ninety pieces the Collection tab is looked at with, and
            // the five hundred its speed is measured with. Each has its own
            // argument and guard, like the six above.
            if UITestSeed.shouldSeedCollection(mode: store.mode, arguments: ProcessInfo.processInfo.arguments) {
                do {
                    try UITestSeed.collection(into: store.container.mainContext, now: .now)
                } catch {
                    fatalError("Could not seed the collection of ninety: \(error)")
                }
            }
            if UITestSeed.shouldSeedLargeCollection(mode: store.mode, arguments: ProcessInfo.processInfo.arguments) {
                do {
                    try UITestSeed.largeCollection(into: store.container.mainContext, now: .now)
                } catch {
                    fatalError("Could not seed the collection of five hundred: \(error)")
                }
            }
            // Built from the mode rather than independently: a store with no
            // CloudKit mirror has nothing to wait for, and the monitor is
            // what keeps every empty state from having to know that.
            //
            // 009: the monitor also decides when this device's copy is safe
            // to run `SettledWork` against (the sell plan's carry-over, and
            // since 016 the value history's catch-up) — at once for the
            // in-memory store, on a successful import or a signed-out setup
            // for the synced one, never on a local-only launch (plan Q3).
            let context = store.container.mainContext
            syncMonitor = SyncMonitor(mode: store.mode) {
                SettledWork.run(in: context, now: .now)
            }
            // The appearance choice, and how the person likes to look at the
            // collection, live in `UserDefaults`, read synchronously so the
            // first frame draws in the right palette. Under the in-memory
            // (`.ephemeral`) store a UI-test launch built, it reads from a
            // volatile, isolated suite so each run starts from Automatic
            // whatever a previous run left — gated structurally on the mode of
            // the store that was actually built (the `UITestSeed` pattern), not
            // on a second read of the launch argument, so a persistent-store
            // launch can never pick up the volatile suite (plan.md §7, Q8).
            let defaults: UserDefaults
            if store.mode == .ephemeral {
                let suiteName = "TroveUITests.appearance"
                let suite = UserDefaults(suiteName: suiteName)!
                // Wipe: `UserDefaults(suiteName:)` persists on disk, so an
                // unwiped suite could leak a prior run's choice into this one.
                suite.removePersistentDomain(forName: suiteName)
                defaults = suite
            } else {
                defaults = .standard
            }
            appearanceStore = AppearanceStore(defaults: defaults)
            browseChoices = BrowseChoices(defaults: defaults)
            // 011: sweep whatever the previous session's share sheet left
            // staged — the launch half of criterion 10's "no residue"; the
            // per-export half lives in FileExportService.stage.
            FileExportService.purgeAtLaunch()
            // Phase 3 review fix (005): the photo notice's flag lives in
            // UserDefaults, which -uiTesting doesn't reset the way it resets
            // the model store. Clear it on the in-memory launch so a UI test
            // starts from a controlled "not acknowledged" state —
            // structurally gated on the built store, like the seed below, and
            // independent of the seed's own argument (it applies to all
            // UI-test launches, not just seeded ones).
            UserDefaultsPhotoNoticeStore.resetForUITesting(mode: store.mode)
        } catch {
            // Reachable only once the CloudKit configuration has already
            // failed and been retried without it, so the remaining causes are
            // about the disk rather than about sync. There's genuinely nothing
            // left to fall back to: an in-memory store would look like the app
            // silently forgetting the user's collection, which is worse than
            // failing loudly.
            fatalError("Could not create the model container: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            // The palette and preferred colour scheme are no longer hardcoded
            // here: `ThemedRoot` drives both from the appearance choice, so a
            // choice change re-themes the whole app with no relaunch and a
            // device flip follows under `.system` (spec 004, plan.md §4, Q5).
            ThemedRoot(appearanceStore: appearanceStore) {
                ContentView()
                    // What the store actually turned out to be, for the views
                    // that say so out loud — the save bars' captions (T049a).
                    .environment(\.storageMode, store.mode)
                    // 013: why that mode isn't `.cloudKit`, when it isn't — the
                    // Settings screen's iCloud row is the first reader the
                    // store's recorded reason has had since 001.
                    .environment(\.storageFallbackReason, store.cloudKitFailure?.localizedDescription)
                    // 021: what the UI test's Import rows read in place of the
                    // file picker; empty on every other launch.
                    .environment(\.seededImportFiles, seededImportFiles)
                    // How far along this device's copy is, for the empty states
                    // that would otherwise claim an unfinished import is an empty
                    // collection (Phase 12).
                    .environment(syncMonitor)
                    // The appearance choice, for Settings to read and change.
                    .environment(appearanceStore)
                    // The chart's period, which every page shares.
                    .environment(browseChoices)
            }
        }
        .modelContainer(store.container)
    }
}
