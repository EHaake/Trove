import Observation

/// What a refused Save leaves for its form to show (`025` plan §14 D11): the
/// sentence, the fields refused that haven't been changed since, and which one
/// to bring into view. VoiceOver hears the sentence.
@Observable
final class SaveRefusals<Field: CaseIterable & Hashable> {
    /// One refused Save. Two in a row differ, so the form moves again.
    struct Refusal: Equatable {
        /// The highest one on the form, or nil when it was the store that
        /// refused, whatever the fields hold.
        let first: Field?
        fileprivate let number: Int
    }

    /// It and the sentence outlive the marks: they stay while the person types.
    private(set) var last: Refusal?
    private(set) var sentence: String?
    private(set) var marked: Set<Field> = []

    @ObservationIgnored private var count = 0
    @ObservationIgnored private let announcer: any Announcer

    init(announcer: (any Announcer)?) {
        self.announcer = announcer ?? VoiceOverAnnouncer()
    }

    /// - Parameter fields: none when it was the store that refused.
    func refuse(_ fields: Set<Field> = [], saying sentence: String) {
        count += 1
        last = Refusal(first: Field.allCases.first(where: fields.contains), number: count)
        marked = fields
        self.sentence = sentence
        announcer.announce(sentence)
    }

    /// - Parameter reason: the system's own words, which can leave out that
    ///   nothing was saved. Only for a save that was rolled back.
    func storeRefused(because reason: String) {
        refuse(saying: "Couldn't save. Nothing was changed. \(reason)")
    }

    func changed(_ field: Field) {
        if marked.contains(field) { marked.remove(field) }
    }

    /// The fields can be saved.
    func clear() {
        last = nil
        sentence = nil
        marked = []
    }

    /// "Needs a price and a name", or nil when nothing is missing.
    static func needs(_ missing: [String]) -> String? {
        missing.isEmpty ? nil : "Needs \(missing.formatted(.list(type: .and)))"
    }
}
