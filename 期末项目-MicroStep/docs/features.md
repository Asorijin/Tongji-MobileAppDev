# 功能说明书（功能 / 表现 / 实现 / 原理）

> 面向验收与答辩：每个功能一节，固定回答四个问题——**是什么、用户看到什么、在哪个文件里、凭什么这样工作**。
> 需求与验收标准见 [spec.md](spec.md)；AI 协作过程见 [ai-collaboration-log.md](ai-collaboration-log.md)；产品级说明见 [README](../README.md)。

---

## 0. 架构总览

```text
SwiftUI 视图（Features/）
      │  读写
      ▼
AppEnvironment ── HealthStore（本地 JSON 持久化）
      │        └─ SpeechService（语音）
      │        └─ HealthAdviceModel（CoreML 推理）
      │
      ├─ AdviceEngine（类别 → 文案，规则+数据填充）
      ├─ HealthMetrics（派生指标，纯函数）
      └─ WeatherService（actor，网络 + 缓存 + 回退）

渲染层：Swift Charts（趋势图）、Canvas（雷达）、Core Image + Core Graphics（海报）
```

**数据流（生成建议）**

```text
DailyEntry[] ──HealthMetrics.modelFeatures──▶ [7 个 Double]
      │                                            │
      │                                   HealthAdviceModel（CoreML）
      │                                            ▼
      │                                   softmax → 4 类概率
      │                                            ▼
      └─────────── AdviceEngine.make(类别, 概率, 记录, 天气) ──▶ Advice（标题/依据/动作/语音文本）
```

目录与功能对应：

| 目录 | 职责 |
|---|---|
| `App/` | 入口、Tab、依赖容器、跨页状态（庆祝浮层） |
| `Models/` | 数据结构与派生指标（纯函数，可单测） |
| `Services/` | 存储、模型推理、建议文案、天气、语音、海报 |
| `Features/` | 今日 / 周报 / 我的 |
| `UI/` | 主题、雷达图 |
| `Resources/` | 样本数据、`.mlmodel`、模型元数据 |

---

## 1. 30 秒快照打卡

**是什么**：一屏六项（睡眠、久坐、饮水、步数、心情、是否熬夜）的健康记录入口。

**功能表现**

- 进入「今日」即预填当天记录；没有记录时用默认值（睡眠 7h、久坐 6h、饮水 6 杯、6000 步、心情一般）。
- 四个滑块实时显示数值，拖动即更新本地草稿；心情为 5 个表情按钮，选中有高亮。
- 点「生成今日建议」时草稿才写入存储（不是每次拖动都写盘），同一天只保留一条记录。

**实现**：`Features/Today/TodayView.swift`（`metricsCard(draft:)`、`binding(_:)`、`update(_:)`）、`Models/DailyEntry.swift`、`Services/HealthStore.swift:upsert(_:)`

**原理**：`DailyEntry` 是值类型，`day` 统一取当天 00:00；`HealthStore.upsert` 按 `Calendar.isDate(_:inSameDayAs:)` 找同一天记录替换，否则追加后按日期排序，原子写入 JSON。视图通过 `@State var draft` 持有草稿，避免每次交互都触发磁盘写入。

**边界与测试**：同一天只有一条（upsert 语义）；切换案例后草稿重新载入。相关测试：`HealthMetricsTests`、`CardStoreTests` 同类数据用例（`MicroStepTests`）。

---

## 2. AI 建议生成（模型推理）

**是什么**：把 7 个健康特征输入端侧模型，输出 4 个建议方向的概率，取最大者作为今日重点。

**功能表现**

- 按钮点击后显示加载态，完成后建议卡自动滚入视野。
- 卡片显示类别（补觉/活动/补水/维持）、置信度百分比（如 97%）。
- 标题栏右上角显示「端侧 AI」；模型缺失时显示「规则模式」，功能不中断。

**实现**：`Services/HealthAdviceModel.swift`、`App/AppEnvironment.swift:makeAdvice(entries:)`、`Models/HealthMetrics.swift:modelFeatures(entries:today:)`

**原理**

1. `modelFeatures` 组装固定顺序的 7 维输入：近 7 日平均睡眠、今日久坐、今日饮水、今日心情、今日步数(k)、近 7 日熬夜次数、连续打卡天数。
2. `MLModel.prediction` 用 `MLMultiArray` 输入，模型是单层全连接（7→4，输出 `logits`），`computeUnits = .cpuOnly`。
3. App 侧做 softmax 得到概率，取 argmax 与最大概率。
4. 模型文件随包编译为 `.mlmodelc`，从 Bundle 加载；加载失败抛错，由 `makeAdvice` 回退到规则分类。

