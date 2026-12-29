# Pooping

一个上厕所时打开用的 iPhone App（SwiftUI，iOS 17+，纯本地存储，无需任何 API key）。

**[下载 Pooping.ipa](https://github.com/Yahiko-r/Pooping/releases/latest/download/Pooping.ipa)** · [版本记录](https://github.com/Yahiko-r/Pooping/releases) · [SHA-256 校验文件](https://github.com/Yahiko-r/Pooping/releases/latest/download/Pooping.ipa.sha256)

## 安装到 iPhone

这是未签名的真机安装包，需要在 Mac 或 Windows 电脑上用自己的 Apple 账号签名。无需购买开发者会员。

1. 在电脑上下载 `Pooping.ipa` 和 [Sideloadly](https://sideloadly.io/)。用数据线连接 iPhone，解锁并信任这台电脑。
2. 在 Sideloadly 里选中 iPhone，拖入 IPA，输入自己的 Apple 账号，点击 **Start** 并按提示验证。
3. 如果 iPhone 提示需要开发者模式，在「设置 → 隐私与安全性 → 开发者模式」开启并按提示重启。如果提示开发者未受信任，在「设置 → 通用 → VPN 与设备管理」信任自己的账号。

免费账号每 7 天需续签，可配置[自动续签](https://sideloadly.io/faq)。**升级或续签时沿用相同的 Apple 账号和 Bundle ID，直接覆盖安装。删除 App 会清空本机记录。**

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

## 构建未签名 IPA

在 Mac 上运行 `scripts/build-ipa.sh 1.0.0`，将版本号替换为目标版本。脚本使用 `Pooping.xcconfig` 中的公开 Bundle ID，输出 `build/Pooping.ipa` 和 `build/Pooping.ipa.sha256`。

推送形如 `v1.0.0` 的 Git 标签后，GitHub Actions 会运行核心测试、按标签版本打包并将 IPA 和校验文件发布到 GitHub Releases。普通分支提交不会触发发布。

如果标签已经存在但尚未发布，可在 [Release iOS IPA](https://github.com/Yahiko-r/Pooping/actions/workflows/release-ipa.yml) 点击 **Run workflow**，选择 `main` 并填入完整标签名。工作流会检出该标签的代码，不会覆盖已发布的版本。

默认使用标准 Intel Mac。若长时间排队，手动运行时可勾选 Apple Silicon Mac 选项，取消同一标签的在途任务并换机重试。请避免在上传附件时切换。修改打包脚本或发布工作流并推送到 `main` 时会先试编译，不会发布。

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
