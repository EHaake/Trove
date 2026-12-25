import SwiftUI
import Testing
import UIKit
@testable import Trove

/// The market match and stock photo sheets as the phone draws them (`025`
/// T018b). That nothing on them is cut off is `ScreenFitTests`'.
@Suite("Market and photo sheets", .serialized)
struct MarketAndPhotoSheetTests {
    private static let gutter = ThemeMetrics.standard.gutter

    private static let candidates = (1...9).map {
        MarketCandidate(
            id: $0, slug: "telecaster-\($0)", title: "Telecaster \($0)", brand: "Fender",
            imageURL: nil, usedLowCents: 45_000, usedTotal: 12
        )
    }

    /// Their pictures are looked for in this address, which has none.
    private static let photos = (1...4).map {
        StockPhotoCandidate(
            id: $0, title: "File:\($0).jpg", thumbnailURL: URL(filePath: "/dev/null"), storageURL: URL(filePath: "/dev/null"),
            attribution: StockPhotoAttribution(author: "J. Doe", licenseName: "CC0", sourceURL: URL(filePath: "/dev/null"))
        )
    }

    private func step(median: Int = 145_000) -> MarketValueStep {
        let record = MarketFigureRecord(subjectID: UUID(), subjectKind: .owned, productID: 1, fetchedAt: .now)
        record.medianCents = median
        record.lowCents = 110_000
        record.highCents = 200_000
        record.p10Cents = 115_000
        record.p90Cents = 190_000
        record.count = 12
        return MarketValueStep(figure: MarketSnapshotValue(record: record))
    }

    private func open(height: CGFloat = 812, @ViewBuilder _ view: () -> some View) throws -> ScreenHost {
        try ScreenHost(over: makeInMemoryContainer(), inSheet: true, height: height, content: view)
    }

    private func picker(
        _ result: Result<[MarketCandidate], MarketError>, pick: @escaping (MarketCandidate) async -> Void = { _ in }
    ) throws -> ScreenHost {
        try open {
            MarketMatchView(
                viewModel: MarketMatchViewModel(seed: "Telecaster", service: MarketServiceSpy(search: [result])),
                pick: pick, cancel: {}
            )
        }
    }

    private func element(_ label: String, on host: ScreenHost) async throws -> NSObject {
        try #require(await host.elements().first { $0.accessibilityLabel == label }, "no \(label)")
    }

    // MARK: - The two short steps

    enum Step: CaseIterable {
        case marketNotice, photoNotice, value

        var buttons: [String] { self == .value ? ["Use $1,450 as my value", "Not now"] : ["Continue", "Not now"] }

        var title: String {
            switch self {
            case .marketNotice: "Find on Reverb"
            case .photoNotice: "Choose a photo"
            case .value: "Set your value"
            }
        }
    }

    /// At half height a 375 pt phone shows a whole step, its buttons included.
    /// At the largest text size the buttons are at the end of what scrolls, or
    /// they would leave no room to read in.
    ///
    /// Its mutations: the spread under the figure → red, the value step; the
    /// buttons pinned at every size → red, all; no scroll → red, all.
    @Test(arguments: Step.allCases)
    func aStepFitsAtHalfHeightAndScrollsAtTheLargestSize(step: Step) async throws {
        let host = try open {
            Group {
                switch step {
                case .marketNotice: MarketNoticeView(continueAction: {}, declineAction: {})
                case .photoNotice: PhotoNoticeView(continueAction: {}, declineAction: {})
                case .value:
                    MarketValueStepView(
                        step: self.step(), isWanted: false, productTitle: "Fender American Professional II Telecaster", year: 1975,
                        actions: MarketValueStepActions(choose: { _ in }, use: { _ in }, notNow: {})
                    )
                }
            }
            .presentationDetents([.medium])
        }
        defer { host.close() }
        _ = try await host.texts(awaiting: step.buttons)

        let title = try await element(step.title, on: host)
        #expect(title.accessibilityFrame.minY > 350, "the sheet isn't at half height")
        // Its spare room, with what the phone's own foot takes.
        #expect(try host.scrollRoom() < 1, "it has to scroll")

        host.set(.accessibility5)
        _ = try await host.texts(awaiting: step.buttons)
        #expect(try host.scrollRoom() > 300)
        try host.scroll(to: host.scrollRoom())
        _ = try await host.texts()
        for label in step.buttons {
            let button = try await element(label, on: host).accessibilityFrame
            #expect(button.height >= 60 && button.maxY <= 812 && button.minX > Self.gutter - 1, "\(label) is at \(button)")
        }
    }

