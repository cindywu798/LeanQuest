import Foundation

// MARK: - 课程结构模型

/// 学习章节（共 4 大阶段：零基础到自然数归纳法）
public struct Chapter: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let number: Int
    public let title: String
    public let subtitle: String
    public let iconName: String
    public let accentHex: String
    public let difficulty: Difficulty
    public let lessons: [Lesson]

    public init(
        id: String,
        number: Int,
        title: String,
        subtitle: String,
        iconName: String,
        accentHex: String,
        difficulty: Difficulty,
        lessons: [Lesson]
    ) {
        self.id = id
        self.number = number
        self.title = title
        self.subtitle = subtitle
        self.iconName = iconName
        self.accentHex = accentHex
        self.difficulty = difficulty
        self.lessons = lessons
    }
}

public enum Difficulty: String, Codable, CaseIterable, Sendable {
    case beginner = "入门"
    case elementary = "基础"
    case intermediate = "进阶"
    case advanced = "实战"

    public func localizedTitle(_ lang: AppLanguage) -> String {
        switch self {
        case .beginner: return lang.t("Beginner", "入门")
        case .elementary: return lang.t("Foundations", "基础")
        case .intermediate: return lang.t("Intermediate", "进阶")
        case .advanced: return lang.t("Applied", "实战")
        }
    }
}

/// 单个闯关课程
public struct Lesson: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let chapterId: String
    public let code: String              // e.g. "1.1", "4.2"
    public let title: String
    public let subtitle: String
    public let estimatedMinutes: Int
    public let xpReward: Int
    public let tags: [String]
    public let concepts: [ConceptCard]
    public let exercise: LessonExercise

    public init(
        id: String,
        chapterId: String,
        code: String,
        title: String,
        subtitle: String,
        estimatedMinutes: Int,
        xpReward: Int,
        tags: [String],
        concepts: [ConceptCard],
        exercise: LessonExercise
    ) {
        self.id = id
        self.chapterId = chapterId
        self.code = code
        self.title = title
        self.subtitle = subtitle
        self.estimatedMinutes = estimatedMinutes
        self.xpReward = xpReward
        self.tags = tags
        self.concepts = concepts
        self.exercise = exercise
    }
}

/// 概念微课卡片
public struct ConceptCard: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let title: String
    public let body: String
    public let codeSnippet: String?
    public let callout: String?

    public init(
        id: String,
        title: String,
        body: String,
        codeSnippet: String? = nil,
        callout: String? = nil
    ) {
        self.id = id
        self.title = title
        self.body = body
        self.codeSnippet = codeSnippet
        self.callout = callout
    }
}

/// 关卡练习类型：测验题 / 代码补全 / 交互式证明工作台
public enum LessonExercise: Hashable, Codable, Sendable {
    case quiz(QuizExercise)
    case codeCompletion(CodeCompletionExercise)
    case proof(ProofChallenge)
}

/// 多选/单选概念测验（可含多小题）
public struct QuizExercise: Hashable, Codable, Sendable {
    public let questions: [QuizQuestion]

    public init(questions: [QuizQuestion]) {
        self.questions = questions
    }
}

public struct QuizQuestion: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let prompt: String
    public let codeContext: String?
    public let options: [String]
    public let correctIndex: Int
    public let explanation: String

    public init(
        id: String,
        prompt: String,
        codeContext: String? = nil,
        options: [String],
        correctIndex: Int,
        explanation: String
    ) {
        self.id = id
        self.prompt = prompt
        self.codeContext = codeContext
        self.options = options
        self.correctIndex = correctIndex
        self.explanation = explanation
    }
}

/// 表达式/函数定义填空题
public struct CodeCompletionExercise: Hashable, Codable, Sendable {
    public let prompt: String
    public let codePrefix: String
    public let codeSuffix: String
    public let placeholder: String
    public let acceptedAnswers: [String]
    public let chips: [String]
    public let hints: [String]
    public let sampleOutput: String
    public let explanation: String

    public init(
        prompt: String,
        codePrefix: String,
        codeSuffix: String,
        placeholder: String,
        acceptedAnswers: [String],
        chips: [String],
        hints: [String],
        sampleOutput: String,
        explanation: String
    ) {
        self.prompt = prompt
        self.codePrefix = codePrefix
        self.codeSuffix = codeSuffix
        self.placeholder = placeholder
        self.acceptedAnswers = acceptedAnswers
        self.chips = chips
        self.hints = hints
        self.sampleOutput = sampleOutput
        self.explanation = explanation
    }
}

