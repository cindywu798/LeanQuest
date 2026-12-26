import Foundation

// MARK: - 4 Chapters × 16 Interactive Lean 4 Lessons (English default + Simplified Chinese)

public enum CurriculumData {

    public static var chapters: [Chapter] {
        chapters(for: .english)
    }

    public static var allLessons: [Lesson] {
        allLessons(for: .english)
    }

    public static func chapters(for lang: AppLanguage) -> [Chapter] {
        [
            chapter1(lang),
            chapter2(lang),
            chapter3(lang),
            chapter4(lang)
        ]
    }

    public static func allLessons(for lang: AppLanguage) -> [Lesson] {
        chapters(for: lang).flatMap(\.lessons)
    }

    public static func lesson(byId id: String, language lang: AppLanguage = .english) -> Lesson? {
        allLessons(for: lang).first { $0.id == id }
    }

    public static func nextLesson(after id: String, language lang: AppLanguage = .english) -> Lesson? {
        let list = allLessons(for: lang)
        guard let idx = list.firstIndex(where: { $0.id == id }),
              idx + 1 < list.count else {
            return nil
        }
        return list[idx + 1]
    }

    // MARK: - Chapter 1: Intro to Lean 4 — Types, Functions & Propositions

    private static func chapter1(_ lang: AppLanguage) -> Chapter {
        Chapter(
            id: "ch1",
            number: 1,
            title: lang.t("Intro to Lean 4: Types & Props", "初识 Lean 4：类型与命题"),
            subtitle: lang.t(
                "Explore dependent types, pure functions, Curry-Howard isomorphism & definitional equality",
                "理解依赖类型系统、纯函数定义、Curry-Howard 同构与定义相等"
            ),
            iconName: "cube.transparent",
            accentHex: "#0A84FF",
            difficulty: .beginner,
            lessons: [
                Lesson(
                    id: "l1_1",
                    chapterId: "ch1",
                    code: "1.1",
                    title: lang.t("Everything Has a Type", "一切皆有类型"),
                    subtitle: lang.t("Explore Nat, Bool, and function arrows → with #check", "用 #check 探索 Nat、Bool 与函数箭头 →"),
                    estimatedMinutes: 4,
                    xpReward: 20,
                    tags: ["#check", "Nat", lang.t("Types", "类型系统")],
                    concepts: [
                        ConceptCard(
                            id: "c1_1_1",
                            title: lang.t("Lean 4 Is Both a Language and a Theorem Prover", "Lean 4 既是编程语言，也是定理证明器"),
                            body: lang.t(
                                "In Lean 4, every expression has a strict type, written `value : Type`. Use `#check` to inspect an expression's type and `#eval` to compute its value.",
                                "在 Lean 4 的世界里，每一个表达式都拥有严格的类型，写作 `值 : 类型`。我们可以用 `#check` 指令查看任意表达式的类型，用 `#eval` 计算表达式的值。"
                            ),
                            codeSnippet: """
                            #check 42          -- 42 : Nat
                            #check true        -- true : Bool
                            #check "Lean 4"    -- "Lean 4" : String
                            #eval 2 + 3 * 4    -- 14
                            """,
                            callout: lang.t(
                                "In Lean 4, natural numbers `Nat` can also be written `ℕ` (type \\N to auto-convert).",
                                "Lean 4 中自然数 Nat 也可以写作 ℕ（输入 \\N 即可自动转换）。"
                            )
                        ),
                        ConceptCard(
                            id: "c1_1_2",
                            title: lang.t("Functions Are First-Class (Curried Arrow →)", "函数也是一等公民（柯里化箭头 →）"),
                            body: lang.t(
                                "A function taking `A` and returning `B` has type `A → B`. Multi-argument functions in Lean 4 are curried by default, and `→` is right-associative, so `Nat → Nat → Nat` means `Nat → (Nat → Nat)`.",
                                "输入类型 `A`、输出类型 `B` 的函数，其类型写作 `A → B`。多参数函数在 Lean 4 中默认采用柯里化（Currying），箭头 `→` 是右结合的，所以 `Nat → Nat → Nat` 等价于 `Nat → (Nat → Nat)`。"
                            ),
                            codeSnippet: """
                            #check Nat.add     -- Nat → Nat → Nat
                            #check (Nat.add 3) -- Nat → Nat
                            """,
                            callout: lang.t(
                                "Remember that `→` associates to the right — the exact same rule applies when proving `P → Q → P`!",
                                "记住箭头 `→` 右结合，这在后面证明逻辑蕴含 `P → Q → P` 时完全一致！"
                            )
                        )
                    ],
                    exercise: .quiz(
                        QuizExercise(questions: [
                            QuizQuestion(
                                id: "q1_1_1",
                                prompt: lang.t(
                                    "In Lean 4, `#check Nat.add` has type `Nat → Nat → Nat`. What is the type of `#check (Nat.add 5)`?",
                                    "在 Lean 4 中，`#check Nat.add` 返回的类型是 `Nat → Nat → Nat`。那么 `#check (Nat.add 5)` 的类型是什么？"
                                ),
                                codeContext: """
                                #check Nat.add      -- Nat → Nat → Nat
                                #check (Nat.add 5)  -- ?
                                """,
                                options: [
                                    "Nat → Nat",
                                    "Nat",
                                    "Nat × Nat → Nat",
                                    "Bool"
                                ],
                                correctIndex: 0,
                                explanation: lang.t(
                                    "Because `→` is right-associative, `Nat → (Nat → Nat)` applied to one `Nat` (`5`) returns a function `Nat → Nat` waiting for the second argument.",
                                    "因为 `→` 右结合，`Nat → (Nat → Nat)` 接收一个 `Nat` 参数 `5` 后，返回一个等待第二个 `Nat` 参数的函数 `Nat → Nat`。"
                                )
                            ),
                            QuizQuestion(
                                id: "q1_1_2",
                                prompt: lang.t(
                                    "Which command inspects the type of an expression in Lean 4 without evaluating it?",
                                    "下面哪个指令用于在 Lean 4 中检查表达式的类型，而不实际求值？"
                                ),
                                codeContext: nil,
                                options: [
                                    "#eval",
                                    "#check",
                                    "#print",
                                    "#reduce"
                                ],
                                correctIndex: 1,
                                explanation: lang.t(
                                    "`#check` statically checks an expression's type, whereas `#eval` evaluates it to a result.",
                                    "`#check` 用于静态检查表达式的类型；`#eval` 用于实际运行并输出结果。"
                                )
                            )
                        ])
                    )
                ),
                Lesson(
                    id: "l1_2",
                    chapterId: "ch1",
                    code: "1.2",
                    title: lang.t("Defining Functions & Lambdas", "定义函数与匿名表达式"),
                    subtitle: lang.t("Master def, type annotations & fun / λ expressions", "掌握 def、参数注解与 fun / λ 表达式"),
                    estimatedMinutes: 5,
                    xpReward: 25,
                    tags: ["def", "fun", "λ"],
                    concepts: [
                        ConceptCard(
                            id: "c1_2_1",
                            title: lang.t("Defining Functions with def", "用 def 定义函数"),
                            body: lang.t(
                                "Use `def` to define constants and functions. Parameters go in parentheses with types, the return type follows `:`, and the body follows `:=`.",
                                "使用 `def` 可以定义常量与函数。参数放在圆括号中并注明类型，返回值类型写在冒号 `:` 后，函数体写在 `:=` 之后。"
                            ),
                            codeSnippet: """
                            def addOne (n : ℕ) : ℕ := n + 1

                            #eval addOne 41   -- 42
                            """,
                            callout: lang.t(
                                "Lean 4 functions are pure (no side effects) and must terminate to keep the logic sound.",
                                "Lean 4 的所有函数默认都是纯函数（无副作用）且必须保证停机。"
                            )
                        ),
                        ConceptCard(
                            id: "c1_2_2",
                            title: lang.t("Anonymous Functions: fun and λ", "匿名函数 fun 与 λ"),
                            body: lang.t(
                                "When you don't need a name, write `fun x => ...` (or math-style `λ x => ...`) to construct an anonymous function directly.",
                                "不想给函数起名时，可以用 `fun x => ...`（或者数学风格 `λ x => ...`）来直接构造匿名函数。"
                            ),
                            codeSnippet: """
                            #check fun (x : ℕ) => x * 2   -- ℕ → ℕ
                            #eval (λ x => x + 10) 5       -- 15
                            """
                        )
                    ],
                    exercise: .codeCompletion(
                        CodeCompletionExercise(
                            prompt: lang.t(
                                "Complete the body of `double` so that it takes a natural number `n : ℕ` and returns twice its value.",
                                "请补全函数 `double` 的函数体，使它接收一个自然数 `n : ℕ` 并返回它的两倍。"
                            ),
                            codePrefix: "def double (n : ℕ) : ℕ :=\n  ",
                            codeSuffix: lang.t("\n\n#eval double 21  -- expected: 42", "\n\n#eval double 21  -- 期望输出: 42"),
                            placeholder: lang.t("Enter expression, e.g. n + n or 2 * n", "输入表达式，例如 n + n 或 2 * n"),
                            acceptedAnswers: ["n + n", "2 * n", "n * 2"],
                            chips: ["n + n", "2 * n", "n * 2", "n + 1"],
                            hints: [
                                lang.t("The parameter is named `n` of type `ℕ`.", "函数参数名为 `n`，类型为 `ℕ`。"),
                                lang.t("Twice `n` can be written `n + n` or `2 * n`.", "自然数的两倍可以写成 `n + n` 或 `2 * n`。")
                            ],
                            sampleOutput: "42",
                            explanation: lang.t(
                                "`def double (n : ℕ) : ℕ := n + n` (or `2 * n`) defines the doubling function cleanly—and in Lean 4 you can even prove `double n = 2 * n`!",
                                "`def double (n : ℕ) : ℕ := n + n`（或 `2 * n`）简洁地定义了加倍函数。在 Lean 4 中甚至可以随后定理证明 `double n = 2 * n`！"
                            )
                        )
                    )
                ),
                Lesson(
                    id: "l1_3",
                    chapterId: "ch1",
                    code: "1.3",
                    title: lang.t("Propositions as Types (First Theorem)", "命题即类型（第一条定理）"),
                    subtitle: lang.t("Understand Prop, proof terms & the exact tactic", "理解 Prop、证明项与 exact 策略"),
                    estimatedMinutes: 5,
                    xpReward: 30,
                    tags: ["Prop", "theorem", "exact"],
                    concepts: [
                        ConceptCard(
                            id: "c1_3_1",
                            title: lang.t("Curry-Howard: Propositions Are Types, Proofs Are Programs", "Curry-Howard 同构：命题即类型，证明即程序"),
                            body: lang.t(
                                "Lean 4 unifies programming and mathematical proof:\n• A proposition `P` is a type (of type `Prop`).\n• Constructing a value `hp : P` proves the proposition `P`!",
                                "Lean 4 最迷人的设计在于统一了编程与数学证明：\n• 数学命题 `P` 本身是一种类型（类型为 `Prop`）。\n• 如果你构造出了一个类型为 `P` 的值 `hp : P`，你就证明了命题 `P`！"
                            ),
                            codeSnippet: lang.t(
                                """
                                -- hp is evidence that proposition P holds (a value of type P)
                                theorem id_prop (P : Prop) (hp : P) : P := by
                                  exact hp
                                """,
                                """
                                -- hp 是“命题 P 成立”的证据（类型为 P 的值）
                                theorem id_prop (P : Prop) (hp : P) : P := by
                                  exact hp
                                """
                            ),
                            callout: lang.t(
                                "After `by`, you enter Tactic mode. The Infoview shows your local hypotheses and the goal after `⊢` in real time.",
                                "进入 `by` 之后就是 Tactic（策略）模式，Infoview 会实时展示你的上下文假设与 `⊢` 后的待证目标。"
                            )
                        )
                    ],
                    exercise: .proof(
                        ProofChallenge(
                            theoremName: "id_prop",
                            declaration: "theorem id_prop (P : Prop) (hp : P) : P := by",
                            goalDescription: lang.t(
                                "Given hypothesis `hp : P`, use `exact` to submit it directly and complete your first Lean 4 theorem!",
                                "已知假设 `hp : P`，请用 `exact` 策略直接提交该证明项，完成你的第一条 Lean 4 定理！"
                            ),
                            initialGoal: ProofGoal(
                                hypotheses: [
                                    Hypothesis(name: "P", type: "Prop"),
                                    Hypothesis(name: "hp", type: "P")
                                ],
                                target: "P"
                            ),
                            suggestedTactics: [
                                TacticChip(label: "exact hp", brief: lang.t("Close goal with hypothesis hp", "直接用假设 hp 关闭目标")),
                                TacticChip(label: "assumption", brief: lang.t("Auto-match a context hypothesis", "自动在上下文查找匹配假设"))
                            ],
                            hints: [
                                lang.t("Look at the Infoview above: you have `hp : P`, and the goal `⊢ P` matches it identically.", "观察上方 Infoview：假设里有 `hp : P`，待证目标 `⊢ P` 与之一模一样。"),
                                lang.t("Enter `exact hp` to submit `hp` as the proof.", "输入 `exact hp` 即可将 `hp` 作为证明提交。")
                            ],
                            referenceSolution: ["exact hp"]
                        )
                    )
                ),
                Lesson(
                    id: "l1_4",
                    chapterId: "ch1",
                    code: "1.4",
                    title: lang.t("Equality & Reflexivity (rfl)", "相等的本质与 rfl"),
                    subtitle: lang.t("Understand reflexivity & definitional equality", "理解反射性与定义相等（Definitional Equality）"),
                    estimatedMinutes: 5,
                    xpReward: 30,
                    tags: ["rfl", lang.t("DefEq", "定义相等"), "Nat"],
                    concepts: [
                        ConceptCard(
                            id: "c1_4_1",
                            title: lang.t("rfl: Definitionally Identical Sides", "rfl：定义上完全相同的两边"),
                            body: lang.t(
                                "`rfl` (reflexivity) proves any equality whose two sides reduce to the exact same expression by computation or unfolding definitions, such as `2 + 3 = 5` or `x = x`.",
                                "`rfl`（reflexivity，自反性）可以证明一切“经计算/展开定义后两边完全一致”的等式，例如 `2 + 3 = 5` 或 `x = x`。"
                            ),
                            codeSnippet: """
                            example : 2 + 3 = 5 := by
                              rfl
                            """
                        ),
                        ConceptCard(
                            id: "c1_4_2",
                            title: lang.t("Why Does `n + 0 = n` Close with rfl?", "Lean 4 中 `n + 0 = n` 为什么也能直接 rfl？"),
                            body: lang.t(
                                "In Lean 4's standard library, `Nat.add` recurses on its second argument:\n`Nat.add n 0 = n`\nSo `n + 0` reduces directly to `n` by definition, and `rfl` finishes it in one step! (By contrast, `0 + n = n` does NOT—you'll prove it by induction in Chapter 4!)",
                                "Lean 4 标准库中，自然数加法 `Nat.add` 是对第二个参数做递归定义的：\n`Nat.add n 0 = n`\n因此 `n + 0` 按定义直接化简为 `n`，一步 `rfl` 就能证毕！（但反过来 `0 + n = n` 却不行，第 4 章你会亲自用归纳法证明它！）"
                            ),
                            callout: lang.t(
                                "Understanding how operations are defined under the hood is a superpower in Lean 4.",
                                "这就是为什么在 Lean 4 中理解底层定义非常关键。"
                            )
                        )
                    ],
                    exercise: .proof(
                        ProofChallenge(
                            theoremName: "add_zero_def",
                            declaration: "theorem add_zero_def (n : ℕ) : n + 0 = n := by",
                            goalDescription: lang.t(
                                "Use definitional equality of `Nat.add` in Lean 4 to close the goal in one line.",
                                "利用 Lean 4 中 `Nat.add` 的定义相等性质，一行关闭等式目标。"
                            ),
                            initialGoal: ProofGoal(
                                hypotheses: [
                                    Hypothesis(name: "n", type: "ℕ")
                                ],
                                target: "n + 0 = n"
                            ),
                            suggestedTactics: [
                                TacticChip(label: "rfl", brief: lang.t("Close by definitional equality", "定义相等直接证毕")),
                                TacticChip(label: "simp", brief: lang.t("Apply standard simp lemmas", "使用默认化简规则"))
                            ],
                            hints: [
                                lang.t("`n + 0` reduces definitionally to `n` in Lean 4.", "`n + 0` 在 Lean 4 中按定义直接化简为 `n`。"),
                                lang.t("Enter `rfl` to close the goal!", "输入 `rfl` 即可关闭该目标！")
                            ],
                            referenceSolution: ["rfl"]
                        )
                    )
                )
            ]
        )
    }

