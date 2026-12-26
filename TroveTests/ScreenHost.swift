import SwiftData
import SwiftUI
import Synchronization
import Testing
import UIKit
@testable import Trove

/// A real screen on a 375 pt wide phone, unless a test asks for another, and every text the system drew on it
/// (`025` plan §6): which ones it shortened, and how tall their lines are.
///
/// The screen sits in a `UIHostingController` in a window of its own, inside
/// the app's own `ThemedRoot` and environment, over whatever store it is given.
/// The window is tall enough to draw every row of a `List`, so a test reads a
/// whole screen without scrolling. A test that looks at a `picture` gives it a
/// phone's height.
///
/// What it can't see:
/// - **Text a system control draws itself**: a text field's own text and its
///   hint, a text editor, a segmented picker, a navigation title, an alert.
/// - **A sheet a hosted screen puts up.** A recorder doesn't reach across a
///   presentation, so a sheet's content is hosted by itself with
///   `inSheet: true`, which presents it with a recorder of its own.
/// - **Anything wrong that isn't a shortened text**: overlap, a word broken in
///   the middle, a text no wider than the phone pushed past its edge, or a
///   screen too long for a real phone.
///
/// - **A text that shrinks to fit, in a `picture` after a change of text size.**
///   A recorded one is then drawn unshrunk, over what is beside it. The app
///   draws it right, as a host that isn't recording does.
///
/// It drives the screens and never the network: a screen that searches as it
/// opens is given one of the service spies.
@MainActor
final class ScreenHost {
    nonisolated static let width: CGFloat = 375

    private struct NeverSettled: Error {}

    private let window: UIWindow
    private let model = Model()
    private let log = TextRecorder.Log()

    /// - Parameter isRecording: false for a host that is only looked at, which
    ///   has no `texts()`.
    init(
        over container: ModelContainer,
        router: AppRouter = AppRouter(),
        inSheet: Bool = false,
        width: CGFloat = ScreenHost.width,
        height: CGFloat = 9_000,
        isRecording: Bool = true,
        @ViewBuilder content: () -> some View
    ) throws {
        let scene = try #require(
            UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first,
            "the test host has no window scene to put a screen in"
        )
        let appearanceStore = try Self.automaticAppearance()