**边界与测试**：输入维度必须为 7，否则抛 `badInput`；模型缺失显示「规则模式」。测试：`testModelFeaturesUseExpectedOrder`、`testGenerateAdviceShowsCoachCard`。

---

## 3. 建议文案生成（类别 → 一句话和三个动作）

**是什么**：模型只决定“方向”，具体说什么由模板 + 用户数据生成。

**功能表现**

- 标题是一句可执行的话，如「今天先补觉，别的都可以往后放」。
- 「为什么」段落里的数字全部来自用户记录（平均睡眠、熬夜天数、久坐小时、步数、饮水）。
- 固定三条动作；空气质量差或高温时，最后一条替换为室内建议。

**实现**：`Services/AdviceEngine.swift:make(focus:confidence:entries:weather:)`

**原理**：每个类别一组模板，用 `HealthMetrics.recent` 计算真实数值后插值；天气只影响最后一条动作（AQI > 100 → 室内；≥ 33°C → 早晚活动）。语音文本 = 标题 + 依据 + 第一条动作。

**边界与测试**：不调用任何生成式模型，因此不会编造数字；无天气数据时跳过天气动作。测试：`testAdviceCarriesRealNumbersIntoText`、`testBadAirQualityReplacesOutdoorAdvice`。

---

## 4. 语音播报与停止

**是什么**：把建议读出来，可随时中断。

**功能表现**

- 点击「听教练说」开始中文播报，按钮立即变为「停止播报」。
- 再点一次立刻停止，按钮复位。
- 切换案例或离开页面时停止。

**实现**：`Services/SpeechService.swift`、`Features/Today/AdviceCardView.swift`、`App/AppEnvironment.swift`（转发 `speech.objectWillChange`）

**原理**：`AVSpeechSynthesizer` + `AVSpeechUtterance`（`zh-CN`，rate 0.48）。`speak()` 先停掉已有语音再播报，并**同步**置 `isSpeaking = true`，不等 delegate 回调；`stop()` 调 `stopSpeaking(at: .immediate)` 并立即复位。`AppEnvironment` 订阅语音对象的变化，保证按钮文字跟随状态。

**边界与测试**：重复点击不会叠音；delegate 的 `didFinish/didCancel` 兜底。测试：`testSpeakButtonTogglesStopState`。

---

## 5. 完成打卡与庆祝反馈

**是什么**：标记今日建议完成，给出即时正反馈。

**功能表现**

- 按钮在「我完成了 / 已完成」之间切换，状态写入当日记录。
- **只在「待完成 → 完成」那一次跳变**，立即弹出「🎉 恭喜完成今日任务 / 连续打卡又多了 1 天」，2 秒自动消失，点任意处可提前关。
- 从已完成点回待完成不弹；不播放动画、无纸屑。

**实现**：`Features/Today/TodayView.swift:complete(_:)`、`App/AppEnvironment.swift:celebrateCompletion()/dismissCelebration()`、`Features/Today/CelebrationView.swift`、`App/MicroStepApp.swift:RootView`

**原理**：先读切换前的 `adviceCompleted`，仅在 `false → true` 时调用 `celebrateCompletion()`；浮层挂在 `RootView` 的 `ZStack` 最外层（TabView 之上），避免被滚动内容盖住；用 `Task.sleep` 做 2 秒自动关闭，重复触发会取消上一个计时。

**边界与测试**：取消完成不弹；连续打卡天数由 `HealthMetrics.streak` 计算。测试：`testCompletingAdviceShowsCelebration`（含反向断言）。

---

## 6. 周报：雷达、趋势与解读

**是什么**：最近 7 天的可视化复盘。

**功能表现**

- 顶部三个数字：平均睡眠、日均步数、完成建议次数；只统计已打卡的天数，未打卡的天在图表里按 0 显示、不进入分母（少一天就按六天算），并标注“按已完成 N 天计算”。
- 五维雷达：睡眠 / 活动 / 补水 / 心情 / 作息（久坐反向），越靠外越好。
- 睡眠柱状图与步数趋势图，横轴为中文星期。
- 「AI 解读」一句话，必须引用真实数字。

**实现**：`Features/Weekly/WeeklyView.swift`、`UI/RadarChartView.swift`、`Models/HealthMetrics.swift:radar/weeklyInsight`

**原理**

- 雷达值归一化后截断到 0...1：睡眠/8、步数/10000、饮水/8、心情/5、`1 − 久坐/10`，用 `Canvas` 画网格、轴线与数据面。
- 趋势图用 Swift Charts：柱状图 Y 轴 0–10；步数为折线 + 面积，`catmullRom` 插值。
- 解读是**规则**生成：熬夜 ≥ 3 天 → 睡眠债；久坐 ≥ 8h → 活动；睡眠 < 6.5h → 补觉；步数 < 5000 → 多走；否则给维持建议。样本不足 3 天时提示继续记录。

