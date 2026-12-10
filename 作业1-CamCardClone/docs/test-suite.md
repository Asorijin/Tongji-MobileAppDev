# Reference Test Suite（T01–T20）

> 依据作业 §17：T01–T20 共 20 个场景。「确定性的 20 个 Reference Test Scenarios 必须 100% 通过」。
> 本文件把每个场景映射到**具体测试用例**，并如实标注无法在模拟器上自动化的部分（人工验证清单）。
> 逐场景的验收结论（运行链接、耗时、六个一致性维度、人工项状态）汇总在
> [acceptance-report.md](acceptance-report.md)。
> 代码位置：`CamCardCloneTests/`（单元测试）、`CamCardDataTests/`（数据层）、`CamCardCloneUITests/`（UI 测试）。

---

## 1. 验收状态总览

| 层 | 运行环境 | 用例数 | 状态 |
| --- | --- | --- | --- |
| 解析器单元测试（`FieldParserTests`） | 任意（Windows `swift test` / iOS 模拟器） | 35 | ✅ 2026-12-10 iOS 模拟器 35/35（Week 7 返修新增 9 例） |
| 数据集字段准确率（`FixtureParserTests`） | 任意 | 3 | ✅ 2026-12-10 iOS 模拟器 3/3 |
| vCard 导出（`VCardExporterTests`） | 任意 | 6 | ✅ 2026-12-10 iOS 模拟器 6/6 |
| 数据层（`CardStoreTests`） | 任意 / iOS 模拟器 | 14 | ✅ 2026-12-10 iOS 模拟器 14/14（Week 7 新增搜索与旧存档用例） |
| 扫描关闭规则（`ScannerDismissalTests`） | 任意 | 4 | ✅ 2026-12-10 iOS 模拟器 4/4 |
| OCR / 区域检测（`OCRServiceTests`、`ImageCorrectionTests`） | 仅 iOS 模拟器（Vision / UIKit） | 8（4 + 4） | ✅ 2026-12-10 iOS 模拟器 8/8（新增 detect 与「确认四角后 OCR」用例） |
| OCR 端到端准确率（`VisionAccuracyTests`，B 层） | 仅 iOS 模拟器（Vision） | 1（40 张 × 11 字段） | ✅ 2026-12-10 iOS 27.2 实测：40/40 张完成识别，虚构 0，字段级 415/440 = 94.3%；**同机未修改 HEAD 基线 414/440 = 94.1%**。旧 CI（iOS 18.5）为 429/440 = 97.5%，环境不同，不直接对比 |
| UI 路径（`ExceptionPathUITests` + `CardListUITests`） | 仅 iOS 模拟器 | 6 + 10 | ✅ 2026-12-10 iOS 27.2 模拟器 16/16（名片夹 10/10、异常路径 6/6） |

本地 Windows 结果（2026-11-01）：`swift test` **51/51 通过**（领域 39 + 数据 12）；
领域 39 = `FieldParserTests` 26 + `FixtureParserTests` 3 + `VCardExporterTests` 6 + `ScannerDismissalTests` 4。
2026-11-01 稍早的基线为 48/48（当时 `FieldParserTests` 为 23 例），2026-10-31 为 44/44。
**Week 7 返修后的 Windows `swift test` 未在本机重跑**（本机为 macOS）；新增的
`FieldParserTests` / `CardStoreTests` 用例不依赖 UIKit，可在 Windows 复用，但这里不写未跑过的结论。
模拟器与 CI 结果以真实运行记录为准，本文件只引用真实运行结果。

### 1.1 Week 7 返修新增 / 变更用例（2026-12-10）

| 审核意见 | 新增或变更用例 | 结果 |
| --- | --- | --- |
| B #1 照片库空白页 | `ExceptionPathUITests.testPhotoLibraryImportPresentsPicker`（断言系统「照片」选择器出现） | ✅ |
| A-3 / B #2 / C F1–F3 边界确认与切边 | `ImageCorrectionTests.testDetectReturnsQuadWithoutWarping`；扫描 UI 用例统一先点 `scan-confirm-crop` | ✅ |
| A-4 / B #2 / C F1 卡面与 OCR 高亮 | `testSaveAfterRecognitionAddsCard` 断言 `edit-card-image`、`ocr-highlight-count` | ✅ |
| C F4 详情原图与识别原文 | 同上断言 `detail-original-image`；详情页新增 `detail-raw-ocr-text`（折叠） | ✅ |
| A-1 / B #3 标签拼写、邮箱 o/0、TLD | `FieldParserTests`：`testFuzzyEnglishAddressLabelIsRecognized`、`testFuzzyLabelDoesNotMatchUnrelatedLongWord`、`testEmailLocalPartOConfusableIsCorrected`、`testEmailLocalPartConfusableDoesNotCorruptRealWords`、`testEmailDomainLabelIsCorrected`、`testWebsiteDomainLabelIsCorrected`、`testDomainCorrectionLeavesUnknownDomainUntouched` | ✅ |
| A-2 号码重排 / 末四位搜索 | `FieldParserTests.testPlusOneNumberUsesKnownCountryCode`、`testOtherKnownCountryCodeKeepsCode`；`CardStoreTests.testSearchNormalizesPhoneDigits` | ✅ |
| A-5 / B #4 保存后进入详情 | `testSaveAfterRecognitionAddsCard` 改为断言 `名片详情` 与 `detail-name`，保存提示 `save-success-banner` | ✅ |
| C F5 空标签筛选 | `CardListUITests.testEmptyTagFilterCanBeCleared` | ✅ |
| A 其他观察：VCF NOTE | `VCardExporterTests.testRawOCRTextIsNotExportedAsNoteWhenNotesAreEmpty` | ✅ |
| 旧存档兼容（`quad` 可选键） | `CardStoreTests.testLegacyStoreWithoutQuadStillLoads` | ✅ |

全量：`CamCardCloneTests` 57 + `CamCardDataTests` 14 + `CamCardCloneUITests` 16 = **87/87**；
命令与日志见 `docs/ai-collaboration-log.md` §2.27。

CI 运行 2（[41229690851](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41229690851)，commit `96ab470`）的真实结果：

- `static` ✅；`build-for-testing` ✅；
- XCTest：`CamCardCloneTests` 42/42（含 OCR/校正 6 例）、`CamCardDataTests` 12/12 ✅；
- XCUITest：`ExceptionPathUITests` 4/4 ✅；`CardListUITests` 3/8 —— 5 个失败全部发生在
  点击详情页工具栏菜单时（XCUITest AX scroll-to-visible 报 `kAXErrorCannotComplete`），
  不是被测功能失败；测试已改用坐标点击绕开（`docs/ai-collaboration-log.md` §2.11），等待重跑；
- 该提交不含 B 层 CI 步骤，准确率工件未生成。

CI 运行 5（[41232174313](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41232174313)，commit `016e0e8`，2026-10-31T19:01:05Z–19:09:24Z）的真实结果：

- `static` ✅（全部步骤：checkout、setup-python、PyYAML、YAML 校验、actionlint、数据集校验、py_compile 预检）；
- `build-for-testing` ✅；
- XCTest：`CamCardCloneTests` 42/42 ✅、`CamCardDataTests` 12/12 ✅；
- XCUITest：`ExceptionPathUITests` 5/5 ✅（含 `testSaveAfterRecognitionAddsCard`；该套件 5 例合计 64.233 s）；
  `CardListUITests` 5/8（201.457 s）——通过：`testFirstLaunchShowsEmptyState`（4.733 s）、
  `testDetailShowsAllSavedFields`（12.110 s）、`testSearchByNameCompanyAndPhone`（19.888 s）、
  `testDeleteFromDetailRemovesCard`（83.092 s）、`testExportOpensShareSheet`（13.220 s）；
  失败为 `testEditNameUpdatesListAndDetail`（25.639 s）、
  `testEditsSurviveRelaunch`（22.710 s）、`testTagCreateFilterAndDelete`（20.065 s）；
- B 层：`VisionAccuracyTests` ✅（31.049 s，40/40 张完成识别，虚构字段 0，字段级 427/440 = 97.0%）；
  `ocr-accuracy-report` 工件已生成并上传；
- 结论：该轮在 `运行测试（test-without-building）` 步骤判定为失败（XCTest 断言失败导致步骤失败），
  其余步骤均成功。3 个 UI 失败的根因与修复见 `docs/ai-collaboration-log.md` §2.14；
  B 层数字与错误归因见 `docs/ocr-accuracy.md` §5.2–§5.3。

CI 运行 6（[41234214941](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41234214941)，commit `08c1730`，2026-10-31T19:26:17Z–19:46:33Z）的真实结果：

- `static` ✅（全部步骤：checkout、setup-python、PyYAML、YAML 校验、actionlint、数据集校验、py_compile 预检）；
- `build-for-testing` ✅；
- XCTest：`CamCardCloneTests` 45/45 ✅（`FieldParserTests` 26 例，含运行 5 修复新增的 3 例粘连标签）、
  `CamCardDataTests` 12/12 ✅；
- XCUITest：`ExceptionPathUITests` 5/5 ✅（53.508 s）；`CardListUITests` 6/8（399.827 s）——
  通过：`testFirstLaunchShowsEmptyState`（7.407 s）、`testDetailShowsAllSavedFields`（13.570 s）、
  `testSearchByNameCompanyAndPhone`（28.064 s）、`testTagCreateFilterAndDelete`（89.438 s，
  §2.14 的滚动修复生效）、`testDeleteFromDetailRemovesCard`（35.587 s）、
  `testExportOpensShareSheet`（23.845 s）；
  失败为 `testEditNameUpdatesListAndDetail`（99.747 s）、`testEditsSurviveRelaunch`（102.165 s）：
  日志显示两次 1 s 长按拖拽后，`typeText` 前的「等待 App 空闲」拖到 60 s 超时才继续，
  只键入了部分字符——输入方式已在 §2.16 替换，待运行 7 验证；
- B 层：`VisionAccuracyTests` ✅（42.633 s，40/40 张完成识别，虚构 0，字段级 429/440 = 97.5%，
  整卡全对 31/40 = 77.5%）；`ocr-accuracy-report` 工件已生成并上传；
- 结论：该轮仍判定失败，失败点全部在 UI 测试的输入辅助函数；被测功能与解析器改动均按预期工作。

CI 运行 7（[41279949458](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41279949458)，commit `c499448`，2026-11-01T06:13:31Z–06:26:39Z，结论 **success**）的真实结果：

- `static` ✅（全部步骤：checkout、setup-python、PyYAML、YAML 校验、actionlint、数据集校验、py_compile 预检）；
- `build-for-testing` ✅、`test-without-building` ✅（首次全绿）；
- XCTest：`CamCardCloneTests` 45/45 ✅（`FieldParserTests` 26、`FixtureParserTests` 3、
  `ImageCorrectionTests` 3、`OCRServiceTests` 3、`ScannerDismissalTests` 4、`VCardExporterTests` 6）、
  `CamCardDataTests` 12/12 ✅；
- XCUITest：`ExceptionPathUITests` 5/5 ✅（44.047 s）；`CardListUITests` 8/8 ✅（208.802 s，合计 208.811 s）——
  `testFirstLaunchShowsEmptyState`（6.750 s）、`testDetailShowsAllSavedFields`（33.538 s）、
  `testEditNameUpdatesListAndDetail`（28.750 s，§2.16 的输入方式替换生效）、
  `testEditsSurviveRelaunch`（24.658 s，同样生效）、`testSearchByNameCompanyAndPhone`（24.594 s）、
  `testTagCreateFilterAndDelete`（47.843 s）、`testDeleteFromDetailRemovesCard`（27.384 s）、
  `testExportOpensShareSheet`（15.286 s）；
  `ExceptionPathUITests` 逐例：`testCameraPermissionDeniedShowsGuidance`（9.755 s）、
  `testCancellingAfterRecognitionLeavesNoCard`（10.227 s）、`testFixtureImagesAreDecodable`（0.109 s）、
  `testSaveAfterRecognitionAddsCard`（13.292 s）、`testUnrecognizableImageOffersManualFallback`（10.665 s）；
  UI 总计 13 例、252.850 s；
- B 层：`VisionAccuracyTests` ✅（51.344 s，40/40 张完成识别，虚构 0，字段级 429/440 = 97.5%，
  召回 237/248 = 95.6%，整卡全对 31/40 = 77.5%，与运行 6 逐卡结果完全一致）；
- UI 截图：`导出 UI 截图（Week 6 截图对比）` 步骤日志 `PNG 数量：       7`，
  工件 `ui-screenshots`（467 225 B）已上传；7 张截图与规格的逐项对比见
  [docs/ui-screenshot-comparison.md](ui-screenshot-comparison.md)；
