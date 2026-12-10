# 作业 1 返修说明（逐条回应同学审核意见）

> 对象：CamCardClone（名片全能王复刻）
> 依据：审核报告 A（冯泉睿，2026-11-23）、B（梁皓诚，2026-11-24）、C（`main.pdf`，2026-11-25）
> 流程：SDD（规格 → 失败测试 → 最小实现 → 全量回归 → 记录），详见 `docs/ai-collaboration-log.md` §2.27
> 环境：Xcode 27.2 / iPhone 18 Pro / iOS 27.2 / 简体中文 / 浅色；独立模拟器 `CC-Rework`
> 结果：**87/87 自动化测试通过**；B 层 40/40 张完成识别、字段级 415/440 = 94.3%、虚构 0

---

## 0. 一句话结论

三份报告合并去重后的 11 项缺陷中，**P0/P1 全部修复并有自动化证据**；第 9 项（底栏、日期分组、
缩略图）补了日期分组与缩略图，**参考应用底栏的「企业 / 我的」按 `spec.md` §1.2 不在复刻范围**，
未强行伪造；第 10 项的两条「其他观察」也已修复。真实相机/相册手势仍需真机人工验证，
如实列在文末。

---

## 1. P0：照片库导入空白页（报告 B #1）

- **问题**：点「从照片库导入」后只有白色扫描页和取消按钮，没有照片网格。
- **根因**：`UIImagePickerController` 被当作普通 SwiftUI 子视图塞进 `VStack`；该控制器必须模态弹出。
- **改动**：照片库改用 `PHPickerViewController`（`PhotosUI`），相机仍用 `UIImagePickerController`；
  两者都通过 `fullScreenCover` 模态弹出（`ScannerView.choiceView`）。
- **证据**：`ExceptionPathUITests.testPhotoLibraryImportPresentsPicker` ✅；
  截图 `docs/ui-screenshots/rework-2026-12-10/S08-photo-picker.png`。

## 2. P0：识别流程缺边界确认、手动切边、确认/重拍（A-3、B #2、C F1–F3）

- **问题**：选图后直接 OCR，用户看不到检测框，也无法修正裁切。
- **根因**：`scannerView.startRecognition` 直接调用 `CardImageCorrector.correct`；规格曾写「UI 暂不提供手动拖角」。
- **改动**：新增 `BoundaryConfirmView`：
  - 原图 + 自动检测四边形（未检测到时为整图，不阻断）；
  - 四角手柄拖动，归一化坐标限制在 `0...1`；
  - 「重新选择」回到来源选择页，「确认」后调用 `CardImageCorrector.correct(_:quad:)` 再 OCR；
  - 最终四角写入 `ScanSession.quad` 与 `BusinessCard.quad`（可选字段，旧存档兼容）。
- **证据**：`ImageCorrectionTests.testDetectReturnsQuadWithoutWarping` ✅；
  所有扫描 UI 用例经过 `scan-confirm-crop` ✅；截图 `S09-boundary-confirm.png`。

## 3. P1：核对页缺卡面与 OCR 行高亮（A-4、B #2、C F1）

- **问题**：确认页只有「识别原文」文本，无法对照原图。
- **根因**：`VisionCardTextExtractor` 只返回 `rawText`，丢掉了 `OCRTextBlock.boundingBox`。
- **改动**：`CardTextExtractor.extract(from:)` 返回 `OCRResult`（原文 + blocks）；
  `CardEditView` 顶部显示卡面，`OCRImageOverlay` 按 `scaledToFit` 映射并绘制半透明橙色高亮框
  （Vision 包围盒为左下原点，已翻转 y 轴）。
- **证据**：`testSaveAfterRecognitionAddsCard` 断言 `edit-card-image` 与 `ocr-highlight-count` ✅；
  `S05-confirm-form-c01.png` 显示 12 处高亮。

## 4. P1：详情页缺原图与识别原文（C F4）

- **问题**：详情只显示校正后的图，没有原图，也看不到 OCR 原文。
- **改动**：详情页新增「名片原图」（点按全屏查看）与折叠「识别原文」；校正图保留。
- **证据**：`testSaveAfterRecognitionAddsCard` 断言 `detail-original-image` ✅；
  `S06-after-save-detail.png`。

## 5. P1：识别错误（A-1、B #3）

| 子问题 | 根因 | 规则 | 测试 |
| --- | --- | --- | --- |
| `Adaress:` 整行进地址 | 英文标签精确匹配失败 | 带冒号英文标签 Levenshtein ≤1（长度 ≥8 时 ≤2）；无冒号粘连标签增加词边界 | `testFuzzyEnglishAddressLabelIsRecognized`、`testFuzzyLabelDoesNotMatchUnrelatedLongWord` |
| `contacto1` vs `contact01` | 无字符混淆纠错 | 局部部分：o/O→0、l/I→1（两侧数字必换；`o` 右侧数字且前缀 ≥6 且此前无数字时也换） | `testEmailLocalPartOConfusableIsCorrected`、`testEmailLocalPartConfusableDoesNotCorruptRealWords` |
| `.eau.cn` → `.edu.cn` | 无域名纠错 | 已知域名标签距离 1 且候选唯一才纠正；邮箱与网址都适用 | `testEmailDomainLabelIsCorrected`、`testWebsiteDomainLabelIsCorrected`、`testDomainCorrectionLeavesUnknownDomainUntouched` |

