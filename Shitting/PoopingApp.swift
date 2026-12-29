import SwiftUI

@main
struct PoopingApp: App {
    @State private var store = ShittingStore.live()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
        }
    }
}