**边界与测试**：无记录时雷达全 0；测试：`testRadarClampsToUnitRange`、`testWeeklyInsightMentionsLateNights`、`testWeeklyReportRendersRadarAndPoster`。

---

## 7. 周报海报：生成、放大、重新生成、分享

**是什么**：把一周数据合成一张 1080×1440 分享图。

**功能表现**

- 首次点「生成海报」在本机合成，无需网络。
- 生成后保留显示：点缩略图进入全屏预览（双指缩放 1–4 倍、拖动、双击复位），可分享、存相册、重新生成。
- 数据变化后不会自动替换旧海报，需要手动「重新生成」，避免刚生成的图被悄悄改掉。

**实现**：`Services/PosterRenderer.swift`、`Features/Weekly/WeeklyView.swift:renderPoster()`、`Features/Weekly/PosterPreviewView.swift`

**原理**

- 背景：Core Image 的 `CILinearGradient` + 两个 `CIRadialGradient` 光斑，`composited(over:)` 叠加后 `CIGaussianBlur(40)`，`CIContext` 渲染成 `CGImage`。
- 排版：`UIGraphicsImageRenderer` 在后台线程绘制标题、三个数据卡、解读正文、页脚。
- 标题里的“用户类型”是**预定义的案例名**（来自 `sample_data.json` 的档案名），其余数字按生成时刻实时计算；没有使用案例时显示「我的健康周报」。

**边界与测试**：相册权限被拒时提示去设置；预览使用 `fullScreenCover`。测试：`PosterRendererTests`（尺寸 + 像素多样性）、“重新生成/放大预览”UI 断言。

---

## 8. 案例档案切换

**是什么**：三个预置生活状态的演示数据，一键切换。

**功能表现**

- 「我的」页列出三个档案（熬夜备考学生 / 久坐实习新人 / 规律作息用户），当前项打勾。
- 切换会**替换本地记录**（清空后写入该档案 20 天）；往日默认已完成并带建议方向，今天保持待完成。
- 同一套模型对不同档案给出不同类别：补觉 97% / 活动 87% / 维持 99%。

**实现**：`Models/Persona.swift`、`Services/HealthStore.swift:apply(persona:)`、`Resources/sample_data.json`、`Tools/make_sample_data.py`

**原理**：JSON 里每个档案是 14 条按 `offset`（相对今天）描述的记录，`apply` 把它们换算成日期后写入存储；数据由固定种子生成，可复现。

**边界与测试**：切换后今日页草稿重载、建议清空；测试：`testSwitchingPersonaChangesAdvice`。

---

## 9. 天气与空气质量

**是什么**：给建议增加环境上下文（温度、湿度、AQI）。

**功能表现**

- 今日页头部显示温度与 AQI，标注「实时」或「离线数据」。
- 断网不影响主流程；AQI 高或高温时，建议的最后一条动作会改。

**实现**：`Services/WeatherService.swift`、`App/AppEnvironment.swift:refreshWeather()`

**原理**：`actor` 串行化状态；`async let` 并发请求 Open-Meteo 的天气与空气质量两个接口（超时 6 秒，10 分钟缓存）；任一失败只影响对应字段，全部失败返回内置值并标记 `isLive = false`。

**边界与测试**：无网、超时、非 200 均回退；`testBadAirQualityReplacesOutdoorAdvice` 验证 AQI 影响文案。

---

## 10. 数据与持久化

**是什么**：本地 JSON 存储，无账号、无云同步。

**功能表现**

- 记录在 `Application Support/MicroStep/store.json`，卸载即清空。
- 首次启动自动写入「熬夜备考学生」20 天数据，演示不空屏。
- 「我的」页可清空本地记录。

**实现**：`Services/HealthStore.swift`、`Models/DailyEntry.swift`

**原理**：`Codable` + 原子写（`Data.write(options: .atomic)`）；读失败或文件不存在时用内置档案兜底；启动时会把早于今天的记录补齐“已完成 + 建议方向”（老存档同样适用）；`-uiTestReset` 启动参数用于 UI 测试清空。

**边界与测试**：文件损坏时回退到默认档案；UI 测试用 `-uiTestReset` 保证起点一致。

---

## 11. 模型缺失时的规则回退

**是什么**：保证没有 `.mlmodelc` 或推理失败时功能仍可用。

**功能表现**：标题栏显示「规则模式」，建议照常生成，置信度固定 40%。

**实现**：`Services/AdviceEngine.swift:ruleBasedFocus(entries:)`、`App/AppEnvironment.swift:makeAdvice`

