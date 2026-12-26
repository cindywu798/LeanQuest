import Foundation
import Observation

// MARK: - Interactive Lesson Session ViewModel

@MainActor
@Observable
public final class LessonSessionViewModel {

    public let lesson: Lesson
    private let engine = LeanProofEngine()
    public var language: AppLanguage {
        didSet {
            if oldValue != language {
                // 切换语言只是重新渲染诊断信息，不应被视为“刚刚完成”
                evaluateProof(announce: false)
            }
        }
    }

    // Concepts vs Practice phase
    public var activePhase: LessonPhase = .practice

    // Quiz state
    public var currentQuizIndex: Int = 0
    public var selectedQuizOption: Int?
    public var quizSubmitted: Bool = false
    public var quizCorrectCount: Int = 0

    // Code completion state
    public var completionInput: String = ""
    public var completionFeedback: String?
    public var completionPassed: Bool = false

    // Proof workbench state
    public var script: String = ""
    public var evaluation: ProofEvaluationResult?
    public var inspectedLine: Int?              // Tap a step line to inspect historical goals; nil = latest
    public var revealedHintCount: Int = 0
    public var autoConvertUnicode: Bool = true
    public var showCompletionBanner: Bool = false
    public var didRecordCompletionThisSession: Bool = false
    /// 上一次推演是否已完成；只有“未完成 → 完成”的跃迁才会弹出庆祝横幅并记录 XP，
    /// 避免重新打开已完成课程时（恢复草稿）被重复发放 XP。
    @ObservationIgnored private var wasComplete: Bool = false

    public enum LessonPhase: String, CaseIterable {
        case concepts = "concepts"
        case practice = "practice"

        public func localizedTitle(_ lang: AppLanguage) -> String {
            switch self {
            case .concepts: return lang.t("Concepts", "概念讲解")
            case .practice: return lang.t("Practice", "互动实战")
            }
        }
    }

    public init(lesson: Lesson, savedDraft: String? = nil, language: AppLanguage = .english) {
        self.lesson = lesson
        self.language = language
        if let savedDraft, !savedDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            self.script = savedDraft
            self.activePhase = .practice
        } else {
            self.activePhase = lesson.concepts.isEmpty ? .practice : .concepts
            if case .proof(let challenge) = lesson.exercise {
                self.script = challenge.starterScript
            }
        }
        evaluateProof(announce: false)
    }

    // MARK: - Proof Workbench Actions

    public var proofChallenge: ProofChallenge? {
        if case .proof(let challenge) = lesson.exercise {
            return challenge
        }
        return nil
    }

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

    /// 恢复已保存的草稿（例如重新进入课程时）。会刷新 Infoview，但不会触发完成横幅 / XP 发放。
    public func restoreDraft(_ draft: String) {
        script = draft
        inspectedLine = nil
        evaluateProof(announce: false)
    }

    /// - Parameter announce: 为 `true` 时，若证明由未完成变为完成，则弹出完成横幅（进而记录完成与 XP）。
    public func evaluateProof(announce: Bool = true) {
        guard let challenge = proofChallenge else { return }
        let result = engine.evaluate(script: script, initialGoal: challenge.initialGoal, language: language)
        evaluation = result
        let becameComplete = result.isComplete && !wasComplete
        wasComplete = result.isComplete
        if !result.isComplete {
            showCompletionBanner = false
        } else if becameComplete && announce {
            showCompletionBanner = true
        }
    }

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

    // MARK: - Quiz Actions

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

    // MARK: - Code Completion Actions

    public func checkCodeCompletion() -> Bool {
        guard case .codeCompletion(let ex) = lesson.exercise else { return false }
        let normalizedInput = LeanExpressionParser.canonical(completionInput)
        let accepted = ex.acceptedAnswers.map { LeanExpressionParser.canonical($0) }
        if accepted.contains(normalizedInput) {
            completionPassed = true
            completionFeedback = language.t(
                "Compiled! #eval double 21 => \(ex.sampleOutput)",
                "编译通过！#eval double 21 => \(ex.sampleOutput)"
            )
            showCompletionBanner = true
            return true
        } else {
            completionPassed = false
            completionFeedback = language.t(
                "Not quite right — check how your expression uses parameter `n`.",
                "结果不太对哦，请检查函数参数 `n` 的运算表达式。"
            )
            return false
        }
    }

    // MARK: - Inline Backslash Unicode Conversion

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
