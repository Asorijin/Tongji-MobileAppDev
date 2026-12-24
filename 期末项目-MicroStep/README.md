# 微步 MicroStep · AI 健康教练

> 移动应用开发课程期末项目（健康方向）
> 一句话：把健康数据翻译成「今天只做一件事」，并在你耳边说出来。

| | |
|---|---|
| 平台 | iOS 18+，SwiftUI |
| 设备 | iPhone 18 Pro 模拟器（iOS 27.2）验证通过 |
| 端侧 AI | CoreML 7 → 4 建议分类模型（测试集准确率 93.4%） |
| 存储 | 本机 JSON，无账号、无云同步 |
| 外部依赖 | 无第三方库；网络仅用于可选的天气/空气质量（失败自动回退） |

---

## 文档导航

| 文档 | 内容 |
|---|---|
| [docs/features.md](docs/features.md) | **功能说明书**：每个功能的表现、实现文件、工作原理、边界与测试 |
| [docs/spec.md](docs/spec.md) | 规格书：用户、流程、页面状态、数据模型、模型契约、验收条目 |
| [docs/ai-collaboration-log.md](docs/ai-collaboration-log.md) | AI 协作增量记录（Prompt 范围、改动、回归结果） |
| [docs/screenshots/](docs/screenshots/) | 六个页面的真实截图 |

---

## 1. 用户与场景

**目标用户**：18–28 岁、每天坐着超过 8 小时的在校学生与初入职场者（就是“期末周 / 实习期”这一代人）。

**两个痛点**（来自身边的真实对话）：

1. **记不下来**。市面上的健康 App 要填体重、卡路里、运动类型、睡眠分期，一天填十项，第三天就放弃。
2. **记了没用**。曲线很好看，但“我今天到底该干什么”没有答案；知道了也坚持不下去，因为没有人在旁边说一句“就做这一件”。

**核心价值**：记录压到 30 秒；用端侧模型把数据翻译成**一条**可执行建议并语音播报；连续打卡与完成反馈提供陪伴感。

产品要解决的不是“更全的数据”，而是**从记录到行动的那一步**。

---

## 2. 核心闭环（3 步，30 秒）

```text
① 30 秒快照（睡眠 / 久坐 / 饮水 / 步数 / 心情 / 是否熬夜）
        ↓
② 端侧模型选方向 → 生成「今天只做这一件」+ 依据 + 三件小事 → 语音播报
        ↓
③ 完成 / 未完成 → 连续天数 +1 → 周报复盘 → 分享海报
```

对应首页 → 建议卡 → 周报三个 tab，全程离线可用。

---

## 3. 功能与截图

| 今日 | 建议卡 | 周报 | 海报 | 案例 | 完成庆祝 |
|---|---|---|---|---|---|
| ![](docs/screenshots/01-today.png) | ![](docs/screenshots/02-advice.png) | ![](docs/screenshots/03-weekly.png) | ![](docs/screenshots/04-poster.png) | ![](docs/screenshots/05-profile.png) | ![](docs/screenshots/06-celebration.png) |

- **今日**：一屏完成打卡；天气/空气质量来自网络，失败时显示内置值并标注“离线数据”。
- **AI 教练**：显示建议类别与模型置信度；“为什么”里的数字来自你自己的记录；可语音播报；完成后打卡。
- **周报**：五维雷达（Core Graphics 手绘）、7 日睡眠柱状图与步数趋势（Swift Charts）、AI 解读。
- **海报**：Core Image 合成渐变与光斑 + Core Graphics 排版，可分享或存入相册。
- **案例**：三个内置档案一键切换，用来演示同一模型在不同状态下的输出差异。

---

## 4. 技术要求对应（课程要求 7 项中至少 3 项）

| 要求 | 本项目的实现 | 代码位置 |
|---|---|---|
| **b. AI（CoreML）** | 端侧 7 维特征 → 4 类建议的线性 softmax 模型，附训练脚本与权重元数据 | `Services/HealthAdviceModel.swift`、`Tools/train_advice_model.py` |
| **d. 多线程 + 网络** | `async/await` + `TaskGroup` 并发拉取天气与空气质量、`actor` 缓存与串行化、请求失败不阻断主流程；`Task.detached` 合成海报 | `Services/WeatherService.swift`、`Features/Weekly/WeeklyView.swift` |
| **e. 图像 / 音频** | `AVSpeechSynthesizer` 中文语音播报；`Core Image`（CILinearGradient / CIRadialGradient / CIGaussianBlur）+ `Core Graphics` 合成分享海报；`Canvas` 绘制雷达图 | `Services/SpeechService.swift`、`Services/PosterRenderer.swift`、`UI/RadarChartView.swift` |

未选择：AR（模拟器无相机）、传感器（模拟器无运动传感器）、2026 WWDC 新特性（版本不确定）、visionOS（成本过高）。

---

## 5. 端侧模型

| 项 | 值 |
|---|---|
| 结构 | 7 维输入 → 4 类输出（线性 softmax），权重与偏置导出为 CoreML |
| 输入 | 近 7 日平均睡眠、今日久坐、今日饮水、今日心情、今日步数(k)、近 7 日熬夜次数、连续打卡天数 |
| 输出 | `restore` 补觉 / `move` 活动 / `hydrate` 补水 / `maintain` 维持 |
| 训练数据 | 4000 条合成样本（规则标注 + 噪声），固定随机种子 |
| 测试集准确率 | **93.4%**（800 条留出集） |
| 推理 | 设备本地 CPU，实测 < 1 ms |
| 超参 | 3000 轮全批量梯度下降，lr 0.35，L2 1e-3 |

