# 微步 MicroStep 规格书（SDD）

> 本文是实现的唯一依据。代码、测试、文案都以本文件为准；改动先改这里，再改实现。

版本 1.0 · 2026-12-10

---

## 1. 目标与非目标

### 1.1 目标

给 18–28 岁久坐人群一个「30 秒记录 + 一条建议 + 一周陪伴」的闭环，把健康数据变成今天能执行的一件事。

### 1.2 非目标（本期明确不做）

- 不做账号、云同步、社交、排行榜。
- 不接 HealthKit 与系统健康数据。
- 不做饮食热量库、运动动作库。
- 不生成自由文本式医疗建议（避免幻觉与责任问题）。
- 不做 AR、传感器、visionOS。

---

## 2. 用户与痛点

| 用户 | 场景 | 痛点 |
|---|---|---|
| 期末周学生 | 图书馆久坐、熬夜复习、喝水少 | 记录太麻烦；知道该睡但停不下来 |
| 实习新人 | 通勤 + 一天会议，久坐 10 小时 | 数据看得到，不知道先改哪一项 |
| 想养成习惯的人 | 有运动但作息不稳 | 需要有人每天说一句“就做这个” |

---

## 3. 核心流程

```text
启动 → 今日（快照表单，预填当天记录）
     → 生成建议（端侧模型 → 类别 → 模板文案）
     → 播报 / 完成（写回记录，连续天数 +1）
     → 周报（雷达、7 日图表、AI 解读、海报）
```

状态只保存在本机；没有登录与网络也能完成主流程。

---

## 4. 页面规格

### 4.1 今日（TodayView）

| 元素 | 行为 | 无障碍标识 |
|---|---|---|
| 问候与日期 | 按小时切换问候；日期固定 zh_CN 格式 | — |
| 连续天数 | `> 0` 时显示“🔥 N 天” | `streak-badge` |
| 天气行 | 温度 / AQI / 是否实时；网络失败显示离线数据 | `weather-row` |
| 快照卡 | 睡眠 3–11h（0.5 步进）、久坐 0–14h、饮水 0–12 杯、步数 0–20000（500 步进）、心情 1–5、熬夜开关 | `mood-1...5` |
| 生成按钮 | 立即把当天记录写库；异步推理；完成后自动滚动到建议卡 | `generate-advice` |
| 建议卡 | 类别 + 置信度 + 标题 + 依据 + 三条动作 + 播报 + 完成 | `advice-title`、`advice-why`、`speak-advice`、`complete-advice` |
| 模型标识 | 标题栏右侧显示“端侧 AI”或“规则模式” | — |

规则：

- 未生成建议时显示占位卡；已生成时按钮文案变为“换一条建议”。
- 建议生成失败（模型缺失）必须回退到规则分类，不能弹错误。
- 语音播报进行中，按钮显示“停止播报”，点击必须立即停止并复位。
- 首次把当日建议标记为完成后，立即弹出“恭喜完成今日任务”浮层（无纸屑、无过渡动画），约 2 秒后自动消失，点击可提前关闭；取消完成不弹。
- 切换案例档案后清空当前建议并重新载入当天记录。

### 4.2 周报（WeeklyView）

| 区块 | 内容 |
|---|---|
| 概览 | 平均睡眠、日均步数、完成建议次数 |
| 五维雷达 | 睡眠、活动、补水、心情、作息（久坐反向），0–1 归一化 |
| 睡眠柱状图 | 最近 7 天，Y 轴 0–10 |
| 步数趋势 | 最近 7 天，折线 + 面积 |
| AI 解读 | 规则生成的一句话，必须引用真实数字 |
| 海报 | Core Image + Core Graphics 合成 1080×1440；生成后保留显示，可分享 / 存相册 / 重新生成；点击海报全屏预览（双指缩放、拖动、双击复位） |

### 4.3 往日记录（HistoryView）

- 入口：「今日」右上角的天数徽标（连续打卡 > 0 时显示）。
- 列出最近 20 天记录（日期、睡眠、饮水、步数、建议方向、是否完成），按日期倒序。
- 点任意一天进入只读详情；只有当天可以在「今日」页修改，往日只能查看。

### 4.4 我的（ProfileView）

- 「用户演示案例」：三个案例档案，可切换；切换会替换本地记录。
- 「开发者模式」开关：开启后「今日」底部出现日期前进/后退，用于测试时间相关功能；已完成的建议可「取消打卡」回到待完成（数据同步写回），非开发者模式下不可取消。关闭时日期自动复位到今天。
- 端侧 AI 信息：模型状态、推理位置、模型结构、7 个输入特征。
- 清空本地记录。

---

## 5. 数据模型

