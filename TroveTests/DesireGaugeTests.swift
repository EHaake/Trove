import CoreGraphics
import Foundation
import SwiftUI
import Testing
@testable import Trove

/// The gauge's touch-to-value mapping — the piece with an off-by-one in it,
/// whose only symptom is a control that sets the wrong number.
@Suite("DesireGauge touch mapping")
struct DesireGaugeTouchTests {
    private let width = DesireGauge.totalWidth(segmentWidth: 30, maxHeight: 18)

    private func value(atFraction fraction: CGFloat) -> Int {
        DesireGauge.value(atX: width * fraction, totalWidth: width)
    }

    @Test(arguments: [(0.0, 1), (0.2, 1), (0.4, 2), (0.5, 2), (0.7, 3), (1.0, 3)])
    func mapsEachThirdOfTheGaugeToItsLevel(fraction: CGFloat, expected: Int) {
        #expect(value(atFraction: fraction) == expected)
    }

    /// Dragging off either end sticks there rather than wrapping.
    @Test func clampsBeyondBothEnds() {
        #expect(DesireGauge.value(atX: -500, totalWidth: width) == 1)
        #expect(DesireGauge.value(atX: width + 500, totalWidth: width) == 3)
    }

    @Test func staysWithinTheScaleAcrossTheWholeControl() {
        for step in stride(from: -0.5, through: 1.5, by: 0.01) {
            let result = value(atFraction: CGFloat(step))
            #expect(result >= 1 && result <= 3, "fraction \(step) produced \(result)")
        }
    }

    /// A zero-width gauge can't be divided into thirds; it must not divide by
    /// zero either.
    @Test func aZeroWidthGaugeReadsAsTheBottomOfTheScale() {
        #expect(DesireGauge.value(atX: 0, totalWidth: 0) == 1)
    }

    /// Tapping a segment has to read back as that segment's own level, the
    /// same contract the dial's knob is held to.
    @Test(arguments: DesireToOwnLevel.allCases)
    func tappingASegmentReadsBackItsOwnLevel(segment: DesireToOwnLevel) {
        let centre = DesireGauge.segmentCentre(segment, segmentWidth: 30, maxHeight: 18)
        let readBack = DesireGauge.value(
            atX: centre.x,
            totalWidth: DesireGauge.totalWidth(segmentWidth: 30, maxHeight: 18)
        )

        #expect(readBack == segment.rawValue)
    }
}

/// Which segments light, and in which tone.
@Suite("DesireGauge fill logic")
struct DesireGaugeFillTests {
    private let colors = ThemeColors.dark

    /// An unfilled segment has no fill at all since `010`'s stepped ramp —
    /// the track is a hairline outline, drawn by the view, not a tone this
    /// function hands back.
    @Test(arguments: DesireToOwnLevel.allCases)
    func segmentsUpToTheLevelAreFilledAndTheRestAreEmptyTrack(level: DesireToOwnLevel) {
        for segment in DesireToOwnLevel.allCases {
            let color = DesireGauge.segmentFill(segment, filledThrough: level, in: colors)
            if segment.rawValue <= level.rawValue {
                #expect(color == DesireGauge.fillTone(segment, in: colors))
            } else {
                #expect(color == nil)
            }
        }
    }

    /// The tone belongs to the segment's position, not to the reading — which
    /// is what makes count and brightness reinforce each other. A ramp keyed
    /// off the level instead would light every segment the same.
    @Test func aSegmentKeepsItsOwnToneWhicheverLevelLitIt() {
        for segment in DesireToOwnLevel.allCases {
            let tones = DesireToOwnLevel.allCases
                .filter { segment.rawValue <= $0.rawValue }
                .map { DesireGauge.segmentFill(segment, filledThrough: $0, in: colors) }

            #expect(Set(tones).count == 1, "segment \(segment.rawValue) changed tone by level")
        }
    }

    /// The brightest tone is the payoff for reaching the top of the scale, so
    /// it must not appear below it.
    @Test func theBrightestToneAppearsOnlyAtTheTopLevel() {
        let brightest = DesireGauge.fillTone(.next, in: colors)

        for level in [DesireToOwnLevel.someday, .soon] {
            let shown = DesireToOwnLevel.allCases
                .map { DesireGauge.segmentFill($0, filledThrough: level, in: colors) }
            #expect(shown.contains(brightest) == false, "level \(level.rawValue) showed \(brightest)")
        }

        let atTop = DesireToOwnLevel.allCases
            .map { DesireGauge.segmentFill($0, filledThrough: .next, in: colors) }
        #expect(atTop.contains(brightest))
    }

    @Test func everySegmentGetsItsOwnTone() {
        let tones = DesireToOwnLevel.allCases.map { DesireGauge.fillTone($0, in: colors) }
        #expect(Set(tones).count == DesireToOwnLevel.allCases.count)
    }
}
