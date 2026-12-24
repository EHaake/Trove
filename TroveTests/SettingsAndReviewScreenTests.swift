import SwiftData
import SwiftUI
import Testing
import UIKit
@testable import Trove

/// Settings and the import review as the phone draws them (`025` T018a). That
/// nothing on them is cut off is `ScreenFitTests`'.
@Suite("Settings and import review screens", .serialized)
struct SettingsAndReviewScreenTests {
    private static let gutter = ThemeMetrics.standard.gutter
    private static let right = ScreenHost.width - gutter

    enum Screen: CaseIterable {
        case settings, review

        var title: String { self == .settings ? "Settings" : "Import this file?" }
    }

    private func open(_ screen: Screen) throws -> ScreenHost {
        let container = try makeInMemoryContainer()
        switch screen {
        case .settings:
            container.mainContext.insert(Item(name: "Contax T2", purchasePriceCents: 80_000))
            let store = try ScreenHost.automaticAppearance()
            return try ScreenHost(over: container, height: 812) {
                NavigationStack { SettingsView(modelContext: container.mainContext, appearanceStore: store) }
            }
        case .review:
            let review = ImportReview(
                summary: ImportSummary(added: 24, skipped: [SkippedRow(rowNumber: 7, reason: "no name")]),
                updates: [], addedNames: (1...24).map { "Lens \($0)" }
            )
            return try ScreenHost(over: container, height: 812) {
                ImportReviewView(
                    content: ImportReviewContent(review: review, target: .items, notice: nil),
                    liveNotice: nil, isImporting: false, confirm: {}, cancel: {}
                )
            }
        }
    }

    /// Whether a rule crosses the whole phone at some height of a part.
    private func hasHairline(_ drawing: Drawing, on colors: ThemeColors, from top: CGFloat, to bottom: CGFloat) -> Bool {
        stride(from: top + 1.0 / 6, to: bottom, by: 1.0 / 3).contains { y in
            stride(from: 0.5, to: ScreenHost.width, by: 1).allSatisfy {
                Perceptual.distance(drawing.pixel(atX: $0, y: y), colors.rule) < 0.02
            }
        }
    }

    /// The bar's words stand at the gutters, one line each. Scrolled, the bar is
    /// solid on the screen's own ground and has its hairline and the small title.
    ///
    /// Its mutations: `fixedSize` off Cancel → red; the padding off any of the
    /// three words → red; no `barGround` → red, both; the ground left at `page`
    /// in Settings → red; the scroll's distance not handed on → red, both.
    @Test(arguments: Screen.allCases, [UIUserInterfaceStyle.light, .dark])
    func theBarIsPlainAtRestAndSolidOnceScrolled(screen: Screen, mode: UIUserInterfaceStyle) async throws {
        let colors: ThemeColors = mode == .light ? .light : .dark
        let ground = screen == .settings ? colors.raise : colors.page
        let host = try open(screen)
        defer { host.close() }
        host.set(.large, mode)
        _ = try await host.texts(awaiting: [screen.title])

        let top = host.safeArea.top
        let rest = try Drawing(host.picture())
        let bar = CGRect(x: 0, y: top, width: ScreenHost.width, height: 48)
        if screen == .review {
            let found = rest.box(of: colors.ink, in: CGRect(x: 0, y: bar.minY, width: 150, height: 48))
            let cancel = try #require(found, "no Cancel")
            #expect(abs(cancel.minX - Self.gutter) < 1.5 && cancel.height < 14, "Cancel is \(cancel)")
        }
        let atTheRight = rest.box(
            of: screen == .settings ? colors.ink : colors.brass, in: CGRect(x: 225, y: bar.minY, width: 150, height: 48)
        )
        let word = try #require(atTheRight, "no word at the right")
        #expect(abs(word.maxX - Self.right) < 1.5, "the word at the right is \(word)")
        // Read first and expected after, or a failure would spend minutes
        // describing the picture.
        let middle = CGRect(x: 110, y: bar.minY, width: 155, height: 44)
        let (isLinedAtRest, titleAtRest) = (
            hasHairline(rest, on: colors, from: bar.minY, to: bar.maxY + 12), rest.box(of: colors.ink, in: middle)
        )
        #expect(!isLinedAtRest, "a hairline at rest")
        #expect(titleAtRest == nil, "a small title at rest")

        for distance in stride(from: CGFloat(200), through: 260, by: 20) {
            try host.scroll(to: distance)
            _ = try await host.texts()
            let scrolled = try Drawing(host.picture())
            let isLined = hasHairline(scrolled, on: colors, from: bar.minY, to: bar.maxY + 12)
            let title = scrolled.box(of: colors.ink, in: middle)
            // Where the page is passing under the clock.
            let under = scrolled.ink(on: ground, from: 0, to: 60, above: top)
            let distanceFromGround = Perceptual.distance(scrolled.pixel(atX: 5, y: top + 20), ground)
            #expect(isLined, "no hairline")
            #expect(title != nil, "no small title")
            #expect(under == nil, "something shows through the clock")
            #expect(distanceFromGround < 0.005, "the bar isn't on the screen's ground")
        }
    }