```swift
DailyEntry { id, day, sleepHours, sedentaryHours, waterCups, mood(1...5), steps, lateNight, adviceCompleted, adviceFocus }
```

- `day` 统一取当天 00:00；同一天只允许一条记录（upsert）。
- 存储为 `Application Support/MicroStep/store.json`，原子写入。

派生指标（`HealthMetrics`，纯函数、可单测）：

| 指标 | 定义 |
|---|---|
| 连续天数 | 从今天往前连续标记为「已完成」的天数；今天未完成（无记录或已取消）时为 0，中间任何一天取消完成即断开 |
| 近 7 日窗口 | `[今天-6, 今天]`，升序，缺日不补 |
| 雷达 | 睡眠/8、步数/10k、饮水/8、心情/5、1-久坐/10，截断到 0...1 |
| 模型特征 | 7 维，顺序见 §6 |

---

## 6. 模型契约

| 项 | 约定 |
|---|---|
| 输入名 | `input`，长度 7，顺序：睡眠均值、久坐、饮水、心情、步数(k)、熬夜次数、连续天数 |
| 输出名 | `logits`，长度 4 |
| 类别顺序 | `restore, move, hydrate, maintain`（Swift 侧 `HealthAdviceModel.focusOrder` 必须一致） |
| 缺失行为 | 模型文件不存在或推理抛错 → 规则分类（`AdviceEngine.ruleBasedFocus`），UI 显示“规则模式” |

文案契约：

- 建议标题必须唯一对应当前类别；
- “为什么”段落里的数字必须来自用户记录（平均睡眠、熬夜次数、久坐时长、步数、饮水），不允许硬编码；
- 语音文本 = 标题 + 依据 + 第一条动作。

---

## 7. 验收标准（对应测试）

| 编号 | 场景 | 测试 |
|---|---|---|
| A1 | 连续 3 天已完成（含今天）→ 连续天数为 3 | `HealthMetricsTests.testStreakCountsConsecutiveDaysIncludingToday` |
| A2 | 今天未完成（无记录或已取消）→ 0；中间一天未完成即断开，只统计已完成的连续日期 | `testStreakRequiresTodayCompleted` |
| A3 | 近 7 日窗口只含 7 天内记录且升序 | `testRecentReturnsAscendingWindow` |
| A4 | 超范围输入被截断到 0...1 | `testRadarClampsToUnitRange` |
| A5 | 模型特征顺序与长度固定为 7 | `testModelFeaturesUseExpectedOrder` |
| A6 | 高熬夜/低睡眠 → restore；久坐 → move；低饮水 → hydrate；达标 → maintain | `AdviceEngineTests.test*` |
| A7 | 建议文案包含真实数值 | `testAdviceCarriesRealNumbersIntoText` |
| A8 | AQI > 100 时最后一条动作改为室内 | `testBadAirQualityReplacesOutdoorAdvice` |
| A9 | 海报尺寸 1080×1440 且不是纯色 | `PosterRendererTests` |
| U1 | 点生成出现建议卡（标题/依据/播报/完成） | `CoachFlowUITests.testGenerateAdviceShowsCoachCard` |
| U2 | 切到“规律作息用户”后建议标题含“状态不错” | `testSwitchingPersonaChangesAdvice` |
| U3 | 周报出现雷达与图表，能生成海报 | `testWeeklyReportRendersRadarAndPoster` |
| U4 | 演示路径截图可导出 | `ScreenshotUITests` |
| U5 | 标记完成后出现庆祝浮层 | `testCompletingAdviceShowsCelebration` |
| U6 | 播报后按钮变“停止播报”，点击后复位 | `testSpeakButtonTogglesStopState` |
| U7 | 海报生成后有“重新生成”，点击缩略图可全屏预览 | `testWeeklyReportRendersRadarAndPoster` |
| U8 | 点天数打开往日记录；开启开发者模式后出现日期控件 | `testHistorySheetAndDeveloperMode` |
| U9 | 开发者模式下可取消打卡回到待完成 | `testDeveloperModeAllowsUndoCompletion` |
| U10 | 开发者模式切换日期后显示已有建议 | `testDeveloperModeShowsStoredAdviceAfterDateSwitch` |

---

## 8. 异常与边界

| 情况 | 预期 |
|---|---|
| 无网络 | 天气显示内置值 + “离线数据”，建议照常生成 |
| 模型缺失 | 规则模式；标题栏提示“规则模式” |
| 无历史记录 | 雷达全 0；周报解读提示“再记录 2–3 天” |
| 首次启动 | 默认写入“熬夜备考学生”20 天数据 |
| 相册权限拒绝 | 提示去设置开启，不影响分享 |
| 语音被中断 | 再次点击按钮可重新播报 |
