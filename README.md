# Pooping

一个上厕所时打开用的 iPhone App（SwiftUI，iOS 17+，纯本地存储，无需任何 API key）。

## 目录结构

```
Shitting/
├── Shitting.xcodeproj           # 用 Xcode 打开这个
├── Pooping.xcconfig             # 默认 Bundle ID，可用 Local.xcconfig 覆盖
├── Shitting/
│   ├── PoopingApp.swift        # App 入口
│   ├── Core/                    # 纯逻辑（模型、计时、存储、联网协议）—— 有单元测试
│   │   ├── Models.swift
│   │   ├── TimeSince.swift
│   │   ├── VisitTimer.swift
│   │   ├── TimerPhrases.swift
│   │   ├── ShittingStore.swift
│   │   └── SharingService.swift
│   ├── UI/                      # SwiftUI 界面 + MapKit 地图
│   │   ├── RootView.swift
│   │   ├── HomeView.swift
│   │   ├── VisitTimerCard.swift
│   │   ├── VisitHistoryView.swift
│   │   ├── MapTabView.swift
│   │   ├── ReviewEditorView.swift
│   │   ├── RecordDetailView.swift
│   │   ├── ThoughtsView.swift
│   │   ├── Components.swift
│   │   ├── LocationPickerSection.swift
│   │   └── LocationProvider.swift
│   └── Assets.xcassets
├── Tests/ShittingCoreTests/     # Swift Testing 单元测试
└── Package.swift                # 仅用于在命令行跑 Core 测试
```

## 运行

1. 安装 Xcode 16 或更高版本。
2. 打开 `Shitting.xcodeproj`，选择 `Pooping` scheme。
3. 真机运行时，在 target「Pooping」→ Signing & Capabilities 里选择你的 Apple ID Team。默认 Bundle ID 为 `com.Yahiko-r.shitting`。如需自定义，请在项目根目录创建已被 Git 忽略的 `Local.xcconfig`，写入 `PRODUCT_BUNDLE_IDENTIFIER = com.example.pooping`，并将示例值换成自己的标识。
4. 选择 iPhone 模拟器或真机，按 ⌘R 运行。进入地图或申请定位时会询问权限。未授权时仍可手动选点。

## 跑核心逻辑测试（不需要 Xcode）

```bash
cd Shitting
swift test
```

## 命令行编译 / 在模拟器里跑

```bash
xcodebuild -project Shitting.xcodeproj -scheme Pooping \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath /tmp/pooping-derived \
  build CODE_SIGNING_ALLOWED=NO
xcrun simctl boot "iPhone 18 Pro" && open -a Simulator
xcrun simctl install booted /tmp/pooping-derived/Build/Products/Debug-iphonesimulator/Pooping.app
bundle_id=$(plutil -extract CFBundleIdentifier raw /tmp/pooping-derived/Build/Products/Debug-iphonesimulator/Pooping.app/Info.plist)
xcrun simctl launch booted "$bundle_id"
```

模拟器使用的是模拟位置，可以在 Simulator 的 Features → Location 中设置。也可以在只启动了一台模拟器时用 `xcrun simctl location booted set 31.2304,121.4737` 设置测试坐标，切换坐标后在编辑页点「使用当前位置」刷新。用 `xcrun simctl location booted clear` 停止模拟。

以下启动参数可用于调试和自动化验证。

- `-initialTab home|map|thoughts`：启动后直接停在某个 Tab
- `-openEditor review|thought`：仅在启动时弹出一次对应的编辑页。关闭后切换标签或返回首页不会再次弹出。

## 数据存储

升级旧版时，请先在 `Local.xcconfig` 中沿用已安装版本的 Bundle ID，再覆盖安装以保留记录。更换标识会创建独立的 App 数据目录。旧版计时器仅保存状态和时长，升级时会保留这些信息。缺少结束时间的旧计时不会计入历史。所有记录保存在 App 沙盒的 `Application Support/Shitting/store.json`，卸载 App 即清除。读写失败时首页会显示一条橙色提示。

## 关于地图（Google Maps）

当前用的是苹果原生 MapKit：免费、无需 API key、和系统定位/中文地名兼容最好。如果一定要换成 Google Maps：

- 用 Swift Package 引入 `GoogleMaps`，在 `GoogleMapsAPIKey` 配置你的 key，并按 Google 的要求写 `AppDelegate`；
- 只需要替换 `MapTabView.swift`（主地图）和 `LocationPickerSection.swift` 里的共用选点地图，其余逻辑（`Coordinate`、`ToiletReview`、`ShittingStore`）都是地图无关的。
