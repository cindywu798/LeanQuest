import Foundation

// MARK: - Lean 4 交互式 Tactic 证明状态机引擎

/// 在本地（iOS / iPadOS / macOS 离线环境）实时推演 Lean 4 Tactic 证明，
/// 逐行计算 Infoview Goals 与中文诊断信息，让移动端学习无需配置外部编译器即可获得即时反馈。
public final class LeanProofEngine: Sendable {

    private let lang: AppLanguage

    public init(language: AppLanguage = .english) {
        self.lang = language
    }

    @inline(__always)
    private func t(_ en: String, _ zh: String) -> String {
        lang.t(en, zh)
    }

    /// Evaluate a full proof script, returning per-line snapshots, final goals, and localized diagnostics
    public func evaluate(script: String, initialGoal: ProofGoal, language: AppLanguage? = nil) -> ProofEvaluationResult {
        if let language, language != self.lang {
            return LeanProofEngine(language: language).evaluate(script: script, initialGoal: initialGoal)
        }
        var goals: [ProofGoal] = [initialGoal]
        var snapshots: [ProofLineSnapshot] = []
        var diagnostics: [ProofDiagnostic] = []
        var usedSorry = false

        let rawLines = script.components(separatedBy: .newlines)

        for (index, rawLine) in rawLines.enumerated() {
            let lineNumber = index + 1
            let cleaned = stripComment(rawLine).trimmingCharacters(in: .whitespaces)

            // 空行或纯注释行，保持状态不变
            if cleaned.isEmpty {
                snapshots.append(
                    ProofLineSnapshot(
                        id: lineNumber,
                        rawLine: rawLine,
                        tacticName: nil,
                        goalsAfter: goals,
                        summary: t("Comment or blank line", "注释或空行")
                    )
                )
                continue
            }

            // 兼容分支标记行（例如 `· rfl` 或 `| zero => rfl` 或 `case zero =>`）
            let normalizedCommand = preprocessBranchPrefix(cleaned)
            if normalizedCommand.isEmpty {
                snapshots.append(
                    ProofLineSnapshot(
                        id: lineNumber,
                        rawLine: rawLine,
                        tacticName: "case",
                        goalsAfter: goals,
                        summary: t("Focus active subgoal", "聚焦当前子目标")
                    )
                )
                continue
            }

            // 若目标已全部完成，但仍有额外 tactic
            if goals.isEmpty {
                let diag = ProofDiagnostic(
                    lineNumber: lineNumber,
                    severity: .warning,
                    message: t("All goals were already solved before this line; extra tactic `\(normalizedCommand)` is unnecessary.", "所有目标在此行之前已经证毕，多余策略 `\(normalizedCommand)` 无需执行。"),
                    suggestion: t("You can remove the extra tactic line.", "可以删除多余的策略行。")
                )
                diagnostics.append(diag)
                snapshots.append(
                    ProofLineSnapshot(
                        id: lineNumber,
                        rawLine: rawLine,
                        tacticName: firstWord(normalizedCommand),
                        goalsAfter: goals,
                        summary: t("All goals already solved", "目标已全部完成"),
                        diagnostic: diag
                    )
                )
                continue
            }

            // 支持分号串联同一行的多个策略，如 `intro h; exact h`
            let subCommands = normalizedCommand
                .split(separator: ";")
                .map { String($0).trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }

            var lineDiag: ProofDiagnostic?
            var lineSummary = ""

            for cmd in subCommands {
                guard !goals.isEmpty else { break }
                let stepOutcome = applyTactic(cmd, to: goals, lineNumber: lineNumber)
                goals = stepOutcome.goals
                lineSummary = stepOutcome.summary
                if stepOutcome.usedSorry { usedSorry = true }
                if let diag = stepOutcome.diagnostic {
                    diagnostics.append(diag)
                    lineDiag = diag
                    if diag.severity == .error {
                        break
                    }
                }
            }

            snapshots.append(
                ProofLineSnapshot(
                    id: lineNumber,
                    rawLine: rawLine,
                    tacticName: firstWord(normalizedCommand),
                    goalsAfter: goals,
                    summary: lineSummary,
                    diagnostic: lineDiag
                )
            )

            // 遇到语法/策略错误时停止后续行的误报，定位清晰
            if lineDiag?.severity == .error {
                break
            }
        }

        let isComplete = goals.isEmpty && !usedSorry && !diagnostics.contains { $0.severity == .error }

        return ProofEvaluationResult(
            initialGoals: [initialGoal],
            snapshots: snapshots,
            finalGoals: goals,
            diagnostics: diagnostics,
            usedSorry: usedSorry,
            isComplete: isComplete
        )
    }

    // MARK: - 单个 Tactic 执行调度

    private struct StepOutcome {
        let goals: [ProofGoal]
        let summary: String
        let diagnostic: ProofDiagnostic?
        let usedSorry: Bool

        init(goals: [ProofGoal], summary: String, diagnostic: ProofDiagnostic? = nil, usedSorry: Bool = false) {
            self.goals = goals
            self.summary = summary
            self.diagnostic = diagnostic
            self.usedSorry = usedSorry
        }
    }

    private func applyTactic(_ rawCommand: String, to goals: [ProofGoal], lineNumber: Int) -> StepOutcome {
        let cmd = LeanExpressionParser.normalizeUnicode(rawCommand)
        let tactic = firstWord(cmd)
        let args = String(cmd.dropFirst(tactic.count)).trimmingCharacters(in: .whitespaces)

        let active = clearNewFlags(goals[0])
        let remaining = Array(goals.dropFirst())

        switch tactic {
        case "rfl":
            return handleRfl(active: active, remaining: remaining, lineNumber: lineNumber)
        case "intro", "intros":
            return handleIntro(args: args, active: active, remaining: remaining, lineNumber: lineNumber)
        case "exact":
            return handleExact(args: args, active: active, remaining: remaining, lineNumber: lineNumber)
        case "assumption":
            return handleAssumption(active: active, remaining: remaining, lineNumber: lineNumber)
        case "apply":
            return handleApply(args: args, active: active, remaining: remaining, lineNumber: lineNumber)
        case "constructor":
            return handleConstructor(active: active, remaining: remaining, lineNumber: lineNumber)
        case "left":
            return handleOrBranch(chooseLeft: true, active: active, remaining: remaining, lineNumber: lineNumber)
        case "right":
            return handleOrBranch(chooseLeft: false, active: active, remaining: remaining, lineNumber: lineNumber)
        case "cases":
            return handleCases(args: args, active: active, remaining: remaining, lineNumber: lineNumber)
        case "rcases":
            return handleRCases(args: args, active: active, remaining: remaining, lineNumber: lineNumber)
        case "obtain":
            return handleObtain(args: args, active: active, remaining: remaining, lineNumber: lineNumber)
        case "exists", "use":
            return handleExists(args: args, active: active, remaining: remaining, lineNumber: lineNumber)
        case "rw", "rewrite":
            return handleRewrite(args: args, active: active, remaining: remaining, lineNumber: lineNumber)
        case "induction":
            return handleInduction(args: args, active: active, remaining: remaining, lineNumber: lineNumber)
        case "have":
            return handleHave(args: args, active: active, remaining: remaining, lineNumber: lineNumber)
        case "exfalso":
            let updated = ProofGoal(caseTag: active.caseTag, hypotheses: active.hypotheses, target: "False")
            return StepOutcome(goals: [updated] + remaining, summary: t("Switched goal to contradiction ⊢ False", "已切换目标为导出矛盾 ⊢ False"))
        case "contradiction":
            return handleContradiction(active: active, remaining: remaining, lineNumber: lineNumber)
        case "simp":
            return handleSimp(args: args, active: active, remaining: remaining, lineNumber: lineNumber)
        case "ring":
            return handleRing(active: active, remaining: remaining, lineNumber: lineNumber)
        case "omega":
            return handleOmega(active: active, remaining: remaining, lineNumber: lineNumber)
        case "trivial":
            if LeanExpressionParser.canonical(active.target) == "True" {
                return StepOutcome(goals: remaining, summary: t("True holds trivially — goal closed", "True 恒成立，关闭当前目标"))
            }
            return handleRfl(active: active, remaining: remaining, lineNumber: lineNumber)
        case "sorry":
            let warn = ProofDiagnostic(
                lineNumber: lineNumber,
                severity: .warning,
                message: t("Used `sorry` to temporarily skip a goal; replace it with a real proof to complete the lesson.", "使用了 sorry 临时跳过当前目标，完整通关需要补全证明。"),
                suggestion: t("Tap Hints to see the recommended tactic.", "可点击提示查看正确策略。")
            )
            return StepOutcome(goals: remaining, summary: t("Temporarily skipped goal (sorry)", "临时跳过当前目标 (sorry)"), diagnostic: warn, usedSorry: true)
        default:
            return StepOutcome(
                goals: goals,
                summary: t("Unknown tactic `\(tactic)`", "未知策略 `\(tactic)`"),
                diagnostic: ProofDiagnostic(
                    lineNumber: lineNumber,
                    severity: .error,
                    message: t("Unrecognized tactic `\(tactic)`.", "未识别的策略 `\(tactic)`。"),
                    suggestion: t("Common tactics: intro, exact, apply, rfl, constructor, cases, rcases, rw, induction, simp, ring, omega.", "常用策略：intro、exact、apply、rfl、constructor、cases、rcases、rw、induction、simp、ring、omega。")
                )
            )
        }
    }

