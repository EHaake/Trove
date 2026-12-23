/// Whether a difference in money is a gain, a loss or neither. Every place that
/// colors one asks this, and `ThemeColors.color(for:)` gives the color.
nonisolated enum GainOrLoss: Sendable {
    case gain, loss, neither

    init(deltaCents: Int) {
        self = deltaCents == 0 ? .neither : deltaCents < 0 ? .loss : .gain
    }
}
