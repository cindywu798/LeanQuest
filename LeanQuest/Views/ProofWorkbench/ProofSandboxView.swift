import SwiftUI

/// Standalone Proof Sandbox tab: experiment freely with classic theorems & live Infoview
public struct ProofSandboxView: View {
    @Environment(AppStore.self) private var store
    @State private var selectedPresetIndex: Int = 0
    @State private var session: LessonSessionViewModel

    private static func presets(for lang: AppLanguage) -> [Lesson] {
        [
            Lesson(
                id: "sandbox_square",
                chapterId: "sandbox",
                code: lang.t("Lab 1", "演练 1"),
                title: lang.t("Square of a Sum", "完全平方公式"),
                subtitle: lang.t("Try the `ring` polynomial expansion engine", "体验 ring 自动多项式展开引擎"),
                estimatedMinutes: 3,
                xpReward: 0,
                tags: ["ring", lang.t("Polynomial", "多项式")],
                concepts: [],
                exercise: .proof(
                    ProofChallenge(
                        theoremName: "square_add",
                        declaration: "theorem square_add (a b : ℕ) : (a + b) * (a + b) = a * a + 2 * a * b + b * b := by",
                        goalDescription: lang.t(
                            "Sandbox: try proving this multivariate polynomial identity in one step with `ring`.",
                            "自由演练：尝试用 `ring` 直接验证多元多项式恒等式。"
                        ),
                        initialGoal: ProofGoal(
                            hypotheses: [
                                Hypothesis(name: "a", type: "ℕ"),
                                Hypothesis(name: "b", type: "ℕ")
                            ],
                            target: "(a + b) * (a + b) = a * a + 2 * a * b + b * b"
                        ),
                        suggestedTactics: [
                            TacticChip(label: "ring", brief: lang.t("Expand & verify polynomial identity", "自动展开多项式验证恒等")),
                            TacticChip(label: "rfl", brief: lang.t("Test: is definitional equality enough?", "测试：定义相等是否足够？"))
                        ],
                        hints: [
                            lang.t("The two sides are not definitionally equal, so `rfl` fails — use `ring`.", "由于左右两边不是定义相等，`rfl` 会失败；请使用 `ring`。")
                        ],
                        referenceSolution: ["ring"]
                    )
                )
            ),
            Lesson(
                id: "sandbox_curry",
                chapterId: "sandbox",
                code: lang.t("Lab 2", "演练 2"),
                title: lang.t("Currying Equivalence", "柯里化等价定理"),
                subtitle: "(P ∧ Q → R) → P → Q → R",
                estimatedMinutes: 4,
                xpReward: 0,
                tags: ["intro", "apply", "constructor"],
                concepts: [],
                exercise: .proof(
                    ProofChallenge(
                        theoremName: "curry_demo",
                        declaration: "theorem curry_demo (P Q R : Prop) : (P ∧ Q → R) → P → Q → R := by",
                        goalDescription: lang.t(
                            "Convert a conjunction function into curried form using `intro`, `apply`, `constructor`, or `exact h ⟨hp, hq⟩`.",
                            "把接收合取的函数转化为柯里化函数：尝试用 `intro`、`apply`、`constructor` 或匿名构造子 `exact h ⟨hp, hq⟩`。"
                        ),
                        initialGoal: ProofGoal(
                            hypotheses: [
                                Hypothesis(name: "P", type: "Prop"),
                                Hypothesis(name: "Q", type: "Prop"),
                                Hypothesis(name: "R", type: "Prop")
                            ],
                            target: "(P ∧ Q → R) → P → Q → R"
                        ),
                        suggestedTactics: [
                            TacticChip(label: "intro h hp hq", brief: lang.t("Introduce all 3 premises", "一次性引入三个前提")),
                            TacticChip(label: "apply h", brief: lang.t("Reduce goal R to P ∧ Q", "将目标 R 归约为 P ∧ Q")),
                            TacticChip(label: "constructor", brief: lang.t("Split P ∧ Q into two goals", "拆分 P ∧ Q")),
                            TacticChip(label: "exact hp", brief: lang.t("Close P", "关闭 P")),
                            TacticChip(label: "exact hq", brief: lang.t("Close Q", "关闭 Q"))
                        ],
                        hints: [
                            lang.t("Run `intro h hp hq` to introduce `h : P ∧ Q → R`, `hp : P`, and `hq : Q`.", "执行 `intro h hp hq` 引入 `h : P ∧ Q → R`、`hp : P` 和 `hq : Q`。"),
                            lang.t("Then `apply h` followed by `constructor` + `exact hp` + `exact hq` (or `exact ⟨hp, hq⟩`)!", "再执行 `apply h` 后用 `constructor` + `exact hp` + `exact hq`（或直接 `exact ⟨hp, hq⟩`）！")
                        ],
                        referenceSolution: ["intro h hp hq", "apply h", "exact ⟨hp, hq⟩"]
                    )
                )
            ),
            Lesson(
                id: "sandbox_zero_add",
                chapterId: "sandbox",
                code: lang.t("Lab 3", "演练 3"),
                title: lang.t("Induction: 0 + n = n", "自然数归纳：0 + n = n"),
                subtitle: lang.t("Revisit the classic Natural Number Game proof", "随时重温 Natural Number Game 经典归纳步"),
                estimatedMinutes: 5,
                xpReward: 0,
                tags: ["induction", "rw"],
                concepts: [],
                exercise: .proof(
                    ProofChallenge(
                        theoremName: "zero_add_sandbox",
                        declaration: "theorem zero_add_sandbox (n : ℕ) : 0 + n = n := by",
                        goalDescription: lang.t(
                            "Induct on `n` and watch `case zero` and `case succ` update live in Infoview.",
                            "对 `n` 做数学归纳，观察 `case zero` 与 `case succ` 的实时变化。"
                        ),
                        initialGoal: ProofGoal(
                            hypotheses: [Hypothesis(name: "n", type: "ℕ")],
                            target: "0 + n = n"
                        ),
                        suggestedTactics: [
                            TacticChip(label: "induction n with", brief: lang.t("Induct on natural number n", "对自然数 n 归纳")),
                            TacticChip(label: "| zero => rfl", brief: lang.t("Close base case", "关闭奠基步")),
                            TacticChip(label: "| succ k ih =>", brief: lang.t("Name the predecessor and the hypothesis", "为前驱与归纳假设命名")),
                            TacticChip(label: "rw [Nat.add_succ]", insertText: "  rw [Nat.add_succ]", brief: lang.t("Pull successor + 1 outside", "提取后继 + 1")),
                            TacticChip(label: "rw [ih]", insertText: "  rw [ih]", brief: lang.t("Apply inductive hypothesis", "应用归纳假设"))
                        ],
                        hints: [
                            lang.t("`induction n with` → `| zero => rfl` → `| succ k ih =>` → `rw [Nat.add_succ]` → `rw [ih]` (without `with`, the hypothesis is the inaccessible `a✝`).", "`induction n with` → `| zero => rfl` → `| succ k ih =>` → `rw [Nat.add_succ]` → `rw [ih]`（不写 `with` 时归纳假设是无法引用的 `a✝`）。")
                        ],
                        referenceSolution: ["induction n with", "| zero => rfl", "| succ k ih =>", "  rw [Nat.add_succ]", "  rw [ih]"]
                    )
                )
            ),
            Lesson(
                id: "sandbox_omega",
                chapterId: "sandbox",
                code: lang.t("Lab 4", "演练 4"),
                title: lang.t("Linear Arithmetic (omega)", "线性算术自动判定 (omega)"),
                subtitle: lang.t("Compare `rw + ring` with one-step `omega`", "对比 rw + ring 与一步 omega 的威力"),
                estimatedMinutes: 3,
                xpReward: 0,
                tags: ["omega", "rw", "have"],
                concepts: [],
                exercise: .proof(
                    ProofChallenge(
                        theoremName: "linear_omega",
                        declaration: "theorem linear_omega (a b : ℕ) (h : a = b + 3) : a + a = 2 * b + 6 := by",
                        goalDescription: lang.t(
                            "Close in one step with `omega`, or try `rw [h]` followed by `ring` to compare both styles.",
                            "既可以直接用 `omega` 一步搞定，也可以手动 `rw [h]` 再 `ring` 对比两种风格。"
                        ),
                        initialGoal: ProofGoal(
                            hypotheses: [
                                Hypothesis(name: "a", type: "ℕ"),
                                Hypothesis(name: "b", type: "ℕ"),
                                Hypothesis(name: "h", type: "a = b + 3")
                            ],
                            target: "a + a = 2 * b + 6"
                        ),
                        suggestedTactics: [
                            TacticChip(label: "omega", brief: lang.t("Decide linear arithmetic in 1 step", "线性算术一步判定")),
                            TacticChip(label: "rw [h]", brief: lang.t("Replace a with b + 3", "把 a 替换为 b + 3")),
                            TacticChip(label: "ring", brief: lang.t("Expand & collect terms", "展开合并同类项"))
                        ],
                        hints: [
                            lang.t("Either `omega` alone, or `rw [h]` followed by `ring`, solves this goal.", "直接输入 `omega`，或依次输入 `rw [h]` 和 `ring` 均可证毕。")
                        ],
                        referenceSolution: ["omega"]
                    )
                )
            )
        ]
    }

    @MainActor
    public init(initialScript: String? = nil) {
        let initial = Self.presets(for: .english)[0]
        let vm = LessonSessionViewModel(lesson: initial, savedDraft: initialScript, language: .english)
        vm.activePhase = .practice
        _session = State(initialValue: vm)
    }

    public var body: some View {
        let lang = store.language
        let activePresets = Self.presets(for: lang)
        let currentPreset = activePresets[min(selectedPresetIndex, activePresets.count - 1)]

        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(Array(activePresets.enumerated()), id: \.element.id) { idx, preset in
                            let isSelected = idx == selectedPresetIndex
                            Button {
                                PlatformHaptics.tap()
                                selectedPresetIndex = idx
                                let vm = LessonSessionViewModel(lesson: preset, language: lang)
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

                if case .proof(let challenge) = currentPreset.exercise {
                    ProofWorkbenchView(session: session, challenge: challenge)
                }
            }
            .padding()
        }
        .background(Color.surfaceBackground)
        .navigationTitle(lang.t("Proof Sandbox", "证明工坊"))
        .onAppear {
            session.language = store.language
        }
        .onChange(of: store.language) { _, newLang in
            session.language = newLang
        }
    }
}
