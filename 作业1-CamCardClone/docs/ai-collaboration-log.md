# TRAE 会话记录（AI 协作记录 · Incremental Development Log）

> 工具：TRAE（AI 编程助手）。协作方式不变：**SDD 增量开发**——
> 每个需求先写进 `docs/spec.md`，再把 Prompt 限定在单个模块、单个接口内，改完必须跑回归。
> 依据作业 §16：禁止「一个 Prompt 生成整个名片 App」，必须做到
> **AI Context Control + Incremental Development + Regression Protection**。
> 课程要求提交 AI 聊天记录；本文档如实记录两段工具的使用，不伪造 TRAE 会话。

- 记录周期：Week 1 – Week 7（Week 7 为同学审核反馈返修，按增量记录，不按日期堆砌）
- 回归基线：`swift test`（Windows，领域层 + 数据层）与 `scripts/run-tests.sh`（macOS 模拟器全量）
- 原则：**没有跑过的测试不写「通过」**。模拟器/CI 结果以运行记录为准，见 §6。

---

## 0. 为什么不是「一个 Prompt 生成整个 App」

作业 §16 明确了反面做法：

> 不允许：「请使用 SwiftUI 帮我完整复刻名片全能王。」然后直接接受 AI 生成整个系统。

本项目的实际做法与之相反：

| 维度 | 反面做法 | 本项目做法 |
| --- | --- | --- |
| 范围 | 一次生成整个 App | 一次只动一个模块/一个接口（见 §2 表格） |
| 上下文 | 把所有代码丢给 AI | 先给规格 + 现有接口 + 已通过的用例，要求「不得修改 XX」 |
| 验证 | 看截图「像不像」 | 每次改完跑全量回归；确定性行为必须有测试断言 |
| 数据 | 直接上真实名片 | 只用合成名片 + Ground Truth |
| 结果 | 看起来能跑 | 20 个确定性场景可追溯到具体测试（`docs/test-suite.md`） |

### 0.1 反例检查清单（每次提交前自检）

- [ ] 本次 Prompt 是否只涉及一个模块或一个明确接口？
- [ ] Prompt 是否明确列出了「不允许修改」的既有部分？
- [ ] 改完后是否运行了全量测试，而不只运行新用例？
- [ ] 新行为是否先写进了 `docs/spec.md`（或已有规格条目）？
- [ ] 是否有任何字段是 AI「推断」出来的而不是名片上出现的？（§8 硬约束）

---

## 1. 协作流程（每个增量都走这五步）

```text
规格（spec.md 的一句话条目）
   ↓
Prompt（限定范围 + 给出接口 + 给出已验证用例）
   ↓
TRAE 实现（只改允许的文件）
   ↓
人工审查（逐行读 diff；对照规格与 §8 不编造）
   ↓
回归（本地 swift test → 模拟器全量 → CI）
```

人工审查不是走形式。Week 4 的字段解析是概率性 AI 输出与可靠软件数据的分界线，
这里的人工核对比例最高（每个字段都要对照名片原文）。

---

## 2. 增量记录

> 每条格式：**用户 · Prompt（实际使用的请求）→ TRAE · 修改范围 → 人工验证 → 回归结果**。

### 会话 2.1 · 工程骨架

> 时间：Week 2 · 工具：TRAE

**用户 · Prompt**
> 根据 docs/spec.md 的目录结构和数据模型，生成 XcodeGen 工程定义 project.yml 与
> App 入口、AppEnvironment。只创建目录与空壳视图，不要实现 OCR、不要实现解析器。
> 要求：iOS 16.0 部署目标，单 App target，Debug 开启 ENABLE_TESTABILITY，
> 所有页面预留 Accessibility Identifier。

**TRAE · 修改范围**：`project.yml`、`CamCardClone/App/*`、空的 Features 目录结构。

**人工验证**：工程能生成、空壳页面可导航；标识符与 spec.md §3 的表格一致。

**回归**：骨架阶段无测试；后续每个增量都以此工程为基线。

---

### 会话 2.2 · BusinessCard 数据模型与 CardStore

> 时间：Week 2 / Week 5 · 工具：TRAE

**用户 · Prompt**
> 现有 docs/data-model.md 已定义 BusinessCard Schema。请只实现 Models 与 Data 层：
> BusinessCard / Tag / ParsedContactFields，CardStore 的增删改查、搜索、标签关联、
> JSON 原子持久化、ImageStore 的相对路径。不得引入第三方依赖；日期用 ISO8601、
> 键排序；损坏存档按空存档处理。为每一类行为写 XCTest（不依赖 UIKit），
> 测试放在 CamCardDataTests/。

**TRAE · 修改范围**：`Domain/Models/*`、`Data/CardStore.swift`、`Data/ImageStore.swift`、
`CamCardDataTests/CardStoreTests.swift`（12 例）。

**人工验证**：逐条对照 `docs/data-model.md` 的派生属性与电话展示契约；
确认搜索按字面量而非正则（输入 `(` 不崩溃）。

**回归**：`swift test` 数据层 12/12 通过。

---

### 会话 2.3 · 字段解析器 BusinessCardFieldParser

> 时间：Week 4，最重要 · 工具：TRAE

**用户 · Prompt**（对应作业 §16 推荐的格式）
> 现有 OCRService 已能够返回 OCR 原始文本。请不要修改 OCRService 接口和现有 MVVM 架构，
> 仅实现 BusinessCardFieldParser，将 OCR 结果映射为 name、company、jobTitle、department、
> mobiles、officePhones、faxes、emails、websites、address、postalCode 等字段。
> 对于无法确认的字段必须返回 nil，不允许根据语义生成原图中不存在的信息。
> 显式标签值为「无 / 暂无 / n/a / -」时该字段必须为空，且后续启发式不得再填。
> 完成后针对 docs/test-cards 里的样例编写单元测试。

**TRAE · 修改范围**：`Domain/Parsing/BusinessCardFieldParser.swift`、`FieldExtractionRules.swift`、
`TextNormalizer.swift`、`CamCardCloneTests/FieldParserTests.swift`。

**人工验证**：
- 逐条对照作业 §7.5 的 8 个必填字段与 4 个可选字段；
- 检查「无网站不得虚构网站」的实现是否真的在标签层拦截（不是在后处理里删）；
- 检查未分类行是否被保留而不是被强行归类。

**回归**：新增 23 例全部通过；已有的数据层用例不受影响。

**用户 · 周内第一次纠错 Prompt**（Week 4 的典型问题）
> 目前字段解析中，大部分英文名片会把公司名错误识别为姓名（例如把
> "ABC Technologies Inc." 填入 name）。请分析原因，只修改字段分类规则，
> 不改变 BusinessCard 数据模型、OCRService 和现有已经通过的测试。
> 修改完成后重新运行全部测试。

**TRAE · 修改范围**：仅 `FieldExtractionRules.swift` 的姓名/公司判定顺序与后缀词表
（Ltd / Inc / LLC / Co / 有限公司 / 集团 等）；未改模型、未改 OCR。
**人工验证**：用 C07/C09/C21 三张英文/双语样例对照 Ground Truth 确认修复且未回归。
**回归**：全量 `swift test` 通过；新增 C21 的固定样例用例防复发。

---

### 会话 2.4 · 数据集与 Ground Truth

> 时间：Week 1 / Week 3 · 工具：TRAE

**用户 · Prompt**
> 编写 scripts/make_test_cards.py，生成 41 张合成名片（40 张用于字段准确率 + 1 张空白异常卡），
> 每张输出 flat / tilt / rotate / shadow 四个变体，并生成 ground-truth.json。
> 所有数据必须是虚构的（example.com、555/138 0000 号段），不得使用真实人名或电话。
> 号码展示格式必须与 BusinessCardFieldParser.normalizePhone 完全一致：
> 需要把同一套规则复刻到 Python 的 display_phone。另写 verify_test_cards.py 做静态校验。

**TRAE · 修改范围**：`scripts/make_test_cards.py`、`scripts/verify_test_cards.py`、
`docs/test-cards/*`（41 张 × 4 = 164 张 PNG + README + Ground Truth）。

**人工验证**：抽查 C01/C03/C31/C41 的原图与 Ground Truth 逐字段一致；
确认没有真实个人信息；确认 tilt/rotate/shadow 是「同一张名片的不同拍摄条件」而不是四张不同名片。

**回归**：`python scripts/verify_test_cards.py` 通过（41 张 / 164 图像 / Ground Truth 40 条）。

---

### 会话 2.5 · Vision OCR 与图像校正

> 时间：Week 3 · 工具：TRAE

**用户 · Prompt**
> 实现 OCRService：使用 Vision VNRecognizeTextRequest（accurate、语言 zh-Hans + en-US、
> minimumTextHeight 0.01），返回完整原始文本、逐块置信度与归一化包围盒。
> 另实现 CardImageCorrector：VNDetectRectanglesRequest 检测名片四边形 →
> CIPerspectiveCorrection；检测不到时回退整图，不得让流程失败。
> 不要接入 UI；只实现服务层和可在模拟器上运行的测试（C01_flat / C03_tilt）。

**TRAE · 修改范围**：`Services/OCR/OCRService.swift`、`Services/Vision/*`、
`CamCardCloneTests/OCRServiceTests.swift`、`ImageCorrectionTests.swift`。

**人工验证**：阅读代码确认没有把识别文本用于任何「补全」；
确认回退路径会保留原图而不是返回空；确认测试用的是真实生成的 PNG。

**回归**：Vision/校正用例在 iOS 模拟器执行（CI）；Windows 上按平台条件编译为空。

---

### 会话 2.6 · 扫描 → 确认 → 保存 UI

> 时间：Week 2 / Week 4 / Week 5 · 工具：TRAE

**用户 · Prompt**
> 实现 ScannerView 的状态机：选择页 → 拍摄/相册 → 识别中 → 失败（重试/手动录入）/ 成功（确认表单）。
> 复用现有 OCRService 与解析器，不得修改它们的接口。确认表单 CardEditView 要覆盖全部字段，
> 多值字段每行一个；所有字段为空时保存按钮禁用。保存走 CardStore。
> Debug 下支持 -scanFixture 注入合成名片，走完全相同的识别代码路径。

**TRAE · 修改范围**：`Features/Scanner/ScannerView.swift`、`Features/CardDetail/CardEditView.swift`、
`App/LaunchOptions.swift`、少量 `AppEnvironment` 装配。

**人工验证**：确认「注入」只替换图像来源，识别链路没有被测试专用分支绕过；
确认取消不落库；确认空表单不可保存。

**回归**：单元测试不受影响；UI 路径由 `ExceptionPathUITests` 覆盖（模拟器 / CI）。

---

### 会话 2.7 · 名片夹、详情、搜索、标签、删除、导出

> 时间：Week 5 · 工具：TRAE

**用户 · Prompt**
> 实现名片夹列表（空状态、标签筛选横幅、搜索）、详情页、标签管理、编辑/删除/导出。
> 搜索复用 CardStore.search，不要新增第二套过滤逻辑；导出复用 VCardExporter，
> 不得在 UI 里拼接 vCard 文本。删除必须有确认弹窗。逐页补齐 spec.md §3 的标识符。

**TRAE · 修改范围**：`Features/CardList/*`、`Features/CardDetail/CardDetailView.swift`、
`Features/Tags/*`、`Services/Export/VCardExporter.swift`、`VCardExporterTests.swift`。

**人工验证**：逐字段核对 vCard 映射与转义；确认删除标签不删名片；
确认详情页空字段不显示行。

**回归**：导出 6 例 + 数据层用例通过。

---

### 会话 2.8 · UI 测试与 CI

> 时间：Week 5 / Week 6 · 工具：TRAE

**用户 · Prompt**
> 为 T01、T13–T19 编写 XCUITest（CardListUITests），使用 -seedSampleCards 固定示例数据，
> 不依赖网络与真实个人信息。注意模拟器中文 typeText 不可靠，全部输入用 ASCII。
> 分享面板的断言只验证「面板出现」与关闭后回到详情页，不去点具体分享渠道。
> 不得修改被测 UI 的标识符来迎合测试。

**TRAE · 修改范围**：`CamCardCloneUITests/CardListUITests.swift`、`project.yml` 的 UI 测试 target 与
fixture 复制脚本、`.github/workflows/ci.yml`。

**人工验证**：逐条核对每个用例断言的场景编号；确认没有「只点一下不断言」的空测试；
确认 CI 只跑真实命令、失败会保留日志与 xcresult。

**回归**：首次 CI 运行结果见 §6（未运行前不写「通过」）。

---

### 会话 2.9 · 首次 CI 前的预检修正

> 时间：Week 5 / Week 6 · 工具：TRAE

**用户 · Prompt**
> 在首次推送 CI 之前，对全部 UI 路径、展示层与构建配置做一次静态审查。
> 只修复会导致确定性场景失败或构建失败的问题：iOS 16 同一视图多个 .sheet / .alert 的呈现冲突、
> UI 测试之间的存档污染与元素类型误用、手动录入取消后未返回名片夹、
> AppEnvironment 未转发 CardStore 的变化、构建脚本复制 fixture 时的沙箱限制、
> Ubuntu 24.04 系统 Python 的 PEP 668 限制。
> 不新增功能、不改无障碍标识符、不改解析器与 vCard 导出。
> 可以抽成纯逻辑的部分必须补单元测试；其余改动只能由首次 CI 运行验证，不得提前标「通过」。

**TRAE · 修改范围**：
- `CardDetailView`：两个 `.sheet` 合并为单一 `ActiveSheet` 枚举；删除确认与导出失败合并为单一
  `.alert(alertTitle, isPresented:)`——标题由 `alertTitle` 在渲染时计算（"删除这张名片？" / "导出失败"），
  消息由 `alertMessage` 提供（"删除后无法恢复" / 导出错误描述），按钮文案保持规格不变（删除 / 取消 / 好）。
- `ScannerView`：sheet 的关闭判断抽成 `Domain/Scanning/ScannerDismissal.swift` 纯逻辑，
  新增 `ScannerDismissalTests`（4 例）。
- `AppEnvironment`：订阅 `store.objectWillChange` 并转发给观察它的视图。
- `CardListUITests.testFirstLaunchShowsEmptyState`：启动参数改为 `-resetStore`——用例按字母序执行，
  前面的导出用例会留下存档，原写法测到的不是「首次启动」。
- `ExceptionPathUITests`：`empty-state-title` 挂在 `Text` 上，查询从 `buttons` 改为 `staticTexts`（3 处）。
- `project.yml`：仅 App target 设置 `ENABLE_USER_SCRIPT_SANDBOXING: NO`，fixture 复制脚本未声明输入文件。
- `.github/workflows/ci.yml`：PyYAML 安装改用 `actions/setup-python@v5` 提供的 Python。
- `.gitignore`：排除作业原始 docx、Python 缓存与 XcodeGen 生成物。

**人工验证**：
- 逐条对照 T01/T11/T13/T14/T16/T17/T19/T20 的断言，确认是为修复行为缺陷而改，
  不是为了「让测试变绿」削弱被测 UI；
- 确认合并后的删除弹窗仍是「确认后才删除」；iOS 16 的 `.alert(_:isPresented:)` 标题取自渲染时计算的
  `alertTitle`，因此在 UI 测试中用 `app.alerts.firstMatch` 定位弹窗，并以「删除（destructive）/ 取消」两个按钮
  作为「确认弹窗已出现」的判据，再点击删除——按钮角色与文案都能由自动化验证，标题文本不做脆弱匹配；
- 确认 `ScannerDismissal` 的三种组合都有断言，包括「识别失败且未打开表单时保留扫描页」。

**回归**：`swift test` 由 44 例增至 **48/48 通过**（新增扫描关闭规则 4 例）；
`python scripts/verify_test_cards.py` 仍为 41 张 / 164 图像。
展示层与 CI 配置的修改没有本地运行环境，状态仍是 ⏳，只由首次 CI 运行给出结论。

---

### 会话 2.10 · Vision 端到端准确率报告

> 时间：Week 3 · 工具：TRAE

**用户 · Prompt**
> 作业 §5 要求概率性 OCR 效果用 30–50 张合成名片 + Ground Truth 做端到端评价。请在现有 VisionOCRService
> 与 BusinessCardFieldParser 之上新增一个只在模拟器运行的测试 VisionAccuracyTests：对 docs/test-cards/images
> 的 40 张 flat 图像执行真实 Vision 识别，保存原始 OCR 文本、解析字段、Ground Truth 与逐字段判定，
> 产出 build/ocr-accuracy-report.md 与 .json；聚合字段级准确率、有值召回、缺失字段精度、虚构数、名片级全对率。
> 不得修改 OCRService、解析器与数据模型；不得在测试里为准确率设置通过阈值（概率性结果原样记录），
> 只对「40 张全部识别完成」与「虚构 = 0」（§8 硬约束）做断言。CI 中用 -only-testing 单独运行并上传工件，
> 主测试运行中用 -skip-testing 跳过它，避免重复执行。

**TRAE · 修改范围**：`CamCardCloneTests/VisionAccuracyTests.swift`（新增）、
`.github/workflows/ci.yml`（B 层步骤 + Step Summary + 工件）、`scripts/run-tests.sh`（本地同款步骤）、
`docs/ocr-accuracy.md` §4.2 的实现状态说明、`docs/test-suite.md` 的用例索引。

**人工验证**：
- 确认报告结构覆盖 §4.2 的五步流程（原始文本、解析字段、Ground Truth、逐字段判定、人工归因入口）；
- 确认测试只读 Ground Truth，不写回、不调用任何「补全」逻辑；
- 确认准确率指标只记录、不设通过阈值——概率性结果不能靠调断言来「变绿」；
- 对照 `layoutText` 与 `rawOCRText` 区分「OCR 识别错误」与「规则归类错误」。

**回归**：Windows `swift test` 仍 48/48（该文件在非 Apple 平台按条件编译为空）；
真实数字以 CI 运行产物（`ocr-accuracy-report` 工件）为准，未运行前 `docs/ocr-accuracy.md` §5.2 保持「待运行」。

---

### 会话 2.11 · 首轮 CI 结果驱动的测试修复

> 时间：Week 6 · 工具：TRAE

**用户 · Prompt**
> 首次 CI 运行（运行 2）显示：静态检查通过、编译通过，XCTest 42 + 12 全部通过，异常路径 UI 4 例全部通过；
> 但 `CardListUITests` 8 例中 5 例失败，失败点全部在点击详情页工具栏菜单 `detail-menu`：
> XCUITest 先执行 AX scroll-to-visible，报 `kAXErrorCannotComplete`，计算出的点击点为 {-1, -1}。
> 只改测试，不改被测 UI：不改菜单结构、不增删无障碍标识符、不删除或放宽任何场景断言。
> 另外：为 B 层评价补充 Ground Truth 字段计数契约断言（有值 248、空 192），
> 数据集变化导致评价分母漂移时必须显式失败；并补充 T12「识别 → 确认 → 保存 → 出现在列表」的端到端用例。

**TRAE · 修改范围**：
- `CardListUITests`：新增 `openCardMenu(_:)` 辅助函数，用
  `coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()` 绕过 AX 滚动步骤，
  并等待菜单项「编辑」出现；5 个受影响用例的后续断言保持原样。
  另为 `testDetailShowsAllSavedFields` 增加「旧名片可能在屏幕下方」的滚动兜底
  （`scrollToBottom` 只在目标行不可点击时执行，不断言滚动本身）。
- `VisionAccuracyTests`：新增 `presentChecks == 248`、`absentChecks == 192` 两条结构断言。
- `ExceptionPathUITests`：新增 `testSaveAfterRecognitionAddsCard`（T12：`-scanFixture C01` → 确认表单
  → 保存 → 列表出现 `card-row-朱宏明` → 详情显示姓名）。

**人工验证**：
- 确认 `openCardMenu` 只改变「怎么点到菜单」，没有改变「点到了什么、之后断言什么」；菜单本身仍由用户可点击验证；
- 确认 B 层新增断言只校验评价结构（分母），没有为准确率设置及格线；
- 确认保存用例断言的是真实 OCR 结果进入表单并落库，没有用测试分支绕过识别链路。

**回归**：Windows `swift test` 仍 48/48；UI 修复与 B 层报告的真实结果以第三轮 CI 运行为准，
在运行完成前本文与 `docs/test-suite.md` 均不写「通过」。

---

### 会话 2.12 · CI 运行 3 的模拟器缺失与环境修复

> 时间：Week 6 · 工具：TRAE

**用户 · Prompt**
> CI 运行 3 在 `build-for-testing` 阶段失败，日志为
> `Unable to find a device matching the provided destination specifier:
> { platform:iOS Simulator, OS:18.5, name:iPhone SE (3rd generation) }`，
> 该 scheme 的可用目的地只剩 macOS「My Mac」与两个占位符（Any iOS Device / Any iOS Simulator Device）。
> 运行 1、2 与本轮使用同一镜像（macos-15-arm64 / 20261028.0489.1 / Xcode 16.4）且设备正常，
> 因此这不是代码、测试或目的地写法的问题，而是镜像自带的 CoreSimulator 预置设备在部分机器上没有注册
> （与 actions/runner-images#12948 记录的偶发现象一致）。
> 只改 CI：构建前用 `xcrun simctl` 显式创建 iPhone SE (3rd generation) / iOS 18.5 模拟器，
> 后续所有 xcodebuild 步骤改为按该设备 UDID 选取目标；不改 App 代码、不改测试、不调整任何断言。

**TRAE · 修改范围**：`.github/workflows/ci.yml`
- env 中整条 `DESTINATION`（name + OS）改为 `SIM_RUNTIME: "18.5"`；
- 新增「准备模拟器」步骤：`simctl list runtimes` 刷新运行版本列表 → 校验 iOS 18.5 运行版本存在
  （缺失时显式报错，而不是等到构建阶段才失败）→
  `xcrun simctl create "CamCardClone-CI" com.apple.CoreSimulator.SimDeviceType.iPhone-SE-3rd-generation
  com.apple.CoreSimulator.SimRuntime.iOS-18-5` → UDID 写入 `$GITHUB_ENV`；
- `build-for-testing`、主测试、B 层报告三处 `-destination` 统一改为 `id=$SIM_UDID`。