- 结论：T01–T20 中可自动化的部分在运行 7 全部真实通过；人工清单（§3）未执行，仍为待填写。

CI 运行 8（[41281795449](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41281795449)，commit `e28da4b`，2026-11-01T06:40:48Z 起，结论 **success**）的真实结果
（§2.17「UI 截图对比」与截图入库批次的独立回归）：

- `static` ✅（全部步骤：checkout、setup-python、PyYAML、YAML 校验、actionlint、数据集校验、py_compile 预检；06:40:52Z–06:41:01Z）；
- `build-for-testing` ✅（06:41:35Z–06:42:09Z）、`运行测试（test-without-building）` ✅（06:42:09Z–06:52:29Z）；
- XCTest：`CamCardCloneTests` 45/45 ✅、`CamCardDataTests` 12/12 ✅；
- XCUITest 13/13 ✅（288.092 s）：`CardListUITests` 8/8（238.531 s）——
  `testDeleteFromDetailRemovesCard`（25.495 s）、`testDetailShowsAllSavedFields`（13.806 s）、
  `testEditNameUpdatesListAndDetail`（20.570 s）、`testEditsSurviveRelaunch`（20.044 s）、
  `testExportOpensShareSheet`（14.397 s）、`testFirstLaunchShowsEmptyState`（7.716 s）、
  `testSearchByNameCompanyAndPhone`（24.307 s）、`testTagCreateFilterAndDelete`（112.195 s）；
  `ExceptionPathUITests` 5/5（49.561 s）：`testCameraPermissionDeniedShowsGuidance`（12.106 s）、
  `testCancellingAfterRecognitionLeavesNoCard`（11.267 s）、`testFixtureImagesAreDecodable`（0.113 s）、
  `testSaveAfterRecognitionAddsCard`（14.586 s）、`testUnrecognizableImageOffersManualFallback`（11.490 s）；
  逐例耗时与运行 7 不同属模拟器运行波动（Tag 112.195 s 对 47.843 s），不是代码回归；
- B 层：`VisionAccuracyTests` ✅（39.442 s；B 层步骤 06:52:29Z–06:54:33Z）：40/40 张完成识别，
  虚构 0、错位 0、可选字段误补 0；字段级 429/440 = 97.5%、召回 237/248 = 95.6%、
  缺失精度 192/192、整卡全对 31/40 = 77.5%；与运行 7 的 `ocr-accuracy-report` **逐字节相同**
  （仅生成时间行 / `generatedAt` 不同）；
- UI 截图：`导出 UI 截图` ✅，日志 `PNG 数量：       7`，步骤内置的结构校验逐张打印
  `[通过] S01`–`[通过] S07`（均为 750×1334、来源用例与清单一致），最后输出
  「UI 截图齐全：7 张，来源用例与尺寸符合 docs/ui-screenshot-comparison.md 清单。」；
  `上传 UI 截图` ✅，工件 `ui-screenshots`（467 054 B，保留至 2026-12-01）；
  本地再以 `scripts/verify_ui_screenshots.py .tools/ci/run8/ui-screenshots` 复核 exit 0；
  `ocr-accuracy-report` 工件 13 482 B；
- 失败工件步骤（`if: failure()`）跳过，属预期；
- 结论：Week 6 文档批次未动摇任何真实运行结果；确定性层 57 + 13 例与运行 7 一致全部通过，
  概率性层逐字节复现。

CI 运行 9（[41283224211](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41283224211)，commit `e24f864`，2026-11-01T07:03:15Z–07:10:35Z，结论 **success**）的真实结果
（Week 6 文档批次 §2.18 的独立回归：T01–T20 验收报告与 SDD 归档）：

- `static` ✅（07:03:17Z–07:03:24Z；API 同运行 8 记为 **11 条步骤记录**：Set up job、checkout、setup-python、
  安装 PyYAML、校验 workflow YAML、actionlint、数据集校验、py_compile、Post setup-python、Post checkout、
  Complete job=17 号；日志中「17 个步骤」是 Complete job 的步骤序号，不是步骤总数）；
- `build-for-testing` ✅（07:03:48Z–07:04:05Z）、`运行测试（test-without-building）` ✅（07:04:05Z–07:08:52Z）；
- XCTest：`CamCardCloneTests` 45/45 ✅（"Executed 45 tests, with 0 failures … 5.033 s"：`FieldParserTests` 26、
  `FixtureParserTests` 3、`ImageCorrectionTests` 3、`OCRServiceTests` 3、`ScannerDismissalTests` 4、
  `VCardExporterTests` 6）、`CamCardDataTests` 12/12 ✅（0.038 s）；日志内 71 个不同用例名、0 失败；
- XCUITest 13/13 ✅（204.497 s）：`CardListUITests` 8/8（164.348 s）——`testDeleteFromDetailRemovesCard`（25.325 s）、
  `testDetailShowsAllSavedFields`（13.470 s）、`testEditNameUpdatesListAndDetail`（21.424 s）、
  `testEditsSurviveRelaunch`（21.192 s）、`testExportOpensShareSheet`（12.789 s）、
  `testFirstLaunchShowsEmptyState`（4.886 s）、`testSearchByNameCompanyAndPhone`（21.752 s）、
  `testTagCreateFilterAndDelete`（43.509 s）；`ExceptionPathUITests` 5/5（40.149 s）：
  `testCameraPermissionDeniedShowsGuidance`（8.521 s）、`testCancellingAfterRecognitionLeavesNoCard`（9.263 s）、
  `testFixtureImagesAreDecodable`（0.067 s）、`testSaveAfterRecognitionAddsCard`（12.011 s）、
  `testUnrecognizableImageOffersManualFallback`（10.288 s）；逐例波动同运行 8，属模拟器运行波动；
- B 层：`VisionAccuracyTests` ✅（30.892 s，B 层步骤 07:08:52Z–07:10:24Z）：40/40 张完成识别，虚构 0、
  错位 0、可选字段误补 0；字段级 429/440 = 97.5%、召回 237/248 = 95.6%、缺失精度 192/192、
  整卡全对 31/40 = 77.5%；`ocr-accuracy-report.json`（152 940 B）与运行 7 的差异**只有** `generatedAt`
  （06:26:19Z → 07:10:20Z），运行 6→7→8→9 四轮逐卡结果完全相同；
- UI 截图：`导出 UI 截图` ✅（07:10:26Z–07:10:28Z），日志 `PNG 数量：       7` 且逐张 `[通过] S01`–`[通过] S07`；
  `上传 UI 截图` ✅，工件 `ui-screenshots`（480 239 B，保留至 2026-12-01）；`上传准确率报告` ✅
  （工件 `ocr-accuracy-report`，13 482 B）；失败工件步骤（`if: failure()`）跳过，属预期；
- 与运行 8 的逐像素对比：S01、S02、S04、S06、S07 的差异只在状态栏时间区（582–1 111 px），
  S03 为状态栏时间 + 搜索框光标（1 256 px，行列范围 11–113 行）；
  **S05 因表单整体下垂约 5 px 相差 104 237 px（10.4185%）**，内容一致，属界面记录的模拟器排版抖动
  （`docs/ui-screenshot-comparison.md` §7.2）；
- 结论：确定性层 57 + 13 例与运行 7、8 一致全部通过，概率性层逐字节复现；本轮为纯文档增量，
  唯一变化的运行时行为是 S05 的模拟器排版抖动。

CI 运行 10（[41284584464](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41284584464)，commit `05c20f1`，2026-11-01T07:23:18Z–07:33:41Z，结论 **success**）的真实结果
（§2.19 文档更正批次——步骤口径、复核提示与运行 9 截图差异记录——的独立回归）：

- `static` ✅（07:23:20Z–07:23:27Z；API 同为 **11 条步骤记录**，逐步时间：Set up job 07:23:21–22、checkout 22–23、
  setup-python 23、安装 PyYAML 23–24、校验 workflow YAML 24、actionlint 24–25、数据集校验 25、py_compile 25、
  Post setup-python 25、Post checkout 25、Complete job=17 号 25）；
- `build-for-testing` ✅（07:23:58Z–07:24:21Z；此前 07:23:33Z–07:23:57Z「准备模拟器」24 s，
  XcodeGen 2.46.0 走缓存命中、安装步骤 skipped，07:23:58Z 生成工程）、
  `运行测试（test-without-building）` ✅（07:24:21Z–07:31:34Z）；
- XCTest：`CamCardCloneTests` 45/45 ✅（"Executed 45 tests, with 0 failures … 3.867 s"，子套件 26 + 3 + 3 + 3 + 4 + 6）、
  `CamCardDataTests` 12/12 ✅（0.039 s）；
- XCUITest 13/13 ✅（321.292 s）：`CardListUITests` 8/8（267.362 s）——`testDeleteFromDetailRemovesCard`（102.681 s）、
  `testDetailShowsAllSavedFields`（20.756 s）、`testEditNameUpdatesListAndDetail`（25.784 s）、
  `testEditsSurviveRelaunch`（23.971 s）、`testExportOpensShareSheet`（14.907 s）、
  `testFirstLaunchShowsEmptyState`（5.941 s）、`testSearchByNameCompanyAndPhone`（23.530 s）、
  `testTagCreateFilterAndDelete`（49.787 s）；`ExceptionPathUITests` 5/5（53.937 s）：
  `testCameraPermissionDeniedShowsGuidance`（15.285 s）、`testCancellingAfterRecognitionLeavesNoCard`（12.037 s）、
  `testFixtureImagesAreDecodable`（0.271 s）、`testSaveAfterRecognitionAddsCard`（14.508 s）、
  `testUnrecognizableImageOffersManualFallback`（11.833 s）；逐例波动同运行 8、9，属模拟器运行波动；
- B 层：`VisionAccuracyTests` ✅（37.738 s，B 层步骤 07:31:34Z–07:33:30Z）：40/40 张完成识别，虚构 0、
  错位 0、可选字段误补 0；字段级 429/440 = 97.5%、召回 237/248 = 95.6%、缺失精度 192/192、
  整卡全对 31/40 = 77.5%；`ocr-accuracy-report.json`（152 940 B）与运行 9 的差异**只有** `generatedAt`
  （07:10:20Z → 07:33:25Z），运行 6→7→8→9→10 五轮逐卡结果完全相同；
- UI 截图：`导出 UI 截图` ✅（07:33:32Z–07:33:35Z），日志 `PNG 数量：       7` 且逐张 `[通过] S01`–`[通过] S07`；
  `上传 UI 截图` ✅，工件 `ui-screenshots`（480 334 B，保留至 2026-12-01）；`上传准确率报告` ✅
  （工件 `ocr-accuracy-report`，13 483 B）；失败工件步骤（`if: failure()`）跳过，属预期；
  本地再以 `scripts/verify_ui_screenshots.py .tools/ci/run10-artifacts/ui-screenshots` 复核 exit 0；
- 与运行 9 的逐像素对比：S01、S02、S04、S06、S07 的差异只在状态栏时间区（328–1 054 px），
  S03 为状态栏时间 + 搜索框光标（963 px，行列范围 11–113 行）；
  **S05 表单相对运行 9 再下垂 6 px（相对运行 8 累计 11 px），未对齐差异 100 064 px，对齐后残差 52 153 px，
  >32 灰度级仅 5 872 px**，内容一致，属同一类模拟器排版抖动（`docs/ui-screenshot-comparison.md` §7.3）；
- 结论：确定性层 57 + 13 例与运行 7、8、9 一致全部通过，概率性层逐字节复现；本轮仍为纯文档增量，
  唯一变化的运行时行为仍是 S05 的模拟器排版抖动。

CI 运行 11（[41288191075](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41288191075)，commit `2827935`，结论 **success**）的真实结果
（§2.20 文档更正批次——运行 10 结果落档与截图差异复算口径——的独立回归）：

- 时间口径：本段一律引用 job 日志与 API **step 记录**的 UTC（`static` 步骤 08:16:54Z–08:16:58Z、
  macOS job 的 step 记录 08:17:04Z–08:28:43Z）；该 run 的 run 级 `created_at` / `updated_at`（09:16:51Z–09:28:45Z）、
  job 级时间（`static` 09:16:53Z–09:17:02Z、macOS 09:17:04Z–09:28:44Z）与工件 `created_at`
  （09:28:35Z / 09:28:41Z）都比 step 记录晚整整 1 小时，而工件 `expires_at`
  （2026-12-01T08:28:34Z / 08:28:40Z）等于保存步骤 + 30 天、与 step 时间一致；日志、提交的
  committer date（08:16:44Z）与外部 HTTP `Date` 都支持 08:16–08:28Z，详见 `ai-collaboration-log.md` §2.21；
