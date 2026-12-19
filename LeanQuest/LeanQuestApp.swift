import SwiftUI

/// LeanQuest（Lean 4 证明工坊）多平台 SwiftUI 入口
@main
struct LeanQuestApp: App {
    @State private var store = AppStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
        }
        #if os(macOS)
        .defaultSize(width: 1120, height: 760)
        #endif
    }
}
