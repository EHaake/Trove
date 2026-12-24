import Foundation
import SwiftUI
import Testing
@testable import Trove

/// Wiring/render guards for the shared stock-photo badge and credit (T007).
///
/// These scan the two view files' *production* source (comments stripped,
/// `#Preview` dropped by `SourceScan.production`) so a guard can't be satisfied
/// by a comment or a preview. The one value-level test exercises the no-author
/// fallback branch T001's review asked T007/T009 to cover.
@Suite("Stock photo badge and credit")
struct StockPhotoBadgeTests {
    private static let badge = "Trove/Views/Shared/StockPhotoBadge.swift"
    private static let credit = "Trove/Views/Shared/StockPhotoCredit.swift"

    /// The credit's one `Link` is the accessibility representation's, not a view
    /// in the layout (T015b, plan §6): the paragraph has to wrap, so the tap
    /// target is the `.link` run and VoiceOver gets the `Link` back through
    /// `accessibilityRepresentation`. Still never a `Button` + `openURL`. The
    /// non-identifier-boundary regex is `MarketWiringTests`'
    /// `theOutwardLinkIsALinkNotAButton` pattern, so `NavigationLink(` can't
    /// stand in for it.
    @Test func theCreditComposesALinkNotAButton() throws {
        let code = try SourceScan.production(Self.credit)
        let link = try Regex(#"(?:^|[^A-Za-z0-9_])Link\("#)
        let links = code.ranges(of: link).count
        #expect(links == 1, "the credit draws \(links) links — the represented link is the one and only")
        #expect(code.contains("accessibilityRepresentation"),
                "the credit's link isn't presented through an accessibility representation")
        #expect(!code.contains("openURL"), "the credit opens a URL by hand instead of linking")
        let button = try Regex(#"(?:^|[^A-Za-z0-9_])Button\("#)
        #expect(code.ranges(of: button).isEmpty, "the credit drives its link from a Button")
    }

    /// The credit on screen says what VoiceOver and the PDF say, with a line
    /// break for the second dot, and links only its source (`025` plan §14 D10).
    /// The author is the real Commons worst case.
    ///
    /// Its mutations: the author cut short → red; the link left out → red.
    @Test func theCreditSaysTheWholeCopyAndLinksItsSource() {
        let attribution = StockPhotoAttribution(
            author: "Rama, Wikimedia Commons, Cc-by-sa-2.0-fr",
            licenseName: "CC BY-SA 2.0 FR",
            sourceURL: URL(string: "https://commons.wikimedia.org/wiki/File:Nikon_F3.jpg")!
        )
        let line = StockPhotoCredit.creditLine(attribution, theme: .dark), source = StockPhotoCredit.source(attribution)

        let shown = [line, source].map { String($0.characters) }.joined(separator: " \u{00B7} ")
        #expect(shown.replacingOccurrences(of: "\u{00A0}", with: " ")
            == StockPhotoCopy.credit(author: attribution.author, licenseName: attribution.licenseName))
        #expect(line.runs.allSatisfy { $0.link == nil } && source.runs.allSatisfy { $0.link == attribution.sourceURL })
    }

    /// The link carries a hint that it leaves the app (criterion 11).
    @Test func theLinkSaysItLeavesTheApp() throws {
        let code = try SourceScan.production(Self.credit)
        #expect(code.contains("StockPhotoCopy.creditLinkHint"), "the link carries no hint that it leaves the app")
    }

    /// The credit's words come from `StockPhotoCopy`, never typed inline.
    @Test func theCreditReadsItsStringsFromCopy() throws {
        let code = try SourceScan.production(Self.credit)
        #expect(code.contains("StockPhotoCopy.creditSource"), "the credit doesn't read its link title from StockPhotoCopy")
        #expect(code.contains("StockPhotoCopy.credit("), "the credit doesn't compose from StockPhotoCopy.credit(author:licenseName:)")
        #expect(!code.contains("\"Wikimedia Commons\""), "the credit types \"Wikimedia Commons\" inline")
    }

    /// The badge's words come from `StockPhotoCopy`, never typed inline.
    @Test func theBadgeReadsItsStringsFromCopy() throws {
        let code = try SourceScan.production(Self.badge)
        #expect(code.contains("StockPhotoCopy.badge"), "the badge doesn't read its label from StockPhotoCopy")
        #expect(code.contains("StockPhotoCopy.badgeAccessibilityLabel"), "the badge doesn't read its a11y label from StockPhotoCopy")
        #expect(!code.contains("\"Stock photo\""), "the badge types \"Stock photo\" inline")
        #expect(!code.contains("\"Representative stock image\""), "the badge types its a11y label inline")
    }