- `static` ✅（全部步骤；API 记为 **11 条步骤记录**，同运行 7–10；步骤时间见上）；
- `准备模拟器` ✅（08:17:08Z–08:18:18Z，70 s；UDID `210784C8-…`）、XcodeGen 2.46.0 走缓存命中
  （安装步骤 skipped）、08:18:19Z 生成工程；
  `build-for-testing` ✅（08:18:19Z–08:18:46Z，27 s）、
  `运行测试（test-without-building）` ✅（08:18:46Z–08:26:38Z）；
- XCTest：`CamCardCloneTests` 45/45 ✅（"Executed 45 tests, with 0 failures … 4.284 (8.262) seconds"；
  `FieldParserTests` 26 / 0.348 s、`FixtureParserTests` 3 / 0.308 s、`ImageCorrectionTests` 3 / 0.929 s、
  `OCRServiceTests` 3 / 2.686 s、`ScannerDismissalTests` 4 / 0.002 s、`VCardExporterTests` 6 / 0.011 s）、
  `CamCardDataTests` 12/12 ✅（0.097 (0.114) s）；
- XCUITest 13/13 ✅（222.892 s）：`CardListUITests` 8/8（171.491 s）——`testDeleteFromDetailRemovesCard`（22.538 s）、
  `testDetailShowsAllSavedFields`（14.605 s）、`testEditNameUpdatesListAndDetail`（21.128 s）、
  `testEditsSurviveRelaunch`（24.029 s）、`testExportOpensShareSheet`（13.549 s）、
  `testFirstLaunchShowsEmptyState`（5.058 s）、`testSearchByNameCompanyAndPhone`（26.007 s）、
  `testTagCreateFilterAndDelete`（44.577 s）；`ExceptionPathUITests` 5/5（51.401 s）：
  `testCameraPermissionDeniedShowsGuidance`（8.520 s）、`testCancellingAfterRecognitionLeavesNoCard`（12.970 s）、
  `testFixtureImagesAreDecodable`（0.185 s）、`testSaveAfterRecognitionAddsCard`（16.482 s）、
  `testUnrecognizableImageOffersManualFallback`（13.244 s）；逐例波动同运行 8、9、10，属模拟器运行波动；
- B 层：`VisionAccuracyTests` ✅（39.680 s，B 层步骤 08:26:38Z–08:28:33Z）：40/40 张完成识别，虚构 0、
  错位 0、可选字段误补 0；字段级 429/440 = 97.5%、召回 237/248 = 95.6%、缺失精度 192/192、
  整卡全对 31/40 = 77.5%；`ocr-accuracy-report.json`（152 940 B）与运行 10 的差异**只有** `generatedAt`
  （07:33:25Z → 08:28:27Z），运行 6→7→8→9→10→11 六轮逐卡结果完全相同；
- UI 截图：`导出 UI 截图` ✅（08:28:35Z–08:28:40Z），日志 `PNG 数量：       7` 且逐张 `[通过] S01`–`[通过] S07`；
  `上传 UI 截图` ✅，工件 `ui-screenshots`（id 13076521746，467 313 B，保留至 2026-12-01T08:28:40Z）；
  `上传准确率报告` ✅（工件 `ocr-accuracy-report`，id 13076108296，13 483 B，保留至 2026-12-01T08:28:34Z）；
  失败工件步骤（`if: failure()`）跳过，属预期；本地再以
  `scripts/verify_ui_screenshots.py .tools/ci/run11-artifacts/ui-screenshots` 复核 exit 0；
- 与运行 10 的逐像素对比：S01、S02、S04、S06、S07 的差异只在状态栏时钟区（875–1 118 px），
  S03 为状态栏时钟 + 搜索框光标（1 099 px，行列范围 11–113 行）；
  **S05 的整页差异 135 059 px 全部来自「回到基线」的 11 行上移**：按 −11 行对齐后强差异 8 553、
  残差 60 715 / 955 500（6.35%），内容一致（`docs/ui-screenshot-comparison.md` §7.4）；
- 与运行 8 的逐像素对比：S05 **第 60 行以下 0 px 差异**，S01、S02、S04、S06、S07 同样 0 px，
  S03 只有搜索框光标（行 70–113、列 160–163，176 px）；即 S05 的内容位置回到运行 8（与运行 7 也一致）的基线；
- 结论：确定性层 57 + 13 例与运行 7–10 一致全部通过，概率性层逐字节复现；本轮为纯文档增量，
  S05 的排版抖动从「三次采样的 0 → +5 → +11」更正为**离散状态**（运行 7、8、11 相同，运行 9 = +5，
  运行 10 = +11），不是逐轮累积的漂移。

CI 运行 12（[41292037678](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41292037678)，commit `109dde4`，结论 **success**）的真实结果
（§2.21 文档批次——运行 11 结果落档与 S05 离散状态更正——的独立回归；`git diff 2827935 109dde4`
为 6 个 `docs/` 文件、289 增 51 删）：

- 时间口径：run 级 `created_at` / `updated_at` 为 09:11:38Z–09:25:13Z，job 级与全部 step 记录一致
  （`static` 09:11:40Z–09:11:46Z、macOS job 09:11:48Z–09:25:12Z），日志时间也相同——运行 11 的
  「run 级比 step 晚 1 小时」没有复现，是那一次运行的 API 元数据异常；
- `static` ✅（全部步骤；API 记为 **11 条步骤记录**，同运行 7–11）；
- `准备模拟器` ✅（09:11:52Z–09:12:22Z，30 s；UDID `F1A77E24-7214-4EE4-9970-AD21018C3367`）、XcodeGen 2.46.0
  走缓存命中（安装步骤 skipped）、09:12:24Z 生成工程；
  `build-for-testing` ✅（09:12:24Z–09:13:00Z，36 s）、
  `运行测试（test-without-building）` ✅（09:13:00Z–09:20:50Z）；
- XCTest：`CamCardCloneTests` 45/45 ✅（"Executed 45 tests, with 0 failures (0 unexpected) in 12.879 (19.430) seconds"；
  `FieldParserTests` 26 / 7.707 (8.496) s，其中 `testTeacherExampleFromAssignment` 单例 7.521 s、
  `FixtureParserTests` 3 / 0.425 (5.001) s、`ImageCorrectionTests` 3 / 1.141 s、`OCRServiceTests` 3 / 3.598 s、
  `ScannerDismissalTests` 4 / 0.002 s、`VCardExporterTests` 6 / 0.007 s）、
  `CamCardDataTests` 12/12 ✅（0.116 (0.123) s）；
- XCUITest 13/13 ✅（291.889 (291.899) s）：`CardListUITests` 8/8（243.013 s）——`testDeleteFromDetailRemovesCard`（51.047 s）、
  `testDetailShowsAllSavedFields`（31.927 s）、`testEditNameUpdatesListAndDetail`（32.084 s）、
  `testEditsSurviveRelaunch`（24.956 s）、`testExportOpensShareSheet`（15.758 s）、
  `testFirstLaunchShowsEmptyState`（5.890 s）、`testSearchByNameCompanyAndPhone`（29.788 s）、
  `testTagCreateFilterAndDelete`（51.563 s）；`ExceptionPathUITests` 5/5（48.876 s）：
  `testCameraPermissionDeniedShowsGuidance`（10.012 s）、`testCancellingAfterRecognitionLeavesNoCard`（11.904 s）、
  `testFixtureImagesAreDecodable`（0.134 s）、`testSaveAfterRecognitionAddsCard`（14.939 s）、
  `testUnrecognizableImageOffersManualFallback`（11.887 s）；逐例波动同运行 7–11，属模拟器运行波动；
- B 层：`VisionAccuracyTests` ✅（56.552 (56.553) s，套件 09:23:57.513Z–09:24:54.066Z）：40/40 张完成识别，
  虚构 0、错位 0、可选字段误补 0；字段级 429/440 = 97.5%、召回 237/248 = 95.6%、缺失精度 192/192、
  整卡全对 31/40 = 77.5%；`ocr-accuracy-report.json`（152 940 B）与运行 11 的差异**只有** `generatedAt`
  （08:28:27Z → 09:24:54Z），Markdown 报告 237 行只差「生成时间」一行，运行 6→7→8→9→10→11→12→13
  八轮逐卡结果完全相同；
- UI 截图：`导出 UI 截图` ✅（09:25:02Z–09:25:07Z），日志 `PNG 数量：       7` 且逐张 `[通过] S01`–`[通过] S07`；
  `上传 UI 截图` ✅，工件 `ui-screenshots`（id 13078050790，466 693 B，保留至 2026-12-01T09:25:07Z）；
  `上传准确率报告` ✅（工件 `ocr-accuracy-report`，id 13078165606，13 483 B，保留至 2026-12-01T09:25:01Z）；
  失败工件步骤（`if: failure()`）跳过，属预期；本地再以
  `scripts/verify_ui_screenshots.py .tools/ci/run12-artifacts/ui-screenshots` 复核 exit 0；
- 与运行 11 的逐像素对比：S01 1 024、S02 1 110、S03 1 200、S04 1 058、S05 441、S06 441、S07 542 px，
  除 S03 之外全部落在行 11–29（状态栏时钟）；S03 的第 60 行以下只有行 70–113、列 160–163 的 176 px
  ——两次运行的光标位置相同、颜色不同（按同一判据运行 12 自身为 172 px、主色 (179,210,244)，
  这里的 176 px 是两张图相减的差异像素数，见 `docs/ui-screenshot-comparison.md` §7.5）；
- 与运行 8 的逐像素对比：**第 60 行以下零差异**（S03 的光标 176 px 除外），S05 第 60 行以下 0 px、
  暗像素 IoU 1.0，白卡区间（x=40）仍是 378–841 / 963–1306——S05 维持在运行 8 的基线（状态 A）；
  两对比较都没有出现任一元素增减、文案或字段值变化；
- 结论：确定性层 57 + 13 例与运行 7–11 一致全部通过，概率性层逐字节复现；本轮为纯文档增量，
  上一次的「离散状态」结论（A = 运行 7、8、11、12）得到第六次采样支持，运行 11 的 run 级时间异常未复现。

CI 运行 13（[41295356550](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41295356550)，commit `6ce5136`，结论 **success**）的真实结果
（§2.22 文档批次——运行 12 结果落档与 S03 光标像素口径更正——的独立回归；`git diff 109dde4 6ce5136`
为 6 个 `docs/` 文件、272 增 50 删）：

- 时间口径：run 级 `created_at` / `updated_at` 为 09:57:52Z–10:12:17Z，job 级与全部 step 记录一致
  （`static` 09:57:55Z–09:58:02Z、macOS job 09:58:05Z–10:12:17Z），日志时间也相同——运行 11 的
  「run 级比 step 晚 1 小时」连续两轮未复现；
- `static` ✅（全部步骤；API 记为 **11 条步骤记录**，同运行 7–12）；
- `准备模拟器` ✅（09:58:09Z–09:58:46Z，37 s；UDID `896B52C8-AF4E-4F12-ABC4-305F054FFF8E`）、XcodeGen 2.46.0
  走缓存命中（安装步骤 skipped）、09:58:47Z 生成工程；
  `build-for-testing` ✅（09:58:48Z–09:59:45Z，57 s）、
  `运行测试（test-without-building）` ✅（09:59:45Z–10:07:35Z）；
- XCTest：`CamCardCloneTests` 45/45 ✅（"Executed 45 tests, with 0 failures (0 unexpected) in 6.705 (7.384) seconds"；
  `FieldParserTests` 26 / 1.320 (1.665) s，其中 `testGluedDepartmentLabelIsSplitFromValue` 单例 0.866 s、
  `FixtureParserTests` 3 / 0.450 (0.451) s、`ImageCorrectionTests` 3 / 1.065 (1.066) s、`OCRServiceTests` 3 / 3.859 (3.860) s
  （`testRecognizedTextFlowsIntoParser` 2.145 s、`testVisionRecognizesSyntheticChineseCard` 1.712 s）、
  `ScannerDismissalTests` 4 / 0.003 (0.134) s、`VCardExporterTests` 6 / 0.009 (0.186) s）、
  `CamCardDataTests` 12/12 ✅（0.105 (0.173) s）；
- XCUITest 13/13 ✅（289.198 (289.209) s）：`CardListUITests` 8/8（245.460 s）——`testDeleteFromDetailRemovesCard`（86.000 s）、
  `testDetailShowsAllSavedFields`（19.566 s）、`testEditNameUpdatesListAndDetail`（22.528 s）、
  `testEditsSurviveRelaunch`（29.670 s）、`testExportOpensShareSheet`（13.955 s）、
  `testFirstLaunchShowsEmptyState`（5.447 s）、`testSearchByNameCompanyAndPhone`（24.815 s）、
  `testTagCreateFilterAndDelete`（43.480 s）；`ExceptionPathUITests` 5/5（43.738 s）：
  `testCameraPermissionDeniedShowsGuidance`（8.941 s）、`testCancellingAfterRecognitionLeavesNoCard`（9.832 s）、
  `testFixtureImagesAreDecodable`（0.186 s）、`testSaveAfterRecognitionAddsCard`（13.346 s）、
  `testUnrecognizableImageOffersManualFallback`（11.433 s）；逐例波动同运行 7–12，属模拟器运行波动；