选线性模型是刻意的：每个类别的权重可以直接解释“为什么给这条建议”，也方便在文档里说明能力边界。完整权重见 `MicroStep/Resources/model_meta.json`，混淆矩阵见下：

```text
              pred: restore  move  hydrate  maintain
truth restore            327     3        9         1
      move                 6    92        0         5
      hydrate              4     4      141        12
      maintain             3     2        4       187
```

已知边界：补水类召回偏低（有 12 条被判为“维持”），因为饮水与其它指标的交互在线性模型里表达有限；下一步可换小型 MLP 或加入时序特征。

---

## 6. 样本数据与演示案例

`MicroStep/Resources/sample_data.json`（由 `Tools/make_sample_data.py` 生成，固定种子）：

| 档案 | 设定 | 近 20 天特征 | 模型输出 |
|---|---|---|---|
| 熬夜备考学生 | 23 岁 · 期末周 | 睡眠 5.2–6.4h，久坐 9–11h，85% 天熬夜 | 补觉优先（97%） |
| 久坐实习新人 | 24 岁 · 产品实习 | 睡眠 6.6–7.4h，久坐 9–11.5h，步数 3–6k | 活动优先（87%） |
| 规律作息用户 | 26 岁 · 固定作息 | 睡眠 7.4–8.3h，久坐 3.5–6h，步数 7.8–11.5k | 维持节奏（99%） |

演示时切换档案即可说明：**建议不是写死的文案**，而是随数据变化的。

---

## 7. 构建与运行

```bash
# 1. 生成工程（XcodeGen，机器上已放在课程工作区 tools 目录）
~/Desktop/asohan/tools/xcodegen/bin/xcodegen generate

# 2. 构建
xcodebuild build -project MicroStep.xcodeproj -scheme MicroStep \
  -configuration Debug -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' \
  -derivedDataPath build/DerivedData CODE_SIGNING_ALLOWED=NO

# 3. 安装到模拟器
xcrun simctl boot "iPhone 18 Pro"
xcrun simctl install "iPhone 18 Pro" build/DerivedData/Build/Products/Debug-iphonesimulator/MicroStep.app
xcrun simctl launch "iPhone 18 Pro" com.asohan.microstep
```

---

## 8. 测试

```bash
xcodebuild build-for-testing ... -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2'
xcodebuild test-without-building ...
```

| 套件 | 数量 | 覆盖 |
|---|---|---|
| MicroStepTests | 13 | 连续天数、7 日窗口、雷达归一化、模型特征顺序、规则回退分类、文案带真实数字、空气质量替换建议、海报渲染非空 |
| MicroStepUITests | 9 | 生成建议主路径、完成庆祝浮层、播报/停止状态、切换案例后建议变化、周报与海报（含重新生成与放大预览）、往日记录与开发者模式日期控件、开发者模式取消打卡与日期切换后显示已有建议、截图用例（导出 `docs/screenshots`） |

最近一次重跑（2026-12-24）：**21/21 通过**（单元 13 + UI 8；按本次要求跳过语音播报用例 `testSpeakButtonTogglesStopState`，该用例在 2026-12-10 全量运行中通过）。记录见 `build/test.log`。

---

## 9. 演示脚本（约 2 分 30 秒）

1. **打开 App**：默认案例是“熬夜备考学生”，显示连续打卡 20 天、实时天气。
2. **30 秒打卡**：拖动睡眠/久坐/饮水/步数，点两个心情，完成快照。
3. **生成建议**：点“生成今日建议”，卡片自动滚到视野内，显示“补觉优先 · AI 置信度 97%”与三条可执行动作。
4. **语音**：点“听教练说”，播放中文语音（再点“停止播报”可随时中断）；点“我完成了”，弹出“恭喜完成今日任务”庆祝浮层。
5. **周报**：切到周报，展示五维雷达、7 日睡眠与步数、AI 解读；点“生成海报”，点海报可全屏放大（双指缩放、双击复位），改数据后可“重新生成”，再分享或存相册。
6. **往日记录**：点「今日」右上角的天数，打开最近 20 天的记录，点任意一天查看只读详情。
7. **案例对比**：到「我的」→「用户演示案例」切到“规律作息用户”，回今日重新生成 → 建议变成“状态不错，保持今天的节奏”，说明模型确实在看数据。
8. **开发者模式**：「我的」打开开发者模式，回今日底部用「前一天 / 后一天」测试日期相关逻辑；已完成的任务会变成「取消打卡」，可切回待完成。关闭后日期自动回到今天。

---

## 10. 目录结构

```text
MicroStep/
├── MicroStep/
│   ├── App/            AppEnvironment（依赖容器）、入口与 Tab
│   ├── Models/         DailyEntry、Persona、Advice、HealthMetrics（纯计算）
│   ├── Services/       HealthStore、HealthAdviceModel、AdviceEngine、WeatherService、SpeechService、PosterRenderer
│   ├── Features/       Today / Weekly / Profile
│   ├── UI/             Theme、RadarChartView
│   └── Resources/      sample_data.json、AdviceClassifier.mlmodel、model_meta.json
├── MicroStepTests/     单元测试
├── MicroStepUITests/   UI 测试 + 截图用例
├── Tools/              make_sample_data.py、train_advice_model.py
├── docs/               spec.md、ai-collaboration-log.md、screenshots/
└── project.yml         XcodeGen 工程定义
```

## 11. 边界与后续

- 不接 HealthKit：演示不依赖系统健康数据权限，也避免真实健康数据外泄。
- 不做账号/云同步：数据只在本机；卸载即清空。
- 建议文案是模板 + 模型选向，不是自由生成；这样每条建议都能指回具体数据，也避免“幻觉医嘱”。
- 后续可做：接入 HealthKit 自动采集、用周序列模型替代单日特征、增加提醒通知。