    /// The badge uppercases by style, not by string: the view uses
    /// `.eyebrow(color:)`, which carries the `.textCase(.uppercase)`
    /// (`TypeGrowthTests` measures the capitals), and the stored copy stays
    /// "Stock photo".
    @Test func theBadgeUppercasesByStyleNotByString() throws {
        let code = try SourceScan.production(Self.badge)
        #expect(code.contains(".eyebrow(color:"), "the badge doesn't uppercase its label by style")
        #expect(StockPhotoCopy.badge == "Stock photo", "the stored badge string was changed")
    }

    /// Both badges are drawn in `ink` at full strength, on their own ground
    /// over a photo as light as the ink or as dark (`025` plan §1). The ground
    /// is `page` at 90%, so it stays near `page` over either.
    ///
    /// Its mutations: the glyph at 72% → red, the mark; the ground at 50% →
    /// red, all.
    @Test(arguments: [StockPhotoBadge.Style.full, .mark], [false, true])
    func theBadgeIsInkOnItsOwnGround(style: StockPhotoBadge.Style, isDark: Bool) throws {
        let theme: Theme = isDark ? .dark : .light
        for photo in [Color(hex: "#000000"), Color(hex: "#FFFFFF")] {
            let badge = try Drawing(StockPhotoBadge(style: style).background(photo), theme, .large)
            #expect(badge.box(of: theme.colors.ink) != nil, "nothing in the badge is ink")
            let ground = style == .full
                ? badge.pixel(atX: 6, y: badge.size.height / 2) : badge.pixel(atX: 8, y: 1.8)
            let gap = Perceptual.distance(ground, theme.colors.page)
            #expect(gap < 0.12, "over \(photo) the badge's ground is \(ground), \(gap) from the page")
        }
    }

    /// The no-author fallback composes correctly (T001 carry-forward): when the
    /// file names no author, the attribution falls back to "Wikimedia Commons"
    /// as the author, and the credit machinery still assembles the full line.
    @Test func theNoAuthorFallbackComposes() {
        let credit = StockPhotoCopy.credit(author: "Wikimedia Commons", licenseName: "Public domain")
        #expect(credit == "Photo: Wikimedia Commons \u{00B7} Public domain \u{00B7} Wikimedia Commons")
    }
}

/// The row a11y wiring for the stock thumbnail (T011, criterion 11). The
/// runtime `.accessibilityValue` isn't unit-inspectable — it lives in the view —
/// so the falsifiable decomposition is `PhotoSelection.leadsWithStock`'s own
/// predicate test (in `PhotoSelectionLeadsWithStockTests`) plus this source
/// scan: each row gates its stock announcement on the shared predicate and
/// reads the wording from `StockPhotoCopy`, never inline.
@Suite("Row stock a11y wiring")
struct RowStockA11yTests {
    private static let itemRow = "Trove/Views/Items/ItemRow.swift"
    private static let wishlistView = "Trove/Views/Wishlist/WishlistView.swift"

    /// `ItemRow` announces the stock thumbnail via the shared predicate and the
    /// copy string, never a typed-in literal.
    @Test func itemRowAnnouncesTheStockThumbnailFromTheSharedSources() throws {
        let code = try SourceScan.production(Self.itemRow)
        #expect(code.contains("PhotoSelection.leadsWithStock"),
                "ItemRow doesn't gate its stock a11y value on the shared predicate")
        #expect(code.contains("StockPhotoCopy.badgeAccessibilityLabel"),
                "ItemRow doesn't read its stock a11y wording from StockPhotoCopy")
        #expect(!code.contains("\"Representative stock image\""),
                "ItemRow types its stock a11y wording inline")
    }

    /// `WishlistRow` (inside `WishlistView`) does the same.
    @Test func wishlistRowAnnouncesTheStockThumbnailFromTheSharedSources() throws {
        let code = try SourceScan.production(Self.wishlistView)
        #expect(code.contains("PhotoSelection.leadsWithStock"),
                "WishlistRow doesn't gate its stock a11y value on the shared predicate")
        #expect(code.contains("StockPhotoCopy.badgeAccessibilityLabel"),
                "WishlistRow doesn't read its stock a11y wording from StockPhotoCopy")
        #expect(!code.contains("\"Representative stock image\""),
                "WishlistRow types its stock a11y wording inline")
    }
}

/// G43 (`025` plan §14 D10): the credit as the phone draws it, in the room a
/// 320 pt phone leaves.
@Suite("Stock photo credit", .serialized)
struct StockPhotoCreditTests {
    private static let attribution = StockPhotoAttribution(
        author: "Rama, Wikimedia Commons, Cc-by-sa-2.0-fr",
        licenseName: "CC BY-SA 2.0 FR",
        sourceURL: URL(string: "https://commons.wikimedia.org/wiki/File:Nikon_F3.jpg")!
    )