- B 层：`VisionAccuracyTests` ✅（67.147 s，套件 10:10:49.557Z–10:11:56.704Z）：40/40 张完成识别，
  虚构 0、错位 0、可选字段误补 0；字段级 429/440 = 97.5%、召回 237/248 = 95.6%、缺失精度 192/192、
  整卡全对 31/40 = 77.5%；`ocr-accuracy-report.json`（152 940 B）与运行 12 的差异**只有** `generatedAt`
  （09:24:54Z → 10:11:56Z），Markdown 报告 237 行只差「生成时间」一行，运行 6→7→8→9→10→11→12→13
  八轮逐卡结果完全相同；
- UI 截图：`导出 UI 截图` ✅（10:12:04Z–10:12:09Z），日志 `PNG 数量：       7` 且逐张 `[通过] S01`–`[通过] S07`；
  `上传 UI 截图` ✅，工件 `ui-screenshots`（id 13080070079，467 309 B，保留至 2026-12-01T10:12:10Z）；
  `上传准确率报告` ✅（工件 `ocr-accuracy-report`，id 13079416955，13 482 B，保留至 2026-12-01T10:12:03Z）；
  失败工件步骤（`if: failure()`）跳过，属预期；本地再以
  `scripts/verify_ui_screenshots.py .tools/ci/run13-artifacts/ui-screenshots` 复核 exit 0；
- 与运行 12 的逐像素对比：S01 1 344、S02 1 313、S03 1 520、S04 1 337、S05 1 293、S06 1 293、S07 1 438 px，
  除 S03 之外全部落在行 11–29（状态栏时钟）；S03 另有行 70–113、列 160–163 的 176 px，是两次运行**光标状态不同**
  造成的差异（运行 12 可见、运行 13 不可见，按蓝过量 >40 的判据运行 13 条带内最大蓝过量只有 1），
  不是内容变化（见 `docs/ui-screenshot-comparison.md` §7.6）；
- 与运行 8 的逐像素对比：**第 60 行以下零差异**（S03 在运行 13 不可见，本对比较连光标差异也没有），
  S05 第 60 行以下 0 px、暗像素 IoU 1.0000，白卡区间（x=40）仍是 378–841 / 963–1306——S05 维持在运行 8 的基线（状态 A）；
  两对比较都没有出现任一元素增减、文案或字段值变化；
- 结论：确定性层 57 + 13 例与运行 7–12 一致全部通过，概率性层逐字节复现；本轮为纯文档增量，
  「离散状态」结论（A = 运行 7、8、11、12、13）得到第七次采样支持，S03 光标在第七次采样中不可见，
  再次说明它是独立的截图时刻伪影；运行 11 的 run 级时间异常未复现。

CI 运行 14（[41297137634](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41297137634)，commit `cc97428`，结论 **success**）的真实结果
（§2.23 文档批次——运行 13 结果落档与 S03 光标第七次采样——的独立回归；`git diff 6ce5136 cc97428`
为 6 个 `docs/` 文件、252 增 42 删）：

- 时间口径：run 级 `created_at` / `updated_at` 为 10:21:29Z–10:45:53Z，与 job 级（`static` 10:21:31Z–10:21:37Z、
  macOS job 10:21:40Z–10:45:53Z）、全部 step 记录及工件 `expires_at`（10:45:40Z / 10:45:46Z = 保存步骤 + 30 天）
  一致——运行 11 的「run 级比 step 晚 1 小时」连续三轮未复现；
- `static` ✅（全部步骤；API 记为 **11 条步骤记录**，同运行 7–13）；
- `准备模拟器` ✅（10:21:45Z–10:22:47Z，62 s；UDID `8D5A6070-EE58-4F04-822A-CC5767591DF3`）、XcodeGen 2.46.0
  走缓存命中（安装步骤 skipped）、10:22:50Z–10:22:51Z 生成工程；
  `build-for-testing` ✅（10:22:51Z–10:23:52Z，61 s）、
  `运行测试（test-without-building）` ✅（10:23:52Z–10:43:15Z）；
- XCTest：`CamCardCloneTests` 45/45 ✅（"Executed 45 tests, with 0 failures (0 unexpected) in 6.467 (7.387) seconds"；
  `FieldParserTests` 26 / 0.250 (0.594) s，其中 `testGluedDepartmentLabelIsSplitFromValue` 单例 0.067 s、
  `FixtureParserTests` 3 / 0.514 (0.515) s、`ImageCorrectionTests` 3 / 1.496 (1.498) s、
  `OCRServiceTests` 3 / 4.189 (4.191) s（`testRecognizedTextFlowsIntoParser` 2.517 s、`testUnreadableImageThrows` 0.004 s、
  `testVisionRecognizesSyntheticChineseCard` 1.667 s）、`ScannerDismissalTests` 4 / 0.004 (0.532) s、
  `VCardExporterTests` 6 / 0.013 (0.038) s）、`CamCardDataTests` 12/12 ✅（0.117 (0.217) s）；
- XCUITest 13/13 ✅（**419.040 (419.054) s，本项目最慢一轮**）：`CardListUITests` 8/8（368.994 (369.002) s）——
  `testDeleteFromDetailRemovesCard`（38.062 s）、`testDetailShowsAllSavedFields`（20.379 s）、
  `testEditNameUpdatesListAndDetail`（36.726 s）、`testEditsSurviveRelaunch`（94.038 s）、
  `testExportOpensShareSheet`（78.183 s）、`testFirstLaunchShowsEmptyState`（6.117 s）、
  `testSearchByNameCompanyAndPhone`（43.792 s）、`testTagCreateFilterAndDelete`（51.698 s）；
  `ExceptionPathUITests` 5/5（50.046 (50.049) s，套件 10:42:17.535–10:43:07.584）：
  `testCameraPermissionDeniedShowsGuidance`（10.517 s）、`testCancellingAfterRecognitionLeavesNoCard`（13.260 s）、
  `testFixtureImagesAreDecodable`（0.300 s）、`testSaveAfterRecognitionAddsCard`（14.383 s）、
  `testUnrecognizableImageOffersManualFallback`（11.586 s）；逐例波动同运行 7–13，属模拟器运行波动
  （Export 78.183 s 与 EditsSurviveRelaunch 94.038 s 明显偏慢，但断言全部通过）；
- B 层：`VisionAccuracyTests` ✅（46.582 s，套件 10:44:48.251Z–10:45:34.834Z）：40/40 张完成识别，
  虚构 0、错位 0、可选字段误补 0；字段级 429/440 = 97.5%、召回 237/248 = 95.6%、缺失精度 192/192、
  整卡全对 31/40 = 77.5%；`ocr-accuracy-report.json`（152 940 B）与运行 13 的差异**只有** `generatedAt`
  （10:11:56Z → 10:45:34Z），Markdown 报告 237 行只差「生成时间」一行，运行 6→7→8→9→10→11→12→13→14
  九轮逐卡结果完全相同；
- UI 截图：`导出 UI 截图` ✅（10:45:42Z–10:45:45Z），日志 `PNG 数量：       7` 且逐张 `[通过] S01`–`[通过] S07`；
  `上传 UI 截图` ✅，工件 `ui-screenshots`（id 13079584071，480 727 B，保留至 2026-12-01T10:45:46Z）；
  `上传准确率报告` ✅（工件 `ocr-accuracy-report`，id 13080341771，13 482 B，保留至 2026-12-01T10:45:40Z）；
  失败工件步骤（`if: failure()`）跳过，属预期；本地再以
  `scripts/verify_ui_screenshots.py .tools/ci/run14-artifacts/ui-screenshots` 复核 exit 0；
- 与运行 13 的逐像素对比（本文件起按相邻两轮口径）：S01 894、S02 925、S03 1 327、S04 835、S05 169 942、
  S06 919、S07 835 px；除 S03 的 176 px 光标（运行 14 可见，主色 (119,180,248)、最大蓝过量 129，
  与运行 9 数值相同）与 S05 的整页位移外，全部落在行 11–29（状态栏时钟）；
- S05 出现**第四种位置**：白卡区间（x=40）运行 13 为 378–841 / 963–1306，运行 14 为 396–859 / 981–1324，
  整体下移 **18 行**（x=40 只是采样列，元素行区间随对齐整体平移）。原脚本位移搜索只到 ±16 会在边界上
  给出误导性的「最优」；放宽到 −40..+40 后热像素最小在 dy=+18（3 426 px，残差 53 981 / 942 000，
  >64 级仅 172 px；相邻候选 +17 为 31 435、+19 为 24 770，dy=0 为 71 855），暗像素 IoU 为 0.9204
  （灰度 <128）/ 0.9536（R+G+B <300）——与状态 B、C 的残差同一量级，属同一元素集整体位移，
  不是内容回归（见 `docs/ui-screenshot-comparison.md` §7.7）；
- 结论：确定性层 57 + 13 例与运行 7–13 一致全部通过，概率性层逐字节复现；本轮为纯文档增量，
  截图差异全部可归因为状态栏时钟、光标状态与 S05 的离散排版位置；按 §2.24 起的新口径，
  截图比对只做相邻两次运行并归因，不再扩增跨运行矩阵与光标采样。

CI 运行 15（[41299729593](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41299729593)，commit `c9884b6`，结论 **success**）的真实结果
（§2.24 文档批次——运行 14 结果落档与相邻口径确定——的独立回归；`git diff cc97428 c9884b6`
为 6 个 `docs/` 文件、266 增 42 删；本轮也是本项目**最快的一轮**）：

- 时间口径：run 级 `created_at` / `updated_at` 为 10:57:34Z–11:05:07Z，与 job 级（`static` 10:57:36Z–10:57:45Z、
  macOS job 10:57:47Z–11:05:06Z）、全部 step 记录及工件 `expires_at`（11:04:58Z / 11:05:01Z = 保存步骤 + 30 天）
  一致——运行 11 的「run 级比 step 晚 1 小时」连续四轮未复现；
- `static` ✅（全部步骤；API 记为 **11 条步骤记录**，同运行 7–14）；
- `准备模拟器` ✅（10:57:49Z–10:58:02Z，**13 s**；UDID `2601C622-FC47-4F3E-971C-F3FCB144B857`）、XcodeGen 2.46.0
  走缓存命中（安装步骤 skipped）、10:58:03Z 生成工程；
  `build-for-testing` ✅（10:58:03Z–10:58:23Z，**20 s**）、
  `运行测试（test-without-building）` ✅（10:58:23Z–11:03:44Z）；macOS job 合计约 **7 min 19 s**
  （运行 14 约 24 min，两轮提交之间只有文档差异——CI 计时不能当性能回归指标）；
- XCTest：`CamCardCloneTests` 45/45 ✅（"Executed 45 tests, with 0 failures (0 unexpected) in 3.421 (3.722) seconds"；
  `FieldParserTests` 26 / 0.304 (0.477) s、`FixtureParserTests` 3 / 0.267 (0.268) s、
  `ImageCorrectionTests` 3 / 0.711 (0.712) s、`OCRServiceTests` 3 / 2.131 (2.132) s、
  `ScannerDismissalTests` 4 / 0.002 (0.046) s、`VCardExporterTests` 6 / 0.006 (0.086) s）、
  `CamCardDataTests` 12/12 ✅（0.044 (0.057) s）；
- XCUITest 13/13 ✅（**186.817 (186.821) s，本项目最快一轮**）：`CardListUITests` 8/8（148.316 (148.318) s）——
  `testDeleteFromDetailRemovesCard`（17.829 s）、`testDetailShowsAllSavedFields`（12.407 s）、
  `testEditNameUpdatesListAndDetail`（20.063 s）、`testEditsSurviveRelaunch`（19.058 s）、
  `testExportOpensShareSheet`（12.594 s）、`testFirstLaunchShowsEmptyState`（4.646 s）、
  `testSearchByNameCompanyAndPhone`（20.105 s）、`testTagCreateFilterAndDelete`（41.613 s），套件 11:00:33.045–11:03:01.362；
  `ExceptionPathUITests` 5/5（38.501 (38.502) s，套件 11:03:01.363–11:03:39.865）：
  `testCameraPermissionDeniedShowsGuidance`（8.392 s）、`testCancellingAfterRecognitionLeavesNoCard`（8.707 s）、
  `testFixtureImagesAreDecodable`（0.069 s）、`testSaveAfterRecognitionAddsCard`（11.585 s）、
  `testUnrecognizableImageOffersManualFallback`（9.747 s）；逐例波动同运行 7–14；
