import XCTest
#if canImport(UIKit)
import UIKit
#endif

/// T20：取消、返回、权限拒绝、无法识别、字段为空等异常路径。
/// 这类用例需要在 iOS 模拟器上渲染真实界面，Windows 下编译为空。
final class ExceptionPathUITests: XCTestCase {
    #if canImport(UIKit)
    /// UI 测试进程同样运行在模拟器沙盒中，`#filePath` 是宿主机上的源码路径，
    /// 因此可以直接从仓库目录读取测试图像（仅测试进程使用，App 自身不访问该路径）。
    private func fixtureData(_ id: String, variant: String = "flat") -> Data? {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()   // CamCardCloneUITests
            .deletingLastPathComponent()   // 仓库根目录
        let url = root.appendingPathComponent("docs/test-cards/images/\(id)_\(variant).png")
        return try? Data(contentsOf: url)
    }

    private func launch(_ arguments: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-resetStore"] + arguments
        app.launch()
        return app
    }

    private func waitForList(_ app: XCUIApplication) {
        XCTAssertTrue(app.navigationBars["名片夹"].waitForExistence(timeout: 20), "App 未启动到名片夹")
    }

    /// 新的扫描流程在 OCR 前多一步「边界确认页」：等检测完成并点「确认」。
    private func confirmBoundary(
        _ app: XCUIApplication,
        timeout: TimeInterval = 40,
        evidenceName: String? = nil
    ) {
        let confirm = app.buttons["scan-confirm-crop"]
        XCTAssertTrue(confirm.waitForExistence(timeout: timeout), "应进入边界确认页")
        if let evidenceName { UIEvidence.capture(app, evidenceName) }
        confirm.tap()
    }

    /// 确认页顶部是卡面与「识别原文」，字段可能位于首屏之下；必要时向下滚动。
    private func fieldName(_ app: XCUIApplication) -> XCUIElement {
        let field = app.textFields["field-name"]
        if field.waitForExistence(timeout: 15) { return field }
        for _ in 0..<5 {
            app.swipeUp()
            if field.waitForExistence(timeout: 3) { return field }
        }
        return field
    }

    override func setUp() {
        continueAfterFailure = false
    }

    /// 空白卡片（C41）→ 校正成功但 OCR 无文本 → 显示错误 → "手动录入"进入空白表单
    /// → 空字段不可保存 → 取消后返回空名片夹（T20）。
    func testUnrecognizableImageOffersManualFallback() {
        let app = launch(["-scanFixture", "C41"])
        waitForList(app)
        app.buttons["empty-state-scan"].firstMatch.tap()
        confirmBoundary(app)

        // 识别可能成功也可能失败（取决于 Vision 对空白卡片的判定），两条路径都必须符合规格。
        let manual = app.buttons["scan-manual-fallback"]
        if manual.waitForExistence(timeout: 30) {
            manual.tap()
        }
        // CardEditView 用 HStack 自主排版（避免 iOS 16 LabeledContent 合并无障碍元素）。
        let nameField = fieldName(app)
        XCTAssertTrue(nameField.exists, "应进入确认/手动录入表单")

        // 空白卡片不允许"编造"任何字段，因此空表单不可保存。
        XCTAssertEqual(nameField.value as? String, "姓名", "空白卡片不应产生姓名")
        XCTAssertFalse(app.buttons["edit-save"].isEnabled, "空表单不允许保存")
        app.buttons["edit-cancel"].tap()
        XCTAssertTrue(app.staticTexts["empty-state-title"].waitForExistence(timeout: 10),
                      "取消后回到空名片夹（T20：取消不产生数据）")
    }

    /// 相机权限被拒绝：扫描页给出说明 + 替代入口，取消后返回名片夹。
    func testCameraPermissionDeniedShowsGuidance() {
        let app = launch(["-cameraAuthorization", "denied"])
        waitForList(app)
        app.buttons["empty-state-scan"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["camera-permission-denied"].waitForExistence(timeout: 10))
        UIEvidence.capture(app, "S07-camera-permission-denied")
        XCTAssertFalse(app.buttons["scanner-camera"].exists, "权限拒绝时不显示拍照按钮")
        XCTAssertTrue(app.buttons["scanner-library"].exists, "仍可通过照片库导入")
        app.buttons["scanner-cancel"].tap()
        XCTAssertTrue(app.staticTexts["empty-state-title"].waitForExistence(timeout: 10))
    }

