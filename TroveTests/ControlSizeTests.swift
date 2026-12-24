import CoreGraphics
import SwiftUI
import Testing
import UIKit
@testable import Trove

/// `025` plan §4, G16 (spec criteria 2 and 14): every button and chip answers
/// a tap anywhere inside its shape, in an area at least 44 pt tall that takes
/// nothing from its neighbors, and is drawn on the ground its kind has.
///
/// Each control lies over a plain view in a real window, and the window is
/// asked, point by point, which of the two a tap would reach. The drawn shape
/// is read from the layout, which the wider area doesn't change.
@Suite("Control sizes", .serialized)
@MainActor
struct ControlSizeTests {
    enum Control: CaseIterable {
        case solid, outline, danger, smallSolid, smallOutline, text, disabled
        case chip, chosenChip, categoryChip

        /// At the default text size.
        var height: CGFloat {
            switch self {
            case .solid, .outline, .danger, .disabled: 48
            case .smallSolid, .smallOutline: 36
            case .text: 44
            case .chip, .chosenChip, .categoryChip: 38
            }
        }

        @MainActor @ViewBuilder var view: some View {
            switch self {
            case .solid: button(.solid)
            case .outline: button(.outline)
            case .danger: button(.danger)
            case .smallSolid: button(.small(solid: true))
            case .smallOutline: button(.small(solid: false))
            case .text: button(.text)
            case .disabled: button(.solid).disabled(true)
            case .chip: ChoiceChip(title: "Used", isSelected: false) {}
            case .chosenChip: ChoiceChip(title: "Used", isSelected: true) {}
            case .categoryChip: CategoryChip(path: "Music/Amps", isSelected: false) {}
            }
        }

        @MainActor private func button(_ kind: TroveButtonStyle.Kind) -> some View {
            Button("Refresh") {}.buttonStyle(TroveButtonStyle(kind))
        }

        /// What the shape is filled with, or nil where the page shows through.
        func ground(in colors: ThemeColors) -> Color? {
            switch self {
            case .solid, .smallSolid: colors.brass
            case .disabled: colors.soft
            case .chosenChip: colors.tint
            case .outline, .danger, .smallOutline, .text, .chip, .categoryChip: nil
            }
        }

        func outline(in colors: ThemeColors) -> Color? {
            switch self {
            case .outline, .smallOutline, .chip, .categoryChip: colors.rule
            case .danger: colors.red
            case .solid, .smallSolid, .text, .disabled, .chosenChip: nil
            }
        }
    }

    /// Two chips or two small buttons 8 pt apart, one over the other, must not
    /// share a point, so neither may reach further than half of that.
    private let widestReach: CGFloat = 4

    /// Its mutations: `contentShape` removed → red; the reach removed → red,
    /// the chips and the small buttons; the reach 5 where 4 is needed → red;
    /// `frame(minHeight:)` as a fixed height → red, at the largest size.
    @Test(arguments: Control.allCases, [DynamicTypeSize.large, .accessibility5])
    func aTapReachesTheWholeShape(of control: Control, at size: DynamicTypeSize) async throws {
        let (drawn, reached) = try await measure(control.view, at: size)
        print("\(control) at \(size): drawn \(drawn), reached \(reached)")

        #expect(reached.height >= 44 - step, "\(control) answers over \(reached.height) pt")
        #expect(reached.insetBy(dx: -step, dy: -step).contains(drawn), "\(control) is drawn at \(drawn) and answers only over \(reached)")
        #expect(drawn.minY - reached.minY <= widestReach + step, "\(control) reaches into what is above it")
        #expect(reached.maxY - drawn.maxY <= widestReach + step, "\(control) reaches into what is under it")
        #expect(abs(reached.width - drawn.width) <= 2 * step, "\(control) reaches into what is beside it")
        if size == .large {
            #expect(abs(drawn.height - control.height) < 0.5, "\(control) is drawn \(drawn.height) pt tall")
        } else {
            #expect(drawn.height > control.height, "\(control) doesn't grow with the text")
        }
    }

    enum HeaderMenu: CaseIterable { case sort, overflow, itemPage }