**人工验证**：
- 对照运行 3 日志确认失败点与可用目的地列表，排除编译与测试代码问题；
- 确认「缺运行版本」与「缺设备」分开处理：前者属于镜像能力缺失，直接报错；后者每次运行自愈；
- 确认没有跳过或放宽任何用例，B 层与 UI 用例的执行范围不变；
- 本地对 workflow 做 YAML 解析与 shell 语法检查，真实效果由第四轮 CI 运行验证（不提前写「通过」）。

**回归**：本机无 macOS/CoreSimulator，该修复只能由 CI 验证；`swift test` 48/48 不受影响。
第四轮运行结果记录于 §8。

---

### 会话 2.13 · CI 运行 4 的 workflow 表达式修复与 actionlint 门禁

> 时间：Week 6 · 工具：TRAE

**用户 · Prompt**
> CI 运行 4 在推送后立刻结束：API 中 `status=completed`、`conclusion=failure`，但 job 数为 0，
> `created_at` 与 `updated_at` 完全相同（18:56:56Z → 18:56:56Z），说明 workflow 在启动任何 job
> 之前就被 GitHub 拒绝，不是构建或测试失败。与运行 3 的提交对比，本次只把 job 名称从固定文本
> 改成了 `iOS 构建与测试（iPhone SE 3rd gen / iOS ${{ env.SIM_RUNTIME }}）`。
> 只改 CI 定义：把 job 名称恢复为字面量；并在 static job 中加入 actionlint 检查，
> 让这类「YAML 能解析、GitHub Actions 表达式不合法」的错误在推送前被本地与 CI 双重拦下。
> 不改 App 代码、不改测试、不调整任何断言。

**TRAE · 修改范围**：`.github/workflows/ci.yml`
- job 名称改回字面量 `iOS 构建与测试（iPhone SE 3rd gen / iOS 18.5）`，并注释原因：
  `jobs.<id>.name` 只允许 `github` / `inputs` / `matrix` / `needs` / `strategy` / `vars` 上下文，
  `env` 不可用；
- 新增 `ACTIONLINT_VERSION: "1.7.12"`；
- static job 在 YAML 解析之后新增 actionlint 步骤：下载官方 Linux amd64 发行包并执行，
  `-shellcheck="" -pyflakes=""` 关闭镜像中未安装的外部检查器。

**人工验证**：
- 在本地 Windows 下载 actionlint 1.7.12 复现问题：原文件报
  `jobs.build-and-test.name:60:61: context "env" is not allowed here`，修复后 exit 0；
- `yaml.safe_load` 在修复前后都能解析成功——证明只看 YAML 语法发现不了此类问题，
  这是把语义检查加入 static job 的直接原因；
- 确认 actionlint 只校验仓库内的 workflow 文件，不读取、不上传任何密钥或凭据。

**回归**：仅 CI 定义变化，`swift test` 48/48 不受影响；真实效果由第五轮 CI 运行验证，
运行完成前不写「通过」（§8 第 5 行）。

---

### 会话 2.14 · CI 运行 5 的 UI 失败归因与解析器粘连标签修复

> 时间：Week 6 · 工具：TRAE

**用户 · Prompt**
> 运行 5 是首次跑通全链路的一轮：static ✅、编译 ✅、B 层准确率 ✅、异常路径 UI 5/5。
> 但 `CardListUITests` 3 例失败（编辑姓名、编辑后重启保持、标签创建/筛选/删除），
> B 层暴露 C02/C03 两个解析错误。要求：先从工件与 XCTest 日志定位真实原因再改，
> 不允许为了让测试变绿而放宽断言；只改测试与解析器，不降低任何验证强度。

**证据（全部来自运行 5 下载的工件，未推测）**：
- 编辑类用例：XCTest 日志 19:04:51 的无障碍快照显示 `field-name` 的 value 是
  `David Chen` 且键盘焦点在其中；19:04:52.594 的失败信息显示期望值变成了
  `David Chen Jr.David Chen`。即**第二次 `.tap()` 落在已聚焦的输入框上**时，
  XCUITest 先做 AX scroll-to-visible 并失败（`kAXErrorCannotComplete` 系列），
  焦点停留在原位置，逐字符删除大部分被吞掉，新文本被追加到旧文本末尾，
  表单最终保存了「新旧拼接」的名字。详情页忠实显示了存档中的值，**不是展示层问题**。
- 标签用例：失败时的无障碍快照中完全没有 `Conference` 按钮，而编辑表单其他控件都在——
  标签 Section 是表单最后一个 Section，在 iPhone SE（375×667）上位于首屏之下，
  `.tap()` 不会自动滚动。
- B 层：C02 的原始 OCR 是 `地址北京市海淀区中关村大街1号`、C03 是 `部门研发中心`，
  字符全部正确，只是标签与值之间没有分隔符，旧规则把整串当成了字段值。

**TRAE · 修改范围**：`CamCardCloneUITests/CardListUITests.swift`、
`CamCardClone/Domain/Parsing/BusinessCardFieldParser.swift`、
`CamCardCloneTests/FieldParserTests.swift`
- UI 测试新增 `replaceText(in:original:with:)`：点击一次获得焦点后，用长按拖拽**选中整段文本**
  （短文本从左拖过行尾，长文本反向再拖一次），再键入新值——键入会替换选区；
  不再对已聚焦输入框二次 `.tap()`。结尾用 `XCTAssertNotEqual` 兜底确认内容确实被替换。
- UI 测试新增 `scrollToVisible(_:in:maxSwipes:)`：标签用例先滑动到标签按钮 `isHittable` 再点击。
- 测试的**断言全部保持原样**：仍然是「详情页显示新姓名、列表出现新行、旧行消失」、
  「重启后修改保持」、「删除标签后名片仍在」。
- 解析器新增 `matchGluedLabel`：在显式标签阶段之后尝试切分无分隔符的「标签+值」行，
  只对 `department` / `address` 生效，且剩余部分必须**本身满足该字段判定**；
  姓名/公司不参与。新增 3 例单测（C02/C03 真实 OCR 文本 + `地址不详`/空剩余值的不过度切分保护）。

**被否定的假设（记录在此以免重复踩坑）**：
- 最初怀疑「iOS 18 对 `detail-name` 的无障碍快照过期」，并曾临时给编辑表单的
  `TextField` 加 `.accessibilityLabel`；日志证据出现后**该实验已完整回退**，
  `CardEditView` 本轮零改动。详情页展示的是存档真实值，问题在输入环节而非展示环节。

**人工验证**：
- 本地 `swift test`（Windows 11 / Swift 6.4.2，需设置 `SDKROOT` 指向 Windows.sdk）
  51/51 通过（领域 39 + 数据 12），其中 `FieldParserTests` 26 例；
- 用 Python 参考实现复跑 A 层数据集仍为 440/440、虚构 0；用运行 5 的真实 OCR 文本
  离线重放新解析器，C02/C03 两处错误消失；
- 修复未改任何被断言的界面元素标识符与文案。

**回归（运行 6 真实结果）**：解析器改动只影响「无分隔符标签行」的归类，A 层 40 张数据集与全部既有单测不变；
B 层在运行 6 中 C02/C03 两处错误消失，字段级 427→429/440、整卡 29→31/40。
UI 侧：`testTagCreateFilterAndDelete` 运行 6 通过（89.438 s）；
两例编辑用例仍失败——不是本轮改动引入的，而是 2.14 的拖拽选区方案在 CI 上键入前等待 App 空闲
超过 60 s（详见 §2.16），已在下一次改动中替换输入方式。

---

### 会话 2.15 · Week 6「UI 截图对比」的取证与导出

> 时间：Week 6 · 工具：TRAE

**用户 · Prompt**
> 阶段二交付清单有一项「UI 截图对比」。要求：关键页面（空状态、详情、搜索、标签筛选、
> 确认表单、保存后的列表、相机权限拒绝）在真实模拟器运行时留下截图作为验收证据；
> 截图必须来自实际运行、可导出、不与被测 UI 耦合；不改任何界面代码与断言，
> 不引入新的测试依赖。

**TRAE · 修改范围**：`CamCardCloneUITests/UIEvidence.swift`（新增）、
`CamCardCloneUITests/CardListUITests.swift`、`CamCardCloneUITests/ExceptionPathUITests.swift`、
`.github/workflows/ci.yml`、`scripts/run-tests.sh`
- 新增 `UIEvidence.capture(_:_:)`：用 `XCTAttachment(screenshot:)` 截取当前界面，
  `lifetime = .keepAlways` 保证**通过用例的截图也保留**（默认只在失败时保留）；
  截图名称统一为 `S01`–`S07`（ASCII，便于导出文件名稳定）。
- 7 处截图挂在既有用例的**已验证状态之后**（例如详情页断言完字段再截图），
  不新增用例、不改断言、不调整元素标识符。
- CI 新增「导出 UI 截图」步骤：`xcrun xcresulttool export attachments --path build/TestResults.xcresult
  --output-path build/ui-screenshots`，上传工件 `ui-screenshots`（保留 30 天）；
  失败工件 `build-logs-and-results` 同时包含截图目录。
- 本地 `scripts/run-tests.sh` 在测试结束后执行同样的导出，输出到 `build/ui-screenshots/`。

**人工验证**：
- 本地可用 actionlint 1.7.12 校验修改后的 workflow（exit 0）；
- 本地 `bash -n scripts/run-tests.sh` 语法检查通过；
- 本机无 Xcode，截图内容与导出动作只能在 CI 上真实产生——完成前不写「已验证」。

**回归**：仅测试侧与 CI 定义变化；真实结果由下一次 CI 运行验证（§8 第 7 行）。
截图与用例同源，任何 UI 回归都会同时反映在断言与截图上。

**运行 6 暴露的问题（§2.16 修复）**：运行 6 在本节改动提交之前就已完成排队，
因此不含截图步骤；截图的首次真实产出与导出验证在运行 7。

**运行 7 的真实结果**（[41279949458](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41279949458)，commit `c499448`）：
- 「导出 UI 截图」步骤日志 `PNG 数量：       7`，工件 `ui-screenshots` 已上传
  （artifact ID `13073381577`，467 225 B，保留 30 天）；
- 7 张截图全部来自**通过**的 UI 用例（13/13 全绿），来源用例与截图编号的对应关系见
  `docs/ui-screenshot-comparison.md` §2 的清单表（`manifest.json` 保留导出的 UUID 文件名）；
- 逐张目视核对 35 项：30 ✅、5 ⚠️（均为「静态截图看不到」的说明）、0 ❌；
- 7 张 PNG 与 `manifest.json` 已按原字节复制进 `docs/ui-screenshots/`，新增
  `scripts/verify_ui_screenshots.py` 做结构校验（7 张齐全、来源用例一致、750×1334），
  已在本机用运行 7 的工件真实运行通过（exit 0）；
- 对比文档：`docs/ui-screenshot-comparison.md`（含「截图能证明什么、不能证明什么」
  与 UI Golden Test 现状：运行时取证 + 结构校验 + 人工对比已做，像素级基线未实现）。

---

### 会话 2.16 · 运行 6 的编辑用例失败归因与输入方式替换

> 时间：Week 6 · 工具：TRAE

**用户 · Prompt**
> 运行 6：static ✅、XCTest 54/54 ✅、`ExceptionPathUITests` 5/5 ✅、
> `testTagCreateFilterAndDelete` ✅（§2.14 的滚动修复生效），但两例编辑用例仍失败。
> 要求：从 XCTest 日志定位真实原因；若 §2.14 的方案本身有问题就换掉它，
> 不通过放宽断言来变绿。同时把「UI 截图导出失败会让整个 job 标红」这一 CI 风险一并处理。

**证据（来自运行 6 的 job 日志，未推测）**：
- `testEditNameUpdatesListAndDetail` 的交互记录：`t=25.31s Type 'David Chen Jr.'`，
  直到 `t=85.35s App animations complete notification not received, will attempt to continue`
  才合成键入事件——**键入前的「等待 App 空闲」被拖了 60 s**。两次 `press(forDuration: 1.0)` 拖拽
  各自结束后，App 一直未报告空闲；60 s 超时后只键入了部分字符，详情页姓名与期望不符。
- `testEditsSurviveRelaunch` 失败于同一原因（两者的输入辅助函数相同）。
- 失败断言仍是被测功能本身的断言（详情页显示新姓名、重启后保持），未放宽。

**TRAE · 修改范围**：`CamCardCloneUITests/CardListUITests.swift`、`.github/workflows/ci.yml`
- 删除 §2.14 的 `replaceText(in:original:with:)`（两次长按拖拽选区），
  改为 `typeReplacing(_:expected:with:)`：点击一次获得焦点 → 读回 value 并断言等于保存值 →
  **坐标点击输入框尾部**把光标放到末尾（首次点击之后不再对控件 `.tap()`，不会触发 AX
  scroll-to-visible）→ 按字符数退格删光 → 直接键入新值。全程没有长按，不产生持续动画。
- 搜索用例继续使用 `clearText(in:)`（运行 6 中该用例通过，不改动）。
- CI「导出 UI 截图」步骤：`xcrun xcresulttool export attachments` 失败时输出 `::warning::`
  并跳过，不再让证据步骤把整个 job 标红（截图是周报证据，不是测试结论）；成功时额外打印 PNG 数量。

**本地验证**：
- `actionlint` 1.7.12 校验修改后的 workflow（exit 0，见 §4）；
- 修改只涉及测试辅助函数，不改变任何断言与界面标识符。

**回归**：输入方式替换只影响两例编辑用例的「如何输入」；其余用例不经过该函数。
真实效果由运行 7 验证（§8 第 7 行），运行完成前不写「通过」。

**运行 7 的真实结果**（[41279949458](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41279949458)，commit `c499448`，
结论 **success**，首次全绿）：
- `testEditNameUpdatesListAndDetail` ✅ 28.750 s（运行 5：25.639 s 失败，运行 6：99.747 s 失败）；
- `testEditsSurviveRelaunch` ✅ 24.658 s（运行 5：22.710 s 失败，运行 6：102.165 s 失败）；
- 用例时长从约 100 s 回落到约 25 s，说明「等待 App 空闲 60 s」的超时不再发生；
- 同一轮 `CardListUITests` 8/8（208.802 s）、`ExceptionPathUITests` 5/5（44.047 s），
  XCTest 45 + 12 全部通过，断言一条未改。

---

### 会话 2.17 · Week 6「UI 截图对比」文档与截图入库

> 时间：Week 6 · 工具：TRAE

**用户 · Prompt**
> 运行 7 已导出 7 张截图。把这些截图整理成可验收的「UI 截图对比」交付物：
> 说明每张截图来自哪次运行、哪个用例、对照哪条规格；写清楚截图能证明什么、不能证明什么；
> 截图文件入库以便复核；用脚本做结构校验；不要声称实现了像素级 Golden Test。

**TRAE · 修改范围**（`docs/ai-collaboration-log.md` 本身除外）：
- 新增 `docs/ui-screenshot-comparison.md`：证据来源、截图清单（UUID → 用例 → 规格）、
  六个一致性维度的证据表、逐张核对（35 项：30 ✅ / 5 ⚠️ / 0 ❌）、与参考 App 的对比边界、
  UI Golden Test 现状（像素级基线未实现，列为差距）；
- 新增 `docs/ui-screenshots/`：运行 7 的 7 张 PNG（原字节重命名）+ `manifest.json`（保留导出 UUID 文件名）；
- 新增 `scripts/verify_ui_screenshots.py`：校验 7 张截图齐全、来源用例与清单一致、PNG 有效且 750×1334；
- 更新 `docs/spec.md`（§7 截图证据引用、§9 第 8 条 UI Golden Test 差距）、
  `docs/test-suite.md`（运行 7 结果、T 行截图引用、§5 结果表）、`docs/ocr-accuracy.md`（§5.5 运行 7 复跑）、
  `README.md`（文档导航）；
- 更新 `scripts/run-tests.sh`（导出后调用结构校验，失败只告警）与 `.github/workflows/ci.yml`
  （把新脚本纳入 `py_compile` 预检；导出步骤在打印 PNG 数量后同样调用结构校验，失败输出
  `::warning::` 而不把 job 标红）。

**本地验证**：
- `python scripts/verify_ui_screenshots.py .tools/ci/run7-artifacts/ui-screenshots` → exit 0；
- `python scripts/verify_ui_screenshots.py docs/ui-screenshots` → exit 0（重命名后的入库副本同样可解析）；
- `python -m py_compile scripts/verify_ui_screenshots.py`、`bash -n scripts/run-tests.sh`、
  `actionlint` 1.7.12 对修改后的 workflow 均通过（exit 0）；
- 7 张截图逐张目视核对，核对项与结果全部写入 `docs/ui-screenshot-comparison.md` §5–§6。

**回归**：只新增文档、截图与校验脚本，不改 App 与测试代码；CI 的改动是 static job 多编译一个
Python 文件、build-and-test 的导出步骤多跑一次结构校验（纯本地文件检查，不增加依赖与耗时）。
提交推送为 `e28da4b` 后触发的 CI 运行 8（[41281795449](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41281795449)）
是本增量的独立回归：结论 success，XCTest 45 + 12、XCUITest 13/13、B 层 40/40（429/440 = 97.5%，
与运行 7 逐卡一致），截图导出 7 张，工件已重新上传，明细见 §8。

---

### 会话 2.18 · Week 6「T01–T20 验收报告」与「SDD 归档」

> 时间：Week 6 · 工具：TRAE

**用户 · Prompt**
> 依据作业 §17「20 个 Reference Test Scenarios 必须 100% 通过」与 §18 Week 6 交付清单，
> 把 T01–T20 逐条对应到测试用例与**真实运行证据**（运行链接、用例耗时、断言数），
> 形成验收报告。人工清单未执行的必须写「待执行」；「100% 可观察行为等价」要写明声明边界，
> 不得写成「与 CamCard 完全一致」。新增 docs/acceptance-report.md；同时按 SDD 流程把各阶段
> 工件归档成一个总目录（docs/sdd-archive.md，只收录真实存在、可复查的内容），
> 并在 README 与 test-suite.md 中引用。

**TRAE · 修改范围**（`docs/acceptance-report.md`、`docs/sdd-archive.md` 新建；`README.md`、
`docs/test-suite.md`、本文件 §3/§6 与本节）：

- 验收报告 8 节：验收结论 → T01–T20 逐场景表（用例名 + 运行 7 耗时 + 状态）→ 六个一致性维度
  （UI / 交互 / 状态 / 数据 / 异常 / 流程）的证据与声明边界 → 概率性功能的 §5 要求对照 →
  Week 6 交付物对照（作业 §18）→ 三轮回归结论 → 人工清单 0/10 与参考环境锁定表阻塞项 → 待办；
- T01–T20 表只引用运行 7（`41279949458`）的真实耗时与断言结果，未执行的 M1–M10 全部写「待执行」；
- 六个一致性维度的每一行都配了「不能证明的部分」，并明确对照片是本项目规格而非参考 App 截图；
- SDD 归档按「观察 → 规格 → 架构/实现 → 测试 → 差异分析 → 修订/回归 → 验收」组织，
  给出每个环节的工件位置与状态，未完成项（锁定表、人工清单、像素级基线、最终演示）单列 §4。

**本地验证**：纯文档增量，无代码与 CI 变更；表格数字逐条取自 `docs/test-suite.md` §1/§5 与
`docs/ui-screenshot-comparison.md` §5（已在运行 7 工件上核对）。核对 T04/T05 覆盖时审读了
`ScannerView.swift` 与 App 内全部「重拍」出现位置（仅 `OCRService.swift:41` 的错误提示文案），
确认拍摄后的「使用照片 / 重拍」位于系统 `UIImagePickerController` 界面、App 内无复核页，
据此在 `docs/spec.md` §4.2 与 §9 第 9 条补记该差距；T04/T05 行、M3 步骤与 §1 边界说明同步写明。

**回归**：不触及 App、测试与 CI 定义。本增量提交推送为 `e24f864` 后触发的 CI 运行 9
（[41283224211](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41283224211)）是它的独立回归：
结论 success，XCTest 45 + 12、XCUITest 13/13（204.497 s）、B 层 40/40（429/440 = 97.5%，工件与运行 7
仅 `generatedAt` 不同），截图导出 7 张，明细见 §8。

---

### 会话 2.19 · 运行 8 之后的文档更正批次：步骤口径、复核提示与截图差异归因

> 时间：Week 6 · 工具：TRAE

**用户 · Prompt**
> 运行 8 全绿之后做一次只改文档的更正：① 修正早期把 `static` job 写成「17 个步骤」的口径，
> 用 GitHub API 的步骤记录数解释清楚；② 给 `observer-log.md` §5 的待核对项补上「复核提示」，
> 让人工核对时知道去哪张截图、哪条用例、哪次运行里找答案；③ 把运行 8 → 运行 9 的截图差异
> 如实写进截图对比文档，不能只说「全部是时间性伪影」；④ 把运行 9 的真实结果落档。
> 不碰 App、测试与 CI 代码，所有数字必须来自真实运行。

**TRAE · 修改范围**（全部 `docs/`，不改代码）：

- `docs/ai-collaboration-log.md`：§8 记要补「步骤数核对」；§5.4 更新「断言通过≠界面没变」
  与「一致但不代表性能」「概率性能力可复现」三行；§6/§8 增加运行 9 的真实结果；新增本节；
- `docs/observer-log.md` §5：Q1–Q12 的「核对结果」列在保留「待填写」的前提下补复核提示
  （去哪条用例、哪张截图、哪次运行核对）；锁定表仍留空，待观察者实机填写；
- `docs/ui-screenshot-comparison.md`：新增 §7.2（运行 8 → 9 的 S05 整页下垂约 5 px，对齐后
  残差与掩码统计），并修正 §1/§7.1 中「差异全部是时间性伪影」的结论范围；
  > 2026-11-01 复核更正（§2.20）：本节当时记录的 S05 元素行区间取自粗测（把文字抗锯齿的上沿当作
  元素首行），准确值见 §2.20 的本地验证段；「灰色分区上边界下移」与 0.271% 两处口径也已在
  `ui-screenshot-comparison.md` §7.2 与 §2.20 更正。
