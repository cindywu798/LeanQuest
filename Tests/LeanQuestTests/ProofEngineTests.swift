import XCTest
#if canImport(LeanQuestCore)
@testable import LeanQuestCore   // SwiftPM: `swift test`
#else
@testable import LeanQuest       // Xcode app test target
#endif

final class ProofEngineTests: XCTestCase {

    private let engine = LeanProofEngine()

    /// 验证全部 16 关中的每一道交互式定理证明参考解都能无报错且完整关闭所有目标
    func testAllCurriculumReferenceSolutionsPass() {
        var testedProofCount = 0
        for lesson in CurriculumData.allLessons {
            guard case .proof(let challenge) = lesson.exercise else { continue }
            testedProofCount += 1
            let script = challenge.referenceSolution.joined(separator: "\n")
            let result = engine.evaluate(script: script, initialGoal: challenge.initialGoal)

            XCTAssertTrue(
                result.isComplete,
                "关卡 \(lesson.code) (\(lesson.title)) 参考解未完成证明。剩余目标：\(result.finalGoals)，诊断：\(result.diagnostics)"
            )
            XCTAssertTrue(result.finalGoals.isEmpty)
            XCTAssertFalse(result.usedSorry)
            XCTAssertFalse(result.hasErrors)
        }
        XCTAssertEqual(testedProofCount, 14, "应包含 14 道交互式证明关卡（另加 1.1 测验与 1.2 函数补全）")
    }

    /// 验证 Lean 4 定义相等的数学严谨性：n + 0 = n 可 rfl，但 0 + n = n 不能直接 rfl
    func testDefinitionalEqualityDistinction() {
        let rightZeroGoal = ProofGoal(
            hypotheses: [Hypothesis(name: "n", type: "ℕ")],
            target: "n + 0 = n"
        )
        let rightResult = engine.evaluate(script: "rfl", initialGoal: rightZeroGoal)
        XCTAssertTrue(rightResult.isComplete)

        let leftZeroGoal = ProofGoal(
            hypotheses: [Hypothesis(name: "n", type: "ℕ")],
            target: "0 + n = n"
        )
        let leftResult = engine.evaluate(script: "rfl", initialGoal: leftZeroGoal)
        XCTAssertFalse(leftResult.isComplete)
        XCTAssertTrue(leftResult.hasErrors)
        XCTAssertTrue(
            (leftResult.diagnostics.first?.message.contains("induction") ?? false) ||
            (leftResult.diagnostics.first?.suggestion?.contains("induction") ?? false)
        )
    }

    /// 验证多种等价解法（如 not_not_intro 使用 contradiction，and_comm 使用 obtain，algebra_combo 使用 rw + ring）
    func testAlternativeValidProofs() {
        // 3.2: 使用 contradiction 一步关闭
        if let lesson = CurriculumData.lesson(byId: "l3_2"),
           case .proof(let challenge) = lesson.exercise {
            let res = engine.evaluate(script: "intro hp hnp\ncontradiction", initialGoal: challenge.initialGoal)
            XCTAssertTrue(res.isComplete)
        }

        // 3.4: 使用匿名构造子 exact ⟨4, rfl⟩
        if let lesson = CurriculumData.lesson(byId: "l3_4"),
           case .proof(let challenge) = lesson.exercise {
            let res = engine.evaluate(script: "exact ⟨4, rfl⟩", initialGoal: challenge.initialGoal)
            XCTAssertTrue(res.isComplete)
        }

        // 4.1: 使用 ASCII 写法 rw [h1, <- h2]
        if let lesson = CurriculumData.lesson(byId: "l4_1"),
           case .proof(let challenge) = lesson.exercise {
            let res = engine.evaluate(script: "rw [h1, <- h2]", initialGoal: challenge.initialGoal)
            XCTAssertTrue(res.isComplete)
        }

        // 4.3: 单行连续多次重写（归纳假设名字必须通过 `with` 显式引入）
        if let lesson = CurriculumData.lesson(byId: "l4_3"),
           case .proof(let challenge) = lesson.exercise {
            let script = """
            induction c with
            | zero => rfl
            | succ m ihm => rw [Nat.add_succ, Nat.add_succ, Nat.add_succ, ihm]
            """
            let res = engine.evaluate(script: script, initialGoal: challenge.initialGoal)
            XCTAssertTrue(res.isComplete)
        }
    }

    /// 验证 sorry 不会标记为真正通关
    func testSorryDoesNotCompleteProof() {
        let goal = ProofGoal(hypotheses: [Hypothesis(name: "P", type: "Prop")], target: "P → P")
        let result = engine.evaluate(script: "sorry", initialGoal: goal)
        XCTAssertTrue(result.usedSorry)
        XCTAssertFalse(result.isComplete)
    }