**证据（端到端）**：同为 iOS 27.2 的未修改 HEAD 基线把 C01 网址识别成
`www.example.eau.cn`；返修后为 `www.example.edu.cn`。B 层同机基线 414/440 → 返修后 415/440，
唯一逐卡变化就是 C01。

## 6. P1：号码重排、末四位搜不到（A-2）

- **根因**：`normalizePhone` 在第一个空格处切分，把 `+1202 …` 的国家码当成 1202。
- **改动**：已知国家码表（852/886/65/81/86/44/…/1）识别边界；
  10 位本地号按 3-3-4，其余每 3 位一组，与数据集 Ground Truth 一致。
  搜索侧同时做数字归一化：`0105`、`2025550105`、`202 555 0105` 都能匹配 `+1 202 555 0105`。
- **证据**：`testPlusOneNumberUsesKnownCountryCode`、`testOtherKnownCountryCodeKeepsCode`、
  `CardStoreTests.testSearchNormalizesPhoneDigits` ✅。

## 7. P1：保存后回名片夹而不是详情（A-5、B #4）

- **改动**：`CardEditView` 增加 `onSaved` 回调；`CardListView` 持有 `NavigationPath`，
  保存后关闭 sheet、显示「已保存」提示并 push 新名片详情。
- **证据**：`testSaveAfterRecognitionAddsCard` 断言保存后直接出现 `名片详情` 与 `detail-name` ✅。

## 8. P1：空标签筛选无法清除（C F5）

- **根因**：`SearchEmptyView` 作为 overlay 铺满 List，盖住筛选横幅。
- **改动**：筛选横幅移出 List；空视图内增加「清除筛选」按钮（`empty-clear-tag-filter`）。
- **证据**：`CardListUITests.testEmptyTagFilterCanBeCleared` ✅。

## 9. P2：首页/名片夹缺底栏、日期分组、缩略图（B #5）

- **已完成**：列表按 `createdAt` 日期分组（今天/昨天/日期），行首显示
  `processedImagePath` 缩略图，无图时回退姓名首字母。
- **未做**：参考应用的底栏「首页 / 名片夹 / 中央拍摄 / 企业 / 我的」。本项目规格 §1.2
  明确不复刻企业、会员、云同步等模块，单独引入只有两个空 Tab 的底栏会制造不存在的功能；
  因此保留单一名片夹导航，扫描入口在导航栏与空状态。此条按「部分修复」如实记录。
- **证据**：列表/搜索/标签 UI 用例全部回归通过；截图 `S01`–`S04`。

## 10. P2：报告 A「其他观察」两条

| 问题 | 改动 | 测试 |
| --- | --- | --- |
| VCF 的 `NOTE` 总是写 OCR 原文 | 只导出用户填写的备注；OCR 原文仅留在 `rawOCRText` 内部证据 | `testRawOCRTextIsNotExportedAsNoteWhenNotesAreEmpty` ✅ |
| 左滑删除立即生效，详情删除有确认 | 左滑改为记录待删除名片，弹窗确认后才调用 store | 现有删除用例回归 ✅ |

## 11. 一致性（报告之间的结论差异）

- 报告 A 能导入、B 空白，是构建/系统版本差异；B #1 的根因在代码层成立（控制器嵌在视图层级），
  已在 iOS 27.2 复现并修复。
- 本次在 **iPhone 18 Pro / iOS 27.2 / 简体中文 / 浅色** 下把三份报告的复现步骤各走了一遍：
  - 照片库导入 → `S08` 系统选择器；
  - 识别完成 → `S05` 卡面 + 高亮 + 原文 + 字段；
  - 保存 → `S06` 详情（不再回列表）；
  - 空标签筛选 → 空视图「清除筛选」；
  - 详情删除、VCF 导出、搜索末四位 → 自动化用例。

---

## 12. 回归结果与证据索引

| 项 | 结果 |
| --- | --- |
| `CamCardCloneTests` | 57/57 |
| `CamCardDataTests` | 14/14 |
| `CamCardCloneUITests` | 16/16 |
| 合计 | **87/87** |
| B 层端到端 | 40/40；415/440 = 94.3%；虚构 0；同机未修改基线 414/440 = 94.1% |

- 日志：`build/build.log`、`build/test-full.log`、`build/test-red.log`、`build/ocr-accuracy-report.md`
- 截图：`docs/ui-screenshots/rework-2026-12-10/`（S01–S09）
- 规格：`docs/spec.md` §3、§4.1–§4.9、§9
- 测试映射：`docs/test-suite.md` §1.1
- 协作记录：`docs/ai-collaboration-log.md` §2.27

## 13. 仍需人工完成

1. 真机相机拍摄、系统相册选图手势、首次权限弹窗（模拟器无法自动化）；
2. 参考应用底栏的信息架构是否纳入下一版（当前按 §1.2 不复刻）；
3. 提交/推送需用户确认；本轮未执行 `git push`。
