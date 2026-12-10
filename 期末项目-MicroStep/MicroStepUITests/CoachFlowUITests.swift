import XCTest

final class CoachFlowUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset"]
        app.launch()
        app.activate()
        return app
    }

    func testGenerateAdviceShowsCoachCard() {
        let app = launch()
        let generate = app.buttons["generate-advice"]
        XCTAssertTrue(generate.waitForExistence(timeout: 20), "首页未加载")
        generate.tap()

        XCTAssertTrue(app.staticTexts["advice-title"].waitForExistence(timeout: 20), "没有出现建议标题")
        XCTAssertTrue(app.staticTexts["advice-why"].exists, "建议缺少依据说明")
        XCTAssertTrue(app.buttons["speak-advice"].exists, "缺少语音播报入口")
        XCTAssertTrue(app.buttons["complete-advice"].exists, "缺少完成按钮")
    }

    func testCompletingAdviceShowsCelebration() {
        let app = launch()
        let generate = app.buttons["generate-advice"]
        XCTAssertTrue(generate.waitForExistence(timeout: 20))
        generate.tap()
        XCTAssertTrue(app.staticTexts["advice-title"].waitForExistence(timeout: 20))

        app.buttons["complete-advice"].tap()
        XCTAssertTrue(app.staticTexts["恭喜完成今日任务"].waitForExistence(timeout: 5), "完成后没有庆祝浮层")

        // 自动消失后再点一次（完成 → 待完成），不应再弹
        XCTAssertTrue(app.staticTexts["恭喜完成今日任务"].waitForNonExistence(timeout: 5))
        app.buttons["complete-advice"].tap()
        XCTAssertFalse(app.staticTexts["恭喜完成今日任务"].waitForExistence(timeout: 2), "取消完成时不应弹出")
    }

    func testSpeakButtonTogglesStopState() {
        let app = launch()
        let generate = app.buttons["generate-advice"]
        XCTAssertTrue(generate.waitForExistence(timeout: 20))
        generate.tap()
        XCTAssertTrue(app.staticTexts["advice-title"].waitForExistence(timeout: 20))

        app.buttons["speak-advice"].tap()
        let speaking = NSPredicate(format: "label CONTAINS '停止播报'")
        XCTAssertEqual(
            XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: speaking, object: app.buttons["speak-advice"])], timeout: 5),
            .completed,
            "开始播报后按钮没有变成停止"
        )
        app.buttons["speak-advice"].tap()
        let stopped = NSPredicate(format: "label CONTAINS '听教练说'")
        XCTAssertEqual(
            XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: stopped, object: app.buttons["speak-advice"])], timeout: 5),
            .completed,
            "点击停止后按钮没有复位"
        )
    }

    func testSwitchingPersonaChangesAdvice() {
        let app = launch()
        app.tabBars.buttons["我的"].tap()
        let balanced = app.buttons["persona-balanced"]
        XCTAssertTrue(balanced.waitForExistence(timeout: 10))
        balanced.tap()

        app.tabBars.buttons["今日"].tap()
        let generate = app.buttons["generate-advice"]
        XCTAssertTrue(generate.waitForExistence(timeout: 10))
        generate.tap()

        let title = app.staticTexts["advice-title"]
        XCTAssertTrue(title.waitForExistence(timeout: 20))
        XCTAssertTrue(title.label.contains("状态不错"), "规律作息案例应得到「维持」类建议，实际：\(title.label)")
    }

    func testWeeklyReportRendersRadarAndPoster() {
        let app = launch()
        app.tabBars.buttons["周报"].tap()
        XCTAssertTrue(app.staticTexts["五维状态"].waitForExistence(timeout: 20), "雷达卡片没有出现")
        XCTAssertTrue(app.staticTexts["最近 7 天睡眠"].exists)
        for _ in 0..<4 where !app.buttons["make-poster"].isHittable {
            app.swipeUp()
        }
        let make = app.buttons["make-poster"]
        XCTAssertTrue(make.waitForExistence(timeout: 10))
        make.tap()
        XCTAssertTrue(app.buttons["share-poster"].waitForExistence(timeout: 30), "海报没有生成")
        XCTAssertTrue(app.buttons["regenerate-poster"].exists, "缺少重新生成入口")

        app.buttons["poster-thumbnail"].tap()
        XCTAssertTrue(app.buttons["close-poster-preview"].waitForExistence(timeout: 10), "海报没有放大预览")
        app.buttons["close-poster-preview"].tap()
    }

    func testHistorySheetAndDeveloperMode() {
        let app = launch()

        let badge = app.buttons["streak-badge"]
        XCTAssertTrue(badge.waitForExistence(timeout: 20), "缺少天数入口")
        badge.tap()
        XCTAssertTrue(app.navigationBars["往日记录"].waitForExistence(timeout: 10), "没有打开往日记录")
        XCTAssertTrue(app.staticTexts["最近 20 天"].exists)
        app.buttons["history-close"].tap()

        app.tabBars.buttons["我的"].tap()
        let toggle = app.buttons["developer-mode-toggle"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 10), "缺少开发者模式开关")
        for _ in 0..<4 where !toggle.isHittable {
            app.swipeUp()
        }
        toggle.tap()
        app.tabBars.buttons["今日"].tap()
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "after-dev-toggle"
        shot.lifetime = .keepAlways
        add(shot)

        let back = app.buttons["day-back"]
        XCTAssertTrue(back.waitForExistence(timeout: 10), "开启开发者模式后没有日期控件")
        back.tap()
        XCTAssertTrue(app.buttons["day-forward"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["day-reset"].exists, "日期偏移后应能回到今天")
    }

    func testDeveloperModeAllowsUndoCompletion() {
        let app = launch()

        app.tabBars.buttons["我的"].tap()
        let toggle = app.buttons["developer-mode-toggle"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 10))
        for _ in 0..<4 where !toggle.isHittable { app.swipeUp() }
        toggle.tap()
        app.tabBars.buttons["今日"].tap()

        let generate = app.buttons["generate-advice"]
        XCTAssertTrue(generate.waitForExistence(timeout: 20))
        generate.tap()
        XCTAssertTrue(app.staticTexts["advice-title"].waitForExistence(timeout: 20))

        let complete = app.buttons["complete-advice"]
        complete.tap()
        XCTAssertTrue(app.staticTexts["恭喜完成今日任务"].waitForExistence(timeout: 5))
        _ = app.staticTexts["恭喜完成今日任务"].waitForNonExistence(timeout: 6)

        XCTAssertEqual(complete.label, "取消打卡", "开发者模式下应能取消打卡")
        complete.tap()
        let undone = NSPredicate(format: "label CONTAINS '我完成了'")
        XCTAssertEqual(
            XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: undone, object: complete)], timeout: 5),
            .completed,
            "取消打卡后没有回到待完成"
        )
    }

    func testDeveloperModeShowsStoredAdviceAfterDateSwitch() {
        let app = launch()
        app.tabBars.buttons["我的"].tap()
        let toggle = app.buttons["developer-mode-toggle"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 10))
        for _ in 0..<4 where !toggle.isHittable { app.swipeUp() }
        toggle.tap()
        app.tabBars.buttons["今日"].tap()
        let back = app.buttons["day-back"]
        XCTAssertTrue(back.waitForExistence(timeout: 10))
        back.tap()
        XCTAssertTrue(app.staticTexts["advice-title"].waitForExistence(timeout: 5), "切换日期后没有显示已有建议")
    }
}