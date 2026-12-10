# 可直接运行的模拟器 App 包

`CamCardClone-simulator.zip` 是 2026-12-10「作业 1 返修」后在本地重新构建的
**iOS 模拟器 App 包**，对应本次三份同学审核报告的修复（照片库、边界确认页、卡面高亮、
保存后进入详情、解析器纠错等）。

- 构建配置：Debug，`CODE_SIGNING_ALLOWED=NO`
- 构建环境：Xcode 27.2（27B52）/ iPhone 18 Pro 模拟器 / iOS 27.2
- 代码：本轮返修提交（见 `git log -1`；说明见 `docs/revision-report.md`）
- 工件：`CamCardClone.app` 压缩为 zip；未包含 XCTest 注入库
- 部署目标：iOS 16.0+；因此也可装在安装了 iOS 16/17/18 运行时的模拟器上

## 在 Mac 上运行

```bash
git clone https://github.com/Asorijin/Tongji-MobileAppDev.git
cd Tongji-MobileAppDev

unzip docs/build-artifacts/CamCardClone-simulator.zip -d ~/Downloads/
open -a Simulator
xcrun simctl boot "iPhone 18 Pro" 2>/dev/null || true
xcrun simctl install booted ~/Downloads/CamCardClone.app
xcrun simctl launch booted com.tongji.mobileappdev.camcardclone
```

若要换用别的模拟器机型，先 `xcrun simctl list devices available` 选一台并 `boot` 它，
再把上面的 `booted` 换成该设备的 UDID。

## 限制

- 这是**模拟器**构建，只能装进 iPhone 模拟器；真机需要 Apple 签名（另见 `test-suite.md` §3 的人工清单说明）。
- 需要 macOS 上的 Xcode 16.x 或更高版本（`xcodebuild -version` 确认）。
- 照片库使用 `PHPickerViewController`，不需要相册权限；相机在模拟器上不可用，
  照片导入是模拟器上的真实入口。
- 手工验收：按 `docs/test-suite.md` §3 的 M4–M6、M8–M10 逐项操作，结果填回该表；
  其余 M1–M3、M7 需要真机相机。
