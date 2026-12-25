import XCTest

/// `025` plan §6, G15 (spec criteria 8, 9 and 14): every screen is read from its
/// top to its end, its last control is scrolled to and tapped, and Xcode's
/// accessibility audit passes. At the largest text size, and at the usual one in
/// dark.
///
/// The audit doesn't see a word broken in the middle or an overlap. Those are
/// looked at by eye.
final class TextSizeUITests: XCTestCase {
    private enum Look { case largest, dark }

    private var app: XCUIApplication!
    private var look = Look.largest

    // MARK: - Every screen

    @MainActor func testTheTabsAtTheLargestSize() throws { try readTheTabs(.largest) }
    @MainActor func testTheTabsInDark() throws { try readTheTabs(.dark) }
    @MainActor func testThePagesAtTheLargestSize() throws { try readThePages(.largest) }
    @MainActor func testThePagesInDark() throws { try readThePages(.dark) }
    @MainActor func testTheFormsAtTheLargestSize() throws { try readTheForms(.largest) }
    @MainActor func testTheFormsInDark() throws { try readTheForms(.dark) }
    @MainActor func testSettingsAndTheImportReviewAtTheLargestSize() throws { try readSettingsAndTheImportReview(.largest) }
    @MainActor func testSettingsAndTheImportReviewInDark() throws { try readSettingsAndTheImportReview(.dark) }
    @MainActor func testTheEmptyTabsAtTheLargestSize() throws { try readTheEmptyTabs(.largest) }
    @MainActor func testTheEmptyTabsInDark() throws { try readTheEmptyTabs(.dark) }

    @MainActor
    private func readTheTabs(_ look: Look) throws {
        launch(["-seedLook"], look)
        try read("the Overview")
        tap(app.buttons.matching(starting("Audio,")))
        goBack()
        tap(app.buttons.matching(starting("Photography,")))
        XCTAssertTrue(app.buttons["Back"].waitForExistence(timeout: 5))
        try read("a category")
        tap(app.buttons.matching(starting("Cameras,")))
        XCTAssertTrue(anything("Photography, Cameras").waitForExistence(timeout: 5), "the last category didn't open")

        app.buttons["Items"].tap()
        try read("Items")
        tap(rows("Leica Noctilux"))
        goBack()
        app.buttons["Items"].tap()
        app.buttons["Sold"].tap()
        try read("Sold")
        tap(rows("Canon EOS R6"))
        goBack()

        app.buttons["Wishlist"].tap()
        try read("the Wishlist")
        tap(rows("Roland JC-120"))
        goBack()

        app.buttons["Plans"].tap()
        try read("Plans")
        tap(rows("Leica M6"))
        goBack()
        app.buttons["Plans"].tap()
        app.buttons["Completed"].tap()
        try read("Completed")
        tap(rows("Contax T2"))
        goBack()
    }