    // MARK: - The pickers

    /// A row picks the candidate, and its link stands under the name, as tall as
    /// a finger and clear of what picks.
    ///
    /// Its mutations: the link's `leading` padding off → red; the link in the
    /// system's plain style → red; the button's action emptied → red.
    @Test func aCandidateIsPickedAndItsLinkStandsUnderItsName() async throws {
        var picked: [Int] = []
        let host = try picker(.success(Self.candidates)) { picked.append($0.id) }
        defer { host.close() }
        _ = try await host.texts(awaiting: ["Telecaster 1"])

        let elements = await host.elements()
        let row = try #require(elements.first { $0.accessibilityLabel?.hasPrefix("Telecaster 1") == true && $0.accessibilityTraits.contains(.button) })
        let link = try #require(elements.first { $0.accessibilityLabel == "View on Reverb" })
        #expect(abs(row.accessibilityFrame.minX - Self.gutter) < 0.5)
        #expect(abs(link.accessibilityFrame.minX - Self.gutter - 69) < 0.5, "the link is at \(link.accessibilityFrame)")
        #expect(link.accessibilityFrame.height >= 43.5 && link.accessibilityFrame.minY >= row.accessibilityFrame.maxY - 0.5)
        #expect(link.accessibilityTraits.contains(.link) && link.accessibilityHint == MarketCopy.reverbLinkHint)

        #expect(row.accessibilityActivate())
        for _ in 0..<50 where picked.isEmpty { try await Task.sleep(for: .milliseconds(10)) }
        #expect(picked == [1])
    }

    /// Criterion 5: each row's number is in the margin, level with the middle of
    /// its picture and not of the row, which has a link under the name.
    ///
    /// Its mutations: the rows without a number → red; the picture without its
    /// guide → red; every row numbered 1 → red.
    @Test func eachCandidateIsNumberedBesideItsPicture() async throws {
        let host = try picker(.success(Self.candidates))
        defer { host.close() }
        host.set(.large)
        let texts = try await host.texts(awaiting: ["Telecaster 3", "03"]).map(\.string)
        #expect(texts.contains("01") && texts.contains("02") && texts.contains("03"), "drawn are \(texts)")

        let rows = await host.elements().filter { $0.accessibilityLabel?.hasPrefix("Telecaster ") == true }.map(\.accessibilityFrame)
        let picture = try Drawing(host.picture())
        for row in rows.prefix(3) {
            let margin = CGRect(x: 0, y: row.minY - 12, width: Self.gutter, height: row.height + 50)
            let number = try #require(picture.box(of: ThemeColors.light.brass, in: margin), "no number beside \(row)")
            print("Candidate: the row is \(row), its number \(number)")
            #expect(abs(number.midY - row.minY - ThemeMetrics.standard.thumbnailSize.height / 2) < 2, "the number is at \(number), the row at \(row)")
        }
    }