- `docs/test-suite.md`：§1 运行记录补运行 9，§5 结果表补三行；
- `docs/ocr-accuracy.md`：新增 §5.7（运行 9 复跑），§7 结论更新为运行 6/7/8/9 四次相同；
- `docs/sdd-archive.md`：§1 代码/文档基线口径、§3 Week 6 行、§5 CI 复核链接更新；
- `docs/acceptance-report.md`：§6 回归表补运行 9 行，§5 Regression Test 行更新为五轮。

**本地验证**：S05 的平移与残差结论用 `.tools/ci/png_pixel_diff.py`（纯 Python PNG 解码）在本机
对两次工件复算：整页 dy=+5 时残差最小，元素行区间逐一对齐（取消 123–150 → 129–155、保存
121–150 → 127–155、识别原文 334–357 → 339–362、姓名值 988–1017 → 993–1022），对齐后残差
53 759 px / 951 750 px，80% 差异 ≤16 灰度级，>32 级仅 2 715 px（0.271%），暗像素 IoU 0.9256。
`git diff e28da4b e24f864 -- CamCardClone/ CamCardCloneTests/ CamCardCloneUITests/ CamCardDataTests/ project.yml .github/`
为空，证明 App、测试与 CI 定义零改动。

**回归**：本批次同样只改文档；推送后触发的 CI 运行在其真实结果出来之前不写结论，
结果出来后按 §8 的格式补记（链接、用例数、耗时、工件大小）。

结果已落档：该批次推送（commit `05c20f1`）触发 **CI 运行 10**
（[41284584464](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41284584464)，
2026-11-01T07:23:18Z–07:33:41Z），结论 **success**：`static` 11 条 API 步骤记录全部通过；
XCTest `CamCardCloneTests` 45/45、`CamCardDataTests` 12/12；XCUITest 13/13（321.292 s）；
B 层 40/40（字段级 429/440 = 97.5%，`ocr-accuracy-report` 与运行 9 的差异只有 `generatedAt`）；
截图导出 7 张、逐张 `[通过]`，`ui-screenshots` 480 334 B、`ocr-accuracy-report` 13 483 B。
本批次在本地复算本节数字时发现两处需要更正的口径，已在本节直接修正、并作为下一节（§2.20）的记录：
① 53 759 / 951 750 中，≤16 灰度级占 **80.1%**（此前「80%」四舍五入成立），但按对齐统计区域的 951 750 px
计算，>32 级为 **0.285%**（此前写 0.271%）；② 「灰色分区的上边界由 70 行下移到 75 行」经复核不成立——
三次运行的深色导航带都从第 60 行开始，运行 8 的导航带底色为 RGB 224、运行 9、10 为 225，这是底色整体差 1 级，
不是边界移动。运行 10 的 S05 截图差异与三对运行的完整逐像素统计见 `ui-screenshot-comparison.md` §7.3。

---

### 会话 2.20 · 运行 10 结果落档与截图差异复算口径更正

> 时间：Week 6 · 工具：TRAE

**用户 · Prompt**
> 运行 10（commit `05c20f1`）已经全绿，把这轮的真实结果落档；同时用同一个复算脚本把
> 运行 8 → 9 → 10 三对全绿运行重新量一遍，把 §7.2 里与实测不符的口径（灰度级分布、
> 「灰色分区上边界由 70 行下移到 75 行」的说法）改正，并把「对齐怎么判定」写成可复算的标准。
> 只改文档，数字全部来自真实工件。

**TRAE · 修改范围**（全部 `docs/`，不改 App、测试与 CI 代码）：

- `docs/test-suite.md`：§1 三层状态补运行 10，新增运行 10 的结果段（含 static 11 条步骤记录与
  逐步时间、XCTest 45 + 12、XCUITest 13/13 逐例耗时、B 层 37.738 s、工件大小与 S05 差异），
  §4 覆盖率边界与失败工件说明补运行 10，§5 结果表补三行；
- `docs/ai-collaboration-log.md`：§2.19 回归段补运行 10 的真实结果与两处口径更正；
  §5.4 三行更新为五次运行/四次截图采样，并写明对齐判定标准；§6 补运行 10 两行；
  §8 补运行 10 行与运行 10 记要；新增本节；
- `docs/ui-screenshot-comparison.md`：§7 状态表与 §7.2 的两处口径更正（≤16 灰度级占 80.1%、
  >32 级占 0.285%、「灰色分区上边界」改为实测的顶部结构：横条顶边固定在第 60 行、
  模态面板顶边 80 → 85 → 91 行、底色 224 vs 225）；§1 与 §7 表格补运行 10；新增 §7.3
  （三对运行的对齐、强差异像素、两种掩码口径的 IoU、非 S05 图差异、三次采样位置与对齐准则）；§8 补运行 10 工件路径与复算脚本；
- `docs/ocr-accuracy.md`：新增运行 10 复跑小节，§7 结论改为运行 6、7、8、9、10 五次相同；
- `docs/sdd-archive.md`：文档基线更新到运行 10；UI 证据行补运行 9 → 10 的实测；
- `docs/acceptance-report.md`：§6 回归表补运行 10，回归原则段更新为三次独立回归与 ±5–11 px 抖动范围。

**本地验证**：`python scripts/verify_ui_screenshots.py .tools/ci/run10-artifacts/ui-screenshots` exit 0；
`ocr-accuracy-report.json` 以 JSON 全量比较，运行 10 与运行 9 除 `generatedAt`
（07:10:20Z → 07:33:25Z）外完全相等；三对截图用同一脚本复算（750×1334×3，跳过状态栏 60 行）：
S05 的 B 相对 A 的位移为 +5 px（8 → 9）、+6 px（9 → 10）、+11 px（8 → 10），
热像素（>32 灰度级）2 715 / 5 872 / 1 127，暗像素 IoU 0.9585 / 0.9252 / 0.9627；
S05 之外六张在 8 → 10 中只有状态栏时钟（差异行 11–29），9 → 10 另有 S03 的搜索框光标
（70–113 行，160–163 列，176 px）。S05 的元素行区间（运行 8 → 9 → 10）：取消 121–151 → 126–156 → 132–162、
保存 120–151 → 126–156 → 131–162、标题 211–270 → 216–275 → 222–281、识别原文 334–357 → 339–362 → 345–367、
基本信息 919–942 → 924–947 → 930–953、姓名值 988–1017 → 993–1022 → 999–1028、
白色卡片行 378–841/963–1306 → 383–846/968–1311 → 389–852/974–1317。顶部结构的三次实测：
灰色横条顶边都固定在第 60 行（底色 224 → 225 → 225），横条下沿 79 → 84 → 90 行；
模态面板自身顶边（x=100–650 处 242,242,247 底色的起始行）80 → 85 → 91 行，所以「上边界」是随内容动的，
固定的是横条顶边。对齐判定用「>32 级强差异最少」：9 → 10 若按差异像素最少会误选 +5 行
（45 047 px，但留下 33–64 级 14 942 px、>64 级 7 495 px 的错位双线），而 +6 行强差异仅 5 872 px、
元素行区间逐一对齐；相邻候选 +5 处 22 437、+7 处 31 954。另：S03 搜索框光标在运行 8、10 不可见、
运行 9 可见——运行 8 → 9 与 9 → 10 在同一条带区（70–113 行、160–163 列）各自的差异都为 176 px，
故 8 → 9 的 1 256 px 中「70–113 行」那部分即该光标，而非 §7.1 所述的 63 px 差。

**回归（运行 11，已由真实结果补记）**：本批次只改文档（`git diff 05c20f1 2827935` 为 6 个
`docs/` 文件、256 增 44 删）。推送后触发的
[运行 11 · 41288191075](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41288191075)
（commit `2827935`）结论 **success**：XCTest 45 + 12、XCUITest 13/13（222.892 s）、B 层 429/440
（`ocr-accuracy-report.json` 与运行 10 除 `generatedAt` 外完全相等）；截图 7 张，S05 的内容位置回到
运行 8 的基线（运行 10 的内容比基线低 11 行），S03 的搜索框光标以 (0,122,255) 出现。
该结果使截图采样的结论从「三次」扩展为「五次」——S05 的位移是**离散状态**而非漂移，见 §2.21。

---

### 会话 2.21 · 运行 11 结果落档与 S05「离散状态」更正

> 时间：Week 6 · 工具：TRAE

**用户 · Prompt**
> 运行 11（commit `2827935`）已经全绿，把这轮的真实结果落档；同时把截图采样从三次扩到五次，
> 回答 §7.3 留下的问题：S05 的 0 → +5 → +11 到底是不是「漂移」。只改文档，
> 每个数字都要能从运行 11 的工件或本地复算脚本里重算出来。

**TRAE · 修改范围**（全部 `docs/`，不改 App、测试与 CI 代码）：

- `docs/test-suite.md`：§1 三层状态补运行 11，新增运行 11 结果段（static 11 条步骤记录、XCTest 45 + 12、
  XCUITest 13/13 逐例耗时、B 层 39.680 s、工件 ID 与大小、S05 与运行 8 逐像素一致、S03 光标颜色），
  §4 补运行 11，§5 结果表补三行；
- `docs/ai-collaboration-log.md`：§2.20 的回归段由占位改为运行 11 的真实结果；§5.4 两行更新为
  五次运行 / 五次截图采样；§6 补运行 11 两行；§8 补运行 11 行与运行 11 记要；新增本节；
- `docs/ui-screenshot-comparison.md`：§1 补运行 11；§7 状态表更新；§7.2 的光标措辞更正为
  「运行 7、9、11 可见、运行 8、10 不可见」；§7.3 的「三次实测汇总」补运行 10 → 11 行，
  「0 → +5 → +11」段更正为**离散状态**结论；新增 §7.4（运行 10 → 11 与 8 → 11 的逐像素统计、
  S03 三种光标颜色、状态 A/B/C、运行级时间戳与工件时间的一致性记录），其中元素行区间用同一判据
  在三次运行上重测并列成表（不再沿用各节阈值不同的旧行号）；§8 补运行 11 工件路径；
- `docs/ocr-accuracy.md`：新增 §5.9（运行 11 复跑），§7 结论改为运行 6 → 11 六次相同；
- `docs/sdd-archive.md`：文档基线更新为「运行 11 已独立回归」，复核列表补运行 11；
- `docs/acceptance-report.md`：头部证据基线、§5 Regression 行、§6 运行 11 行与回归原则段更新为
  四次独立回归，并写明 S05 抖动是离散状态。

**本地验证**：

- `python scripts/verify_ui_screenshots.py .tools/ci/run11-artifacts/ui-screenshots` exit 0；
  CI 导出步骤同样逐张 `[通过] S01`–`[通过] S07`；
- `ocr-accuracy-report.json`（152 940 B）以 Python 逐键比较，运行 11 与运行 10 除 `generatedAt`
  （07:33:25Z → 08:28:27Z）外完全相等（`True`）；
- S05 位置（同一复算脚本与口径，跳过状态栏 60 行；位移取「>32 级强差异最少」）：
  运行 11 与运行 8 **逐像素一致**（第 60 行以下差异 0；运行 7 与运行 11 同样为 0），
  运行 10 → 11 的对齐位移为 **−11 行**（运行 11 的内容比运行 10 高 11 行，即回到运行 8 的基线），
  强差异 8 553、对齐后残差 60 715 / 955 500（6.35%），IoU 0.9627（RGB<300）/ 0.9437（灰度<128）
  ——与运行 8 → 10 的 +11 行数值相同，因为掩码对 ±11 行平移是镜像对称的；
- 状态划分：S05 的内容位置只有三种取值——运行 7、8、11 相同（基线，记 A），运行 9 = A + 5 行（B），
  运行 10 = A + 11 行（= B + 6，记 C）。其余 6 张截图的差异始终只有状态栏时钟与 S03 光标，
  运行 8 → 11 的 S01、S02、S04、S05、S06、S07 在第 60 行以下**零差异**，S03 只有光标 176 px；
- S03 光标（行 70–113、列 160–163，均 176 px，来自同一套逐像素差分）：运行 7 可见
  (60,151,251)、运行 8 不可见、运行 9 可见 (119,180,248)、运行 10 不可见、运行 11 可见
  (0,122,255)。任意一对「一侧可见、一侧不可见」的运行都恰好差 176 px——§7.3 原先只写了
  运行 8 → 9 与 9 → 10，运行 7 → 8 与 10 → 11 是同一事实的另外两次实例；
  > 2026-11-01 复核更正（§2.22）：第六次采样（运行 12）可见但更淡、按同一判据只有 172 px，
  > 因此「可见时恒为 176 px」不成立，改为「可见时 172–176 px」；颜色与可见性也不是周期性的。
- 元素行区间：用同一判据在运行 8、10、11 的工件上重测（白卡区文字按与纯白最大通道差 >24；
  导航带按钮按蓝通道 − 红通道 >60），运行 11 与运行 8 逐项相同，运行 10 整体下移 10–11 行；
  §7.4 已改为并列三列的表，不再混用各节阈值不同的旧行号；
- 运行级时间戳：运行 11 的 API `created_at` / `updated_at`（09:16:51Z–09:28:45Z）与工件
  `created_at`（09:28:35Z / 09:28:41Z）一致，但 job 的 `started_at` / `completed_at`
  （09:17:04Z–09:28:44Z）与全部 step 的 `started_at` / `completed_at`（08:17:04Z–08:28:43Z，19 条记录）
  比它们早 1 小时；同时 `expires_at`（2026-12-01T08:28:40Z）是保存步骤开始时刻 + 30 天，
  与 step 时间一致。日志时间戳（08:16:5xZ–08:28:4xZ）、提交的 committer date（08:16:44Z）、
  运行 10 的 run 级与 job 级时间一致、以及本地时钟与 GitHub / Cloudflare 的 HTTP `Date`
  （08:50Z 前后）全部支持 08:16–08:28Z 为真实时间。本文件与 `docs/test-suite.md` 引用步骤时间时
  一律用日志与 step 的 UTC，run 级时间只用于链接，不单独下结论。

**回归（运行 12，已由真实结果补记）**：本批次只改文档（`git diff 2827935 109dde4` 为 6 个
`docs/` 文件、289 增 51 删）。推送后触发的
[运行 12 · 41292037678](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41292037678)
（commit `109dde4`）结论 **success**（run 级 09:11:38Z–09:25:13Z）：XCTest 45 + 12、XCUITest 13/13
（291.889 s）、B 层 429/440（`ocr-accuracy-report.json` 与运行 11 除 `generatedAt` 外完全相等）；
截图 7 张，S05 第 60 行以下与运行 8 仍零差异（状态 A），S03 的搜索框光标仍可见、颜色 (179,210,244)，
第 60 行以下差异恰为 176 px。这是 S05 的**第六次采样**，仍是三种状态之一（A = 运行 7、8、11、12）。
本轮 run 级时间与 job/step 记录一致，运行 11 的「run 级晚 1 小时」未复现；
完整记录见 §2.22。

---

### 会话 2.22 · 运行 12 结果落档与 S05「六次采样」、S03 光标色差更正

> 时间：Week 6 · 工具：TRAE

**用户 · Prompt**
> 运行 12（commit `109dde4`）已经全绿，把这轮的真实结果落档；截图采样从五次扩到六次，
> 核对「离散状态」结论是否仍然成立；再用同一判据把六次运行的光标带区重新量一遍——
> §2.21 写「位置与像素数始终是 176 px」，新一次采样看起来更淡，要按实测写清楚。
> 只改文档，不碰 App、测试与 CI 代码，数字全部来自运行 12 的工件或本地复算脚本。

**TRAE · 修改范围**（全部 `docs/`，不改 App、测试与 CI 代码）：

- `docs/test-suite.md`：§1 三层状态补运行 12，新增运行 12 结果段（run 级与 step 时间一致、static
  11 条步骤记录、XCTest 45 + 12 逐套件耗时、XCUITest 13/13 逐例耗时、B 层 56.552 s、工件 ID 与大小、
  11 → 12 与 8 → 12 的逐像素统计），§4 补运行 12，§5 结果表补三行；
- `docs/ai-collaboration-log.md`：§2.21 的回归段由占位改为运行 12 的真实结果；§5.4 三行更新为
  六次采样 / 七次复跑；§6 补运行 12 两行；§8 补运行 12 行与运行 12 记要；新增本节；
- `docs/ui-screenshot-comparison.md`：§1 补运行 12；§7 状态表更新；§7.3 与 §7.4 的「五次采样」
  更正为六次、光标像素数改为「可见时 172–176 px」并补蓝过量 >40 的复测口径；新增 §7.5
  （10 → 11 → 12 与 8 → 12 的逐像素统计、S05 仍为状态 A、S03 光标六次样例、运行级时间戳复核）；
  §8 补运行 12 工件路径与对比对；
- `docs/ocr-accuracy.md`：新增 §5.10（运行 12 复跑），§7 结论改为运行 6 → 12 七次相同；
- `docs/sdd-archive.md`：文档基线更新为五次文档批次、运行 12 已独立回归，复核列表补运行 12；
- `docs/acceptance-report.md`：头部证据基线、§5 Regression 行、§6 运行 12 行与回归原则段更新为
  五次独立回归、六次采样。

**本地验证**：

- `python scripts/verify_ui_screenshots.py .tools/ci/run12-artifacts/ui-screenshots` exit 0（7 张，
  750×1334，来源用例一致）；CI 导出步骤同样逐张 `[通过] S01`–`[通过] S07`；
- `ocr-accuracy-report.json`（152 940 B）以 Python 逐键比较，运行 12 与运行 11 除 `generatedAt`
  （08:28:27Z → 09:24:54Z）外完全相等（`cards`、`metrics`、`dataset`、`environment` 均相等）；
  Markdown 报告同为 237 行，只差「生成时间」一行；
- 区域拆分（同一 `analyze_run10_shots.py` 的 `load` / `load_image`，按行 0–59 与 ≥60 分别计数）：
  8 → 12 为 S01 1 084 / S02 1 145 / S03 1 260 / S04 502 / S05 603 / S06 603 / S07 1 106 px，
  其中只有 S03 的 176 px 落在第 60 行以下（行 70–113、列 160–163，光标），其余全部在状态栏；
  11 → 12 为 S01 1 024 / S02 1 110 / S03 1 200 / S04 1 058 / S05 441 / S06 441 / S07 542 px，同样
  只有 S03 的 176 px 在第 60 行以下；
- S05 位置：白卡区间（x=40）在运行 12 为 378–841 / 963–1306，与运行 8、11 相同；按同一对齐口径，
  运行 12 与运行 8 第 60 行以下**零差异**、暗像素 IoU 1.0000——仍为状态 A，不需要新的位移量；
- S03 光标六次样例（行 70–113、列 160–163，蓝过量 >40 的判据）：运行 7 可见 176 px（主色 (60,151,251)）、
  运行 8 不可见、运行 9 可见 176 px（(119,180,248)）、运行 10 不可见、运行 11 可见 176 px（(0,122,255)）、
  运行 12 可见但**更淡**：172 px（主色 (179,210,244)）。「可见时恰为 176 px」只在运行 7/9/11 成立，
  运行 12 是 172 px；可见/不可见也不再是 7–11 那样的严格交替（12 可见）。结论按「三种状态 A/B/C
  仍成立、光标是独立的截图时刻伪影」表述，不把 176 或交替周期写成规律；
- 运行级时间戳：运行 12 的 run 级 `created_at` / `updated_at` 为 09:11:38Z–09:25:13Z，与 job 级
  （09:11:40Z–09:25:12Z）、全部 step 记录与日志一致；工件 `expires_at`（09:25:01Z / 09:25:07Z）
  等于保存步骤 + 30 天。运行 11 的 +1 小时偏移没有复现，故它是那一次运行的 API 元数据异常，
  不是稳定的时区/缓存行为；本文件仍以日志与 step 的 UTC 为步骤时间。

**回归（运行 12，已由真实结果补记）**：本批次只改文档；推送后触发的
[运行 12 · 41292037678](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41292037678)
（commit `109dde4`）结论 **success**，就是 §2.21 批次的独立回归——XCTest 45 + 12、XCUITest 13/13
（291.889 s）、B 层 429/440（工件与运行 11 仅 `generatedAt` 不同）、截图 7 张。
本批次（§2.22）推送后触发的
[运行 13 · 41295356550](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41295356550)
（commit `6ce5136`）同样结论 **success**：XCTest 45 + 12、XCUITest 13/13（289.198 s）、
B 层 429/440（工件与运行 12 仅 `generatedAt` 不同）、截图 7 张，结果见 §2.23。

---

### 会话 2.23 · 运行 13 结果落档与 S05「七次采样」、S03 光标不可见更正

> 时间：Week 6 · 工具：TRAE

**用户 · Prompt**
> 运行 13（commit `6ce5136`）已经全绿，把这轮的真实结果落档；截图采样从六次扩到七次，
> 核对「离散状态」结论是否仍然成立；S03 光标这次看起来完全不可见，用同一判据重新量一遍。
> 只改文档，不碰 App、测试与 CI 代码，数字全部来自运行 13 的工件或本地复算脚本。

**TRAE · 修改范围**（全部 `docs/`，不改 App、测试与 CI 代码）：

- `docs/test-suite.md`：§1 三层状态补运行 13，新增运行 13 结果段（run 级与 step 时间一致、static
  11 条步骤记录、XCTest 45 + 12 逐套件耗时、XCUITest 13/13 逐例耗时、B 层 67.147 s、工件 ID 与大小、
  12 → 13 与 8 → 13 的逐像素统计），§4 补运行 13，§5 结果表补三行；
- `docs/ai-collaboration-log.md`：§2.22 的回归占位改为运行 13 的真实结果；§5.4 三行更新为
  七次采样 / 八次复跑；§6 补运行 13 两行；§8 补运行 13 行与运行 13 记要；新增本节；
- `docs/ui-screenshot-comparison.md`：§1 补运行 13；§7 状态表补 12 → 13 与 8 → 13 两行；§7.3 的
  「六次采样」更正为七次（A 增加运行 13）；§7.5 的六次样例改为「运行 7–12」并补一句运行 13 不可见；
  新增 §7.6（12 → 13 与 8 → 13 的逐像素统计、S05 仍为状态 A、S03 光标七次样例、运行级时间戳复核）；
  §8 补运行 13 工件路径与对比对；