    @MainActor
    private func readThePages(_ look: Look) throws {
        launch(["-seedLook"], look)
        let find = app.buttons.matching(identifier: "market.find"), notNow = app.buttons.matching(identifier: "market.notice.notNow")

        app.buttons["Items"].tap()
        tap(rows("Hasselblad"))
        XCTAssertTrue(app.buttons["Back"].waitForExistence(timeout: 5))
        try read("an item")
        tap(find)
        XCTAssertTrue(notNow.firstMatch.waitForExistence(timeout: 5), "Find on Reverb didn't answer")
        try read("the market notice")
        tap(notNow)
        goBack()

        app.buttons["Items"].tap()
        app.buttons["Sold"].tap()
        tap(rows("Fender Blues Junior IV"))
        XCTAssertTrue(app.buttons["Back"].waitForExistence(timeout: 5))
        try read("a sold item", pages: 6)
        app.buttons["More actions for this item"].tap()
        XCTAssertTrue(app.buttons["Delete"].waitForExistence(timeout: 5), "a sold item's menu didn't open")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.8)).tap()

        app.buttons["Wishlist"].tap()
        tap(rows("Leica M6"))
        XCTAssertTrue(app.buttons["Back"].waitForExistence(timeout: 5))
        try read("a wanted item")
        tap(find)
        tap(notNow)

        app.buttons["Plans"].tap()
        tap(rows("Leica M6"))
        let buy = app.buttons["purchase.sellPlan"]
        XCTAssertTrue(buy.waitForExistence(timeout: 5))
        try read("a sell plan")
        // Once, after the audit's changes of size, the rows it shows were missing
        // from what is read out. An ordinary change didn't do that.
        goBack()
        tap(rows("Leica M6"))
        XCTAssertTrue(buy.waitForExistence(timeout: 5))
        let card = app.buttons.matching(starting("Rega Planar 3,"))
        let wasChosen = reach(card).isSelected
        card.firstMatch.tap()
        XCTAssertNotEqual(card.firstMatch.isSelected, wasChosen, "the last candidate didn't answer")
        // The last candidate's own.
        let strips = app.buttons.matching(identifier: "sellPlan.row.markAsSold")
        tap(strips, last: true)
        let confirmSale = app.buttons.matching(identifier: "sale.sheet.confirm")
        XCTAssertTrue(confirmSale.firstMatch.waitForExistence(timeout: 5), "Mark as sold didn't answer")
        try read("the sale sheet")
        confirmSale.firstMatch.tap()
        XCTAssertTrue(confirmSale.firstMatch.waitForNonExistence(timeout: 5), "the sale wasn't taken")
        XCTAssertTrue(card.firstMatch.waitForNonExistence(timeout: 5), "a sold item is no candidate")

        buy.tap()
        let confirmPurchase = app.buttons.matching(identifier: "purchase.sheet.confirm")
        XCTAssertTrue(confirmPurchase.firstMatch.waitForExistence(timeout: 5))
        try read("the purchase sheet")
        confirmPurchase.firstMatch.tap()
        XCTAssertTrue(buy.waitForNonExistence(timeout: 5), "the purchase wasn't taken")

        app.buttons["Completed"].tap()
        tap(rows("Leica M6"))
        XCTAssertTrue(app.buttons["Back"].waitForExistence(timeout: 5))
        try read("a completed plan")
        app.buttons["Delete"].tap()
        let alert = app.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 5), "Delete didn't answer")
        alert.buttons["Keep"].tap()
    }

    @MainActor
    private func readTheForms(_ look: Look) throws {
        launch(["-seedLook"], look)
        app.buttons["Items"].tap()
        app.buttons["Add item"].tap()
        XCTAssertTrue(app.textFields["Name"].waitForExistence(timeout: 5))
        try read("the item form")
        tap(app.buttons.matching(identifier: "Show more details"))
        try read("the item form's details")
        tap(app.buttons.matching(identifier: "stockphoto.find"))
        let notNow = app.buttons.matching(identifier: "Not now")
        XCTAssertTrue(notNow.firstMatch.waitForExistence(timeout: 5), "Find a photo didn't answer")
        try read("the photo notice")
        tap(notNow)

        for (field, words) in [("Name", "Minolta CLE\n"), ("Category", "Photography/Cameras\n"), ("Price paid", "450")] {
            tap(app.textFields.matching(identifier: field))
            app.textFields[field].typeText(words)
        }
        app.buttons["Save item"].tap()
        XCTAssertTrue(app.buttons["Save item"].waitForNonExistence(timeout: 15), "the new item wasn't saved")
        reach(rows("Minolta CLE"))

        app.buttons["Wishlist"].tap()
        app.buttons["Add wanted item"].tap()
        XCTAssertTrue(app.textFields["What do you want"].waitForExistence(timeout: 5))
        try read("the wishlist form")
        app.buttons["Save to wishlist"].tap()
        let refusal = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH[c] 'Needs'"))
        XCTAssertTrue(refusal.firstMatch.waitForExistence(timeout: 5), "Save didn't answer")
    }

    @MainActor
    private func readSettingsAndTheImportReview(_ look: Look) throws {
        launch(["-seedLook", "-seedImport"], look)
        app.buttons["moreActions.dashboard"].tap()
        app.buttons["Settings"].tap()
        XCTAssertTrue(app.buttons["Done"].waitForExistence(timeout: 5))
        try read("Settings")
        // Not tapped, as it opens Safari. The last button that doesn't is.
        reach(app.descendants(matching: .any).matching(identifier: "about.privacy"))
        tap(app.buttons.matching(starting("Delete All Sell Plans")))
        let alert = app.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 5), "the last button didn't answer")
        alert.buttons["Keep"].tap()
        app.buttons["Done"].tap()

        app.buttons["Items"].tap()
        app.buttons["moreActions.items"].tap()
        app.buttons["Import from CSV\u{2026}"].tap()
        let confirm = app.buttons["Import"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        // Forty of its rows are alike.
        try read("the import review", pages: 5)
        reach(app.staticTexts.matching(starting("Not used")))
        confirm.tap()
        XCTAssertTrue(confirm.waitForNonExistence(timeout: 5), "Import didn't answer")
        reach(rows("Minolta CLE"))
    }

    @MainActor
    private func readTheEmptyTabs(_ look: Look) throws {
        launch([], look)
        for (tab, button, cancel) in [
            ("Overview", "Add an item", "Save item"), ("Items", "Add an item", "Save item"),
            ("Wishlist", "Add something you want", "Save to wishlist"),
        ] {
            app.buttons[tab].tap()
            try read("the empty \(tab)")
            tap(app.buttons.matching(identifier: button))
            XCTAssertTrue(app.buttons[cancel].waitForExistence(timeout: 5), "\(tab): \(button) didn't answer")
            app.buttons["Cancel"].tap()
            XCTAssertTrue(app.buttons[cancel].waitForNonExistence(timeout: 5))
        }
        // It offers no button: a plan starts from a wanted item.
        app.buttons["Plans"].tap()
        try read("the empty Plans")
    }

    // MARK: - The rest

    /// If the argument did nothing, every test above would read the usual size.
    @MainActor
    func testTheLargestSizeReachesTheApp() {
        func height(_ look: Look) -> CGFloat {
            launch([], look)
            let words = app.staticTexts.matching(starting("Add your first piece")).firstMatch
            XCTAssertTrue(words.waitForExistence(timeout: 10))
            return words.frame.height
        }
        let usual = height(.dark), largest = height(.largest)
        XCTAssertGreaterThan(largest, usual * 3, "\(usual) tall, and \(largest) at the largest size")
    }

    /// The header is in the list with the empty state, so the field that is typed
    /// in outlives the last match.
    @MainActor
    func testASearchThatStopsMatchingKeepsItsField() {
        launch(["-seedLook"], .largest)
        for (tab, hint) in [("Items", "Search name or serial"), ("Wishlist", "Search wishlist")] {
            app.buttons[tab].tap()
            let field = app.textFields[hint]
            tap(app.textFields.matching(identifier: hint))
            XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5), "\(tab): no keyboard")
            for letter in "leicaq" {
                // Fails by itself when the field has lost the focus.
                field.typeText(String(letter))
                XCTAssertTrue(app.keyboards.firstMatch.exists, "\(tab): the keyboard went at \"\(letter)\"")
            }
            XCTAssertEqual(field.value as? String, "leicaq")
            XCTAssertTrue(anything("No matches for \u{201C}leicaq\u{201D}").waitForExistence(timeout: 5), "\(tab): something still matches")
            XCTAssertEqual(field.value(forKey: "hasKeyboardFocus") as? Bool, true, "\(tab): the field lost the focus")
            field.typeText("\n")
        }
    }

    /// The longest name in the example collection.
    @MainActor
    func testTheLongestNamesFormSavesUnchanged() throws {
        let name = "Fender American Vintage II 1975 Telecaster Deluxe HH"
        launch(["-seedLook"], .largest)
        app.buttons["Items"].tap()
        tap(rows(name))
        let more = app.buttons["More actions for this item"]
        XCTAssertTrue(more.waitForExistence(timeout: 5))
        more.tap()
        app.buttons["Edit"].tap()
        let save = app.buttons["Save changes"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        try read("the longest name's form")
        XCTAssertEqual(app.textFields["Name"].value as? String, name)
        save.tap()
        XCTAssertTrue(save.waitForNonExistence(timeout: 5), "it wasn't saved")
        XCTAssertTrue(app.staticTexts[name].firstMatch.waitForExistence(timeout: 5), "the name changed")
    }

    /// A tab answers over the height of the bar's inside, and not only on its word.
    @MainActor
    func testATabAnswersFromTheTopOfTheBarToItsEnd() {
        launch([], .dark)
        let bar = app.otherElements["Tab Bar"].firstMatch
        XCTAssertTrue(bar.waitForExistence(timeout: 5))
        for (tab, y) in [("Items", bar.frame.minY + 7), ("Wishlist", bar.frame.maxY - 7), ("Plans", bar.frame.minY + 7), ("Overview", bar.frame.maxY - 7)] {
            let button = bar.buttons[tab]
            app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: button.frame.midX, dy: y)).tap()
            let shows = expectation(for: NSPredicate(format: "isSelected == true"), evaluatedWith: button)
            XCTAssertEqual(XCTWaiter.wait(for: [shows], timeout: 3), .completed, "\(tab) doesn't answer at \(y) of \(bar.frame)")
        }
    }

    // MARK: - Reading a screen

    @MainActor
    private func launch(_ arguments: [String], _ look: Look) {
        self.look = look
        app = XCUIApplication()
        app.launchArguments = ["-uiTesting"] + arguments + (look == .dark ? ["-appearanceChoice", "dark"] : [
            "-appearanceChoice", "light",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
        ])
        app.launch()
        XCTAssertTrue(app.otherElements["Tab Bar"].firstMatch.waitForExistence(timeout: 10))
    }

    /// Audits the screen page by page, down to where a drag moves nothing.
    ///
    /// Clipped text and text sizes only at its top: for those the audit changes the
    /// text size, and the screen loses its place. `ScreenFitTests` has the rest.
    @MainActor
    private func read(_ place: String, pages: Int = 20) throws {
        Thread.sleep(forTimeInterval: 1)
        try audit(place, look == .largest ? [.textClipped, .dynamicType] : .textClipped)
        Thread.sleep(forTimeInterval: 1)

        var before = Data()
        for _ in 0..<pages {
            let now = app.screenshot().pngRepresentation
            if now == before { break }
            before = now
            try audit(place, [.contrast, .hitRegion])
            drag(by: -app.frame.height * 0.45)
            // At this page's very end on a small phone the contrast audit never
            // ends, and it keeps the simulator busy for good.
            if place == "a sold item", look == .largest { drag(by: 40) }
            // Until the scroll bar is gone.
            Thread.sleep(forTimeInterval: 1.2)
        }
    }

    @MainActor
    private func audit(_ place: String, _ kinds: XCUIAccessibilityAuditType, isRetry: Bool = false) throws {
        do {
            try app.performAccessibilityAudit(for: kinds) { issue in
                let reason = self.excuse(for: issue, on: place)
                guard reason == nil else { return true }
                let element = issue.element.map { "\($0.elementType.rawValue) \"\($0.label)\" \($0.frame)" } ?? "no element"
                print("Audit, \(place), \(self.look): \(issue.compactDescription), \(element)")
                return false
            }
        } catch let error as NSError where error.code == -56 && !isRetry {
            // "Audit failed to complete in time": it can stick at one exact place of
            // a scrolled screen, and not a little further up.
            print("Audit, \(place), \(look): timed out")
            drag(by: 40)
            Thread.sleep(forTimeInterval: 1.2)
            try audit(place, kinds, isRetry: true)
        }
    }

    // MARK: - What the audit says that is no fault

    /// The reason, or nil for a finding that counts. By its element, never by its
    /// kind alone.
    @MainActor
    private func excuse(for issue: XCUIAccessibilityAuditIssue, on place: String) -> String? {
        let changesSizes = issue.auditType != .contrast && issue.auditType != .hitRegion
        guard let element = issue.element else {
            // An element is nameless when it is gone after the size has changed.
            return changesSizes ? Self.replaced[place] : nil
        }
        // The audit gives small caps now as they are drawn, now as they are written.
        let label = element.label.lowercased().replacingOccurrences(of: "\u{00A0}", with: " ").replacingOccurrences(of: "\u{2060}", with: "")
        let frame = element.frame
        let bar = app.otherElements["Tab Bar"].firstMatch
        let isTab = bar.exists && bar.frame.contains(frame)

        switch issue.auditType {
        case .contrast:
            if isTab { return "8.6 to 1 at least on a screenshot, and WordTabBarTests holds it" }
            // Contrast here is what is seen of it. Whole, it is on another page.
            if !room().contains(frame) { return "partly under a bar, a pinned button or the fade" }
            if label.wholeMatch(of: /\d\d/) != nil, frame.maxX <= 26 {
                return "a row's margin number, 7.3 to 1 on a screenshot; ContrastTests holds its colors"
            }
            if let ratio = Self.measured[place]?.first(where: { label.range(of: $0.words, options: .regularExpression) != nil })?.ratio {
                return "\(ratio) to 1 on a screenshot; a half-height sheet is drawn smaller, which thins its strokes"
            }
        case .dynamicType:
            if isTab { return "one size on purpose; the large content viewer shows it" }
            if app.navigationBars.allElementsBoundByIndex.contains(where: { $0.frame.contains(frame) }) {
                return "the system holds the text in its own bar at a size"
            }
            if Self.smallCaps[place, default: []].contains(label) {
                return "small caps, which grow less on purpose (TypeGrowthTests)"
            }
            if label.wholeMatch(of: /[1-6]/) != nil { return "a rating's numeral, which grows less on purpose (TypeGrowthTests)" }
        case .textClipped:
            // The same words stand over the field, wrapping.
            if element.elementType == .textField { return "a resting field's own text is clear; ScreenFitTests has its words whole" }
            if Self.moved[place, default: []].contains(where: label.hasPrefix) {
                return "it moves as the audit changes the size; ScreenFitTests has it whole at three sizes"
            }
        default: break
        }
        return nil
    }

    /// Screens where a part is another view at another size. Found by holding the
    /// part to one form, on a screen of each kind, which gave the finding a name
    /// or ended it.
    private static let replaced: [String: String] = {
        let barTitle = "the bar's small title, left out where it has no room"
        let title = "the page's title, which takes its smaller type"
        let step = "a sheet's title or buttons, which scroll with it at the accessibility sizes"
        return [
            "Items": barTitle, "Sold": barTitle, "Completed": barTitle, "an item": title, "a sold item": title,
            "the market notice": step, "the photo notice": step, "the sale sheet": step,
        ]
    }()

    private static let measured: [String: [(words: String, ratio: Double)]] = [
        "the photo notice": [("^finding a photo", 6.3)],
        "the sale sheet": [(#"^\d+/\d+/\d+$"#, 11.8)],
    ]

    private static let smallCaps = [
        "the Overview": ["8 items · 3 categories", "current value"],
        "a category": ["4 items · 2 categories", "current value"],
        "Items": ["8 items · $21,680 · 1 unvalued"],
        "Sold": ["2 sold · $2,050 · −$899 vs paid"],
        "the Wishlist": ["3 wanted · $6,159"],
        "Plans": ["1 active"],
        "Completed": ["1 completed"],
        "an item": ["photography · cameras · medium format", "your value"],
        "a sold item": ["music · amps", "sold for", "sold"],
        "a wanted item": ["photography · cameras", "estimated cost"],
        "a sell plan": ["wanted · cameras"],
        "a completed plan": ["completed · cameras", "sold"],
        "the item form's details": ["keep"],
        "Settings": ["appearance", "export", "templates"],
        "the empty Overview": ["0 items"],
        "the empty Items": ["0 items · $0"],
        "the empty Wishlist": ["0 wanted · $0"],
        "the empty Plans": ["0 active"],
    ]

    /// Labels that the audit measures in the middle of a change of arrangement.
    private static let moved = [
        "the Overview": ["by category"],
        "a category": ["by category"],
        "Sold": ["2 sold"],
        "the Wishlist": ["lenses, soon"],
        "an item": ["photography", "hasselblad 500c/m"],
        "a sold item": ["fender blues junior iv"],
        "a wanted item": ["photography", "how much you want it"],
        "a completed plan": ["completed"],
        "a sell plan": ["sell candidates", "headphones, keep 1", "electric, keep 2", "amps, keep 2"],
        "the market notice": ["finding a match", "see the privacy policy"],
        "the photo notice": ["finding a photo", "see the privacy policy"],
        "the sale sheet": ["sale price", "sold on", "sold at", "mark as sold"],
        "the import review": ["import this file?"],
        "Settings": ["icloud"],
    ]

    /// What the screen shows of its content: under its bar, and over what is
    /// pinned at its foot or fades there.
    ///
    /// - Parameter withPinned: also what is pinned over a sheet's content, whose
    ///   buttons can be tapped.
    @MainActor
    private func room(withPinned: Bool = false) -> CGRect {
        func shown(_ names: [String]) -> CGRect? { names.map { app.buttons[$0] }.first { $0.exists && $0.isHittable }?.frame }
        let tabs = app.otherElements["Tab Bar"].firstMatch
        var top: CGFloat = 0, bottom = app.frame.maxY
        if tabs.exists, tabs.isHittable {
            let bars = [app.navigationBars.firstMatch, app.buttons.matching(starting("moreActions", of: "identifier")).firstMatch]
            top = bars.filter(\.exists).map(\.frame.maxY).max() ?? 0
            // The fade's.
            bottom = tabs.frame.minY - 45
        } else {
            top = shown(["Done", "Import"]).map { $0.maxY + 10 } ?? 0
            if !withPinned {
                if look == .dark, let cancel = shown(["Cancel"]) { top = max(top, cancel.maxY) }
                bottom = shown(["Save item", "Save changes", "Save to wishlist", "sale.sheet.confirm", "purchase.sheet.confirm"])?.minY ?? bottom
                // Down to where a full-height sheet begins.
                top = max(top, app.frame.height > 700 ? 62 : 24)
                // The last one that isn't a row of chips is the sheet's.
                if let sheet = app.scrollViews.allElementsBoundByIndex.map(\.frame).last(where: { $0.height > 150 }) {
                    top = max(top, sheet.minY)
                    bottom = min(bottom, sheet.maxY)
                }
            }
        }
        return CGRect(x: 0, y: top, width: app.frame.width, height: max(0, bottom - top))
    }

    // MARK: - Getting about

    /// The first match, or the last there is, once it can be seen and tapped.
    @MainActor
    @discardableResult
    private func reach(_ query: XCUIElementQuery, last: Bool = false, line: UInt = #line) -> XCUIElement {
        func element() -> XCUIElement {
            last ? query.element(boundBy: max(0, query.count - 1)) : query.firstMatch
        }
        for _ in 0..<40 {
            let element = element(), room = room(withPinned: true)
            guard element.exists else {
                drag(by: -200)
                continue
            }
            let y = element.frame.midY
            if element.isHittable, y > room.minY, y < room.maxY { return element }
            drag(by: max(-200, min(200, room.midY - y)))
        }
        XCTFail("can't scroll to \(query)", line: line)
        return element()
    }

    @MainActor
    private func tap(_ query: XCUIElementQuery, last: Bool = false, line: UInt = #line) {
        reach(query, last: last, line: line).tap()
    }

    /// Held at its end, so that the screen stops there.
    @MainActor
    private func drag(by distance: CGFloat) {
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: distance < 0 ? 0.72 : 0.3))
        start.press(
            forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: distance)),
            withVelocity: 600, thenHoldForDuration: 0.2
        )
    }

    @MainActor
    private func goBack(line: UInt = #line) {
        let back = app.buttons["Back"]
        XCTAssertTrue(back.waitForExistence(timeout: 5), "nothing opened", line: line)
        back.tap()
        XCTAssertTrue(back.waitForNonExistence(timeout: 5), line: line)
    }

    /// A list's row, which is one element that begins with its name.
    @MainActor
    private func rows(_ name: String) -> XCUIElementQuery {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@ AND label CONTAINS ', '", name))
    }

    @MainActor
    private func anything(_ label: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch
    }

    private func starting(_ words: String, of property: String = "label") -> NSPredicate {
        NSPredicate(format: "\(property) BEGINSWITH %@", words)
    }
}
