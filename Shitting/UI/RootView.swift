import SwiftUI

struct RootView: View {
    enum Tab: String, Hashable {
        case home, map, thoughts
    }

    @State private var selection = RootView.launchValue("-initialTab").flatMap(Tab.init(rawValue:)) ?? .home
    // 启动参数只提供初始值。关闭弹窗后，切换标签或返回首页不会重新打开。
    @State private var editor = RootView.launchValue("-openEditor").flatMap(HomeView.Editor.init(rawValue:))
    @State private var mapRequest: VisitEvent?

    private func showOnMap(_ event: VisitEvent) {
        mapRequest = event
        selection = .map
    }

    private static func launchValue(_ flag: String) -> String? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: flag), index + 1 < arguments.count else { return nil }
        return arguments[index + 1]
    }

    var body: some View {
        TabView(selection: $selection) {
            HomeView(showOnMap: showOnMap, openEditor: { editor = $0 })
                .tabItem { Label("首页", systemImage: "house.fill") }
                .tag(Tab.home)
            MapTabView(mapRequest: $mapRequest)
                .tabItem { Label("地图", systemImage: "map.fill") }
                .tag(Tab.map)
            NavigationStack {
                ThoughtsView(showOnMap: showOnMap)
            }
            .tabItem { Label("尤利卡", systemImage: "lightbulb.fill") }
            .tag(Tab.thoughts)
        }
        .tint(Color.accentColor)
        .sheet(item: $editor) { editor in
            switch editor {
            case .review: ReviewEditorView()
            case .thought: ThoughtEditorView()
            }
        }
    }
}