        window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: width, height: height)
        window.rootViewController = UIHostingController(rootView: Root(
            model: model,
            log: log,
            inSheet: inSheet,
            isRecording: isRecording,
            content: content()
                .environment(router)
                .environment(SyncMonitor.notSyncing)
                .environment(appearanceStore)
                .environment(Self.freshChoices())
                .modelContainer(container),
            appearanceStore: appearanceStore
        ))
        window.isHidden = false
        window.layoutIfNeeded()
        // Only once its presenter is in the window: SwiftUI drops a sheet that
        // is up before that.
        model.showsSheet = inSheet
    }

    /// Automatic, so the window's own light or dark reaches the screen the way
    /// the device's does.
    static func automaticAppearance() throws -> AppearanceStore {
        let store = AppearanceStore(defaults: try #require(UserDefaults(suiteName: "TroveTests.ScreenHost")))
        store.choice = .system
        return store
    }

    /// Nothing chosen yet, whatever the last screen left.
    static func freshChoices() -> BrowseChoices {
        let suite = "TroveTests.ScreenHost.choices"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        return BrowseChoices(defaults: defaults)
    }

    /// Takes the window down. A test calls it in a `defer`.
    func close() {
        window.rootViewController?.dismiss(animated: false)
        window.isHidden = true
        window.rootViewController = nil
    }

    /// Changes the text size or the mode of the open screen, as Settings and
    /// Control Center do. Nothing is built again.
    func set(_ size: DynamicTypeSize, _ mode: UIUserInterfaceStyle = .light) {
        window.traitOverrides.preferredContentSizeCategory = UIContentSizeCategory(size)
        window.overrideUserInterfaceStyle = mode
    }

    /// Every text on the screen once it has stopped changing: drawn from
    /// scratch until two drawings in a row agree, so nothing from a layout the
    /// screen has already left is in the answer. A screen that searches or
    /// loads as it opens can hold still halfway; `expected` names texts to wait
    /// for, and a test still has to check that they came.
    func texts(awaiting expected: [String] = []) async throws -> [DrawnText] {
        var previous: [DrawnText] = []
        for _ in 0..<40 {
            let current = await drawAgain()
            let agrees = !current.isEmpty && current == previous
            if agrees, Set(expected).isSubset(of: current.map(\.string)) { return current }
            previous = current
        }
        guard !previous.isEmpty else { throw NeverSettled() }
        return previous
    }

    /// What VoiceOver would find on the screen.
    func elements() async -> [NSObject] { await window.accessibilityElementsAtRest() }

    /// Taps the first element VoiceOver says this of, or whose words start so,
    /// once it is there.
    func tap(_ label: String) async throws {
        var found: NSObject?
        for _ in 0..<20 where found == nil {
            let elements = await elements()
            found = elements.first { $0.accessibilityLabel == label }
                ?? elements.first { $0.accessibilityLabel?.hasPrefix("\(label), ") == true }
        }
        #expect(try #require(found, "nothing says \"\(label)\"").accessibilityActivate())
    }

    /// Types into the screen's first text field, focusing it if it isn't.
    func type(_ text: String) async throws {
        let field = try #require(textField, "the screen has no text field")
        field.typeWithoutTheSystemKeyboard()
        // Without making the window key, which takes the focus from a field in
        // another suite's.
        if !field.isFirstResponder {
            try #require(field.becomeFirstResponder(), "the field took no focus")
        }
        field.insertText(text)
    }

    /// Picks a row of one of the screen's menus, as a tap would. A menu has no
    /// rows until it is opened.
    func choose(_ title: String) async throws {
        func row(_ title: String, in element: UIMenuElement) -> UIAction? {
            if let action = element as? UIAction { return action.title == title ? action : nil }
            return (element as? UIMenu)?.children.lazy.compactMap { row(title, in: $0) }.first
        }
        for button in Self.menuButtons(in: window) {
            button.performPrimaryAction()
            defer { button.contextMenuInteraction?.dismissMenu() }
            for _ in 0..<50 {
                if let menu = button.menu, let chosen = row(title, in: menu) {
                    return chosen.performWithSender(nil, target: nil)
                }
                try await Task.sleep(for: .milliseconds(10))
            }
        }
        Issue.record("no menu has a row \"\(title)\"")
    }

    /// Moves the screen's list or page `distance` down from its top.
    func scroll(to distance: CGFloat) throws {
        let view = try #require(Self.scrollView(in: window), "the screen doesn't scroll")
        view.setContentOffset(CGPoint(x: 0, y: distance - view.adjustedContentInset.top), animated: false)
    }

    /// How far the screen's list or page can scroll.
    func scrollRoom() throws -> CGFloat {
        let view = try #require(Self.scrollView(in: window), "the screen doesn't scroll")
        return view.contentSize.height + view.adjustedContentInset.top + view.adjustedContentInset.bottom - view.bounds.height
    }

    /// What the clock stands in, at the top, and what the screen's end leaves
    /// clear.
    var safeArea: UIEdgeInsets { window.safeAreaInsets }

    private static func scrollView(in view: UIView) -> UIScrollView? {
        (view as? UIScrollView) ?? view.subviews.lazy.compactMap(scrollView(in:)).first
    }

    private static func menuButtons(in view: UIView) -> [UIButton] {
        ((view as? UIButton).map { $0.menu == nil ? [] : [$0] } ?? []) + view.subviews.flatMap(menuButtons(in:))
    }

    /// What the system's back button does. The button itself takes no activation
    /// from here.
    func goBack() throws {
        func stacks(under controller: UIViewController) -> [UINavigationController] {
            ((controller as? UINavigationController).map { [$0] } ?? []) + controller.children.flatMap(stacks)
        }
        let open = window.rootViewController.map(stacks) ?? []
        let stack = try #require(open.first { $0.viewControllers.count > 1 && $0.view.window != nil }, "nothing to go back from")
        stack.popViewController(animated: true)
    }

    /// The alert that is up, if there is one.
    var alert: UIAlertController? {
        var shown = window.rootViewController
        while let next = shown?.presentedViewController { shown = next }
        return shown as? UIAlertController
    }

    /// Whether anything is shown over the screen.
    var hasSheet: Bool { window.rootViewController?.presentedViewController != nil }

    var textField: UITextField? { Self.textField(in: window) }

    /// Every one-line field, in the screen's order.
    var textFields: [UITextField] {
        func fields(in view: UIView) -> [UITextField] { (view as? UITextField).map { [$0] } ?? view.subviews.flatMap(fields(in:)) }
        return fields(in: window)
    }

    private static func textField(in view: UIView) -> UITextField? {
        (view as? UITextField) ?? view.subviews.lazy.compactMap(textField(in:)).first
    }

    /// Types at the end of the field that begins with these words, whichever
    /// kind it is.
    func type(_ text: String, after start: String) async throws {
        func find(in view: UIView) -> UIView? {
            let words = (view as? UITextField)?.text ?? (view as? UITextView)?.text
            return words?.hasPrefix(start) == true ? view : view.subviews.lazy.compactMap(find(in:)).first
        }
        let field = try #require(find(in: window), "no field begins \"\(start)\"")
        (field as? UITextField)?.typeWithoutTheSystemKeyboard()
        (field as? UITextView)?.inputView = UIView()
        try #require(field.becomeFirstResponder(), "the field took no focus")
        try #require(field as? any UIKeyInput).insertText(text)
    }

    /// The window as drawn, at 3×.
    func picture() throws -> CGImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 3
        let image = UIGraphicsImageRenderer(bounds: window.bounds, format: format).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        return try #require(image.cgImage)
    }

    private func drawAgain() async -> [DrawnText] {
        model.pass += 1
        var count = 0
        var unchangedTurns = 0
        for _ in 0..<100 where unchangedTurns < 3 {
            window.layoutIfNeeded()
            CATransaction.flush()
            try? await Task.sleep(for: .milliseconds(5))
            let drawn = log.drawings(in: model.pass)
            unchangedTurns = drawn == count && drawn > 0 ? unchangedTurns + 1 : 0
            count = drawn
        }
        return log.texts(in: model.pass).sorted { ($0.string, $0.lineHeight) < ($1.string, $1.lineHeight) }
    }

    @Observable
    fileprivate final class Model {
        var pass = 0
        var showsSheet = false
    }

    private struct Root<Content: View>: View {
        @Bindable var model: Model
        let log: TextRecorder.Log
        let inSheet: Bool
        let isRecording: Bool
        let content: Content
        let appearanceStore: AppearanceStore

        var body: some View {
            ThemedRoot(appearanceStore: appearanceStore) {
                if inSheet {
                    Color.clear.sheet(isPresented: $model.showsSheet) { recorded }
                } else {
                    recorded
                }
            }
        }

        private var recorded: some View {
            Group {
                if isRecording {
                    content.textRenderer(TextRecorder(pass: model.pass, log: log))
                } else {
                    content
                }
            }
                // A view on its way out is still drawn: the word the side
                // toggle has just replaced would be read as on the screen.
                .transaction { $0.disablesAnimations = true }
        }
    }
}

