import Foundation
import Observation

// MARK: - 单个关卡的交互式会话管理器

@MainActor
@Observable
public final class LessonSessionViewModel {

    public let lesson: Lesson
    private let engine = LeanProofEngine()

    // 概念阅读阶段 vs 实战阶段
    public var activePhase: LessonPhase = .practice

    // 测验状态
    public var currentQuizIndex: Int = 0
    public var selectedQuizOption: Int?
    public var quizSubmitted: Bool = false
    public var quizCorrectCount: Int = 0

    // 代码补全状态
    public var completionInput: String = ""
    public var completionFeedback: String?
    public var completionPassed: Bool = false

    // 证明工作台状态
    public var script: String = ""
    public var evaluation: ProofEvaluationResult?
    public var inspectedLine: Int?              // 点击某行查看该步 Infoview 状态；nil 表示查看末尾状态
    public var revealedHintCount: Int = 0
    public var autoConvertUnicode: Bool = true
    public var showCompletionBanner: Bool = false
    public var didRecordCompletionThisSession: Bool = false

    public enum LessonPhase: String, CaseIterable {
        case concepts = "概念讲解"
        case practice = "互动实战"
    }

    public init(lesson: Lesson, savedDraft: String? = nil) {
        self.lesson = lesson
        // 新关卡默认先展示概念卡片；若已有草稿则直接进入实战
        if let savedDraft, !savedDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            self.script = savedDraft
            self.activePhase = .practice
        } else {
            self.activePhase = lesson.concepts.isEmpty ? .practice : .concepts
            if case .proof(let challenge) = lesson.exercise {
                self.script = challenge.starterScript
            }
        }
        evaluateProof()
    }

    // MARK: - 证明工作台操作

    public var proofChallenge: ProofChallenge? {
        if case .proof(let challenge) = lesson.exercise {
            return challenge
        }
        return nil
    }

    /// 当前 Infoview 应该展示的待证目标列表
    public var displayedGoals: [ProofGoal] {
        guard let evaluation else {
            return proofChallenge.map { [$0.initialGoal] } ?? []
        }
        if let inspectedLine {
            return evaluation.goals(atLine: inspectedLine)
        }
        return evaluation.finalGoals
    }

    public var isInspectingHistory: Bool {
        inspectedLine != nil
    }

    public func updateScript(_ newValue: String) {
        let processed = autoConvertUnicode ? convertInlineBackslashShortcuts(newValue) : newValue
        script = processed
        inspectedLine = nil
        evaluateProof()
    }

    public func evaluateProof() {
        guard let challenge = proofChallenge else { return }
        let result = engine.evaluate(script: script, initialGoal: challenge.initialGoal)
        evaluation = result
        if result.isComplete {
            showCompletionBanner = true
        } else {
            showCompletionBanner = false
        }
    }

    /// 通过点击 Tactic 拼装卡片直接追加一行策略
    public func appendTacticLine(_ line: String) {
        let trimmed = script.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            script = line
        } else {
            script = trimmed + "\n" + line
        }
        inspectedLine = nil
        evaluateProof()
    }

    /// 通过苹果移动端符号键盘栏插入数学符号
    public func insertSymbol(_ symbol: String) {
        if case .codeCompletion = lesson.exercise {
            completionInput += symbol
            return
        }
        script += symbol
        inspectedLine = nil
        evaluateProof()
    }

    public func undoLastLine() {
        var lines = script.components(separatedBy: .newlines)
        while let last = lines.last, last.trimmingCharacters(in: .whitespaces).isEmpty {
            lines.removeLast()
        }
        if !lines.isEmpty {
            lines.removeLast()
        }
        script = lines.joined(separator: "\n")
        inspectedLine = nil
        evaluateProof()
    }

    public func resetScript() {
        script = proofChallenge?.starterScript ?? ""
        inspectedLine = nil
        showCompletionBanner = false
        evaluateProof()
    }

    public func revealNextHint() {
        let maxHints: Int
        switch lesson.exercise {
        case .proof(let c): maxHints = c.hints.count
        case .codeCompletion(let c): maxHints = c.hints.count
        case .quiz: maxHints = 0
        }
        if revealedHintCount < maxHints {
            revealedHintCount += 1
        }
    }

    public func applyReferenceSolution() {
        guard let challenge = proofChallenge else { return }
        script = challenge.referenceSolution.joined(separator: "\n")
        inspectedLine = nil
        evaluateProof()
    }

    // MARK: - 概念测验操作

    public func submitQuizAnswer() -> Bool {
        guard case .quiz(let quiz) = lesson.exercise,
              currentQuizIndex < quiz.questions.count,
              let selected = selectedQuizOption else { return false }
        quizSubmitted = true
        let isCorrect = selected == quiz.questions[currentQuizIndex].correctIndex
        if isCorrect {
            quizCorrectCount += 1
        }
        return isCorrect
    }

    public func advanceQuiz() -> Bool {
        guard case .quiz(let quiz) = lesson.exercise else { return false }
        if currentQuizIndex + 1 < quiz.questions.count {
            currentQuizIndex += 1
            selectedQuizOption = nil
            quizSubmitted = false
            return false
        } else {
            showCompletionBanner = true
            return true
        }
    }

    // MARK: - 代码补全操作

    public func checkCodeCompletion() -> Bool {
        guard case .codeCompletion(let ex) = lesson.exercise else { return false }
        let normalizedInput = LeanExpressionParser.canonical(completionInput)
        let accepted = ex.acceptedAnswers.map { LeanExpressionParser.canonical($0) }
        if accepted.contains(normalizedInput) {
            completionPassed = true
            completionFeedback = "编译通过！#eval double 21 => \(ex.sampleOutput)"
            showCompletionBanner = true
            return true
        } else {
            completionPassed = false
            completionFeedback = "结果不太对哦，请检查函数参数 `n` 的运算表达式。"
            return false
        }
    }

    // MARK: - 反斜杠即时符号替换（类似 Lean 4 VS Code 输入体验）

    private func convertInlineBackslashShortcuts(_ text: String) -> String {
        let pairs: [(String, String)] = [
            ("\\to ", "→ "),
            ("\\iff ", "↔ "),
            ("\\and ", "∧ "),
            ("\\or ", "∨ "),
            ("\\not ", "¬ "),
            ("\\forall ", "∀ "),
            ("\\exists ", "∃ "),
            ("\\l ", "← "),
            ("\\N ", "ℕ "),
            ("\\Z ", "ℤ "),
            ("\\R ", "ℝ "),
            ("\\fun ", "λ "),
            ("\\<", "⟨"),
            ("\\>", "⟩"),
            ("\\le ", "≤ "),
            ("\\ge ", "≥ "),
            ("\\ne ", "≠ ")
        ]
        var result = text
        for (shortcut, unicode) in pairs {
            result = result.replacingOccurrences(of: shortcut, with: unicode)
        }
        return result
    }
}