**原理**：与训练标注同源的阈值规则——睡眠均值 < 6.5 或熬夜 ≥ 3 天 → 补觉；久坐 ≥ 8h 或步数 < 5000 → 活动；饮水 < 5 杯 → 补水；否则维持。

**边界与测试**：四条规则各有单测（`AdviceEngineTests` 中的四个 `test*`）。

---

## 12. 关于页：模型与数据状态

**是什么**：让用户/老师一眼看到 AI 的运行方式。

**功能表现**：显示模型状态（已加载 CoreML / 规则回退）、推理位置（设备本地 · CPU）、模型结构（7 维特征 → 4 类建议）、七个输入特征、版本与数据位置（本地）。

**实现**：`Features/Profile/ProfileView.swift`

**原理**：`HealthAdviceModel.isAvailable` 反映模型是否加载；文案与 `HealthMetrics.modelFeatureNames` 同源，避免文档与实现不一致。

---

## 13. 往日记录

**是什么**：查看最近 20 天的历史数据。

**功能表现**

- 「今日」右上角的天数徽标可点击，打开「往日记录」面板。
- 列表按日期倒序，显示日期、睡眠、饮水、步数、建议方向、是否完成；最多 20 条。
- 点任意一天进入只读详情（六项指标 + 当日建议与完成情况）。
- 只有当天能在「今日」页修改；往日记录在面板里只能查看。

**实现**：`Features/Today/HistoryView.swift`、`Features/Today/TodayView.swift`（`streak-badge` 按钮）、`Services/HealthStore.swift:entry(on:)`

**原理**：面板从 `HealthStore.entries` 取最近的 20 条（按日期倒序）；详情页只读渲染 `DailyEntry`，不提供编辑控件。天数为 0 时徽标不显示。连续天数只统计标记为已完成的连续日期，任何一天取消完成都会在该日期断开。

**边界与测试**：没有记录时显示空状态；测试：`testHistorySheetAndDeveloperMode`。

---

## 14. 开发者模式

**是什么**：测试时间相关逻辑（连续天数、7 日窗口、往日数据）的日期前进/后退。

**功能表现**

- 「我的」→「开发者」打开开关；开启后「今日」底部出现「前一天 / 后一天」与「回到今天」。
- 日期偏移会同时作用于打卡读写、连续天数、建议的特征窗口、周报（雷达/趋势/解读）与海报里的连续打卡；「后一天」不能越过今天。
- 开发者模式下已完成的任务可以点「取消打卡」回到待完成，记录同步写回；非开发者模式下「已完成」按钮为只读。
- 关闭开关或点「回到今天」后偏移归零。

**实现**：`App/AppEnvironment.swift`（`developerMode`、`dayOffset`、`currentDay`、`shiftDay(by:)`、`resetDay()`）、`Features/Today/TodayView.swift:developerDayBar`、`Features/Profile/ProfileView.swift`

**原理**：`currentDay = 今天 + dayOffset`，所有「今日」相关读写都改用 `env.currentDay`；`AppEnvironment` 用 `@Published` 通知界面重载草稿并清空当前建议。开关状态持久化到 UserDefaults，UI 测试通过 `-uiTestReset` 复位。

**边界与测试**：偏移范围 −30…0；退出开发者模式自动回到今天。测试：`testHistorySheetAndDeveloperMode`。

---

## 附：功能 → 文件 → 测试 对照


| 功能 | 主要文件 | 测试 |
|---|---|---|
| 快照打卡 | `Features/Today/TodayView.swift` | UI 主路径 |
| 模型推理 | `Services/HealthAdviceModel.swift` | `testModelFeaturesUseExpectedOrder` |
| 文案生成 | `Services/AdviceEngine.swift` | `AdviceEngineTests` |
| 语音 | `Services/SpeechService.swift` | `testSpeakButtonTogglesStopState` |
| 完成庆祝 | `Features/Today/CelebrationView.swift` | `testCompletingAdviceShowsCelebration` |
| 周报 | `Features/Weekly/WeeklyView.swift` | `HealthMetricsTests`、周报 UI 用例 |
| 海报 | `Services/PosterRenderer.swift` | `PosterRendererTests` |
| 案例切换 | `Services/HealthStore.swift` | `testSwitchingPersonaChangesAdvice` |
| 天气 | `Services/WeatherService.swift` | `testBadAirQualityReplacesOutdoorAdvice` |
| 持久化 | `Services/HealthStore.swift` | 数据层用例 |
| 规则回退 | `Services/AdviceEngine.swift` | `AdviceEngineTests` 四条 |
| 往日记录 | `Features/Today/HistoryView.swift` | `testHistorySheetAndDeveloperMode` |
| 开发者模式 | `App/AppEnvironment.swift` | `testHistorySheetAndDeveloperMode` |
