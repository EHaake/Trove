import SwiftData
import SwiftUI
import Testing
import UIKit
@testable import Trove

/// The Items list's pinned bar and the tabs under its title, and the item page's
/// bar (`025` plan §14 D4 and D5), as the phone draws them.
@Suite("Header bar", .serialized)
struct HeaderBarTests {
    /// G32 and G34. Scrolled, nothing shows through the bar or the clock, and
    /// the hairline and the small title are there; at rest neither is. What is
    /// drawn starts at the gutter, the "…" ends within 3 of the other one, and
    /// both are `ink` under the root's brass tint. At the largest size the small
    /// title has no room between the controls and is left out.
    ///
    /// Its mutations, each red: the ground not reaching the top edge; the title
    /// or the hairline shown at rest; the title as soon as anything scrolls;
    /// either never shown; the title drawn where it has no room; the bar's leading or
    /// trailing padding removed; `foregroundStyle` removed from sort or the "…".
    @Test(arguments: [DynamicTypeSize.large, .accessibility5], [UIUserInterfaceStyle.light, .dark])
    func theBarIsSolidAndShowsItsLineAndItsTitleOnceScrolled(size: DynamicTypeSize, mode: UIUserInterfaceStyle) async throws {
        let theme: Theme = mode == .light ? .light : .dark
        let colors = theme.colors, width = ScreenHost.width
        let container = try makeInMemoryContainer()
        try UITestSeed.look(into: container.mainContext, now: .now)
        let host = try ScreenHost(over: container, height: 667) {
            NavigationStack { ItemListView(modelContext: container.mainContext) }.tint(colors.brass)
        }
        defer { host.close() }
        host.set(size, mode)
        _ = try await host.texts(awaiting: ["Items", "Contax T2"])
        let clock = host.safeArea.top
        try #require(clock > 0, "nothing could show through the clock here")

        let rest = try Drawing(host.picture())
        // Not far enough to take the page's title under the bar.
        try host.scroll(to: 40)
        _ = try await host.texts()
        let started = try Drawing(host.picture())
        try host.scroll(to: 300)
        _ = try await host.texts()
        let scrolled = try Drawing(host.picture())

        /// Whether a rule crosses the whole phone at this height.
        func isLine(_ drawing: Drawing, at y: CGFloat) -> Bool {
            stride(from: 0.5, to: width, by: 1).allSatisfy { Perceptual.distance(drawing.pixel(atX: $0, y: y), colors.rule) < 0.02 }
        }
        let heights = stride(from: clock, to: clock + 120, by: 1.0 / 3).map { $0 + 1.0 / 6 }
        let line = try #require(heights.first { isLine(scrolled, at: $0) }, "no hairline")
        // Out here, or a failure would spend minutes describing the picture.
        let (isLinedAtRest, isLinedOnceStarted) = (isLine(rest, at: line), isLine(started, at: line))
        #expect(!isLinedAtRest, "a hairline at rest")
        #expect(isLinedOnceStarted, "no hairline once the scroll has started")
        if size == .large { #expect(abs(line - clock - 48) < 0.5, "the bar is \(line - clock) pt tall") }

        // The middle holds the small title; around it the bar is as it was at
        // rest, when nothing was under it.
        let middle = CGRect(x: 158, y: clock, width: 60, height: line - clock)
        let ground = rest.pixel(atX: 0.5, y: clock / 2)
        #expect(Perceptual.distance(ground, colors.page) < 0.01, "the clock stands on \(ground)")
        var changed = 0
        for y in stride(from: 0.5, to: line - 0.5, by: 1) {
            for x in stride(from: 0.5, to: width, by: 1) where !middle.contains(CGPoint(x: x, y: y)) {
                let pixel = scrolled.pixel(atX: x, y: y)
                if pixel != rest.pixel(atX: x, y: y) || (y < clock && pixel != ground) { changed += 1 }
            }
        }
        #expect(changed == 0, "\(changed) points of the bar show something else once scrolled")

        #expect(rest.box(of: colors.ink, in: middle) == nil, "the small title at rest")
        #expect(started.box(of: colors.ink, in: middle) == nil, "the small title beside the page's own")
        let title = scrolled.box(of: colors.ink, in: middle)
        if size == .large {
            let title = try #require(title, "no small title")
            #expect(abs(title.midX - width / 2) < 1, "the small title is at \(title)")
        } else {
            #expect(title == nil, "a small title where there is no room for it: \(String(describing: title))")
        }

        let left = CGRect(x: 0, y: clock, width: 150, height: line - clock - 1)
        let right = CGRect(x: 250, y: clock, width: width - 250, height: line - clock - 1)
        let sort = try #require(rest.box(of: colors.ink, in: left), "sort isn't in ink")
        let dots = try #require(rest.box(of: colors.ink, in: right), "the \"…\" isn't in ink")
        for (part, inInk, name) in [(left, sort, "sort"), (right, dots, "the \"…\"")] {
            let whole = try #require(rest.ink(on: colors.page, from: part.minX, to: part.maxX, above: part.maxY))
            #expect(abs(whole.width - inInk.width) < 2 && abs(whole.height - inInk.height) < 2, "\(name) isn't all in ink: \(inInk) of \(whole)")
        }
        let gutter = theme.metrics.gutter
        print("Bar, \(size): \(line - clock) tall, sort \(sort), \"…\" \(dots), title \(String(describing: title))")
        // A "D" stands that far inside its own box.
        #expect((0..<(size == .large ? 2 : 4.5)).contains(sort.minX - gutter), "sort starts at \(sort.minX)")
        #expect(abs(width - gutter - dots.maxX) <= 3, "the \"…\" ends at \(dots.maxX)")
    }

    /// The small title is as big as the system lets a text in its own bar get, so
    /// Collection's doesn't grow past a category's.
    ///
    /// Its mutations: without its limit → red; held at the size it has at rest,
    /// `large` → red.
    @Test(arguments: [DynamicTypeSize.large, .xxLarge, .xxxLarge, .accessibility5])
    func theSmallTitleGrowsAsFarAsTheSystemsDoes(size: DynamicTypeSize) async throws {
        let container = try makeInMemoryContainer(), title = CollectionCopy.title
        try UITestSeed.collection(into: container.mainContext, now: .now)

        /// Around the word in the middle of the bar, clear of the controls.
        func word(scrolledBy distance: CGFloat, @ViewBuilder on screen: () -> some View) async throws -> CGRect {
            let host = try ScreenHost(over: container, height: 667) { NavigationStack { screen() } }
            defer { host.close() }
            host.set(size)
            _ = try await host.texts(awaiting: [title])
            try host.scroll(to: distance)
            _ = try await host.texts()
            return try #require(
                Drawing(host.picture()).box(of: ThemeColors.light.ink, in: CGRect(x: 60, y: host.safeArea.top, width: 255, height: 48)),
                "no small title"
            )
        }
        let ours = try await word(scrolledBy: 300) {
            CollectionView(
                library: CollectionLibrary(modelContext: container.mainContext), choices: ScreenHost.freshChoices(), syncMonitor: .notSyncing
            )
        }
        let systems = try await word(scrolledBy: 0) {
            List {}
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .principal) {
                        Text(title).font(ThemeTypography.standard.barTitle).foregroundStyle(ThemeColors.light.ink)
                    }
                }
        }
        #expect(abs(ours.width - systems.width) < 1 && abs(ours.height - systems.height) < 1, "\(ours), and the system's is \(systems)")
    }

    /// The same for the item page, in the system's bar: solid once scrolled, with
    /// its hairline and the small title, and neither at rest. The "…" is plain
    /// dots in `ink` that end within 3 of the gutter. The system's back button is
    /// its own, in its glass (T013e).
    ///
    /// Its mutations, each red: the ground not reaching the top edge; the
    /// hairline or the title shown at rest; the title never shown; the title
    /// without its smallest fit, over a long name; the dots not moved out to the
    /// gutter; the "…" in the system's glass.
    @Test(arguments: [DynamicTypeSize.large, .accessibility5], [UIUserInterfaceStyle.light, .dark])
    func theItemPagesBarIsSolidToo(size: DynamicTypeSize, mode: UIUserInterfaceStyle) async throws {
        let colors = mode == .light ? ThemeColors.light : .dark, width = ScreenHost.width
        for (name, fits) in [("Hasselblad 500C/M", true), (UITestSeed.lookLongName, false)] {
            let container = try makeInMemoryContainer()
            try UITestSeed.look(into: container.mainContext, now: .now)
            let item = try #require(try container.mainContext.fetch(FetchDescriptor<Item>()).first { $0.name == name })
            // Pushed, so the bar holds the back button.
            let host = try ScreenHost(over: container, height: 667) {
                NavigationStack(path: .constant([item.id])) {
                    Color.clear.navigationDestination(for: UUID.self) { id in
                        ItemDetailView(modelContext: container.mainContext, itemID: id)
                    }
                }
                .tint(colors.brass)
            }
            defer { host.close() }
            host.set(size, mode)
            _ = try await host.texts(awaiting: [name, "YOUR VALUE"])
            let clock = host.safeArea.top
            try #require(clock > 0, "nothing could show through the clock here")

            /// A pushed page's fades run even here, so the picture is taken once
            /// they are over.
            func scrolled(by distance: CGFloat) async throws -> Drawing {
                try host.scroll(to: distance)
                _ = try await host.texts()
                try await Task.sleep(for: .milliseconds(500))
                return try Drawing(host.picture())
            }
            let rest = try await scrolled(by: 0)
            let started = try await scrolled(by: 40)
            // Far enough to take the longest name under the bar.
            let scrolled = try await scrolled(by: size == .large ? 300 : 800)

            func isLine(_ drawing: Drawing, at y: CGFloat) -> Bool {
                stride(from: 0.5, to: width, by: 1).allSatisfy { Perceptual.distance(drawing.pixel(atX: $0, y: y), colors.rule) < 0.02 }
            }
            let heights = stride(from: clock, to: clock + 120, by: 1.0 / 3).map { $0 + 1.0 / 6 }
            let line = try #require(heights.first { isLine(scrolled, at: $0) }, "no hairline")
            // Out here, or a failure would spend minutes describing the picture.
            let (isLinedAtRest, isLinedOnceStarted) = (isLine(rest, at: line), isLine(started, at: line))
            #expect(!isLinedAtRest, "a hairline at rest")
            #expect(isLinedOnceStarted, "no hairline once the scroll has started")

            // Between the back button's glass, which reads what is behind it, and
            // the small title; and on the title's other side.
            let middle = CGRect(x: 72, y: clock, width: 252, height: line - clock)
            let ground = rest.pixel(atX: 0.5, y: clock / 2)
            #expect(Perceptual.distance(ground, colors.page) < 0.01, "the clock stands on \(ground)")
            var changed = 0
            for y in stride(from: 0.5, to: line - 0.5, by: 1) {
                for x in stride(from: 0.5, to: width, by: 1) where !middle.contains(CGPoint(x: x, y: y)) && (x > middle.minX || y < clock - 8) {
                    let pixel = scrolled.pixel(atX: x, y: y)
                    if pixel != rest.pixel(atX: x, y: y) || (y < clock - 8 && pixel != ground) { changed += 1 }
                }
            }
            #expect(changed == 0, "\(changed) points of the bar show something else once scrolled")

            #expect(rest.box(of: colors.ink, in: middle) == nil, "the small title at rest")
            #expect(started.box(of: colors.ink, in: middle) == nil, "the small title beside the page's own")
            let title = scrolled.box(of: colors.ink, in: middle)
            if fits {
                let title = try #require(title, "no small title")
                #expect(abs(title.midX - width / 2) < 2, "the small title is at \(title)")
            } else {
                #expect(title == nil, "a small title where there is no room for it: \(String(describing: title))")
            }
            // Nothing else is there, in any color.
            let shown = scrolled.ink(on: colors.page, from: middle.minX, to: middle.maxX, above: line - 1)
            #expect(shown.map { abs($0.width - (title?.width ?? 0)) < 5 } ?? !fits, "the bar shows \(String(describing: shown))")

            let right = CGRect(x: middle.maxX, y: clock, width: width - middle.maxX, height: line - clock - 1)
            let dots = try #require(rest.box(of: colors.ink, in: right), "the \"…\" isn't in ink")
            let whole = try #require(rest.ink(on: colors.page, from: right.minX, to: right.maxX, above: right.maxY))
            print("Page bar, \(size), \(name): \(line - clock) tall, \"…\" \(dots) of \(whole), title \(String(describing: title))")
            #expect(abs(width - ThemeMetrics.standard.gutter - whole.maxX) <= 3, "the \"…\" ends at \(whole.maxX)")
            #expect(whole.height < 8 && whole.width - dots.width < 2, "the \"…\" isn't plain dots: \(whole)")
        }
    }

    /// The word for the side showing is `ink` over a 2 pt `brass` line as wide
    /// as it, the other is `muted`, and one rule runs under both, 44 pt down.
    /// They are 24 apart, and one over the other where both don't fit.
    ///
    /// Its mutations: the two words' colors swapped → red; the line under both
    /// → red; the words 8 apart → red; the `VStack` as an `HStack` → red.
    @Test func theShowingTabIsUnderlined() throws {
        for (side, theme) in [(ItemListViewModel.Side.owned, Theme.light), (.sold, .dark)] {
            let colors = theme.colors
            let tabs = try Drawing(SideTabs(side: side, select: { _ in }).frame(width: 323), theme, .large)
            let left = CGRect(x: 0, y: 0, width: 62, height: 41), right = CGRect(x: 62, y: 0, width: 80, height: 41)
            let (shown, hidden) = side == .owned ? (left, right) : (right, left)
            let showing = try #require(tabs.box(of: colors.ink, in: shown)), other = try #require(tabs.box(of: colors.muted, in: hidden))
            #expect(tabs.box(of: colors.ink, in: hidden) == nil, "both words are in ink")
            #expect(abs(max(showing.minX, other.minX) - min(showing.maxX, other.maxX) - 24) < 3.5, "\(showing), \(other)")

            let line = try #require(tabs.box(of: colors.brass, in: CGRect(x: 0, y: 40, width: 323, height: 4)))
            #expect(line.height == 2 && line.maxY == 44)
            #expect(line.minX <= showing.minX && line.maxX >= showing.maxX && line.width - showing.width < 4, "the line is \(line) under \(showing)")
            let rule = try #require(tabs.box(of: colors.rule, in: CGRect(x: 110, y: 40, width: 213, height: 4)))
            #expect(tabs.size.height == 44 && rule == CGRect(x: 110, y: 43, width: 213, height: 1), "the rule is \(rule)")
        }

        let largest = try Drawing(
            SideTabs(side: PlansViewModel.Side.active, select: { _ in }).frame(width: 323), .light, .accessibility5
        )
        let ink = ThemeColors.light.ink
        let active = try #require(largest.box(of: ink))
        let completed = try #require(largest.box(of: ThemeColors.light.muted, below: active.maxY + 12))
        #expect(completed.minY - active.minY > 60 && completed.maxX < 323, "\(active), \(completed)")
        #expect(active.minX < 5 && completed.minX < 5, "\(active), \(completed)")
    }
}