    // MARK: - Chapter 2: Propositional Logic & Core Tactics

    private static func chapter2(_ lang: AppLanguage) -> Chapter {
        Chapter(
            id: "ch2",
            number: 2,
            title: lang.t("Propositional Logic & Core Tactics", "命题逻辑与核心 Tactics"),
            subtitle: lang.t(
                "Master intro, apply, constructor, and cases for implications, ∧, and ∨",
                "掌握 intro、apply、constructor、cases，玩转蕴含、与、或"
            ),
            iconName: "point.3.connected.trianglepath.dotted",
            accentHex: "#5E5CE6",
            difficulty: .elementary,
            lessons: [
                Lesson(
                    id: "l2_1",
                    chapterId: "ch2",
                    code: "2.1",
                    title: lang.t("Implication Introduction: intro", "蕴含引入：intro"),
                    subtitle: lang.t("Move premises from the goal into the context", "把目标里的假设移到上下文中"),
                    estimatedMinutes: 5,
                    xpReward: 35,
                    tags: ["intro", "→", "exact"],
                    concepts: [
                        ConceptCard(
                            id: "c2_1_1",
                            title: lang.t("How Do You Prove `P → Q`?", "如何证明 `P → Q`？"),
                            body: lang.t(
                                "To prove \"if `P` then `Q`\", assume `P` holds and then prove `Q`. In Lean 4, `intro hp` moves `P` into the context named `hp`, simplifying the goal to `Q`.",
                                "要证明“如果 `P` 成立，那么 `Q` 成立”，自然思路是先假设 `P` 成立，再去证 `Q`。在 Lean 4 中，`intro hp` 会把箭头左侧的 `P` 收入上下文并命名为 `hp`，目标随之化简为 `Q`。"
                            ),
                            codeSnippet: lang.t(
                                """
                                example (P : Prop) : P → P := by
                                  intro hp   -- adds hp : P, goal becomes ⊢ P
                                  exact hp
                                """,
                                """
                                example (P : Prop) : P → P := by
                                  intro hp   -- 上下文新增 hp : P，目标变为 ⊢ P
                                  exact hp
                                """
                            ),
                            callout: lang.t(
                                "`intro hp hq` introduces multiple premises in a single line!",
                                "`intro hp hq` 可以一次性连续引入多个前提！"
                            )
                        )
                    ],
                    exercise: .proof(
                        ProofChallenge(
                            theoremName: "imp_const",
                            declaration: "theorem imp_const (P Q : Prop) : P → Q → P := by",
                            goalDescription: lang.t(
                                "Introduce both premises `hp : P` and `hq : Q`, then finish the proof.",
                                "连续引入前提 `hp : P` 和 `hq : Q`，然后完成证明。"
                            ),
                            initialGoal: ProofGoal(
                                hypotheses: [
                                    Hypothesis(name: "P", type: "Prop"),
                                    Hypothesis(name: "Q", type: "Prop")
                                ],
                                target: "P → Q → P"
                            ),
                            suggestedTactics: [
                                TacticChip(label: "intro hp", brief: lang.t("Introduce hp : P", "引入前提 hp : P")),
                                TacticChip(label: "intro hq", brief: lang.t("Introduce hq : Q", "引入前提 hq : Q")),
                                TacticChip(label: "intro hp hq", brief: lang.t("Introduce both premises at once", "一次性引入两个前提")),
                                TacticChip(label: "exact hp", brief: lang.t("Submit proof hp", "提交证明 hp"))
                            ],
                            hints: [
                                lang.t("`P → Q → P` is right-associative: `P → (Q → P)`.", "目标 `P → Q → P` 是右结合的，即 `P → (Q → P)`。"),
                                lang.t("Run `intro hp hq` (or `intro hp` followed by `intro hq`).", "先执行 `intro hp hq`（或分两行 `intro hp` 和 `intro hq`）。"),
                                lang.t("Now the goal is `⊢ P` — close it with `exact hp`!", "此时目标变为 `⊢ P`，使用 `exact hp` 即可完结！")
                            ],
                            referenceSolution: ["intro hp hq", "exact hp"]
                        )
                    )
                ),
                Lesson(
                    id: "l2_2",
                    chapterId: "ch2",
                    code: "2.2",
                    title: lang.t("Backward Reasoning: apply", "逆向推理：apply"),
                    subtitle: lang.t("Work backward from the conclusion to its premise", "从待证结论倒推所需前提"),
                    estimatedMinutes: 6,
                    xpReward: 40,
                    tags: ["apply", lang.t("Backward", "逆向推理"), "Modus Ponens"],
                    concepts: [
                        ConceptCard(
                            id: "c2_2_1",
                            title: lang.t("Working Backward with apply", "倒推思维的利器：apply"),
                            body: lang.t(
                                "Suppose your goal is `R` and you have `h2 : Q → R`. Running `apply h2` tells Lean 4 \"proving `Q` is enough to get `R`\", replacing the current goal with `⊢ Q`!",
                                "假如你要证明 `R`，手上有一条蕴含假设 `h2 : Q → R`。执行 `apply h2` 后，Lean 4 明白“只要证明了 `Q` 就能推出 `R`”，于是把当前目标替换为 `⊢ Q`！"
                            ),
                            codeSnippet: lang.t(
                                """
                                -- Goal: ⊢ R, with h2 : Q → R
                                apply h2   -- Goal immediately becomes ⊢ Q
                                """,
                                """
                                -- 目标: ⊢ R，假设 h2 : Q → R
                                apply h2   -- 目标瞬间变为 ⊢ Q
                                """
                            ),
                            callout: lang.t(
                                "You could also write `exact h2 (h1 hp)`, but `apply` scales cleanly in multi-step proofs.",
                                "向前推导也可以用 `exact h2 (h1 hp)`，但 `apply` 在复杂多步证明中更清晰直观。"
                            )
                        )
                    ],
                    exercise: .proof(
                        ProofChallenge(
                            theoremName: "imp_chain",
                            declaration: "theorem imp_chain (P Q R : Prop) (hp : P) (h1 : P → Q) (h2 : Q → R) : R := by",
                            goalDescription: lang.t(
                                "Use `apply` to reason backward from `R` all the way to `hp : P`.",
                                "运用 `apply` 从目标 `R` 逐步倒推回已知前提 `hp : P`。"
                            ),
                            initialGoal: ProofGoal(
                                hypotheses: [
                                    Hypothesis(name: "P", type: "Prop"),
                                    Hypothesis(name: "Q", type: "Prop"),
                                    Hypothesis(name: "R", type: "Prop"),
                                    Hypothesis(name: "hp", type: "P"),
                                    Hypothesis(name: "h1", type: "P → Q"),
                                    Hypothesis(name: "h2", type: "Q → R")
                                ],
                                target: "R"
                            ),
                            suggestedTactics: [
                                TacticChip(label: "apply h2", brief: lang.t("Reduce goal R to Q", "从 R 倒推到 Q")),
                                TacticChip(label: "apply h1", brief: lang.t("Reduce goal Q to P", "从 Q 倒推到 P")),
                                TacticChip(label: "exact hp", brief: lang.t("Close P using hp", "用 hp 关闭目标 P"))
                            ],
                            hints: [
                                lang.t("To prove `R`, find the hypothesis ending in `R`: `h2 : Q → R`.", "要证 `R`，看哪条假设的箭头右边是 `R`？答案是 `h2 : Q → R`。"),
                                lang.t("Run `apply h2` to get `⊢ Q`, then `apply h1` to get `⊢ P`.", "执行 `apply h2` 后目标变为 `⊢ Q`，再执行 `apply h1` 把目标变成 `⊢ P`。"),
                                lang.t("Finish with `exact hp`!", "最后 `exact hp` 即可证毕！")
                            ],
                            referenceSolution: ["apply h2", "apply h1", "exact hp"]
                        )
                    )
                ),
                Lesson(
                    id: "l2_3",
                    chapterId: "ch2",
                    code: "2.3",
                    title: lang.t("Conjunction (∧): Split & Build", "逻辑与（∧）：拆解与构造"),
                    subtitle: lang.t("Unpack with rcases / obtain, build with constructor", "用 rcases / obtain 拆假设，用 constructor 裂目标"),
                    estimatedMinutes: 7,
                    xpReward: 45,
                    tags: ["∧", "constructor", "rcases"],
                    concepts: [
                        ConceptCard(
                            id: "c2_3_1",
                            title: lang.t("Destructuring Conjunctions: rcases / obtain", "拆解合取假设：rcases / obtain"),
                            body: lang.t(
                                "When you have `h : P ∧ Q`, use `rcases h with ⟨hp, hq⟩` (or core syntax `obtain ⟨hp, hq⟩ := h`) to split it into two separate hypotheses `hp : P` and `hq : Q`.",
                                "当上下文中有 `h : P ∧ Q` 时，使用 `rcases h with ⟨hp, hq⟩`（或 Lean 4 核心语法 `obtain ⟨hp, hq⟩ := h`）可以把它拆成两条独立假设 `hp : P` 和 `hq : Q`。"
                            ),
                            codeSnippet: lang.t(
                                """
                                rcases h with ⟨hp, hq⟩
                                -- Context now has both hp : P and hq : Q
                                """,
                                """
                                rcases h with ⟨hp, hq⟩
                                -- 上下文现在同时拥有 hp : P 和 hq : Q
                                """
                            ),
                            callout: lang.t(
                                "Insert angle brackets `⟨` `⟩` with one tap from the symbol toolbar below (or type \\< and \\>).",
                                "尖括号 `⟨` `⟩` 可通过底部符号键盘栏一键输入（桌面端用 \\< 和 \\>）。"
                            )
                        ),
                        ConceptCard(
                            id: "c2_3_2",
                            title: lang.t("Building a Conjunction Goal: constructor", "构造合取目标：constructor"),
                            body: lang.t(
                                "When the goal is `⊢ Q ∧ P`, `constructor` splits it into `case left` (`⊢ Q`) and `case right` (`⊢ P`) so you can prove each side in turn.",
                                "当目标形如 `⊢ Q ∧ P` 时，执行 `constructor` 会将目标分裂成两个子目标：`case left`（`⊢ Q`）与 `case right`（`⊢ P`），逐一证明即可！"
                            ),
                            codeSnippet: lang.t(
                                """
                                constructor
                                · exact hq   -- prove left goal
                                · exact hp   -- prove right goal
                                """,
                                """
                                constructor
                                · exact hq   -- 证完左目标
                                · exact hp   -- 证完右目标
                                """
                            )
                        )
                    ],
                    exercise: .proof(
                        ProofChallenge(
                            theoremName: "and_comm_demo",
                            declaration: "theorem and_comm_demo (P Q : Prop) : P ∧ Q → Q ∧ P := by",
                            goalDescription: lang.t(
                                "Prove commutativity of ∧: introduce and unpack `P ∧ Q`, then use `constructor` to prove `Q` and `P`.",
                                "证明逻辑与的交换律：先引入并拆解 `P ∧ Q`，再用 `constructor` 分别证明 `Q` 和 `P`。"
                            ),
                            initialGoal: ProofGoal(
                                hypotheses: [
                                    Hypothesis(name: "P", type: "Prop"),
                                    Hypothesis(name: "Q", type: "Prop")
                                ],
                                target: "P ∧ Q → Q ∧ P"
                            ),
                            suggestedTactics: [
                                TacticChip(label: "intro h", brief: lang.t("Introduce h : P ∧ Q", "引入 h : P ∧ Q")),
                                TacticChip(label: "rcases h with ⟨hp, hq⟩", brief: lang.t("Unpack h into hp and hq", "将合取拆分为 hp 与 hq")),
                                TacticChip(label: "constructor", brief: lang.t("Split Q ∧ P into two goals", "将目标 Q ∧ P 拆为两子目标")),
                                TacticChip(label: "exact hq", brief: lang.t("Close subgoal Q", "关闭子目标 Q")),
                                TacticChip(label: "exact hp", brief: lang.t("Close subgoal P", "关闭子目标 P"))
                            ],
                            hints: [
                                lang.t("Step 1: `intro h` brings `h : P ∧ Q` into context.", "第 1 步：`intro h` 引入 `h : P ∧ Q`。"),
                                lang.t("Step 2: `rcases h with ⟨hp, hq⟩` produces `hp : P` and `hq : Q`.", "第 2 步：`rcases h with ⟨hp, hq⟩` 得到 `hp : P` 和 `hq : Q`。"),
                                lang.t("Step 3: `constructor` splits into `Q` and `P`, then `exact hq` and `exact hp`!", "第 3 步：`constructor` 拆分为 `Q` 和 `P`，再依次 `exact hq` 和 `exact hp`！")
                            ],
                            referenceSolution: [
                                "intro h",
                                "rcases h with ⟨hp, hq⟩",
                                "constructor",
                                "exact hq",
                                "exact hp"
                            ],
                            usesMathlibNote: lang.t(
                                "Note: `rcases` is from Mathlib; in pure Lean 4 core you can also use `obtain ⟨hp, hq⟩ := h` or `cases h`.",
                                "提示：rcases 是 Mathlib 扩展；在纯 Lean 4 核心中也可用 `obtain ⟨hp, hq⟩ := h` 或 `cases h`。"
                            )
                        )
                    )
                ),
                Lesson(
                    id: "l2_4",
                    chapterId: "ch2",
                    code: "2.4",
                    title: lang.t("Disjunction (∨): Case Analysis", "逻辑或（∨）：分情况讨论"),
                    subtitle: lang.t("Split hypotheses with cases, pick branches with left / right", "用 cases 分类讨论，用 left / right 选择分支"),
                    estimatedMinutes: 7,
                    xpReward: 45,
                    tags: ["∨", "cases", "left", "right"],
                    concepts: [
                        ConceptCard(
                            id: "c2_4_1",
                            title: lang.t("Proving `A ∨ B`: Choose One Side (left / right)", "证明 `A ∨ B`：二选一（left / right）"),
                            body: lang.t(
                                "To prove a disjunction `⊢ Q ∨ P`, you only need to prove one side! `left` commits to proving `Q`; `right` commits to proving `P`.",
                                "要证明析取目标 `⊢ Q ∨ P`，你只需证明其中之一即可！`left` 选择证左侧 `Q`，`right` 选择证右侧 `P`。"
                            ),
                            codeSnippet: lang.t(
                                """
                                -- Goal: ⊢ Q ∨ P, with hp : P
                                right      -- choose the right branch P
                                exact hp
                                """,
                                """
                                -- 目标: ⊢ Q ∨ P，假设 hp : P
                                right      -- 决定证明右侧 P
                                exact hp
                                """
                            )
                        ),
                        ConceptCard(
                            id: "c2_4_2",
                            title: lang.t("Using `P ∨ Q`: Case Analysis (cases / rcases)", "使用 `P ∨ Q`：分情况讨论（cases / rcases）"),
                            body: lang.t(
                                "Given `h : P ∨ Q`, you don't know whether `P` or `Q` holds—so split into two cases with `rcases h with hp | hq` (or `cases h`) and prove the goal in both branches.",
                                "如果假设是 `h : P ∨ Q`，你不知道究竟是 `P` 成立还是 `Q` 成立，因此需要 `rcases h with hp | hq`（或 `cases h`）分成两个分支分别完成证明。"
                            ),
                            callout: lang.t(
                                "Watch the Infoview goal badge: once you close `case inl`, Lean 4 automatically advances to `case inr`!",
                                "观察 Infoview 中的多目标计数器：当有两个分支时，先关闭 `case inl`，Lean 4 会自动切换到 `case inr`！"
                            )
                        )
                    ],
                    exercise: .proof(
                        ProofChallenge(
                            theoremName: "or_comm_demo",
                            declaration: "theorem or_comm_demo (P Q : Prop) : P ∨ Q → Q ∨ P := by",
                            goalDescription: lang.t(
                                "Prove commutativity of ∨: introduce `h : P ∨ Q`, split into two cases, and close each branch with `right` / `left`.",
                                "证明逻辑或的交换律：引入 `h : P ∨ Q` 后分类讨论，在两个分支中分别用 `right` 和 `left` 完成证明。"
                            ),
                            initialGoal: ProofGoal(
                                hypotheses: [
                                    Hypothesis(name: "P", type: "Prop"),
                                    Hypothesis(name: "Q", type: "Prop")
                                ],
                                target: "P ∨ Q → Q ∨ P"
                            ),
                            suggestedTactics: [
                                TacticChip(label: "intro h", brief: lang.t("Introduce h : P ∨ Q", "引入 h : P ∨ Q")),
                                TacticChip(label: "rcases h with hp | hq", brief: lang.t("Split into P and Q branches", "按 P 或 Q 分成两个分支")),
                                TacticChip(label: "right", brief: lang.t("Choose right branch P of Q ∨ P", "选择证明 Q ∨ P 的右侧 P")),
                                TacticChip(label: "left", brief: lang.t("Choose left branch Q of Q ∨ P", "选择证明 Q ∨ P 的左侧 Q")),
                                TacticChip(label: "exact hp", brief: lang.t("Close goal with hp", "用 hp 关闭目标")),
                                TacticChip(label: "exact hq", brief: lang.t("Close goal with hq", "用 hq 关闭目标"))
                            ],
                            hints: [
                                lang.t("Start with `intro h`, then `rcases h with hp | hq` to create `case inl` (`hp : P`) and `case inr` (`hq : Q`).", "先 `intro h`，再用 `rcases h with hp | hq` 分出 `case inl`（有 `hp : P`）和 `case inr`（有 `hq : Q`）。"),
                                lang.t("In `case inl`, you have `hp : P`, so pick `right` on `⊢ Q ∨ P` and then `exact hp`.", "在第一个分支 `case inl` 中手头有 `hp : P`，所以对 `⊢ Q ∨ P` 先执行 `right`，再 `exact hp`。"),
                                lang.t("In `case inr`, you have `hq : Q`, so run `left` followed by `exact hq`!", "切换到第二个分支 `case inr` 后，有 `hq : Q`，执行 `left` 再 `exact hq`！")
                            ],
                            referenceSolution: [
                                "intro h",
                                "rcases h with hp | hq",
                                "right",
                                "exact hp",
                                "left",
                                "exact hq"
                            ]
                        )
                    )
                )
            ]
        )
    }