    /// 验证多元多项式展开引擎（ring）
    func testRingPolynomialVerifier() {
        let goal = ProofGoal(
            hypotheses: [
                Hypothesis(name: "a", type: "ℕ"),
                Hypothesis(name: "b", type: "ℕ")
            ],
            target: "(a + b) * (a + b) = a * a + 2 * a * b + b * b"
        )
        let result = engine.evaluate(script: "ring", initialGoal: goal)
        XCTAssertTrue(result.isComplete)

        let falseGoal = ProofGoal(
            hypotheses: [
                Hypothesis(name: "a", type: "ℕ"),
                Hypothesis(name: "b", type: "ℕ")
            ],
            target: "(a + b) * (a + b) = a * a + b * b"
        )
        let falseResult = engine.evaluate(script: "ring", initialGoal: falseGoal)
        XCTAssertFalse(falseResult.isComplete)
        XCTAssertTrue(falseResult.hasErrors)
    }

    // MARK: - 与真实 Lean 4 行为对齐的回归测试（均已用 Lean 4 编译器核对）

    /// `exists` = `refine ⟨w, ?_⟩; try trivial`，平凡目标会被自动关闭；之后再写 `rfl` 在 Lean 中报 `no goals to be solved`
    func testExistsClosesTrivialGoalAutomatically() {
        let goal = ProofGoal(hypotheses: [], target: "∃ n : ℕ, n + n = 8")
        XCTAssertTrue(engine.evaluate(script: "exists 4", initialGoal: goal).isComplete)
        let extra = engine.evaluate(script: "exists 4\nrfl", initialGoal: goal)
        XCTAssertFalse(extra.isComplete)
        XCTAssertTrue(extra.hasErrors)
    }

    /// 不带 `with` 的 `induction` 只会生成不可访问名字（`n✝` / `a✝`），`rw [ih]` 必须失败
    func testInductionWithoutWithHasInaccessibleNames() {
        let goal = ProofGoal(hypotheses: [Hypothesis(name: "n", type: "ℕ")], target: "0 + n = n")
        let res = engine.evaluate(script: "induction n\nrfl\nrw [Nat.add_succ]\nrw [ih]", initialGoal: goal)
        XCTAssertFalse(res.isComplete)
        XCTAssertTrue(res.diagnostics.contains { $0.severity == .error && $0.message.contains("✝") })
    }

    /// `induction … with` 的模式变量可以任意命名
    func testInductionWithCustomNames() {
        let goal = ProofGoal(hypotheses: [Hypothesis(name: "n", type: "ℕ")], target: "0 + n = n")
        let script = "induction n with\n| zero => rfl\n| succ m ihm => rw [Nat.add_succ, ihm]"
        XCTAssertTrue(engine.evaluate(script: script, initialGoal: goal).isComplete)
    }

    /// 聚焦块（`·`）结束时若仍有未解决目标，Lean 报 `unsolved goals`
    func testUnclosedBulletIsAnError() {
        let goal = ProofGoal(
            hypotheses: [Hypothesis(name: "hp", type: "p"), Hypothesis(name: "hq", type: "q"), Hypothesis(name: "hr", type: "r")],
            target: "(p ∧ q) ∧ r"
        )
        let script = "constructor\n· constructor\n  exact hp\n· exact hr"
        let res = engine.evaluate(script: script, initialGoal: goal)
        XCTAssertFalse(res.isComplete)
        XCTAssertTrue(res.hasErrors)

        let ok = "constructor\n· constructor\n  · exact hp\n  · exact hq\n· exact hr"
        XCTAssertTrue(engine.evaluate(script: ok, initialGoal: goal).isComplete)
    }

    /// 聚焦块内目标已关闭后多写的策略在 Lean 中报 `no goals`
    func testExtraTacticInsideClosedBulletIsAnError() {
        let goal = ProofGoal(hypotheses: [Hypothesis(name: "hp", type: "p"), Hypothesis(name: "hq", type: "q")], target: "p ∧ q")
        let res = engine.evaluate(script: "constructor\n· exact hp\n  exact hp\n· exact hq", initialGoal: goal)
        XCTAssertFalse(res.isComplete)
        XCTAssertTrue(res.hasErrors)
    }