- `docs/ocr-accuracy.md`：新增 §5.11（运行 13 复跑），§7 结论改为运行 6 → 13 八次相同；
- `docs/sdd-archive.md`：文档基线更新为六次文档批次、运行 13 已独立回归，复核列表补运行 13；
- `docs/acceptance-report.md`：头部证据基线、§5 Regression 行、§6 运行 13 行与回归原则段更新为
  六次独立回归、七次采样。

**本地验证**：

- `python scripts/verify_ui_screenshots.py .tools/ci/run13-artifacts/ui-screenshots` exit 0（7 张，
  750×1334，来源用例一致）；CI 导出步骤同样逐张 `[通过] S01`–`[通过] S07`；
- `ocr-accuracy-report.json`（152 940 B）以 Python 逐键比较，运行 13 与运行 12 除 `generatedAt`
  （09:24:54Z → 10:11:56Z）外完全相等（`cards`、`metrics`、`dataset`、`environment` 均相等）；
  Markdown 报告同为 237 行，只差「生成时间」一行；
- 区域拆分（同一 `analyze_run10_shots.py` 的 `load` / `load_image`，按行 0–59 与 ≥60 分别计数）：
  12 → 13 为 S01 1 344 / S02 1 313 / S03 1 520 / S04 1 337 / S05 1 293 / S06 1 293 / S07 1 438 px，
  其中只有 S03 的 176 px 落在第 60 行以下（行 70–113、列 160–163，光标），其余全部在状态栏；
  8 → 13 为 S01 1 355 / S02 1 400 / S03 1 355 / S04 1 352 / S05 1 339 / S06 1 339 / S07 1 352 px，
  **第 60 行以下全部为 0**（运行 13 光标不可见，本对比较连光标差异也没有）；
- S05 位置：白卡区间（x=40）在运行 13 为 378–841 / 963–1306，与运行 7、8、11、12 相同；按同一对齐口径，
  运行 13 与运行 8 第 60 行以下**零差异**、暗像素 IoU 1.0000（11 419 / 11 419 / 交集 11 419）
  ——仍为状态 A，不需要新的位移量；
- S03 光标七次样例（行 70–113、列 160–163，蓝过量 >40 的判据）：运行 7 可见 176 px（主色 (60,151,251)、
  最大蓝过量 192）、运行 8 不可见（最大 1）、运行 9 可见 176 px（(119,180,248)、129）、运行 10 不可见（1）、
  运行 11 可见 176 px（(0,122,255)、255）、运行 12 可见但更淡 172 px（(179,210,244)、65）、
  **运行 13 不可见（最大蓝过量 1）**。可见性序列 7/9/11/12 可见、8/10/13 不可见，不构成周期；
  结论按「三种状态 A/B/C 仍成立、光标是独立的截图时刻伪影」表述；
- 运行级时间戳：运行 13 的 run 级 `created_at` / `updated_at` 为 09:57:52Z–10:12:17Z，与 job 级
  （`static` 09:57:55Z–09:58:02Z、macOS 09:58:05Z–10:12:17Z）、全部 step 记录与日志一致；
  工件 `expires_at`（10:12:03Z / 10:12:10Z）等于保存步骤 + 30 天。运行 11 的 +1 小时偏移连续两轮未复现。

**回归（运行 13，已由真实结果补记）**：上一批次（§2.22）推送后触发的
[运行 13 · 41295356550](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41295356550)
（commit `6ce5136`）结论 **success**：XCTest 45 + 12、XCUITest 13/13（289.198 s）、
B 层 429/440（工件与运行 12 仅 `generatedAt` 不同）、截图 7 张。
本批次（§2.23）推送后触发的
[运行 14 · 41297137634](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41297137634)
（commit `cc97428`）同样结论 **success**：XCTest 45 + 12、XCUITest 13/13（419.040 s）、
B 层 429/440（工件与运行 13 仅 `generatedAt` 不同）、截图 7 张，结果见 §2.24。

---

### 会话 2.24 · 运行 14 结果落档与截图对比口径收敛

> 时间：Week 6 收尾 · 工具：TRAE

**用户 · Prompt**
> 运行 14（commit `cc97428`）已经全绿，把这轮的真实结果落档。按「尽快结束」的要求，
> 不再逐轮扩增跨运行矩阵与光标采样：截图对比从此只做**相邻两次运行**的逐张比对；
> 顺带把「作业不要求像素级对比」的口径写进截图文档，避免把自选的加严校验误读成作业门槛。
> 只改文档，不碰 App、测试与 CI 代码，数字全部来自运行 14 的工件或本地复算脚本。

**TRAE · 修改范围**（全部 `docs/`，不改 App、测试与 CI 代码）：

- `docs/ui-screenshot-comparison.md`：§1 补运行 14 并加入「口径说明（2026-11-01）」
  （作业只要求 UI Golden Test / UI 截图对比，逐像素相减是自选加严校验；运行 14 起只做相邻比对）；
  §7.3 的「三种离散状态」更正为四种（新增运行 14 = A + 18 行）并同步像素容差描述；
  §7 的 Golden 基线行同步改为「容忍整页 ±18 px、见 §7.2–§7.7」，结构校验行补运行 13、14；
  新增 §7.7（13 → 14 的逐张差异、S05 的第四种位置、S03 光标在运行 14 可见、运行级时间戳复核）；
  §8 补运行 14 工件路径；
- `docs/test-suite.md`：§1 三层状态补运行 14，新增运行 14 结果段（run 级与 step 时间一致、static
  11 条步骤记录、XCTest 45 + 12 逐套件耗时、XCUITest 13/13 逐例耗时、B 层 46.582 s、工件 ID 与大小、
  13 → 14 的逐像素统计），§4 补运行 14，§5 结果表补三行；
- `docs/ai-collaboration-log.md`：§2.23 的回归占位改为运行 14 的真实结果；§3 增加本批次；
  §5.4 两行更新为八轮 UI 耗时与九轮 B 层；§6 补运行 14 两行；§8 补运行 14 行与记要；新增本节；
- `docs/ocr-accuracy.md`：新增 §5.12（运行 14 复跑），§7 结论改为运行 6 → 14 九次相同；
- `docs/sdd-archive.md`：代码基线补 `git diff 6ce5136 cc97428`；文档基线更新为七次文档批次、
  运行 14 已独立回归；复核列表补运行 14；
- `docs/acceptance-report.md`：头部证据基线、§5 Regression 行与增量计数、§6 运行 14 行与
  回归原则段更新为七次独立回归、八次采样。

**本地验证**：

- `python scripts/verify_ui_screenshots.py .tools/ci/run14-artifacts/ui-screenshots` exit 0（7 张，
  750×1334，来源用例一致）；CI 导出步骤同样逐张 `[通过] S01`–`[通过] S07`；
- `ocr-accuracy-report.json`（152 940 B）逐键比较，运行 14 与运行 13 除 `generatedAt`
  （10:11:56Z → 10:45:34Z）外完全相等；Markdown 报告同为 237 行，只差「生成时间」一行；
- 截图相邻比对（13 → 14，同一 `analyze_run10_shots.py` 口径）：S01 894 / S02 925 / S03 1 327 /
  S04 835 / S05 169 942 / S06 919 / S07 835 px；除 S03 的 176 px（光标）与 S05 的整页位移外，
  全部落在行 11–29 的状态栏时钟区；
- S05 位置：白卡区间（x=40）运行 13 为 378–841 / 963–1306，运行 14 为 396–859 / 981–1324，
  整体下移 **18 行**——八次采样中的**第四种位置**（A + 18 行，比运行 10 的 C 再低 7 行）。
  原脚本的位移搜索只到 ±16，会在边界上给出误导性的「最优」；把搜索放宽到 −40..+40 行后，
  强差异在 dy=+18 处降到最小值 3 426（残差 53 981 / 942 000，>64 级只有 172 px；
  相邻候选 +17 为 31 435、+19 为 24 770），对称重叠区的暗像素 IoU（行 200–1299）为 0.9204
  （灰度 <128）/ 0.9536（R+G+B <300）；不对齐时 dy=0 的强差异为 71 855；
- S03 光标：运行 13 不可见、运行 14 可见（176 px、(119,180,248)、最大蓝过量 129，与运行 9 的数值相同）；
  按「只做相邻比对」的新口径，本节记这一次事实，不再把光标采样作为逐轮扩增的序列维护；
- 运行级时间戳：运行 14 的 run 级 `created_at` / `updated_at` 为 10:21:29Z–10:45:53Z，与 job 级、
  19 条 step 记录及工件 `expires_at`（10:45:40Z / 10:45:46Z = 保存步骤 + 30 天）一致；
  运行 11 的 +1 小时偏移连续三轮未复现。

**回归（运行 14，已由真实结果补记）**：上一批次（§2.23）推送后触发的
[运行 14 · 41297137634](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41297137634)
（commit `cc97428`）结论 **success**：XCTest 45 + 12、XCUITest 13/13（419.040 s）、
B 层 429/440（工件与运行 13 仅 `generatedAt` 不同）、截图 7 张。
本批次（§2.24）推送后触发的
[运行 15 · 41299729593](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41299729593)
（commit `c9884b6`）同样结论 success，结果见 §2.25。

### 会话 2.25 · 运行 15 结果落档与最快一轮

> 时间：Week 6 收尾 · 工具：TRAE

**用户 · Prompt**
> 运行 15（commit `c9884b6`）已经全绿，把这轮的真实结果落档，六个文档统一更新到运行 15。
> 这是最后一批文档增量：不再新增比对矩阵，只按相邻运行口径记 14 → 15 的差异与归因；
> 只改文档，不碰 App、测试与 CI 代码，数字全部来自运行 15 的工件或本机复算脚本。

**TRAE · 修改范围**（全部 `docs/`，不改 App、测试与 CI 代码）：

- `docs/ai-collaboration-log.md`：§2.24 的回归占位改为运行 15 的真实结果；新增本节；§3 增加本批次；
  §5.4 的 UI 耗时行追加「186.817 s（运行 15，最快的一轮）」、B 层行改为运行 6→15 十轮；§6 补运行 15 两行；
  §8 补运行 15 行与记要；
- `docs/ui-screenshot-comparison.md`：§1 补运行 15；新增 §7.8（14 → 15 的逐张差异、S05 的第五种位置
  A + 2 行与状态栏/工具栏条带的复位、S03 光标可见、运行级时间戳复核）；§7.3 与 §7 的 Golden 行同步为
  五种位置；§8 补运行 15 工件路径；
- `docs/test-suite.md`：§1 三层状态补运行 15，新增运行 15 结果段（步骤时间、逐套件与逐例耗时、
  B 层套件时间、工件 IDs、14 → 15 截图差异），§4 补运行 15，§5 结果表补三行；
- `docs/ocr-accuracy.md`：新增 §5.13（运行 15 复跑），§7 结论改为运行 6 → 15 十次相同；
- `docs/sdd-archive.md`：代码基线补 `git diff cc97428 c9884b6`；文档基线更新为八次文档批次、
  运行 15 已独立回归；复核列表补运行 15；
- `docs/acceptance-report.md`：头部证据基线、§5 Regression 行与增量计数、§6 运行 15 行与
  回归原则段更新为八次独立回归、九次采样、五种位置。

**本地验证**：

- `python scripts/verify_ui_screenshots.py .tools/ci/run15-artifacts/ui-screenshots` exit 0（7 张，
  750×1334，来源用例一致）；CI 导出步骤同样逐张 `[通过] S01`–`[通过] S07`，日志
  「UI 截图齐全：7 张，来源用例与尺寸符合 docs/ui-screenshot-comparison.md 清单。」；
- `ocr-accuracy-report.json`（152 940 B）逐键比较，运行 15 与运行 14 除 `generatedAt`
  （10:45:34Z → 11:04:54Z）外完全相等；Markdown 报告同为 237 行，只差「生成时间」一行；
- 截图相邻比对（14 → 15，同一口径）：S01 1 252 / S02 1 308 / S03 994 / S04 1 220 / S05 169 411 /
  S06 1 188 / S07 1 188 px；除 S03 的 176 px（行 70–113、列 160–163 的光标）与 S05 的整页差异外，
  全部落在行 11–29（状态栏时钟）；
- S05 的位置变化不是「又漂了 16 行」，而是**表单回到基线附近、状态栏/工具栏条带单独变化**：
  整页 naive 差 169 411 px，按强像素最小化在 dy=−16 处降到 11 057；但按行带分解，行 60–97
  承载了全部 11 057 个强差异像素（行 60–92 即有 11 012 个），行 98 以下的最大通道差 ≤30。
  白卡区间（x=40）运行 15 为 380–843 / 965–1308，相对基线 A（378–841 / 963–1306）只差 **2 行**；
  以运行为单位做条带对齐，行 82 以下各带（82–100、100–140、140–300、300–800、800–1300）在
  baseline（运行 13 → 15）下 dy=+2 的强差异为 **0**，而运行 13 → 14 是 dy=+18。因此运行 15 记为
  **第五种位置 E = A + 2**（span 指标对 ±1–2 行不敏感，条带对齐独立佐证 +2）；行 60–97 的差异带
  是状态栏时钟与列表/表单页工具栏在同一时刻的渲染差异，不是表单内容回归；
- S03 光标：运行 15 可见（176 px，主色集合含 (60,151,251)，与运行 7 相同，最大蓝过量 192），
  条带位置与历次一致（行 70–113、列 160–163）；
- 运行级时间戳：运行 15 的 run 级 `created_at` / `updated_at` 为 10:57:34Z–11:05:07Z，与 job 级
  （`static` 10:57:36Z–10:57:45Z、macOS job 10:57:47Z–11:05:06Z）、19 条 step 记录及工件
  `expires_at`（11:04:58Z / 11:05:01Z = 保存步骤 + 30 天）一致；运行 11 的 +1 小时偏移连续四轮未复现。

**回归（运行 15，已由真实结果补记）**：上一批次（§2.24）推送后触发的
[运行 15 · 41299729593](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41299729593)
（commit `c9884b6`）结论 **success**：XCTest 45 + 12、XCUITest 13/13（186.817 s）、
B 层 429/440（工件与运行 14 仅 `generatedAt` 不同）、截图 7 张。
本批次（§2.25）推送后触发的
[运行 16 · 41301338809](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41301338809)
（commit `bb10732`）同样结论 **success**（11:18:56Z–11:34:04Z）：XCTest 45 + 12、XCUITest 13/13
（297.929 s）、B 层 429/440（53.229 s，工件与运行 15 仅 `generatedAt` 不同）、截图 7 张，
结果见 §2.26。

### 会话 2.26 · 运行 16 结果落档与六文档收尾

> 时间：Week 6 收尾 · 工具：TRAE

**用户 · Prompt**
> 运行 16（commit `bb10732`）已经全绿，把这轮的真实结果落档，六个文档统一更新到运行 16。
> 这是最后一批文档增量：截图只按相邻运行口径记 15 → 16 的差异与归因，不再扩增比对矩阵；
> 只改文档，不碰 App、测试与 CI 代码，数字全部来自运行 16 的工件或本机复算脚本。

**TRAE · 修改范围**（全部 `docs/`，不改 App、测试与 CI 代码）：

- `docs/ai-collaboration-log.md`：§2.25 的回归占位改为运行 16 的真实结果；新增本节；§3 增加本批次；
  §5.4 的 UI 耗时行追加「297.929 s（运行 16）」、B 层行改为运行 6→16 十一轮；§6 补运行 16 两行；
  §8 补运行 16 行与记要；
- `docs/ui-screenshot-comparison.md`：§1 补运行 16；新增 §7.9（15 → 16 的逐张差异、S05 的第六种位置
  A + 10 行、与运行 10 差一行即可区分的复核、S03 光标可见）；§7.3 与 §7 的 Golden 行同步为六种位置；
  §8 补运行 16 工件路径；
- `docs/test-suite.md`：§1 三层状态补运行 16，新增运行 16 结果段（步骤时间、逐套件与逐例耗时、
  B 层套件时间、工件 IDs、15 → 16 截图差异），§4 补运行 16，§5 结果表补三行；
- `docs/ocr-accuracy.md`：新增 §5.14（运行 16 复跑），§7 结论改为运行 6 → 16 十一次相同；
- `docs/sdd-archive.md`：代码基线补 `git diff c9884b6 bb10732`；文档基线更新为九次文档批次、
  运行 16 已独立回归；复核列表补运行 16；
- `docs/acceptance-report.md`：头部证据基线、§5 Regression 行与增量计数、§6 运行 16 行与
  回归原则段更新为九次独立回归、十次采样、六种位置。

**本地验证**：

- `python scripts/verify_ui_screenshots.py .tools/ci/run16-artifacts/ui-screenshots` exit 0（7 张，
  750×1334，来源用例一致）；CI 导出步骤同样逐张 `[通过] S01`–`[通过] S07`，日志
  「UI 截图齐全：7 张，来源用例与尺寸符合 docs/ui-screenshot-comparison.md 清单。」；
- `ocr-accuracy-report.json`（152 940 B）逐键比较，运行 16 与运行 15 除 `generatedAt`
  （11:04:54Z → 11:33:43Z）外完全相等；Markdown 报告同为 237 行，只差「生成时间」一行；
- 截图相邻比对（15 → 16，同一口径）：S01 1 020 / S02 559 / S03 700 / S04 769 / S05 125 265 /
  S06 882 / S07 882 px；除 S03 的 176 px（行 70–113、列 160–163 的光标）与 S05 的整页差异外，
  全部落在行 11–29（状态栏时钟）；
- S05 是**第六种离散位置 F = A + 10**：白卡区间（x=40）388–851 / 973–1316，相对基线 A
  （378–841 / 963–1306）差 10 行、相对运行 15 的 E（380–843 / 965–1308）下移 8 行。按行带对齐，
  内容整体下移 8 行后各行带（82–100、100–140、140–300、300–800、800–1300）的强差异为
  72 / 156 / 814 / **0** / 2 319，而 dy=0 时同带为 528 / 1 123 / 7 886 / 25 057 / 20 976；
  状态栏带（60–82）在 dy=0 对齐（强差异 12）；整页行 ≥60 的最优点为 |dy|=8（8 903），
  dy=0 为 28 218。表单区（300–800）对齐后强差异为 0，说明不是内容回归；
- F 与 C（运行 10，A + 11）不是同一位置：10 → 16 的整页差 57 677 px，按强像素最小化在错开
  **1 行**处只剩 94（dy=0 为 29 277），即 F = C 上移 1 行，是独立的第六种取值而非运行 10 的复现；
- S03 光标：运行 16 可见（176 px，主色 (0,122,255) 共 160 px，最大蓝过量 **255**，是十次采样里
  最饱和的一次），条带位置与历次一致（行 70–113、列 160–163）；
- 运行级时间戳：运行 16 的 run 级 `created_at` / `updated_at` 为 11:18:56Z–11:34:04Z，与 job 级
  （`static` 11:18:58Z–11:19:04Z、macOS job 11:19:07Z–11:34:03Z）、19 条 step 记录及工件
  `expires_at`（11:33:50Z / 11:33:56Z = 保存步骤 + 30 天）一致；运行 11 的 +1 小时偏移连续五轮未复现。

**回归（运行 16，已由真实结果补记）**：上一批次（§2.25）推送后触发的
[运行 16 · 41301338809](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41301338809)
（commit `bb10732`）结论 **success**：XCTest 45 + 12、XCUITest 13/13（297.929 s）、
B 层 429/440（工件与运行 15 仅 `generatedAt` 不同）、截图 7 张。
本批次（§2.26）是文档收尾的最后一批，推送后同样会触发一轮例行的全量回归；
其结果在真实结果出来之前不写结论，出来后只在 §8 追记，不再新增文档批次。

---

## 3. 修改范围统计

