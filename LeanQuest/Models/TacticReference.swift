import Foundation

// MARK: - Tactic 速查手册模型

public enum TacticCategory: String, CaseIterable, Identifiable, Codable, Sendable {
    case intro = "引入与完结"
    case logic = "逻辑推理"
    case rewriting = "等式与重写"
    case structure = "拆解与归纳"
    case automation = "自动化策略"

    public var id: String { rawValue }

    public func localizedTitle(_ lang: AppLanguage) -> String {
        switch self {
        case .intro: return lang.t("Intro & Closing", "引入与完结")
        case .logic: return lang.t("Logic", "逻辑推理")
        case .rewriting: return lang.t("Rewriting", "等式与重写")
        case .structure: return lang.t("Cases & Induction", "拆解与归纳")
        case .automation: return lang.t("Automation", "自动化策略")
        }
    }

    public var iconName: String {
        switch self {
        case .intro: return "arrow.down.right.circle"
        case .logic: return "point.3.connected.trianglepath.dotted"
        case .rewriting: return "arrow.left.arrow.right"
        case .structure: return "square.split.2x2"
        case .automation: return "wand.and.stars"
        }
    }
}

public struct TacticDoc: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let name: String
    public let signature: String
    public let category: TacticCategory
    public let isCoreLean4: Bool          // true = Lean 4 内置，false = Mathlib 扩展
    public let summary: String
    public let detail: String
    public let beforeGoal: String
    public let afterGoal: String
    public let exampleCode: String
    public let relatedTactics: [String]

    public init(
        id: String,
        name: String,
        signature: String,
        category: TacticCategory,
        isCoreLean4: Bool = true,
        summary: String,
        detail: String,
        beforeGoal: String,
        afterGoal: String,
        exampleCode: String,
        relatedTactics: [String] = []
    ) {
        self.id = id
        self.name = name
        self.signature = signature
        self.category = category
        self.isCoreLean4 = isCoreLean4
        self.summary = summary
        self.detail = detail
        self.beforeGoal = beforeGoal
        self.afterGoal = afterGoal
        self.exampleCode = exampleCode
        self.relatedTactics = relatedTactics
    }
}