extension UIWindow {
    /// What VoiceOver would find in the window. Read until two readings in a row
    /// agree, so a change has arrived.
    func accessibilityElementsAtRest() async -> [NSObject] {
        var previous: [String] = []
        for _ in 0..<100 {
            layoutIfNeeded()
            CATransaction.flush()
            try? await Task.sleep(for: .milliseconds(20))
            let found = elements(in: self)
            let said = found.map { "\($0.accessibilityLabel ?? "") \($0.accessibilityValue ?? "")" }
            if !said.isEmpty, said == previous { return found }
            previous = said
        }
        return []
    }

    private func elements(in object: NSObject) -> [NSObject] {
        // A list keeps the cells of rows that have gone, hidden.
        if (object as? UIView)?.isHidden == true { return [] }
        if object.isAccessibilityElement { return [object] }
        let count = object.accessibilityElementCount()
        if count != NSNotFound, count > 0 {
            return (0..<count).compactMap { object.accessibilityElement(at: $0) as? NSObject }.flatMap(elements(in:))
        }
        return (object as? UIView)?.subviews.flatMap(elements(in:)) ?? []
    }
}

/// One text as it was drawn.
nonisolated struct DrawnText: Sendable, Equatable {
    /// All of it, including what a shortened text leaves out.
    let string: String
    /// Whether any of it can't be read: cut and ended in "…", squeezed to no
    /// width by its neighbor, or wider than the phone.
    let isShortened: Bool
    /// How many lines it took. Money takes one.
    let lineCount: Int
    /// The tallest line, in points.
    let lineHeight: CGFloat
}