    /// The person's own request: a light rule between items, and a bolder one
    /// between sections.
    ///
    /// Its mutations: the section's rule at one point → red; the item's at two →
    /// red; the item's across the whole width → red.
    @Test(arguments: [UIUserInterfaceStyle.light, .dark])
    func theRuleBetweenSectionsIsBolderThanTheOneBetweenItems(mode: UIUserInterfaceStyle) async throws {
        let colors: ThemeColors = mode == .light ? .light : .dark
        let host = try open(.review)
        defer { host.close() }
        host.set(.large, mode)
        _ = try await host.texts(awaiting: ["ADDED", "Lens 1"])

        let drawing = try Drawing(host.picture())
        /// The runs of rule down one column, below the title.
        func rules(atX x: CGFloat) -> [CGFloat] {
            var runs: [CGFloat] = [], length = 0
            for y in stride(from: host.safeArea.top + 110 + 1.0 / 6, to: 780, by: 1.0 / 3) {
                if Perceptual.distance(drawing.pixel(atX: x, y: y), colors.rule) < 0.01 {
                    length += 1
                } else if length > 0 {
                    runs.append(CGFloat(length) / 3)
                    length = 0
                }
            }
            return runs
        }
        // Right of every name, and past where an item's rule ends.
        let both = rules(atX: 235), sectionsAlone = rules(atX: 300)
        #expect(sectionsAlone.count == 1 && both.count > 5, "\(sectionsAlone.count) sections' rules, \(both.count) in all")
        #expect(sectionsAlone.allSatisfy { abs($0 - 2) < 0.4 }, "a section's rule is \(sectionsAlone) tall")
        #expect(both.dropFirst().allSatisfy { abs($0 - 1) < 0.4 }, "an item's rule is \(both.dropFirst()) tall")
    }

    /// A row with nothing to act on is quieter, and can still be read.
    ///
    /// Its mutation: the system's plain style on the rows → red.
    @Test(arguments: [UIUserInterfaceStyle.light, .dark])
    func aDimmedRowCanBeRead(mode: UIUserInterfaceStyle) async throws {
        let colors: ThemeColors = mode == .light ? .light : .dark
        let host = try open(.settings)
        defer { host.close() }
        host.set(.large, mode)
        _ = try await host.texts(awaiting: [MarketCopy.refreshAll])

        let row = try #require(await host.elements().first { $0.accessibilityLabel == MarketCopy.refreshAll })
        #expect(row.accessibilityTraits.contains(.notEnabled), "nothing is matched, so the row has nothing to do")
        // Its words, and not the section's label, which has the same color.
        let words = row.accessibilityFrame.insetBy(dx: 0, dy: 14)
        let drawn = try Drawing(host.picture()).box(of: colors.label, in: words)
        #expect(drawn != nil, "its words aren't at full strength")
    }
}
