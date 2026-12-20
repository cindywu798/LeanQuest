import Foundation
import Observation

// MARK: - Global Study Progress, Streaks, Language & State Store

@MainActor
@Observable
public final class AppStore {

    public var progress: UserProgressSnapshot
    public var selectedLesson: Lesson?
    public var selectedTab: AppTab = .learn

    private let storageKey = "com.leanquest.progress.v1"
    private let disablePersistence: Bool

    public enum AppTab: String, CaseIterable, Identifiable {
        case learn = "learn"
        case sandbox = "sandbox"
        case reference = "reference"
        case progress = "progress"

        public var id: String { rawValue }

        public func localizedTitle(_ lang: AppLanguage) -> String {
            switch self {
            case .learn: return lang.t("Learn", "学习")
            case .sandbox: return lang.t("Sandbox", "证明工坊")
            case .reference: return lang.t("Tactics", "策略手册")
            case .progress: return lang.t("Progress", "打卡统计")
            }
        }

        public var iconName: String {
            switch self {
            case .learn: return "map.fill"
            case .sandbox: return "terminal.fill"
            case .reference: return "book.closed.fill"
            case .progress: return "flame.fill"
            }
        }
    }

    public init(initialProgress: UserProgressSnapshot? = nil, disablePersistence: Bool = false) {
        self.disablePersistence = disablePersistence
        if let initialProgress {
            self.progress = initialProgress
        } else if let data = UserDefaults.standard.data(forKey: "com.leanquest.progress.v1"),
                  let decoded = try? JSONDecoder().decode(UserProgressSnapshot.self, from: data) {
            self.progress = decoded
        } else {
            self.progress = UserProgressSnapshot()
        }
    }

    // MARK: - Language & Localized Catalog Accessors

    public var language: AppLanguage {
        get { progress.language }
        set {
            guard progress.language != newValue else { return }
            progress.language = newValue
            persist()
        }
    }

    public var chapters: [Chapter] {
        CurriculumData.chapters(for: language)
    }

    public var allLessons: [Lesson] {
        CurriculumData.allLessons(for: language)
    }

    public var tactics: [TacticDoc] {
        TacticCatalogData.all(for: language)
    }

    // MARK: - Computed Metrics

    public var completedCount: Int {
        progress.completedLessonIds.count
    }

    public var totalLessonCount: Int {
        allLessons.count
    }

    public var overallCompletionRatio: Double {
        guard totalLessonCount > 0 else { return 0 }
        return Double(completedCount) / Double(totalLessonCount)
    }

    public var todayKey: String {
        Self.dayKey(for: Date())
    }

    public var todayRecord: DailyStudyRecord {
        progress.dailyRecords[todayKey] ?? DailyStudyRecord(id: todayKey)
    }

    public var todayGoalRatio: Double {
        guard progress.dailyGoalXP > 0 else { return 1 }
        return min(1.0, Double(todayRecord.xpEarned) / Double(progress.dailyGoalXP))
    }

    /// Consecutive study days (keeps yesterday's streak alive until today ends)
    public var currentStreakDays: Int {
        let calendar = Calendar.current
        var streak = 0
        var checkDate = calendar.startOfDay(for: Date())

        let todayHasActivity = (progress.dailyRecords[Self.dayKey(for: checkDate)]?.xpEarned ?? 0) > 0
        if !todayHasActivity {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: checkDate) else { return 0 }
            checkDate = yesterday
        }

