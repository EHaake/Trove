import XCTest

/// Collection and the pages it opens, in the running app over the example
/// collection of ninety pieces, at the default text size and at the largest.
///
/// It checks what no unit test can see: where a list ends, what a swipe leaves of
/// a row, and what a page covered by another shows when it comes back.
final class CollectionUITests: XCTestCase {
    private enum Size { case usual, largest }

    private var app: XCUIApplication!

    // MARK: - The bar and the end of each page

    @MainActor func testEveryPageEndsAboveTheBar() { checkEveryPageEndsAboveTheBar(.usual) }
    @MainActor func testEveryPageEndsAboveTheBarAtTheLargestSize() { checkEveryPageEndsAboveTheBar(.largest) }

    @MainActor
    private func checkEveryPageEndsAboveTheBar(_ size: Size) {
        launch(size)
        assertEndsAboveTheBar("Collection")

        goToTheTopOfCollection()
        tap(app.buttons.matching(identifier: "Show them"))
        assertBack()
        assertEndsAboveTheBar("No value yet")

        goToTheTopOfCollection()
        tap(app.buttons.matching(starting("From sales,")))
        assertBack()
        assertEndsAboveTheBar("Sales")

        openPhoto()
        assertEndsAboveTheBar("a category's Overview")

        openPhoto(on: "Pieces")
        assertEndsAboveTheBar("a category's Pieces as a list")

        openPhoto(on: "Pieces")
        tap(app.buttons.matching(identifier: "Show as squares"))
        assertEndsAboveTheBar("a category's Pieces as squares")

        openPhoto(on: "Sold")
        assertEndsAboveTheBar("a category's Sold")
    }

    // MARK: - What a tap does

    @MainActor func testAPeriodChangesWhatTheChartSays() { checkAPeriodChangesWhatTheChartSays(.usual) }
    @MainActor func testAPeriodChangesWhatTheChartSaysAtTheLargestSize() { checkAPeriodChangesWhatTheChartSays(.largest) }

    /// The periods and From sales are buttons in one row of the list, where one
    /// tap can fire them all.
    @MainActor
    private func checkAPeriodChangesWhatTheChartSays(_ size: Size) {
        launch(size)
        let threeYears = anything("Value over the past 3 years"), month = anything("Value over the past month")
        XCTAssertTrue(threeYears.waitForExistence(timeout: 5), "the chart says nothing of 3 years")
        let before = threeYears.value as? String ?? ""
        XCTAssertTrue(before.contains("Highest $"), "the chart says \"\(before)\"")

        tap(element("chart.period").buttons.matching(identifier: "1 month"))
        XCTAssertTrue(month.waitForExistence(timeout: 5), "the chart still says 3 years")
        XCTAssertFalse(threeYears.exists)
        XCTAssertNotEqual(month.value as? String, before, "another period, and the same figures")
        assertChosen("1 month")
        XCTAssertFalse(app.buttons["Back"].waitForExistence(timeout: 1), "a period opened a page")

        tap(app.buttons.matching(starting("From sales,")))
        XCTAssertTrue(line("12 sales").waitForExistence(timeout: 5), "From sales opens no sales")
        goBack()
        XCTAssertTrue(month.waitForExistence(timeout: 5), "From sales changed the period, or opened two pages")
        assertChosen("1 month")

        // On a category it shows the side with what was sold.
        openPhoto()
        XCTAssertTrue(month.waitForExistence(timeout: 5), "a category has another period")
        tap(app.buttons.matching(starting("From sales,")))
        reachTheTabs()
        assertShows("Sold")
        show("Overview")
        XCTAssertTrue(month.waitForExistence(timeout: 5), "From sales changed the period")
    }

    @MainActor
    private func assertChosen(_ period: String, line: UInt = #line) {
        let chosen = element("chart.period").buttons.allElementsBoundByIndex.filter(\.isSelected).map(\.label)
        XCTAssertEqual(chosen, [period], line: line)
    }

    @MainActor func testATypeOpensInPieces() { checkATypeOpensInPieces(.usual) }
    @MainActor func testATypeOpensInPiecesAtTheLargestSize() { checkATypeOpensInPieces(.largest) }