    // MARK: - 各策略语义实现

    private func handleRfl(active: ProofGoal, remaining: [ProofGoal], lineNumber: Int) -> StepOutcome {
        if let (lhs, rhs) = LeanExpressionParser.splitTopLevel(active.target, by: "=") {
            if LeanExpressionParser.isDefinitionallyEqual(lhs, rhs) {
                return StepOutcome(goals: remaining, summary: t("Both sides are definitionally equal — closed by rfl ✓", "两边定义相等，rfl 关闭目标 ✓"))
            }
            // 专门对初学者最经典的 `0 + n = n` 给出精准教学提示！
            if LeanExpressionParser.canonical(lhs).hasPrefix("0 + ") {
                return StepOutcome(
                    goals: [active] + remaining,
                    summary: t("rfl failed", "rfl 失败"),
                    diagnostic: ProofDiagnostic(
                        lineNumber: lineNumber,
                        severity: .error,
                        message: t("rfl cannot prove `\(active.target)`: in Lean 4, Nat.add recurses on the right argument, so n + 0 = n holds by definition while 0 + n = n does not.", "rfl 无法证明 `\(active.target)`：在 Lean 4 中 Nat.add 按右参数递归，因此 n + 0 = n 是定义相等，但 0 + n = n 不是。"),
                        suggestion: t("Try using `induction n` to prove it by mathematical induction!", "请尝试使用 `induction n` 对自然数进行数学归纳！")
                    )
                )
            }
            return StepOutcome(
                goals: [active] + remaining,
                summary: t("rfl failed", "rfl 失败"),
                diagnostic: ProofDiagnostic(
                    lineNumber: lineNumber,
                    severity: .error,
                    message: t("`\(lhs)` and `\(rhs)` are not definitionally equal, so rfl cannot close this goal directly.", "等式两边 `\(lhs)` 与 `\(rhs)` 并非定义相等，rfl 无法直接关闭目标。"),
                    suggestion: t("Try rewriting with `rw [...]` first, or use `ring`, `simp`, or `induction`.", "先用 rw [...] 改写等式，或使用 ring / simp / induction。")
                )
            )
        }
        if let (lhs, rhs) = LeanExpressionParser.splitTopLevel(active.target, by: "↔"),
           LeanExpressionParser.semanticallyEqual(lhs, rhs) {
            return StepOutcome(goals: remaining, summary: t("Both sides of ↔ are identical — closed by rfl ✓", "等价式两边相同，rfl 关闭目标 ✓"))
        }
        return StepOutcome(
            goals: [active] + remaining,
            summary: t("rfl failed", "rfl 失败"),
            diagnostic: ProofDiagnostic(
                lineNumber: lineNumber,
                severity: .error,
                message: t("Current goal `\(active.target)` is neither an equality nor an equivalence, so rfl does not apply.", "当前目标 `\(active.target)` 不是等式或等价式，不能使用 rfl。"),
                suggestion: t("Try `exact` if a matching hypothesis exists, or `intro` for implications.", "若目标已有对应假设，请尝试 `exact` 或 `intro`。")
            )
        )
    }

    private func handleIntro(args: String, active: ProofGoal, remaining: [ProofGoal], lineNumber: Int) -> StepOutcome {
        let names = args.isEmpty
            ? ["h"]
            : args.split(separator: " ").map(String.init).filter { !$0.isEmpty }

        var currentHypotheses = active.hypotheses
        var currentTarget = active.target
        var introduced: [String] = []

        for requestedName in names {
            let cleanName = requestedName == "_" ? freshName("h", in: currentHypotheses) : requestedName

            if let (lhs, rhs) = LeanExpressionParser.splitTopLevel(currentTarget, by: "→") {
                currentHypotheses.append(Hypothesis(name: cleanName, type: lhs, isNew: true))
                currentTarget = rhs
                introduced.append("\(cleanName) : \(lhs)")
            } else if let forallParts = LeanExpressionParser.parseForall(currentTarget) {
                let varName = args.isEmpty ? forallParts.binder : cleanName
                let varType = forallParts.binderType ?? inferBinderType(for: forallParts.binder, in: currentHypotheses)
                currentHypotheses.append(Hypothesis(name: varName, type: varType, isNew: true))
                let updatedBody = varName == forallParts.binder
                    ? forallParts.body
                    : LeanExpressionParser.replaceWholeWord(in: forallParts.body, word: forallParts.binder, with: varName)
                currentTarget = updatedBody
                introduced.append("\(varName) : \(varType)")
            } else if let negated = LeanExpressionParser.parseNegation(currentTarget) {
                // 在 Lean 4 中 ¬ P 定义为 P → False
                currentHypotheses.append(Hypothesis(name: cleanName, type: negated, isNew: true))
                currentTarget = "False"
                introduced.append("\(cleanName) : \(negated)")
            } else {
                return StepOutcome(
                    goals: [active] + remaining,
                    summary: t("intro failed", "intro 失败"),
                    diagnostic: ProofDiagnostic(
                        lineNumber: lineNumber,
                        severity: .error,
                        message: t("Current goal `\(currentTarget)` is not an implication (→), negation (¬), or ∀, so `intro \(requestedName)` cannot proceed.", "当前目标 `\(currentTarget)` 不是蕴含 (→)、否定 (¬) 或全称量词 (∀)，无法继续 intro `\(requestedName)`。"),
                        suggestion: t("Inspect the ⊢ target structure in Infoview and pick a matching tactic.", "观察 Infoview 中的 ⊢ 目标结构，再选择合适的策略。")
                    )
                )
            }
        }

        let updatedGoal = ProofGoal(caseTag: active.caseTag, hypotheses: currentHypotheses, target: currentTarget)
        return StepOutcome(
            goals: [updatedGoal] + remaining,
            summary: t("Introduced: \(introduced.joined(separator: ", "))", "引入假设：\(introduced.joined(separator: ", "))")
        )
    }

    private func handleExact(args: String, active: ProofGoal, remaining: [ProofGoal], lineNumber: Int) -> StepOutcome {
        let term = LeanExpressionParser.stripOuterParens(args)
        guard !term.isEmpty else {
            return StepOutcome(
                goals: [active] + remaining,
                summary: t("Missing argument", "缺少参数"),
                diagnostic: ProofDiagnostic(
                    lineNumber: lineNumber,
                    severity: .error,
                    message: t("`exact` requires a proof term, e.g. `exact hp`.", "exact 后需要提供证明项，例如 `exact hp`。"),
                    suggestion: t("Check which hypothesis in Infoview has the exact same type as ⊢.", "查看 Infoview 上下文中有哪条假设的类型与 ⊢ 完全一致。")
                )
            )
        }

        if term == "rfl" {
            return handleRfl(active: active, remaining: remaining, lineNumber: lineNumber)
        }

        // 1. 直接匹配上下文中的某条假设
        if let matched = active.hypotheses.first(where: { $0.name == term }) {
            if LeanExpressionParser.semanticallyEqual(matched.type, active.target) {
                return StepOutcome(goals: remaining, summary: t("Closed goal with exact hypothesis `\(term)` ✓", "使用假设 `\(term)` 精确关闭目标 ✓"))
            }
            return StepOutcome(
                goals: [active] + remaining,
                summary: t("Type mismatch", "类型不匹配"),
                diagnostic: ProofDiagnostic(
                    lineNumber: lineNumber,
                    severity: .error,
                    message: t("Hypothesis `\(term)` has type `\(matched.type)`, which does not match goal `\(active.target)`.", "假设 `\(term)` 的类型是 `\(matched.type)`，但当前目标是 `\(active.target)`。"),
                    suggestion: t("Check the required goal type, or transform the goal with `apply` / `constructor` first.", "检查目标所需的命题类型，或先用 apply / constructor 转换目标。")
                )
            )
        }

        // 2. 支持匿名构造子 ⟨a, b⟩（用于 ∧ 或 ∃）
        if term.hasPrefix("⟨") && term.hasSuffix("⟩") {
            let inner = String(term.dropFirst().dropLast())
            if let (leftTerm, rightTerm) = LeanExpressionParser.splitTopLevel(inner, by: ",") {
                if let (goalL, goalR) = LeanExpressionParser.splitTopLevel(active.target, by: "∧") {
                    let okL = termHasType(leftTerm, expected: goalL, hypotheses: active.hypotheses)
                    let okR = termHasType(rightTerm, expected: goalR, hypotheses: active.hypotheses)
                    if okL && okR {
                        return StepOutcome(goals: remaining, summary: t("Closed conjunction goal with constructor `\(term)` ✓", "用构造子 `\(term)` 关闭合取目标 ✓"))
                    }
                }
                if let exists = LeanExpressionParser.parseExists(active.target) {
                    let instantiated = LeanExpressionParser.replaceWholeWord(
                        in: exists.body,
                        word: exists.binder,
                        with: leftTerm
                    )
                    if rightTerm == "rfl",
                       let (el, er) = LeanExpressionParser.splitTopLevel(instantiated, by: "="),
                       LeanExpressionParser.isDefinitionallyEqual(el, er) {
                        return StepOutcome(goals: remaining, summary: t("Supplied witness `\(leftTerm)` and closed by rfl ✓", "提供见证者 `\(leftTerm)` 并以 rfl 证毕 ✓"))
                    }
                    if termHasType(rightTerm, expected: instantiated, hypotheses: active.hypotheses) {
                        return StepOutcome(goals: remaining, summary: t("Closed existential goal with `\(term)` ✓", "用存在构造子 `\(term)` 关闭目标 ✓"))
                    }
                }
            }
        }

        // 3. 支持 Or.inl h / Or.inr h
        if term.hasPrefix("Or.inl "),
           let (goalL, _) = LeanExpressionParser.splitTopLevel(active.target, by: "∨") {
            let sub = String(term.dropFirst("Or.inl ".count)).trimmingCharacters(in: .whitespaces)
            if termHasType(sub, expected: goalL, hypotheses: active.hypotheses) {
                return StepOutcome(goals: remaining, summary: t("Closed disjunction goal with `\(term)` ✓", "用 `\(term)` 关闭析取目标 ✓"))
            }
        }
        if term.hasPrefix("Or.inr "),
           let (_, goalR) = LeanExpressionParser.splitTopLevel(active.target, by: "∨") {
            let sub = String(term.dropFirst("Or.inr ".count)).trimmingCharacters(in: .whitespaces)
            if termHasType(sub, expected: goalR, hypotheses: active.hypotheses) {
                return StepOutcome(goals: remaining, summary: t("Closed disjunction goal with `\(term)` ✓", "用 `\(term)` 关闭析取目标 ✓"))
            }
        }

        // 4. 支持函数/蕴含应用，如 `h hp`、`hp x`、`h x (hp x)`、`hnp hp`
        if termHasType(term, expected: active.target, hypotheses: active.hypotheses) {
            return StepOutcome(goals: remaining, summary: t("Proof term `\(term)` matches goal `\(active.target)` ✓", "证明项 `\(term)` 匹配目标 `\(active.target)` ✓"))
        }

        return StepOutcome(
            goals: [active] + remaining,
            summary: t("exact failed", "exact 失败"),
            diagnostic: ProofDiagnostic(
                lineNumber: lineNumber,
                severity: .error,
                message: t("Could not verify that `\(term)` has goal type `\(active.target)`.", "无法验证证明项 `\(term)` 具有目标类型 `\(active.target)`。"),
                suggestion: t("Confirm the identifier exists in the Infoview context above and matches the target type.", "请确认标识符名称存在于上方 Infoview 假设列表中，且类型完全匹配。")
            )
        )
    }

