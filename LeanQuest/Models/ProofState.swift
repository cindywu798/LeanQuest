import Foundation

// MARK: - 实时证明推演结果模型

public enum DiagnosticSeverity: String, Codable, Sendable {
    case info
    case warning
    case error
    case success
}

public struct ProofDiagnostic: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let lineNumber: Int
    public let severity: DiagnosticSeverity
    public let message: String
    public let suggestion: String?

    public init(
        id: String = UUID().uuidString,
        lineNumber: Int,
        severity: DiagnosticSeverity,
        message: String,
        suggestion: String? = nil
    ) {
        self.id = id
        self.lineNumber = lineNumber
        self.severity = severity
        self.message = message
        self.suggestion = suggestion
    }
}

/// 每一行 Tactic 执行后的快照，支持光标定位到任意行查看 Infoview
public struct ProofLineSnapshot: Identifiable, Hashable, Sendable {
    public let id: Int                 // 1-indexed 行号
    public let rawLine: String
    public let tacticName: String?
    public let goalsAfter: [ProofGoal]
    public let summary: String
    public let diagnostic: ProofDiagnostic?

    public init(
        id: Int,
        rawLine: String,
        tacticName: String?,
        goalsAfter: [ProofGoal],
        summary: String,
        diagnostic: ProofDiagnostic? = nil
    ) {
        self.id = id
        self.rawLine = rawLine
        self.tacticName = tacticName
        self.goalsAfter = goalsAfter
        self.summary = summary
        self.diagnostic = diagnostic
    }
}

/// 整份证明脚本的实时推演状态
public struct ProofEvaluationResult: Hashable, Sendable {
    public let initialGoals: [ProofGoal]
    public let snapshots: [ProofLineSnapshot]
    public let finalGoals: [ProofGoal]
    public let diagnostics: [ProofDiagnostic]
    public let usedSorry: Bool
    public let isComplete: Bool

    public init(
        initialGoals: [ProofGoal],
        snapshots: [ProofLineSnapshot],
        finalGoals: [ProofGoal],
        diagnostics: [ProofDiagnostic],
        usedSorry: Bool,
        isComplete: Bool
    ) {
        self.initialGoals = initialGoals
        self.snapshots = snapshots
        self.finalGoals = finalGoals
        self.diagnostics = diagnostics
        self.usedSorry = usedSorry
        self.isComplete = isComplete
    }

    /// 返回用户光标所在行对应的 Infoview Goals
    public func goals(atLine lineNumber: Int) -> [ProofGoal] {
        guard lineNumber > 0 else { return initialGoals }
        if let exact = snapshots.last(where: { $0.id <= lineNumber }) {
            return exact.goalsAfter
        }
        return initialGoals
    }

    public var hasErrors: Bool {
        diagnostics.contains { $0.severity == .error }
    }
}