    // MARK: - Chapter 3: Equivalence, Negation & Quantifiers

    private static func chapter3(_ lang: AppLanguage) -> Chapter {
        Chapter(
            id: "ch3",
            number: 3,
            title: lang.t("Equivalence, Negation & Quantifiers", "等价、否定与量词"),
            subtitle: lang.t(
                "Conquer iff ↔, negation ¬, universal ∀, and existential ∃",
                "攻克双向等价 ↔、否定 ¬、全称 ∀ 与存在量词 ∃"
            ),
            iconName: "function",
            accentHex: "#AF52DE",
            difficulty: .intermediate,
            lessons: [
                Lesson(
                    id: "l3_1",
                    chapterId: "ch3",
                    code: "3.1",
                    title: lang.t("Biconditional Equivalence (↔)", "双向等价（↔）"),
                    subtitle: lang.t("Split ↔ into forward and backward implications with constructor", "用 constructor 拆解为正向与反向蕴含"),
                    estimatedMinutes: 7,
                    xpReward: 50,
                    tags: ["↔", "constructor", lang.t("Symmetry", "对称性")],
                    concepts: [
                        ConceptCard(
                            id: "c3_1_1",
                            title: lang.t("If and Only If: `P ↔ Q`", "当且仅当 `P ↔ Q`"),
                            body: lang.t(
                                "`P ↔ Q` is `(P → Q) ∧ (Q → P)`. Whenever you see `⊢ A ↔ B`, use `constructor` to split it into forward `case mp` (`A → B`) and reverse `case mpr` (`B → A`).",
                                "`P ↔ Q` 本质上是 `(P → Q) ∧ (Q → P)`。因此遇到 `⊢ A ↔ B`，第一反应就是 `constructor`，它会拆出正向 `case mp` (`A → B`) 和反向 `case mpr` (`B → A`)。"
                            ),
                            codeSnippet: """
                            theorem iff_self_demo (P : Prop) : P ↔ P := by
                              constructor
                              · intro h; exact h
                              · intro h; exact h
                            """
                        )
                    ],
                    exercise: .proof(
                        ProofChallenge(
                            theoremName: "and_comm_iff",
                            declaration: "theorem and_comm_iff (P Q : Prop) : P ∧ Q ↔ Q ∧ P := by",
                            goalDescription: lang.t(
                                "Use `constructor` to split the biconditional into two directions and prove each side.",
                                "用 `constructor` 将双向等价拆分为两个方向，并分别证明交换律。"
                            ),
                            initialGoal: ProofGoal(
                                hypotheses: [
                                    Hypothesis(name: "P", type: "Prop"),
                                    Hypothesis(name: "Q", type: "Prop")
                                ],
                                target: "P ∧ Q ↔ Q ∧ P"
                            ),
                            suggestedTactics: [
                                TacticChip(label: "constructor", brief: lang.t("Split ↔ or ∧ goal", "拆分等价或合取")),
                                TacticChip(label: "intro h", brief: lang.t("Introduce implication premise", "引入蕴含前提")),
                                TacticChip(label: "rcases h with ⟨hp, hq⟩", brief: lang.t("Unpack P ∧ Q", "拆解 P ∧ Q")),
                                TacticChip(label: "rcases h with ⟨hq, hp⟩", brief: lang.t("Unpack Q ∧ P", "拆解 Q ∧ P")),
                                TacticChip(label: "exact ⟨hq, hp⟩", brief: lang.t("Construct Q ∧ P directly", "直接构造 Q ∧ P")),
                                TacticChip(label: "exact ⟨hp, hq⟩", brief: lang.t("Construct P ∧ Q directly", "直接构造 P ∧ Q"))
                            ],
                            hints: [
                                lang.t("Start with `constructor` to get `case mp: P ∧ Q → Q ∧ P` and `case mpr: Q ∧ P → P ∧ Q`.", "先用 `constructor` 得到 `case mp: P ∧ Q → Q ∧ P` 和 `case mpr: Q ∧ P → P ∧ Q`。"),
                                lang.t("Pro tip: after unpacking `hp` and `hq`, `exact ⟨hq, hp⟩` constructs `Q ∧ P` in one line!", "小技巧：在拆出 `hp` 和 `hq` 后，可以直接写 `exact ⟨hq, hp⟩` 一步构造合取证明！"),
                                lang.t("Finish the other direction similarly: `intro h`, `rcases h with ⟨hq, hp⟩`, `exact ⟨hp, hq⟩`.", "另一侧同理：`intro h`、`rcases h with ⟨hq, hp⟩`、`exact ⟨hp, hq⟩`。")
                            ],
                            referenceSolution: [
                                "constructor",
                                "intro h",
                                "rcases h with ⟨hp, hq⟩",
                                "exact ⟨hq, hp⟩",
                                "intro h",
                                "rcases h with ⟨hq, hp⟩",
                                "exact ⟨hp, hq⟩"
                            ]
                        )
                    )
                ),
                Lesson(
                    id: "l3_2",
                    chapterId: "ch3",
                    code: "3.2",
                    title: lang.t("Negation (¬) & Contradiction", "否定（¬）与矛盾推导"),
                    subtitle: lang.t("Understand ¬ P as P → False and master contradiction", "理解 ¬ P 即 P → False，掌握 contradiction"),
                    estimatedMinutes: 6,
                    xpReward: 50,
                    tags: ["¬", "False", "contradiction"],
                    concepts: [
                        ConceptCard(
                            id: "c3_2_1",
                            title: lang.t("Negation Is Simply `P → False`", "否定不是神秘符号，而是 `P → False`"),
                            body: lang.t(
                                "In intuitionistic type theory and Lean 4, `¬ P` is defined as `P → False`. Therefore:\n• To prove `⊢ ¬ P`, run `intro hp` and your goal becomes `⊢ False`!\n• If you have both `hp : P` and `hnp : ¬ P`, either run `apply hnp; exact hp` or close immediately with `contradiction`!",
                                "在直觉主义类型论与 Lean 4 中，`¬ P` 直接定义为 `P → False`。因此：\n• 要证明 `⊢ ¬ P`，只需 `intro hp`，目标就变成 `⊢ False`！\n• 如果手上同时拥有 `hp : P` 和 `hnp : ¬ P`，既可以 `apply hnp; exact hp`，也可以直接用 `contradiction` 一步关闭！"
                            ),
                            codeSnippet: """
                            theorem not_not_intro (P : Prop) : P → ¬ ¬ P := by
                              intro hp hnp
                              apply hnp
                              exact hp
                            """,
                            callout: lang.t(
                                "`exfalso` switches any goal to `⊢ False` (from falsehood, anything follows).",
                                "`exfalso` 可以把任意目标切换为 `⊢ False`（由假可推出一切）。"
                            )
                        )
                    ],
                    exercise: .proof(
                        ProofChallenge(
                            theoremName: "not_not_intro",
                            declaration: "theorem not_not_intro (P : Prop) : P → ¬ ¬ P := by",
                            goalDescription: lang.t(
                                "Introduce `hp : P` and `hnp : ¬ P`, then derive `False` from the contradiction.",
                                "引入 `hp : P` 与 `hnp : ¬ P`，从二者导出矛盾 `False`。"
                            ),
                            initialGoal: ProofGoal(
                                hypotheses: [
                                    Hypothesis(name: "P", type: "Prop")
                                ],
                                target: "P → ¬ ¬ P"
                            ),
                            suggestedTactics: [
                                TacticChip(label: "intro hp", brief: lang.t("Introduce hp : P", "引入 hp : P")),
                                TacticChip(label: "intro hnp", brief: lang.t("Unfold outer ¬, introduce hnp : ¬ P", "展开外层否定，引入 hnp : ¬ P")),
                                TacticChip(label: "apply hnp", brief: lang.t("Reduce False to proving P", "将 False 归约为证明 P")),
                                TacticChip(label: "exact hp", brief: lang.t("Close P with hp", "用 hp 关闭 P")),
                                TacticChip(label: "contradiction", brief: lang.t("Close directly from contradiction", "从矛盾假设直接闭环"))
                            ],
                            hints: [
                                lang.t("Step 1: `intro hp` simplifies the goal to `⊢ ¬ ¬ P`.", "第一步 `intro hp` 后目标变为 `⊢ ¬ ¬ P`。"),
                                lang.t("Since `¬ (¬ P)` means `(¬ P) → False`, `intro hnp` gives `⊢ False`.", "因为 `¬ (¬ P)` 就是 `(¬ P) → False`，再执行 `intro hnp` 后目标变为 `⊢ False`。"),
                                lang.t("Now you have both `hp : P` and `hnp : ¬ P` — use `apply hnp` + `exact hp` or `contradiction`!", "此时上下文同时有 `hp : P` 与 `hnp : ¬ P`，使用 `apply hnp` + `exact hp` 或直接 `contradiction` 均可通关！")
                            ],
                            referenceSolution: [
                                "intro hp",
                                "intro hnp",
                                "apply hnp",
                                "exact hp"
                            ]
                        )
                    )
                ),
                Lesson(
                    id: "l3_3",
                    chapterId: "ch3",
                    code: "3.3",
                    title: lang.t("Universal Quantifier (∀)", "全称量词（∀）"),
                    subtitle: lang.t("Introduce arbitrary elements with intro & instantiate ∀", "用 intro 任取元素，将全称假设实例化"),
                    estimatedMinutes: 6,
                    xpReward: 55,
                    tags: ["∀", lang.t("Pi Types", "依赖函数"), "apply"],
                    concepts: [
                        ConceptCard(
                            id: "c3_3_1",
                            title: lang.t("Unifying `∀` and `intro`", "全称量词 `∀` 与 `intro` 的统一"),
                            body: lang.t(
                                "To prove \"for all `x`, `Q x` holds\", let `x` be arbitrary—using the exact same `intro x` tactic! To use a universal hypothesis `hp : ∀ x, P x`, apply it like a function: `hp x` is a proof of `P x`.",
                                "要证明“对任意 `x`，`Q x` 成立”，只需说“任取一个 `x`”，在 Lean 4 中用的依然是 `intro x`！而要使用全称假设 `hp : ∀ x, P x`，只需像调用函数一样传入 `x`：`hp x` 就是一个 `P x` 的证明。"
                            ),
                            codeSnippet: lang.t(
                                """
                                -- With hp : ∀ x, P x and x : α
                                exact hp x   -- instantiate universal hypothesis at x
                                """,
                                """
                                -- hp : ∀ x, P x 且 x : α
                                exact hp x   -- 将全称假设实例化到具体元素 x
                                """
                            ),
                            callout: lang.t(
                                "In dependent type theory, `→` is simply a non-dependent special case of `∀`!",
                                "在依赖类型论中，`→` 其实就是不依赖变量值的特殊 `∀`！"
                            )
                        )
                    ],
                    exercise: .proof(
                        ProofChallenge(
                            theoremName: "forall_imp",
                            declaration: "theorem forall_imp (α : Type) (P Q : α → Prop) (h : ∀ x, P x → Q x) (hp : ∀ x, P x) : ∀ x, Q x := by",
                            goalDescription: lang.t(
                                "Introduce an arbitrary `x : α` and combine the two universal hypotheses to derive `Q x`.",
                                "任取元素 `x : α`，结合两个全称假设推导 `Q x`。"
                            ),
                            initialGoal: ProofGoal(
                                hypotheses: [
                                    Hypothesis(name: "α", type: "Type"),
                                    Hypothesis(name: "P", type: "α → Prop"),
                                    Hypothesis(name: "Q", type: "α → Prop"),
                                    Hypothesis(name: "h", type: "∀ x, P x → Q x"),
                                    Hypothesis(name: "hp", type: "∀ x, P x")
                                ],
                                target: "∀ x, Q x"
                            ),
                            suggestedTactics: [
                                TacticChip(label: "intro x", brief: lang.t("Take an arbitrary x : α", "任取元素 x : α")),
                                TacticChip(label: "apply h", brief: lang.t("Instantiate h and reduce to P x", "实例化 h 并倒推到 P x")),
                                TacticChip(label: "exact hp x", brief: lang.t("Instantiate hp at x", "实例化 hp 得到 P x")),
                                TacticChip(label: "apply hp", brief: lang.t("Auto-instantiate hp to close", "自动实例化 hp 关闭目标"))
                            ],
                            hints: [
                                lang.t("First run `intro x` so the goal becomes `⊢ Q x`.", "首先 `intro x`，将目标化简为 `⊢ Q x`。"),
                                lang.t("Run `apply h` — Lean 4 instantiates `x` automatically and reduces the goal to `⊢ P x`.", "执行 `apply h`，Lean 4 会自动实例化 `x` 并将目标归约为 `⊢ P x`。"),
                                lang.t("Finish with `exact hp x` (or `apply hp`)!", "最后输入 `exact hp x`（或 `apply hp`）即可！")
                            ],
                            referenceSolution: ["intro x", "apply h", "exact hp x"]
                        )
                    )
                ),
                Lesson(
                    id: "l3_4",
                    chapterId: "ch3",
                    code: "3.4",
                    title: lang.t("Existential Quantifier (∃) & Witnesses", "存在量词（∃）与见证者"),
                    subtitle: lang.t("Provide concrete witnesses with exists / use", "用 exists / use 给出具体构造"),
                    estimatedMinutes: 5,
                    xpReward: 55,
                    tags: ["∃", "exists", "use", "rfl"],
                    concepts: [
                        ConceptCard(
                            id: "c3_4_1",
                            title: lang.t("Proving Existence: Present a Witness", "证明存在性：交出你的见证者（Witness）"),
                            body: lang.t(
                                "To prove `∃ n : ℕ, n + n = 8`, simply present the concrete witness `4`!\nIn Lean 4 core use `exists 4` (in Mathlib, `use 4`): it substitutes the witness, giving `⊢ 4 + 4 = 8`, and then automatically tries `trivial`/`rfl`, so this goal is closed right away. Adding another `rfl` afterwards is an error (`no goals to be solved`).",
                                "要证明 `∃ n : ℕ, n + n = 8`，最直接的方式就是亮出具体的数 `4`！\n在 Lean 4 核心中可使用 `exists 4`（在 Mathlib 中常见 `use 4`），它会代入见证者得到 `⊢ 4 + 4 = 8`，并自动尝试 `trivial`/`rfl`，因此这个目标当场就被关闭了。此时再补一行 `rfl` 反而会报错（`no goals to be solved`）。"
                            ),
                            codeSnippet: """
                            theorem exists_even : ∃ n : ℕ, n + n = 8 := by
                              exists 4
                            """,
                            callout: lang.t(
                                "You can even finish in one line with `exact ⟨4, rfl⟩`!",
                                "也可以一行写成 `exact ⟨4, rfl⟩`！"
                            )
                        )
                    ],
                    exercise: .proof(
                        ProofChallenge(
                            theoremName: "exists_even",
                            declaration: "theorem exists_even : ∃ n : ℕ, n + n = 8 := by",
                            goalDescription: lang.t(
                                "Provide the natural-number witness; `exists` checks the remaining equality automatically.",
                                "提供合适的自然数见证者；`exists` 会自动验证剩下的等式。"
                            ),
                            initialGoal: ProofGoal(
                                hypotheses: [],
                                target: "∃ n : ℕ, n + n = 8"
                            ),
                            suggestedTactics: [
                                TacticChip(label: "exists 4", brief: lang.t("Lean 4 core: supply witness 4", "Lean 4 核心写法：给出见证者 4")),
                                TacticChip(label: "use 4", brief: lang.t("Mathlib style: supply witness 4", "Mathlib 写法：给出见证者 4")),
                                TacticChip(label: "exact ⟨4, rfl⟩", brief: lang.t("One-line anonymous constructor", "匿名构造子一步证毕"))
                            ],
                            hints: [
                                lang.t("Which natural number satisfies `n + n = 8`? Clearly `4`.", "哪一个自然数满足 `n + n = 8`？显然是 `4`。"),
                                lang.t("Enter `exists 4` (or `use 4`): the goal becomes `4 + 4 = 8`, which is checked by `rfl` automatically.", "输入 `exists 4`（或 `use 4`）：目标变为 `4 + 4 = 8`，并会被自动用 `rfl` 验证。"),
                                lang.t("Once the witness is accepted the proof is done — don't add an extra `rfl`, Lean would report `no goals to be solved`.", "见证者被接受后证明就完成了——不要再多写一行 `rfl`，否则 Lean 会报 `no goals to be solved`。")
                            ],
                            referenceSolution: ["exists 4"]
                        )
                    )
                )
            ]
        )
    }