// MARK: - 证明挑战模型

/// 交互式定理证明挑战
public struct ProofChallenge: Hashable, Codable, Sendable {
    public let theoremName: String
    public let declaration: String        // e.g. "theorem and_comm (P Q : Prop) : P ∧ Q → Q ∧ P := by"
    public let goalDescription: String    // 中文任务说明
    public let initialGoal: ProofGoal
    public let starterScript: String      // 初始证明草稿（可为空或含注释）
    public let suggestedTactics: [TacticChip]
    public let hints: [String]            // 分级提示（由浅入深）
    public let referenceSolution: [String]
    public let usesMathlibNote: String?

    public init(
        theoremName: String,
        declaration: String,
        goalDescription: String,
        initialGoal: ProofGoal,
        starterScript: String = "",
        suggestedTactics: [TacticChip],
        hints: [String],
        referenceSolution: [String],
        usesMathlibNote: String? = nil
    ) {
        self.theoremName = theoremName
        self.declaration = declaration
        self.goalDescription = goalDescription
        self.initialGoal = initialGoal
        self.starterScript = starterScript
        self.suggestedTactics = suggestedTactics
        self.hints = hints
        self.referenceSolution = referenceSolution
        self.usesMathlibNote = usesMathlibNote
    }
}

/// Lean 4 Infoview 中的一条假设（Context Hypothesis）
public struct Hypothesis: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let name: String
    public let type: String
    public let isNew: Bool

    public init(id: String = UUID().uuidString, name: String, type: String, isNew: Bool = false) {
        self.id = id
        self.name = name
        self.type = type
        self.isNew = isNew
    }
}

/// Lean 4 Infoview 中的单个待证目标（Goal）
public struct ProofGoal: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let caseTag: String?           // e.g. "case left", "case zero", "case succ"
    public let hypotheses: [Hypothesis]
    public let target: String             // ⊢ 之后的命题表达式

    public init(
        id: String = UUID().uuidString,
        caseTag: String? = nil,
        hypotheses: [Hypothesis],
        target: String
    ) {
        self.id = id
        self.caseTag = caseTag
        self.hypotheses = hypotheses
        self.target = target
    }
}

/// Tactic 快捷拼装卡片
public struct TacticChip: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let label: String
    public let insertText: String
    public let brief: String

    public init(id: String = UUID().uuidString, label: String, insertText: String? = nil, brief: String) {
        self.id = id
        self.label = label
        self.insertText = insertText ?? label
        self.brief = brief
    }
}

// MARK: - 符号键盘栏模型

public struct LeanSymbol: Identifiable, Hashable, Sendable {
    public let id: String
    public let symbol: String
    public let shortcut: String   // Lean 4 backslash input shortcut, e.g. \to
    public let name: String       // English name
    public let nameZh: String     // Simplified Chinese name
    public let category: SymbolCategory

    public init(symbol: String, shortcut: String, name: String, nameZh: String? = nil, category: SymbolCategory) {
        self.id = "\(category.rawValue)-\(symbol)"
        self.symbol = symbol
        self.shortcut = shortcut
        self.name = name
        self.nameZh = nameZh ?? name
        self.category = category
    }

    public func localizedName(_ lang: AppLanguage) -> String {
        lang.t(name, nameZh)
    }
}

public enum SymbolCategory: String, CaseIterable, Identifiable, Sendable {
    case logic = "逻辑"
    case proof = "证明"
    case quantifiers = "量词与集合"
    case types = "类型与数"

    public var id: String { rawValue }

    public func localizedTitle(_ lang: AppLanguage) -> String {
        switch self {
        case .logic: return lang.t("Logic", "逻辑")
        case .proof: return lang.t("Proof", "证明")
        case .quantifiers: return lang.t("Quantifiers", "量词与集合")
        case .types: return lang.t("Types & Nums", "类型与数")
        }
    }
}

