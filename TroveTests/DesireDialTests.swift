import Foundation
import SwiftUI
import Testing
@testable import Trove

/// The dial's touch-to-value mapping.
///
/// This shipped wrong once: the gesture subtracted `startAngle - 90` instead of
/// `startAngle`, borrowing the +90 that belongs to the knob's upward offset.
/// Tapping the "keep" end set 1 instead of 5. Nothing catches that but a hand
/// on the simulator or this suite.
@Suite("DesireDial touch mapping")
struct DesireDialTests {
    private let centre = CGPoint(x: 50, y: 50)
    private let radius: CGFloat = 40
    private let startAngle = Angle.degrees(150)
    private let sweep = Angle.degrees(240)

    /// A point on the dial at a screen bearing measured clockwise from
    /// 3 o'clock — the same convention the arc is drawn in.
    private func point(atScreenDegrees degrees: Double) -> CGPoint {
        let radians = degrees * .pi / 180
        return CGPoint(
            x: centre.x + radius * cos(radians),
            y: centre.y + radius * sin(radians)
        )
    }

    private func value(atScreenDegrees degrees: Double) -> Int {
        DesireDial.value(
            at: point(atScreenDegrees: degrees),
            centre: centre,
            startAngle: startAngle,
            sweep: sweep
        )
    }

    /// The arc starts at 150° (lower left) and sweeps 240° clockwise, so the
    /// five stops land every 60°.
    @Test(arguments: [(150.0, 1), (210.0, 2), (270.0, 3), (330.0, 4), (30.0, 5)])
    func mapsEachStopOnTheArcToItsValue(screenDegrees: Double, expected: Int) {
        #expect(value(atScreenDegrees: screenDegrees) == expected)
    }

    /// Straight up is the middle of the scale — the single easiest position to
    /// eyeball against the running app.
    @Test func twelveOClockIsTheMiddleOfTheScale() {
        #expect(value(atScreenDegrees: 270) == 3)
    }

    @Test func roundsToTheNearestStopBetweenTwoOfThem() {
        #expect(value(atScreenDegrees: 175) == 1)
        #expect(value(atScreenDegrees: 195) == 2)
    }

    /// Below the dial is the gap in the arc. Sliding off either end should
    /// stick at that end rather than leaping to the opposite one.
    @Test func snapsToTheNearerEndInsideTheGap() {
        // Just past the "keep" end at 30°, heading down toward 6 o'clock.
        #expect(value(atScreenDegrees: 50) == 5)
        // Just before the "sell" end at 150°.
        #expect(value(atScreenDegrees: 130) == 1)
    }

    @Test func staysWithinTheScaleForEveryAngle() {
        for degrees in stride(from: 0.0, to: 360.0, by: 1.0) {
            let result = value(atScreenDegrees: degrees)
            #expect(result >= 1 && result <= 5, "angle \(degrees) produced \(result)")
        }
    }

    /// Only the angle matters, so a touch near the centre or outside the ring
    /// still reads as the same value.
    @Test func dependsOnAngleNotDistanceFromCentre() {
        let near = DesireDial.value(
            at: CGPoint(x: centre.x + 5, y: centre.y - 5 * 0.0001),
            centre: centre,
            startAngle: startAngle,
            sweep: sweep
        )
        let far = DesireDial.value(
            at: CGPoint(x: centre.x + 500, y: centre.y - 500 * 0.0001),
            centre: centre,
            startAngle: startAngle,
            sweep: sweep
        )

        #expect(near == far)
    }

    // MARK: - Knob placement

    /// The knob shipped half a stroke-width inboard of the arc at every
    /// value, because it offset by `(diameter - lineWidth) / 2` while the arc
    /// runs at `diameter / 2`. Reads as the dot floating just below the line
    /// it's supposed to be riding.
    @Test(arguments: [36.0, 62.0, 116.0, 130.0] as [CGFloat])
    func theKnobSitsOnTheArcNotInsideIt(diameter: CGFloat) {
        let centre = CGPoint(x: diameter / 2, y: diameter / 2)

        for level in DesireLevel.allCases {
            let knob = DesireDial.knobCentre(
                for: level,
                diameter: diameter,
                startAngle: startAngle,
                sweep: sweep
            )
            let radius = hypot(knob.x - centre.x, knob.y - centre.y)
            #expect(
                abs(radius - diameter / 2) < 0.001,
                "level \(level.rawValue) sits at r=\(radius), arc is at r=\(diameter / 2)"
            )
        }
    }

    /// The other half of the contract, and the one that catches an angle
    /// error rather than a radius one: tapping the knob has to read back as
    /// the value the knob is showing.
    @Test(arguments: DesireLevel.allCases)
    func tappingTheKnobReadsBackItsOwnValue(level: DesireLevel) {
        let diameter: CGFloat = 116
        let knob = DesireDial.knobCentre(
            for: level,
            diameter: diameter,
            startAngle: startAngle,
            sweep: sweep
        )
        let readBack = DesireDial.value(
            at: knob,
            centre: CGPoint(x: diameter / 2, y: diameter / 2),
            startAngle: startAngle,
            sweep: sweep
        )

        #expect(readBack == level.rawValue)
    }

    /// Anchors the ends against the arc's own drawing: 1 at the start of the
    /// sweep, 5 at the end of it.
    @Test func theEndsOfTheScaleSitAtTheEndsOfTheSweep() {
        // Degrees with a tolerance rather than `Angle ==`: the sweep is
        // reached by multiplying through a fraction, so the last stop lands a
        // few ulps off the sum however correct the arithmetic is.
        let start = DesireDial.angle(for: .readyToSell, startAngle: startAngle, sweep: sweep)
        let end = DesireDial.angle(for: .absolutelyKeeping, startAngle: startAngle, sweep: sweep)

        #expect(abs(start.degrees - startAngle.degrees) < 0.001)
        #expect(abs(end.degrees - (startAngle + sweep).degrees) < 0.001)
    }
}