/// Draws text unchanged and logs it. A new `pass` makes a new renderer, which redraws every text under it.
private nonisolated struct TextRecorder: TextRenderer {
    let pass: Int
    let log: Log

    /// Locked because the system draws off the main thread when it likes.
    final class Log: Sendable {
        private struct Drawing: @unchecked Sendable {
            let text: DrawnText
            /// Gone once the text has been laid out again.
            weak var line: NSTextLineFragment?
        }

        private let passes = Mutex<[Int: [Drawing]]>([:])

        func add(_ text: DrawnText, on line: NSTextLineFragment?, in pass: Int) {
            let drawing = Drawing(text: text, line: line)
            passes.withLock { $0[pass, default: []].append(drawing) }
        }

        /// How often anything was drawn.
        func drawings(in pass: Int) -> Int {
            passes.withLock { $0[pass]?.count ?? 0 }
        }

        /// Each text once. A screen laid out several times in one pass is drawn
        /// each time, and a renderer isn't told where on the screen it draws. So
        /// a drawing is left out when its line is gone and the same words are
        /// there on another. Two texts that say the same each keep their line.
        func texts(in pass: Int) -> [DrawnText] {
            let drawings = passes.withLock { $0[pass] ?? [] }.map { (text: $0.text, isPresent: $0.line != nil) }
            let present = Set(drawings.filter(\.isPresent).map(\.text.string))
            return drawings.filter { $0.isPresent || !present.contains($0.text.string) }.map(\.text)
        }
    }

    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        for line in layout { context.draw(line) }
        let firstLine = layout.first.flatMap { Self.line(behind: $0) }
        let string = firstLine?.attributedString.string ?? "(unread)"
        // The system calls both of these whole. A squeezed text still has all
        // its glyphs, on a line a fraction of a point wide.
        let width = layout.map(\.typographicBounds.width).max() ?? 0
        let isSqueezedOut = width < 1 && string.contains { !$0.isWhitespace }
        let isWiderThanThePhone = width > ScreenHost.width
        log.add(
            DrawnText(
                string: string,
                isShortened: layout.isTruncated || isSqueezedOut || isWiderThanThePhone,
                lineCount: layout.count,
                lineHeight: layout.map { $0.typographicBounds.ascent + $0.typographicBounds.descent }.max() ?? 0
            ),
            on: firstLine,
            in: pass
        )
    }

    /// `Text.Layout` says how a line was laid out and not what it says, so the
    /// words are read off the TextKit line inside it. Only the name of a text
    /// and telling it from another rest on this. If a later iOS hides it, every
    /// text is "(unread)" and the tests that expect one by name go red.
    private static func line(behind value: Any, depth: Int = 4) -> NSTextLineFragment? {
        if let line = value as? NSTextLineFragment { return line }
        guard depth > 0 else { return nil }
        for child in Mirror(reflecting: value).children {
            if let found = line(behind: child.value, depth: depth - 1) { return found }
        }
        return nil
    }
}
