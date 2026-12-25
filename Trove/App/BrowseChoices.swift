import Foundation

/// How the person likes to look at the collection: the chart's period, which
/// every page shares, and how each category's pieces are laid out.
///
/// Kept in `UserDefaults`, so on this iPhone only, as `AppearanceStore` keeps its
/// choice.
@Observable
final class BrowseChoices {
    /// What a category's pieces are organized by.
    enum Organize: String, CaseIterable {
        case type, keep, value
    }

    enum Layout: String, CaseIterable {
        case list, squares
    }

    var period: ChartPeriod {
        didSet { defaults.set(period.rawValue, forKey: Self.periodKey) }
    }

    /// What was chosen since launch, by category. Here because a view can't
    /// observe `UserDefaults`.
    private var organized: [String: Organize] = [:]
    private var layouts: [String: Layout] = [:]

    @ObservationIgnored private let defaults: UserDefaults

    /// Renaming a key loses the choices saved under it, so `BrowseChoicesTests`
    /// types them out.
    private static let periodKey = "chart.period"
    private static func organizeKey(_ categoryKey: String) -> String { "category.\(categoryKey).organize" }
    private static func layoutKey(_ categoryKey: String) -> String { "category.\(categoryKey).view" }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        period = Self.saved(Self.periodKey, in: defaults) ?? .threeYears
    }

    /// - Parameter categoryKey: `CategoryPlace.categoryKey`.
    func organize(in categoryKey: String) -> Organize {
        organized[categoryKey] ?? Self.saved(Self.organizeKey(categoryKey), in: defaults) ?? .type
    }

    func setOrganize(_ organize: Organize, in categoryKey: String) {
        organized[categoryKey] = organize
        defaults.set(organize.rawValue, forKey: Self.organizeKey(categoryKey))
    }

    func layout(in categoryKey: String) -> Layout {
        layouts[categoryKey] ?? Self.saved(Self.layoutKey(categoryKey), in: defaults) ?? .list
    }

    func setLayout(_ layout: Layout, in categoryKey: String) {
        layouts[categoryKey] = layout
        defaults.set(layout.rawValue, forKey: Self.layoutKey(categoryKey))
    }

    /// Nil when nothing was saved, or a word this version doesn't know.
    private static func saved<Choice: RawRepresentable>(
        _ key: String, in defaults: UserDefaults
    ) -> Choice? where Choice.RawValue == String {
        guard let word = defaults.string(forKey: key) else { return nil }
        return Choice(rawValue: word)
    }
}
