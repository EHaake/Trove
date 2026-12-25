import SwiftUI
import Testing
@testable import Trove

/// `025` plan §14 D3, G25: a page's title is 47 pt on up to two lines, and
/// 36 when it would take more or when one of its words is wider than the page.
@Suite("Page title", .serialized)
struct PageTitleTests {
    private struct Expected: Sendable {
        let name: String
        let size: DynamicTypeSize
        let role: Role
        let lines: Int
    }

    private enum Role { case title, titleLong }

    private static let expected: [Expected] = [
        Expected(name: "Items", size: .large, role: .title, lines: 1),
        Expected(name: "Items", size: .xxxLarge, role: .title, lines: 1),
        Expected(name: "Items", size: .accessibility5, role: .title, lines: 1),
        // One word, so only its width can turn it down: broken, it would take
        // two lines.
        Expected(name: "Hasselblad", size: .large, role: .title, lines: 1),
        Expected(name: "Hasselblad", size: .xxxLarge, role: .title, lines: 1),
        Expected(name: "Hasselblad", size: .accessibility5, role: .titleLong, lines: 1),
        Expected(name: "Hasselblad 500C/M", size: .large, role: .title, lines: 2),
        Expected(name: "Hasselblad 500C/M", size: .xxxLarge, role: .title, lines: 2),
        Expected(name: "Hasselblad 500C/M", size: .accessibility5, role: .titleLong, lines: 2),
        // Three lines at 47, so only the two-line limit turns it down.
        Expected(name: "Sennheiser HD 800 S Headphones", size: .large, role: .titleLong, lines: 2),
        Expected(name: UITestSeed.lookLongName, size: .large, role: .titleLong, lines: 3),
        Expected(name: UITestSeed.lookLongName, size: .xxxLarge, role: .titleLong, lines: 4),
        Expected(name: UITestSeed.lookLongName, size: .accessibility5, role: .titleLong, lines: 6),
    ]

    /// Each title on a 375 pt phone, in one open screen as the text size
    /// changes, beside a letter drawn in each of the two sizes. The title is as
    /// tall as its own lines, so what follows it stands clear.
    ///
    /// Its mutations: the word rule removed → red, "Hasselblad" at the largest
    /// size; three lines allowed at 47 → red, the Sennheiser; both texts at 47
    /// → red; `fixedSize` removed from the smaller → red, cut; the title placed
    /// with the layout's own proposal → red.
    @Test func aTitleTakesTheLargerSizeWhereItFits() async throws {
        for name in Set(Self.expected.map(\.name)) {
            let measured = Measured()
            let host = try ScreenHost(over: makeInMemoryContainer(), height: 1_500) {
                VStack(alignment: .leading) {
                    PageTitle(name).onGeometryChange(for: CGFloat.self, of: \.size.height) { measured.height = $0 }
                    Text(verbatim: "47").serif(.title)
                    Text(verbatim: "36").serif(.titleLong)
                }
                .padding(.horizontal, ThemeMetrics.standard.gutter)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            defer { host.close() }

            for expected in Self.expected where expected.name == name {
                host.set(expected.size)
                let texts = try await host.texts(awaiting: [name, "47", "36"])
                let larger = try #require(texts.first { $0.string == "47" }).lineHeight
                let smaller = try #require(texts.first { $0.string == "36" }).lineHeight
                try #require(larger > smaller * 1.2, "the two sizes draw lines of \(larger) and \(smaller)")

                let titles = texts.filter { !["47", "36"].contains($0.string) }
                try #require(titles.map(\.string) == [name], "\(expected.size): drawn are \(titles)")
                let title = titles[0]
                let measure = "\(name) at \(expected.size): \(title.lineCount) lines of \(title.lineHeight), \(measured.height) tall; 47 is \(larger), 36 is \(smaller)"
                print("Page title — \(measure)")
                #expect(!title.isShortened, "cut: \(measure)")
                #expect(abs(title.lineHeight - (expected.role == .title ? larger : smaller)) < 0.5, "the wrong size: \(measure)")
                #expect(title.lineCount == expected.lines, "\(measure)")
                #expect(abs(measured.height - CGFloat(title.lineCount) * title.lineHeight) < 1.5, "its height isn't its lines': \(measure)")
            }
        }
    }

    /// A reading counts a text once however often the system draws it, and still
    /// counts each of two that say the same. The mode changing under the
    /// reading has the screen laid out and drawn again within one pass.
    ///
    /// Its mutations: every drawing counted → red; texts told apart by their
    /// words → red.
    @Test func aTextIsCountedOncePerPlaceAndNotPerDrawing() async throws {
        let host = try ScreenHost(over: makeInMemoryContainer(), height: 667) {
            VStack(alignment: .leading) {
                PageTitle("Items")
                Text(verbatim: "Twin").serif(.title)
                Text(verbatim: "Twin").serif(.title)
            }
        }
        defer { host.close() }
        let redraws = Task {
            // With rests between, or no pass would ever end.
            while !Task.isCancelled {
                for mode in [UIUserInterfaceStyle.dark, .light] {
                    host.set(.accessibility5, mode)
                    try? await Task.sleep(for: .milliseconds(4))
                }
                try? await Task.sleep(for: .milliseconds(30))
            }
        }
        defer { redraws.cancel() }
        for _ in 0..<10 {
            let drawn = try await host.texts(awaiting: ["Items", "Twin"]).map(\.string)
            #expect(drawn == ["Items", "Twin", "Twin"])
        }
    }

    /// The two texts it only measures aren't there for VoiceOver.
    ///
    /// Its mutation: the two left showing → red.
    @Test func aTitleIsSpokenOnce() async throws {
        let host = try ScreenHost(over: makeInMemoryContainer(), height: 667) { PageTitle("Hasselblad 500C/M") }
        defer { host.close() }
        let spoken = await host.elements().compactMap(\.accessibilityLabel)
        #expect(spoken == ["Hasselblad 500C/M"], "VoiceOver finds \(spoken)")
    }

    /// Each kind of page has its title as one heading, and says it once. That
    /// the bar's small one stays silent once it shows is `OverviewScreenTests`'.
    ///
    /// Its mutations: the trait off `PageTitle` → red, all; the Overview's title
    /// as an element of its own again → red, both of its pages.
    @Test(arguments: [
        (HostedScreen.overview, "Trove"), (.overviewOfACategory, "Photography, Cameras, Medium format"), (.items, "Items"),
        (.itemPage, "Hasselblad 500C/M"), (.sellPlan, "Leica M6"), (.settings, "Settings"), (.importReview, "Import this file?"),
    ])
    func aPagesTitleIsItsOneHeading(screen: HostedScreen, title: String) async throws {
        let host = try await screen.host()
        defer { host.close() }
        _ = try await host.texts(awaiting: screen.expected)
        let elements = await host.elements()
        let headings = elements.filter { $0.accessibilityTraits.contains(.header) }.compactMap(\.accessibilityLabel)
        #expect(headings.filter { $0 == title }.count == 1, "\(headings)")
        // A tab button can say the same.
        let spoken = elements.filter { !$0.accessibilityTraits.contains(.button) && $0.accessibilityLabel == title }
        #expect(spoken.count == 1, "\"\(title)\" is spoken \(spoken.count) times")
    }

    private final class Measured {
        var height: CGFloat = 0
    }
}
