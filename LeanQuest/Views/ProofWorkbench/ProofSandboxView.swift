import SwiftUI

/// 独立的「证明工坊」沙盒标签页：自由选择经典定理演练场并实时测试 Tactic
public struct ProofSandboxView: View {
    @State private var selectedPresetIndex: Int = 0
    @State private var session: LessonSessionViewModel

    private static let presets: [Lesson] = [
        Lesson(
            id: "sandbox_square",
            chapterId: "sandbox",
            code: "演练 1",
            title: "完全平方公式",
            subtitle: "体验 ring 自动多项式展开引擎",
            estimatedMinutes: 3,
            xpReward: 0,
            tags: ["ring", "多项式"],
            concepts: [],
            exercise: .proof(
                ProofChallenge(
                    theoremName: "square_add",
                    declaration: "theorem square_add (a b : ℕ) : (a + b) * (a + b) = a * a + 2 * a * b + b * b := by",
                    goalDescription: "自由演练：尝试用 `ring` 直接验证多元多项式恒等式。",
                    initialGoal: ProofGoal(
                        hypotheses: [
                            Hypothesis(name: "a", type: "ℕ"),
                            Hypothesis(name: "b", type: "ℕ")
                        ],
                        target: "(a + b) * (a + b) = a * a + 2 * a * b + b * b"
                    ),
                    suggestedTactics: [
                        TacticChip(label: "ring", brief: "自动展开多项式验证恒等"),
                        TacticChip(label: "rfl", brief: "测试：定义相等是否足够？")
                    ],
                    hints: ["由于左右两边不是定义相等，`rfl` 会失败；请使用 `ring`。"],
                    referenceSolution: ["ring"]
                )
            )
        ),
        Lesson(
            id: "sandbox_curry",
            chapterId: "sandbox",
            code: "演练 2",
            title: "柯里化等价定理",
            subtitle: "(P ∧ Q → R) → P → Q → R",
            estimatedMinutes: 4,
            xpReward: 0,
            tags: ["intro", "apply", "constructor"],
            concepts: [],
            exercise: .proof(
                ProofChallenge(
                    theoremName: "curry_demo",
                    declaration: "theorem curry_demo (P Q R : Prop) : (P ∧ Q → R) → P → Q → R := by",
                    goalDescription: "把接收合取的函数转化为柯里化函数：尝试用 `intro`、`apply`、`constructor` 或匿名构造子 `exact h ⟨hp, hq⟩`。",
                    initialGoal: ProofGoal(
                        hypotheses: [
                            Hypothesis(name: "P", type: "Prop"),
                            Hypothesis(name: "Q", type: "Prop"),
                            Hypothesis(name: "R", type: "Prop")
                        ],
                        target: "(P ∧ Q → R) → P → Q → R"
                    ),
                    suggestedTactics: [
                        TacticChip(label: "intro h hp hq", brief: "一次性引入三个前提"),
                        TacticChip(label: "apply h", brief: "将目标 R 归约为 P ∧ Q"),
                        TacticChip(label: "constructor", brief: "拆分 P ∧ Q"),
                        TacticChip(label: "exact hp", brief: "关闭 P"),
                        TacticChip(label: "exact hq", brief: "关闭 Q")
                    ],
                    hints: [
                        "执行 `intro h hp hq` 引入 `h : P ∧ Q → R`、`hp : P` 和 `hq : Q`。",
                        "再执行 `apply h` 后用 `constructor` + `exact hp` + `exact hq`（或直接 `exact ⟨hp, hq⟩`）！"
                    ],
                    referenceSolution: ["intro h hp hq", "apply h", "exact ⟨hp, hq⟩"]
                )
            )
        ),
        Lesson(
            id: "sandbox_zero_add",
            chapterId: "sandbox",
            code: "演练 3",
            title: "自然数归纳：0 + n = n",
            subtitle: "随时重温 Natural Number Game 经典归纳步",
            estimatedMinutes: 5,
            xpReward: 0,
            tags: ["induction", "rw"],
            concepts: [],
            exercise: .proof(
                ProofChallenge(
                    theoremName: "zero_add_sandbox",
                    declaration: "theorem zero_add_sandbox (n : ℕ) : 0 + n = n := by",
                    goalDescription: "对 `n` 做数学归纳，观察 `case zero` 与 `case succ` 的实时变化。",
                    initialGoal: ProofGoal(
                        hypotheses: [Hypothesis(name: "n", type: "ℕ")],
                        target: "0 + n = n"
                    ),
                    suggestedTactics: [
                        TacticChip(label: "induction n", brief: "对自然数 n 归纳"),
                        TacticChip(label: "rfl", brief: "关闭奠基步"),
                        TacticChip(label: "rw [Nat.add_succ]", brief: "提取后继 + 1"),
                        TacticChip(label: "rw [ih]", brief: "应用归纳假设")
                    ],
                    hints: ["`induction n` → `rfl` → `rw [Nat.add_succ]` → `rw [ih]`。"],
                    referenceSolution: ["induction n", "rfl", "rw [Nat.add_succ]", "rw [ih]"]
                )
            )
        ),
        Lesson(
            id: "sandbox_omega",
            chapterId: "sandbox",
            code: "演练 4",
            title: "线性算术自动判定 (omega)",
            subtitle: "对比 rw + ring 与一步 omega 的威力",
            estimatedMinutes: 3,
            xpReward: 0,
            tags: ["omega", "rw", "have"],
            concepts: [],
            exercise: .proof(
                ProofChallenge(
                    theoremName: "linear_omega",
                    declaration: "theorem linear_omega (a b : ℕ) (h : a = b + 3) : a + a = 2 * b + 6 := by",
                    goalDescription: "既可以直接用 `omega` 一步搞定，也可以手动 `rw [h]` 再 `ring` 对比两种风格。",
                    initialGoal: ProofGoal(
                        hypotheses: [
                            Hypothesis(name: "a", type: "ℕ"),
                            Hypothesis(name: "b", type: "ℕ"),
                            Hypothesis(name: "h", type: "a = b + 3")
                        ],
                        target: "a + a = 2 * b + 6"
                    ),
                    suggestedTactics: [
                        TacticChip(label: "omega", brief: "线性算术一步判定"),
                        TacticChip(label: "rw [h]", brief: "把 a 替换为 b + 3"),
                        TacticChip(label: "ring", brief: "展开合并同类项")
                    ],
                    hints: ["直接输入 `omega`，或依次输入 `rw [h]` 和 `ring` 均可证毕。"],
                    referenceSolution: ["omega"]
                )
            )
        )
    ]

    @MainActor
    public init() {
        let initial = Self.presets[0]
        let vm = LessonSessionViewModel(lesson: initial)
        vm.activePhase = .practice
        _session = State(initialValue: vm)
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                // 演练模板选择栏
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(Array(Self.presets.enumerated()), id: \.element.id) { idx, preset in
                            let isSelected = idx == selectedPresetIndex
                            Button {
                                PlatformHaptics.tap()
                                selectedPresetIndex = idx
                                let vm = LessonSessionViewModel(lesson: preset)
                                vm.activePhase = .practice
                                session = vm
                            } label: {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(preset.code)
                                        .font(.caption2.monospaced().weight(.bold))
                                        .foregroundStyle(isSelected ? .white.opacity(0.85) : Color.accentColor)
                                    Text(preset.title)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(isSelected ? .white : .primary)
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(isSelected ? Color.accentColor : Color.cardBackground)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .strokeBorder(Color.primary.opacity(isSelected ? 0 : 0.08), lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 2)
                }

                if let challenge = session.proofChallenge {
                    ProofWorkbenchView(session: session, challenge: challenge)
                }
            }
            .padding()
        }
        .background(Color.surfaceBackground)
        .navigationTitle("证明工坊")
    }
}
