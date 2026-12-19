import SwiftUI

/// 自适应多端根视图：
/// - iPhone / 紧凑宽度：原生底部 TabView
/// - iPad / Mac 宽屏：原生 NavigationSplitView 侧边栏
public struct ContentView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var learnPath = NavigationPath()

    public init() {}

    public var body: some View {
        #if os(macOS)
        splitNavigationLayout
        #else
        if horizontalSizeClass == .regular {
            splitNavigationLayout
        } else {
            compactTabLayout
        }
        #endif
    }

    // MARK: - iPhone 底部导航栏

    private var compactTabLayout: some View {
        @Bindable var bindableStore = store

        return TabView(selection: $bindableStore.selectedTab) {
            NavigationStack(path: $learnPath) {
                LearnMapView(navigationPath: $learnPath)
                    .navigationDestination(for: Lesson.self) { lesson in
                        LessonDetailView(lesson: lesson) { next in
                            learnPath.append(next)
                        }
                        .id(lesson.id)
                    }
            }
            .tabItem {
                Label(AppStore.AppTab.learn.rawValue, systemImage: AppStore.AppTab.learn.iconName)
            }
            .tag(AppStore.AppTab.learn)

            NavigationStack {
                ProofSandboxView()
            }
            .tabItem {
                Label(AppStore.AppTab.sandbox.rawValue, systemImage: AppStore.AppTab.sandbox.iconName)
            }
            .tag(AppStore.AppTab.sandbox)

            NavigationStack {
                TacticReferenceView()
            }
            .tabItem {
                Label(AppStore.AppTab.reference.rawValue, systemImage: AppStore.AppTab.reference.iconName)
            }
            .tag(AppStore.AppTab.reference)

            NavigationStack {
                ProgressDashboardView()
            }
            .tabItem {
                Label(AppStore.AppTab.progress.rawValue, systemImage: AppStore.AppTab.progress.iconName)
            }
            .tag(AppStore.AppTab.progress)
        }
    }

    // MARK: - iPad / macOS 侧边栏导航

    private var splitNavigationLayout: some View {
        let sidebarSelection = Binding<AppStore.AppTab?>(
            get: { store.selectedTab },
            set: { newValue in
                if let newValue {
                    store.selectedTab = newValue
                }
            }
        )

        return NavigationSplitView {
            List(AppStore.AppTab.allCases, selection: sidebarSelection) { tab in
                Label(tab.rawValue, systemImage: tab.iconName)
                    .tag(tab)
            }
            .navigationTitle("LeanQuest")
            #if os(macOS)
            .navigationSplitViewColumnWidth(min: 180, ideal: 210)
            #endif
        } detail: {
            switch store.selectedTab {
            case .learn:
                NavigationStack(path: $learnPath) {
                    LearnMapView(navigationPath: $learnPath)
                        .navigationDestination(for: Lesson.self) { lesson in
                            LessonDetailView(lesson: lesson) { next in
                                learnPath.append(next)
                            }
                            .id(lesson.id)
                        }
                }
            case .sandbox:
                NavigationStack {
                    ProofSandboxView()
                }
            case .reference:
                NavigationStack {
                    TacticReferenceView()
                }
            case .progress:
                NavigationStack {
                    ProgressDashboardView()
                }
            }
        }
    }
}