- B 层：`VisionAccuracyTests` ✅（**30.464 s，本项目最快的 B 层**，套件 11:04:23.718Z–11:04:54.182Z）：
  40/40 张完成识别，虚构 0、错位 0、可选字段误补 0；字段级 429/440 = 97.5%、召回 237/248 = 95.6%、
  缺失精度 192/192、整卡全对 31/40 = 77.5%；`ocr-accuracy-report.json`（152 940 B）与运行 14 的差异**只有**
  `generatedAt`（10:45:34Z → 11:04:54Z），Markdown 报告 237 行只差「生成时间」一行，运行 6→…→15
  **第十次**逐卡结果完全相同；
- UI 截图：`导出 UI 截图` ✅（11:04:59Z–11:05:01Z），日志 `PNG 数量：       7` 且逐张 `[通过] S01`–`[通过] S07`；
  `上传 UI 截图` ✅，工件 `ui-screenshots`（id 13080748693，479 215 B，保留至 2026-12-01T11:05:01Z）；
  `上传准确率报告` ✅（工件 `ocr-accuracy-report`，id 13081480270，13 482 B，保留至 2026-12-01T11:04:58Z）；
  失败工件步骤（`if: failure()`）跳过，属预期；本地再以
  `scripts/verify_ui_screenshots.py .tools/ci/run15-artifacts/ui-screenshots` 复核 exit 0；
- 与运行 14 的逐像素对比（相邻两轮口径）：S01 1 252、S02 1 308、S03 994、S04 1 220、S05 169 411、
  S06 1 188、S07 1 188 px；除 S03 的 176 px 光标（运行 15 可见，主色 (60,151,251)、最大蓝过量 192，
  与运行 7 主色相同）与 S05 的整页差异外，全部落在行 11–29（状态栏时钟）；
- S05 回到基线附近：白卡区间（x=40）运行 15 为 380–843 / 965–1308，相对基线 A（378–841 / 963–1306）
  只差 **2 行**（第五种位置 E = A + 2）；整页 naive 差在 dy=−16 取最小值 11 057，但全部强差异像素都落在
  **行 60–97**（行 60–92 已有 11 012 个），行 98 以下最大通道差 ≤30；行 82 以下各条带按运行对齐
  dy=+2 的强差异为 **0**（同一方法运行 13→14 给出 +18）——条带差异是状态栏时钟与工具栏渲染，
  表单位移已消失，不是内容回归（见 `docs/ui-screenshot-comparison.md` §7.8）；
- 结论：确定性层 57 + 13 例与运行 7–14 一致全部通过，概率性层逐字节复现；本轮为纯文档增量，
  截图差异全部可归因为状态栏时钟、光标状态与状态栏/工具栏条带，S05 内容位置为第五种离散取值 E = A + 2，
  「离散状态」结论（A、A + 2、A + 5、A + 11、A + 18 五种取值）得到第九次采样支持。

CI 运行 16（[41301338809](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41301338809)，commit `bb10732`，结论 **success**）的真实结果
（§2.25 文档批次——运行 15 结果落档与六文档收尾——的独立回归；`git diff c9884b6 bb10732`
为 6 个 `docs/` 文件、256 增 39 删）：

- 时间口径：run 级 `created_at` / `updated_at` 为 11:18:56Z–11:34:04Z，与 job 级（`static` 11:18:58Z–11:19:04Z、
  macOS job 11:19:07Z–11:34:03Z）、全部 step 记录及工件 `expires_at`（11:33:50Z / 11:33:56Z = 保存步骤 + 30 天）
  一致——运行 11 的「run 级比 step 晚 1 小时」连续五轮未复现；
- `static` ✅（全部步骤；API 记为 **11 条步骤记录**，同运行 7–15）；
- `准备模拟器` ✅（11:19:11Z–11:19:21Z，**10 s**；UDID `CA68C9B8-7598-4D30-B67D-62DF8A771AC7`）、XcodeGen 2.46.0
  走缓存命中（安装步骤 skipped）、11:19:24Z 生成工程；
  `build-for-testing` ✅（11:19:24Z–11:20:04Z，**40 s**）、
  `运行测试（test-without-building）` ✅（11:20:04Z–11:28:09Z）；macOS job 合计约 **14 min 56 s**；
- XCTest：`CamCardCloneTests` 45/45 ✅（"Executed 45 tests, with 0 failures (0 unexpected) in 7.812 (15.602) seconds"；
  `FieldParserTests` 26 / 0.851 (0.861) s、`FixtureParserTests` 3 / 0.459 (0.460) s、
  `ImageCorrectionTests` 3 / 1.365 (6.598) s、`OCRServiceTests` 3 / 3.895 (3.897) s、
  `ScannerDismissalTests` 4 / 0.006 (2.472) s、`VCardExporterTests` 6 / 1.237 (1.311) s）、
  `CamCardDataTests` 12/12 ✅（0.278 (0.372) s）；
- XCUITest 13/13 ✅（**297.929 (297.940) s**）：`CardListUITests` 8/8（249.134 (249.137) s）——
  `testDeleteFromDetailRemovesCard`（62.247 s）、`testDetailShowsAllSavedFields`（25.810 s）、
  `testEditNameUpdatesListAndDetail`（30.400 s）、`testEditsSurviveRelaunch`（26.379 s）、
  `testExportOpensShareSheet`（16.452 s）、`testFirstLaunchShowsEmptyState`（5.685 s）、
  `testSearchByNameCompanyAndPhone`（28.769 s）、`testTagCreateFilterAndDelete`（53.393 s），套件 11:23:04.729–11:27:13.866；
  `ExceptionPathUITests` 5/5（48.795 (48.797) s，套件 11:27:13.868–11:28:02.665）：
  `testCameraPermissionDeniedShowsGuidance`（9.778 s）、`testCancellingAfterRecognitionLeavesNoCard`（12.500 s）、
  `testFixtureImagesAreDecodable`（0.158 s）、`testSaveAfterRecognitionAddsCard`（14.882 s）、
  `testUnrecognizableImageOffersManualFallback`（11.477 s）；逐例波动同运行 7–15；
- B 层：`VisionAccuracyTests` ✅（**53.229 s**，套件 11:32:50.785Z–11:33:44.017Z）：
  40/40 张完成识别，虚构 0、错位 0、可选字段误补 0；字段级 429/440 = 97.5%、召回 237/248 = 95.6%、
  缺失精度 192/192、整卡全对 31/40 = 77.5%；`ocr-accuracy-report.json`（152 940 B）与运行 15 的差异**只有**
  `generatedAt`（11:04:54Z → 11:33:43Z），Markdown 报告 237 行只差「生成时间」一行，运行 6→…→16
  **第十一次**逐卡结果完全相同；
- UI 截图：`导出 UI 截图` ✅（11:33:51Z–11:33:56Z），日志 `PNG 数量：       7` 且逐张 `[通过] S01`–`[通过] S07`，
  末行为「UI 截图齐全：7 张，来源用例与尺寸符合 docs/ui-screenshot-comparison.md 清单。」；
  `上传 UI 截图` ✅，工件 `ui-screenshots`（id 13082146726，480 276 B，保留至 2026-12-01T11:33:56Z）；
  `上传准确率报告` ✅（工件 `ocr-accuracy-report`，id 13081399504，13 482 B，保留至 2026-12-01T11:33:50Z）；
  失败工件步骤（`if: failure()`）跳过，属预期；本地再以
  `scripts/verify_ui_screenshots.py .tools/ci/run16-artifacts/ui-screenshots` 复核 exit 0；
- 与运行 15 的逐像素对比（相邻两轮口径）：S01 1 020、S02 559、S03 700、S04 769、S05 125 265、
  S06 882、S07 882 px；除 S03 的 176 px 光标（运行 16 可见，主色 (0,122,255)、最大蓝过量 255，
  十次采样里最饱和）与 S05 的整页差异外，全部落在行 11–29（状态栏时钟）；
- S05 出现**第六种位置 F = A + 10**：白卡区间（x=40）运行 16 为 388–851 / 973–1316，相对基线 A
  （378–841 / 963–1306）差 **10 行**，相对运行 15 的 E（380–843 / 965–1308）下移 8 行。按行带对齐，
  内容整体下移 8 行后各带（82–100、100–140、140–300、300–800、800–1300）的强差异为 72 / 156 / 814 /
  **0** / 2 319（dy=0 时为 528 / 1 123 / 7 886 / 25 057 / 20 976），状态栏带（60–82）在 dy=0 对齐
  （强差异 12）——表单区对齐后为 0，不是内容回归；F 与运行 10 的 C（A + 11）只差 1 行：
  10 → 16 的整页差在错开 1 行处只剩 94 px（dy=0 为 29 277），是独立取值而非旧位置复现
  （见 `docs/ui-screenshot-comparison.md` §7.9）；
- 结论：确定性层 57 + 13 例与运行 7–15 一致全部通过，概率性层逐字节复现；本轮为纯文档增量，
  「离散状态」结论在十次采样（运行 7–16）上成立——A、A + 2、A + 5、A + 10、A + 11、A + 18 六种取值。

覆盖率边界（诚实声明）：

- Vision/UIKit 相关用例在 Windows 上按平台条件编译为空（`#if canImport(UIKit)`），因此本地统计只覆盖 51 例；
  这 6 个 Vision/校正用例与 1 个 B 层用例已在 CI 模拟器上真实通过（运行 5、6、7、8、9、10、11、12、13、14、15、16）；13 个 UI 用例在运行 7、8、9、10、11、12、13、14、15、16 中均 13/13 通过。
- **无法在模拟器自动化**的场景：真实相机拍摄、系统照片库选择、系统权限弹窗、系统分享面板的最终落地动作。
  这些场景以「人工验证清单」（第 3 节）验收，自动化只覆盖其可测部分（如权限拒绝的界面分支）。

---

## 2. 场景 → 测试映射

约定：
- ✅ = 已在本地真实运行并通过（Windows `swift test` 或数据集校验），或在 CI 上真实运行并通过（注明确切轮次）；
- ⏳ = 已写好自动化用例，但尚未在模拟器/CI 上真实运行过（首次运行后改为 ✅ 或修复）——截至运行 7 已无此项；
- 🔶 = 部分自动化（关键路径自动、人工补充）；
- 👤 = 人工验证。

### T01 — First Launch

| 断言 | 测试 |
| --- | --- |
| 首次启动进入名片夹；空状态提示与扫描/手动录入入口可见 | ✅ `CardListUITests.testFirstLaunchShowsEmptyState`（CI 运行 5、6、7 均通过） |

### T02 — Enter Scanner

| 断言 | 测试 |
| --- | --- |
| 名片夹 → 扫描入口 → 进入扫描页（拍照/照片库入口、取消） | ✅ `ExceptionPathUITests.testCameraPermissionDeniedShowsGuidance`（CI 运行 5、6、7 均通过，扫描页可见） |
| 规格偏差：进入的是「拍摄/导入选择页」，不是原生相机页 | 📄 见 `docs/spec.md` §4.2、§9 第 1 条；真机相机页由 §3 人工清单覆盖 |

### T03 — Permission

| 断言 | 测试 |
| --- | --- |
| 相机权限被拒 → 说明文字 + 照片库导入；不显示拍照按钮 | ✅ `ExceptionPathUITests.testCameraPermissionDeniedShowsGuidance`（CI 运行 5、6、7 均通过） |
| 系统权限弹窗本身（首次请求） | 👤 人工清单 |

### T04 — Capture

| 断言 | 测试 |
| --- | --- |
| 拍摄 → 进入识别流程 | 👤 人工清单（模拟器无相机） |
| 拍摄后「使用照片 / 重拍」 | 📄 位于系统 `UIImagePickerController` 界面；App 内无复核页（差距见 `docs/spec.md` §9-9），真机核对见 M3 |
| 识别流程本身（校正 → OCR → 确认表单项） | ✅ `ExceptionPathUITests.testCancellingAfterRecognitionLeavesNoCard`（CI 运行 5、6、7 均通过，注入图像走同一识别链路） |

### T05 — Import

| 断言 | 测试 |
| --- | --- |
| 照片库入口必须弹出系统选择器（不得空白页） | ✅ `ExceptionPathUITests.testPhotoLibraryImportPresentsPicker`（2026-12-10，断言 `照片` 导航栏与 `S08-photo-picker` 截图） |
| 从相册选图 → 边界确认页 → 识别 | 👤 选图后的系统相册交互需真机人工验证；边界确认页由 UI 用例覆盖 |
| 照片库取消 | ✅ `testPhotoLibraryImportPresentsPicker` 关闭选择器后回到扫描选择页 |
| 选图确认 | 📄 选图后进入 App 内边界确认页（`scan-confirm-crop`），再校正识别 |
| 导入图像的解码与校正 | ✅ `ImageCorrectionTests`（CI 运行 5、6、7，3/3）、`ExceptionPathUITests.testFixtureImagesAreDecodable`（CI 运行 5、6、7 均通过） |

