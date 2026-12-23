import CoreGraphics
import SwiftUI
import Testing
import UIKit
@testable import Trove

/// `025` plan §5, G11 (spec criteria 6 and 7): the numerals a rating is set
/// with, the word beside them, the wishlist's three words, and what VoiceOver
/// gets.
///
/// VoiceOver is asked for real: each view is put in a window and its
/// accessibility tree is read, and stepped, from there. A finger's tap is the
/// UI suite's, `testKeepIsSetWithATapAndIsFixedOnASoldPage`.
@Suite("Rating field", .serialized)
@MainActor
struct RatingFieldTests {
    @Observable
    final class Rating {
        var value: Int
        init(_ value: Int) { self.value = value }
    }

    private struct Field: View {
        @Bindable var rating: Rating
        var isInteractive = true

        var body: some View {
            RatingField(
                title: "Keep", count: 5, value: $rating.value,
                word: { DesireLevel(clamping: $0).summary }, isInteractive: isInteractive
            )
        }
    }

    /// Its mutations: no upper end → red; a value off the scale stepped from
    /// where it is → red, 99.
    @Test(arguments: [(1, -1, 1), (1, 1, 2), (4, 1, 5), (5, 1, 5), (99, 0, 5), (-4, 0, 1)])
    func steppingStopsAtBothEnds(from value: Int, by change: Int, to expected: Int) {
        #expect(RatingField.stepped(value, by: change, count: 5) == expected)
    }

    // MARK: - VoiceOver

    /// Its mutations: the word read once, from the first value → red; no
    /// `accessibilityValue` → red; `.increment` and `.decrement` the wrong way
    /// round → red; stepping from the stored value → red, from 99.
    @Test(arguments: [(1, [1, 1, 1, 1, 1]), (5, [-1, -1, -1, -1, -1]), (99, [-1, 1, 1])])
    func voiceOverReadsTheNumberTheScaleAndTheWordAndStepsThem(from start: Int, by changes: [Int]) async throws {
        let rating = Rating(start)
        let screen = try AccessibleWindow(Field(rating: rating))
        defer { screen.close() }

        func reads(_ number: Int, _ word: String) async throws -> NSObject {
            let elements = await screen.elements()
            let numerals = elements.filter { $0.accessibilityTraits.contains(.adjustable) }
            try #require(numerals.count == 1, "\(numerals.count) adjustable elements")
            #expect(numerals[0].accessibilityLabel == "Keep")
            #expect(numerals[0].accessibilityValue == "\(number) of 5, \(word)")
            #expect(elements.contains { $0.accessibilityLabel == word }, "the heading doesn't say \(word)")
            #expect(elements.count == 3, "a numeral is an element of its own: \(elements.map(\.accessibilityLabel))")
            return numerals[0]
        }
        let words = ["Ready to sell", "Leaning sell", "On the fence", "Keeping", "Never selling"]

        var number = min(start, 5)
        for change in changes {
            let numerals = try await reads(number, words[number - 1])
            if change > 0 { numerals.accessibilityIncrement() } else { numerals.accessibilityDecrement() }
            number = min(max(number + change, 1), 5)
            #expect(rating.value == number)
        }
        _ = try await reads(number, words[number - 1])
    }

    /// VoiceOver answers an activation nobody handles with a touch in the middle
    /// of the element, and a touch there sets 3.
    ///
    /// Its mutations: no default action → red; one that writes a number → red;
    /// the button trait left on → red.
    @Test func activatingTheNumeralsSetsNothing() async throws {
        let rating = Rating(5)
        let screen = try AccessibleWindow(Field(rating: rating))
        defer { screen.close() }

        let elements = await screen.elements()
        let numerals = try #require(elements.first { $0.accessibilityTraits.contains(.adjustable) })
        #expect(numerals.accessibilityActivate(), "left to VoiceOver, which touches a numeral")
        #expect(rating.value == 5)
        #expect(!numerals.accessibilityTraits.contains(.button), "it is said to be a button")
    }