    /// The header's two menus and the item page's are words and dots on the page,
    /// with no shape to aim at (G34). `ImageRenderer` can't draw a menu, so they aren't in
    /// `Control`.
    ///
    /// Its mutation: any one's 44 pt frame removed → red, that one. Without
    /// its `contentShape` a menu stays green: the system answers over a menu's
    /// whole frame.
    @Test(arguments: HeaderMenu.allCases, [DynamicTypeSize.large, .accessibility5])
    func aHeaderMenuAnswersOver44Points(menu: HeaderMenu, at size: DynamicTypeSize) async throws {
        let (drawn, reached) = try await measure(
            Group {
                switch menu {
                case .sort: SortMenu(options: ["Date", "Value"], selection: "Date", label: { $0 }) { _ in }
                case .overflow: OverflowMenu { Button("Settings") {} }
                case .itemPage:
                    DetailOverflowMenu(
                        noun: "item", edit: .init(title: "Edit", systemImage: "pencil") {}, middle: nil, isPlain: true, delete: {}
                    )
                }
            },
            at: size
        )
        print("The menu \(menu) at \(size): drawn \(drawn), reached \(reached)")
        #expect(reached.width >= 44 - step && reached.height >= 44 - step, "it answers over \(reached)")
        #expect(reached.insetBy(dx: -step, dy: -step).contains(drawn), "it is laid out at \(drawn) and answers only over \(reached)")
    }

    /// A tab answers over its word, half the way to its neighbor and 44 pt of
    /// height (G34), so "Sold" is 44 wide too.
    ///
    /// Its mutations: `contentShape` removed → red; the reach at 0 → red.
    @Test(arguments: [DynamicTypeSize.large, .accessibility5])
    func aSideTabAnswersOver44Points(at size: DynamicTypeSize) async throws {
        let (drawn, reached) = try await measure(
            SideTabs(side: 0, sides: [(0, SaleCopy.sold)], accessibilityLabel: "", identifier: "", select: { _ in }).fixedSize(),
            at: size
        )
        print("The Sold tab at \(size): drawn \(drawn), reached \(reached)")
        #expect(reached.width >= 44 - step && reached.height >= 44 - step, "it answers over \(reached)")
        #expect(abs(reached.width - drawn.width - 24) <= 2 * step, "it reaches \(reached.width - drawn.width) pt past its word")
        #expect(abs(reached.height - drawn.height) <= 2 * step, "it reaches into what is above or under it")
    }

    /// A scroll view catches nothing outside its own frame, so the chips' row
    /// has to hold the reach above and below them. Its mutation: `ChipScroll`'s
    /// padding inside the scroll at 0 → red.
    @Test func aChipInTheScrollingRowAnswersOver44Points() async throws {
        let chip = ChoiceChip(title: "Photography", isSelected: false) {}
        let (_, reached) = try await measure(
            ChipScroll { chip.background { Backdrop().padding(-10) } }.frame(width: 260),
            at: .large
        )
        print("A chip in the scrolling row answers over \(reached)")
        #expect(reached.height >= 44 - step, "a chip in the scrolling row answers over \(reached.height) pt")
    }

    /// A header with too little room pressed the chips flatter than their words.
    /// Its mutation: `fixedSize` removed from `ChipStyle` → red.
    @Test func aChipShortOfRoomKeepsTheHeightOfItsWords() async throws {
        func height(in room: CGFloat) async throws -> CGFloat {
            var height: CGFloat = 0
            let host = try ScreenHost(over: makeInMemoryContainer()) {
                ChoiceChip(title: "Headphones", isSelected: false) {}
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
                    .frame(height: room)
            }
            defer { host.close() }
            host.set(.accessibility5)
            _ = try await host.texts(awaiting: ["Headphones"])
            return height
        }
        let whole = try await height(in: 400)
        let pressed = try await height(in: 40)
        #expect(whole > 50, "\(whole) pt tall is less than its words")
        #expect(pressed == whole, "\(whole) pt with room, \(pressed) without")
    }

    /// The × on a form's photo, whose area holds still inside the photo strip:
    /// 18 pt drawn, 44 to a tap. Its mutation: `contentShape` removed → red.
    @Test func theRemovePhotoButtonAnswersOver44Points() async throws {
        let (_, reached) = try await measure(RemovePhotoButton {}, at: .large)
        print("The remove-photo button answers over \(reached)")
        #expect(reached.width >= 44 - step && reached.height >= 44 - step, "it answers over \(reached)")
    }