    // MARK: - Chapter 4: Rewriting & Mathematical Induction

    private static func chapter4(_ lang: AppLanguage) -> Chapter {
        Chapter(
            id: "ch4",
            number: 4,
            title: lang.t("Rewriting & Mathematical Induction", "等式重写与数学归纳法"),
            subtitle: lang.t(
                "Master rw, induction, have, simp & ring for real mathematical proofs",
                "掌握 rw、induction、have、simp 与 ring，迈入真实数学证明"
            ),
            iconName: "infinity",
            accentHex: "#FF9F0A",
            difficulty: .advanced,
            lessons: [
                Lesson(
                    id: "l4_1",
                    chapterId: "ch4",
                    code: "4.1",
                    title: lang.t("Equational Rewriting: rw & ←", "等式重写：rw 与 ←"),
                    subtitle: lang.t("Substitute forward and backward using equalities", "用已知等式正向与反向替换目标表达式"),
                    estimatedMinutes: 6,
                    xpReward: 60,
                    tags: ["rw", "←", lang.t("Equality", "等式推理")],
                    concepts: [
                        ConceptCard(
                            id: "c4_1_1",
                            title: lang.t("rw [h] and Reverse Rewrite rw [← h]", "rw [h] 与反向重写 rw [← h]"),
                            body: lang.t(
                                "Given `h : a = b`:\n• `rw [h]` replaces `a` with `b` in the goal.\n• `rw [← h]` replaces `b` with `a` in reverse.\nAnd if both sides of the equality match after rewriting, Lean 4's `rw` automatically invokes `rfl` to close the goal!",
                                "如果有等式假设 `h : a = b`：\n• `rw [h]` 会把目标中的 `a` 替换成 `b`。\n• `rw [← h]` 会反向把目标中的 `b` 替换成 `a`。\n而且 Lean 4 的 `rw` 在替换结束后如果发现等式两边完全一致，会自动调用 `rfl` 关闭目标！"
                            ),
                            codeSnippet: lang.t(
                                """
                                -- h1 : a = b, h2 : c = b, goal ⊢ a = c
                                rw [h1]     -- goal becomes ⊢ b = c
                                rw [← h2]   -- goal becomes ⊢ c = c, auto-closed!
                                """,
                                """
                                -- h1 : a = b, h2 : c = b, 目标 ⊢ a = c
                                rw [h1]     -- 目标变为 ⊢ b = c
                                rw [← h2]   -- 目标变为 ⊢ c = c，自动关闭！
                                """
                            ),
                            callout: lang.t(
                                "Tap `←` under the \"Proof\" group in the symbol toolbar below (or type \\l ).",
                                "反向箭头 `←` 在底部符号栏“证明”分组中可一键点击插入。"
                            )
                        )
                    ],
                    exercise: .proof(
                        ProofChallenge(
                            theoremName: "eq_trans_demo",
                            declaration: "theorem eq_trans_demo (a b c : ℕ) (h1 : a = b) (h2 : c = b) : a = c := by",
                            goalDescription: lang.t(
                                "Use `h1 : a = b` and `h2 : c = b` with `rw` to prove `a = c`.",
                                "利用 `h1 : a = b` 和 `h2 : c = b` 进行等式重写，证明 `a = c`。"
                            ),
                            initialGoal: ProofGoal(
                                hypotheses: [
                                    Hypothesis(name: "a", type: "ℕ"),
                                    Hypothesis(name: "b", type: "ℕ"),
                                    Hypothesis(name: "c", type: "ℕ"),
                                    Hypothesis(name: "h1", type: "a = b"),
                                    Hypothesis(name: "h2", type: "c = b")
                                ],
                                target: "a = c"
                            ),
                            suggestedTactics: [
                                TacticChip(label: "rw [h1]", brief: lang.t("Replace a with b", "将 a 替换为 b")),
                                TacticChip(label: "rw [← h2]", brief: lang.t("Reverse-replace b with c", "反向将 b 替换为 c")),
                                TacticChip(label: "rw [h2]", brief: lang.t("Replace c with b", "将 c 替换为 b")),
                                TacticChip(label: "rw [h1, h2]", brief: lang.t("Rewrite both in one line", "连续重写两个等式"))
                            ],
                            hints: [
                                lang.t("First run `rw [h1]` to turn `a = c` into `b = c`.", "先执行 `rw [h1]`，把目标 `a = c` 改写成 `b = c`。"),
                                lang.t("Next run `rw [← h2]` (or `rw [h2]`); once both sides match, `rw` closes the goal automatically!", "接着用 `rw [← h2]`（把 `b` 换成 `c`）或 `rw [h2]`（把 `c` 换成 `b`），两边相等后 `rw` 会自动结束证明！")
                            ],
                            referenceSolution: ["rw [h1]", "rw [← h2]"]
                        )
                    )
                ),
                Lesson(
                    id: "l4_2",
                    chapterId: "ch4",
                    code: "4.2",
                    title: lang.t("First Induction: Prove 0 + n = n", "归纳法首战：证明 0 + n = n"),
                    subtitle: lang.t("Classic Natural Number Game milestone proof", "经典 Natural Number Game 入门里程碑"),
                    estimatedMinutes: 8,
                    xpReward: 70,
                    tags: ["induction", "Nat.add_succ", "ih"],
                    concepts: [
                        ConceptCard(
                            id: "c4_2_1",
                            title: lang.t("Why Can't `0 + n = n` Close with rfl?", "为什么 `0 + n = n` 不能直接 rfl？"),
                            body: lang.t(
                                "Remember Lesson 1.4? `Nat.add` recurses on its right argument, so `n + 0` reduces definitionally to `n`, while `0 + n` is stuck until we know whether `n` is `0` or `k + 1`! Try typing `rfl` first to see the exact diagnostic.",
                                "还记得第 1.4 课吗？`Nat.add` 是对右参数递归的，因此 `n + 0` 按定义就是 `n`，而 `0 + n` 必须等知道 `n` 是 `0` 还是 `k + 1` 才能展开！你可以先试试直接输 `rfl`，看看 Lean 4 的精准反馈。"
                            ),
                            callout: lang.t(
                                "That's where natural numbers' strongest tool comes in: `induction n with`!",
                                "这时就需要自然数最强大的工具：数学归纳法 `induction n with`！"
                            )
                        ),
                        ConceptCard(
                            id: "c4_2_2",
                            title: lang.t("The Two Subgoals of Induction", "归纳法的两个子目标"),
                            body: lang.t(
                                "Induction splits the proof into two subgoals:\n1. `case zero` (base case): `⊢ 0 + 0 = 0`, closed by `rfl`.\n2. `case succ` (inductive step): prove `⊢ 0 + (k + 1) = k + 1` using `ih : 0 + k = k`.\nThe names `k` and `ih` come from the pattern `| succ k ih =>` in `induction n with`. Plain `induction n` only gives inaccessible names (`n✝`, `a✝`) that you cannot type!\nIn the step, `rw [Nat.add_succ]` moves `+ 1` outside (`(0 + k) + 1 = k + 1`), then `rw [ih]`!",
                                "归纳会把证明分裂成两个子目标：\n1. `case zero`（奠基步）：`⊢ 0 + 0 = 0`，直接 `rfl`。\n2. `case succ`（归纳步）：利用归纳假设 `ih : 0 + k = k` 证明 `⊢ 0 + (k + 1) = k + 1`。\n`k` 与 `ih` 这两个名字来自 `induction n with` 中的模式 `| succ k ih =>`。若只写 `induction n`，Lean 4 只会生成无法引用的匿名名字（`n✝`、`a✝`）！\n归纳步中先用 `rw [Nat.add_succ]` 把括号外移得到 `(0 + k) + 1 = k + 1`，再 `rw [ih]` 大功告成！"
                            ),
                            codeSnippet: """
                            theorem zero_add_demo (n : ℕ) : 0 + n = n := by
                              induction n with
                              | zero => rfl
                              | succ k ih =>
                                rw [Nat.add_succ]
                                rw [ih]
                            """
                        )
                    ],
                    exercise: .proof(
                        ProofChallenge(
                            theoremName: "zero_add_demo",
                            declaration: "theorem zero_add_demo (n : ℕ) : 0 + n = n := by",
                            goalDescription: lang.t(
                                "Use `induction n with` on `n : ℕ` and close both the `zero` and `succ` cases!",
                                "对自然数 `n` 使用 `induction n with`，分别完成 `zero` 与 `succ` 两个分支！"
                            ),
                            initialGoal: ProofGoal(
                                hypotheses: [
                                    Hypothesis(name: "n", type: "ℕ")
                                ],
                                target: "0 + n = n"
                            ),
                            suggestedTactics: [
                                TacticChip(label: "induction n with", brief: lang.t("Induct on natural number n", "对 n 展开数学归纳法")),
                                TacticChip(label: "| zero => rfl", brief: lang.t("Close base case 0 + 0 = 0", "关闭奠基步 0 + 0 = 0")),
                                TacticChip(label: "| succ k ih =>", brief: lang.t("Name the predecessor k and the hypothesis ih", "为前驱 k 与归纳假设 ih 命名")),
                                TacticChip(label: "rw [Nat.add_succ]", insertText: "  rw [Nat.add_succ]", brief: lang.t("Pull + 1 out: (a + k) + 1", "展开 a + (k + 1) = (a + k) + 1")),
                                TacticChip(label: "rw [ih]", insertText: "  rw [ih]", brief: lang.t("Apply inductive hypothesis 0 + k = k", "应用归纳假设 0 + k = k"))
                            ],
                            hints: [
                                lang.t("Start with `induction n with` and inspect `case zero` and `case succ` in Infoview.", "第一步输入 `induction n with`，观察 Infoview 中出现的 `case zero` 和 `case succ`。"),
                                lang.t("For the base case (`0 + 0 = 0`), write `| zero => rfl`.", "奠基步 (`0 + 0 = 0`) 写成 `| zero => rfl`。"),
                                lang.t("Open the step with `| succ k ih =>` (this names the hypothesis `ih`), then on indented lines run `rw [Nat.add_succ]` followed by `rw [ih]`!", "用 `| succ k ih =>` 进入归纳步（这样归纳假设才叫 `ih`），再在缩进行中先执行 `rw [Nat.add_succ]`，再执行 `rw [ih]` 即可证毕！")
                            ],
                            referenceSolution: [
                                "induction n with",
                                "| zero => rfl",
                                "| succ k ih =>",
                                "  rw [Nat.add_succ]",
                                "  rw [ih]"
                            ]
                        )
                    )
                ),
                Lesson(
                    id: "l4_3",
                    chapterId: "ch4",
                    code: "4.3",
                    title: lang.t("Associativity of Addition (add_assoc)", "加法结合律（add_assoc）"),
                    subtitle: lang.t("Pick the right induction variable for 3-variable proofs", "选对归纳变量，优雅攻克三元自然数定理"),
                    estimatedMinutes: 9,
                    xpReward: 80,
                    tags: ["induction", "add_assoc", "Nat.add_succ"],
                    concepts: [
                        ConceptCard(
                            id: "c4_3_1",
                            title: lang.t("Which Variable Should You Induct On?", "对哪一个变量归纳最省力？"),
                            body: lang.t(
                                "To prove `(a + b) + c = a + (b + c)`, because Lean 4's `+` recurses on its right operand, inducting on the rightmost variable `c` is by far the cleanest choice!\n• When `c = 0`, both sides reduce definitionally to `a + b` → `rfl`!\n• When `c = k + 1`, apply `Nat.add_succ` three times to pull `+ 1` to the outside, then close with `ih`!",
                                "要证明 `(a + b) + c = a + (b + c)`，因为 Lean 4 的 `+` 是对右操作数递归的，所以对最右侧的 `c` 做归纳是最优雅的选择！\n• 当 `c = 0` 时，两边分别是 `(a + b) + 0` 与 `a + (b + 0)`，定义上都是 `a + b`，直接 `rfl`！\n• 当 `c = k + 1` 时，连用三次 `Nat.add_succ` 把 `+ 1` 都提到最外层，再用 `ih` 一步闭环！"
                            ),
                            codeSnippet: lang.t(
                                """
                                induction c with
                                | zero => rfl
                                | succ k ih =>
                                  -- Goal: (a + b) + (k + 1) = a + (b + (k + 1))
                                  rw [Nat.add_succ]
                                  rw [Nat.add_succ]
                                  rw [Nat.add_succ]
                                  rw [ih]
                                """,
                                """
                                induction c with
                                | zero => rfl
                                | succ k ih =>
                                  -- 归纳步目标: (a + b) + (k + 1) = a + (b + (k + 1))
                                  rw [Nat.add_succ]
                                  rw [Nat.add_succ]
                                  rw [Nat.add_succ]
                                  rw [ih]
                                """
                            )
                        )
                    ],
                    exercise: .proof(
                        ProofChallenge(
                            theoremName: "my_add_assoc",
                            declaration: "theorem my_add_assoc (a b c : ℕ) : (a + b) + c = a + (b + c) := by",
                            goalDescription: lang.t(
                                "Induct on `c` with `induction c with`, name the hypothesis via `| succ k ih =>`, and combine `Nat.add_succ` with `ih`.",
                                "用 `induction c with` 对 `c` 归纳，通过 `| succ k ih =>` 命名归纳假设，再结合 `Nat.add_succ` 与 `ih` 证明结合律。"
                            ),
                            initialGoal: ProofGoal(
                                hypotheses: [
                                    Hypothesis(name: "a", type: "ℕ"),
                                    Hypothesis(name: "b", type: "ℕ"),
                                    Hypothesis(name: "c", type: "ℕ")
                                ],
                                target: "(a + b) + c = a + (b + c)"
                            ),
                            suggestedTactics: [
                                TacticChip(label: "induction c with", brief: lang.t("Induct on rightmost variable c", "对最右侧变量 c 归纳")),
                                TacticChip(label: "| zero => rfl", brief: lang.t("Base case simplifies to a + b", "奠基步两边均化简为 a + b")),
                                TacticChip(label: "| succ k ih =>", brief: lang.t("Name the predecessor k and the hypothesis ih", "为前驱 k 与归纳假设 ih 命名")),
                                TacticChip(label: "rw [Nat.add_succ]", insertText: "  rw [Nat.add_succ]", brief: lang.t("Pull + 1 out once", "向外提取一次 + 1")),
                                TacticChip(label: "rw [Nat.add_succ, Nat.add_succ, Nat.add_succ]", insertText: "  rw [Nat.add_succ, Nat.add_succ, Nat.add_succ]", brief: lang.t("Pull + 1 out three times", "连续提取三次 + 1")),
                                TacticChip(label: "rw [ih]", insertText: "  rw [ih]", brief: lang.t("Close using inductive hypothesis", "用归纳假设闭合证明"))
                            ],
                            hints: [
                                lang.t("Start with `induction c with` to create `case zero` and `case succ`.", "先输入 `induction c with` 生成 `case zero` 和 `case succ`。"),
                                lang.t("In the base case, `(a + b) + 0 = a + (b + 0)` closes immediately: `| zero => rfl`.", "奠基步中 `(a + b) + 0 = a + (b + 0)` 直接关闭：`| zero => rfl`。"),
                                lang.t("After `| succ k ih =>`, apply `rw [Nat.add_succ]` three times to get `((a + b) + k) + 1 = (a + (b + k)) + 1`, then `rw [ih]`!", "写下 `| succ k ih =>` 后，连续应用三次 `rw [Nat.add_succ]`，将两边整理为 `((a + b) + k) + 1 = (a + (b + k)) + 1`，最后 `rw [ih]`！")
                            ],
                            referenceSolution: [
                                "induction c with",
                                "| zero => rfl",
                                "| succ k ih =>",
                                "  rw [Nat.add_succ]",
                                "  rw [Nat.add_succ]",
                                "  rw [Nat.add_succ]",
                                "  rw [ih]"
                            ]
                        )
                    )
                ),
                Lesson(
                    id: "l4_4",
                    chapterId: "ch4",
                    code: "4.4",
                    title: lang.t("Modern Automation: ring, omega & simp", "现代自动化策略：ring、omega 与 simp"),
                    subtitle: lang.t("Delegate tedious algebra to Lean 4's automation tactics", "把繁琐代数化简交给 Lean 4 自动化引擎"),
                    estimatedMinutes: 7,
                    xpReward: 90,
                    tags: ["ring", "omega", "simp", "rw"],
                    concepts: [
                        ConceptCard(
                            id: "c4_4_1",
                            title: lang.t("Power Tools of Industrial Formalization", "工业级形式化的秘密武器"),
                            body: lang.t(
                                "Once you master foundational reasoning, real formalization relies on automation tactics:\n• `simp [h]`: repeatedly simplifies using built-in lemmas and local hypotheses.\n• `ring` (Mathlib): proves any polynomial identity over commutative rings/semirings such as `(a + b) * (a + b) = a * a + 2 * a * b + b * b`.\n• `omega` (Lean 4 core): automatically decides linear arithmetic over `ℕ` and `ℤ`.",
                                "掌握底层推理后，真实数学工程中我们不会手写几十步交换律与分配律，而是交给自动化策略：\n• `simp [h]`：按内置化简集与指定引理自动重写。\n• `ring`（Mathlib）：自动验证交换环/半环上的任意多项式恒等式，如 `(a + b) * (a + b) = a * a + 2 * a * b + b * b`。\n• `omega`（Lean 4 核心）：自动判定自然数与整数的线性算术等式与不等式。"
                            ),
                            codeSnippet: """
                            theorem algebra_combo (a b : ℕ) (h : a = b + 1) :
                                a * a = b * b + 2 * b + 1 := by
                              rw [h]
                              ring
                            """,
                            callout: lang.t(
                                "Tip: `ring` does not read local equality hypotheses `h`, so pairing `rw [h]` with `ring` is a classic combo!",
                                "注意：`ring` 只看等式本身的多项式结构，不会自动读取上下文假设 `h`，因此常与 `rw [h]` 黄金搭档使用！"
                            )
                        )
                    ],
                    exercise: .proof(
                        ProofChallenge(
                            theoremName: "algebra_combo",
                            declaration: "theorem algebra_combo (a b : ℕ) (h : a = b + 1) : a * a = b * b + 2 * b + 1 := by",
                            goalDescription: lang.t(
                                "First substitute `a` using `rw [h]`, then call `ring` to complete the capstone challenge!",
                                "先用 `rw [h]` 将等式中的 `a` 替换为 `b + 1`，再调用 `ring` 自动展开并完成毕业挑战！"
                            ),
                            initialGoal: ProofGoal(
                                hypotheses: [
                                    Hypothesis(name: "a", type: "ℕ"),
                                    Hypothesis(name: "b", type: "ℕ"),
                                    Hypothesis(name: "h", type: "a = b + 1")
                                ],
                                target: "a * a = b * b + 2 * b + 1"
                            ),
                            suggestedTactics: [
                                TacticChip(label: "rw [h]", brief: lang.t("Substitute a with b + 1", "将目标中的 a 全部替换为 b + 1")),
                                TacticChip(label: "ring", brief: lang.t("Verify polynomial identity", "展开多项式验证两边恒等")),
                                TacticChip(label: "simp [h]", brief: lang.t("Simplify with hypothesis h", "带假设化简"))
                            ],
                            hints: [
                                lang.t("Calling `ring` alone fails because `ring` ignores local hypothesis `h : a = b + 1`.", "直接写 `ring` 会失败，因为 `ring` 不会自动使用上下文中的等式假设 `h : a = b + 1`。"),
                                lang.t("First run `rw [h]` to rewrite `a * a` into `(b + 1) * (b + 1)`.", "先执行 `rw [h]`，把目标中的 `a * a` 替换为 `(b + 1) * (b + 1)`。"),
                                lang.t("Then enter `ring` — the built-in polynomial engine verifies both sides match!", "最后输入 `ring`，内置多项式引擎会自动验证两边完全相等！")
                            ],
                            referenceSolution: [
                                "rw [h]",
                                "ring"
                            ],
                            usesMathlibNote: lang.t(
                                "Note: `ring` is from Mathlib; for linear arithmetic you can also use Lean 4 core's `omega`.",
                                "提示：`ring` 来自 Mathlib；线性算术问题也可使用 Lean 4 核心内置的 `omega`。"
                            )
                        )
                    )
                )
            ]
        )
    }
}
