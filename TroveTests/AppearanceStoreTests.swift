import Foundation
import Testing
@testable import Trove

/// The store's default and its persistence (004 plan Q2, guards G2 and
/// G13; 025 G14).
///
/// Over an isolated `UserDefaults(suiteName:)` cleared in the test — a
/// legitimate persistence/infrastructure check, not a view-model test, so the
/// "no disk I/O" rule doesn't reach it. The round-trip reads through a *second*
/// store for the reason `TestSupport`'s `makeInMemoryContainer` note gives: a
/// same-instance read would pass whether or not the value was written.
@Suite("Appearance store")
struct AppearanceStoreTests {
    /// A fresh, isolated defaults suite, wiped before use so a previous run
    /// can't leak a value in.
    private func freshSuite() -> (name: String, defaults: UserDefaults) {
        let name = "AppearanceStoreTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return (name, defaults)
    }

    /// 025 criterion 11: with nothing saved, Trove follows the iPhone
    /// (G14: falling back to `.dark` turns this red).
    @Test func aFreshSuiteReadsAutomatic() {
        let store = AppearanceStore(defaults: freshSuite().defaults)
        #expect(store.choice == .system)
    }

    /// 025 criterion 11: a choice saved by an earlier version survives the
    /// update. The key and the words are typed out because they are what is on
    /// people's phones; through the store's own key, a rename would move test
    /// and code together (G14: renaming the key turns this red).
    @Test(arguments: [("system", AppearanceChoice.system), ("light", .light), ("dark", .dark)])
    func aSavedChoiceSurvivesTheUpdate(saved: String, expected: AppearanceChoice) {
        let suite = freshSuite()
        suite.defaults.set(saved, forKey: "appearanceChoice")
        let store = AppearanceStore(defaults: suite.defaults)
        #expect(store.choice == expected)
    }

    /// The writing half: what this version saves is what the next one reads.
    @Test(arguments: [("system", AppearanceChoice.system), ("light", .light), ("dark", .dark)])
    func choosingSavesTheSameWord(saved: String, choice: AppearanceChoice) {
        let suite = freshSuite()
        let store = AppearanceStore(defaults: suite.defaults)
        store.choice = choice
        #expect(suite.defaults.string(forKey: "appearanceChoice") == saved)
    }

    /// Criterion 5: the choice survives into a second store over the same
    /// suite (G2: dropping `persist()` from `didSet` turns this red).
    @Test func theChoicePersistsIntoASecondStore() {
        let suite = freshSuite()
        let first = AppearanceStore(defaults: suite.defaults)
        first.choice = .light

        let second = AppearanceStore(defaults: UserDefaults(suiteName: suite.name)!)
        #expect(second.choice == .light)
    }

    /// A forward-compat guard: a stored string this version doesn't recognise
    /// follows the iPhone rather than trapping.
    @Test func anUnrecognisedStoredStringReadsAutomatic() {
        let suite = freshSuite()
        suite.defaults.set("sepia", forKey: "appearanceChoice")
        let store = AppearanceStore(defaults: suite.defaults)
        #expect(store.choice == .system)
    }

    /// G13 (added at sign-off): criterion 5's does-not-sync half as a checked
    /// claim. The store persists per-device and never mirrors the choice, so
    /// its source names no ubiquitous or CloudKit symbol (mutation: wire it to
    /// `NSUbiquitousKeyValueStore` → red).
    @Test func theStoreNamesNoUbiquitousOrCloudKitSymbol() throws {
        let code = try SourceScan.production("Trove/App/AppearanceStore.swift")
        for symbol in ["NSUbiquitousKeyValueStore", "CloudKit", "ubiquitous"] {
            #expect(
                !code.contains(symbol),
                "AppearanceStore must not reference \(symbol) — the choice is per-device (spec Decision 4)"
            )
        }
    }
}