    /// Its mutation: the adjustable action on both → red.
    @Test func fixedNumeralsAreReadAndCantBeStepped() async throws {
        let rating = Rating(2)
        let screen = try AccessibleWindow(Field(rating: rating, isInteractive: false))
        defer { screen.close() }

        let elements = await screen.elements()
        let numerals = try #require(elements.first { $0.accessibilityValue == "2 of 5, Leaning sell" })
        #expect(!numerals.accessibilityTraits.contains(.adjustable))
        numerals.accessibilityIncrement()
        #expect(rating.value == 2)
    }

    // MARK: - What is drawn

    /// The chosen numeral is underlined in brass, 22 × 2, in the middle of its
    /// share of the width, and it alone is `ink`.
    ///
    /// Its mutations: the underline under every numeral → red; the chosen one
    /// in `label` → red; numerals as wide as their digits → red.
    @Test(arguments: [5, 6], [ContrastTests.Palette.light, .dark])
    func theChosenNumeralIsInkOverABrassLine(count: Int, palette: ContrastTests.Palette) throws {
        let theme: Theme = palette == .light ? .light : .dark
        let share = Self.room / CGFloat(count)
        for number in 1...count {
            let field = try draw(number, of: count, theme, .large)
            let line = try #require(field.box(of: theme.colors.brass), "\(number) has no line under it")
            #expect(abs(line.width - 22) < 1 && abs(line.height - 2) < 0.5, "the line is \(line)")
            #expect(abs(line.midX - share * (CGFloat(number) - 0.5)) < 0.7, "\(number)'s line is centered on \(line.midX)")

            let ink = try #require(field.box(of: theme.colors.ink, below: Self.headingHeight), "\(number) isn't in ink")
            #expect(
                ink.minX >= share * CGFloat(number - 1) && ink.maxX <= share * CGFloat(number) && ink.maxY < line.minY,
                "\(number) is drawn at \(ink)"
            )
        }
    }

    /// Its mutations: every numeral on one line at every size → red; the
    /// numerals' height fixed at 50 → red.
    @Test func atTheLargestSizeTheNumeralsGoThreeToALine() throws {
        let colors = ThemeColors.light
        let largest = try (1...5).map {
            try #require(try draw($0, of: 5, .light, .accessibility5).box(of: colors.brass))
        }
        #expect(Set(largest[0...2].map(\.minY)).count == 1 && Set(largest[3...4].map(\.minY)).count == 1, "\(largest)")
        #expect(abs(largest[0].midX - Self.room / 6) < 0.7, "the first line isn't thirds: \(largest)")
        #expect(largest[3].minX == largest[0].minX && largest[4].minX == largest[1].minX, "\(largest)")

        let digit = try Drawing(Text(verbatim: "4").font(ThemeTypography.standard.numeral), .light, .accessibility5).size.height
        #expect(largest[3].minY - largest[0].minY > digit, "the lines are \(largest[3].minY - largest[0].minY) apart, a numeral \(digit)")
    }

    private static let room = 375 - 2 * ThemeMetrics.standard.gutter
    /// Past the heading, whose word has ink of its own.
    private static let headingHeight: CGFloat = 30

    private func draw(_ value: Int, of count: Int, _ theme: Theme, _ size: DynamicTypeSize) throws -> Drawing {
        try Drawing(
            RatingField(title: "Keep", count: count, value: .constant(value), word: { "\($0)" }).frame(width: Self.room),
            theme, size
        )
    }

    // MARK: - In a row

    /// The rows are one element each, so the rating has to survive in the
    /// sentence VoiceOver reads for the row.
    ///
    /// Its mutations: `KeepLine` without its label → red, both; the line gone
    /// from `SellPlanRow` → red, that one.
    @Test func aRowSaysTheRatingWithItsScaleAndItsWord() async throws {
        let item = Item(
            name: "Hasselblad 500C/M", categoryPath: "Photography/Cameras/Medium format",
            currentValueCents: 385_000, desireToKeep: 4
        )
        let rows = [
            AnyView(ItemRow(item: item)),
            AnyView(SellPlanRow(
                item: item, isSelected: false, toggle: {}, markAsSold: {}, summary: nil, rise: nil, now: .now
            )),
        ]
        for row in rows {
            let screen = try AccessibleWindow(row)
            defer { screen.close() }
            let label = await screen.elements().compactMap(\.accessibilityLabel).first { $0.contains("Hasselblad") }
            #expect(label?.contains("Cameras, Medium format, Keep 4 of 5, Keeping") == true, "the row says \(label ?? "nothing")")
        }
    }

    // MARK: - The wishlist's three words

    /// Its mutations: the chips without their value → red; the chosen chip read
    /// from the stored number unclamped → red, from 9; a chip writing the level
    /// before its own → red.
    @Test(arguments: [(1, 1), (2, 2), (3, 3), (9, 3)])
    func eachWordIsSpokenWithItsPlaceAndSetsItsLevel(from stored: Int, chosen: Int) async throws {
        let rating = Rating(stored)
        let screen = try AccessibleWindow(Words(rating: rating))
        defer { screen.close() }

        for (tapped, now) in [(nil, chosen), (1, 1), (3, 3), (2, 2)] as [(Int?, Int)] {
            if let tapped {
                let chips = await screen.elements()
                try #require(chips.count == 3)
                #expect(chips[tapped - 1].accessibilityActivate())
                #expect(rating.value == tapped)
            }
            let chips = await screen.elements()
            #expect(chips.map(\.accessibilityLabel) == ["Someday", "Soon", "Next"])
            #expect(chips.map(\.accessibilityValue) == ["1 of 3", "2 of 3", "3 of 3"])
            #expect(chips.map { $0.accessibilityTraits.contains(.selected) } == (1...3).map { $0 == now })
        }
    }

    private struct Words: View {
        @Bindable var rating: Rating
        var body: some View { DesireToOwnChips(value: $rating.value) }
    }

    /// Its mutation: the row's line without its label → red.
    @Test func aWishlistRowSaysTheWordWithItsPlace() async throws {
        let wanted = WishlistItem(
            name: "Leica M6", categoryPath: "Photography/Cameras", estimatedCostCents: 310_000, desireToOwn: 3
        )
        let screen = try AccessibleWindow(WishlistRow(item: wanted))
        defer { screen.close() }

        let label = await screen.elements().compactMap(\.accessibilityLabel).first { $0.contains("Leica M6") }
        #expect(label?.contains("Photography, Cameras, Next, 3 of 3") == true, "the row says \(label ?? "nothing")")
    }
}