    private func handleAssumption(active: ProofGoal, remaining: [ProofGoal], lineNumber: Int) -> StepOutcome {
        if let match = active.hypotheses.first(where: { LeanExpressionParser.semanticallyEqual($0.type, active.target) }) {
            return StepOutcome(goals: remaining, summary: t("Matched context hypothesis `\(match.name)` — goal closed ✓", "在上下文中找到假设 `\(match.name)`，自动关闭目标 ✓"))
        }
        return StepOutcome(
            goals: [active] + remaining,
            summary: t("assumption failed", "assumption 失败"),
            diagnostic: ProofDiagnostic(
                lineNumber: lineNumber,
                severity: .error,
                message: t("No hypothesis in context directly matches `\(active.target)`.", "上下文中没有直接匹配 `\(active.target)` 的假设。"),
                suggestion: t("Try simplifying the goal first with `intro`, `apply`, or `cases`.", "可尝试先用 intro / apply / cases 进一步化简。")
            )
        )
    }

    private func handleApply(args: String, active: ProofGoal, remaining: [ProofGoal], lineNumber: Int) -> StepOutcome {
        let name = args.trimmingCharacters(in: .whitespaces)
        guard let hyp = active.hypotheses.first(where: { $0.name == name }) else {
            return StepOutcome(
                goals: [active] + remaining,
                summary: t("Hypothesis not found", "找不到假设"),
                diagnostic: ProofDiagnostic(
                    lineNumber: lineNumber,
                    severity: .error,
                    message: t("No hypothesis named `\(name)` exists in the context.", "上下文中不存在名为 `\(name)` 的假设。"),
                    suggestion: t("Check the available hypothesis names listed at the top of Infoview.", "请查看 Infoview 顶部列出的可用假设名称。")
                )
            )
        }

        // 情况 A: 假设本身类型即目标
        if LeanExpressionParser.semanticallyEqual(hyp.type, active.target) {
            return StepOutcome(goals: remaining, summary: t("Applied `\(name)` — goal closed ✓", "应用 `\(name)` 直接关闭目标 ✓"))
        }

        // 情况 B: 假设是 ¬ P（即 P → False）且目标是 False
        if let inner = LeanExpressionParser.parseNegation(hyp.type),
           LeanExpressionParser.canonical(active.target) == "False" {
            let newGoal = ProofGoal(caseTag: active.caseTag, hypotheses: active.hypotheses, target: inner)
            return StepOutcome(goals: [newGoal] + remaining, summary: t("Applied `\(name) : ¬ \(inner)` — new goal: `\(inner)`", "逆向应用 `\(name) : ¬ \(inner)`，目标变为 `\(inner)`"))
        }

        // 情况 C: 假设是 A → B（支持多级蕴含 A → B → C）
        if let subTargets = backwardApplyChain(hypType: hyp.type, target: active.target) {
            let newGoals = subTargets.map {
                ProofGoal(caseTag: active.caseTag, hypotheses: active.hypotheses, target: $0)
            }
            return StepOutcome(
                goals: newGoals + remaining,
                summary: t("Applied `\(name)` — reduced to `\(subTargets.joined(separator: "`, `"))`", "应用 `\(name)`，将目标归约为 `\(subTargets.joined(separator: "`, `"))`")
            )
        }

        // 情况 D: 假设带全称量词 `∀ x, P x → Q x` 或 `∀ x, P x`
        if let forall = LeanExpressionParser.parseForall(hyp.type) {
            if let instantiatedTargets = matchForallApply(forall: forall, target: active.target, hypotheses: active.hypotheses) {
                let newGoals = instantiatedTargets.map {
                    ProofGoal(caseTag: active.caseTag, hypotheses: active.hypotheses, target: $0)
                }
                if newGoals.isEmpty {
                    return StepOutcome(goals: remaining, summary: t("Instantiated and applied `\(name)` — goal closed ✓", "实例化并应用全称假设 `\(name)` 关闭目标 ✓"))
                }
                return StepOutcome(
                    goals: newGoals + remaining,
                    summary: t("Instantiated `\(name)` — new goal: `\(instantiatedTargets.joined(separator: "`, `"))`", "实例化全称假设 `\(name)`，新目标：`\(instantiatedTargets.joined(separator: "`, `"))`")
                )
            }
        }

        return StepOutcome(
            goals: [active] + remaining,
            summary: t("apply could not unify", "apply 无法统一"),
            diagnostic: ProofDiagnostic(
                lineNumber: lineNumber,
                severity: .error,
                message: t("The conclusion of `\(name) : \(hyp.type)` does not match goal `\(active.target)`.", "假设 `\(name) : \(hyp.type)` 的结论部分与当前目标 `\(active.target)` 不匹配。"),
                suggestion: t("`apply` requires the final conclusion of the hypothesis to match the current ⊢ target.", "apply 要求假设的最终结论与当前 ⊢ 目标一致。")
            )
        )
    }

    private func handleConstructor(active: ProofGoal, remaining: [ProofGoal], lineNumber: Int) -> StepOutcome {
        if let (lhs, rhs) = LeanExpressionParser.splitTopLevel(active.target, by: "∧") {
            let g1 = ProofGoal(caseTag: "case left", hypotheses: active.hypotheses, target: lhs)
            let g2 = ProofGoal(caseTag: "case right", hypotheses: active.hypotheses, target: rhs)
            return StepOutcome(goals: [g1, g2] + remaining, summary: t("Split conjunction into 2 subgoals: `\(lhs)` and `\(rhs)`", "将合取目标拆分为 2 个子目标：`\(lhs)` 与 `\(rhs)`"))
        }
        if let (lhs, rhs) = LeanExpressionParser.splitTopLevel(active.target, by: "↔") {
            let g1 = ProofGoal(caseTag: "case mp", hypotheses: active.hypotheses, target: "\(lhs) → \(rhs)")
            let g2 = ProofGoal(caseTag: "case mpr", hypotheses: active.hypotheses, target: "\(rhs) → \(lhs)")
            return StepOutcome(goals: [g1, g2] + remaining, summary: t("Split ↔ into forward (mp) and reverse (mpr) subgoals", "将双向等价拆分为正向 (mp) 与反向 (mpr) 两个子目标"))
        }
        return StepOutcome(
            goals: [active] + remaining,
            summary: t("constructor not applicable", "constructor 不适用"),
            diagnostic: ProofDiagnostic(
                lineNumber: lineNumber,
                severity: .error,
                message: t("Goal `\(active.target)` is neither a conjunction (∧) nor a biconditional (↔).", "当前目标 `\(active.target)` 不是合取 (∧) 或等价 (↔)，无法使用 constructor。"),
                suggestion: t("Use `left`/`right` for disjunctions (∨), or `intro` for implications (→).", "如果是析取 (∨)，请使用 `left` 或 `right`；如果是蕴含 (→)，请用 `intro`。")
            )
        )
    }

