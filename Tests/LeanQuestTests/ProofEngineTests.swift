import XCTest
@testable import LeanQuest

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

        // 4.3: 单行连续多次重写
        if let lesson = CurriculumData.lesson(byId: "l4_3"),
           case .proof(let challenge) = lesson.exercise {
            let script = """
            induction c
            · rfl
            · rw [Nat.add_succ, Nat.add_succ, Nat.add_succ, ih]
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
}