    /// The second section, so that it isn't at the top without being scrolled
    /// there, and there is enough after it that it can be.
    @MainActor
    private func checkATypeOpensInPieces(_ size: Size) {
        launch(size)
        openPhoto()
        tap(app.buttons.matching(starting("Lenses,")))

        let header = app.buttons.matching(starting("Lenses, Type,")).firstMatch
        func assertOpenAtTheTop(line: UInt = #line) {
            XCTAssertTrue(header.waitForExistence(timeout: 5), "Pieces doesn't show the type", line: line)
            let top = app.navigationBars.firstMatch.frame.maxY
            wait(header, "is at the top", line: line) { abs($0.frame.minY - top) < 30 }
            XCTAssertEqual(header.value as? String, "Expanded", line: line)
        }
        assertOpenAtTheTop()

        // One the person had closed opens again.
        header.tap()
        wait(header, "closes") { $0.value as? String == "Collapsed" }
        reachTheTabs()
        assertShows("Pieces")
        show("Overview")
        tap(app.buttons.matching(starting("Lenses,")))
        assertOpenAtTheTop()
    }

    @MainActor func testARowAndASquareOpenTheirPiece() { checkARowAndASquareOpenTheirPiece(.usual) }
    @MainActor func testARowAndASquareOpenTheirPieceAtTheLargestSize() { checkARowAndASquareOpenTheirPiece(.largest) }

    /// And Back is the page as it was left.
    @MainActor
    private func checkARowAndASquareOpenTheirPiece(_ size: Size) {
        launch(size)
        openPhoto(on: "Pieces")
        tap(rows("Leica M11"))
        assertPieceIsOpen("Leica M11")
        assertTheBarIsThere("a piece")

        goBack()
        reachTheTabs()
        assertShows("Pieces")
        tap(app.buttons.matching(identifier: "Show as squares"))
        wait(app.buttons["Show as squares"], "is chosen") { $0.isSelected }
        tap(app.buttons.matching(starting("Leica M11,")))
        assertPieceIsOpen("Leica M11")
    }

    // MARK: - Delete by swipe

    @MainActor func testDeleteBySwipeAsksFirst() { checkDeleteBySwipeAsksFirst(.usual) }
    @MainActor func testDeleteBySwipeAsksFirstAtTheLargestSize() { checkDeleteBySwipeAsksFirst(.largest) }

    /// With a destructive role on the swipe's button the list takes the row away
    /// at the tap, and "Keep" doesn't bring it back.
    @MainActor
    private func checkDeleteBySwipeAsksFirst(_ size: Size) {
        launch(size)
        openPhoto(on: "Pieces")
        let row = rows("Leica M11")

        askToDelete(row)
        let question = app.alerts["Delete Leica M11?"]
        XCTAssertTrue(question.waitForExistence(timeout: 5), "Delete doesn't ask")
        question.buttons["Keep"].tap()
        XCTAssertTrue(question.waitForNonExistence(timeout: 5))
        // Long enough for a row that is on its way out to be gone.
        Thread.sleep(forTimeInterval: 1)
        XCTAssertTrue(row.firstMatch.exists && row.firstMatch.isHittable, "\"Keep\" took the row away")

        askToDelete(row)
        XCTAssertTrue(question.waitForExistence(timeout: 5), "Delete doesn't ask again")
        question.buttons["Delete"].tap()
        XCTAssertTrue(row.firstMatch.waitForNonExistence(timeout: 5), "the piece is still there")
        reachTheTabs()
        XCTAssertTrue(line("29 pieces").waitForExistence(timeout: 5), "the page still counts it")
    }

    // MARK: - Adding

    @MainActor func testAddingFromACategoryStartsInItAndOpensThePiece() { checkAddingFromACategory(.usual) }
    @MainActor func testAddingFromACategoryStartsInItAndOpensThePieceAtTheLargestSize() { checkAddingFromACategory(.largest) }

