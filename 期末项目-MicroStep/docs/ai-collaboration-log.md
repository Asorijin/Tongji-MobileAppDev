# AI 协作记录（Incremental Development Log）

> 工具：TRAE（AI 编程助手）。协作方式：先写规格，再把 Prompt 限定在与规格对应的模块内，改完跑回归。
> 原则：没有跑过的测试不写“通过”。

- 周期：2026-12-10（单日冲刺，按增量记录）
- 回归入口：`xcodebuild test-without-building -scheme MicroStep`（iPhone 18 Pro / iOS 27.2）
- 项目：微步 MicroStep —— AI 健康教练（期末项目，健康方向）

---

## 0. 协作方式

| 做对了的 | 做法 |
|---|---|
| 先规格后代码 | `docs/spec.md` 先写清页面、状态、模型契约，再让 AI 在范围内实现 |
| Prompt 限定范围 | 每次只改一个模块，明确“不要动其它文件” |
| 一次性给上下文 | 给 AI 现有模型定义、测试命令、验收条目，而不是只给一句需求 |
| 回归保护 | 每个增量结束都跑全量测试，失败必须修到全绿再进入下一步 |
| 不让 AI 编数据 | 建议文案里的数字全部来自用户记录或模型输出，AI 不得凭空补全 |

反例（本项目避免的做法）：一次性让 AI“做一个健康 App”，然后接受全部生成结果；不跑测试只看截图。

---

## 1. 增量记录

### 增量 1 · 工程骨架与数据模型

**Prompt（要点）**

> 用 SwiftUI 写一个 iOS 18 的健康记录 App。先只做数据层：`DailyEntry` 字段为睡眠、久坐、饮水、心情(1–5)、步数、是否熬夜、是否完成建议；`HealthStore` 用 JSON 存到 Application Support，支持按天 upsert、连续天数、近 7 天窗口。所有派生指标放进纯计算的 `HealthMetrics`，不要依赖 UI，后面要单测。工程用 XcodeGen 的 project.yml 管理。

**改动**：`Models/DailyEntry.swift`、`Models/Persona.swift`、`Models/HealthMetrics.swift`、`Services/HealthStore.swift`、`project.yml`

**人工检查**：`streak` 允许今天没打卡；窗口函数不补空日；JSON 写入用原子写。

**回归**：构建通过。

---

### 增量 2 · 端侧模型训练与接入

**Prompt（要点）**

> 训练一个 7 维 → 4 类的线性 softmax 模型，用 numpy 手写梯度下降，不要引入 sklearn。特征顺序固定为 [睡眠均值, 久坐, 饮水, 心情, 步数(k), 熬夜次数, 连续天数]，标签固定 [restore, move, hydrate, maintain]。把标准化参数折回权重，让 CoreML 模型直接吃原始特征；输出名 `logits`，不做 softmax。用 coremltools 导出 .mlmodel，同时输出 model_meta.json 供文档引用。Swift 侧要能在模型缺失时回退到规则分类。

**改动**：`Tools/train_advice_model.py`、`MicroStep/Resources/AdviceClassifier.mlmodel`、`Services/HealthAdviceModel.swift`、`Services/AdviceEngine.swift`

**结果**：训练 4000 条合成样本，800 条留出集准确率 **93.4%**；三个案例预测分别为 restore / move / maintain。

**人工检查**：Swift 的 `focusOrder` 与 Python `LABELS` 顺序必须一致（这是最容易错的地方，专门核对过）。

---

### 增量 3 · 今日页与建议卡

**Prompt（要点）**

> 实现 TodayView：一屏内完成快照，滑块修改本地 draft，点“生成今日建议”时把当天记录 upsert 并异步推理。建议卡显示类别、置信度、标题、依据、三条动作、播报与完成按钮。模型缺失时显示“规则模式”。所有交互元素加 accessibilityIdentifier，方便 UI 测试。

**改动**：`Features/Today/TodayView.swift`、`Features/Today/AdviceCardView.swift`、`UI/Theme.swift`

**回归**：构建通过；手动在模拟器走通一次生成。

---

### 增量 4 · 周报与雷达

**Prompt（要点）**

