import Foundation

/// The drawing that stands where a thing has no photo (`025` plan §14 D2).
///
/// Chosen from the category and the name each time a view draws, and stored
/// nowhere, so it can never be exported or synced as if it were a photo.
nonisolated enum GearDrawing: String, CaseIterable, Sendable {
    case slr, range, compact, lens, tripod, head, clamp, bag
    case strat, lespaul, amp, pedal, keyboard, mic
    case headphones, turntable, speaker, hifi
    case computer, display, graphicscard, computerkeyboard, pctower, `case`

    /// The category decides, from its last part outward, and then the name. A
    /// part that only says "camera", "guitar", "computer" or "PC components"
    /// leaves which one to the name.
    static func matching(categoryPath: String, name: String) -> GearDrawing {
        let path = CategoryPathHelper.trailingSegments(of: categoryPath, limit: .max).map(words(of:))
        let name = words(of: name)

        for index in path.indices.reversed() {
            // "Lenses/Leica M" holds lenses for a Leica M, not the camera, and
            // "Microphones/Desktop" microphones for a desk.
            let others = path.indices.filter { $0 != index }
                .compactMap { lastNamed(in: path[$0], from: phrases)?.drawing }
            let candidates = phrases.filter { phrase in
                if phrase.isModel { return others.allSatisfy(cameras.contains) }
                if phrase.words.first == "desktop" { return others.allSatisfy([.computer, .pctower].contains) }
                return true
            }
            guard let found = lastNamed(in: path[index], from: candidates) else { continue }

            if let choices = found.choices {
                // Under Computers an "iMac with a keyboard" or a "desktop
                // microphone" is neither a keyboard nor a tower.
                let isSomethingElse = found.drawing == .computer && longest(in: name, from: phrases.filter {
                    !choices.contains($0.drawing) && $0.drawing != .case && $0.words != found.words
                }) != nil
                let variants = phrases.filter { choices.contains($0.drawing) }
                if !isSomethingElse, let variant = longest(in: name, from: variants) {
                    return drawing(for: variant, under: path)
                }
            }
            return drawing(for: found, under: path)
        }
        return longest(in: name, from: phrases).map { drawing(for: $0, under: path) } ?? .case
    }

    // MARK: - Words

    private struct Phrase: Sendable {
        let words: [String]
        let drawing: GearDrawing
        /// For a word that says what a thing is and not which drawing of it: the
        /// ones its name may choose.
        let choices: Set<GearDrawing>?
        let isModel: Bool

        var isGeneral: Bool { choices != nil }
    }

    private static func words(of text: String) -> [String] {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            .split { !$0.isLetter && !$0.isNumber }
            .map(String.init)
    }

    /// Where the last of these words in a row ends, or nil. Whole words, so a
    /// lamp is no amp; the last one may be plural.
    private static func end(of phrase: [String], in words: [String]) -> Int? {
        guard let last = phrase.last, words.count >= phrase.count else { return nil }
        return (phrase.count...words.count).last { end in
            let found = words[(end - phrase.count)..<end]
            return found.dropLast().elementsEqual(phrase.dropLast()) && isSameOrPlural(found.last ?? "", of: last)
        }
    }

    private static func isSameOrPlural(_ word: String, of singular: String) -> Bool {
        word == singular || word == singular + "s" || word == singular + "es"
            || (singular.hasSuffix("y") && word == singular.dropLast() + "ies")
    }

    /// The match in a category: a specific phrase beats a general one, then the
    /// one nearest the end wins, then the longest. English puts the thing last,
    /// so "Leica M Lenses" are lenses.
    private static func lastNamed(in words: [String], from phrases: [Phrase]) -> Phrase? {
        best(in: words, from: phrases) { ($0.isGeneral ? 0 : 1, $1, $0.words.count) }
    }

    /// The match in a name, where the longest comes before the nearest: a name
    /// lists its extras last, as "Contax G2 with 45mm lens" does.
    private static func longest(in words: [String], from phrases: [Phrase]) -> Phrase? {
        best(in: words, from: phrases) { ($0.isGeneral ? 0 : 1, $0.words.count, $1) }
    }

    private static func best(
        in words: [String], from phrases: [Phrase], by rank: (Phrase, _ end: Int) -> (Int, Int, Int)
    ) -> Phrase? {
        phrases
            .compactMap { phrase in end(of: phrase.words, in: words).map { (phrase: phrase, rank: rank(phrase, $0)) } }
            .max { $0.rank < $1.rank }?
            .phrase
    }

    /// Some words mean another thing beside others: an amp and a monitor in
    /// hi-fi, and a keyboard and a case among computers.
    private static func drawing(for phrase: Phrase, under path: [[String]]) -> GearDrawing {
        func isUnder(_ settings: [[String]]) -> Bool {
            settings.contains { setting in path.contains { end(of: setting, in: $0) != nil } }
        }
        switch phrase.words {
        case ["amp"], ["amplifier"]: return isUnder(audioSettings) ? .hifi : phrase.drawing
        case ["monitor"]: return isUnder(audioSettings) ? .speaker : phrase.drawing
        case ["keyboard"]: return isUnder(computerSettings) ? .computerkeyboard : phrase.drawing
        // Cases for a laptop are for carrying it.
        case ["case"]: return isUnder(towerSettings) && !isUnder(carried) ? .pctower : phrase.drawing
        default: return phrase.drawing
        }
    }

    // MARK: - The table

    private static let cameras: Set<GearDrawing> = [.slr, .range, .compact]
    private static let guitars: Set<GearDrawing> = [.strat, .lespaul]
    /// Not the laptop: "laptop memory" is a part of one.
    private static let components: Set<GearDrawing> = [
        .pctower, .graphicscard, .display, .keyboard, .computerkeyboard,
    ]
    private static let computers: Set<GearDrawing> = [.pctower, .keyboard, .computerkeyboard]

    private static let audioSettings = [["audio"], ["audiophile"], ["hifi"], ["hi", "fi"], ["stereo"]]
    private static let computerSettings = [
        ["computer"], ["laptop"], ["desktop"], ["pc"], ["mac"], ["imac"], ["macbook"],
    ]
    private static let towerSettings = [["computer"], ["desktop"], ["pc"]]
    private static let carried = [["laptop"], ["macbook"], ["tablet"], ["keyboard"]]

    /// "Desktop" leaves nothing to the name. It is here to give way to whatever
    /// stands on one: a desktop monitor is a monitor.
    private static let generalPhrases: [String: Set<GearDrawing>] = [
        "camera": cameras, "film body": cameras, "medium format": cameras, "large format": cameras,
        "guitar": guitars, "electric guitar": guitars,
        "computer": computers, "pc component": components,
        "desktop": [], "desktop computer": [], "desktop pc": [],
    ]

    private static let phrases: [Phrase] = [(things, false), (models, true)].flatMap { table, isModel in
        table.map { text, drawing in
            Phrase(
                words: words(of: text), drawing: drawing,
                choices: generalPhrases[text], isModel: isModel
            )
        }
    }

    // "Photography", "Music" and "Audio" are left out on purpose: matched on
    // the way out, they would stop the name from being asked.
    private static let things: [(String, GearDrawing)] = [
        ("camera", .slr), ("slr", .slr), ("dslr", .slr), ("mirrorless", .slr),
        ("medium format", .slr), ("large format", .slr), ("film body", .slr),
        ("rangefinder", .range),
        ("compact", .compact), ("compact camera", .compact), ("point and shoot", .compact),
        ("point shoot", .compact),
        ("instant camera", .compact),
        ("lens", .lens), ("camera lens", .lens), ("filter", .lens), ("teleconverter", .lens), ("extender", .lens),
        ("tripod", .tripod), ("monopod", .tripod), ("light stand", .tripod), ("mic stand", .tripod),
        ("ball head", .head), ("tripod head", .head), ("gimbal head", .head), ("gimbal", .head),
        ("clamp", .clamp), ("plate", .clamp), ("quick release", .clamp), ("l bracket", .clamp), ("bracket", .clamp),
        ("bag", .bag), ("camera bag", .bag), ("backpack", .bag), ("sling", .bag), ("pouch", .bag), ("gig bag", .bag),

        ("guitar", .strat), ("electric guitar", .strat), ("acoustic guitar", .strat), ("bass", .strat),
        ("bass guitar", .strat), ("stratocaster", .strat), ("strat", .strat), ("telecaster", .strat),
        ("jazzmaster", .strat), ("ukulele", .strat),
        ("les paul", .lespaul), ("single cut", .lespaul), ("sg", .lespaul),
        ("amp", .amp), ("amplifier", .amp), ("combo", .amp), ("amp head", .amp), ("guitar amp", .amp),
        ("guitar amplifier", .amp), ("bass amp", .amp), ("bass amplifier", .amp),
        ("pedal", .pedal), ("stompbox", .pedal), ("effect", .pedal), ("pedalboard", .pedal),
        ("keyboard", .keyboard), ("synth", .keyboard), ("synthesizer", .keyboard), ("piano", .keyboard),
        ("organ", .keyboard),
        ("music keyboard", .keyboard), ("midi keyboard", .keyboard),
        ("mic", .mic), ("microphone", .mic),

        ("headphone", .headphones), ("earphone", .headphones), ("earbud", .headphones), ("iem", .headphones),
        ("in ear monitor", .headphones), ("headset", .headphones),
        ("turntable", .turntable), ("record player", .turntable), ("cartridge", .turntable), ("tonearm", .turntable),
        ("speaker", .speaker), ("loudspeaker", .speaker), ("subwoofer", .speaker), ("studio monitor", .speaker),
        ("cabinet", .speaker), ("cab", .speaker),
        ("hi fi", .hifi), ("hifi", .hifi), ("stereo", .hifi), ("receiver", .hifi), ("preamp", .hifi),
        ("preamplifier", .hifi), ("phono stage", .hifi), ("power amp", .hifi), ("power amplifier", .hifi),
        ("integrated amp", .hifi), ("integrated amplifier", .hifi), ("headphone amp", .hifi),
        ("headphone amplifier", .hifi),
        ("dac", .hifi), ("streamer", .hifi), ("cd player", .hifi), ("tuner", .hifi), ("tape deck", .hifi),
        ("cassette deck", .hifi),

        ("computer", .computer), ("laptop", .computer), ("macbook", .computer),
        ("imac", .computer), ("tablet", .computer),
        ("display", .display), ("monitor", .display), ("screen", .display), ("tv", .display),
        ("television", .display),
        ("graphics card", .graphicscard), ("gpu", .graphicscard),
        ("computer keyboard", .computerkeyboard),
        ("desktop", .pctower), ("desktop computer", .pctower), ("desktop pc", .pctower),
        ("pc case", .pctower), ("computer case", .pctower), ("pc component", .pctower),
        ("case", .case), ("flight case", .case),
    ]

    private static let models: [(String, GearDrawing)] = [
        ("leica m", .range), ("leica mp", .range), ("leica m2", .range), ("leica m3", .range),
        ("leica m4", .range), ("leica m5", .range), ("leica m6", .range), ("leica m7", .range),
        ("leica m8", .range), ("leica m9", .range), ("leica m10", .range), ("leica m11", .range),
        ("contax g1", .range), ("contax g2", .range), ("bessa", .range), ("mamiya 6", .range), ("mamiya 7", .range),
        ("contax t2", .compact), ("contax t3", .compact), ("x100", .compact), ("x100s", .compact),
        ("x100t", .compact), ("x100f", .compact), ("x100v", .compact), ("x100vi", .compact),
        ("ricoh gr", .compact), ("olympus xa", .compact), ("mju", .compact), ("minilux", .compact),
        ("rollei 35", .compact),
    ]
}
