# 移动应用开发课程 · 作业仓库

本仓库包含两门作业的完整源码、测试与文档，分为两个目录：

| 目录 | 项目 | 说明 |
|---|---|---|
| [`作业1-CamCardClone/`](作业1-CamCardClone/) | 名片全能王（CamCard）功能切片复刻 | 按三份同学审核报告返修后的版本，SDD 流程 + 全量回归 |
| [`期末项目-MicroStep/`](期末项目-MicroStep/) | 微步 MicroStep · AI 健康教练 | 健康方向 MVP：30 秒打卡 → 端侧模型选方向 → 一条建议 → 周报与海报 |

---

## 作业 1：CamCardClone

- 入口：[`作业1-CamCardClone/README.md`](作业1-CamCardClone/README.md)
- 规格与验收：[`docs/spec.md`](作业1-CamCardClone/docs/spec.md)、[`docs/test-suite.md`](作业1-CamCardClone/docs/test-suite.md)
- AI 协作记录：[`docs/ai-collaboration-log.md`](作业1-CamCardClone/docs/ai-collaboration-log.md)

```bash
cd 作业1-CamCardClone
xcodegen generate        # 需要 XcodeGen 2.46.0
bash scripts/run-tests.sh
```

## 期末项目：MicroStep

- 入口：[`期末项目-MicroStep/README.md`](期末项目-MicroStep/README.md)
- 功能说明书（功能 / 表现 / 实现 / 原理）：[`docs/features.md`](期末项目-MicroStep/docs/features.md)
- 规格书：[`docs/spec.md`](期末项目-MicroStep/docs/spec.md)
- AI 协作记录：[`docs/ai-collaboration-log.md`](期末项目-MicroStep/docs/ai-collaboration-log.md)
- 报告：[`期末项目报告.pdf`](期末项目-MicroStep/期末项目报告.pdf)

```bash
cd 期末项目-MicroStep
xcodegen generate
xcodebuild build -project MicroStep.xcodeproj -scheme MicroStep \
  -configuration Debug -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' \
  -derivedDataPath build/DerivedData CODE_SIGNING_ALLOWED=NO
```

---

## 环境

- Xcode 27.2（期末项目验证环境）/ Xcode 16.4（作业 1 CI 环境）
- XcodeGen 2.46.0
- 模拟器：iPhone 18 Pro（iOS 27.2）/ iPhone SE 3rd gen（iOS 18.5，CI）

CI 只针对作业 1 运行（`.github/workflows/ci.yml`），期末项目为本地构建验证。