    /// The header stays, on the sheet's own ground, and has its line once the
    /// rows are under it.
    ///
    /// Its mutations: the scroll's distance not handed on → red; the ground left
    /// at `page` → red.
    @Test(arguments: [UIUserInterfaceStyle.light, .dark])
    func theHeaderStaysAndHasALineOnceScrolled(mode: UIUserInterfaceStyle) async throws {
        let colors: ThemeColors = mode == .light ? .light : .dark
        let host = try picker(.success(Self.candidates))
        defer { host.close() }
        host.set(.large, mode)
        _ = try await host.texts(awaiting: ["Telecaster 1"])
        let title = try await element("Find on Reverb", on: host).accessibilityFrame

        func hasLine() async throws -> Bool {
            var drawing = try Drawing(host.picture())
            func isOnItsGround() -> Bool { Perceptual.distance(drawing.pixel(atX: 22, y: title.midY), colors.raise) < 0.005 }
            // The sheet can still be on its way up.
            for _ in 0..<20 where !isOnItsGround() {
                try await Task.sleep(for: .milliseconds(100))
                drawing = try Drawing(host.picture())
            }
            #expect(isOnItsGround(), "not the sheet's ground")
            return stride(from: title.maxY, to: title.maxY + 8, by: 1.0 / 3).contains { y in
                stride(from: 1.5, to: 374, by: 4).allSatisfy { Perceptual.distance(drawing.pixel(atX: $0, y: y), colors.rule) < 0.02 }
            }
        }
        let atRest = try await hasLine()
        try host.scroll(to: 200)
        _ = try await host.texts()
        let scrolled = try await hasLine()
        let after = try await element("Find on Reverb", on: host).accessibilityFrame
        #expect(!atRest && scrolled && after == title)
    }

    /// A search that found nothing says so in the middle of the room.
    ///
    /// Its mutation: the least height off the empty state → red.
    @Test func aFailedSearchStandsInTheMiddle() async throws {
        let host = try picker(.failure(.rateLimited))
        defer { host.close() }
        _ = try await host.texts(awaiting: [MarketCopy.rateLimited])

        let button = try await element("Try again", on: host)
        #expect((480...640).contains(button.accessibilityFrame.midY), "Try again is at \(button.accessibilityFrame)")
        #expect(try host.scrollRoom() < 1)
    }

    /// Two photos to a line, and one at the accessibility sizes, where half a
    /// phone would break a photographer's name inside a word.
    ///
    /// Its mutations: two columns at every size → red; square photos → red.
    @Test func thePhotosStandTwoToALineAndOneAtTheLargestSize() async throws {
        let host = try open {
            PhotoPickerSheetView(
                viewModel: PhotoFetchViewModel(seed: "Leica M6", service: StockPhotoServiceSpy(search: [.success(Self.photos)])),
                store: { _ in }, cancel: {}
            )
        }
        defer { host.close() }
        _ = try await host.texts(awaiting: ["J. Doe · CC0"])
        func frames() async -> [CGRect] {
            await host.elements().filter { $0.accessibilityLabel?.contains("File:") == true }.map(\.accessibilityFrame)
        }

        let two = await frames()
        try #require(two.count == 4)
        #expect(two[0].minY == two[1].minY && two[2].minY > two[0].maxY)
        #expect(abs(two[0].width - 152.5) < 1 && abs(two[1].minX - two[0].maxX - 18) < 1, "they are at \(two)")
        // The photo's 4:3, the gap and one line of credit.
        #expect((130...148).contains(two[0].height), "a photo and its credit are \(two[0].height) tall")

        host.set(.accessibility5)
        _ = try await host.texts()
        let one = await frames()
        #expect(one.count > 1 && one.allSatisfy { abs($0.width - 323) < 1 }, "they are at \(one)")
    }

    // MARK: - The slider's captions

    /// "median" stands under its mark, and on a line of its own where an amount
    /// is in the way; the captions grow with the text.
    ///
    /// Its mutations: every caption on the first line → red; the captions held at
    /// the default size → red.
    @Test func aCaptionInTheWayTakesTheNextLine() throws {
        func height(_ median: Int, _ size: DynamicTypeSize) throws -> CGFloat {
            let slider = MarketValueSlider(step: step(median: median), isWanted: false) { _ in }.frame(width: 323)
            return try Drawing(slider, .light, size).size.height - MarketValueSlider.trackRowHeight - MarketValueSlider.rowGap
        }
        let oneLine = try height(150_000, .large)
        let atTheLowEnd = try height(118_000, .large)
        let atTheHighEnd = try height(189_000, .large)
        let largest = try height(150_000, .accessibility5)

        #expect((14...20).contains(oneLine), "one line of captions is \(oneLine) tall")
        #expect(abs(atTheLowEnd - 2 * oneLine) < 1 && abs(atTheHighEnd - 2 * oneLine) < 1, "\(atTheLowEnd), \(atTheHighEnd)")
        #expect(largest > 4 * oneLine, "at the largest size they are \(largest) tall")
    }
}
