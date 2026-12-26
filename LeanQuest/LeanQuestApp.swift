import SwiftUI

/// LeanQuest (Lean4Quest) SwiftUI App Entry
@main
struct LeanQuestApp: App {
    @State private var store: AppStore
    #if DEBUG
    private let screenshotScene: String?
    #endif

    init() {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if let idx = args.firstIndex(of: "-screenshotScreen"), idx + 1 < args.count {
            let scene = args[idx + 1]
            self.screenshotScene = scene
            let demoStore = Self.makeScreenshotDemoStore(scene: scene)
            _store = State(initialValue: demoStore)
            return
        }
        self.screenshotScene = nil
        #endif
        _store = State(initialValue: AppStore())
    }

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if let scene = screenshotScene {
                screenshotRootView(for: scene)
                    .environment(store)
            } else {
                ContentView()
                    .environment(store)
            }
            #else
            ContentView()
                .environment(store)
            #endif
        }
        #if os(macOS)
        .defaultSize(width: 1120, height: 760)
        #endif
    }

    #if DEBUG
    @ViewBuilder
    private func screenshotRootView(for scene: String) -> some View {
        switch scene {
        case "02_workbench":
            if let lesson = CurriculumData.lesson(byId: "l4_2", language: .english) {
                NavigationStack {
                    LessonDetailView(lesson: lesson, initialScript: "induction n with\n| zero => rfl\n| succ k ih =>") { _ in }
                }
            } else {
                ContentView()
            }
        case "03_sandbox":
            NavigationStack {
                ProofSandboxView(initialScript: "ring")
            }
        default:
            ContentView()
        }
    }

    @MainActor
    private static func makeScreenshotDemoStore(scene: String) -> AppStore {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let xpPattern = [45, 75, 60, 90, 65, 80, 70]
        var daily: [String: DailyStudyRecord] = [:]
        for (i, xp) in xpPattern.enumerated() {
            let offset = -(xpPattern.count - 1 - i)
            if let d = cal.date(byAdding: .day, value: offset, to: today) {
                let key = AppStore.dayKey(for: d)
                daily[key] = DailyStudyRecord(id: key, lessonsCompleted: 1, xpEarned: xp, minutesStudied: 8)
            }
        }

        let snap = UserProgressSnapshot(
            completedLessonIds: ["l1_1", "l1_2", "l1_3", "l1_4", "l2_1", "l2_2"],
            savedScripts: [:],
            bookmarkedTacticIds: ["intro", "rw", "induction", "ring"],
            dailyRecords: daily,
            dailyGoalXP: 60,
            totalXP: 230,
            mistakeNotes: [
                MistakeNote(
                    lessonId: "l4_2",
                    lessonTitle: "4.2 First Induction: Prove 0 + n = n",
                    attemptedCode: "rfl",
                    errorMessage: "rfl cannot prove `0 + n = n`: Nat.add recurses on the right argument; use `induction n`."
                )
            ],
            lastActiveLessonId: "l2_3",
            language: .english
        )

        let demo = AppStore(initialProgress: snap, disablePersistence: true)
        switch scene {
        case "01_map":
            demo.selectedTab = .learn
        case "03_sandbox":
            demo.selectedTab = .sandbox
        case "04_tactics":
            demo.selectedTab = .reference
        case "05_progress":
            demo.selectedTab = .progress
        default:
            demo.selectedTab = .learn
        }
        return demo
    }
    #endif
}