    private func handleOrBranch(chooseLeft: Bool, active: ProofGoal, remaining: [ProofGoal], lineNumber: Int) -> StepOutcome {
        guard let (lhs, rhs) = LeanExpressionParser.splitTopLevel(active.target, by: "∨") else {
            return StepOutcome(
                goals: [active] + remaining,
                summary: t(chooseLeft ? "left not applicable" : "right not applicable", chooseLeft ? "left 不适用" : "right 不适用"),
                diagnostic: ProofDiagnostic(
                    lineNumber: lineNumber,
                    severity: .error,
                    message: t("Current goal `\(active.target)` is not a disjunction (∨).", "当前目标 `\(active.target)` 不是逻辑或 (∨) 命题。"),
                    suggestion: t("`left` / `right` only apply to goals of the form `A ∨ B`.", "left / right 仅用于证明形如 `A ∨ B` 的目标。")
                )
            )
        }
        let chosen = chooseLeft ? lhs : rhs
        let updated = ProofGoal(caseTag: active.caseTag, hypotheses: active.hypotheses, target: chosen)
        return StepOutcome(
            goals: [updated] + remaining,
            summary: t("Chose \(chooseLeft ? "left" : "right") branch: `\(chosen)`", "选择证明\(chooseLeft ? "左" : "右")分支：`\(chosen)`")
        )
    }

    private func handleCases(args: String, active: ProofGoal, remaining: [ProofGoal], lineNumber: Int) -> StepOutcome {
        let hypName = firstWord(args)
        guard let hypIndex = active.hypotheses.firstIndex(where: { $0.name == hypName }) else {
            return StepOutcome(
                goals: [active] + remaining,
                summary: t("Hypothesis not found", "找不到假设"),
                diagnostic: ProofDiagnostic(
                    lineNumber: lineNumber,
                    severity: .error,
                    message: t("Cannot run `cases` on `\(hypName)`: hypothesis not found in context.", "无法对 `\(hypName)` 执行 cases：上下文中不存在该假设。"),
                    suggestion: t("Pass an existing ∧, ∨, ∃, or False hypothesis from context.", "请传入上下文中已有的合取 (∧)、析取 (∨) 或 False 假设名。")
                )
            )
        }
        let hyp = active.hypotheses[hypIndex]
        var baseHyps = active.hypotheses
        baseHyps.remove(at: hypIndex)

        if LeanExpressionParser.canonical(hyp.type) == "False" {
            return StepOutcome(goals: remaining, summary: t("Hypothesis `\(hypName) : False` derives a contradiction — goal closed ✓", "假设 `\(hypName) : False` 导出矛盾，直接关闭目标 ✓"))
        }
        if let (lhs, rhs) = LeanExpressionParser.splitTopLevel(hyp.type, by: "∧") {
            let n1 = freshName("h1", in: baseHyps)
            let n2 = freshName("h2", in: baseHyps + [Hypothesis(name: n1, type: lhs)])
            let hyps = baseHyps + [
                Hypothesis(name: n1, type: lhs, isNew: true),
                Hypothesis(name: n2, type: rhs, isNew: true)
            ]
            return StepOutcome(
                goals: [ProofGoal(caseTag: active.caseTag, hypotheses: hyps, target: active.target)] + remaining,
                summary: t("Split `\(hypName)` into `\(n1) : \(lhs)` and `\(n2) : \(rhs)`", "拆解合取 `\(hypName)` 得到 `\(n1) : \(lhs)` 与 `\(n2) : \(rhs)`")
            )
        }
        if let (lhs, rhs) = LeanExpressionParser.splitTopLevel(hyp.type, by: "∨") {
            let nameL = extractCaseVarName(from: args, branch: "inl") ?? freshName("hp", in: baseHyps)
            let nameR = extractCaseVarName(from: args, branch: "inr") ?? freshName("hq", in: baseHyps)
            let g1 = ProofGoal(
                caseTag: "case inl",
                hypotheses: baseHyps + [Hypothesis(name: nameL, type: lhs, isNew: true)],
                target: active.target
            )
            let g2 = ProofGoal(
                caseTag: "case inr",
                hypotheses: baseHyps + [Hypothesis(name: nameR, type: rhs, isNew: true)],
                target: active.target
            )
            return StepOutcome(
                goals: [g1, g2] + remaining,
                summary: t("Case split on `\(hypName)`: case inl (`\(nameL)`) and case inr (`\(nameR)`)", "按 `\(hypName)` 分情况讨论：产生 case inl (`\(nameL)`) 与 case inr (`\(nameR)`)")
            )
        }
        if let exists = LeanExpressionParser.parseExists(hyp.type) {
            let wName = freshName(exists.binder, in: baseHyps)
            let pName = freshName("hw", in: baseHyps)
            let hyps = baseHyps + [
                Hypothesis(name: wName, type: exists.binderType ?? "ℕ", isNew: true),
                Hypothesis(name: pName, type: exists.body, isNew: true)
            ]
            return StepOutcome(
                goals: [ProofGoal(caseTag: active.caseTag, hypotheses: hyps, target: active.target)] + remaining,
                summary: t("Unpacked existential `\(hypName)` into witness `\(wName)` and proof `\(pName)`", "拆解存在量词 `\(hypName)`，得到见证者 `\(wName)` 与性质 `\(pName)`")
            )
        }
        return StepOutcome(
            goals: [active] + remaining,
            summary: t("cases not applicable", "cases 不适用"),
            diagnostic: ProofDiagnostic(
                lineNumber: lineNumber,
                severity: .error,
                message: t("Hypothesis `\(hypName) : \(hyp.type)` cannot be destructured directly.", "假设 `\(hypName) : \(hyp.type)` 当前不支持直接拆解。"),
                suggestion: t("`cases` is used on `A ∧ B`, `A ∨ B`, `∃ x, P x`, or `False`.", "cases 常用于拆解 `A ∧ B`、`A ∨ B`、`∃ x, P x` 或 `False`。")
            )
        )
    }

    private func handleRCases(args: String, active: ProofGoal, remaining: [ProofGoal], lineNumber: Int) -> StepOutcome {
        // 支持 `rcases h with ⟨hp, hq⟩` 与 `rcases h with hp | hq`
        let parts = args.components(separatedBy: " with ")
        guard parts.count == 2 else {
            return handleCases(args: args, active: active, remaining: remaining, lineNumber: lineNumber)
        }
        let hypName = parts[0].trimmingCharacters(in: .whitespaces)
        let pattern = parts[1].trimmingCharacters(in: .whitespaces)

        guard let hypIndex = active.hypotheses.firstIndex(where: { $0.name == hypName }) else {
            return StepOutcome(
                goals: [active] + remaining,
                summary: t("Hypothesis not found", "找不到假设"),
                diagnostic: ProofDiagnostic(
                    lineNumber: lineNumber,
                    severity: .error,
                    message: t("Hypothesis `\(hypName)` not found in context.", "上下文中找不到假设 `\(hypName)`。"),
                    suggestion: t("Example: `rcases h with ⟨hp, hq⟩` or `rcases h with hp | hq`.", "示例：`rcases h with ⟨hp, hq⟩` 或 `rcases h with hp | hq`。")
                )
            )
        }
        let hyp = active.hypotheses[hypIndex]
        var baseHyps = active.hypotheses
        baseHyps.remove(at: hypIndex)

        if pattern.hasPrefix("⟨") && pattern.hasSuffix("⟩") {
            let inner = String(pattern.dropFirst().dropLast())
            let names = inner.split(separator: ",").map { String($0).trimmingCharacters(in: .whitespaces) }
            if names.count == 2, let (lhs, rhs) = LeanExpressionParser.splitTopLevel(hyp.type, by: "∧") {
                let hyps = baseHyps + [
                    Hypothesis(name: names[0], type: lhs, isNew: true),
                    Hypothesis(name: names[1], type: rhs, isNew: true)
                ]
                return StepOutcome(
                    goals: [ProofGoal(caseTag: active.caseTag, hypotheses: hyps, target: active.target)] + remaining,
                    summary: t("rcases unpacked `\(hypName)` into `\(names[0]) : \(lhs)` and `\(names[1]) : \(rhs)`", "rcases 拆解 `\(hypName)` 为 `\(names[0]) : \(lhs)` 与 `\(names[1]) : \(rhs)`")
                )
            }
            if names.count == 2, let exists = LeanExpressionParser.parseExists(hyp.type) {
                let body = LeanExpressionParser.replaceWholeWord(in: exists.body, word: exists.binder, with: names[0])
                let hyps = baseHyps + [
                    Hypothesis(name: names[0], type: exists.binderType ?? "ℕ", isNew: true),
                    Hypothesis(name: names[1], type: body, isNew: true)
                ]
                return StepOutcome(
                    goals: [ProofGoal(caseTag: active.caseTag, hypotheses: hyps, target: active.target)] + remaining,
                    summary: t("rcases extracted witness `\(names[0])` and proof `\(names[1])`", "rcases 提取存在见证者 `\(names[0])` 与证明 `\(names[1])`")
                )
            }
        }

        if pattern.contains("|"), let (lhs, rhs) = LeanExpressionParser.splitTopLevel(hyp.type, by: "∨") {
            let names = pattern.split(separator: "|").map { String($0).trimmingCharacters(in: .whitespaces) }
            if names.count == 2 {
                let g1 = ProofGoal(
                    caseTag: "case inl",
                    hypotheses: baseHyps + [Hypothesis(name: names[0], type: lhs, isNew: true)],
                    target: active.target
                )
                let g2 = ProofGoal(
                    caseTag: "case inr",
                    hypotheses: baseHyps + [Hypothesis(name: names[1], type: rhs, isNew: true)],
                    target: active.target
                )
                return StepOutcome(
                    goals: [g1, g2] + remaining,
                    summary: t("rcases split disjunction into `\(names[0])` and `\(names[1])`", "rcases 拆分逻辑或为 `\(names[0])` 与 `\(names[1])` 两个分支")
                )
            }
        }

        return StepOutcome(
            goals: [active] + remaining,
            summary: t("rcases pattern mismatch", "rcases 模式不匹配"),
            diagnostic: ProofDiagnostic(
                lineNumber: lineNumber,
                severity: .error,
                message: t("Pattern `\(pattern)` does not match `\(hypName) : \(hyp.type)`.", "模式 `\(pattern)` 与假设 `\(hypName) : \(hyp.type)` 不匹配。"),
                suggestion: t("Use `⟨hp, hq⟩` for ∧ and `hp | hq` for ∨.", "合取 (∧) 请用 `⟨hp, hq⟩`，析取 (∨) 请用 `hp | hq`。")
            )
        )
    }