| 增量 | 新增/修改文件 | 涉及模块 | 是否改动既有接口 |
| --- | --- | --- | --- |
| 2.1 骨架 | project.yml、App/* | App | —（首次） |
| 2.2 模型/数据层 | Models、Data、DataTests | Domain/Data | —（首次） |
| 2.3 解析器 | Parsing、FieldParserTests | Domain | 否（仅新增） |
| 2.4 数据集 | scripts、docs/test-cards | 工具/数据 | 否 |
| 2.5 OCR/校正 | Services/OCR、Services/Vision、Tests | Services | 否（新增） |
| 2.6 扫描/表单 | Features/Scanner、CardEditView、LaunchOptions | UI | 否（调用既有接口） |
| 2.7 列表/详情/标签/导出 | Features/*、Services/Export、Tests | UI/Services | 否 |
| 2.8 UI 测试/CI | UITests、project.yml、ci.yml | 测试/CI | 否 |
| 2.9 预检修正 | ScannerDismissal、Detail/Scanner UI、UITests、ci.yml | UI/测试/CI | 否（仅模块内修正） |
| 2.10 准确率报告 | VisionAccuracyTests、ci.yml、run-tests.sh、ocr 文档 | 测试/CI/文档 | 否（只读调用既有接口） |
| 2.11 CI 结果修复 | CardListUITests、ExceptionPathUITests、VisionAccuracyTests | 测试 | 否（只改测试，不动被测 UI） |
| 2.12 CI 环境修复 | ci.yml | 测试/CI | 否（只改 CI 执行环境） |
| 2.13 CI 表达式修复 | ci.yml | 测试/CI | 否（只改 CI 定义） |
| 2.14 运行 5 失败修复 | CardListUITests、BusinessCardFieldParser、FieldParserTests | 测试/Domain | 否（新增私有方法，Parse 接口不变） |
| 2.15 UI 截图取证与导出 | UIEvidence、UITests、ci.yml、run-tests.sh | 测试/CI | 否 |
| 2.16 运行 6 编辑用例修复 | CardListUITests、ci.yml | 测试/CI | 否（只改测试辅助函数与 CI 证据步骤） |
| 2.17 UI 截图对比（Week 6） | ui-screenshot-comparison.md、docs/ui-screenshots/、verify_ui_screenshots.py、spec.md、test-suite.md、README | 文档/脚本 | 否（只新增证据文档与校验脚本，不动 App 与测试代码） |
| 2.18 T01–T20 验收报告与 SDD 归档（Week 6） | acceptance-report.md、sdd-archive.md、README、test-suite.md、spec.md | 文档 | 否（纯文档增量） |
| 2.19 运行 8 之后的文档更正（Week 6） | ai-collaboration-log.md、observer-log.md、ui-screenshot-comparison.md、test-suite.md、ocr-accuracy.md、sdd-archive.md、acceptance-report.md | 文档 | 否（纯文档增量，不改代码与 CI） |
| 2.20 运行 10 落档与截图复算口径更正（Week 6） | ai-collaboration-log.md、test-suite.md、ui-screenshot-comparison.md、ocr-accuracy.md、sdd-archive.md、acceptance-report.md | 文档 | 否（纯文档增量，复核用脚本只在本机 `.tools/`，不提交） |
| 2.21 运行 11 落档与 S05 离散状态更正（Week 6） | ai-collaboration-log.md、test-suite.md、ui-screenshot-comparison.md、ocr-accuracy.md、sdd-archive.md、acceptance-report.md | 文档 | 否（纯文档增量，不改代码与 CI） |
| 2.22 运行 12 落档与光标像素口径更正（Week 6） | ai-collaboration-log.md、test-suite.md、ui-screenshot-comparison.md、ocr-accuracy.md、sdd-archive.md、acceptance-report.md | 文档 | 否（纯文档增量，不改代码与 CI） |
| 2.23 运行 13 落档与 S03 光标第七次采样（Week 6） | ai-collaboration-log.md、test-suite.md、ui-screenshot-comparison.md、ocr-accuracy.md、sdd-archive.md、acceptance-report.md | 文档 | 否（纯文档增量，不改代码与 CI） |
| 2.24 运行 14 落档与截图对比口径收敛（Week 6 收尾） | ai-collaboration-log.md、test-suite.md、ui-screenshot-comparison.md、ocr-accuracy.md、sdd-archive.md、acceptance-report.md | 文档 | 否（纯文档增量，不改代码与 CI） |
| 2.25 运行 15 落档与最快一轮（Week 6 收尾） | ai-collaboration-log.md、test-suite.md、ui-screenshot-comparison.md、ocr-accuracy.md、sdd-archive.md、acceptance-report.md | 文档 | 否（纯文档增量，不改代码与 CI） |
| 2.26 运行 16 落档与六文档收尾（Week 6 收尾） | ai-collaboration-log.md、test-suite.md、ui-screenshot-comparison.md、ocr-accuracy.md、sdd-archive.md、acceptance-report.md | 文档 | 否（纯文档增量，不改代码与 CI） |
| 2.27 作业 1 返修（Week 7） | ScannerView、BoundaryConfirmView、PhotoPicker、CardEditView、CardDetailView、CardListView、CardStore、BusinessCard、CardDraft、BusinessCardFieldParser、VCardExporter、CardImageCorrector、CardTextExtractor、Tests/UITests、spec/test-suite/data-model/acceptance-report/README | UI/Domain/Data/Services/测试/文档 | 是（新增可选 `BusinessCard.quad`、`CardTextExtractor.extract(from:)`；旧调用保持默认实现，旧存档缺键为 nil） |

> 关键点：所有增量都是**追加**或**在模块内修改**，没有出现「AI 顺手重构整个工程」的情况。
> 唯一一次接口级改动（vCard 文件名规则）先改规格、再加用例，然后才改实现。

---

## 4. 人工验证记录

| 验证项 | 方法 | 结论 |
| --- | --- | --- |
| 字段不编造（§8） | 逐字段对照 C01/C07/C21/C31 原文 | 通过：缺失字段保持 nil；显式「无」被拦截 |
| 电话展示格式 | Swift 实现 vs Ground Truth vs Python 生成器三方对照 | 通过：同一契约 |
| 数据集虚构性 | 全量扫描姓名/公司/号码/邮箱域名 | 通过：无真实个人信息 |
| vCard 映射 | 逐行对照 `docs/data-model.md` §5 | 通过 |
| 取消不落库 / 手动录入取消返回名片夹 | `ScannerDismissalTests`（✅）+ `ExceptionPathUITests` | 规则单测通过；UI 端到端在 CI 运行 2（4/4）与运行 5（5/5，含保存用例）均真实通过 |
| 识别失败可手动录入 | UI 测试 + 代码审查 | `testUnrecognizableImageOffersManualFallback` 在 CI 运行 2 与运行 5 中均真实通过 |
| 识别 → 确认 → 保存 → 列表出现 | `ExceptionPathUITests.testSaveAfterRecognitionAddsCard` | ✅ CI 运行 7 真实通过（13.292 s；运行 5 该套件 5 例合计 64.233 s） |
| 删除标签不删名片 | UI 测试 + 单测 | 单测通过；UI 用例 CI 运行 6 真实通过（89.438 s，§2.14 的滚动修复生效），运行 7 复跑 47.843 s 通过 |
| 编辑姓名后详情与列表一致 | `CardListUITests.testEditNameUpdatesListAndDetail` | ✅ CI 运行 7 真实通过（28.750 s）；运行 5 因二次点击失败、运行 6 因拖拽导致键入前等待 App 空闲超时仍失败（§2.14→§2.16），§2.16 的输入方式替换生效 |
| UI 截图证据可用 | `scripts/verify_ui_screenshots.py` + 逐张目视核对 | ✅ 运行 7 导出 7 张 PNG（工件 467 225 B）；结构校验 exit 0；逐张核对 35 项：30 ✅ / 5 ⚠️ / 0 ❌（`docs/ui-screenshot-comparison.md`） |

> 「待 CI 确认」表示用例已写好且本地静态审查通过，但尚未在模拟器/CI 上真实运行过。
> 这一类项目不标记为通过。

---

## 5. AI 能力边界分析（Week 6）

参照作业 §8，对本次 AI 协作的边界做诚实评估：

### 5.1 AI 做得好、可以放手的部分

- **样板代码与界面装配**：SwiftUI 列表/表单/导航、XcodeGen 配置、CI YAML——规格清楚时一次成型，人工主要审查标识符和状态。
- **规则明确的文本解析**：标签匹配、电话分组、vCard 转义——只要规格写成可判定的规则，AI 实现与测试的迭代很快。
- **测试脚手架**：从规格条目到 XCTest 用例的映射，人工只要核对断言是否真的验证了场景。

### 5.2 AI 容易出错、必须人工盯的部分

- **「看起来对」的启发式**：AI 倾向于让解析器「总能填上字段」。必须在 Prompt 中明确
  「无法确认返回 nil」，并在审查中专门找「凭空补全」。
- **平台差异**：SwiftPM 与 Xcode 的模块边界（`canImport` 在 Windows 上会定义 `Xcode`）、
  iOS 16 的 `LabeledContent` 合并无障碍子元素、多个 `.sheet` 只有最后一个生效——这些都靠实际构建与测试暴露，不能靠推断。
- **UI 测试的稳定性**：中文输入、系统分享面板、系统权限弹窗在模拟器上的行为与真机不同。
  AI 写出的用例可能「断言了不存在的东西」，必须用真实运行结果校正。
- **数据虚构风险**：AI 生成测试数据时可能混入真实姓名/号码。本项目用统一检查脚本 +
  example.com/555 号段规则约束。

### 5.3 本项目如何把 AI 限制在规格之内

1. 规格先于代码：`docs/spec.md` 是唯一依据，Prompt 不引入规格外功能。
2. 回归保护：每次改动跑全量测试；数据集用例（40/40）防止解析器「修一个坏一个」。
3. 证据链：`rawOCRText` 随名片保存，任何字段都能追溯到 OCR 原文。
4. 不编造：显式空值占位机制 + 未分类行 + 测试断言（T09）。
5. 文档诚实：未运行的结果写成待运行；已知差距列在 `docs/spec.md` §9。

### 5.4 支撑上述结论的实测数字（均见 §6、§8 与 `docs/ocr-accuracy.md`）

| 观察 | 实测证据 | 说明 |
| --- | --- | --- |
| AI 能「一次成型」的部分确实一次成型 | 增量 §2.1（工程骨架）、§2.2（数据模型）在首个 CI 轮次即整体编译通过；失败集中在 UIKit 图像加载与 `@MainActor` 边界（运行 1，4 处） | 样板代码、数据模型、XcodeGen 定义只需规格清楚，人工审查标识符 |
| AI 的启发式倾向会被真实数据打脸 | B 层 427/440 → 429/440：13 处错误里只有 2 处是规则可修的解析粘连（C02/C03，§2.14），其余 11 处是 Vision 侧字符错误，加规则无法修回 | 解析器自身在 A 层 440/440 全对，说明错误来自概率性 OCR 而非规则；受控切分（只认部门/地址）证明规则可精确收窄 |
| AI 写 UI 测试的最初版本不稳定 | 运行 2、5、6 共 3 类失败（AX 点击、二次聚焦、长按拖拽后 60 s 空闲等待），全部由真实运行日志定位（§2.11、§2.14、§2.16），每类失败只改测试辅助函数、断言未放宽 | UI 自动化是 AI 最不擅长的部分，必须靠 `.xcresult` 日志与 `t = ...` 交互记录归因 |
| 「断言通过」≠「界面没变」 | 运行 7 → 8：App 代码未变，7 张截图逐像素差异仍为 5 232 / 7 003 500 = 0.075%，全部来自状态栏时钟与搜索框光标（`docs/ui-screenshot-comparison.md` §7.1）；运行 8 → 9：S05 出现表单整体下垂约 5 px 的排版抖动（104 237 px = 10.4185%，内容一致）；运行 9 → 10：同一表单再下垂 6 px（相对运行 8 累计 11 px）；运行 10 → 11：回到运行 8 的基线（对齐 −11 行，强差异 8 553）；运行 8 → 11：第 60 行以下 0 px 差异（只剩状态栏时钟与 S03 光标 176 px）。采样到运行 13 时 S05 只有三种位置，运行 7、8、11、12、13 逐像素一致（运行 8 → 12、8 → 13 与 12 → 13 的 S05 第 60 行以下均为 0 px 差异；运行 8 → 13 的 7 张截图第 60 行以下也全部零差异）。**运行 14 起改为只做相邻两次运行**的逐张比对：13 → 14 里 S05 出现**第四种位置 A + 18 行**（白卡区间 x=40：378–841 / 963–1306 → 396–859 / 981–1324），按对齐后的强像素最小化（dy=+18，3 426 px；残差 53 981 / 942 000，>64 级 172 px；暗像素 IoU 0.9204 灰度 / 0.9536 三通道和）判定为同一元素集整体位移，不是内容回归。运行 14 → 15 则是**回到基线附近**：白卡区间 380–843 / 965–1308 相对 A 只差 2 行（第五种位置 E = A + 2），整页 naive 差异 169 411 px 中行 98 以下的最大通道差 ≤30，强差异全部落在行 60–97 的状态栏/工具栏条带——表单位移消失、条带单独变化，同样不是内容回归（§7.8）。运行 15 → 16 出现**第六种位置 F = A + 10**（白卡区间 x=40：380–843 / 965–1308 → 388–851 / 973–1316）：按行带对齐，内容整体下移 8 行后表单区（300–800）强差异为 **0**，状态栏带（60–82）在 dy=0 对齐；F 与运行 10 的 C（A + 11）在错开 1 行处只剩 94 px（dy=0 为 29 277），因此是独立取值而非旧位置复现。十次采样（运行 7–16）里 S05 只有六种取值，仍是离散状态（§7.9） | 截图证据与断言互补；像素基线需要先固定时间、光标状态与模拟器排版参数，三者在当前环境均不可控。对齐的判定标准也需固定：按「不改动任何像素的差异数」最小化会选中边界位移（8 → 10 会误选 dy=+8，计 85 373 px，其中 >64 级 32 276 px 是错位双线），按 >32 灰度级像素最小化才对准元素的真实位移（8 → 10 为 dy=+11，10 → 11 为 dy=−11）——方法说明与复算脚本见 `docs/ui-screenshot-comparison.md` §7.3、§7.4、§7.7 |
| 云端流水线本身需要单独验证 | 运行 3（目的地缺失，§2.12）、运行 4（workflow 被拒、0 job，§2.13）、运行 8（首次在 CI 内执行截图结构校验）、运行 11（run 级时间戳比 job/step 晚 1 小时，§2.21） | 「YAML 能解析」不等于「GitHub 接受」；CI 的每一步都应有一次真实运行的验证记录。平台元数据也不能当作单一事实来源——引用步骤时间时以日志与 step 记录为准 |
| 一致但不代表性能 | XCTest 与 XCUITest 每轮全绿时，UI 合计耗时 252.850 s（运行 7）→ 288.092 s（运行 8）→ 204.497 s（运行 9）→ 321.292 s（运行 10）→ 222.892 s（运行 11）→ 291.889 s（运行 12）→ 289.198 s（运行 13）→ 419.040 s（运行 14）→ 186.817 s（运行 15，最快的一轮）→ 297.929 s（运行 16），单项最大波动 47.843 s → 112.195 s（Tag），运行 14 的 EditsSurviveRelaunch 94.038 s、Export 78.183 s 也明显偏慢 | 模拟器调度波动大，CI 计时不能当性能回归指标；本项目的性能结论只用确定性单测。运行 14（≈24 min）与运行 15（≈7 min）的提交之间只有文档差异，UI 合计耗时相差 232 s，是最直接的例子 |
| 概率性能力可复现但不可承诺 | B 层运行 6、7、8、9、10、11、12、13、14、15、16 十一次同为 429/440（运行 7 → 8 → 9 → 10 → 11 → 12 → 13 → 14 → 15 → 16 工件除 `generatedAt` 外逐字节相同）；同一批 40 张名片上 31/40 整卡全对 | 相同环境 + 相同图像 → 相同结果；因此报告写具体环境下的实测值，不写「准确率约为…」 |

**结论**：AI 在「规格清楚、可判定、可回归」的部分可以放手；在「看起来对即可」的启发式、
平台差异、UI 自动化稳定性、以及任何未经过真实运行验证的结论上必须人工盯。本项目的做法是
在每个增量里都写清「AI 做了什么 / 人核了什么 / 哪一轮 CI 证明了它」，而不是只展示最终全绿的结果。

---

## 6. 回归结果记录

| 日期 | 范围 | 命令 | 结果 | 备注 |
| --- | --- | --- | --- | --- |
| 2026-10-31 | 领域 32 + 数据 12 | `swift test`（Windows，Swift 6.4.2） | 44/44 通过 | 不含 Vision/UIKit 用例 |
| 2026-11-01 | 领域 32 + 扫描流程 4 + 数据 12 | `swift test`（Windows，Swift 6.4.2） | 48/48 通过 | 2.9 新增 `ScannerDismissalTests`；仍不含 Vision/UIKit 用例 |
| 2026-10-31 | 数据集 | `python scripts/verify_test_cards.py` | 通过（41 张 / 164 图像） | — |
| 2026-11-01 | XCTest + XCUITest（iOS 模拟器） | GitHub Actions `build-and-test`（[运行 2](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41229690851)） | XCTest 42 + 12 通过；UI 7/12 通过（5 例失败） | 失败全部是 XCUITest 点击工具栏 `Menu` 的 AX 错误，修复见 §2.11；修复后待重跑 |
| 2026-11-01 | XCTest + XCUITest（iOS 模拟器） | GitHub Actions `build-and-test`（[运行 3](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41231201327)） | ❌ 未进入测试阶段 | 镜像未注册模拟器，`build-for-testing` 报找不到 iPhone SE / iOS 18.5；环境问题，修复见 §2.12 |
| 2026-11-01 | 全部 CI job | GitHub Actions（[运行 4](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41231848508)） | ❌ 未启动任何 job | job 名称使用 `${{ env.* }}` 被 GitHub 拒绝（job 数 0，瞬时结束）；修复见 §2.13 |
| 2026-11-01 | XCTest + XCUITest（iOS 模拟器） | GitHub Actions `build-and-test`（[运行 5](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41232174313)） | XCTest 42 + 12 通过；UI 10/13 通过（名片夹 5/8） | 3 个失败：编辑类 2 例（对已聚焦输入框二次点击导致新旧文本拼接）、标签 1 例（标签区在首屏之下）；修复见 §2.14，待运行 6 |
| 2026-11-01 | B 层端到端准确率 | CI `ocr-accuracy-report` 工件（[运行 5](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41232174313)） | ✅ 40/40 张完成识别；字段级 427/440 = 97.0%；召回 235/248 = 94.8%；缺失精度 192/192；虚构 0 | 13 处错误：2 处解析粘连（已修 §2.14）、11 处 OCR 侧（5 处竖排名单字未检出 + 6 处字符误识），详见 `docs/ocr-accuracy.md` §5.3 |
| 2026-11-01 | 领域 39 + 数据 12 | `swift test`（Windows，Swift 6.4.2，`SDKROOT` 指向 Windows.sdk） | 51/51 通过 | 2.14 新增 3 例粘连标签单测；仍不含 Vision/UIKit 用例 |
| 2026-11-01 | XCTest + XCUITest（iOS 模拟器） | GitHub Actions `build-and-test`（[运行 6](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41234214941)） | XCTest 45 + 12 通过；UI 11/13 通过（名片夹 6/8） | 标签用例已通过；两例编辑用例因 `typeText` 前等待 App 空闲 60 s 超时失败（§2.16），修复待运行 7 |
| 2026-11-01 | B 层端到端准确率 | CI `ocr-accuracy-report` 工件（[运行 6](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41234214941)） | ✅ 40/40 张完成识别；字段级 429/440 = 97.5%；召回 237/248 = 95.6%；缺失精度 192/192；虚构 0；整卡 31/40 = 77.5% | C02/C03 解析粘连已消除；剩余 11 处全为 OCR 侧（5 处竖排姓名 + 6 处字符误识），详见 `docs/ocr-accuracy.md` §5.4 |
| 2026-11-01 | XCTest + XCUITest（iOS 模拟器） | GitHub Actions `build-and-test`（[运行 7](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41279949458)） | ✅ XCTest 45 + 12 通过；UI 13/13 通过（名片夹 8/8、异常路径 5/5） | **首次全绿**（结论 success）：两例编辑用例 28.750 s / 24.658 s 通过（§2.16 生效）；导出 UI 截图 7 张并上传 `ui-screenshots` 工件（467 225 B） |
| 2026-11-01 | B 层端到端准确率 | CI `ocr-accuracy-report` 工件（[运行 7](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41279949458)） | ✅ 40/40 张完成识别；字段级 429/440 = 97.5%；召回 237/248 = 95.6%；缺失精度 192/192；虚构 0；整卡 31/40 = 77.5% | 51.344 s；40/40 张逐卡 OCR 原文与字段判定与运行 6 完全一致（测试/CI 改动未触及识别链路），详见 `docs/ocr-accuracy.md` §5.5 |
| 2026-11-01 | XCTest + XCUITest（iOS 模拟器） | GitHub Actions `build-and-test`（[运行 8](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41281795449)） | ✅ XCTest 45 + 12 通过；UI 13/13 通过（名片夹 8/8、异常路径 5/5）；B 层 40/40 | Week 6 文档批次的独立回归，结论 success：UI 13 例合计 288.092 s（两例编辑用例 20.570 s / 20.044 s）；截图导出 7 张，`ui-screenshots` 工件 467 054 B |
| 2026-11-01 | B 层端到端准确率 | CI `ocr-accuracy-report` 工件（[运行 8](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41281795449)） | ✅ 40/40 张完成识别；字段级 429/440 = 97.5%；召回 237/248 = 95.6%；缺失精度 192/192；虚构 0；整卡 31/40 = 77.5% | 39.442 s；与运行 7 工件逐字节比对仅生成时间戳不同，逐卡结果完全一致（错误构成同 `docs/ocr-accuracy.md` §5.5）；截图逐像素对比见 `docs/ui-screenshot-comparison.md` §7 |
| 2026-11-01 | XCTest + XCUITest（iOS 模拟器） | GitHub Actions `build-and-test`（[运行 9](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41283224211)） | ✅ XCTest 45 + 12 通过；UI 13/13 通过（名片夹 8/8、异常路径 5/5）；B 层 40/40 | 纯文档增量回归，结论 success（07:03:15Z–07:10:35Z）：UI 13 例合计 204.497 s（两例编辑用例 21.424 s / 21.192 s）；截图导出 7 张，`ui-screenshots` 工件 480 239 B |
| 2026-11-01 | B 层端到端准确率 | CI `ocr-accuracy-report` 工件（[运行 9](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41283224211)） | ✅ 40/40 张完成识别；字段级 429/440 = 97.5%；召回 237/248 = 95.6%；缺失精度 192/192；虚构 0；整卡 31/40 = 77.5% | 30.892 s；与运行 7 工件比对仅 `generatedAt` 不同；截图逐像素对比发现 S05 约 5 px 排版抖动，见 `docs/ui-screenshot-comparison.md` §7.2 |
| 2026-11-01 | XCTest + XCUITest（iOS 模拟器） | GitHub Actions `build-and-test`（[运行 10](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41284584464)） | ✅ XCTest 45 + 12 通过；UI 13/13 通过（名片夹 8/8、异常路径 5/5）；B 层 40/40 | §2.19 文档更正批次的独立回归，结论 success（07:23:18Z–07:33:41Z）：准备模拟器 24 s、XcodeGen 缓存命中；UI 13 例合计 321.292 s（两例编辑用例 25.784 s / 23.971 s）；截图导出 7 张，`ui-screenshots` 工件 480 334 B |
| 2026-11-01 | B 层端到端准确率 | CI `ocr-accuracy-report` 工件（[运行 10](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41284584464)） | ✅ 40/40 张完成识别；字段级 429/440 = 97.5%；召回 237/248 = 95.6%；缺失精度 192/192；虚构 0；整卡 31/40 = 77.5% | 37.738 s；与运行 9 工件比对仅 `generatedAt`（07:10:20Z → 07:33:25Z）不同；S05 相对运行 9 再下移 6 px，见 `docs/ui-screenshot-comparison.md` §7.3 |
| 2026-11-01 | XCTest + XCUITest（iOS 模拟器） | GitHub Actions `build-and-test`（[运行 11](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41288191075)） | ✅ XCTest 45 + 12 通过；UI 13/13 通过（名片夹 8/8、异常路径 5/5）；B 层 40/40 | §2.20 文档批次的独立回归，结论 success（步骤时间 08:17:04Z–08:28:43Z，run 级时间见 §2.21）：UI 13 例合计 222.892 s（两例编辑用例 21.128 s / 24.029 s）；截图导出 7 张，`ui-screenshots` 工件 467 313 B；S05 与运行 8 逐像素一致 |
| 2026-11-01 | B 层端到端准确率 | CI `ocr-accuracy-report` 工件（[运行 11](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41288191075)） | ✅ 40/40 张完成识别；字段级 429/440 = 97.5%；召回 237/248 = 95.6%；缺失精度 192/192；虚构 0；整卡 31/40 = 77.5% | 39.680 s；与运行 10 工件比对仅 `generatedAt`（07:33:25Z → 08:28:27Z）不同；S05 相对运行 10 回到运行 8 的基线，见 `docs/ui-screenshot-comparison.md` §7.4 |
| 2026-11-01 | UI 截图结构与来源 | 本机 `python scripts/verify_ui_screenshots.py docs/ui-screenshots` | ✅ 通过（7 张齐全、来源用例一致、750×1334） | 用运行 7 的真实工件；入库副本见 `docs/ui-screenshots/` |
| 2026-11-01 | XCTest + XCUITest（iOS 模拟器） | GitHub Actions `build-and-test`（[运行 12](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41292037678)） | ✅ XCTest 45 + 12 通过；UI 13/13 通过（名片夹 8/8、异常路径 5/5）；B 层 40/40 | §2.21 文档批次的独立回归，结论 success（09:11:38Z–09:25:13Z，run 级与 job/step 时间一致）：准备模拟器 30 s、XcodeGen 缓存命中；UI 13 例合计 291.889 s（两例编辑用例 32.084 s / 24.956 s）；截图导出 7 张，`ui-screenshots` 工件 466 693 B；S05 第 60 行以下与运行 8 零差异 |
| 2026-11-01 | B 层端到端准确率 | CI `ocr-accuracy-report` 工件（[运行 12](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41292037678)） | ✅ 40/40 张完成识别；字段级 429/440 = 97.5%；召回 237/248 = 95.6%；缺失精度 192/192；虚构 0；整卡 31/40 = 77.5% | 56.552 s；与运行 11 工件比对仅 `generatedAt`（08:28:27Z → 09:24:54Z）不同；S05 仍为状态 A，见 `docs/ui-screenshot-comparison.md` §7.5 |
| 2026-11-01 | XCTest + XCUITest（iOS 模拟器） | GitHub Actions `build-and-test`（[运行 13](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41295356550)） | ✅ XCTest 45 + 12 通过；UI 13/13 通过（名片夹 8/8、异常路径 5/5）；B 层 40/40 | §2.22 文档批次的独立回归，结论 success（09:57:52Z–10:12:17Z，run 级与 job/step 时间一致）：准备模拟器 37 s、XcodeGen 缓存命中；UI 13 例合计 289.198 s（两例编辑用例 22.528 s / 29.670 s）；截图导出 7 张，`ui-screenshots` 工件 467 309 B；S05 与运行 8 第 60 行以下零差异，S03 光标不可见 |
| 2026-11-01 | B 层端到端准确率 | CI `ocr-accuracy-report` 工件（[运行 13](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41295356550)） | ✅ 40/40 张完成识别；字段级 429/440 = 97.5%；召回 237/248 = 95.6%；缺失精度 192/192；虚构 0；整卡 31/40 = 77.5% | 67.147 s；与运行 12 工件比对仅 `generatedAt`（09:24:54Z → 10:11:56Z）不同；S05 仍为状态 A（第七次采样），见 `docs/ui-screenshot-comparison.md` §7.6 |
| 2026-11-01 | XCTest + XCUITest（iOS 模拟器） | GitHub Actions `build-and-test`（[运行 14](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41297137634)） | ✅ XCTest 45 + 12 通过；UI 13/13 通过（名片夹 8/8、异常路径 5/5）；B 层 40/40 | §2.23 文档批次的独立回归，结论 success（10:21:29Z–10:45:53Z，run 级与 job/step 时间一致）：准备模拟器 62 s、XcodeGen 缓存命中；UI 13 例合计 419.040 s（最慢一轮：EditsSurviveRelaunch 94.038 s、Export 78.183 s）；截图导出 7 张，`ui-screenshots` 工件 480 727 B；S05 为第四种位置 A + 18 行，S03 光标可见（176 px，与运行 9 数值相同） |
| 2026-11-01 | B 层端到端准确率 | CI `ocr-accuracy-report` 工件（[运行 14](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41297137634)） | ✅ 40/40 张完成识别；字段级 429/440 = 97.5%；召回 237/248 = 95.6%；缺失精度 192/192；虚构 0；整卡 31/40 = 77.5% | 46.582 s；与运行 13 工件比对仅 `generatedAt`（10:11:56Z → 10:45:34Z）不同（第九次逐字节相同的复跑）；S05 第四种位置与 S03 光标见 `docs/ui-screenshot-comparison.md` §7.7 |
| 2026-11-01 | XCTest + XCUITest（iOS 模拟器） | GitHub Actions `build-and-test`（[运行 15](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41299729593)） | ✅ XCTest 45 + 12 通过；UI 13/13 通过（名片夹 8/8、异常路径 5/5）；B 层 40/40 | §2.24 文档批次的独立回归，结论 success（10:57:34Z–11:05:07Z，run 级与 job/step 时间一致）：准备模拟器 13 s、build-for-testing 20 s、XcodeGen 缓存命中；UI 13 例合计 **186.817 s（本项目最快的一轮）**；截图导出 7 张，`ui-screenshots` 工件 479 215 B（id 13080748693）；S05 回到基线附近（A + 2 行，强差异集中在行 60–97 的状态栏/工具栏条带），S03 光标可见（176 px） |
| 2026-11-01 | B 层端到端准确率 | CI `ocr-accuracy-report` 工件（[运行 15](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41299729593)） | ✅ 40/40 张完成识别；字段级 429/440 = 97.5%；召回 237/248 = 95.6%；缺失精度 192/192；虚构 0；整卡 31/40 = 77.5% | 30.464 s（本项目最快的 B 层）；与运行 14 工件比对仅 `generatedAt`（10:45:34Z → 11:04:54Z）不同（第十次逐字节相同的复跑）；`ocr-accuracy-report` 工件 id 13081480270（13 482 B）；S05 位置与 S03 光标见 `docs/ui-screenshot-comparison.md` §7.8 |
| 2026-11-01 | XCTest + XCUITest（iOS 模拟器） | GitHub Actions `build-and-test`（[运行 16](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41301338809)） | ✅ XCTest 45 + 12 通过；UI 13/13 通过（名片夹 8/8、异常路径 5/5）；B 层 40/40 | §2.25 文档批次的独立回归，结论 success（11:18:56Z–11:34:04Z，run 级与 job/step 时间一致）：准备模拟器 10 s、build-for-testing 40 s、XcodeGen 缓存命中；UI 13 例合计 297.929 s；截图导出 7 张，`ui-screenshots` 工件 480 276 B（id 13082146726）；S05 为第六种位置 A + 10 行，S03 光标可见（176 px、主色 (0,122,255)、最大蓝过量 255） |
| 2026-11-01 | B 层端到端准确率 | CI `ocr-accuracy-report` 工件（[运行 16](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41301338809)） | ✅ 40/40 张完成识别；字段级 429/440 = 97.5%；召回 237/248 = 95.6%；缺失精度 192/192；虚构 0；整卡 31/40 = 77.5% | 53.229 s；与运行 15 工件比对仅 `generatedAt`（11:04:54Z → 11:33:43Z）不同（第十一次逐字节相同的复跑）；`ocr-accuracy-report` 工件 id 13081399504（13 482 B）；S05 第六种位置见 `docs/ui-screenshot-comparison.md` §7.9 |
| （Week 6 验收） | T01–T20 | `docs/test-suite.md` 全量 | 自动化部分已在运行 7 全部真实通过；人工清单（M1–M10）待执行 | 只记录真实结果；汇总报告 `docs/acceptance-report.md`（2026-11-01 编写，人工项与参考环境锁定如实列为待办） |
| 2026-12-10 | XCTest + XCUITest（iOS 模拟器，CC-Rework / iOS 27.2） | `xcodebuild test-without-building … -destination 'platform=iOS Simulator,name=CC-Rework,OS=27.2'` | ✅ 87/87：CamCardCloneTests 57、CamCardDataTests 14、XCUITest 16 | Week 7 返修全量；**不跳过 VisionAccuracyTests**。B 层 40/40、字段级 415/440 = 94.3%、虚构 0；同机未修改 HEAD 基线 414/440 = 94.1%。日志 `build/test-full.log` |
| 2026-12-10 | B 层同机基线对照 | 同上，`git archive HEAD` 复制到 `~/dev/cc-baseline` | 414/440 = 94.1%；整卡 20/40 | 用于区分「本轮改动收益」与「iOS 27.2 OCR 环境差异」；C01 website `.eau.cn` → `.edu.cn` 是本轮唯一逐卡变化 |

---

## 7. 给后续维护者的建议

- 新增字段规则时，先在 `docs/spec.md` §4.5 写清楚判定条件，再在 `FieldParserTests` 加一个样例，
  最后才改解析器——不要在 Prompt 里直接说「优化一下解析」。
- 修改无障碍标识符等于修改规格：同步更新 `docs/spec.md` §3、UI 测试与本文档。
- CI 失败时先看日志再改代码；不要为了「变绿」放宽断言。

---

## 8. CI 建设记录（真实运行）

> 只记录 GitHub Actions 的实际运行结果；每轮附运行链接、失败原因与修复提交。

| 轮次 | 运行 | static | build-and-test | 说明 |
| --- | --- | --- | --- | --- |
| 1 | [41229496692](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41229496692)（commit `ecb5056`） | ✅ 通过 | ❌ `build-for-testing` 失败 | 4 个编译错误：`SampleCards.install` 在非隔离上下文调用 `CardStore` 的 `@MainActor` 方法（3 处）；`CardDetailView` 误用 `ImageStore.data(for:)` 参数标签（应为 `forRelativePath:`）。修复提交 `96ab470` |
| 2 | [41229690851](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41229690851)（commit `96ab470`） | ✅ 通过 | ❌ `test-without-building` 失败 | 编译通过。XCTest：`CamCardCloneTests` 42/42、`CamCardDataTests` 12/12；XCUITest：`ExceptionPathUITests` 4/4、`CardListUITests` 3/8。5 个失败点全部是对详情页工具栏菜单 `detail-menu` 调用 `.tap()` 时 XCUITest 的 AX scroll-to-visible 报 `kAXErrorCannotComplete`（点击点 {-1, -1}），被测功能本身正常；修复提交为 §2.11 的 `openCardMenu` 坐标点击。本轮提交不含 B 层步骤（当时未提交），故无准确率工件 |
| 3 | [41231201327](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41231201327)（commit `e4c805c`） | ✅ 通过 | ❌ `build-for-testing` 失败（环境） | 编译未开始：`xcodebuild: error: Unable to find a device matching the provided destination specifier: { platform:iOS Simulator, OS:18.5, name:iPhone SE (3rd generation) }`；该 scheme 的可用目的地只剩「My Mac」与两个占位符。运行 1、2 与本轮镜像与 Xcode 版本完全相同（macos-15-arm64 / `20261028.0489.1` / Xcode 16.4 `16F6`），属镜像未注册预置模拟器的偶发问题（actions/runner-images#12948）。B 层、摘要、工件步骤均因没有 xctestrun 而跳过；修复提交见 §2.12（simctl 显式创建模拟器 + 按 UDID 选取目的地） |
| 4 | [41231848508](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41231848508)（commit `047137e`） | ❌ 未运行 | ❌ 未运行 | **workflow 未被接受，0 个 job**：`created_at` 与 `updated_at` 均为 18:56:56Z。运行 3→4 的 CI 改动中唯一的结构变化是 job 名称使用了 `${{ env.SIM_RUNTIME }}`，而 `jobs.<id>.name` 不允许 `env` 上下文。本地 actionlint 1.7.12 原样复现该错误；修复提交见 §2.13（job 名称改回字面量 + static job 增加 actionlint） |
| 5 | [41232174313](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41232174313)（commit `016e0e8`） | ✅ 通过（全部步骤） | ❌ `test-without-building` 失败 | 首轮全链路运行。XCTest：`CamCardCloneTests` 42/42、`CamCardDataTests` 12/12；XCUITest：`ExceptionPathUITests` 5/5（含保存用例）、`CardListUITests` 5/8。3 个失败：`testEditNameUpdatesListAndDetail`、`testEditsSurviveRelaunch`（对已聚焦输入框二次 `.tap()` 触发 AX scroll-to-visible 失败，删除被吞、新值追加），`testTagCreateFilterAndDelete`（标签区在首屏之下，`.tap()` 不滚动）。B 层步骤在测试失败后仍正常执行：40/40 张完成识别、虚构 0、字段级 427/440 = 97.0%，工件已上传。修复见 §2.14 |
| 6 | [41234214941](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41234214941)（commit `08c1730`） | ✅ 通过（全部步骤） | ❌ `test-without-building` 失败 | 运行 5 修复后的复跑。XCTest：`CamCardCloneTests` 45/45（`FieldParserTests` 26，含新增 3 例粘连标签）、`CamCardDataTests` 12/12；XCUITest：`ExceptionPathUITests` 5/5、`CardListUITests` 6/8（13 例中 11 例通过）。`testTagCreateFilterAndDelete` 89.438 s 通过；`testEditNameUpdatesListAndDetail`（99.747 s）、`testEditsSurviveRelaunch`（102.165 s）失败——键入选区方案中的两次 1 s 长按拖拽后，`typeText` 前等待 App 空闲 60 s 超时，只键入部分字符。B 层：40/40 张完成识别、虚构 0、字段级 429/440 = 97.5%、整卡 31/40（C02/C03 解析粘连已消除）。修复见 §2.16 |
| 7 | [41279949458](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41279949458)（commit `c499448`） | ✅ 通过（全部步骤） | ✅ **通过**（首次全绿） | 本轮提交 §2.15 的截图取证与导出、§2.16 的输入方式替换，以及运行 5/6 的真实结果文档。`build-for-testing` ✅、`test-without-building` ✅（06:13:31Z–06:26:39Z，结论 success）。XCTest：`CamCardCloneTests` 45/45（`FieldParserTests` 26、`FixtureParserTests` 3、`ImageCorrectionTests` 3、`OCRServiceTests` 3、`ScannerDismissalTests` 4、`VCardExporterTests` 6）、`CamCardDataTests` 12/12。XCUITest 13/13：`CardListUITests` 8/8（208.802 s；两例编辑 28.750 s / 24.658 s 通过）、`ExceptionPathUITests` 5/5（44.047 s）。B 层：40/40 张、虚构 0、字段级 429/440 = 97.5%、整卡 31/40，与运行 6 逐卡一致。UI 截图导出 `PNG 数量：       7`，工件 `ui-screenshots`（467 225 B）已上传；失败工件步骤按 `if: failure()` 跳过，属预期 |
| 8 | [41281795449](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41281795449)（commit `e28da4b`） | ✅ 通过（全部步骤：checkout、setup-python、PyYAML、YAML 校验、actionlint、数据集校验、py_compile 预检；06:40:52Z–06:41:01Z） | ✅ 通过（06:41:03Z–06:54:43Z，结论 success） | §2.17「UI 截图对比、截图入库与结构校验」批次的独立回归。步骤：`build-for-testing` ✅（06:41:35Z–06:42:09Z）、`运行测试（test-without-building）` ✅（06:42:09Z–06:52:29Z）、`B 层` ✅（06:52:29Z–06:54:33Z）、`导出 UI 截图` ✅、`上传 UI 截图` ✅；`安装 XcodeGen` 因缓存命中跳过、失败工件步骤 `if: failure()` 跳过，均属预期。XCTest：`CamCardCloneTests` 45/45、`CamCardDataTests` 12/12。XCUITest 13/13（288.092 s）：`CardListUITests` 8/8（238.531 s：Delete 25.495 / Detail 13.806 / EditName 20.570 / EditsSurviveRelaunch 20.044 / Export 14.397 / FirstLaunch 7.716 / Search 24.307 / Tag 112.195）、`ExceptionPathUITests` 5/5（49.561 s：CameraPermissionDenied 12.106 / Cancelling 11.267 / FixtureImages 0.113 / SaveAfterRecognition 14.586 / Unrecognizable 11.490）。B 层：40/40 张、虚构 0、字段级 429/440 = 97.5%、召回 237/248、缺失精度 192/192、整卡 31/40，与运行 7 **逐卡及逐字节一致**（工件仅生成时间戳不同）。截图 `PNG 数量：       7` 并上传 `ui-screenshots`（467 054 B），结构校验通过；工件 `ocr-accuracy-report` 13 482 B |
| 9 | [41283224211](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41283224211)（commit `e24f864`） | ✅ 通过（全部步骤：checkout、setup-python、PyYAML、YAML 校验、actionlint、数据集校验、py_compile 预检；07:03:17Z–07:03:24Z；API 记为 11 条步骤记录） | ✅ 通过（07:03:26Z–07:10:34Z，结论 success） | §2.18「T01–T20 验收报告与 SDD 归档」批次的独立回归（commit `e24f864`）。步骤：`准备模拟器` ✅（17 s）、`安装 XcodeGen` 缓存命中跳过、`build-for-testing` ✅（07:03:48Z–07:04:05Z）、`运行测试（test-without-building）` ✅（07:04:05Z–07:08:52Z）、`B 层` ✅（07:08:52Z–07:10:24Z）、`导出 UI 截图` ✅（07:10:26Z–07:10:28Z）、`上传 UI 截图` ✅（480 239 B）、`上传准确率报告` ✅（13 482 B）、失败工件步骤 `if: failure()` 跳过，均属预期。XCTest：`CamCardCloneTests` 45/45（"Executed 45 tests, with 0 failures … 5.033 s"）、`CamCardDataTests` 12/12（0.038 s）。XCUITest 13/13（204.497 s）：`CardListUITests` 8/8（164.348 s：Delete 25.325 / Detail 13.470 / EditName 21.424 / EditsSurviveRelaunch 21.192 / Export 12.789 / FirstLaunch 4.886 / Search 21.752 / Tag 43.509）、`ExceptionPathUITests` 5/5（40.149 s：CameraPermissionDenied 8.521 / Cancelling 9.263 / FixtureImages 0.067 / SaveAfterRecognition 12.011 / Unrecognizable 10.288）。B 层：`VisionAccuracyTests` ✅（30.892 s）：40/40 张、虚构 0、字段级 429/440 = 97.5%、召回 237/248、缺失精度 192/192、整卡 31/40；`ocr-accuracy-report.json`（152 940 B）与运行 7 仅 `generatedAt` 不同。截图 7 张逐张 `[通过] S01`–`[通过] S07`；与运行 8 逐像素比较：S01–S04、S06、S07 仅状态栏时间区差异，S05 因表单整体下垂约 5 px 差异 104 237 px（内容一致） |
| 10 | [41284584464](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41284584464)（commit `05c20f1`） | ✅ 通过（全部步骤；07:23:20Z–07:23:27Z；API 记为 11 条步骤记录，Complete job 为第 17 号步骤） | ✅ 通过（07:23:29Z–07:33:40Z，结论 success） | §2.19「步骤口径、复核提示与运行 9 截图差异落档」批次的独立回归。static 逐步时间：Set up job 07:23:21–22、checkout 22–23、setup-python 23、安装 PyYAML 23–24、校验 workflow YAML 24、actionlint 24–25、数据集校验 25、py_compile 25、Post setup-python 25、Post checkout 25、Complete job(=17) 25。macOS job：Set up job 07:23:30–31、checkout 31–32、选择 Xcode 16.4 32–33、`准备模拟器` ✅（07:23:33Z–07:23:57Z，24 s）、缓存 XcodeGen 57–58、`安装 XcodeGen` 缓存命中跳过、生成 Xcode 工程 58、`build-for-testing` ✅（07:23:58Z–07:24:21Z）、`运行测试（test-without-building）` ✅（07:24:21Z–07:31:34Z）、`B 层` ✅（07:31:34Z–07:33:30Z）、`准确率摘要` ✅（33:30）、`上传准确率报告` ✅（33:30–33:32）、`导出 UI 截图` ✅（33:32–33:35）、`上传 UI 截图` ✅（33:35–33:36）、`测试摘要` ✅（33:36）、失败工件步骤 `if: failure()` 跳过、Post 缓存 XcodeGen 36–37、Post checkout 37、Complete job 37–38。XCTest：`CamCardCloneTests` 45/45（"Executed 45 tests, with 0 failures … 3.867 s"，子套件 26 + 3 + 3 + 3 + 4 + 6）、`CamCardDataTests` 12/12（0.039 s）。XCUITest 13/13（321.292 s）：`CardListUITests` 8/8（267.362 s：Delete 102.681 / Detail 20.756 / EditName 25.784 / EditsSurviveRelaunch 23.971 / Export 14.907 / FirstLaunch 5.941 / Search 23.530 / Tag 49.787）、`ExceptionPathUITests` 5/5（53.937 s：CameraPermissionDenied 15.285 / Cancelling 12.037 / FixtureImages 0.271 / SaveAfterRecognition 14.508 / Unrecognizable 11.833）。B 层：`VisionAccuracyTests` ✅（37.738 s）：40/40 张、虚构 0、字段级 429/440 = 97.5%、召回 237/248、缺失精度 192/192、整卡 31/40；`ocr-accuracy-report.json`（152 940 B）与运行 9 仅 `generatedAt`（07:10:20Z → 07:33:25Z）不同。截图 7 张逐张 `[通过] S01`–`[通过] S07`，工件 `ui-screenshots` 480 334 B、`ocr-accuracy-report` 13 483 B；与运行 9 逐像素比较：S01–S04、S06、S07 只有状态栏时间与搜索框光标差异，S05 表单再下垂 6 px（100 064 px，对齐后热像素 5 872）；本地 `verify_ui_screenshots.py` 复核 exit 0 |
| 11 | [41288191075](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41288191075)（commit `2827935`） | ✅ 通过（全部步骤；job 级 09:16:53Z–09:17:02Z，步骤 08:16:54Z–08:16:58Z；11 条步骤记录） | ✅ 通过（步骤 08:17:04Z–08:28:43Z，结论 success） | §2.20「运行 10 结果落档与截图差异复算口径更正」批次的独立回归（`git diff 05c20f1 2827935`：6 个 `docs/` 文件、256 增 44 删）。步骤（job 级 API，共 19 条 step 记录）：Set up job 08:17:04–06、checkout 06–08、选择 Xcode 16.4 08、`准备模拟器` ✅（08:17:08Z–08:18:18Z，70 s；UDID `210784C8-…`）、缓存 XcodeGen 18:18–19、`安装 XcodeGen` 缓存命中跳过、生成 Xcode 工程 18:19、`build-for-testing` ✅（18:19–18:46，27 s）、`运行测试（test-without-building）` ✅（08:18:46Z–08:26:38Z）、`B 层` ✅（08:26:38Z–08:28:33Z）、准确率摘要 28:33、上传准确率报告 28:33–35、导出 UI 截图 28:35–40、上传 UI 截图 28:40–41、测试摘要 28:41、失败工件步骤 `if: failure()` 跳过、Post 缓存 XcodeGen 28:41、Post checkout 28:41–42、Complete job(=33) 28:42–43。XCTest：`CamCardCloneTests` 45/45（"Executed 45 tests, with 0 failures … 4.284 (8.262) seconds"；`FieldParserTests` 26 / 0.348 s、`FixtureParserTests` 3、`ImageCorrectionTests` 3、`OCRServiceTests` 3、`ScannerDismissalTests` 4、`VCardExporterTests` 6）、`CamCardDataTests` 12/12（0.097 (0.114) s）。XCUITest 13/13（222.892 s）：`CardListUITests` 8/8（171.491 s：Delete 22.538 / Detail 14.605 / EditName 21.128 / EditsSurviveRelaunch 24.029 / Export 13.549 / FirstLaunch 5.058 / Search 26.007 / Tag 44.577）、`ExceptionPathUITests` 5/5（51.401 s：CameraPermissionDenied 8.520 / Cancelling 12.970 / FixtureImages 0.185 / SaveAfterRecognition 16.482 / Unrecognizable 13.244）。B 层：`VisionAccuracyTests` ✅（39.680 s）：40/40 张、虚构 0、错位 0、可选字段误补 0，字段级 429/440 = 97.5%、召回 237/248、缺失精度 192/192、整卡 31/40；`ocr-accuracy-report.json`（152 940 B）与运行 10 仅 `generatedAt`（07:33:25Z → 08:28:27Z）不同。截图 7 张逐张 `[通过] S01`–`[通过] S07`，「UI 截图齐全」；工件 `ui-screenshots`（id 13076521746，467 313 B）、`ocr-accuracy-report`（id 13076108296，13 483 B），保留至 2026-12-01；本地 `verify_ui_screenshots.py .tools/ci/run11-artifacts/ui-screenshots` exit 0。与运行 10 逐像素比较：S01–S04、S06、S07 只有状态栏时钟（875–1 118 px），S03 另加搜索框光标（176 px），S05 为 0–749 列、11–1 321 行的整页差异 135 059 px，按 −11 行对齐后回到运行 8 的位置（强差异 8 553、残差 60 715）；与运行 8 比较：第 60 行以下 0 px 差异（S03 只有光标 176 px） |
| 12 | [41292037678](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41292037678)（commit `109dde4`） | ✅ 通过（全部步骤；09:11:40Z–09:11:46Z；11 条步骤记录，Complete job 为第 17 号步骤） | ✅ 通过（09:11:48Z–09:25:12Z，结论 success） | §2.21「运行 11 结果落档与 S05 离散状态更正」批次的独立回归（`git diff 2827935 109dde4`：6 个 `docs/` 文件、289 增 51 删）。run 级 `created_at` / `updated_at` 09:11:38Z–09:25:13Z 与 job/step 一致——运行 11 的 +1 小时偏移未复现。步骤（共 19 条 step 记录）：Set up job 09:11:48–49、checkout 49–51、选择 Xcode 16.4 51–52、`准备模拟器` ✅（09:11:52Z–09:12:22Z，30 s；UDID `F1A77E24-7214-4EE4-9970-AD21018C3367`）、缓存 XcodeGen 22–24、`安装 XcodeGen` 缓存命中跳过、生成 Xcode 工程 24、`build-for-testing` ✅（09:12:24Z–09:13:00Z，36 s）、`运行测试（test-without-building）` ✅（09:13:00Z–09:20:50Z）、`B 层` ✅（09:20:50Z–09:24:59Z）、准确率摘要 24:59–25:00、上传准确率报告 25:00–25:02、导出 UI 截图 25:02–25:07、上传 UI 截图 25:07–25:08、测试摘要 25:08、失败工件步骤 `if: failure()` 跳过、Post 缓存 XcodeGen 25:08、Post checkout 25:08–09、Complete job(=33) 25:09–11。XCTest：`CamCardCloneTests` 45/45（"Executed 45 tests, with 0 failures (0 unexpected) in 12.879 (19.430) seconds"；`FieldParserTests` 26 / 7.707 (8.496) s、`FixtureParserTests` 3 / 0.425 (5.001) s、`ImageCorrectionTests` 3 / 1.141 s、`OCRServiceTests` 3 / 3.598 s、`ScannerDismissalTests` 4 / 0.002 s、`VCardExporterTests` 6 / 0.007 s）、`CamCardDataTests` 12/12（0.116 (0.123) s）。XCUITest 13/13（291.889 (291.899) s）：`CardListUITests` 8/8（243.013 s：Delete 51.047 / Detail 31.927 / EditName 32.084 / EditsSurviveRelaunch 24.956 / Export 15.758 / FirstLaunch 5.890 / Search 29.788 / Tag 51.563）、`ExceptionPathUITests` 5/5（48.876 s：CameraPermissionDenied 10.012 / Cancelling 11.904 / FixtureImages 0.134 / SaveAfterRecognition 14.939 / Unrecognizable 11.887）。B 层：`VisionAccuracyTests` ✅（56.552 (56.553) s，套件 09:23:57.513Z–09:24:54.066Z）：40/40 张、虚构 0、错位 0、可选字段误补 0，字段级 429/440 = 97.5%、召回 237/248、缺失精度 192/192、整卡 31/40；`ocr-accuracy-report.json`（152 940 B）与运行 11 仅 `generatedAt`（08:28:27Z → 09:24:54Z）不同。截图 7 张逐张 `[通过] S01`–`[通过] S07`；工件 `ui-screenshots`（id 13078050790，466 693 B）、`ocr-accuracy-report`（id 13078165606，13 483 B）；本地 `verify_ui_screenshots.py .tools/ci/run12-artifacts/ui-screenshots` exit 0。与运行 11 逐像素比较：S01 1 024 / S02 1 110 / S03 1 200 / S04 1 058 / S05 441 / S06 441 / S07 542 px，除 S03 的 176 px 光标外全部在行 11–29；与运行 8 比较：第 60 行以下 0 px 差异（S03 只有光标 176 px），S05 仍为状态 A |
| 13 | [41295356550](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41295356550)（commit `6ce5136`） | ✅ 通过（全部步骤；09:57:55Z–09:58:02Z；11 条步骤记录，Complete job 为第 17 号步骤） | ✅ 通过（09:58:05Z–10:12:17Z，结论 success） | §2.22「把运行 12 的真实回归结果落档，并更正 S03 光标的像素口径」批次的独立回归（`git diff 109dde4 6ce5136`：6 个 `docs/` 文件、272 增 50 删）。run 级 `created_at` / `updated_at` 09:57:52Z–10:12:17Z 与 job/step 一致——运行 11 的 +1 小时偏移连续两轮未复现。步骤（共 19 条 step 记录）：Set up job 09:58:05–06、checkout 06–08、选择 Xcode 16.4 08–09、`准备模拟器` ✅（09:58:09Z–09:58:46Z，37 s；UDID `896B52C8-AF4E-4F12-ABC4-305F054FFF8E`）、缓存 XcodeGen 46–47、`安装 XcodeGen` 缓存命中跳过、生成 Xcode 工程 47–48、`build-for-testing` ✅（09:58:48Z–09:59:45Z，57 s）、`运行测试（test-without-building）` ✅（09:59:45Z–10:07:35Z）、`B 层` ✅（10:07:35Z–10:12:02Z）、准确率摘要 12:02、上传准确率报告 12:02–04、导出 UI 截图 12:04–09、上传 UI 截图 12:09–10、测试摘要 12:10–11、失败工件步骤 `if: failure()` 跳过、Post 缓存 XcodeGen 12:11、Post checkout 12:11–12、Complete job(=33) 12:12–15。XCTest：`CamCardCloneTests` 45/45（"Executed 45 tests, with 0 failures (0 unexpected) in 6.705 (7.384) seconds"；`FieldParserTests` 26 / 1.320 (1.665) s、`FixtureParserTests` 3 / 0.450 (0.451) s、`ImageCorrectionTests` 3 / 1.065 (1.066) s、`OCRServiceTests` 3 / 3.859 (3.860) s、`ScannerDismissalTests` 4 / 0.003 (0.134) s、`VCardExporterTests` 6 / 0.009 (0.186) s）、`CamCardDataTests` 12/12（0.105 (0.173) s）。XCUITest 13/13（289.198 (289.209) s）：`CardListUITests` 8/8（245.460 (245.465) s：Delete 86.000 / Detail 19.566 / EditName 22.528 / EditsSurviveRelaunch 29.670 / Export 13.955 / FirstLaunch 5.447 / Search 24.815 / Tag 43.480）、`ExceptionPathUITests` 5/5（43.738 (43.740) s：CameraPermissionDenied 8.941 / Cancelling 9.832 / FixtureImages 0.186 / SaveAfterRecognition 13.346 / Unrecognizable 11.433）。B 层：`VisionAccuracyTests` ✅（67.147 s，套件 10:10:49.557Z–10:11:56.704Z）：40/40 张、虚构 0、错位 0、可选字段误补 0，字段级 429/440 = 97.5%、召回 237/248、缺失精度 192/192、整卡 31/40；`ocr-accuracy-report.json`（152 940 B）与运行 12 仅 `generatedAt`（09:24:54Z → 10:11:56Z）不同。截图 7 张逐张 `[通过] S01`–`[通过] S07`；工件 `ui-screenshots`（id 13080070079，467 309 B）、`ocr-accuracy-report`（id 13079416955，13 482 B）；本地 `verify_ui_screenshots.py .tools/ci/run13-artifacts/ui-screenshots` exit 0。与运行 12 逐像素比较：S01 1 344 / S02 1 313 / S03 1 520 / S04 1 337 / S05 1 293 / S06 1 293 / S07 1 438 px，除 S03 的 176 px 光标外全部在行 11–29；与运行 8 比较：第 60 行以下 0 px 差异（运行 13 光标不可见，连光标差异也没有），S05 仍为状态 A（第七次采样） |
| 14 | [41297137634](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41297137634)（commit `cc97428`） | ✅ 通过（全部步骤；10:21:31Z–10:21:37Z；11 条步骤记录，Complete job 为第 17 号步骤） | ✅ 通过（10:21:40Z–10:45:53Z，结论 success） | §2.23「把运行 13 的真实回归结果落档，并更正 S03 光标的第七次采样」批次的独立回归（`git diff 6ce5136 cc97428`：6 个 `docs/` 文件、252 增 42 删）。run 级 `created_at` / `updated_at` 10:21:29Z–10:45:53Z 与 job/step、工件 `expires_at` 一致——运行 11 的 +1 小时偏移连续三轮未复现。步骤（共 19 条 step 记录）：Set up job 10:21:41–43、checkout 43–45、选择 Xcode 16.4 45、`准备模拟器` ✅（10:21:45Z–10:22:47Z，62 s；UDID `8D5A6070-EE58-4F04-822A-CC5767591DF3`）、缓存 XcodeGen 22:47–50、`安装 XcodeGen` 缓存命中跳过、生成 Xcode 工程 22:50–51、`build-for-testing` ✅（10:22:51Z–10:23:52Z，61 s）、`运行测试（test-without-building）` ✅（10:23:52Z–10:43:15Z）、`B 层` ✅（10:43:15Z–10:45:39Z）、准确率摘要 39–40、上传准确率报告 40–42、导出 UI 截图 42–45、上传 UI 截图 45–47、测试摘要 47、失败工件步骤 `if: failure()` 跳过、Post 缓存 XcodeGen 47–48、Post checkout 48、Complete job(=33) 48–51。XCTest：`CamCardCloneTests` 45/45（"Executed 45 tests, with 0 failures (0 unexpected) in 6.467 (7.387) seconds"；`FieldParserTests` 26 / 0.250 (0.594) s、`FixtureParserTests` 3 / 0.514 (0.515) s、`ImageCorrectionTests` 3 / 1.496 (1.498) s、`OCRServiceTests` 3 / 4.189 (4.191) s、`ScannerDismissalTests` 4 / 0.004 (0.532) s、`VCardExporterTests` 6 / 0.013 (0.038) s）、`CamCardDataTests` 12/12（0.117 (0.217) s）。XCUITest 13/13（419.040 (419.054) s，最慢一轮）：`CardListUITests` 8/8（368.994 (369.002) s：Delete 38.062 / Detail 20.379 / EditName 36.726 / EditsSurviveRelaunch 94.038 / Export 78.183 / FirstLaunch 6.117 / Search 43.792 / Tag 51.698）、`ExceptionPathUITests` 5/5（50.046 (50.049) s，套件 10:42:17.535–10:43:07.584：CameraPermissionDenied 10.517 / Cancelling 13.260 / FixtureImages 0.300 / SaveAfterRecognition 14.383 / Unrecognizable 11.586）。B 层：`VisionAccuracyTests` ✅（46.582 s，套件 10:44:48.251Z–10:45:34.834Z）：40/40 张、虚构 0、错位 0、可选字段误补 0，字段级 429/440 = 97.5%、召回 237/248、缺失精度 192/192、整卡 31/40；`ocr-accuracy-report.json`（152 940 B）与运行 13 仅 `generatedAt`（10:11:56Z → 10:45:34Z）不同，Markdown 报告 237 行只差「生成时间」一行。截图 7 张逐张 `[通过] S01`–`[通过] S07`；工件 `ui-screenshots`（id 13079584071，480 727 B）、`ocr-accuracy-report`（id 13080341771，13 482 B），保留至 2026-12-01；本地 `verify_ui_screenshots.py .tools/ci/run14-artifacts/ui-screenshots` exit 0。与运行 13 逐像素比较：S01 894 / S02 925 / S03 1 327 / S04 835 / S05 169 942 / S06 919 / S07 835 px，除 S03 的 176 px 光标与 S05 的整页位移外全部在行 11–29；S05 出现**第四种位置**（白卡区间 x=40 由 378–841 / 963–1306 变为 396–859 / 981–1324，整体下移 18 行；x=40 只是采样列，元素行区间随对齐整体平移）。原脚本位移搜索范围 ±16 会截断，放宽到 −40..+40 后热像素最小在 dy=+18（3 426 px，残差 53 981 / 942 000，>64 级 172 px），暗像素 IoU 0.9204（灰度 <128）/ 0.9536（三通道和 <300）；S03 光标可见（176 px、(119,180,248)、最大蓝过量 129，与运行 9 数值相同）。按 §2.24 起的新口径，截图比对只做相邻两次并归因，不再扩增跨运行矩阵 |
| 15 | [41299729593](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41299729593)（commit `c9884b6`） | ✅ 通过（全部步骤；10:57:36Z–10:57:45Z；11 条步骤记录，Complete job 为第 17 号步骤） | ✅ 通过（10:57:47Z–11:05:06Z，结论 success） | §2.24「把运行 14 的真实回归结果落档，并把截图比对收敛为相邻运行口径」批次的独立回归（`git diff cc97428 c9884b6`：6 个 `docs/` 文件、266 增 42 删）。run 级 `created_at` / `updated_at` 10:57:34Z–11:05:07Z 与 job/step、工件 `expires_at` 一致——运行 11 的 +1 小时偏移连续四轮未复现。步骤（共 19 条 step 记录）：Set up job 10:57:47–48、checkout 48–49、选择 Xcode 16.4 49、`准备模拟器` ✅（10:57:49Z–10:58:02Z，13 s；UDID `2601C622-FC47-4F3E-971C-F3FCB144B857`）、缓存 XcodeGen 58:02–03、`安装 XcodeGen` 缓存命中跳过、生成 Xcode 工程 58:03、`build-for-testing` ✅（10:58:03Z–10:58:23Z，20 s）、`运行测试（test-without-building）` ✅（10:58:23Z–11:03:44Z）、`B 层` ✅（11:03:44Z–11:04:58Z）、准确率摘要 04:58、上传准确率报告 58–59、导出 UI 截图 59–11:05:01、上传 UI 截图 01–03、测试摘要 03、失败工件步骤 `if: failure()` 跳过、Post 缓存 XcodeGen 03、Post checkout 03、Complete job(=17) 11:05:03Z–11:05:05Z；macOS job 合计约 7 min 19 s（运行 14 约 24 min，两轮提交之间只有文档差异）。XCTest：`CamCardCloneTests` 45/45（"Executed 45 tests, with 0 failures (0 unexpected) in 3.421 (3.722) seconds"；`FieldParserTests` 26 / 0.304 (0.477) s、`FixtureParserTests` 3 / 0.267 (0.268) s、`ImageCorrectionTests` 3 / 0.711 (0.712) s、`OCRServiceTests` 3 / 2.131 (2.132) s、`ScannerDismissalTests` 4 / 0.002 (0.046) s、`VCardExporterTests` 6 / 0.006 (0.086) s）、`CamCardDataTests` 12/12（0.044 (0.057) s）。XCUITest 13/13（**186.817 (186.821) s，本项目最快的一轮**）：`CardListUITests` 8/8（148.316 (148.318) s，套件 11:00:33.045–11:03:01.362：Delete 17.829 / Detail 12.407 / EditName 20.063 / EditsSurviveRelaunch 19.058 / Export 12.594 / FirstLaunch 4.646 / Search 20.105 / Tag 41.613）、`ExceptionPathUITests` 5/5（38.501 (38.502) s，套件 11:03:01.363–11:03:39.865：CameraPermissionDenied 8.392 / Cancelling 8.707 / FixtureImages 0.069 / SaveAfterRecognition 11.585 / Unrecognizable 9.747）。B 层：`VisionAccuracyTests` ✅（30.464 s，套件 11:04:23.718Z–11:04:54.182Z）：40/40 张、虚构 0、错位 0、可选字段误补 0，字段级 429/440 = 97.5%、召回 237/248、缺失精度 192/192、整卡 31/40；`ocr-accuracy-report.json`（152 940 B）与运行 14 仅 `generatedAt`（10:45:34Z → 11:04:54Z）不同——第十次逐字节相同的复跑。截图 7 张逐张 `[通过] S01`–`[通过] S07`，日志「UI 截图齐全：7 张，来源用例与尺寸符合 docs/ui-screenshot-comparison.md 清单。」；工件 `ui-screenshots`（id 13080748693，479 215 B）、`ocr-accuracy-report`（id 13081480270，13 482 B），保留至 2026-12-01；本地 `verify_ui_screenshots.py .tools/ci/run15-artifacts/ui-screenshots` exit 0。与运行 14 逐像素比较：S01 1 252 / S02 1 308 / S03 994 / S04 1 220 / S05 169 411 / S06 1 188 / S07 1 188 px，除 S03 的 176 px 光标与 S05 外全部在行 11–29；S05 的整个强差异带落在行 60–97（状态栏/工具栏条带，11 057 px），白卡区间 380–843 / 965–1308 相对基线 A 只差 2 行（第五种位置 E = A + 2），行 82 以下按运行条带对齐 dy=+2 的强差异为 0，行 98 以下最大通道差 ≤30——不是内容回归；S03 光标可见（176 px，主色集合含 (60,151,251)，最大蓝过量 192） |
| 16 | [41301338809](https://github.com/Asorijin/Tongji-MobileAppDev/actions/runs/41301338809)（commit `bb10732`） | ✅ 通过（全部步骤；11:18:58Z–11:19:04Z；11 条步骤记录，Complete job 为第 17 号步骤） | ✅ 通过（11:19:07Z–11:34:03Z，结论 success） | §2.25「把运行 15 的真实回归结果落档，六文档收尾到最快一轮」批次的独立回归（`git diff c9884b6 bb10732`：6 个 `docs/` 文件、256 增 39 删）。run 级 `created_at` / `updated_at` 11:18:56Z–11:34:04Z 与 job/step、工件 `expires_at` 一致——运行 11 的 +1 小时偏移连续五轮未复现。步骤（共 19 条 step 记录）：Set up job 11:19:08–09、checkout 09–10、选择 Xcode 16.4 10–11、`准备模拟器` ✅（11:19:11Z–11:19:21Z，10 s；UDID `CA68C9B8-7598-4D30-B67D-62DF8A771AC7`）、缓存 XcodeGen 21–24、`安装 XcodeGen` 缓存命中跳过、生成 Xcode 工程 24、`build-for-testing` ✅（11:19:24Z–11:20:04Z，40 s）、`运行测试（test-without-building）` ✅（11:20:04Z–11:28:09Z）、`B 层` ✅（11:28:09Z–11:33:48Z）、准确率摘要 33:48–49、上传准确率报告 33:49–51、导出 UI 截图 33:51–56、上传 UI 截图 33:56–58、测试摘要 33:58、失败工件步骤 `if: failure()` 跳过、Post 缓存 XcodeGen 33:58、Post checkout 33:58–59、Complete job(=17) 33:59–11:34:01；macOS job 合计约 14 min 56 s。XCTest：`CamCardCloneTests` 45/45（"Executed 45 tests, with 0 failures (0 unexpected) in 7.812 (15.602) seconds"；`FieldParserTests` 26 / 0.851 (0.861) s、`FixtureParserTests` 3 / 0.459 (0.460) s、`ImageCorrectionTests` 3 / 1.365 (6.598) s、`OCRServiceTests` 3 / 3.895 (3.897) s、`ScannerDismissalTests` 4 / 0.006 (2.472) s、`VCardExporterTests` 6 / 1.237 (1.311) s）、`CamCardDataTests` 12/12（0.278 (0.372) s）。XCUITest 13/13（297.929 (297.940) s）：`CardListUITests` 8/8（249.134 (249.137) s，套件 11:23:04.729–11:27:13.866：Delete 62.247 / Detail 25.810 / EditName 30.400 / EditsSurviveRelaunch 26.379 / Export 16.452 / FirstLaunch 5.685 / Search 28.769 / Tag 53.393）、`ExceptionPathUITests` 5/5（48.795 (48.797) s，套件 11:27:13.868–11:28:02.665：CameraPermissionDenied 9.778 / Cancelling 12.500 / FixtureImages 0.158 / SaveAfterRecognition 14.882 / Unrecognizable 11.477）。B 层：`VisionAccuracyTests` ✅（53.229 s，套件 11:32:50.785Z–11:33:44.017Z）：40/40 张、虚构 0、错位 0、可选字段误补 0，字段级 429/440 = 97.5%、召回 237/248、缺失精度 192/192、整卡 31/40；`ocr-accuracy-report.json`（152 940 B）与运行 15 仅 `generatedAt`（11:04:54Z → 11:33:43Z）不同——第十一次逐字节相同的复跑。截图 7 张逐张 `[通过] S01`–`[通过] S07`，日志「UI 截图齐全：7 张，来源用例与尺寸符合 docs/ui-screenshot-comparison.md 清单。」；工件 `ui-screenshots`（id 13082146726，480 276 B）、`ocr-accuracy-report`（id 13081399504，13 482 B），保留至 2026-12-01；本地 `verify_ui_screenshots.py .tools/ci/run16-artifacts/ui-screenshots` exit 0。与运行 15 逐像素比较：S01 1 020 / S02 559 / S03 700 / S04 769 / S05 125 265 / S06 882 / S07 882 px，除 S03 的 176 px 光标与 S05 外全部在行 11–29；S05 出现**第六种位置**（白卡区间 x=40 由 380–843 / 965–1308 变为 388–851 / 973–1316，即 A + 10 行），按行带对齐内容整体下移 8 行后表单区（300–800）强差异为 0、状态栏带（60–82）在 dy=0 对齐，F 与运行 10 的 C 在错开 1 行处只剩 94 px——不是内容回归；S03 光标可见（176 px，主色 (0,122,255)，最大蓝过量 255） |

记要：

- 首个公开仓库 `Asorijin/Tongji-MobileAppDev` 为唯一远端；本机 SSH 22 端口在当前网络被拦截，
  改用 GitHub 官方 443 端口通道（`ssh://git@ssh.github.com:443/...`），属于网络环境问题，与仓库配置无关。
- 运行 3 之后，CI 的模拟器设备由「准备模拟器」步骤显式创建并记录 UDID；镜像自带预置设备是否注册
  不再影响构建与测试（设备创建失败或运行版本缺失时会显式报错，不会静默跳过）。
- 运行 4 证明「YAML 能解析」不等于「GitHub 接受」：失败发生在启动 job 之前，日志、工件、Step Summary
  都不会产生，只能从运行 API 的 job 数为 0 与瞬时结束时间识别。static job 现已加入 actionlint，
  本地也可用 `.tools/actionlint/actionlint.exe` 做同样检查（下载物不提交）。
- 首轮暴露的 4 个错误全部位于 **Windows 本地无法类型检查的文件**
  （`CamCardCloneApp.swift` 的 DEBUG 示例数据、`CardDetailView` 的 UIKit 图像加载）。
  本地 `swiftc -frontend -parse` 只能验证语法，不能替代 Xcode 编译——这正是 CI 的价值，
  也解释了为什么本地通过不等于 CI 通过。
- 运行 6 说明「一次修复只解决一层问题」是常态：同一个编辑用例在运行 5、6 中因**不同原因**
  失败（二次点击 → 长按拖拽导致的空闲等待），因此每一轮都必须读日志归因，不能按「上次的原因」
  猜修复。日志里的 `t = ...` 交互记录是 UI 测试最可靠的证据。
- 运行 7 是首轮全绿：确定性层（54 个 XCTest + 13 个 XCUITest）全部通过的同时，概率性层
  （B 层 429/440 = 97.5%）与运行 6 **逐卡完全相同**——说明测试输入方式与 CI 截图步骤的改动
  没有副作用，这两类改动本来就只在测试与 CI 层。截图证据的成功导出与失败工件步骤的跳过
  （`if: failure()`）也在同一轮得到验证。
- 运行 7 的截图同时暴露了一个文档层面的问题：`xcresulttool` 导出的文件名是 UUID，
  必须靠 `manifest.json` 才能追溯到来源用例。为此新增 `scripts/verify_ui_screenshots.py`
  做结构校验，并把 7 张 PNG 从 750×1334 原字节复制进 `docs/ui-screenshots/`，
  让「截图对比」文档在仓库内即可复核，而不是只存在于 30 天保留期的 CI 工件里。
- 运行 8 验证了「纯文档增量不动被测功能」：XCTest 与 XCUITest 全绿，B 层逐卡以及整份
  `ocr-accuracy-report` 工件与运行 7 **逐字节相同**（仅 `generatedAt` / 生成时间行不同）。
  截图逐像素对比则暴露了另一类事实：7 张截图在两次全绿运行之间都有差异，但差异全部是
  **时间性伪影**——状态栏时钟（每张都有）与搜索框闪烁光标（S03）——不是页面内容回归。
  这正是 `docs/ui-screenshot-comparison.md` §7 所述「像素级基线需要固定时间与光标状态」的实据；
  同时说明 UI 测试耗时逐轮波动明显（`CardListUITests` 208.802 s → 238.531 s，其中 Tag 112.195 s
  比运行 7 的 47.843 s 慢一倍多），CI 计时不能当作性能回归指标。
- 运行 9 修正了上一轮结论的适用边界：运行 8 → 9 的 S05 截图出现**整页下垂约 5 px** 的排版抖动
  （104 237 px = 10.4185%，对齐后只剩抗锯齿级残差，暗像素 IoU 0.9256，内容逐行对齐），
  而两次提交之间 `git diff` 只有 `docs/`。因此「截图差异只来自状态栏与光标」不能推广为通则：
  截图差异必须区分「可解释伪影」与「内容回归」，后者要用对齐残差、掩码与元素行区间三项核对排除
  （过程与复算方式见 `docs/ui-screenshot-comparison.md` §7.2）。这也是本轮唯一需要更正的既有结论。
- 步骤数核对（2026-11-01）：早期把 `static` job 记为「17 个步骤」，该数字实际是**步骤编号**
  而不是步骤条数——GitHub API 对运行 7 的 `静态检查` job 返回 11 条记录（Set up job + 7 个
  检查步骤 + Post setup-python / Post checkout / Complete job），而「17」只是最后一条记录
  `Complete job` 的编号（其后的编号留给 Post 步骤与 job 级动作）。已把本文件与
  `docs/test-suite.md` 中的「17 个步骤」统一改为「全部步骤」或按 API 记录写明，避免用
  可被证伪的数字做结论。
- 运行 10 验证的是 §2.19 这一整批文档更正：结论 success，确定性层 57 + 13 例与运行 7、8、9
  完全一致，B 层 `ocr-accuracy-report` 与运行 9 仅 `generatedAt` 不同。S05 的表单在运行 9 比运行 8
  低 5 行、在运行 10 比运行 8 低 11 行。对齐方法随之固定：以 **>32 灰度级像素数最少**为对准标准；
  若改用「任何差异像素数最少」，运行 8 → 10 会误选 dy=+8（元素并未移 8 px），留下 >64 级
  32 276 px 的错位双线。这一点写进了 `docs/ui-screenshot-comparison.md` §7.3 与复算脚本。
- 运行 11 是把「S05 抖动」定性的那一次：截图采样从三次扩到五次后，S05 的内容位置只出现三种取值，
  运行 7、8、11 完全相同（基线 A），运行 9 = A + 5 行，运行 10 = A + 11 行；运行 11 相对运行 10
  的位移是**回到基线**（对齐 −11 行，强差异 8 553），而不是又漂了一段。运行 8 → 11 的 7 张截图
  除状态栏时钟与 S03 光标外**零差异**（第 60 行以下 0 px），S03 的光标在这段时间里有三种颜色
  （(60,151,251)、(119,180,248)、(0,122,255)），但位置与像素数始终是行 70–113、列 160–163、176 px。
  于是「0 → +5 → +11 是逐渐漂移」的读法被推翻：模拟器的排版抖动落在几个离散状态上，
  两次相隔约 1.5 小时、中间还隔着两轮的运行可以逐像素一致。像素基线若实现，容差仍按
  「整页竖直 ±11 px 内、按文本行对齐后比较强差异」，但不必假设漂移单调或有累积。
  > 2026-11-01 补注（§2.22）：第六次采样为运行 12，基线 A 还包括运行 12；S03 光标在运行 12
  > 可见但更淡，按同一判据 172 px，因此「恒为 176 px」更正为「可见时 172–176 px」，见下条。
- 运行 11 还给出了一个工程上的观察：GitHub API 的 run 级 `created_at` / `updated_at` 比该 run 的
  job 与 step 时间晚整整 1 小时（run 级 09:16:51Z–09:28:45Z，job/step 08:17:04Z–08:28:43Z），
  而工件 `created_at` 跟着 run 级走、`expires_at` 跟着 step 走。日志时间戳内部自洽、提交的
  committer date（08:16:44Z）与外部 HTTP `Date` 都支持 08:16–08:28Z，因此本文件与
  `docs/test-suite.md` 一律引用日志与 step 的 UTC 作为步骤时间；引用运行 API 的时间时只用于链接与量级，
  不据此单独下结论。
- 运行 12 把采样扩到六次，结论不变、但两处口径需要更正：① S05 的内容位置仍是三种取值，
  运行 7、8、11、12 逐像素一致（A = 运行 7、8、11、12；B = 运行 9；C = 运行 10），
  运行 8 → 12 第 60 行以下 0 px 差异——「离散状态」在相隔更久的一对运行上再次成立，
  抖动不是周期性也不是单调的；② S03 的搜索框光标在运行 12 **可见但更淡**：用同一判据
  （蓝通道 − 红通道 >40，行 70–113、列 160–163）只有 172 px，主色 (179,210,244)，
  与运行 7/9/11 的 176 px、(60,151,251)/(119,180,248)/(0,122,255) 都不同。所以
  「可见时恒为 176 px」不成立，改为「可见时 172–176 px」；可见性也不再是 7、9、11 可见 /
  8、10 不可见的严格交替（运行 12 可见）——光标是截图瞬间的渲染状态，不参与内容回归判定。
  运行 12 的 run 级时间（09:11:38Z–09:25:13Z）与 job/step 记录、工件 `expires_at` 一致，
  运行 11 的「run 级晚 1 小时」未复现，按一次性平台元数据异常记录，不改引用口径。
- 运行 13 把采样扩到七次，两处旧结论都得到进一步的证据：① S05 仍是三种离散状态，
  A = 运行 7、8、11、12、13，B = 运行 9，C = 运行 10；运行 8 → 13 的 7 张截图在第 60 行以下
  **全部零差异**，S05 的白卡区间（x=40）378–841 / 963–1306 与基线相同、暗像素 IoU 1.0000
  （11 419 / 11 419 / 交集 11 419）——相隔约 3.2 小时、中间隔着四次运行的一对截图仍逐像素一致，
  「离散状态」不再依赖相邻两轮的短间隔；② S03 的搜索框光标在运行 13 **完全不可见**
  （同一判据下条带内最大蓝过量 1），七次采样里可见的是运行 7、9、11、12（可见时 172–176 px），
  不可见的是运行 8、10、13——既不是恒为 176 px，也不是严格交替，进一步确认光标是截图瞬间的
  渲染状态，不参与内容回归判定。运行 13 的 run 级时间（09:57:52Z–10:12:17Z）与 job/step、
  工件 `expires_at` 再次一致，运行 11 的异常已连续两轮未复现，引用口径不变。
- 运行 14 是本项目截图取证的最后一轮，也是**口径收敛**的一轮：① S05 出现**第四种离散位置**
  A + 18 行（白卡区间 x=40：378–841 / 963–1306 → 396–859 / 981–1324），比运行 10 的 C（A + 11）
  还低 7 行。复核时发现原脚本的位移搜索只到 ±16 行，会把边界上的 +16 当「最优」；放宽到 −40..+40
  后热像素在 dy=+18 取最小值 3 426（相邻候选 +17 为 31 435、+19 为 24 770，dy=0 为 71 855），
  残差 53 981 / 942 000（>64 级仅 172 px），暗像素 IoU 0.9204 / 0.9536——与状态 B、C 的残差
  同一量级，仍是「同一元素集整体位移」。② S03 光标在运行 14 可见（176 px、(119,180,248)，
  最大蓝过量 129，与运行 9 的数值完全相同），可见性序列为 7、9、11、12、14 可见 / 8、10、13
  不可见，无周期。③ 运行 14 的 run 级时间（10:21:29Z–10:45:53Z）与 job/step、工件 `expires_at`
  一致，运行 11 的异常连续三轮未复现。从 §2.24 起，截图对比只做**相邻两次运行**的逐张比对并归因，
  不再逐轮扩增跨运行矩阵与光标采样——按作业原文（Week 5「UI Golden Test」、Week 6「UI截图对比」），
  验收标准是可观察行为等价，没有像素容差要求；逐像素相减是本项目自选的加严校验，
  用于在回归中区分「App 内容回归」与「模拟器排版抖动」，不是作业门槛（口径说明见
  `docs/ui-screenshot-comparison.md` §1）。
- 运行 15 是 §2.24 的独立回归，也是本项目**最快的一轮**：macOS job 约 7 min 19 s（运行 14 约 24 min），
  UI 13 例合计 186.817 s（运行 14 为 419.040 s），B 层 30.464 s；两轮提交之间只有 6 个文档文件，
  `CamCardClone/` 与测试、CI 定义零改动——这是「CI 计时不能当性能回归指标」最直接的例子。
  截图 14 → 15 的读法也做了一次校正：整页 naive 差 169 411 px、按强像素最小化会在 dy=−16 给出
  11 057 的「最优」，看起来像表单又下移了 16 行；但按行带分解，全部强差异像素集中在行 60–97
  （状态栏时钟与列表/表单页工具栏在同一时刻的渲染差异），行 98 以下最大通道差 ≤30，白卡区间
  （x=40）380–843 / 965–1308 相对基线 A 只差 2 行，且行 82 以下各带按运行对齐在 dy=+2 的强差异为 0。
  因此 S05 记为**第五种位置 E = A + 2**：表单位移消失、条带单独变化，不是内容回归
  （`docs/ui-screenshot-comparison.md` §7.8）。B 层工件与运行 14 仅 `generatedAt` 不同，
  第十次逐字节相同的复跑；S03 光标可见（176 px、(60,151,251)，与运行 7 的主色相同）。
- 运行 16 是 §2.25 的独立回归，也是文档收尾的最后一次回归：结论 success，XCTest 57 例与
  XCUITest 13/13（297.929 s）全绿，B 层 429/440（53.229 s，工件与运行 15 仅 `generatedAt` 不同，
  第十一次逐字节相同的复跑）。截图 15 → 16 给出**第六种离散位置 F = A + 10**
  （白卡区间 x=40：380–843 / 965–1308 → 388–851 / 973–1316）：按行带对齐，内容整体下移 8 行后
  表单区（300–800）强差异为 **0**，状态栏带（60–82）在 dy=0 对齐（强差异 12）——表单内容与
  状态栏各按各自状态移动，不是内容回归。F 与运行 10 的 C（A + 11）只差 1 行：10 → 16 的整页差
  57 677 px 在错开 1 行处只剩 94 px（dy=0 为 29 277），说明 F 是独立取值而不是旧位置复现。
  十次采样（运行 7–16）里 S05 只有六种取值：A = 运行 7、8、11、12、13，B = 运行 9（A + 5），
  C = 运行 10（A + 11），D = 运行 14（A + 18），E = 运行 15（A + 2），F = 运行 16（A + 10）——
  「离散状态」结论在十次采样上成立（`docs/ui-screenshot-comparison.md` §7.9）。S03 光标可见
  （176 px、(0,122,255)、最大蓝过量 255，是十次采样里最饱和的一次）。run 级时间
  11:18:56Z–11:34:04Z 与 job/step、工件 `expires_at` 一致，运行 11 的 +1 小时偏移连续五轮未复现。

### 会话 2.27 · 作业 1 返修：三份同学审核报告

> 时间：Week 7，2026-12-10 · 工具：TRAE

**用户 · Prompt（实际使用的请求）**
> 阅读桌面上 asohan 文件夹中的 HANDOFF 作业 1 文档，完成这个文档里的任务，不要动无关文件夹里的文件，
> asohan 文件夹下还有另一个 agent 进程在工作。

**工具与环境**：本轮由 TRAE 完成。Xcode 27.2 / iPhone 18 Pro / iOS 27.2 /
简体中文 / 浅色；为避开另一个 agent 共用的模拟器，测试使用独立设备 `CC-Rework`
（iPhone 18 Pro, iOS 27.2）。仓库复制到 `~/dev/cc-test` 构建，绕开桌面的 TCC 权限问题；
源码改动仍落在 `~/Desktop/asohan/workspace/Tongji-MobileAppDev`。

**TRAE · 修改范围（按 SDD 顺序）**

| 缺陷（报告编号） | 规格 | 失败测试 | 实现 |
| --- | --- | --- | --- |
| 照片库空白页（B #1） | spec §4.2 模态选择器 | `testPhotoLibraryImportPresentsPicker` | `PhotoPicker`（PHPicker）+ `CameraPicker` 改为 fullScreenCover |
| 无边界确认/切边/重拍（A-3、B #2、C F1–F3） | spec §4.3 边界确认页 | `testDetectsTiltedCardQuad` 之外的 `testDetectReturnsQuadWithoutWarping`；UI 全部扫描用例走 `scan-confirm-crop` | `BoundaryConfirmView`、`CardImageCorrector.detect`、`ScanSession.quad` |
| 核对页缺卡面与 OCR 高亮（A-4、B #2、C F1） | spec §4.4/§4.6 | `testSaveAfterRecognitionAddsCard` 断言 `edit-card-image` / `ocr-highlight-count` | `CardTextExtractor.extract(from:)` 保留 blocks；`OCRImageOverlay` |
| 详情缺原图与识别原文（C F4） | spec §4.7 | 同上断言 `detail-original-image` | `CardDetailView` 原图区块、全屏查看、`detail-raw-ocr-text` |
| 邮箱 0/o、地址 Adaress、TLD eau（A-1、B #3） | spec §4.5 OCR 容错 | 6 个 `FieldParserTests` 新用例 | 标签 Levenshtein、局部混淆字符、域名标签纠错 |
| 号码重排 / 末四位搜不到（A-2） | spec §4.5/§4.8 | `testPlusOneNumberUsesKnownCountryCode`、`testSearchNormalizesPhoneDigits` | 国家码表；`CardStore.search` 数字归一化 |
| 保存后回列表（A-5、B #4） | spec §4.7 | `testSaveAfterRecognitionAddsCard` 改为断言详情页 | `onSaved` 回调 + NavigationPath + `save-success-banner` |
| 空标签筛选无法清除（C F5） | spec §4.8 | `testEmptyTagFilterCanBeCleared` | 筛选横幅移出 List；空视图「清除筛选」 |
| 缺日期分组与缩略图（B #5） | spec §4.1 | 现有 UI 用例回归 | 日期 Section + `CardRow` 缩略图；底栏按 §1.2 复刻边界不引入 |
| VCF 写入 OCR 原文（A 其他观察） | spec §4.8 | `testRawOCRTextIsNotExportedAsNoteWhenNotesAreEmpty` | 删除 NOTE 回退 |
| 左滑删除无确认（A 其他观察） | spec §4.1 | 手动路径 + 现有删除用例回归 | 列表左滑改为确认弹窗 |

**红 → 绿证据**

- 先跑新单测：8 个解析器/电话用例 + 1 个 vCard 用例 + 1 个搜索用例全部按预期失败
  （`build/test-red.log`，如 C01 地址仍为 `Adaress: 1 Example Street`、`+1202 555 010 5`）。
- 实现后再跑：`FieldParserTests` 35/35、`FixtureParserTests` 3/3、`CardStoreTests` 14/14 全绿。
- UI 先失败在 `scan-confirm-crop` 不存在/保存后仍回列表，实现后 16/16 全绿。

**回归结果（2026-12-10，独立模拟器 CC-Rework / iOS 27.2）**

- `CamCardCloneTests`：57/57（FieldParser 35、FixtureParser 3、ImageCorrection 4、OCR 4、
  ScannerDismissal 4、VCard 6、VisionAccuracy 1）
- `CamCardDataTests`：14/14
- `CamCardCloneUITests`：16/16（CardList 10、ExceptionPath 6），合计 87/87
- B 层端到端：40/40 张完成识别，字段级 **415/440 = 94.3%**，虚构 0；
  同机同数据集的**未修改 HEAD 基线**为 414/440 = 94.1%（`~/dev/cc-baseline`，同命令同设备）。
  本轮唯一逐卡变化是 C01 website：基线 `www.example.eau.cn` → 返修后 `www.example.edu.cn`，
  正是审核报告 B #3 的缺陷。旧文档中的 97.5% 来自 CI 的 iOS 18.5 环境，不能与本机 iOS 27.2
  直接比较；本轮只引用同机基线，避免把环境差异当成收益。
- 真实日志：`build/build.log`、`build/test-full.log`、`build/test-red.log`、
  `build/ocr-accuracy-report.md`（均已复制到仓库 `build/`，不入 git）。
- 截图证据：`docs/ui-screenshots/rework-2026-12-10/`（S01–S09，含边界确认页与照片选择器）。

**尚未完成 / 如实说明**

- 参考应用底栏的「首页 / 企业 / 我的」按 spec §1.2 不在复刻范围，本轮只补日期分组与缩略图。
- 真实相机、真实相册选择仍需真机人工验证；模拟器只验证了 PHPicker 能模态弹出。
- 未 `git push`；提交与推送需用户确认。