### T06 — Card Boundary Detection

| 断言 | 测试 |
| --- | --- |
| 倾斜名片（C03_tilt）能检测到名片四边形（非整图回退） | ✅ `ImageCorrectionTests.testDetectsTiltedCardQuad`（2026-12-10 复跑通过） |
| 只检测不裁剪的边界结果（原图 + 归一化四角） | ✅ `ImageCorrectionTests.testDetectReturnsQuadWithoutWarping`（Week 7 新增） |
| 模拟器支持的 UIKit 方向归一 | ✅ `ImageCorrectionTests.testOrientedImageIsNormalized` |
| 无法解码输入的错误处理 | ✅ `ImageCorrectionTests.testUnreadableDataThrows` |
| UI 中显示检测结果、四角可拖动、可重新选择/确认 | ✅ 扫描 UI 用例统一经过 `scan-confirm-crop`；截图 `S09-boundary-confirm`；规格 §4.3 |

### T07 — OCR

| 断言 | 测试 |
| --- | --- |
| 合成中文名片（C01_flat）→ Vision 产生原始文本，包含「朱宏明」「同济大学」 | ✅ `OCRServiceTests.testVisionRecognizesSyntheticChineseCard`（CI 运行 5、6、7 均通过） |
| OCR 文本流入解析器 → 姓名/公司/手机正确 | ✅ `OCRServiceTests.testRecognizedTextFlowsIntoParser`（CI 运行 5、6、7 均通过） |
| 非图像数据 → 错误而非崩溃 | ✅ `OCRServiceTests.testUnreadableImageThrows` |
| 确认四角后校正 → C01 姓名仍可识别（新流程闭环） | ✅ `OCRServiceTests.testConfirmedQuadStillRecognizesC01`（Week 7 新增） |

### T08 — Structured Extraction

| 断言 | 测试 |
| --- | --- |
| 中文/英文/中英双语名片字段分类 | ✅ `FieldParserTests`（35 例，含 C01/C03/C11/C21 样式的固定文本、OCR 粘连标签与 Week 7 的字符纠错样例） |
| 40 张数据集逐字段与 Ground Truth 100% 一致 | ✅ `FixtureParserTests.testAllFixturesMatchGroundTruth`（40/40） |
| 同一输入重复解析结果一致 | ✅ `FixtureParserTests.testEveryFixtureParsesDeterministically` |
| 老师示例（Dr. David Chen / Professor / School of CS / ABC University） | ✅ `FieldParserTests.testTeacherExampleFromAssignment` |

### T09 — Missing Field

| 断言 | 测试 |
| --- | --- |
| 名片无 Website → 不得虚构 Website | ✅ `FieldParserTests.testMissingWebsiteIsNotFabricated` |
| 显式「网址：无」→ 阻止后续启发式填充 | ✅ `FieldParserTests.testExplicitAbsentLabelBlocksHeuristics` |
| 极简名片只保留出现的字段 | ✅ `FieldParserTests.testMinimalCardKeepsOnlyPresentFields` |
| 纯 Logo 文本不产出字段 | ✅ `FieldParserTests.testLogoOnlyTextIsKeptAsUnclassifiedWithoutInvention` |
| 空白卡片 → 无任何字段 | ✅ `FixtureParserTests.testBlankCardProducesNoFields` |

### T10 — Multiple Phones

| 断言 | 测试 |
| --- | --- |
| Mobile / Office / Fax 按标签分类，互不混淆 | ✅ `FieldParserTests.testMultiplePhonesCategorizedByLabel` |
| 多个 Email 全部保留 | ✅ `FieldParserTests.testMultipleEmailsAllPreserved` |
| 无标签的 11 位 `1` 开头号码推断为手机 | ✅ `FieldParserTests.testUnlabeledElevenDigitNumberInferredAsMobile` |
| 数据集 C31–C34 多号码名片逐字段一致 | ✅ `FixtureParserTests.testAllFixturesMatchGroundTruth` |

### T11 — Manual Correction

| 断言 | 测试 |
| --- | --- |
| 确认表单可编辑全部字段；修改后保存落库 | ✅ `CardListUITests.testEditNameUpdatesListAndDetail`（2026-12-10 复跑通过）+ ✅ `CardStoreTests.testUpdateKeepsIdentityAndMovesValues` |
| 确认页显示卡面 + OCR 文本块高亮 | ✅ `ExceptionPathUITests.testSaveAfterRecognitionAddsCard` 断言 `edit-card-image` / `ocr-highlight-count`；截图 `S05-confirm-form-c01` |
| 空字段保持为空、不误填 | ✅ `ExceptionPathUITests.testUnrecognizableImageOffersManualFallback`（2026-12-10 通过） |
| 多值字段按行编辑并拆分 | 🔶 表单规则在 `CardEditView`（代码审查通过）；数据层多值断言 ✅ |
| 实际识别错误的逐项人工修改 | 👤 人工清单（Week 7 可用 `S05` 对照） |

### T12 — Save

| 断言 | 测试 |
| --- | --- |
| 写入逻辑：新名片插入顶部并持久化 | ✅ `CardStoreTests.testAddInsertsAtTopAndPersists` |
| 识别 → 边界确认 → 确认表单 → 保存 → **进入新名片详情**（A-5 / B #4） | ✅ `ExceptionPathUITests.testSaveAfterRecognitionAddsCard`（2026-12-10 通过；断言 `名片详情`、`detail-name`、`detail-original-image`、`save-success-banner`） |
| 保存前取消不写入任何数据 | ✅ `ExceptionPathUITests.testCancellingAfterRecognitionLeavesNoCard`（2026-12-10 通过，反向路径） |

### T13 — Detail

| 断言 | 测试 |
| --- | --- |
| 详情页正确显示全部保存字段（手机/办公/传真/邮箱/网址/地址/邮编/部门） | ✅ `CardListUITests.testDetailShowsAllSavedFields`（2026-12-10 通过）；截图 `S02-card-detail` |
| 详情页提供名片原图（可点开大图）与识别原文 | ✅ `testSaveAfterRecognitionAddsCard` 断言 `detail-original-image`；截图 `S06-after-save-detail`；原文区块折叠为 `detail-raw-ocr-text` |
| 空字段不显示 | 🔶 同上（注释行断言 `detail-notes` 不存在；该行在固定示例数据下成立，不是由数据变化触发的动态断言） |

### T14 — Edit

| 断言 | 测试 |
| --- | --- |
| 编辑姓名 → 保存 → 详情与列表更新 | ✅ `CardListUITests.testEditNameUpdatesListAndDetail`（CI 运行 7 真实通过，28.750 s；运行 5/6 的失败与修复见 §2.14/§2.16）；界面状态见 `ui-screenshot-comparison.md` S02 |
| 更新保持 id、替换字段、持久化 | ✅ `CardStoreTests.testUpdateKeepsIdentityAndMovesValues`、`testUpdateIgnoresUnknownCard` |

### T15 — Search

| 断言 | 测试 |
| --- | --- |
| 按姓名 / 公司 / 电话搜索并过滤 | ✅ `CardListUITests.testSearchByNameCompanyAndPhone`（CI 运行 5、6、7 均通过） |
| 无结果提示；清空后恢复 | ✅ 同上 |
| 跨字段搜索（姓名/公司/职位/电话/邮箱/传真/地址/部门/网址） | ✅ `CardStoreTests.testSearchAcrossNameCompanyTitlePhoneEmail` |
| 号码格式化后仍可按纯数字/末四位命中（A-2） | ✅ `CardStoreTests.testSearchNormalizesPhoneDigits`（Week 7 新增） |
| 正则字符按字面量处理 | ✅ `CardStoreTests.testSearchTreatsRegexCharactersLiterally` |

### T16 — Tag

| 断言 | 测试 |
| --- | --- |
| 新建标签 → 添加到名片 → 按标签筛选 → 删除标签 | ✅ `CardListUITests.testTagCreateFilterAndDelete`（CI 运行 6 真实通过 89.438 s、运行 7 47.843 s；§2.14 的滚动修复生效）；筛选状态见 `ui-screenshot-comparison.md` S04 |
| 标签生命周期（去重、创建、删除解除关联） | ✅ `CardStoreTests.testTagLifecycle` |
| 标签与关联在重启后保持 | ✅ `CardStoreTests.testTagsAndCardsSurviveReload` |
| 筛选结果为空时可清除筛选，不被空视图遮住（C F5） | ✅ `CardListUITests.testEmptyTagFilterCanBeCleared`（Week 7 新增） |

### T17 — Delete

| 断言 | 测试 |
| --- | --- |
| 详情页删除（含确认弹窗）→ 列表不再出现 | ✅ `CardListUITests.testDeleteFromDetailRemovesCard`（CI 运行 5、6、7 均通过） |
| 删除同时清理图像文件 | ✅ `CardStoreTests.testDeleteRemovesCardAndItsImages` |
| 列表左滑删除也先确认（A「其他观察」） | ✅ 代码审查：左滑仅设置 `pendingDelete`，由 alert 确认后调用 store；现有删除用例回归通过 |
| 删除确认取消 | 👤 人工清单（Alert 取消按钮；自动化路径已覆盖确认后的结果） |

### T18 — Persistence

| 断言 | 测试 |
| --- | --- |
| 编辑保存 → Kill App → 重启 → 修改保持 | ✅ `CardListUITests.testEditsSurviveRelaunch`（CI 运行 7 真实通过，24.658 s；运行 6 失败原因见 §2.16） |
| 存档重载（断言写盘→新实例读取） | ✅ `CardStoreTests.testStoreReloadsFromDisk` |
| 标签与关联重启后保持 | ✅ `CardStoreTests.testTagsAndCardsSurviveReload` |
| 损坏存档不崩溃 | ✅ `CardStoreTests.testCorruptedStoreFileIsIgnoredGracefully` |
| 图像相对路径可恢复 | ✅ `CardStoreTests.testImageStoreRelativePaths` |

### T19 — Export

| 断言 | 测试 |
| --- | --- |
| 详情 → 导出 → 系统分享面板出现 | ✅ `CardListUITests.testExportOpensShareSheet`（CI 运行 5、6、7 均通过） |
| 姓名/公司/职位/电话/Email/地址映射正确 | ✅ `VCardExporterTests.testCoreFieldsAreMapped` |
| 仅公司时 FN 兜底；特殊字符转义；NOTE 回退原文；空名片拒绝；批量导出 | ✅ `VCardExporterTests`（其余 5 例） |
| 在系统联系人 App 中导入 VCF 的结果 | 👤 人工清单（模拟器可「存储到文件」，不安装第三方通讯录） |

### T20 — Exception

| 断言 | 测试 |
| --- | --- |
| 空白名片 → 无法识别 → 手动录入 → 空表单不可保存 → 取消后仍为空 | ✅ `ExceptionPathUITests.testUnrecognizableImageOffersManualFallback`（CI 运行 5、6、7 均通过） |
| 扫描页关闭规则：识别成功 / 手动录入取消都回名片夹，识别失败且无表单时保留扫描页 | ✅ `ScannerDismissalTests`（4 例）；UI 端到端 ✅ `testCancellingAfterRecognitionLeavesNoCard`（CI 运行 5、6、7 均通过） |
| 相机权限拒绝 → 说明 + 替代入口 → 取消返回 | ✅ `ExceptionPathUITests.testCameraPermissionDeniedShowsGuidance`（CI 运行 5、6、7 均通过） |
| 识别成功但取消 → 不落库 | ✅ `ExceptionPathUITests.testCancellingAfterRecognitionLeavesNoCard`（CI 运行 5、6、7 均通过） |
| fixture 图像完整可解码 | ✅ `ExceptionPathUITests.testFixtureImagesAreDecodable`（CI 运行 5、6、7 均通过） |
| 相册取消、扫描中途退出、删除取消、空搜索 | 🔶 UI 路径存在但未逐项写成测试；相册取消 👤 人工清单 |

---

## 3. 人工验证清单（模拟器无法自动化的部分）

> 在真机或带相机的模拟设备上逐项打勾，记录设备与日期。结果写入本表，不在 CI 中假装通过。