> 用 Swift Charts 画近 7 天睡眠柱状图和步数趋势；雷达图用 Canvas 手绘（五维，0–1），不要引入图表库。文案由 `HealthMetrics.weeklyInsight` 生成，必须引用真实数字。

**改动**：`Features/Weekly/WeeklyView.swift`、`UI/RadarChartView.swift`

**回归**：构建通过；模拟器截图检查布局。

---

### 增量 5 · 海报合成与分享

**Prompt（要点）**

> 用 Core Image 生成 1080×1440 海报底色（线性渐变 + 两个径向光斑 + 高斯模糊），再用 Core Graphics 排版文字和三个数据卡。要能 ShareLink 分享、写入相册。合成放到后台线程，别卡主线程。

**改动**：`Services/PosterRenderer.swift`

**回归**：新增 `PosterRendererTests`（尺寸 + 抽样像素确认非纯色）→ 通过。

---

### 增量 6 · 网络与并发

**Prompt（要点）**

> 用 TaskGroup 并发请求 Open-Meteo 的天气和空气质量，两个请求互不阻塞；失败返回内置值并标记 `isLive = false`。用 actor 做 10 分钟内存缓存，请求超时 6 秒。不要让网络失败影响建议生成。

**改动**：`Services/WeatherService.swift`、`App/AppEnvironment.swift`

**回归**：模拟器联网/断网各测一次，断网时显示“离线数据”。

---

### 增量 7 · 语音播报

**Prompt（要点）**

> 用 AVSpeechSynthesizer 播报建议，中文语音，语速偏慢一点（0.48）。正在播报时按钮变成“停止播报”。播报结束要复位状态。

**改动**：`Services/SpeechService.swift`、`Features/Today/AdviceCardView.swift`

**回归**：模拟器实测可播报（模拟器使用宿主机语音）。

---

### 增量 8 · 测试与截图证据

**Prompt（要点）**

> 补齐单元测试：连续天数、7 日窗口、雷达截断、特征顺序、四类规则回退、文案带数字、AQI 替换建议、海报渲染。再加 UI 测试：生成建议、切换案例后建议变化、周报与海报。最后加一个截图用例，把 5 个页面导出为附件。

**改动**：`MicroStepTests/*`、`MicroStepUITests/*`、`project.yml`（新增 UI 测试 target）

**结果**：单元 13 个、UI 4 个，全部通过；截图从 `.xcresult` 导出到 `docs/screenshots/`。

---

### 增量 9 · 缺陷修复（回归发现）

| 现象 | 原因 | 修复 |
|---|---|---|
| 日期显示 “Thursday, Dec 10” | 模拟器语言为英文，FormatStyle 跟随系统 | 显式加 `.locale(Locale(identifier: "zh_CN"))` |
| 生成建议后卡片在屏幕外 | 快照卡太高，生成后没有滚动 | `ScrollViewReader` + `onChange(of: advice?.id)` 自动滚到卡片 |
| 海报预览挡住分享按钮 | 预览高度 260 | 改为 200 |
| UI 测试按 `otherElements["radar-chart"]` 定位失败 | Canvas 不暴露为无障碍元素 | 改用可见文案“五维状态”做断言 |
| UI 测试截图只有 4 张 | 海报断言用了未被暴露的 Image 标识 | 给分享/保存按钮加标识，用按钮断言 |

**回归**：修复后全量重跑，17/17 通过。

---

### 增量 10 · 交互缺陷修复与完成反馈

**Prompt（要点）**

> 修四个问题：1）点“停止播报”停不下来——检查语音状态是否传到了界面；2）点完成后加一个“恭喜完成今日任务”的庆祝特效；3）切换今日数据后周报海报无法重新生成，改为保留已生成的海报、增加“重新生成”按钮，并支持点海报放大查看；4）“关于”里的“数据”一栏简写为“本地”。
> 先用 UI 测试把三个交互固定下来，再改实现。

**根因与改动**