    /// The item form's Cancel is a word alone, and Add photo an outline (G34).
    ///
    /// Its mutation: either one's `contentShape` removed → red, that one.
    @Test(arguments: [false, true], [DynamicTypeSize.large, .accessibility5])
    func aFormsCancelAndAddPhotoAnswerOver44Points(isCancel: Bool, at size: DynamicTypeSize) async throws {
        let (drawn, reached) = try await measure(
            Group {
                if isCancel { CancelButton {} } else { AddPhotoButton(selection: .constant([])) }
            },
            at: size
        )
        print("\(isCancel ? "Cancel" : "Add photo") at \(size): drawn \(drawn), reached \(reached)")
        #expect(reached.width >= 44 - step && reached.height >= 44 - step, "it answers over \(reached)")
        #expect(reached.insetBy(dx: -step, dy: -step).contains(drawn), "it is laid out at \(drawn) and answers only over \(reached)")
        if !isCancel, size == .large { #expect(drawn.size == CGSize(width: 104, height: 78)) }
    }

    /// Its mutations: a disabled button drawn as an enabled one → red; the
    /// chosen chip on `soft` → red; `.danger`'s outline in `rule` → red;
    /// `.solid` on `ink` → red.
    @Test(arguments: Control.allCases, [ContrastTests.Palette.light, .dark])
    func eachKindIsDrawnOnItsOwnGround(control: Control, palette: ContrastTests.Palette) throws {
        let theme: Theme = palette == .light ? .light : .dark
        let colors = theme.colors
        let image = try #require(
            renderBitmap(control.view.background(colors.page), theme: theme), "ImageRenderer produced nothing to sample."
        )
        let bitmap = try #require(Bitmap(image))
        // Inside the shape and short of the words, then on the top edge's middle.
        let inside = try #require(bitmap.pixel(at: CGPoint(x: 7, y: bitmap.height / 2)))
        let edge = try #require(bitmap.pixel(at: CGPoint(x: bitmap.width / 2, y: 0)))

        if control != .text {
            let ground = control.ground(in: colors) ?? colors.page
            #expect(Perceptual.distance(inside, ground) < 0.02, "\(control)'s ground in \(palette) is \(inside)")
        }
        let line = control.outline(in: colors) ?? control.ground(in: colors) ?? colors.page
        #expect(Perceptual.distance(edge, line) < 0.02, "\(control)'s edge in \(palette) is \(edge)")
    }

