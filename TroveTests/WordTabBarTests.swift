import SwiftData
import SwiftUI
import Testing
import UIKit
@testable import Trove

/// The app's own tab bar (`025` plan §14 D14), as `ContentView` shows it on a
/// 375 pt phone. What a tap does is `AppRouterTests`' and the UI suite's.
@Suite("Word tab bar", .serialized)
struct WordTabBarTests {
    private static let names = ["Overview", "Items", "Wishlist", "Plans"]
    private static let height: CGFloat = 812

    /// G54. Four names, whole, on one line and at one size at any text size, each
    /// centered in its place with nothing but the word in it. The bar stands
    /// inside the gutters, 27 from the screen's bottom, and is a tab bar to
    /// VoiceOver.
    ///
    /// Its mutations, each red: the word at 20 pt; an icon above the word; the
    /// word moved down by 3; the tab bar trait removed.
    @Test(arguments: [DynamicTypeSize.large, .accessibility5], [UIUserInterfaceStyle.light, .dark])
    func theFourNamesAreWholeAndCentered(size: DynamicTypeSize, mode: UIUserInterfaceStyle) async throws {
        let colors = mode == .light ? ThemeColors.light : .dark
        let host = try Self.app(size, mode)
        defer { host.close() }

        let texts = try await host.texts(awaiting: Self.names)
        for name in Self.names {
            let drawn = texts.filter { $0.string == name }
            #expect(!drawn.isEmpty && drawn.allSatisfy { !$0.isShortened && $0.lineCount == 1 }, "\(name) is drawn as \(drawn)")
        }

        let (bar, places) = try await Self.bar(in: host)
        #expect(places.map(\.accessibilityLabel) == Self.names)
        #expect(bar.accessibilityTraits.contains(.tabBar), "VoiceOver isn't told this is a tab bar")
        let frame = bar.accessibilityFrame
        #expect(frame.minX >= 26 && frame.maxX <= ScreenHost.width - 26, "the bar is \(frame)")
        #expect(abs(frame.minY - (Self.height - 83)) < 0.5 && abs(frame.height - 56) < 0.5, "the bar is \(frame)")

        let picture = try Drawing(host.picture())
        for x in [frame.minX + 0.5, frame.maxX - 0.5] {
            let edge = picture.pixel(atX: x, y: frame.midY)
            #expect(Perceptual.distance(edge, colors.rule) < 0.03, "the bar is drawn elsewhere than its frame, \(edge) at \(x)")
        }
        for place in places {
            let name = place.accessibilityLabel ?? "", frame = place.accessibilityFrame
            let ink = try #require(Self.ink(of: frame, in: picture), "\(name) isn't drawn")
            print("Tab, \(size), \(name): place \(frame), ink \(ink)")
            #expect(ink.height <= 13, "\(name)'s ink is \(ink.height) high")
            #expect(abs(ink.midY - frame.midY) <= 1 && abs(ink.midX - frame.midX) <= 1, "\(name) is off its place's center: \(ink) in \(frame)")
        }
    }

    /// G56. Whichever tab is chosen, `tint` is behind its word and `raise` behind
    /// the others, and every word has 4.5 to 1.
    ///
    /// Its mutations, each red: the chosen fill as `raise`; every word on `tint`;
    /// the chosen word in `raise`.
    @Test(arguments: [UIUserInterfaceStyle.light, .dark])
    func theChosenWordStandsOnPaleBrass(mode: UIUserInterfaceStyle) async throws {
        let colors = mode == .light ? ThemeColors.light : .dark
        let host = try Self.app(.large, mode)
        defer { host.close() }
        _ = try await host.texts(awaiting: Self.names)

        for chosen in Self.names {
            let tab = try #require(try await Self.bar(in: host).places.first { $0.accessibilityLabel == chosen })
            try #require(tab.accessibilityActivate(), "\(chosen) doesn't answer")
            _ = try await host.texts()
            let picture = try Drawing(host.picture())

            for place in try await Self.bar(in: host).places {
                let name = place.accessibilityLabel ?? "", frame = place.accessibilityFrame
                let ground = name == chosen ? colors.tint : colors.raise
                // Under the word's top, and near one end.
                for point in [CGPoint(x: frame.midX, y: frame.minY + 2), CGPoint(x: frame.minX + 3, y: frame.midY)] {
                    let pixel = picture.pixel(atX: point.x, y: point.y)
                    #expect(Perceptual.distance(pixel, ground) < 0.05, "behind \(name) is \(pixel) with \(chosen) chosen")
                }
                let contrast = Self.pixels(of: frame, in: picture).map { Contrast.ratio(Self.color($0.color), on: ground) }.max() ?? 0
                #expect(contrast >= 4.5, "\(name) has \(contrast) to 1 with \(chosen) chosen")
            }
        }
    }