        while true {
            let key = Self.dayKey(for: checkDate)
            if let rec = progress.dailyRecords[key], rec.xpEarned > 0 {
                streak += 1
                guard let prev = calendar.date(byAdding: .day, value: -1, to: checkDate) else { break }
                checkDate = prev
            } else {
                break
            }
        }
        return streak
    }

    public var currentLevel: Int {
        max(1, progress.totalXP / 120 + 1)
    }

    public var levelTitle: String {
        let lang = language
        switch currentLevel {
        case 1: return lang.t("Type Apprentice", "类型见习生")
        case 2: return lang.t("Logic Reasoner", "命题推理师")
        case 3: return lang.t("Tactic Weaver", "策略编织者")
        case 4: return lang.t("Induction Prover", "归纳证明家")
        default: return lang.t("Formalization Master", "形式化大师")
        }
    }

    public var nextRecommendedLesson: Lesson {
        let lessons = allLessons
        if let firstIncomplete = lessons.first(where: { !progress.completedLessonIds.contains($0.id) }) {
            return firstIncomplete
        }
        return lessons.last ?? chapters[0].lessons[0]
    }

    public func isCompleted(_ lesson: Lesson) -> Bool {
        progress.completedLessonIds.contains(lesson.id)
    }

    public func chapterCompletionCount(_ chapter: Chapter) -> Int {
        chapter.lessons.filter { progress.completedLessonIds.contains($0.id) }.count
    }

    public func chapterProgress(_ chapter: Chapter) -> Double {
        guard !chapter.lessons.isEmpty else { return 0 }
        return Double(chapterCompletionCount(chapter)) / Double(chapter.lessons.count)
    }

    public var recentSevenDays: [(label: String, key: String, record: DailyStudyRecord, isToday: Bool)] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let zhSymbols = ["日", "一", "二", "三", "四", "五", "六"]
        let enSymbols = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        let lang = language

        return (0..<7).reversed().compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let key = Self.dayKey(for: date)
            let weekday = max(0, min(6, calendar.component(.weekday, from: date) - 1))
            let label: String
            if offset == 0 {
                label = lang.t("Today", "今")
            } else {
                label = lang == .english ? enSymbols[weekday] : "周\(zhSymbols[weekday])"
            }
            let record = progress.dailyRecords[key] ?? DailyStudyRecord(id: key)
            return (label: label, key: key, record: record, isToday: offset == 0)
        }
    }

    public var achievements: [AchievementBadge] {
        let lang = language
        let chList = chapters
        return [
            AchievementBadge(
                id: "first_qed",
                title: lang.t("First Q.E.D.", "初见 Q.E.D."),
                subtitle: lang.t("Complete your first Lean 4 lesson", "完成第 1 个 Lean 4 关卡"),
                iconName: "checkmark.seal.fill",
                isUnlocked: completedCount >= 1
            ),
            AchievementBadge(
                id: "ch1_clear",
                title: lang.t("Type Guardian", "类型守护者"),
                subtitle: lang.t("Clear Chapter 1: Types & Props", "通关第 1 章：类型与命题"),
                iconName: "cube.transparent.fill",
                isUnlocked: chapterProgress(chList[0]) >= 1.0
            ),
            AchievementBadge(
                id: "logic_master",
                title: lang.t("Logic Master", "命题逻辑大师"),
                subtitle: lang.t("Clear Chapter 2: →, ∧, ∨", "通关第 2 章：蕴含、与、或"),
                iconName: "point.3.filled.connected.trianglepath.dotted",
                isUnlocked: chapterProgress(chList[1]) >= 1.0
            ),
            AchievementBadge(
                id: "induction_hero",
                title: lang.t("Induction Pioneer", "归纳法先驱"),
                subtitle: lang.t("Prove 0 + n = n (Lesson 4.2)", "证明 0 + n = n（4.2 关）"),
                iconName: "infinity.circle.fill",
                isUnlocked: progress.completedLessonIds.contains("l4_2")
            ),
            AchievementBadge(
                id: "streak_3",
                title: lang.t("3-Day Streak", "三日求真"),
                subtitle: lang.t("Study 3 days in a row", "连续 3 天打卡学习"),
                iconName: "flame.fill",
                isUnlocked: currentStreakDays >= 3
            ),
            AchievementBadge(
                id: "all_clear",
                title: lang.t("Lean 4 Craftsperson", "Lean 4 证明工匠"),
                subtitle: lang.t("Clear all 16 core lessons", "通关全部 16 个核心关卡"),
                iconName: "crown.fill",
                isUnlocked: completedCount == totalLessonCount
            )
        ]
    }

    // MARK: - State Mutations

    public func markLessonCompleted(_ lesson: Lesson, script: String? = nil) {
        let isFirstTime = !progress.completedLessonIds.contains(lesson.id)
        progress.completedLessonIds.insert(lesson.id)
        progress.lastActiveLessonId = lesson.id
        if let script {
            progress.savedScripts[lesson.id] = script
        }

        let earnedXP = isFirstTime ? lesson.xpReward : max(5, lesson.xpReward / 4)
        progress.totalXP += earnedXP

        var rec = todayRecord
        rec.lessonsCompleted += 1
        rec.xpEarned += earnedXP
        rec.minutesStudied += lesson.estimatedMinutes
        progress.dailyRecords[todayKey] = rec

        persist()
    }

    public func saveDraft(lessonId: String, script: String) {
        progress.savedScripts[lessonId] = script
        progress.lastActiveLessonId = lessonId
        persist()
    }

    public func savedDraft(for lessonId: String) -> String? {
        progress.savedScripts[lessonId]
    }

    public func recordMistake(lesson: Lesson, attemptedCode: String, errorMessage: String) {
        let trimmed = attemptedCode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if let last = progress.mistakeNotes.first,
           last.lessonId == lesson.id && last.errorMessage == errorMessage {
            return
        }
        let note = MistakeNote(
            lessonId: lesson.id,
            lessonTitle: "\(lesson.code) \(lesson.title)",
            attemptedCode: trimmed,
            errorMessage: errorMessage
        )
        progress.mistakeNotes.insert(note, at: 0)
        if progress.mistakeNotes.count > 30 {
            progress.mistakeNotes = Array(progress.mistakeNotes.prefix(30))
        }
        persist()
    }

    public func removeMistake(id: String) {
        progress.mistakeNotes.removeAll { $0.id == id }
        persist()
    }

    public func toggleBookmark(tacticId: String) {
        if progress.bookmarkedTacticIds.contains(tacticId) {
            progress.bookmarkedTacticIds.remove(tacticId)
        } else {
            progress.bookmarkedTacticIds.insert(tacticId)
        }
        persist()
    }

    public func isBookmarked(tacticId: String) -> Bool {
        progress.bookmarkedTacticIds.contains(tacticId)
    }

    public func updateDailyGoalXP(_ xp: Int) {
        progress.dailyGoalXP = max(20, min(300, xp))
        persist()
    }

    public func resetProgress() {
        let currentLang = progress.language
        progress = UserProgressSnapshot(language: currentLang)
        persist()
    }

    private func persist() {
        guard !disablePersistence else { return }
        if let encoded = try? JSONEncoder().encode(progress) {
            UserDefaults.standard.set(encoded, forKey: storageKey)
        }
    }

    public static func dayKey(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}