    /// A long author wraps and is never cut, and no line can end in the dot. The
    /// arrow stays on the source's last line.
    ///
    /// Its mutations: an ordinary space after the dot → red; the line held to one
    /// → red, both sizes.
    @Test(arguments: [DynamicTypeSize.large, .accessibility5])
    func aLongAuthorIsntCutAndNoLineEndsInADot(size: DynamicTypeSize) async throws {
        let host = try Self.host()
        defer { host.close() }
        host.set(size)
        let texts = try await host.texts(awaiting: ["Wikimedia Commons\u{FFFC}"])

        #expect(texts.count == 2 && !texts.contains(where: \.isShortened), "drawn are \(texts)")
        let shown = texts.map(\.string).joined(separator: "\n")
        #expect(shown.contains("\u{00B7}"))
        #expect(shown.split(separator: "\u{00B7}").dropFirst().allSatisfy { $0.hasPrefix("\u{00A0}") }, "a dot can end a line: \(shown)")
        #expect(texts.first { $0.string.hasPrefix("Wiki") }?.lineCount == (size == .large ? 1 : 2), "drawn are \(texts)")
    }

    /// The arrow is `brass`, as tall as the letters beside it at any text size,
    /// and 4 after the word: a symbol in a `Text` with no font of its own once
    /// took the system's, five times the credit's (`005` T015c).
    ///
    /// Its mutations: the arrow without its color → red; the space left out → red;
    /// the font put on the two lines' words alone → red, the largest size.
    @Test(arguments: [DynamicTypeSize.large, .accessibility5])
    func theArrowBelongsToItsWord(size: DynamicTypeSize) async throws {
        let host = try Self.host()
        defer { host.close() }
        host.set(size)
        _ = try await host.texts(awaiting: ["Wikimedia Commons\u{FFFC}"])

        let picture = try Drawing(host.picture()), brass = ThemeColors.light.brass
        let source = try #require(picture.box(of: brass), "nothing is brass")
        // Its last line: "Wikimedia Commons" fits one at the default size.
        let line = size == .large ? source : CGRect(x: 0, y: source.midY, width: 375, height: source.height / 2 + 1)
        let filled = stride(from: line.minX, to: 375, by: 1.0 / 3).filter { x in
            picture.box(of: brass, in: CGRect(x: x, y: line.minY, width: 1.0 / 3, height: line.height)) != nil
        }
        let gaps = zip(filled, filled.dropFirst()).map { (from: $0, to: $1) }
        // Letters stand closer than this.
        let gap = try #require(gaps.last { $0.to - $0.from > (size == .large ? 2 : 5) })
        let arrow = try #require(picture.box(of: brass, in: CGRect(x: gap.to, y: line.minY, width: 100, height: line.height)))
        let word = try #require(picture.box(of: brass, in: CGRect(x: line.minX, y: line.minY, width: gap.from - line.minX, height: line.height)))
        print("Credit, \(size): the word \(word), \(gap.to - gap.from), the arrow \(arrow)")
        // The arrow's own margin is in it, and grows.
        #expect((3.5...(size == .large ? 4.5 : 8)).contains(gap.to - gap.from), "\(gap.to - gap.from) between the word and its arrow")
        #expect(abs(arrow.width - arrow.height) < 1, "\(arrow) isn't the arrow")
        #expect((0.6...1.3).contains(arrow.height / word.height), "the arrow is \(arrow.height) tall, the word \(word.height)")
        #expect(abs(arrow.midY - word.midY) < word.height / 3, "the arrow is at \(arrow), the word at \(word)")
    }

    /// VoiceOver finds one link, which says the whole credit and opens the page.
    ///
    /// Its mutation: the representation left out → red.
    @Test func theCreditIsOneSpokenLink() async throws {
        let opened = Opened()
        let host = try Self.host(opened)
        defer { host.close() }
        host.set(.large)
        let elements = await host.elements()

        #expect(elements.map(\.accessibilityLabel) == [StockPhotoCopy.credit(
            author: Self.attribution.author, licenseName: Self.attribution.licenseName
        )])
        #expect(elements.first?.accessibilityHint == StockPhotoCopy.creditLinkHint)
        #expect(elements.first?.accessibilityActivate() == true)
        #expect(opened.url == Self.attribution.sourceURL)
    }

    private final class Opened { var url: URL? }

    private static func host(_ opened: Opened = Opened()) throws -> ScreenHost {
        try ScreenHost(over: makeInMemoryContainer(), height: 900) {
            StockPhotoCredit(attribution: attribution)
                .frame(width: 268)
                .environment(\.openURL, OpenURLAction { opened.url = $0; return .handled })
        }
    }
}