    @MainActor
    private func checkAddingFromACategory(_ size: Size) {
        launch(size)
        openPhoto()
        app.buttons["Add a piece"].tap()
        XCTAssertTrue(app.textFields["Name"].waitForExistence(timeout: 5), "+ opens no form")
        XCTAssertTrue(app.buttons["Category, Photo"].exists, "the form doesn't start in Photo")
        fillIn([("Name", "Minolta CLE\n"), ("Price paid", "450")])
        assertPieceIsOpen("Minolta CLE")

        goBack()
        XCTAssertTrue(element("category.side").waitForExistence(timeout: 5), "Back isn't the category")
        XCTAssertTrue(app.staticTexts["Photo"].exists, "Back isn't Photo")
        XCTAssertTrue(line("31 pieces").waitForExistence(timeout: 5), "Photo doesn't count the new piece")
    }

    @MainActor func testAddingOnPlansOpensAPlan() { checkAddingOnPlansOpensAPlan(.usual) }
    @MainActor func testAddingOnPlansOpensAPlanAtTheLargestSize() { checkAddingOnPlansOpensAPlan(.largest) }

    @MainActor
    private func checkAddingOnPlansOpensAPlan(_ size: Size) {
        launch(size)
        app.buttons["Plans"].tap()
        app.buttons["Start a plan"].tap()
        XCTAssertTrue(app.staticTexts["What are you saving for?"].waitForExistence(timeout: 5), "+ asks nothing")
        tap(rows("HiFiMan Susvara"))

        XCTAssertTrue(app.navigationBars["Sell plan"].waitForExistence(timeout: 5), "no plan opened")
        XCTAssertTrue(app.staticTexts["HiFiMan Susvara"].waitForExistence(timeout: 5), "another plan opened")
        assertTheBarIsThere("a plan")
        goBack()
        reach(rows("HiFiMan Susvara"))
    }

    // MARK: - Over a wish's plan

    /// The plan is pushed by the wish's page and isn't in the tab's path, which
    /// the tab and + both change.
    @MainActor
    func testTheTabLeadsBackToCollectionFromAWishsPlan() {
        launch(.usual)
        openTheNextWishsPlan()
        bar.buttons["Collection"].tap()
        assertCollectionShows()
        // And its pages open as before.
        openPhoto()
    }

    @MainActor
    func testAPieceAddedOverAWishsPlanOpens() {
        launch(.usual)
        openTheNextWishsPlan()
        app.buttons["Add a piece"].tap()
        XCTAssertTrue(app.textFields["Name"].waitForExistence(timeout: 5), "+ opens no form")
        fillIn([("Name", "Klon Centaur\n"), ("Category", "Instruments/Pedals\n"), ("Price paid", "329")])
        assertPieceIsOpen("Klon Centaur")
        goBack()
        XCTAssertTrue(app.staticTexts["Instruments"].waitForExistence(timeout: 5), "Back isn't its category")
        XCTAssertTrue(line("16 pieces").waitForExistence(timeout: 5), "its category doesn't count it")
        goBack()
        assertCollectionShows(pieces: 91)
    }

    @MainActor
    private func openTheNextWishsPlan() {
        openPhoto()
        tap(app.buttons.matching(starting("\(Self.nextWish),")))
        XCTAssertTrue(app.buttons["More actions for this wanted item"].waitForExistence(timeout: 5), "the wish didn't open")
        tap(app.buttons.matching(starting("View your sell plan")))
        XCTAssertTrue(app.navigationBars["Sell plan"].waitForExistence(timeout: 5), "its plan didn't open")
    }

    // MARK: - What moved

    @MainActor func testSettingsSearchExportAndImportCanBeReached() { checkWhatMovedCanBeReached(.usual) }
    @MainActor func testSettingsSearchExportAndImportCanBeReachedAtTheLargestSize() { checkWhatMovedCanBeReached(.largest) }