    /// G58. No screen forgets its room: every push goes through `tabDestination`,
    /// which gives it. No running test reaches a push nobody has written yet, so
    /// this reads the source. The UI suite scrolls the screens there are.
    ///
    /// Its mutation: Plans' push as `navigationDestination` again → red.
    @Test func everyPushLeavesRoomForTheBar() throws {
        var destinations: [String: Int] = [:]
        var links = 0
        for file in try SourceScan.swiftFiles(under: "Trove", minimum: 100) {
            let code = try SourceScan.production(file)
            // Without its dot, as the two wrappers call it on themselves.
            let count = code.ranges(of: "navigationDestination(").count
            if count > 0 { destinations[file] = count }
            for link in code.ranges(of: "NavigationLink") {
                links += 1
                #expect(code[link.upperBound...].hasPrefix("(value:"), "\(file) pushes a screen past `tabDestination`")
            }
        }
        #expect(destinations == ["Trove/App/WordTabBar.swift": 2])
        #expect(links > 0, "no link found, so none was checked")
    }

    // MARK: - The instrument

    private static func app(_ size: DynamicTypeSize, _ mode: UIUserInterfaceStyle) throws -> ScreenHost {
        let container = try makeInMemoryContainer()
        try UITestSeed.look(into: container.mainContext, now: .now)
        let host = try ScreenHost(over: container, height: height) { ContentView() }
        host.set(size, mode)
        return host
    }

    /// The bar and its four places, as VoiceOver finds them.
    private static func bar(in host: ScreenHost) async throws -> (bar: NSObject, places: [NSObject]) {
        func bar(around element: NSObject) -> NSObject? {
            // SwiftUI's elements have one, but aren't `UIAccessibilityElement`s. The
            // system's bar is in the tree too, hidden.
            let key = #selector(getter: UIAccessibilityElement.accessibilityContainer)
            guard element.responds(to: key), let container = element.value(forKey: "\(key)") as? NSObject else { return nil }
            return container.accessibilityLabel == "Tab Bar" && !(container is UITabBar) ? container : bar(around: container)
        }
        let found = await host.elements().compactMap { element in bar(around: element).map { (bar: $0, place: element) } }
        return (try #require(found.first?.bar, "VoiceOver finds no tab bar"), found.map(\.place))
    }

    /// Everything in a place that isn't its ground, inside the capsule's curve.
    private static func ink(of place: CGRect, in picture: Drawing) -> CGRect? {
        let ground = Self.color(picture.pixel(atX: place.midX, y: place.minY + 2))
        return pixels(of: place, in: picture).reduce(nil) { box, pixel in
            guard Perceptual.distance(pixel.color, ground) > 0.1 else { return box }
            return box?.union(pixel.frame) ?? pixel.frame
        }
    }

    private static func pixels(of place: CGRect, in picture: Drawing) -> [(frame: CGRect, color: RGB8)] {
        let part = place.insetBy(dx: 10, dy: 5), step: CGFloat = 1.0 / 3
        return stride(from: part.minY, to: part.maxY, by: step).flatMap { y in
            stride(from: part.minX, to: part.maxX, by: step).map { x in
                (CGRect(x: x, y: y, width: step, height: step), picture.pixel(atX: x + step / 2, y: y + step / 2))
            }
        }
    }

    private static func color(_ pixel: RGB8) -> Color {
        Color(.sRGB, red: Double(pixel.red) / 255, green: Double(pixel.green) / 255, blue: Double(pixel.blue) / 255)
    }
}
