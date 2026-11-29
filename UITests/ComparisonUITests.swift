import XCTest

@MainActor
final class ComparisonUITests: XCTestCase {
    func testModeDescriptionsAndPrivacyPolicy() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()

        let adviceDescription = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "次の一枚で試せる撮り方")).firstMatch
        XCTAssertTrue(adviceDescription.exists)
        app.buttons["2枚を比べる"].tap()
        let comparisonDescription = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "意図に合う一枚と理由")).firstMatch
        XCTAssertTrue(comparisonDescription.exists)

        app.buttons["プライバシーポリシー"].tap()
        let policyTitle = app.webViews.staticTexts["写真散歩のプライバシーポリシー"]
        XCTAssertTrue(policyTitle.waitForExistence(timeout: 10))
        app.buttons["閉じる"].tap()
        XCTAssertTrue(comparisonDescription.exists)
    }

    func testShootingAdviceCanLeadToRetakeComparison() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        let feedback = app.buttons["アドバイスを見る"]
        XCTAssertFalse(feedback.isEnabled)
        pickPhoto(in: app, slot: "", index: 0)
        XCTAssertFalse(feedback.isEnabled)
        let intent = app.textFields["shootingIntent"]
        intent.tap()
        intent.typeText("Quiet\n")
        XCTAssertTrue(feedback.isEnabled)
        feedback.tap()
        XCTAssertTrue(app.staticTexts["写真から伝わること"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["次の一枚で試すこと"].exists)

        let retake = app.buttons["撮り直した写真と比べる"]
        XCTAssertTrue(retake.exists)
        if !retake.isHittable { app.swipeUp() }
        retake.tap()
        let cancel = app.buttons["Cancel"].firstMatch
        XCTAssertTrue(cancel.waitForExistence(timeout: 8))
        cancel.tap()
        XCTAssertTrue(retake.waitForExistence(timeout: 6))
        XCTAssertTrue(app.staticTexts["次の一枚で試すこと"].exists)

        retake.tap()
        selectPickerThumbnail(in: app, index: 1)
        XCTAssertTrue(app.buttons["写真Bを差し替える"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["写真Aを差し替える"].exists)
        XCTAssertEqual(intent.value as? String, "Quiet")
        let compare = app.buttons["比べる"]
        XCTAssertTrue(compare.isEnabled)
        compare.tap()
        let result = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH %@", "selected.")).firstMatch
        XCTAssertTrue(result.waitForExistence(timeout: 10))
    }

    func testSelectCompareAndSwap() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        app.buttons["2枚を比べる"].tap()
        let compare = app.buttons["比べる"]
        XCTAssertFalse(compare.isEnabled)
        pickPhoto(in: app, slot: "A", index: 0)
        pickPhoto(in: app, slot: "B", index: 1)
        XCTAssertFalse(compare.isEnabled)
        let intent = app.textFields["shootingIntent"]
        intent.tap()
        intent.typeText("Bright")
        XCTAssertTrue(compare.isEnabled)
        if app.keyboards.firstMatch.exists {
            XCTAssertLessThanOrEqual(compare.frame.maxY, app.keyboards.firstMatch.frame.minY + 1)
        }
        compare.tap()
        let badges = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", "selected."))
        let chosen = badges.firstMatch
        XCTAssertTrue(chosen.waitForExistence(timeout: 10))
        let firstWinner = chosen.identifier
        let resultScreen = XCTAttachment(screenshot: app.screenshot())
        resultScreen.name = "Comparison result"
        resultScreen.lifetime = .keepAlways
        add(resultScreen)
        app.buttons["AとBを入れ替える"].tap()
        XCTAssertFalse(chosen.exists)
        XCTAssertEqual(intent.value as? String, "Bright")
        compare.tap()
        XCTAssertTrue(chosen.waitForExistence(timeout: 10))
        XCTAssertNotEqual(chosen.identifier, firstWinner)
    }

    func testCancellingPickerPreservesIntentAndEmptySlot() {
        let app = XCUIApplication()
        app.launch()
        app.buttons["2枚を比べる"].tap()
        let intent = app.textFields["shootingIntent"]
        intent.tap()
        intent.typeText("Quiet\n")
        app.buttons["写真Aを選ぶ"].tap()
        let cancel = app.buttons["Cancel"].firstMatch
        XCTAssertTrue(cancel.waitForExistence(timeout: 8))
        cancel.tap()
        XCTAssertTrue(app.buttons["写真Aを選ぶ"].waitForExistence(timeout: 6))
        XCTAssertEqual(intent.value as? String, "Quiet")
        XCTAssertFalse(app.buttons["比べる"].isEnabled)
    }

    private func pickPhoto(in app: XCUIApplication, slot: String, index: Int) {
        app.buttons["写真\(slot)を選ぶ"].tap()
        selectPickerThumbnail(in: app, index: index)
        XCTAssertTrue(app.buttons["写真\(slot)を差し替える"].waitForExistence(timeout: 10))
    }

    private func selectPickerThumbnail(in app: XCUIApplication, index: Int) {
        let photo = app.images.matching(identifier: "PXGGridLayout-Info").element(boundBy: index)
        XCTAssertTrue(photo.waitForExistence(timeout: 10), "写真ライブラリにテスト用の写真を2枚用意してください。")
        // PhotosPicker exposes the thumbnail from a remote view without an XCTest hit point.
        let thumbnail = photo.frame
        XCTAssertTrue(app.frame.contains(CGPoint(x: thumbnail.midX, y: thumbnail.midY)))
        app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: thumbnail.midX, dy: thumbnail.midY)).tap()
    }
}
