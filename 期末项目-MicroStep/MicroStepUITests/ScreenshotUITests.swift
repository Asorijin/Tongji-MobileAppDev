import XCTest

/// 走一遍演示路径并留存截图，作为作业文档的界面证据。
final class ScreenshotUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = true
    }

    func testCaptureDemoScreens() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestReset"]
        app.launch()
        app.activate()

        XCTAssertTrue(app.buttons["generate-advice"].waitForExistence(timeout: 20))
        attach("01-today", app.screenshot())

        app.buttons["generate-advice"].tap()
        XCTAssertTrue(app.staticTexts["advice-title"].waitForExistence(timeout: 20))
        sleep(1)
        attach("02-advice", app.screenshot())

        app.buttons["complete-advice"].tap()
        if app.staticTexts["恭喜完成今日任务"].waitForExistence(timeout: 5) {
            attach("06-celebration", app.screenshot())
        }
        sleep(3)

        app.tabBars.buttons["周报"].tap()
        XCTAssertTrue(app.staticTexts["五维状态"].waitForExistence(timeout: 20))
        sleep(1)
        attach("03-weekly", app.screenshot())

        for _ in 0..<4 where !app.buttons["make-poster"].isHittable {
            app.swipeUp()
        }
        let make = app.buttons["make-poster"]
        XCTAssertTrue(make.waitForExistence(timeout: 5), "海报入口没有出现")
        make.tap()
        XCTAssertTrue(app.buttons["share-poster"].waitForExistence(timeout: 30), "海报没有生成")
        sleep(1)
        attach("04-poster", app.screenshot())

        app.tabBars.buttons["我的"].tap()
        XCTAssertTrue(app.staticTexts["用户演示案例"].waitForExistence(timeout: 10), "没有切换到我的页面")
        sleep(1)
        attach("05-profile", app.screenshot())
    }

    private func attach(_ name: String, _ shot: XCUIScreenshot) {
        let attachment = XCTAttachment(screenshot: shot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