    /// G41 (`025` plan §14 D10): the ends are half circles. In each row the
    /// shape or its outline starts within 0.5 of where the circle does; the
    /// default corner starts 1.5 later near the top.
    ///
    /// Its mutations: the default corner for the buttons → red, both sizes; for
    /// the chips → red.
    @Test(arguments: [Control.solid, .outline, .smallOutline, .chip, .chosenChip])
    func theEndsAreHalfCircles(of control: Control) throws {
        let colors = ThemeColors.light
        let drawing = try Drawing(control.view, .light, .large)
        let drawn = try #require(control.ground(in: colors) ?? control.outline(in: colors))
        let radius = control.height / 2
        // The first pixel is part page all along.
        let off = try stride(from: 0.5, to: control.height - 0.4, by: 1.0 / 3).map { y in
            let edge = try #require(stride(from: 1.0 / 6, to: control.height, by: 1.0 / 3).first { x in
                let pixel = drawing.pixel(atX: x, y: y)
                return Perceptual.distance(pixel, drawn) < Perceptual.distance(pixel, colors.page)
            })
            return abs(edge - (radius - (radius * radius - (radius - y) * (radius - y)).squareRoot()))
        }
        let most = try #require(off.max())
        print("\(control): \(most) off a half circle")
        #expect(most < 0.5, "the end is \(most) off a half circle")
    }

    /// G40: a chosen chip's word is Medium, and its neighbors move 3 pt at most.
    ///
    /// Its mutation: the chosen word in Regular → red.
    @Test(arguments: ["All", "Used", "Photography", "Headphones", "Turntables", "Medium format", "Music/Amps"])
    func aChosenChipIsALittleWider(path: String) throws {
        let widths = try [false, true].map { try Drawing(CategoryChip(path: path, isSelected: $0) {}, .light, .large).size.width }
        print("The chip \(path): \(widths[0]), chosen \(widths[1])")
        #expect(widths[1] > widths[0] && widths[1] - widths[0] <= 3, "\(path) is \(widths[0]) wide, and \(widths[1]) chosen")
    }

    /// G39: Find on Reverb… stands inside a section, so it is the small button,
    /// 36 tall. `aTapReachesTheWholeShape` has its 44 to a tap.
    ///
    /// Its mutation: `.outline` again → red.
    @Test func findOnReverbIsASmallButton() throws {
        let actions = MarketSectionActions(find: {}, refresh: {}, adopt: {}, changeMatch: {}, removeMatch: {})
        let section = MarketSection(state: .unmatched, isWanted: false, canRefresh: false, canAdopt: false, actions: actions)
        let drawing = try Drawing(section.frame(width: 323), .light, .large)
        let rule = try #require(drawing.box(of: ThemeColors.light.rule, in: CGRect(x: 300, y: 0, width: 23, height: 100)))
        let outline = try #require(drawing.box(of: ThemeColors.light.rule, below: rule.maxY + 1), "no outline")
        #expect(abs(outline.height - 36) < 0.5 && outline.minX < 0.5, "the outline is \(outline)")
    }

    // MARK: - The instrument

    private let step: CGFloat = 0.5

    /// Where the control is drawn, and the box around every point it answers.
    private func measure(_ control: some View, at size: DynamicTypeSize) async throws -> (drawn: CGRect, reached: CGRect) {
        let scene = try #require(
            UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first,
            "the test host has no window scene to put a control in"
        )
        let bounds = CGRect(x: 0, y: 0, width: 375, height: 200)
        let window = UIWindow(windowScene: scene)
        window.frame = bounds
        var drawn = CGRect.zero
        window.rootViewController = UIHostingController(rootView: ZStack {
            Backdrop()
            control
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { drawn = $0 }
        }
        .ignoresSafeArea()
        .environment(\.theme, .light)
        .environment(\.dynamicTypeSize, size))
        window.isHidden = false
        defer {
            window.isHidden = true
            window.rootViewController = nil
        }
        for _ in 0..<100 where drawn == .zero {
            window.layoutIfNeeded()
            CATransaction.flush()
            try await Task.sleep(for: .milliseconds(5))
        }
        try #require(drawn != .zero, "the control was never laid out")

        func answers(_ x: CGFloat, _ y: CGFloat) -> Bool {
            guard let hit = window.hitTest(CGPoint(x: x, y: y), with: nil) else { return false }
            return !(hit is Backdrop.Plain)
        }
        // Four lines through the shape a point inside its edges, and its two
        // middles: a control that answers only on its words misses all four.
        let edges = drawn.insetBy(dx: 1, dy: 1)
        let xs = [edges.minX, drawn.midX, edges.maxX], ys = [edges.minY, drawn.midY, edges.maxY]
        let columns = xs.map { x in stride(from: 0, to: bounds.maxY, by: step).filter { answers(x, $0) } }
        let rows = ys.map { y in stride(from: 0, to: bounds.maxX, by: step).filter { answers($0, y) } }
        try #require(columns.contains { !$0.isEmpty }, "nothing answers a tap at all")
        // The least of each side, so one short line is enough to show.
        let top = columns.map { $0.first ?? bounds.maxY }.max()!, bottom = columns.map { $0.last ?? 0 }.min()!
        let left = rows.map { $0.first ?? bounds.maxX }.max()!, right = rows.map { $0.last ?? 0 }.min()!
        return (drawn, CGRect(x: left, y: top, width: max(0, right - left), height: max(0, bottom - top)))
    }

    /// The view a tap reaches where the control doesn't answer.
    private struct Backdrop: UIViewRepresentable {
        final class Plain: UIView {}

        func makeUIView(context: Context) -> Plain { Plain() }
        func updateUIView(_ view: Plain, context: Context) {}
    }
}