public enum LeanSymbolCatalog {
    public static let all: [LeanSymbol] = [
        // Logic
        LeanSymbol(symbol: "→", shortcut: "\\to", name: "Implies / Function Arrow", nameZh: "蕴含 / 函数箭头", category: .logic),
        LeanSymbol(symbol: "↔", shortcut: "\\iff", name: "If and Only If", nameZh: "当且仅当", category: .logic),
        LeanSymbol(symbol: "∧", shortcut: "\\and", name: "Logical And", nameZh: "逻辑与", category: .logic),
        LeanSymbol(symbol: "∨", shortcut: "\\or", name: "Logical Or", nameZh: "逻辑或", category: .logic),
        LeanSymbol(symbol: "¬", shortcut: "\\not", name: "Logical Not", nameZh: "逻辑非", category: .logic),
        LeanSymbol(symbol: "≠", shortcut: "\\ne", name: "Not Equal", nameZh: "不等于", category: .logic),
        LeanSymbol(symbol: "≤", shortcut: "\\le", name: "Less Than or Equal", nameZh: "小于等于", category: .logic),
        LeanSymbol(symbol: "≥", shortcut: "\\ge", name: "Greater Than or Equal", nameZh: "大于等于", category: .logic),

        // Proof
        LeanSymbol(symbol: "←", shortcut: "\\l", name: "Reverse Rewrite", nameZh: "反向重写", category: .proof),
        LeanSymbol(symbol: "⊢", shortcut: "\\vdash", name: "Turnstile / Goal", nameZh: "待证目标", category: .proof),
        LeanSymbol(symbol: ":=", shortcut: ":=", name: "Definition", nameZh: "定义赋值", category: .proof),
        LeanSymbol(symbol: "⟨", shortcut: "\\<", name: "Left Angle Bracket", nameZh: "左尖括号", category: .proof),
        LeanSymbol(symbol: "⟩", shortcut: "\\>", name: "Right Angle Bracket", nameZh: "右尖括号", category: .proof),
        LeanSymbol(symbol: "⟨, ⟩", shortcut: "\\<\\>", name: "Anonymous Constructor", nameZh: "匿名构造子", category: .proof),
        LeanSymbol(symbol: "·", shortcut: "\\.", name: "Focus Subgoal", nameZh: "聚焦子目标", category: .proof),
        LeanSymbol(symbol: "=>", shortcut: "=>", name: "Match / Lambda Arrow", nameZh: "分支匹配", category: .proof),

        // Quantifiers & Sets
        LeanSymbol(symbol: "∀", shortcut: "\\forall", name: "For All", nameZh: "全称量词", category: .quantifiers),
        LeanSymbol(symbol: "∃", shortcut: "\\exists", name: "There Exists", nameZh: "存在量词", category: .quantifiers),
        LeanSymbol(symbol: "∈", shortcut: "\\in", name: "Element Of", nameZh: "属于", category: .quantifiers),
        LeanSymbol(symbol: "⊆", shortcut: "\\sub", name: "Subset", nameZh: "子集", category: .quantifiers),
        LeanSymbol(symbol: "∪", shortcut: "\\cup", name: "Union", nameZh: "并集", category: .quantifiers),
        LeanSymbol(symbol: "∩", shortcut: "\\cap", name: "Intersection", nameZh: "交集", category: .quantifiers),

        // Types & Numbers
        LeanSymbol(symbol: "λ", shortcut: "\\fun", name: "Lambda", nameZh: "匿名函数", category: .types),
        LeanSymbol(symbol: "ℕ", shortcut: "\\N", name: "Natural Numbers", nameZh: "自然数", category: .types),
        LeanSymbol(symbol: "ℤ", shortcut: "\\Z", name: "Integers", nameZh: "整数", category: .types),
        LeanSymbol(symbol: "ℝ", shortcut: "\\R", name: "Real Numbers", nameZh: "实数", category: .types),
        LeanSymbol(symbol: "α", shortcut: "\\a", name: "Type Variable α", nameZh: "类型变量 α", category: .types),
        LeanSymbol(symbol: "β", shortcut: "\\b", name: "Type Variable β", nameZh: "类型变量 β", category: .types),
        LeanSymbol(symbol: "×", shortcut: "\\times", name: "Product Type", nameZh: "积类型", category: .types)
    ]

    public static func symbols(for category: SymbolCategory) -> [LeanSymbol] {
        all.filter { $0.category == category }
    }
}