    /// `case tag names =>` 可以按任意顺序选择子目标并命名不可访问假设
    func testCaseTagSelectsGoalOutOfOrder() {
        let goal = ProofGoal(hypotheses: [Hypothesis(name: "h", type: "p ∨ q")], target: "q ∨ p")
        let script = "cases h\ncase inr hq =>\n  left\n  exact hq\ncase inl hp =>\n  right\n  exact hp"
        XCTAssertTrue(engine.evaluate(script: script, initialGoal: goal).isComplete)

        let alternatives = "cases h with\n| inl hp =>\n  right\n  exact hp\n| inr hq =>\n  left\n  exact hq"
        XCTAssertTrue(engine.evaluate(script: alternatives, initialGoal: goal).isComplete)

        let wrongTag = engine.evaluate(script: "cases h\ncase foo hq =>\n  left\n  exact hq", initialGoal: goal)
        XCTAssertTrue(wrongTag.hasErrors)
    }

    /// 不带模式的 `cases` 产生的假设不可访问，不能凭空引用 `h1`；`rename_i` 可以为其命名
    func testCasesProducesInaccessibleHypotheses() {
        let goal = ProofGoal(hypotheses: [Hypothesis(name: "h", type: "p ∧ q")], target: "p")
        XCTAssertFalse(engine.evaluate(script: "cases h\nexact h1", initialGoal: goal).isComplete)
        XCTAssertTrue(engine.evaluate(script: "cases h\nrename_i a b\nexact a", initialGoal: goal).isComplete)
    }

    /// 拆解 ∃ 时必须用见证者替换约束变量
    func testCasesOnExistsSubstitutesWitness() {
        let goal = ProofGoal(hypotheses: [Hypothesis(name: "h", type: "∃ x : ℕ, x > 0")], target: "∃ y : ℕ, y > 0")
        let script = "cases h with\n| intro w hw => exact ⟨w, hw⟩"
        XCTAssertTrue(engine.evaluate(script: script, initialGoal: goal).isComplete)
    }

    /// `rw` 不得把 `x` 误替换进 `x₁` 等 Unicode 标识符内部
    func testRewriteRespectsUnicodeIdentifierBoundaries() {
        let goal = ProofGoal(
            hypotheses: [
                Hypothesis(name: "x", type: "ℕ"), Hypothesis(name: "x₁", type: "ℕ"),
                Hypothesis(name: "h", type: "x = 2")
            ],
            target: "x + x₁ = 2 + x₁"
        )
        XCTAssertTrue(engine.evaluate(script: "rw [h]", initialGoal: goal).isComplete)
    }

    /// 大数字面量运算溢出时不得崩溃（此前会触发 Swift 运行时 arithmetic overflow 崩溃）
    func testHugeLiteralsDoNotCrash() {
        let goal = ProofGoal(hypotheses: [Hypothesis(name: "hp", type: "P")], target: "P")
        let res = engine.evaluate(script: "have h : 9999999999 * 9999999999 = 1 := by rfl\nexact hp", initialGoal: goal)
        XCTAssertFalse(res.isComplete)

        let ringGoal = ProofGoal(hypotheses: [Hypothesis(name: "a", type: "ℕ")], target: "(100000 * a + 1) ^ 6 = a")
        XCTAssertFalse(engine.evaluate(script: "ring", initialGoal: ringGoal).isComplete)
        XCTAssertNil(LeanExpressionParser.evaluateGroundNat("9999999999 * 9999999999"))
        XCTAssertNil(LeanExpressionParser.expandPolynomial("(100000 * a + 1) ^ 6"))
    }
}

/// 重新进入已完成的课程（恢复草稿）不应再次弹出完成横幅 / 重复发放 XP
final class LessonSessionCompletionTests: XCTestCase {

    @MainActor
    func testRestoringCompletedDraftDoesNotAnnounceCompletion() async throws {
        let lesson = try XCTUnwrap(CurriculumData.lesson(byId: "l4_2"))
        let challenge = try XCTUnwrap({ if case .proof(let c) = lesson.exercise { return c } else { return nil } }())
        let solution = challenge.referenceSolution.joined(separator: "\n")

        // 通过 init 恢复
        let restoredViaInit = LessonSessionViewModel(lesson: lesson, savedDraft: solution)
        XCTAssertTrue(restoredViaInit.evaluation?.isComplete ?? false)
        XCTAssertFalse(restoredViaInit.showCompletionBanner)

        // 通过 restoreDraft 恢复（LessonDetailView.onAppear 路径）
        let session = LessonSessionViewModel(lesson: lesson)
        session.restoreDraft(solution)
        XCTAssertTrue(session.evaluation?.isComplete ?? false)
        XCTAssertFalse(session.showCompletionBanner)

        // 切换语言不应视为新完成
        session.language = .chinese
        XCTAssertFalse(session.showCompletionBanner)

        // 真正编辑：先打破再重新完成 → 才会弹出横幅
        session.undoLastLine()
        XCTAssertFalse(session.showCompletionBanner)
        session.appendTacticLine("  rw [ih]")
        XCTAssertTrue(session.showCompletionBanner)
    }
}