    private func handleObtain(args: String, active: ProofGoal, remaining: [ProofGoal], lineNumber: Int) -> StepOutcome {
        // 支持 `obtain ⟨hp, hq⟩ := h`
        let parts = args.components(separatedBy: ":=")
        guard parts.count == 2 else {
            return StepOutcome(
                goals: [active] + remaining,
                summary: t("obtain syntax hint", "obtain 语法提示"),
                diagnostic: ProofDiagnostic(
                    lineNumber: lineNumber,
                    severity: .error,
                    message: t("Example: `obtain ⟨hp, hq⟩ := h`.", "obtain 写法示例：`obtain ⟨hp, hq⟩ := h`。"),
                    suggestion: t("Use `:=` to specify the hypothesis to destructure.", "使用 `:=` 指定要拆解的假设。")
                )
            )
        }
        let pattern = parts[0].trimmingCharacters(in: .whitespaces)
        let hypName = parts[1].trimmingCharacters(in: .whitespaces)
        return handleRCases(args: "\(hypName) with \(pattern)", active: active, remaining: remaining, lineNumber: lineNumber)
    }

    private func handleExists(args: String, active: ProofGoal, remaining: [ProofGoal], lineNumber: Int) -> StepOutcome {
        let witness = args.trimmingCharacters(in: .whitespaces)
        guard !witness.isEmpty else {
            return StepOutcome(
                goals: [active] + remaining,
                summary: t("Missing witness", "缺少见证者"),
                diagnostic: ProofDiagnostic(
                    lineNumber: lineNumber,
                    severity: .error,
                    message: t("Provide a concrete witness value, e.g. `exists 4` or `use 4`.", "请提供一个具体的见证值，例如 `exists 4` 或 `use 4`。"),
                    suggestion: t("Think about which concrete value satisfies the proposition after ∃.", "思考哪个具体数值能使 ∃ 后的命题成立。")
                )
            )
        }
        guard let exists = LeanExpressionParser.parseExists(active.target) else {
            return StepOutcome(
                goals: [active] + remaining,
                summary: t("Goal is not existential", "目标不是存在量词"),
                diagnostic: ProofDiagnostic(
                    lineNumber: lineNumber,
                    severity: .error,
                    message: t("Current goal `\(active.target)` is not an existential (∃).", "当前目标 `\(active.target)` 不是存在命题 (∃)。"),
                    suggestion: t("`exists` / `use` only apply to goals of the form `∃ x, P x`.", "exists / use 仅适用于 `∃ x, P x` 形式的目标。")
                )
            )
        }
        let substituted = LeanExpressionParser.replaceWholeWord(in: exists.body, word: exists.binder, with: witness)
        let updated = ProofGoal(caseTag: active.caseTag, hypotheses: active.hypotheses, target: substituted)
        return StepOutcome(
            goals: [updated] + remaining,
            summary: t("Supplied witness `\(witness)` — new goal: `\(substituted)`", "填入见证者 `\(witness)`，新目标为 `\(substituted)`")
        )
    }

