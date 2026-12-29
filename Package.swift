// swift-tools-version: 6.0
import PackageDescription

// 这个 Package 只用来在 macOS 上跑 Core 逻辑的单元测试（swift test）。
// 真正的 iOS App 工程是 Shitting.xcodeproj，它会把 Shitting/ 整个目录编译进 App，
// 其中 Core/ 下的源文件就是这个包编译的同一批文件，不需要重复维护。
let package = Package(
    name: "ShittingCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "ShittingCore", targets: ["ShittingCore"]),
    ],
    targets: [
        .target(
            name: "ShittingCore",
            path: "Shitting/Core"
        ),
        .testTarget(
            name: "ShittingCoreTests",
            dependencies: ["ShittingCore"],
            path: "Tests/ShittingCoreTests"
        ),
    ],
    swiftLanguageModes: [.v5]
)