| # | 场景 | 步骤 | 期望结果 | 结果 |
| --- | --- | --- | --- | --- |
| M1 | 首次相机权限请求 | 全新安装 → 扫描 → 拍照 | 弹出系统相机权限；允许后进入相机 | 待填写 |
| M2 | 拍摄标准名片（T04） | 对准 C01 纸面 → 快门 | 进入识别流程，字段基本正确 | 待填写 |
| M3 | 拍摄后「使用照片 / 重拍」与取消 | 拍摄 → 点「重拍」再拍 → 点「使用照片」；另一次拍摄 → 点「取消」 | 重拍回到系统取景；「使用照片」进入识别流程；取消不产生数据（App 内无复核页，见 `spec.md` §9-9） | 待填写 |
| M4 | 从相册导入（T05） | 相册选 C11_flat → 确认 | 进入识别流程；取消返回扫描页 | 待填写 |
| M5 | 相册权限拒绝 | 设置中关闭照片权限 → 导入 | 系统提示/受限选择器，不崩溃 | 待填写 |
| M6 | 权限拒绝后的「前往设置」 | 拒绝相机权限 → 扫描 → 前往设置 | 跳转系统设置页 | 待填写 |
| M7 | 倾斜名片实拍（T06） | 拍摄倾斜名片 | 自动检测并校正（或整图回退后仍识别） | 待填写 |
| M8 | 低光/模糊名片 | 模糊拍摄 | 识别失败提示 + 手动录入可进入 | 待填写 |
| M9 | VCF 导入联系人 App | 导出 → 存储到文件 → 用系统联系人打开 | 姓名/公司/职位/电话/Email/地址导入正确 | 待填写 |
| M10 | 真实日程中的 Kill → Relaunch | 编辑保存后从任务管理器杀掉 App | 重启后全部数据保持 | 待填写 |

---

## 4. 运行方式

```bash
# 1) 数据集校验（无第三方依赖，CI static job 也跑）
python3 scripts/verify_test_cards.py

# 2) 纯 Swift 校验（Windows / Linux；无需 Xcode）
swift test

# 3) iOS 模拟器全量测试（macOS + Xcode 16.4）
bash scripts/run-tests.sh          # 或 make test
```

- CI 的 `build-and-test`（macOS 15）先用 `simctl` 创建 iPhone SE 3rd gen / iOS 18.5 模拟器
  （规避镜像预置设备偶发未注册，`actions/runner-images#12948`），再运行 XCTest + XCUITest 全量。
- CI 的 `static`（Ubuntu）在 YAML 解析之后运行 actionlint，校验 GitHub Actions 表达式与语义
  （YAML 语法正确但表达式上下文非法时，workflow 会在启动 job 前被拒绝且没有日志，见运行 4）。
- UI 测试使用固定示例数据（`-seedSampleCards`）与合成名片注入（`-scanFixture`），不依赖网络与真实个人信息。
- 通过时 CI 上传 `ui-screenshots` 工件（UI 测试导出的页面截图，Week 6 截图对比的证据），
  本地 `scripts/run-tests.sh` 同样导出到 `build/ui-screenshots/`；
  `python3 scripts/verify_ui_screenshots.py <导出目录>` 校验截图数量、来源用例与尺寸；
  逐项对比见 [docs/ui-screenshot-comparison.md](ui-screenshot-comparison.md)。
- 失败时 CI 上传 `build/*.log`、`TestResults.xcresult` 与已导出的 `build/ui-screenshots`，可直接定位失败用例。
  运行 7、8、9、10、11、12、13、14、15、16 全绿时该步骤按 `if: failure()` 跳过，属预期行为。

---

## 5. 结果记录

