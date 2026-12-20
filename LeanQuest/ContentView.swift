import SwiftUI

/// Adaptive root view:
/// - iPhone / compact width: native bottom TabView
/// - iPad / Mac regular width: native NavigationSplitView sidebar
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

    // MARK: - iPhone Bottom Tab Bar

    private var compactTabLayout: some View {
        @Bindable var bindableStore = store
        let lang = store.language

        return TabView(selection: $bindableStore.selectedTab) {
            NavigationStack(path: $learnPath) {
                LearnMapView(navigationPath: $learnPath)
                    .navigationDestination(for: String.self) { lessonId in
                        if let lesson = CurriculumData.lesson(byId: lessonId, language: store.language) {
                            LessonDetailView(lesson: lesson) { next in
                                learnPath.append(next.id)
                            }
                            .id(lesson.id)
                        }
                    }
            }
            .tabItem {
                Label(AppStore.AppTab.learn.localizedTitle(lang), systemImage: AppStore.AppTab.learn.iconName)
            }
            .tag(AppStore.AppTab.learn)

            NavigationStack {
                ProofSandboxView()
            }
            .tabItem {
                Label(AppStore.AppTab.sandbox.localizedTitle(lang), systemImage: AppStore.AppTab.sandbox.iconName)
            }
            .tag(AppStore.AppTab.sandbox)

            NavigationStack {
                TacticReferenceView()
            }
            .tabItem {
                Label(AppStore.AppTab.reference.localizedTitle(lang), systemImage: AppStore.AppTab.reference.iconName)
            }
            .tag(AppStore.AppTab.reference)

            NavigationStack {
                ProgressDashboardView()
            }
            .tabItem {
                Label(AppStore.AppTab.progress.localizedTitle(lang), systemImage: AppStore.AppTab.progress.iconName)
            }
            .tag(AppStore.AppTab.progress)
        }
    }

    // MARK: - iPad / macOS Sidebar Navigation

    private var splitNavigationLayout: some View {
        let lang = store.language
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
                Label(tab.localizedTitle(lang), systemImage: tab.iconName)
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
                        .navigationDestination(for: String.self) { lessonId in
                            if let lesson = CurriculumData.lesson(byId: lessonId, language: store.language) {
                                LessonDetailView(lesson: lesson) { next in
                                    learnPath.append(next.id)
                                }
                                .id(lesson.id)
                            }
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
