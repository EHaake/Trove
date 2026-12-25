import Foundation

/// The 1–5 desire-to-keep scale, and what each point on it means in words.
///
/// The rating shows numerals; the summary beside them is what actually tells
/// the user what they picked. Kept here so the form, the item page and the rows
/// all say the same thing.
enum DesireLevel: Int, CaseIterable, Sendable {
    case readyToSell = 1
    case wouldLetItGo
    case undecided
    case keepingForNow
    case absolutelyKeeping

    /// Clamps rather than failing: `Item.desireToKeep` is a plain `Int` whose
    /// range is enforced in the view model, so anything reading a stored value
    /// has to cope with one that predates that rule.
    init(clamping value: Int) {
        self = DesireLevel(rawValue: min(max(value, 1), 5)) ?? .undecided
    }

    /// The words `025`'s spec gives each level. The cases keep their older
    /// names, which nothing user-facing depends on.
    var summary: String {
        switch self {
        case .readyToSell: "Ready to sell"
        case .wouldLetItGo: "Leaning sell"
        case .undecided: "On the fence"
        case .keepingForNow: "Keeping"
        case .absolutelyKeeping: "Never selling"
        }
    }

    /// The line under the summary: what this rating actually *does*, in terms
    /// of behaviour that exists today.
    ///
    /// Design's mock wrote these against a richer sell plan than `010` ships —
    /// target-shortfall escalation ("only offered up if you're far short of a
    /// target") and per-level exclusion overrides. Reworded at the `010`
    /// design review to describe only what's real: `isSellCandidate` decides
    /// who joins the pool, and `SellPlanViewModel.rank` orders it
    /// least-wanted-first. **Revisit when that richer logic lands** — levels 4
    /// and 5 differ in the mock's copy and are deliberately near-synonyms here,
    /// because today they behave identically. `010`'s `tasks.md` carries the
    /// same note, and the "Ratings" table in `tokens.md` the same copy.
    ///
    /// - Parameter isValued: whether the item has a current value. An unvalued
    ///   item can't join a plan whatever its rating (`SellPlanViewModel
    ///   .qualifies`), so saying otherwise would be the same kind of untrue
    ///   promise the rewording exists to remove.
    func detail(isValued: Bool) -> String {
        guard isSellCandidate else {
            switch self {
            case .keepingForNow: return "Left out of the sell-candidate pool."
            default: return "Never offered up. This one stays."
            }
        }
        guard isValued else {
            return "Won't appear in a sell plan until it has a value."
        }
        switch self {
        case .readyToSell: return "First in line when a sell plan needs candidates."
        case .wouldLetItGo: return "Offered early among sell candidates."
        default: return "Still a sell candidate — the last in line."
        }
    }

    /// Whether an item at this level turns up in a Sell Plan's candidate pool.
    /// Mirrors the spec's rule so the form can tell the user what their rating
    /// actually does, rather than leaving the threshold a hidden mechanic.
    var isSellCandidate: Bool { rawValue <= 3 }
}