    /// 用户取消保存：识别卡片后取消，名片夹保持空状态且不写入任何数据（T20）。
    /// C40 把姓名放在侧栏、字段位于右列，是本数据集中阅读顺序最复杂的版式之一，
    /// 用来验证「识别成功 → 进入确认表单 → 取消不落库」。
    func testCancellingAfterRecognitionLeavesNoCard() {
        let app = launch(["-scanFixture", "C40"])
        waitForList(app)
        app.buttons["empty-state-scan"].firstMatch.tap()
        confirmBoundary(app)
        XCTAssertTrue(fieldName(app).exists,
                      "合成名片应完成 OCR 并进入确认表单")
        app.buttons["edit-cancel"].tap()
        XCTAssertTrue(app.staticTexts["empty-state-title"].waitForExistence(timeout: 10))
    }

    /// 识别 → 边界确认 → 确认表单 → 保存 → **直接进入名片详情**（T12 的端到端路径，
    /// 审核反馈 A-5 / B #4）。C01 是本数据集字段最完整的样例；Vision 对它的识别能力由
    /// `OCRServiceTests` 同时验证，本用例关注「识别结果能一路落到存档并进入详情」。
    func testSaveAfterRecognitionAddsCard() {
        let app = launch(["-scanFixture", "C01"])
        waitForList(app)
        app.buttons["empty-state-scan"].firstMatch.tap()
        confirmBoundary(app, evidenceName: "S09-boundary-confirm")
        let nameField = fieldName(app)
        XCTAssertTrue(nameField.exists,
                      "合成名片应完成 OCR 并进入确认表单。Debug：\(app.debugDescription)")
        XCTAssertEqual(nameField.value as? String, "朱宏明", "C01 的姓名应被识别并预填到确认表单")
        // 确认页顶部提供卡面与 OCR 高亮（审核反馈 A-4 / B #2）。
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "edit-card-image").firstMatch.exists,
                      "确认页应显示卡面")
        XCTAssertTrue(app.staticTexts["ocr-highlight-count"].exists, "确认页应显示 OCR 高亮")
        UIEvidence.capture(app, "S05-confirm-form-c01")
        app.buttons["edit-save"].tap()

        XCTAssertTrue(app.navigationBars["名片详情"].waitForExistence(timeout: 15),
                      "保存后应直接进入名片详情")
        let detailName = app.descendants(matching: .any).matching(identifier: "detail-name").firstMatch
        XCTAssertEqual(detailName.label, "朱宏明", "详情页应显示保存后的姓名")
        // 原图区块位于详情页顶部（姓名头图之后），无需滚动即应存在。
        XCTAssertTrue(
            app.descendants(matching: .any).matching(identifier: "detail-original-image").firstMatch
                .waitForExistence(timeout: 5),
            "详情页应显示名片原图。Debug：\(app.debugDescription)"
        )
        UIEvidence.capture(app, "S06-after-save-detail")

        app.navigationBars["名片详情"].buttons.firstMatch.tap()
        XCTAssertTrue(app.navigationBars["名片夹"].waitForExistence(timeout: 10))
        let row = app.descendants(matching: .any).matching(identifier: "card-row-朱宏明").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), "保存后新名片应出现在列表")
    }

    /// 审核报告 B #1：照片库入口必须弹出系统照片选择器，而不是空白页。
    func testPhotoLibraryImportPresentsPicker() {
        let app = launch([])
        waitForList(app)
        app.buttons["empty-state-scan"].firstMatch.tap()
        let library = app.buttons["scanner-library"]
        XCTAssertTrue(library.waitForExistence(timeout: 10))
        library.tap()

        // PHPicker 是系统提供的模态界面；中文环境下标题为「照片」。
        let photosBar = app.navigationBars["照片"]
        let photosBarEn = app.navigationBars["Photos"]
        let appeared = photosBar.waitForExistence(timeout: 15) || photosBarEn.exists
        XCTAssertTrue(appeared, "点击照片库导入后应出现系统照片选择器。Debug 描述：\(app.debugDescription)")
        UIEvidence.capture(app, "S08-photo-picker")

        // 关闭选择器（系统「取消」位于照片选择器的导航栏），确认回到扫描选择页。
        let cancel = app.navigationBars["照片"].buttons["取消"]
        if cancel.exists {
            cancel.tap()
        } else if app.navigationBars["Photos"].buttons["Cancel"].exists {
            app.navigationBars["Photos"].buttons["Cancel"].tap()
        }
        XCTAssertTrue(app.buttons["scanner-library"].waitForExistence(timeout: 10))
    }

    /// 校正测试数据本身的可用性：本地图像必须能解码（防止 fixture 损坏而不自知）。
    func testFixtureImagesAreDecodable() {
        for variant in ["flat", "tilt", "rotate", "shadow"] {
            let data = fixtureData("C01", variant: variant)
            XCTAssertNotNil(data, "缺少 C01_\(variant).png")
            XCTAssertNotNil(data.flatMap { UIImage(data: $0) }, "C01_\(variant).png 无法解码")
        }
        XCTAssertNotNil(fixtureData("C41"), "缺少空白异常卡片 C41")
    }
    #endif
}
