# Pooping

一个上厕所时打开用的 iPhone App（SwiftUI，iOS 17+，纯本地存储，无需任何 API key）。

## 功能

1. **我的地图**
   - 在地图上钉一个点（自动定位，也可以直接在地图上点选微调），选出干净程度和气味，实时获得 9 种厕所称号之一。选「能照脸」和「没味儿」可以得到「🪐 星球独占厕所」。地图里的旧评价也会显示称号。
   - 可以勾选设施（有纸巾、有洗手液、有烘手机、有挂钩、门锁完好、坐便、蹲便、无障碍、母婴台），写两句评语。
   - 点右上角的「+」可以评价厕所或记录尤利卡时刻。两类内容各自保存，地图下方可以分别筛选。厕所图钉按评分着色（绿 ≥4，橙 ≥2.5，红 <2.5），点图钉或下方列表可查看详情。
   - **联网分享（预留）**：地图左上角「他人分享」和详情卡片里的「发布到广场（即将推出）」已经接好界面和接口，现在点击会提示“联网分享功能即将推出”。以后实现 `ToiletSharingService` 协议并传给 `ShittingStore(sharingService:)` 即可生效，界面不用改。
2. **尤利卡时刻**
   - 记下灵感并选择一种心情。除了畅快、轻松、平静、烦躁和痛苦，还可以选 😖 使劲中、🥵 狂冒汗、😫 憋不住、🫠 腿麻了或 🤩 爽翻了。
   - 从首页或尤利卡页记录时，可以打开「附加位置」。从地图新建时默认开启，也可以关闭。点「使用当前位置」会重新定位，也可以拖动、缩放后点选。自动填写的地名随选点更新，自己输入的名称会保留。
   - 点尤利卡列表里的任意记录可以看心情和全文。可以从详情页添加、编辑或移除地点，也可以长按列表项编辑位置，原始记录时间保持不变。
   - 带位置的灵感会以心情表情标在地图上。点详情页的「在地图上查看」或首页最近动态的地图图标，可以定位到对应的标记。尤利卡时刻只保存在本机。
3. **计时和蹲坑编年史**
   - 点「开始计时」后可以暂停、继续。计时数字上方每 4 秒换一句拟声词，40 句中文和 20 句英文轮换一遍需要 4 分钟。每次开始都会重新打乱各组的顺序，只显示文字，不播放声音。切换页面、进入后台或重启 App 后按时间戳继续计算。
   - 点「结束」即停表。选择「记录这次」才计一次，选择「不记录」则清空本次计时。暂停和等待确认的时间不计入用时。确认前重启 App 会恢复待选择的结果。
   - 首页按已保存计时的结束时间显示今日和累计次数、距上次收工的时间。厕所评价和尤利卡时刻单独统计，增删它们不影响计时历史。
   - 点「蹲坑编年史」可查看全部已保存的结束时间和用时，左滑可删除误记。蹲功曲线按结束先后展示最近 14 次用时，每次一个点。轻点或拖动可查看具体数值。
4. **查看记录**
   - 首页带「+」的入口用于新建。下方带箭头的「厕所评价」和「尤利卡时刻」数字卡分别打开全部评价和灵感，按时间从新到旧排列。
   - 点列表项或「最近动态」正文可查看详情。评价会显示地点、时间、称号、干净程度、异味、已选设施和完整评语。没有附加地点的尤利卡时刻也能打开。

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

## 以后怎么加「多人分享」

1. 新建一个类型实现 `ToiletSharingService`（`Shitting/Core/SharingService.swift`），例如调用你自己的后端 API：
   - `publish(_:)`：上传一条评价，返回带 `isPublished = true` 的评价；
   - `sharedReviews(near:radiusMeters:)`：拉取附近别人分享的评价。
2. 在 `ShittingStore.live()` 里把 `UnavailableSharingService()` 换成你的实现。
3. 地图页「他人分享」会用紫色图钉显示拉回来的评价，详情卡片里的「发布到广场」也会变成真正可用。

## 关于地图（Google Maps）

当前用的是苹果原生 MapKit：免费、无需 API key、和系统定位/中文地名兼容最好。如果一定要换成 Google Maps：

- 用 Swift Package 引入 `GoogleMaps`，在 `GoogleMapsAPIKey` 配置你的 key，并按 Google 的要求写 `AppDelegate`；
- 只需要替换 `MapTabView.swift`（主地图）和 `LocationPickerSection.swift` 里的共用选点地图，其余逻辑（`Coordinate`、`ToiletReview`、`ShittingStore`）都是地图无关的。
