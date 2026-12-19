import Foundation
import Observation

// MARK: - 全局学习进度、打卡与状态管理

@MainActor
@Observable
public final class AppStore {

    public var progress: UserProgressSnapshot
    public var selectedLesson: Lesson?
    public var selectedTab: AppTab = .learn

    private let storageKey = "com.leanquest.progress.v1"

    public enum AppTab: String, CaseIterable, Identifiable {
        case learn = "学习"
        case sandbox = "证明工坊"
        case reference = "策略手册"
        case progress = "打卡统计"

        public var id: String { rawValue }

        public var iconName: String {
            switch self {
            case .learn: return "map.fill"
            case .sandbox: return "terminal.fill"
            case .reference: return "book.closed.fill"
            case .progress: return "flame.fill"
            }
        }
    }

    public init() {
        if let data = UserDefaults.standard.data(forKey: "com.leanquest.progress.v1"),
           let decoded = try? JSONDecoder().decode(UserProgressSnapshot.self, from: data) {
            self.progress = decoded
        } else {
            self.progress = UserProgressSnapshot()
        }
    }

    // MARK: - 统计计算属性

    public var completedCount: Int {
        progress.completedLessonIds.count
    }

    public var totalLessonCount: Int {
        CurriculumData.allLessons.count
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

    /// 计算连续打卡天数（若今日未打卡但昨日已打卡，仍保留昨日连续数）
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
        switch currentLevel {
        case 1: return "类型见习生"
        case 2: return "命题推理师"
        case 3: return "策略编织者"
        case 4: return "归纳证明家"
        default: return "形式化大师"
        }
    }

    public var nextRecommendedLesson: Lesson {
        if let firstIncomplete = CurriculumData.allLessons.first(where: { !progress.completedLessonIds.contains($0.id) }) {
            return firstIncomplete
        }
        return CurriculumData.allLessons.last ?? CurriculumData.chapters[0].lessons[0]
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
        let weekdaySymbols = ["日", "一", "二", "三", "四", "五", "六"]

        return (0..<7).reversed().compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let key = Self.dayKey(for: date)
            let weekday = calendar.component(.weekday, from: date) - 1
            let label = offset == 0 ? "今" : "周\(weekdaySymbols[max(0, min(6, weekday))])"
            let record = progress.dailyRecords[key] ?? DailyStudyRecord(id: key)
            return (label: label, key: key, record: record, isToday: offset == 0)
        }
    }

    public var achievements: [AchievementBadge] {
        [
            AchievementBadge(
                id: "first_qed",
                title: "初见 Q.E.D.",
                subtitle: "完成第 1 个 Lean 4 关卡",
                iconName: "checkmark.seal.fill",
                isUnlocked: completedCount >= 1
            ),
            AchievementBadge(
                id: "ch1_clear",
                title: "类型守护者",
                subtitle: "通关第 1 章：类型与命题",
                iconName: "cube.transparent.fill",
                isUnlocked: chapterProgress(CurriculumData.chapters[0]) >= 1.0
            ),
            AchievementBadge(
                id: "logic_master",
                title: "命题逻辑大师",
                subtitle: "通关第 2 章：蕴含、与、或",
                iconName: "point.3.filled.connected.trianglepath.dotted",
                isUnlocked: chapterProgress(CurriculumData.chapters[1]) >= 1.0
            ),
            AchievementBadge(
                id: "induction_hero",
                title: "归纳法先驱",
                subtitle: "证明 0 + n = n（4.2 关）",
                iconName: "infinity.circle.fill",
                isUnlocked: progress.completedLessonIds.contains("l4_2")
            ),
            AchievementBadge(
                id: "streak_3",
                title: "三日求真",
                subtitle: "连续 3 天打卡学习",
                iconName: "flame.fill",
                isUnlocked: currentStreakDays >= 3
            ),
            AchievementBadge(
                id: "all_clear",
                title: "Lean 4 证明工匠",
                subtitle: "通关全部 16 个核心关卡",
                iconName: "crown.fill",
                isUnlocked: completedCount == totalLessonCount
            )
        ]
    }

    // MARK: - 状态变更操作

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
        // 避免完全重复的错题堆积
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
        progress = UserProgressSnapshot()
        persist()
    }

    private func persist() {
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
