import SwiftUI
import Testing
@testable import Trove

@Suite("Row name")
struct RowNameTests {
    /// A name whose line would end at the slash of "f/2.8" ends before it. A
    /// long part breaks after its slash still, or it could be wider than its
    /// line.
    ///
    /// Its mutations: the name drawn as it is → red; every part held together →
    /// red.
    @Test func aShortPartWithASlashStaysTogether() throws {
        for (whole, toTheSlash, line) in [
            ("Nikon NIKKOR Z 70-200mm f/2.8 VR S", "Nikon NIKKOR Z 70-200mm f/", "Nikon NIKKOR Z 70-200mm"),
            ("Nikon Preamplifier/2.8 VR S", "Nikon Preamplifier/", "Nikon Preamplifier/"),
        ] {
            let room = try firstLine(of: toTheSlash, in: 400) + 5
            let drawn = try firstLine(of: whole, in: room), expected = try firstLine(of: line, in: 400)
            #expect(abs(drawn - expected) < 1, "\(whole): the first line is \(drawn) wide, and \(line) \(expected)")
        }
    }

    private func firstLine(of name: String, in room: CGFloat) throws -> CGFloat {
        let drawing = try Drawing(RowName(name).frame(width: room, alignment: .leading), .light, .large)
        return try #require(drawing.ink(on: ThemeColors.light.page, from: 0, to: room, above: 18)).maxX
    }
}