    private func handleRewrite(args: String, active: ProofGoal, remaining: [ProofGoal], lineNumber: Int) -> StepOutcome {
        let trimmed = args.trimmingCharacters(in: .whitespaces)
        guard trimmed.hasPrefix("[") && trimmed.hasSuffix("]") else {
            return StepOutcome(
                goals: [active] + remaining,
                summary: t("rw requires brackets", "rw 缺少方括号"),
                diagnostic: ProofDiagnostic(
                    lineNumber: lineNumber,
                    severity: .error,
                    message: t("In Lean 4, `rw` rules must be in brackets, e.g. `rw [h1]` or `rw [← h2]`.", "Lean 4 中 `rw` 的规则必须放在方括号中，例如 `rw [h1]` 或 `rw [← h2]`。"),
                    suggestion: t("Try writing `rw [\(trimmed.isEmpty ? "h" : trimmed)]`.", "尝试写成 `rw [\(trimmed.isEmpty ? "h" : trimmed)]`。")
                )
            )
        }

        let inner = String(trimmed.dropFirst().dropLast())
        let rules = inner.split(separator: ",").map { String($0).trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        guard !rules.isEmpty else {
            return StepOutcome(
                goals: [active] + remaining,
                summary: t("Empty rw rules", "rw 规则为空"),
                diagnostic: ProofDiagnostic(
                    lineNumber: lineNumber,
                    severity: .error,
                    message: t("Provide at least one equality hypothesis or lemma name inside brackets.", "方括号内需要至少一个等式假设或引理名称。"),
                    suggestion: t("For example, `rw [h1]` or `rw [Nat.add_succ]`.", "例如 `rw [h1]` 或 `rw [Nat.add_succ]`。")
                )
            )
        }

        var currentTarget = active.target
        var appliedRules: [String] = []

        for rule in rules {
            let isReverse = rule.hasPrefix("←")
            let ruleName = isReverse
                ? String(rule.dropFirst()).trimmingCharacters(in: .whitespaces)
                : rule

            if let rewritten = applySingleRewrite(ruleName: ruleName, reverse: isReverse, to: currentTarget, hypotheses: active.hypotheses) {
                currentTarget = rewritten
                appliedRules.append(rule)
            } else {
                return StepOutcome(
                    goals: [active] + remaining,
                    summary: t("rw found no match", "rw 未匹配"),
                    diagnostic: ProofDiagnostic(
                        lineNumber: lineNumber,
                        severity: .error,
                        message: t("Could not apply rewrite rule `\(rule)` to goal `\(currentTarget)`.", "无法在目标 `\(currentTarget)` 中应用重写规则 `\(rule)`。"),
                        suggestion: isReverse
                            ? t("Check whether the goal contains the right-hand side of that equality.", "检查目标中是否包含该等式的右侧表达式。")
                            : t("Check whether the goal contains the left-hand side; to rewrite in reverse, use `← \(ruleName)`.", "检查目标中是否包含该等式的左侧；若想反向替换，请使用 `← \(ruleName)`。")
                    )
                )
            }
        }

        // 与真实 Lean 4 一致：rw 后若两边已定义相等，自动调用 rfl 关闭目标！
        if let (lhs, rhs) = LeanExpressionParser.splitTopLevel(currentTarget, by: "="),
           LeanExpressionParser.isDefinitionallyEqual(lhs, rhs) {
            return StepOutcome(
                goals: remaining,
                summary: t("Rewrote with [\(appliedRules.joined(separator: ", "))] — both sides match, closed ✓", "按 [\(appliedRules.joined(separator: ", "))] 重写后两边相等，自动闭环 ✓")
            )
        }

        let updated = ProofGoal(caseTag: active.caseTag, hypotheses: active.hypotheses, target: currentTarget)
        return StepOutcome(
            goals: [updated] + remaining,
            summary: t("Rewrote with [\(appliedRules.joined(separator: ", "))] → `\(currentTarget)`", "按 [\(appliedRules.joined(separator: ", "))] 重写目标为 `\(currentTarget)`")
        )
    }

    private func applySingleRewrite(
        ruleName: String,
        reverse: Bool,
        to target: String,
        hypotheses: [Hypothesis]
    ) -> String? {
        // 1. 本地等式假设
        if let hyp = hypotheses.first(where: { $0.name == ruleName }),
           let (lhs, rhs) = LeanExpressionParser.splitTopLevel(hyp.type, by: "=") {
            let from = reverse ? rhs : lhs
            let toExpr = reverse ? lhs : rhs
            return replaceFirstOccurrence(in: target, pattern: from, replacement: toExpr)
        }

        // 2. 标准 Lean 4 Nat 引理库
        switch ruleName {
        case "Nat.add_zero":
            if !reverse {
                // X + 0 -> X
                return rewriteRegex(in: target, pattern: #"(\([^()]+\)|[A-Za-z0-9_']+)\s*\+\s*0(?![0-9])"#, template: "$1")
            }
        case "Nat.zero_add":
            if !reverse {
                // 0 + X -> X
                return rewriteRegex(in: target, pattern: #"(?<![0-9])0\s*\+\s*(\([^()]+\)|[A-Za-z0-9_']+)"#, template: "$1")
            }
        case "Nat.add_succ":
            if !reverse {
                // A + (B + 1) -> (A + B) + 1（支持 B 本身带括号，如 a + ((b + k) + 1)）
                return rewriteRegex(
                    in: target,
                    pattern: #"(\([^()]+\)|[A-Za-z0-9_']+)\s*\+\s*\((\([^()]+\)|[^()]+)\s*\+\s*1\)"#,
                    template: "($1 + $2) + 1"
                )
            } else {
                // (A + B) + 1 -> A + (B + 1)
                return rewriteRegex(
                    in: target,
                    pattern: #"\((\([^()]+\)|[^()]+)\s*\+\s*(\([^()]+\)|[^()]+)\)\s*\+\s*1"#,
                    template: "$1 + ($2 + 1)"
                )
            }
        case "Nat.succ_add":
            if !reverse {
                // (A + 1) + B -> (A + B) + 1
                return rewriteRegex(
                    in: target,
                    pattern: #"\((\([^()]+\)|[^()]+)\s*\+\s*1\)\s*\+\s*(\([^()]+\)|[A-Za-z0-9_']+)"#,
                    template: "($1 + $2) + 1"
                )
            }
        case "Nat.add_comm":
            if let (eqL, eqR) = LeanExpressionParser.splitTopLevel(target, by: "="),
               let (a, b) = LeanExpressionParser.splitTopLevel(eqL, by: "+", preferLast: true) {
                return "\(b) + \(a) = \(eqR)"
            }
        case "Nat.add_assoc":
            if !reverse {
                return rewriteRegex(
                    in: target,
                    pattern: #"\(([^()]+)\s*\+\s*([^()]+)\)\s*\+\s*([A-Za-z0-9_']+)"#,
                    template: "$1 + ($2 + $3)"
                )
            }
        case "Nat.mul_zero":
            if !reverse {
                return rewriteRegex(in: target, pattern: #"(\([^()]+\)|[A-Za-z0-9_']+)\s*\*\s*0(?![0-9])"#, template: "0")
            }
        case "Nat.mul_one":
            if !reverse {
                return rewriteRegex(in: target, pattern: #"(\([^()]+\)|[A-Za-z0-9_']+)\s*\*\s*1(?![0-9])"#, template: "$1")
            }
        default:
            break
        }
        return nil
    }

    private func handleInduction(args: String, active: ProofGoal, remaining: [ProofGoal], lineNumber: Int) -> StepOutcome {
        let varName = firstWord(args)
        guard !varName.isEmpty,
              let hypIndex = active.hypotheses.firstIndex(where: { $0.name == varName }) else {
            return StepOutcome(
                goals: [active] + remaining,
                summary: t("Induction variable not found", "induction 变量不存在"),
                diagnostic: ProofDiagnostic(
                    lineNumber: lineNumber,
                    severity: .error,
                    message: t("Variable `\(varName)` not found in context for induction.", "上下文中找不到要归纳的自然数变量 `\(varName)`。"),
                    suggestion: t("For example, `induction n` or `induction c`.", "例如 `induction n` 或 `induction c`。")
                )
            )
        }

        let hyp = active.hypotheses[hypIndex]
        let normalizedType = LeanExpressionParser.canonical(hyp.type)
        guard normalizedType == "ℕ" else {
            return StepOutcome(
                goals: [active] + remaining,
                summary: t("Not a ℕ variable", "非自然数变量"),
                diagnostic: ProofDiagnostic(
                    lineNumber: lineNumber,
                    severity: .error,
                    message: t("Variable `\(varName)` has type `\(hyp.type)`; these exercises support induction on ℕ.", "变量 `\(varName)` 的类型是 `\(hyp.type)`，当前示例仅支持对自然数 ℕ 进行归纳。"),
                    suggestion: t("Choose a variable of type ℕ, such as `n` or `c`.", "请选择类型为 ℕ 的变量，例如 `n` 或 `c`。")
                )
            )
        }

        var baseHyps = active.hypotheses
        baseHyps.remove(at: hypIndex)

        // 解析自定义归纳变量名（若写了 `induction n with | zero => ... | succ k ih =>` 则提取 k, ih）
        let (stepVar, ihVar) = extractInductionSuccNames(from: args, existing: baseHyps)

        let zeroTarget = LeanExpressionParser.replaceWholeWord(in: active.target, word: varName, with: "0")
        let ihTarget = LeanExpressionParser.replaceWholeWord(in: active.target, word: varName, with: stepVar)
        let succTarget = LeanExpressionParser.replaceWholeWord(in: active.target, word: varName, with: "\(stepVar) + 1")

        let zeroGoal = ProofGoal(
            caseTag: "case zero",
            hypotheses: baseHyps,
            target: zeroTarget
        )
        let succGoal = ProofGoal(
            caseTag: "case succ",
            hypotheses: baseHyps + [
                Hypothesis(name: stepVar, type: "ℕ", isNew: true),
                Hypothesis(name: ihVar, type: ihTarget, isNew: true)
            ],
            target: succTarget
        )

        return StepOutcome(
            goals: [zeroGoal, succGoal] + remaining,
            summary: t("Induction on `\(varName)`: created base case (case zero) and inductive step (case succ, with `\(ihVar)`)", "对 `\(varName)` 展开数学归纳：生成奠基步 (case zero) 与归纳步 (case succ, 含归纳假设 `\(ihVar)`)")
        )
    }

    private func handleHave(args: String, active: ProofGoal, remaining: [ProofGoal], lineNumber: Int) -> StepOutcome {
        // 支持 `have h2 : Q := h1 hp` 或 `have h2 : a = c := ...`
        guard let assignParts = splitOnce(args, by: ":="),
              let headerParts = splitOnce(assignParts.0, by: ":") else {
            return StepOutcome(
                goals: [active] + remaining,
                summary: t("have syntax hint", "have 语法提示"),
                diagnostic: ProofDiagnostic(
                    lineNumber: lineNumber,
                    severity: .error,
                    message: t("Standard syntax: `have name : Prop := proofTerm`.", "have 的标准写法为：`have 名称 : 命题 := 证明项`。"),
                    suggestion: t("For example, `have hq : Q := h1 hp`.", "例如 `have hq : Q := h1 hp`。")
                )
            )
        }
        let newName = headerParts.0.trimmingCharacters(in: .whitespaces)
        let newType = headerParts.1.trimmingCharacters(in: .whitespaces)
        let proofTerm = assignParts.1.trimmingCharacters(in: .whitespaces)

        let verified: Bool
        if proofTerm.hasPrefix("by ") {
            let subScript = String(proofTerm.dropFirst(3))
            let subGoal = ProofGoal(hypotheses: active.hypotheses, target: newType)
            let subResult = evaluate(script: subScript, initialGoal: subGoal)
            verified = subResult.isComplete
        } else {
            verified = termHasType(proofTerm, expected: newType, hypotheses: active.hypotheses)
        }

        guard verified else {
            return StepOutcome(
                goals: [active] + remaining,
                summary: t("have check failed", "have 验证失败"),
                diagnostic: ProofDiagnostic(
                    lineNumber: lineNumber,
                    severity: .error,
                    message: t("Could not verify intermediate lemma `\(newName) : \(newType)`; check proof term `\(proofTerm)` after `:=`.", "无法证明中间结论 `\(newName) : \(newType)`，请检查 `:=` 后的证明项 `\(proofTerm)`。"),
                    suggestion: t("Write a proof term directly (like `h1 hp`) or use `by rw [h]`.", "可以直接写证明项（如 `h1 hp`），或使用 `by rw [h]`。")
                )
            )
        }

        let updated = ProofGoal(
            caseTag: active.caseTag,
            hypotheses: active.hypotheses + [Hypothesis(name: newName, type: newType, isNew: true)],
            target: active.target
        )
        return StepOutcome(
            goals: [updated] + remaining,
            summary: t("Derived intermediate lemma `\(newName) : \(newType)`", "推导并新增中间引理 `\(newName) : \(newType)`")
        )
    }

    private func handleContradiction(active: ProofGoal, remaining: [ProofGoal], lineNumber: Int) -> StepOutcome {
        // 1. 存在 False 假设
        if active.hypotheses.contains(where: { LeanExpressionParser.canonical($0.type) == "False" }) {
            return StepOutcome(goals: remaining, summary: t("Found False in context — goal closed by explosion ✓", "上下文存在 False，由爆炸原理关闭目标 ✓"))
        }
        // 2. 同时存在 P 和 ¬ P（或 P → False）
        for h1 in active.hypotheses {
            for h2 in active.hypotheses {
                if let neg = LeanExpressionParser.parseNegation(h2.type),
                   LeanExpressionParser.semanticallyEqual(h1.type, neg) {
                    return StepOutcome(goals: remaining, summary: t("`\(h1.name)` contradicts `\(h2.name)` — goal closed ✓", "假设 `\(h1.name)` 与 `\(h2.name)` 互相矛盾，目标得证 ✓"))
                }
                if let (a, b) = LeanExpressionParser.splitTopLevel(h2.type, by: "→"),
                   LeanExpressionParser.canonical(b) == "False",
                   LeanExpressionParser.semanticallyEqual(h1.type, a) {
                    return StepOutcome(goals: remaining, summary: t("`\(h1.name)` and `\(h2.name)` derive a contradiction ✓", "假设 `\(h1.name)` 与 `\(h2.name)` 导出矛盾 ✓"))
                }
            }
        }
        return StepOutcome(
            goals: [active] + remaining,
            summary: t("No contradiction found", "未找到直接矛盾"),
            diagnostic: ProofDiagnostic(
                lineNumber: lineNumber,
                severity: .error,
                message: t("No pair of contradictory hypotheses or False was found in context.", "上下文中没有发现互为否定的假设或 False。"),
                suggestion: t("For goals like `P → ¬ ¬ P`, run `intro hp hnp` first to bring hypotheses into context.", "若目标形如 `P → ¬ ¬ P`，先用 `intro hp hnp` 将假设引入上下文。")
            )
        )
    }

    private func handleSimp(args: String, active: ProofGoal, remaining: [ProofGoal], lineNumber: Int) -> StepOutcome {
        var workingGoal = active
        // 若带有 simp [h1, h2]，先尝试逐一重写
        let trimmed = args.trimmingCharacters(in: .whitespaces)
        if trimmed.hasPrefix("[") && trimmed.hasSuffix("]") {
            let rwOutcome = handleRewrite(args: trimmed, active: active, remaining: remaining, lineNumber: lineNumber)
            if rwOutcome.diagnostic?.severity != .error {
                if rwOutcome.goals.count == remaining.count {
                    return StepOutcome(goals: remaining, summary: t("simp simplified using the given lemmas — goal closed ✓", "simp 使用指定引理完成化简并关闭目标 ✓"))
                }
                if let first = rwOutcome.goals.first {
                    workingGoal = first
                }
            }
        }

        // 检查等式在代数/定义意义下是否可化简闭合
        if let (lhs, rhs) = LeanExpressionParser.splitTopLevel(workingGoal.target, by: "=") {
            if LeanExpressionParser.isDefinitionallyEqual(lhs, rhs) ||
               LeanExpressionParser.polynomialsEqual(lhs, rhs) {
                return StepOutcome(goals: remaining, summary: t("simp simplified and closed the equality ✓", "simp 自动化简关闭等式目标 ✓"))
            }
            // 用等式假设尝试替换后再检查
            let substituted = substituteEqualities(in: workingGoal.target, hypotheses: workingGoal.hypotheses)
            if let (sl, sr) = LeanExpressionParser.splitTopLevel(substituted, by: "="),
               LeanExpressionParser.isDefinitionallyEqual(sl, sr) || LeanExpressionParser.polynomialsEqual(sl, sr) {
                return StepOutcome(goals: remaining, summary: t("simp closed the goal using context lemmas ✓", "simp 结合上下文引理化简关闭目标 ✓"))
            }
        }
        if LeanExpressionParser.canonical(workingGoal.target) == "True" {
            return StepOutcome(goals: remaining, summary: t("simp closed True ✓", "simp 关闭恒真命题 True ✓"))
        }
        if workingGoal.hypotheses.contains(where: { LeanExpressionParser.semanticallyEqual($0.type, workingGoal.target) }) {
            return StepOutcome(goals: remaining, summary: t("simp closed the goal from context ✓", "simp 从上下文直接闭合目标 ✓"))
        }

        // 即使不能直接闭环，若化简了 `0 + x` 或 `x + 0` 也返回化简后的新目标
        var simplified = workingGoal.target
        if let s1 = applySingleRewrite(ruleName: "Nat.add_zero", reverse: false, to: simplified, hypotheses: []) {
            simplified = s1
        }
        if let s2 = applySingleRewrite(ruleName: "Nat.zero_add", reverse: false, to: simplified, hypotheses: []) {
            simplified = s2
        }
        if simplified != workingGoal.target {
            if let (lhs, rhs) = LeanExpressionParser.splitTopLevel(simplified, by: "="),
               LeanExpressionParser.isDefinitionallyEqual(lhs, rhs) {
                return StepOutcome(goals: remaining, summary: t("Both sides match after simp ✓", "simp 化简后两边相等 ✓"))
            }
            let next = ProofGoal(caseTag: workingGoal.caseTag, hypotheses: workingGoal.hypotheses, target: simplified)
            return StepOutcome(goals: [next] + remaining, summary: t("simp simplified goal to `\(simplified)`", "simp 将目标化简为 `\(simplified)`"))
        }

        return StepOutcome(
            goals: [active] + remaining,
            summary: t("simp made no progress", "simp 未能继续化简"),
            diagnostic: ProofDiagnostic(
                lineNumber: lineNumber,
                severity: .error,
                message: t("simp could not simplify `\(active.target)` further.", "simp 无法进一步化简 `\(active.target)`。"),
                suggestion: t("Try `simp [h]` to pass a local equality, or use `ring` / `omega`.", "试试 `simp [h]` 把上下文中的等式传给 simp，或使用 `ring` / `omega`。")
            )
        )
    }

    private func handleRing(active: ProofGoal, remaining: [ProofGoal], lineNumber: Int) -> StepOutcome {
        guard let (lhs, rhs) = LeanExpressionParser.splitTopLevel(active.target, by: "=") else {
            return StepOutcome(
                goals: [active] + remaining,
                summary: t("ring only applies to equalities", "ring 仅适用于等式"),
                diagnostic: ProofDiagnostic(
                    lineNumber: lineNumber,
                    severity: .error,
                    message: t("Current goal `\(active.target)` is not an algebraic equality for `ring`.", "当前目标 `\(active.target)` 不是代数等式，ring 无法处理。"),
                    suggestion: t("`ring` proves polynomial identities over commutative rings/semirings.", "ring 专用于交换环/半环上的多项式恒等式（如加减乘法分配律、交换律、结合律）。")
                )
            )
        }
        if LeanExpressionParser.polynomialsEqual(lhs, rhs) {
            return StepOutcome(goals: remaining, summary: t("ring verified both polynomials are identical ✓", "ring 展开并验证多项式两边恒等 ✓"))
        }
        return StepOutcome(
            goals: [active] + remaining,
            summary: t("ring verification failed", "ring 验证未通过"),
            diagnostic: ProofDiagnostic(
                lineNumber: lineNumber,
                severity: .error,
                message: t("Ring axioms alone cannot prove `\(lhs) = \(rhs)` (note: `ring` does not use local hypotheses).", "仅靠代数环公理无法证明 `\(lhs) = \(rhs)`（注意：ring 不会自动使用上下文中的假设）。"),
                suggestion: t("If context has an equality (like `h : a = b + 1`), run `rw [h]` before `ring`!", "如果上下文中有等式假设（如 `h : a = b + 1`），请先执行 `rw [h]` 再调用 `ring`！")
            )
        )
    }

    private func handleOmega(active: ProofGoal, remaining: [ProofGoal], lineNumber: Int) -> StepOutcome {
        let substituted = substituteEqualities(in: active.target, hypotheses: active.hypotheses)
        if let (lhs, rhs) = LeanExpressionParser.splitTopLevel(substituted, by: "="),
           LeanExpressionParser.polynomialsEqual(lhs, rhs) {
            return StepOutcome(goals: remaining, summary: t("omega verified linear arithmetic equality ✓", "omega 结合线性假设验证算术等式成立 ✓"))
        }
        return StepOutcome(
            goals: [active] + remaining,
            summary: t("omega failed", "omega 验证失败"),
            diagnostic: ProofDiagnostic(
                lineNumber: lineNumber,
                severity: .error,
                message: t("omega could not decide `\(active.target)`.", "omega 无法自动判定 `\(active.target)`。"),
                suggestion: t("`omega` handles linear arithmetic over ℕ/ℤ; for quadratic terms (like a * b), use `ring`.", "omega 擅长自然数/整数线性算术；若含二次项（如 a * b），请改用 `ring`。")
            )
        )
    }

    // MARK: - 辅助推演函数

    private func termHasType(_ term: String, expected: String, hypotheses: [Hypothesis]) -> Bool {
        let cleanTerm = LeanExpressionParser.stripOuterParens(term)

        // 1. 直接查假设
        if let hyp = hypotheses.first(where: { $0.name == cleanTerm }) {
            return LeanExpressionParser.semanticallyEqual(hyp.type, expected)
        }

        // 2. 支持 `f a` 或 `f a b` 函数应用（含全称量化实例化）
        let tokens = tokenizeApplication(cleanTerm)
        guard tokens.count >= 2,
              let fnHyp = hypotheses.first(where: { $0.name == tokens[0] }) else {
            return false
        }

        var currentType = fnHyp.type
        for arg in tokens.dropFirst() {
            if let (paramType, returnType) = LeanExpressionParser.splitTopLevel(currentType, by: "→") {
                guard termHasType(arg, expected: paramType, hypotheses: hypotheses) else { return false }
                currentType = returnType
            } else if let forall = LeanExpressionParser.parseForall(currentType) {
                currentType = LeanExpressionParser.replaceWholeWord(in: forall.body, word: forall.binder, with: arg)
            } else if let negated = LeanExpressionParser.parseNegation(currentType) {
                guard termHasType(arg, expected: negated, hypotheses: hypotheses) else { return false }
                currentType = "False"
            } else {
                return false
            }
        }
        return LeanExpressionParser.semanticallyEqual(currentType, expected)
    }

    private func backwardApplyChain(hypType: String, target: String) -> [String]? {
        var premises: [String] = []
        var cursor = hypType
        while let (lhs, rhs) = LeanExpressionParser.splitTopLevel(cursor, by: "→") {
            premises.append(lhs)
            if LeanExpressionParser.semanticallyEqual(rhs, target) {
                return premises
            }
            cursor = rhs
        }
        return nil
    }

    private func matchForallApply(
        forall: (binder: String, binderType: String?, body: String),
        target: String,
        hypotheses: [Hypothesis]
    ) -> [String]? {
        // 寻找上下文中与 binder 类型相符的变量作为实例化候选（或直接使用同名变量）
        var candidates: [String] = [forall.binder]
        for h in hypotheses where LeanExpressionParser.isSimpleIdentifier(h.name) {
            if !candidates.contains(h.name) {
                candidates.append(h.name)
            }
        }

        for candidate in candidates {
            let instantiated = LeanExpressionParser.replaceWholeWord(
                in: forall.body,
                word: forall.binder,
                with: candidate
            )
            if LeanExpressionParser.semanticallyEqual(instantiated, target) {
                return []
            }
            if let subGoals = backwardApplyChain(hypType: instantiated, target: target) {
                return subGoals
            }
        }
        return nil
    }

    private func substituteEqualities(in target: String, hypotheses: [Hypothesis]) -> String {
        var current = target
        for _ in 0..<3 {
            var changed = false
            for h in hypotheses {
                if let (lhs, rhs) = LeanExpressionParser.splitTopLevel(h.type, by: "=") {
                    if let next = replaceFirstOccurrence(in: current, pattern: lhs, replacement: rhs), next != current {
                        current = next
                        changed = true
                    }
                }
            }
            if !changed { break }
        }
        return current
    }

    private func replaceFirstOccurrence(in target: String, pattern: String, replacement: String) -> String? {
        let normTarget = LeanExpressionParser.normalizeUnicode(target)
        let normPattern = LeanExpressionParser.stripOuterParens(LeanExpressionParser.normalizeUnicode(pattern))
        let normReplacement = LeanExpressionParser.stripOuterParens(LeanExpressionParser.normalizeUnicode(replacement))

        let wrappedReplacement = (normReplacement.contains("+") || normReplacement.contains("*"))
            ? "(\(normReplacement))"
            : normReplacement

        // 若模式是简单标识符，与真实 Lean 4 的 rw 一致，按完整单词边界替换目标中的全部出现
        if LeanExpressionParser.isSimpleIdentifier(normPattern) {
            let escaped = NSRegularExpression.escapedPattern(for: normPattern)
            let regexPattern = "(?<![A-Za-z0-9_'])" + escaped + "(?![A-Za-z0-9_'])"
            if let regex = try? NSRegularExpression(pattern: regexPattern) {
                let nsRange = NSRange(normTarget.startIndex..<normTarget.endIndex, in: normTarget)
                if regex.firstMatch(in: normTarget, range: nsRange) != nil {
                    let updated = regex.stringByReplacingMatches(
                        in: normTarget,
                        range: nsRange,
                        withTemplate: NSRegularExpression.escapedTemplate(for: wrappedReplacement)
                    )
                    return LeanExpressionParser.collapseSpaces(updated)
                }
            }
            return nil
        }

        // 复合表达式：同时匹配带外层括号或不带外层括号的形式，全部替换
        for candidate in ["(\(normPattern))", normPattern] {
            if normTarget.contains(candidate) {
                let rep = candidate.hasPrefix("(") && !wrappedReplacement.hasPrefix("(")
                    ? normReplacement
                    : wrappedReplacement
                let updated = normTarget.replacingOccurrences(of: candidate, with: rep)
                return LeanExpressionParser.collapseSpaces(updated)
            }
        }
        return nil
    }

    private func rewriteRegex(in target: String, pattern: String, template: String) -> String? {
        let norm = LeanExpressionParser.normalizeUnicode(target)
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: norm, range: NSRange(norm.startIndex..<norm.endIndex, in: norm)) else {
            return nil
        }
        let replaced = regex.replacementString(for: match, in: norm, offset: 0, template: template)
        guard let range = Range(match.range, in: norm) else { return nil }
        var copy = norm
        copy.replaceSubrange(range, with: replaced)
        return LeanExpressionParser.collapseSpaces(copy)
    }

    private func tokenizeApplication(_ expr: String) -> [String] {
        var tokens: [String] = []
        var current = ""
        var depth = 0
        for ch in expr {
            if ch == "(" || ch == "⟨" {
                depth += 1
                current.append(ch)
            } else if ch == ")" || ch == "⟩" {
                depth = max(0, depth - 1)
                current.append(ch)
            } else if ch.isWhitespace && depth == 0 {
                if !current.isEmpty {
                    tokens.append(LeanExpressionParser.stripOuterParens(current))
                    current = ""
                }
            } else {
                current.append(ch)
            }
        }
        if !current.isEmpty {
            tokens.append(LeanExpressionParser.stripOuterParens(current))
        }
        return tokens
    }

    private func stripComment(_ line: String) -> String {
        if let range = line.range(of: "--") {
            return String(line[..<range.lowerBound])
        }
        return line
    }

    private func preprocessBranchPrefix(_ line: String) -> String {
        var s = line
        if s.hasPrefix("·") {
            s = String(s.dropFirst()).trimmingCharacters(in: .whitespaces)
        } else if s.hasPrefix("case "), let arrowRange = s.range(of: "=>") {
            s = String(s[arrowRange.upperBound...]).trimmingCharacters(in: .whitespaces)
        } else if s.hasPrefix("| "), let arrowRange = s.range(of: "=>") {
            s = String(s[arrowRange.upperBound...]).trimmingCharacters(in: .whitespaces)
        }
        return s
    }

    private func firstWord(_ text: String) -> String {
        text.split(separator: " ", maxSplits: 1).first.map(String.init) ?? text
    }

    private func splitOnce(_ text: String, by separator: String) -> (String, String)? {
        guard let range = text.range(of: separator) else { return nil }
        return (String(text[..<range.lowerBound]), String(text[range.upperBound...]))
    }

    private func clearNewFlags(_ goal: ProofGoal) -> ProofGoal {
        ProofGoal(
            id: goal.id,
            caseTag: goal.caseTag,
            hypotheses: goal.hypotheses.map { Hypothesis(id: $0.id, name: $0.name, type: $0.type, isNew: false) },
            target: goal.target
        )
    }

    private func freshName(_ preferred: String, in hypotheses: [Hypothesis]) -> String {
        let used = Set(hypotheses.map(\.name))
        if !used.contains(preferred) { return preferred }
        var idx = 1
        while used.contains("\(preferred)\(idx)") { idx += 1 }
        return "\(preferred)\(idx)"
    }

    private func inferBinderType(for binder: String, in hypotheses: [Hypothesis]) -> String {
        if hypotheses.contains(where: { $0.name == "α" && $0.type == "Type" }) {
            return "α"
        }
        return "ℕ"
    }

    private func extractCaseVarName(from args: String, branch: String) -> String? {
        let pattern = branch + #"\s+([A-Za-z_][A-Za-z0-9_']*)"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: args, range: NSRange(args.startIndex..<args.endIndex, in: args)),
              let range = Range(match.range(at: 1), in: args) else {
            return nil
        }
        return String(args[range])
    }

    private func extractInductionSuccNames(from args: String, existing: [Hypothesis]) -> (String, String) {
        let pattern = #"succ\s+([A-Za-z_][A-Za-z0-9_']*)\s+([A-Za-z_][A-Za-z0-9_']*)"#
        if let regex = try? NSRegularExpression(pattern: pattern),
           let match = regex.firstMatch(in: args, range: NSRange(args.startIndex..<args.endIndex, in: args)),
           let r1 = Range(match.range(at: 1), in: args),
           let r2 = Range(match.range(at: 2), in: args) {
            return (String(args[r1]), String(args[r2]))
        }
        return (freshName("k", in: existing), freshName("ih", in: existing))
    }
}
