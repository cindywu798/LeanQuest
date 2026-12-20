import Foundation

// MARK: - App Display Language (English default, switchable to Simplified Chinese in Settings)

public enum AppLanguage: String, CaseIterable, Identifiable, Codable, Sendable {
    case english = "en"
    case chinese = "zh-Hans"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .english: return "English"
        case .chinese: return "简体中文"
        }
    }

    @inlinable
    public func t(_ en: String, _ zh: String) -> String {
        self == .english ? en : zh
    }
}

// MARK: - Study Progress, Daily Streak & Achievement Models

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
    public var savedScripts: [String: String]         // lessonId -> latest proof draft
    public var bookmarkedTacticIds: Set<String>
    public var dailyRecords: [String: DailyStudyRecord]
    public var dailyGoalXP: Int
    public var totalXP: Int
    public var mistakeNotes: [MistakeNote]
    public var lastActiveLessonId: String?
    public var language: AppLanguage

    public init(
        completedLessonIds: Set<String> = [],
        savedScripts: [String: String] = [:],
        bookmarkedTacticIds: Set<String> = ["intro", "rw", "induction"],
        dailyRecords: [String: DailyStudyRecord] = [:],
        dailyGoalXP: Int = 60,
        totalXP: Int = 0,
        mistakeNotes: [MistakeNote] = [],
        lastActiveLessonId: String? = nil,
        language: AppLanguage = .english
    ) {
        self.completedLessonIds = completedLessonIds
        self.savedScripts = savedScripts
        self.bookmarkedTacticIds = bookmarkedTacticIds
        self.dailyRecords = dailyRecords
        self.dailyGoalXP = dailyGoalXP
        self.totalXP = totalXP
        self.mistakeNotes = mistakeNotes
        self.lastActiveLessonId = lastActiveLessonId
        self.language = language
    }

    private enum CodingKeys: String, CodingKey {
        case completedLessonIds
        case savedScripts
        case bookmarkedTacticIds
        case dailyRecords
        case dailyGoalXP
        case totalXP
        case mistakeNotes
        case lastActiveLessonId
        case language
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.completedLessonIds = try c.decodeIfPresent(Set<String>.self, forKey: .completedLessonIds) ?? []
        self.savedScripts = try c.decodeIfPresent([String: String].self, forKey: .savedScripts) ?? [:]
        self.bookmarkedTacticIds = try c.decodeIfPresent(Set<String>.self, forKey: .bookmarkedTacticIds) ?? ["intro", "rw", "induction"]
        self.dailyRecords = try c.decodeIfPresent([String: DailyStudyRecord].self, forKey: .dailyRecords) ?? [:]
        self.dailyGoalXP = try c.decodeIfPresent(Int.self, forKey: .dailyGoalXP) ?? 60
        self.totalXP = try c.decodeIfPresent(Int.self, forKey: .totalXP) ?? 0
        self.mistakeNotes = try c.decodeIfPresent([MistakeNote].self, forKey: .mistakeNotes) ?? []
        self.lastActiveLessonId = try c.decodeIfPresent(String.self, forKey: .lastActiveLessonId)
        self.language = try c.decodeIfPresent(AppLanguage.self, forKey: .language) ?? .english
    }
}