| 日期 | 环境 | 命令 | 结果 | 备注 |
| --- | --- | --- | --- | --- |
| 2026-10-31 | Windows 11 / Swift 6.4.2 | `swift test` | 44/44 通过（32 + 12） | 不含 Vision/UIKit 用例 |
| 2026-11-01 | Windows 11 / Swift 6.4.2 | `swift test` | 48/48 通过（32 + 4 + 12） | 新增 `ScannerDismissalTests` |
| 2026-11-01 | Windows 11 / Swift 6.4.2（`SDKROOT` 指向 Windows.sdk） | `swift test` | 51/51 通过（39 + 12） | 新增 3 例 OCR 粘连标签单测（§2.14） |
| 2026-11-01 | GitHub Actions（Ubuntu 24.04） | CI `static` job（[运行 1](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41229496692)） | ✅ 通过 | YAML / 数据集 41 张 / 164 图像 / py_compile |
| 2026-11-01 | GitHub Actions（macOS 15 / Xcode 16.4 / iPhone SE 3rd） | CI `build-and-test`（[运行 1](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41229496692)） | ❌ `build-for-testing` 失败（4 个编译错误） | 修复提交 `96ab470`；第二轮待运行 |
| 2026-10-31 | Windows 11 / Python 3.x | `python scripts/verify_test_cards.py` | 通过（41 张 / 164 图像） | 数据集一致性 |
| 2026-11-01 | GitHub Actions（Ubuntu 24.04） | CI `static` job（[运行 2](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41229690851)） | ✅ 通过 | 编译修复提交 `96ab470` |
| 2026-11-01 | GitHub Actions（macOS 15 / Xcode 16.4 / iPhone SE 3rd / iOS 18.5） | CI `build-and-test`（[运行 2](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41229690851)） | 🔶 XCTest 42+12 通过；XCUITest 7/12 通过（5 例失败） | 失败原因：XCUITest 点击工具栏菜单的 AX scroll-to-visible 错误（非功能缺陷）；修复见 `ai-collaboration-log.md` §2.11，等待重跑 |
| 2026-11-01 | GitHub Actions（Ubuntu 24.04） | CI `static` job（[运行 3](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41231201327)） | ✅ 通过 | 提交 `e4c805c` |
| 2026-11-01 | GitHub Actions（macOS 15 / Xcode 16.4） | CI `build-and-test`（[运行 3](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41231201327)） | ❌ `build-for-testing` 失败（环境，未编译） | 镜像未注册预置模拟器，报找不到 iPhone SE / iOS 18.5 目的地；运行 1、2 同镜像正常。修复：CI 用 `simctl` 显式创建模拟器并按 UDID 选取（`ai-collaboration-log.md` §2.12），等待重跑 |
| 2026-11-01 | GitHub Actions | CI 全部 job（[运行 4](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41231848508)） | ❌ 未启动任何 job | job 名称使用 `${{ env.* }}`，GitHub 在接受 workflow 时拒绝（job 数 0）。本地 actionlint 复现；修复见 `ai-collaboration-log.md` §2.13（static job 现含 actionlint） |
| 2026-11-01 | 同上 | 同上（`VisionAccuracyTests` / `ocr-accuracy-report`） | 待运行 | 运行 2 提交不含 B 层步骤；运行 3 构建前失败；运行 4 未启动 job |
| 2026-11-01 | GitHub Actions（Ubuntu 24.04） | CI `static` job（[运行 5](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41232174313)） | ✅ 通过（全部步骤） | 提交 `016e0e8`；API 记为 11 条步骤记录：Set up job + 7 个检查步骤 + Post setup-python / Post checkout / Complete job |
| 2026-11-01 | GitHub Actions（macOS 15 / Xcode 16.4 / iPhone SE 3rd / iOS 18.5） | CI `build-and-test`（[运行 5](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41232174313)） | 🔶 XCTest 42+12 通过；XCUITest 10/13 通过（3 例失败）；B 层 40/40 | 失败为编辑类 2 例（输入框重选文本）与标签 1 例（首屏之下未滚动）；修复见 `ai-collaboration-log.md` §2.14，待运行 6 |
| 2026-11-01（工件时间 2026-10-31T19:09Z） | 同上（模拟器 iPhone14,6 / iOS 18.5 22F77） | `VisionAccuracyTests`（B 层） | ✅ 字段级 427/440 = 97.0%；召回 235/248 = 94.8%；缺失精度 192/192；虚构 0；名片级全对 29/40 | 工件 `ocr-accuracy-report`；错误分析见 `docs/ocr-accuracy.md` §5.3 |
| 2026-11-01（运行时间 2026-10-31T19:26Z） | GitHub Actions（Ubuntu 24.04） | CI `static` job（[运行 6](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41234214941)） | ✅ 通过（全部步骤） | 提交 `08c1730`；与运行 8 同一 static job 定义 |
| 2026-11-01（运行时间 2026-10-31T19:26Z） | GitHub Actions（macOS 15 / Xcode 16.4 / iPhone SE 3rd / iOS 18.5） | CI `build-and-test`（[运行 6](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41234214941)） | 🔶 XCTest 45+12 通过；XCUITest 11/13 通过（名片夹 6/8）；B 层 40/40 | 标签用例已通过；两例编辑用例因键入前等待 App 空闲超时失败（§2.16），待运行 7 |
| 2026-11-01（工件时间 2026-10-31T19:46Z） | 同上（模拟器 iPhone14,6 / iOS 18.5 22F77） | `VisionAccuracyTests`（B 层，[运行 6](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41234214941)） | ✅ 字段级 429/440 = 97.5%；召回 237/248 = 95.6%；缺失精度 192/192；虚构 0；名片级全对 31/40 = 77.5% | C02/C03 解析粘连已消除；工件 `ocr-accuracy-report`；明细见 `docs/ocr-accuracy.md` §5.4 |
| 2026-11-01（运行时间 2026-11-01T06:13Z） | GitHub Actions（Ubuntu 24.04） | CI `static` job（[运行 7](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41279949458)） | ✅ 通过（全部步骤） | 提交 `c499448`；API 记为 11 条步骤记录（同运行 8） |
| 2026-11-01（运行时间 2026-11-01T06:13Z） | GitHub Actions（macOS 15 / Xcode 16.4 / iPhone SE 3rd / iOS 18.5） | CI `build-and-test`（[运行 7](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41279949458)） | ✅ XCTest 45 + 12 通过；XCUITest 13/13 通过；B 层 40/40 | 首次全绿：两例编辑用例通过（28.750 s / 24.658 s），截图导出 7 张；`ui-screenshots` 工件已上传 |
| 2026-11-01（工件时间 2026-11-01T06:26Z） | 同上（模拟器 iPhone14,6 / iOS 18.5 22F77） | `VisionAccuracyTests`（B 层，[运行 7](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41279949458)） | ✅ 字段级 429/440 = 97.5%；召回 237/248 = 95.6%；缺失精度 192/192；虚构 0；名片级全对 31/40 = 77.5% | 51.344 s；逐卡结果与运行 6 完全一致（40/40 张的 OCR 原文与字段判定相同）；明细见 `docs/ocr-accuracy.md` §5.5 |
| 2026-11-01（运行时间 2026-11-01T06:40Z） | GitHub Actions（Ubuntu 24.04） | CI `static` job（[运行 8](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41281795449)） | ✅ 通过（全部步骤） | 提交 `e28da4b`；06:40:52Z–06:41:01Z；含 actionlint 与新脚本 `verify_ui_screenshots.py` 的 py_compile |
| 2026-11-01（运行时间 2026-11-01T06:40Z） | GitHub Actions（macOS 15 / Xcode 16.4 / iPhone SE 3rd / iOS 18.5） | CI `build-and-test`（[运行 8](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41281795449)） | ✅ XCTest 45 + 12 通过；XCUITest 13/13 通过（288.092 s）；B 层 40/40 | Week 6 文档批次的独立回归，结论 success；截图导出 7 张并上传 `ui-screenshots`（467 054 B）；逐例耗时见 §1 |
| 2026-11-01（工件时间 2026-11-01T06:54Z） | 同上（模拟器 CamCardClone-CI / iOS 18.5） | `VisionAccuracyTests`（B 层，[运行 8](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41281795449)） | ✅ 字段级 429/440 = 97.5%；召回 237/248 = 95.6%；缺失精度 192/192；虚构 0；名片级全对 31/40 = 77.5% | 39.442 s；`ocr-accuracy-report` 与运行 7 逐字节相同（仅生成时间行不同） |
| 2026-11-01 | Windows 11 / Python 3.9 + PyYAML | `python scripts/verify_ui_screenshots.py .tools/ci/run8/ui-screenshots` | ✅ 通过（7 张齐全，来源用例与尺寸符合清单，exit 0） | 用运行 8 的真实导出工件验证；CI 的导出步骤内置校验同样逐张 `[通过]`（S01–S07）；运行 7 的同一校验见下一行 |
| 2026-11-01 | Windows 11 / Python 3.9 + PyYAML | `python scripts/verify_ui_screenshots.py .tools/ci/run7-artifacts/ui-screenshots` | ✅ 通过（7 张，来源用例与尺寸符合清单） | 用运行 7 的真实导出工件验证；脚本见 `scripts/verify_ui_screenshots.py` |
| 2026-11-01（运行时间 2026-11-01T07:03Z） | GitHub Actions（Ubuntu 24.04） | CI `static` job（[运行 9](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41283224211)） | ✅ 通过（全部步骤） | 提交 `e24f864`；07:03:17Z–07:03:24Z；API 记为 11 条步骤记录（Complete job 为第 17 号步骤）；数据集 41 张 / 164 图像校验通过 |
| 2026-11-01（运行时间 2026-11-01T07:03Z） | GitHub Actions（macOS 15 / Xcode 16.4 / iPhone SE 3rd / iOS 18.5） | CI `build-and-test`（[运行 9](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41283224211)） | ✅ XCTest 45 + 12 通过；XCUITest 13/13 通过（204.497 s）；B 层 40/40 | 纯文档增量回归，结论 success；截图导出 7 张并上传 `ui-screenshots`（480 239 B）；逐例耗时见 §1 |
| 2026-11-01（工件时间 2026-11-01T07:10Z） | 同上（模拟器 CamCardClone-CI / iOS 18.5） | `VisionAccuracyTests`（B 层，[运行 9](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41283224211)） | ✅ 字段级 429/440 = 97.5%；召回 237/248 = 95.6%；缺失精度 192/192；虚构 0；名片级全对 31/40 = 77.5% | 30.892 s；`ocr-accuracy-report` 与运行 7 的差异只有 `generatedAt`（152 940 B） |
| 2026-11-01（运行时间 2026-11-01T07:23Z） | GitHub Actions（Ubuntu 24.04） | CI `static` job（[运行 10](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41284584464)） | ✅ 通过（全部步骤） | 提交 `05c20f1`；07:23:20Z–07:23:27Z；API 记为 11 条步骤记录（Complete job 为第 17 号步骤） |
| 2026-11-01（运行时间 2026-11-01T07:23Z） | GitHub Actions（macOS 15 / Xcode 16.4 / iPhone SE 3rd / iOS 18.5） | CI `build-and-test`（[运行 10](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41284584464)） | ✅ XCTest 45 + 12 通过；XCUITest 13/13 通过（321.292 s）；B 层 40/40 | 纯文档增量回归，结论 success；准备模拟器 24 s、XcodeGen 缓存命中；截图导出 7 张并上传 `ui-screenshots`（480 334 B）；逐例耗时见 §1 |
| 2026-11-01（工件时间 2026-11-01T07:33Z） | 同上（模拟器 CamCardClone-CI / iOS 18.5） | `VisionAccuracyTests`（B 层，[运行 10](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41284584464)） | ✅ 字段级 429/440 = 97.5%；召回 237/248 = 95.6%；缺失精度 192/192；虚构 0；名片级全对 31/40 = 77.5% | 37.738 s；`ocr-accuracy-report` 与运行 9 的差异只有 `generatedAt`（152 940 B） |
| 2026-11-01（步骤时间 2026-11-01T08:16Z） | GitHub Actions（Ubuntu 24.04） | CI `static` job（[运行 11](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41288191075)） | ✅ 通过（全部步骤） | 提交 `2827935`；步骤 08:16:54Z–08:16:58Z（job 级 09:16:53Z–09:17:02Z 比之晚 1 小时，§2.21）；API 记为 11 条步骤记录（Complete job 为第 17 号步骤） |
| 2026-11-01（步骤时间 2026-11-01T08:17Z） | GitHub Actions（macOS 15 / Xcode 16.4 / iPhone SE 3rd / iOS 18.5） | CI `build-and-test`（[运行 11](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41288191075)） | ✅ XCTest 45 + 12 通过；XCUITest 13/13 通过（222.892 s）；B 层 40/40 | 纯文档增量回归，结论 success；准备模拟器 70 s、XcodeGen 缓存命中；截图导出 7 张并上传 `ui-screenshots`（id 13076521746，467 313 B）；S05 第 60 行以下与运行 8 零差异；逐例耗时见 §1 |
| 2026-11-01（工件时间 2026-11-01T08:28Z） | 同上（模拟器 CamCardClone-CI / iOS 18.5） | `VisionAccuracyTests`（B 层，[运行 11](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41288191075)） | ✅ 字段级 429/440 = 97.5%；召回 237/248 = 95.6%；缺失精度 192/192；虚构 0；名片级全对 31/40 = 77.5% | 39.680 s；`ocr-accuracy-report`（id 13076108296）与运行 10 的差异只有 `generatedAt`（152 940 B） |
| 2026-11-01（运行时间 2026-11-01T09:11Z） | GitHub Actions（Ubuntu 24.04） | CI `static` job（[运行 12](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41292037678)） | ✅ 通过（全部步骤） | 提交 `109dde4`；09:11:40Z–09:11:46Z；API 记为 11 条步骤记录（Complete job 为第 17 号步骤） |
| 2026-11-01（运行时间 2026-11-01T09:11Z） | GitHub Actions（macOS 15 / Xcode 16.4 / iPhone SE 3rd / iOS 18.5） | CI `build-and-test`（[运行 12](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41292037678)） | ✅ XCTest 45 + 12 通过；XCUITest 13/13 通过（291.889 s）；B 层 40/40 | §2.21 文档批次的独立回归，结论 success（09:11:38Z–09:25:13Z，run 级与 step 时间一致）；准备模拟器 30 s、XcodeGen 缓存命中；截图导出 7 张并上传 `ui-screenshots`（id 13078050790，466 693 B）；S05 第 60 行以下与运行 8 零差异；逐例耗时见 §1 |
| 2026-11-01（工件时间 2026-11-01T09:24Z） | 同上（模拟器 CamCardClone-CI / iOS 18.5） | `VisionAccuracyTests`（B 层，[运行 12](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41292037678)） | ✅ 字段级 429/440 = 97.5%；召回 237/248 = 95.6%；缺失精度 192/192；虚构 0；名片级全对 31/40 = 77.5% | 56.552 s；`ocr-accuracy-report`（id 13078165606）与运行 11 的差异只有 `generatedAt`（08:28:27Z → 09:24:54Z，152 940 B） |
| 2026-11-01（运行时间 2026-11-01T09:57Z） | GitHub Actions（Ubuntu 24.04） | CI `static` job（[运行 13](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41295356550)） | ✅ 通过（全部步骤） | 提交 `6ce5136`；09:57:55Z–09:58:02Z；API 记为 11 条步骤记录（Complete job 为第 17 号步骤） |
| 2026-11-01（运行时间 2026-11-01T09:58Z） | GitHub Actions（macOS 15 / Xcode 16.4 / iPhone SE 3rd / iOS 18.5） | CI `build-and-test`（[运行 13](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41295356550)） | ✅ XCTest 45 + 12 通过；XCUITest 13/13 通过（289.198 s）；B 层 40/40 | §2.22 文档批次的独立回归，结论 success（run 级 09:57:52Z–10:12:17Z，与 step 时间一致）；准备模拟器 37 s、XcodeGen 缓存命中；截图导出 7 张并上传 `ui-screenshots`（id 13080070079，467 309 B）；S05 第 60 行以下与运行 8 零差异；逐例耗时见 §1 |
| 2026-11-01（工件时间 2026-11-01T10:11Z） | 同上（模拟器 CamCardClone-CI / iOS 18.5） | `VisionAccuracyTests`（B 层，[运行 13](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41295356550)） | ✅ 字段级 429/440 = 97.5%；召回 237/248 = 95.6%；缺失精度 192/192；虚构 0；名片级全对 31/40 = 77.5% | 67.147 s；`ocr-accuracy-report`（id 13079416955）与运行 12 的差异只有 `generatedAt`（09:24:54Z → 10:11:56Z，152 940 B） |
| 2026-11-01（运行时间 2026-11-01T10:21Z） | GitHub Actions（Ubuntu 24.04） | CI `static` job（[运行 14](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41297137634)） | ✅ 通过（全部步骤） | 提交 `cc97428`；10:21:31Z–10:21:37Z；API 记为 11 条步骤记录（Complete job 为第 17 号步骤） |
| 2026-11-01（运行时间 2026-11-01T10:21Z） | GitHub Actions（macOS 15 / Xcode 16.4 / iPhone SE 3rd / iOS 18.5） | CI `build-and-test`（[运行 14](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41297137634)） | ✅ XCTest 45 + 12 通过；XCUITest 13/13 通过（419.040 s）；B 层 40/40 | §2.23 文档批次的独立回归，结论 success（run 级 10:21:29Z–10:45:53Z，与 step 时间一致）；准备模拟器 62 s、XcodeGen 缓存命中；截图导出 7 张并上传 `ui-screenshots`（id 13079584071，480 727 B）；S05 为第四种位置 A + 18 行（对齐后强差异 3 426 px），S03 光标可见（176 px）；逐例耗时见 §1 |
| 2026-11-01（工件时间 2026-11-01T10:45Z） | 同上（模拟器 CamCardClone-CI / iOS 18.5） | `VisionAccuracyTests`（B 层，[运行 14](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41297137634)） | ✅ 字段级 429/440 = 97.5%；召回 237/248 = 95.6%；缺失精度 192/192；虚构 0；名片级全对 31/40 = 77.5% | 46.582 s；`ocr-accuracy-report`（id 13080341771）与运行 13 的差异只有 `generatedAt`（10:11:56Z → 10:45:34Z，152 940 B），为第九次逐字节相同的复跑 |
| 2026-11-01（运行时间 2026-11-01T10:57Z） | GitHub Actions（Ubuntu 24.04） | CI `static` job（[运行 15](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41299729593)） | ✅ 通过（全部步骤） | 提交 `c9884b6`；10:57:36Z–10:57:45Z；API 记为 11 条步骤记录（Complete job 为第 17 号步骤） |
| 2026-11-01（运行时间 2026-11-01T10:57Z） | GitHub Actions（macOS 15 / Xcode 16.4 / iPhone SE 3rd / iOS 18.5） | CI `build-and-test`（[运行 15](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41299729593)） | ✅ XCTest 45 + 12 通过；XCUITest 13/13 通过（**186.817 s，最快一轮**）；B 层 40/40 | §2.24 文档批次的独立回归，结论 success（run 级 10:57:34Z–11:05:07Z，与 step 时间一致；macOS job 约 7 min 19 s，运行 14 约 24 min）；准备模拟器 13 s、XcodeGen 缓存命中、build-for-testing 20 s；截图导出 7 张并上传 `ui-screenshots`（id 13080748693，479 215 B）；S05 回到基线附近 A + 2 行（第五种位置），S03 光标可见（176 px，(60,151,251)）；逐例耗时见 §1 |
| 2026-11-01（工件时间 2026-11-01T11:04Z） | 同上（模拟器 CamCardClone-CI / iOS 18.5） | `VisionAccuracyTests`（B 层，[运行 15](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41299729593)） | ✅ 字段级 429/440 = 97.5%；召回 237/248 = 95.6%；缺失精度 192/192；虚构 0；名片级全对 31/40 = 77.5% | **30.464 s（最快 B 层）**；`ocr-accuracy-report`（id 13081480270）与运行 14 的差异只有 `generatedAt`（10:45:34Z → 11:04:54Z，152 940 B），为第十次逐字节相同的复跑 |
| 2026-11-01（运行时间 2026-11-01T11:18Z） | GitHub Actions（Ubuntu 24.04） | CI `static` job（[运行 16](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41301338809)） | ✅ 通过（全部步骤） | 提交 `bb10732`；11:18:58Z–11:19:04Z；API 记为 11 条步骤记录（Complete job 为第 17 号步骤） |
| 2026-11-01（运行时间 2026-11-01T11:19Z） | GitHub Actions（macOS 15 / Xcode 16.4 / iPhone SE 3rd / iOS 18.5） | CI `build-and-test`（[运行 16](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41301338809)） | ✅ XCTest 45 + 12 通过；XCUITest 13/13 通过（297.929 s）；B 层 40/40 | §2.25 文档批次的独立回归，结论 success（run 级 11:18:56Z–11:34:04Z，与 step 时间一致；macOS job 约 14 min 56 s）；准备模拟器 10 s、XcodeGen 缓存命中、build-for-testing 40 s；截图导出 7 张并上传 `ui-screenshots`（id 13082146726，480 276 B）；S05 为第六种位置 A + 10 行，S03 光标可见（176 px，(0,122,255)，最大蓝过量 255）；逐例耗时见 §1 |
| 2026-11-01（工件时间 2026-11-01T11:33Z） | 同上（模拟器 CamCardClone-CI / iOS 18.5） | `VisionAccuracyTests`（B 层，[运行 16](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41301338809)） | ✅ 字段级 429/440 = 97.5%；召回 237/248 = 95.6%；缺失精度 192/192；虚构 0；名片级全对 31/40 = 77.5% | 53.229 s；`ocr-accuracy-report`（id 13081399504）与运行 15 的差异只有 `generatedAt`（11:04:54Z → 11:33:43Z，152 940 B），为第十一次逐字节相同的复跑 |

> 原则：本表只写真实运行过的结果。未运行的一律写「待运行」，不用「预计通过」代替。
