import Foundation
import Observation
import SwiftData

/// What + asks on Plans: which wish to start a plan for.
@Observable
final class PlanStartViewModel {
    struct Choice: Identifiable, Equatable {
        let id: PersistentIdentifier
        let name: String
        let howSoon: DesireToOwnLevel
        let cost: String
    }

    /// The wishes with no plan, soonest first. Nil until they are read.
    private(set) var choices: [Choice]?
    /// Why the last tap started nothing.
    private(set) var refusalSentence: String?

    /// A started wish keeps its row while the sheet slides away.
    @ObservationIgnored private var hasStarted = false

    private let library: CollectionLibrary
    private let modelContext: ModelContext
    private let now: () -> Date
    private let announcer: any Announcer
    private let saveContext: (ModelContext) throws -> Void

    /// `saveContext` is there for the tests: the test store never refuses a save,
    /// and what a refused one leaves behind has to be checked.
    init(
        library: CollectionLibrary,
        modelContext: ModelContext,
        now: @escaping () -> Date = Date.init,
        announcer: (any Announcer)? = nil,
        saveContext: @escaping (ModelContext) throws -> Void = { try $0.save() }
    ) {
        self.library = library
        self.modelContext = modelContext
        self.now = now
        self.announcer = announcer ?? VoiceOverAnnouncer()
        self.saveContext = saveContext
    }

    /// Goes up when the store changed under the open sheet, which then loads.
    var changes: Int { library.changes }

    func load() {
        guard !hasStarted else { return }
        library.loadIfStale()
        choices = library.wishes.filter { !$0.hasPlan }.map { wish in
            Choice(
                id: wish.id,
                name: wish.name,
                howSoon: DesireToOwnLevel(clamping: wish.howSoon),
                cost: wish.costCents.formattedAsWholeCurrency(currencyCode: library.wish(wish.id)?.currencyCode ?? "USD")
            )
        }
    }

    /// Stores a plan for the wish and answers the wish's id, to open it by. Nil
    /// if none was stored.
    func start(_ id: PersistentIdentifier) -> UUID? {
        refusalSentence = nil
        guard let wish = library.wish(id), SellPlanStore.create(for: wish, at: now()) else {
            // Deleted or bought since the sheet opened.
            load()
            return nil
        }
        do {
            try saveContext(modelContext)
        } catch {
            modelContext.rollback()
            refusalSentence = SellPlanCopy.startFailed
            announcer.announce(SellPlanCopy.startFailed)
            return nil
        }
        hasStarted = true
        return wish.id
    }
}