/// A view in a window, and the elements VoiceOver would find on it.
@MainActor
private final class AccessibleWindow {
    private let window: UIWindow

    init(_ view: some View) throws {
        let scene = try #require(
            UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first,
            "the test host has no window scene to put a view in"
        )
        window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 375, height: 400)
        window.rootViewController = UIHostingController(rootView: view.environment(\.theme, .light))
        window.isHidden = false
    }

    func close() {
        window.isHidden = true
        window.rootViewController = nil
    }

    /// Read until two readings in a row agree, so a change has arrived.
    func elements() async -> [NSObject] {
        var previous: [String] = []
        for _ in 0..<100 {
            window.layoutIfNeeded()
            CATransaction.flush()
            try? await Task.sleep(for: .milliseconds(20))
            let found = elements(in: window)
            let said = found.map { "\($0.accessibilityLabel ?? "") \($0.accessibilityValue ?? "")" }
            if !said.isEmpty, said == previous { return found }
            previous = said
        }
        return []
    }

    private func elements(in object: NSObject) -> [NSObject] {
        if object.isAccessibilityElement { return [object] }
        let count = object.accessibilityElementCount()
        if count != NSNotFound, count > 0 {
            return (0..<count).compactMap { object.accessibilityElement(at: $0) as? NSObject }.flatMap(elements(in:))
        }
        return (object as? UIView)?.subviews.flatMap(elements(in:)) ?? []
    }
}
