import Foundation

// MARK: - 学习进度、每日打卡与成就模型

public struct DailyStudyRecord: Identifiable, Hashable, Codable, Sendable {
    public let id: String       // yyyy-MM-dd
    public var lessonsCompleted: Int
    public var xpEarned: Int
    public var minutesStudied: Int

    public init(id: String, lessonsCompleted: Int = 0, xpEarned: Int = 0, minutesStudied: Int = 0) {
        self.id = id
        self.lessonsCompleted = lessonsCompleted
        self.xpEarned = xpEarned
        self.minutesStudied = minutesStudied
    }
}

public struct MistakeNote: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let lessonId: String
    public let lessonTitle: String
    public let attemptedCode: String
    public let errorMessage: String
    public let recordedAt: Date

    public init(
        id: String = UUID().uuidString,
        lessonId: String,
        lessonTitle: String,
        attemptedCode: String,
        errorMessage: String,
        recordedAt: Date = Date()
    ) {
        self.id = id
        self.lessonId = lessonId
        self.lessonTitle = lessonTitle
        self.attemptedCode = attemptedCode
        self.errorMessage = errorMessage
        self.recordedAt = recordedAt
    }
}

public struct AchievementBadge: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let iconName: String
    public let isUnlocked: Bool

    public init(id: String, title: String, subtitle: String, iconName: String, isUnlocked: Bool) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.iconName = iconName
        self.isUnlocked = isUnlocked
    }
}

public struct UserProgressSnapshot: Codable, Sendable {
    public var completedLessonIds: Set<String>
    public var savedScripts: [String: String]         // lessonId -> 用户最近一次证明脚本
    public var bookmarkedTacticIds: Set<String>
    public var dailyRecords: [String: DailyStudyRecord]
    public var dailyGoalXP: Int
    public var totalXP: Int
    public var mistakeNotes: [MistakeNote]
    public var lastActiveLessonId: String?

    public init(
        completedLessonIds: Set<String> = [],
        savedScripts: [String: String] = [:],
        bookmarkedTacticIds: Set<String> = ["intro", "rw", "induction"],
        dailyRecords: [String: DailyStudyRecord] = [:],
        dailyGoalXP: Int = 60,
        totalXP: Int = 0,
        mistakeNotes: [MistakeNote] = [],
        lastActiveLessonId: String? = nil
    ) {
        self.completedLessonIds = completedLessonIds
        self.savedScripts = savedScripts
        self.bookmarkedTacticIds = bookmarkedTacticIds
        self.dailyRecords = dailyRecords
        self.dailyGoalXP = dailyGoalXP
        self.totalXP = totalXP
        self.mistakeNotes = mistakeNotes
        self.lastActiveLessonId = lastActiveLessonId
    }
}