    @MainActor
    private func checkWhatMovedCanBeReached(_ size: Size) {
        launch(size)
        app.buttons["Settings"].tap()
        let done = app.buttons["Done"]
        XCTAssertTrue(done.waitForExistence(timeout: 5), "Settings doesn't open")
        done.tap()
        XCTAssertTrue(done.waitForNonExistence(timeout: 5))

        tap(app.buttons.matching(identifier: "All items (temporary)"))
        let more = app.buttons["moreActions.items"]
        XCTAssertTrue(more.waitForExistence(timeout: 5), "the old list doesn't open")
        more.tap()
        for row in ["Export as CSV", "Export as PDF", "Import from CSV\u{2026}"] {
            XCTAssertTrue(app.buttons[row].waitForExistence(timeout: 5), "no \(row)")
            XCTAssertTrue(app.buttons[row].isEnabled, "\(row) can't be tapped")
        }
        // Under the menu's last row, wherever the menu ends: at the largest size on
        // a small phone it reaches far down, and a tap on Import covers the list
        // with the system's file picker.
        let end = app.buttons["Import from CSV\u{2026}"].frame.maxY
        app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: app.frame.width * 0.08, dy: (end + app.frame.maxY) / 2)).tap()
        XCTAssertTrue(app.buttons["Export as CSV"].waitForNonExistence(timeout: 5))

        let hint = "Search name or serial"
        tap(app.textFields.matching(identifier: hint))
        app.textFields[hint].typeText("noctilux\n")
        reach(rows("Leica Noctilux-M 50mm"))
        XCTAssertFalse(rows("Leica M11").firstMatch.exists, "the search finds everything")
    }

    // MARK: - What was deleted under a covered page

    /// Its category and Collection both draw the piece, and both are under its
    /// page. A deleted row that is still drawn ends the app.
    @MainActor
    func testAPieceDeletedOnItsPageIsGoneFromThePagesUnderIt() {
        launch(.usual)
        openPhoto(on: "Pieces")
        tap(rows("Leica M11"))
        assertPieceIsOpen("Leica M11")

        delete("Leica M11", from: "item")

        XCTAssertTrue(element("category.side").waitForExistence(timeout: 5), "its category isn't there")
        XCTAssertTrue(line("29 pieces").waitForExistence(timeout: 5), "its category still counts it")
        assertShows("Pieces")
        reach(rows("Mamiya 7 II"))
        XCTAssertFalse(rows("Leica M11").firstMatch.exists, "its category still shows it")

        goBack()
        assertCollectionShows(pieces: 89)
        reach(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Photo, ' AND label CONTAINS '29 pieces'")))
    }

    /// The category waits behind another tab meanwhile.
    @MainActor
    func testAWishDeletedOnTheWishlistIsGoneFromItsCategory() {
        launch(.usual)
        openPhoto()
        reach(app.buttons.matching(starting("\(Self.nextWish),")))

        app.buttons["Wishlist"].tap()
        tap(rows(Self.nextWish))
        XCTAssertTrue(app.buttons["More actions for this wanted item"].waitForExistence(timeout: 5), "the wish didn't open")
        delete(Self.nextWish, from: "wanted item")
        XCTAssertTrue(line("4 wanted").waitForExistence(timeout: 5), "the Wishlist still counts it")

        app.buttons["Collection"].tap()
        reach(app.buttons.matching(starting("Hasselblad 907X & CFV 100C,")))
        XCTAssertFalse(app.buttons.matching(starting("\(Self.nextWish),")).firstMatch.exists, "its category still shows it")
        reachTheTabs()
        assertShows("Overview")
    }

    // MARK: - Launching

    /// Photo's, and the one after it is the Hasselblad.
    private static let nextWish = "Leica Summilux-M 35mm f/1.4 ASPH."

    @MainActor
    private func launch(_ size: Size) {
        app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-seedCollection"] + (size == .usual ? [] : [
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
        ])
        app.launch()
        XCTAssertTrue(bar.waitForExistence(timeout: 10))
        XCTAssertTrue(line("90 pieces in 7 categories").waitForExistence(timeout: 10), "not the example collection")
    }

    // MARK: - The pages

    /// The tab goes back to Collection, and from there to its top.
    @MainActor
    private func goToTheTopOfCollection(pieces: Int = 90, line: UInt = #line) {
        let summary = self.line("\(pieces) pieces in 7 categories")
        for _ in 0..<3 where !(summary.exists && summary.isHittable) {
            bar.buttons["Collection"].tap()
            _ = summary.waitForExistence(timeout: 2)
        }
        XCTAssertTrue(summary.exists, "Collection doesn't say \(pieces) pieces", line: line)
    }

    /// With nothing open over it, wherever it is scrolled to.
    @MainActor
    private func assertCollectionShows(pieces: Int = 90, line: UInt = #line) {
        XCTAssertTrue(app.buttons["Back"].waitForNonExistence(timeout: 5), "a page is still open", line: line)
        goToTheTopOfCollection(pieces: pieces, line: line)
    }

    @MainActor
    private func openPhoto(on side: String? = nil, line: UInt = #line) {
        goToTheTopOfCollection(line: line)
        tap(app.buttons.matching(starting("Photo, ")), line: line)
        XCTAssertTrue(element("category.side").waitForExistence(timeout: 5), "Photo doesn't open", line: line)
        assertShows("Overview", line: line)
        if let side { show(side, line: line) }
    }

    @MainActor
    private func show(_ side: String, line: UInt = #line) {
        element("category.side").buttons[side].tap()
        assertShows(side, line: line)
    }

    @MainActor
    private func assertShows(_ side: String, line: UInt = #line) {
        wait(element("category.side").buttons[side], "is chosen", line: line) { $0.isSelected }
    }

    /// The three words scroll with the page.
    @MainActor
    private func reachTheTabs() {
        for _ in 0..<40 where !(element("category.side").exists && element("category.side").frame.minY > room().minY) {
            drag(by: 200)
        }
    }

    @MainActor
    private func assertPieceIsOpen(_ name: String, line: UInt = #line) {
        XCTAssertTrue(app.buttons["More actions for this item"].waitForExistence(timeout: 10), "no piece opened", line: line)
        XCTAssertTrue(app.staticTexts[name].waitForExistence(timeout: 5), "another piece opened", line: line)
    }

    @MainActor
    private func assertBack(line: UInt = #line) {
        XCTAssertTrue(app.buttons["Back"].waitForExistence(timeout: 5), "nothing opened", line: line)
    }

    /// Until the page has moved off: the one under it can have a Back of its own.
    @MainActor
    private func goBack(line: UInt = #line) {
        assertBack(line: line)
        app.buttons["Back"].tap()
        Thread.sleep(forTimeInterval: 1)
    }

    /// The form's fields, and its Save.
    @MainActor
    private func fillIn(_ fields: [(name: String, words: String)], line: UInt = #line) {
        for (field, words) in fields {
            tap(app.textFields.matching(identifier: field), line: line)
            app.textFields[field].typeText(words)
        }
        app.buttons["Save item"].tap()
        XCTAssertTrue(app.buttons["Save item"].waitForNonExistence(timeout: 15), "it wasn't saved", line: line)
    }

    @MainActor
    private func assertTheBarIsThere(_ place: String, line: UInt = #line) {
        for word in ["Collection", "Wishlist", "Plans"] {
            XCTAssertTrue(bar.buttons[word].isHittable, "\(place): no \(word) in the bar", line: line)
        }
        XCTAssertTrue(plus.isHittable, "\(place): no +", line: line)
    }

    @MainActor
    private func assertEndsAboveTheBar(_ place: String, line: UInt = #line) {
        assertTheBarIsThere(place, line: line)

        // To where a swipe moves nothing.
        var last = lastContent(), isAtTheEnd = false
        for _ in 0..<40 where !isAtTheEnd {
            app.swipeUp(velocity: .fast)
            let now = lastContent()
            isAtTheEnd = now?.label == last?.label && now?.frame == last?.frame
            last = now
        }
        XCTAssertTrue(isAtTheEnd, "\(place) has no end", line: line)
        guard let last else { return XCTFail("\(place) shows nothing", line: line) }
        // The fade's 45, less the 4 a small button's tap area runs past it.
        let end = min(bar.frame.minY, plus.frame.minY) - 41
        XCTAssertLessThanOrEqual(
            last.frame.maxY, end, "\(place) ends in the fade or under the bar, with \"\(last.label)\"", line: line)
        assertTheBarIsThere(place, line: line)
    }

    /// The lowest text or button of the page's list, read in one go: by its
    /// elements one at a time, ninety rows would take minutes.
    @MainActor
    private func lastContent() -> (label: String, frame: CGRect)? {
        func content(of element: any XCUIElementSnapshot) -> [(label: String, frame: CGRect)] {
            let own = [.staticText, .button].contains(element.elementType) ? [(element.label, element.frame)] : []
            return own + element.children.flatMap(content)
        }
        guard let list = try? app.collectionViews.firstMatch.snapshot() else { return nil }
        return content(of: list).max { $0.frame.maxY < $1.frame.maxY }
    }

    // MARK: - Deleting

    /// A drag over part of the row, since a whole swipe is a tap on Delete.
    @MainActor
    private func askToDelete(_ row: XCUIElementQuery, line: UInt = #line) {
        let start = reach(row, line: line).coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5))
        start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: -app.frame.width * 0.4, dy: 0)))
        let delete = app.buttons["Delete"]
        XCTAssertTrue(delete.waitForExistence(timeout: 5), "the swipe shows no Delete", line: line)
        delete.tap()
    }

    /// From the open page's menu.
    @MainActor
    private func delete(_ name: String, from noun: String, line: UInt = #line) {
        app.buttons["More actions for this \(noun)"].tap()
        XCTAssertTrue(app.buttons["Delete"].waitForExistence(timeout: 5), "the menu has no Delete", line: line)
        app.buttons["Delete"].tap()
        let question = app.alerts["Delete \(name)?"]
        XCTAssertTrue(question.waitForExistence(timeout: 5), "Delete doesn't ask", line: line)
        question.buttons["Delete"].tap()
        XCTAssertTrue(question.waitForNonExistence(timeout: 5), line: line)
    }

    // MARK: - Finding things

    @MainActor private var bar: XCUIElement { app.otherElements["Tab Bar"].firstMatch }

    @MainActor
    private var plus: XCUIElement {
        app.buttons.matching(NSPredicate(format: "label IN %@", ["Add a piece", "Add a wish", "Start a plan"])).firstMatch
    }

    @MainActor
    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    @MainActor
    private func anything(_ label: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch
    }

    /// The line in small caps, which is given now as it is drawn, now as it is
    /// written.
    @MainActor
    private func line(_ words: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH[c] %@", words)).firstMatch
    }

    /// A list's row, which is one element that begins with its name.
    @MainActor
    private func rows(_ name: String) -> XCUIElementQuery {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@ AND label CONTAINS ', '", name))
    }

    private func starting(_ words: String) -> NSPredicate { NSPredicate(format: "label BEGINSWITH %@", words) }

    @MainActor
    private func wait(
        _ element: XCUIElement, _ what: String, line: UInt = #line, until isTrue: @MainActor (XCUIElement) -> Bool
    ) {
        for _ in 0..<25 {
            if element.exists, isTrue(element) { return }
            Thread.sleep(forTimeInterval: 0.2)
        }
        XCTFail("never true that \(element) \(what)", line: line)
    }

    // MARK: - Scrolling

    /// What can be seen and tapped: under the bar at the top and above the fade,
    /// or a sheet's whole height.
    @MainActor
    private func room() -> CGRect {
        let isSheet = !(bar.exists && bar.isHittable)
        let top = isSheet ? 0 : max(app.navigationBars.firstMatch.exists ? app.navigationBars.firstMatch.frame.maxY : 0, 60)
        let save = app.buttons["Save item"]
        let bottom = isSheet ? (save.exists ? save.frame.minY : app.frame.maxY) : bar.frame.minY - 45
        return CGRect(x: 0, y: top, width: app.frame.width, height: max(0, bottom - top))
    }

    /// The first match, once it can be seen and tapped.
    @MainActor
    @discardableResult
    private func reach(_ query: XCUIElementQuery, line: UInt = #line) -> XCUIElement {
        let element = query.firstMatch
        _ = element.waitForExistence(timeout: 1)
        for _ in 0..<40 {
            guard element.exists else {
                drag(by: -200)
                continue
            }
            let room = room(), y = element.frame.midY
            if element.isHittable, y > room.minY, y < room.maxY { return element }
            drag(by: max(-200, min(200, room.midY - y)))
        }
        XCTFail("can't scroll to \(query)", line: line)
        return element
    }

    @MainActor
    private func tap(_ query: XCUIElementQuery, line: UInt = #line) {
        reach(query, line: line).tap()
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
}