| 问题 | 根因 | 改动 |
|---|---|---|
| 停止播报无效 | `SpeechService` 是独立 `ObservableObject`，`AppEnvironment` 没有转发它的变化，按钮拿不到最新状态；且 `isSpeaking` 只依赖 delegate 回调，存在延迟 | `AppEnvironment` 订阅 `speech.objectWillChange`；`speak()` 立即置位、`stop()` 立即复位 |
| 完成后没有反馈 | 无 | 新增 `CelebrationView`（弹卡，不放纸屑、不播动画），仅在“待完成 → 完成”时立即出现，2 秒自动消失；浮层提升到 RootView 层，避免被滚动内容压住 |
| 海报无法重新生成 | 生成后按钮分支只保留分享/保存 | 保留海报，新增“重新生成”；新增 `PosterPreviewView` 全屏预览（双指缩放、拖动、双击复位） |
| 关于页文案 | 过细 | “数据”显示“本地” |

**改动文件**：`Services/SpeechService.swift`、`App/AppEnvironment.swift`、`Features/Today/TodayView.swift`、`Features/Today/CelebrationView.swift`（新增）、`Features/Weekly/WeeklyView.swift`、`Features/Weekly/PosterPreviewView.swift`（新增）、`Features/Profile/ProfileView.swift`

**测试**：新增 `testCompletingAdviceShowsCelebration`（含“取消完成不再弹出”的反向断言）、`testSpeakButtonTogglesStopState`；周报用例补充“重新生成”与“放大预览”断言。全量 19 个用例通过。

---

## 2. 修改范围统计

| 类别 | 文件数 | 说明 |
|---|---|---|
| 模型/存储 | 5 | DailyEntry、Persona、Advice、HealthMetrics、HealthStore |
| 服务 | 5 | 模型推理、建议引擎、天气、语音、海报 |
| 界面 | 8 | Today、AdviceCard、Celebration、Weekly、PosterPreview、Profile、RadarChart、Theme |
| 测试 | 2 | 单元、UI（含截图） |
| 工具 | 2 | 样本数据生成、模型训练 |

---

## 3. 人工验证记录

| 项 | 方式 | 结果 |
|---|---|---|
| 模型加载 | 模拟器启动后标题栏显示“端侧 AI” | 通过 |
| 推荐合理性 | 三个案例分别得到 restore / move / maintain | 与设计一致 |
| 离线 | 关闭网络启动，天气显示“离线数据”，建议正常 | 通过 |
| 语音 | 点击播报，中文朗读整段建议 | 通过 |
| 海报 | 生成、分享面板、保存相册 | 通过 |
| 持久化 | 杀掉 App 重启，记录与连续天数保留 | 通过 |

---

## 4. AI 能力边界（本次实践结论）

**AI 做得好、可以放手的**：UI 骨架、表单与列表、图表封装的样板代码、测试脚手架、训练脚本。

**AI 容易错、必须人工盯的**：

1. **顺序与命名契约**：模型标签顺序、特征顺序、CoreML 输入输出名。错了不报错，只会静默给出错误建议。
2. **并发隔离**：`@MainActor` 类的默认参数在非隔离上下文求值会编译失败；actor 缓存的状态也需要人工确认没有跨线程写。
3. **无障碍标识**：Canvas 等绘制内容不一定被 XCUITest 暴露，断言要落在可见文案或交互元素上。
4. **文案真实性**：必须核对建议里的每个数字都来自数据，而不是 AI 编的示例值。

---

## 5. 回归结果记录

```text
MicroStepTests       13 passed, 0 failed
MicroStepUITests       6 passed, 0 failed
--------------------------------------------------
合计                 19 passed, 0 failed
环境：Xcode 27.2 / iPhone 18 Pro (iOS 27.2) / 简体中文
日志：build/test.log、build/screenshot-test.log
```

---

## 6. 给后续维护者的建议

- 改模型结构后，先改 `Tools/train_advice_model.py` 的 `LABELS`/`FEATURE_NAMES`，再同步 Swift 的 `focusOrder` 与 `HealthMetrics.modelFeatureNames`，最后跑 `AdviceEngineTests`。
- 新增页面时先补 `accessibilityIdentifier`，否则 UI 测试只能靠中文文案定位，容易随文案改动失效。
- 建议文案改动后要跑 `testAdviceCarriesRealNumbersIntoText`，防止把示例数字硬编码进去。
