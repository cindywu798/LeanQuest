import Foundation

// MARK: - 4 大阶段 × 16 个完整中文互动课程（零基础到自然数归纳法）

public enum CurriculumData {

    public static let chapters: [Chapter] = [
        chapter1,
        chapter2,
        chapter3,
        chapter4
    ]

    public static var allLessons: [Lesson] {
        chapters.flatMap(\.lessons)
    }

    public static func lesson(byId id: String) -> Lesson? {
        allLessons.first { $0.id == id }
    }

    public static func nextLesson(after id: String) -> Lesson? {
        guard let idx = allLessons.firstIndex(where: { $0.id == id }),
              idx + 1 < allLessons.count else {
            return nil
        }
        return allLessons[idx + 1]
    }

    // MARK: - 第 1 章：初识 Lean 4 — 类型、函数与命题

    private static let chapter1 = Chapter(
        id: "ch1",
        number: 1,
        title: "初识 Lean 4：类型与命题",
        subtitle: "理解依赖类型系统、纯函数定义、Curry-Howard 同构与定义相等",
        iconName: "cube.transparent",
        accentHex: "#0A84FF",
        difficulty: .beginner,
        lessons: [
            Lesson(
                id: "l1_1",
                chapterId: "ch1",
                code: "1.1",
                title: "一切皆有类型",
                subtitle: "用 #check 探索 Nat、Bool 与函数箭头 →",
                estimatedMinutes: 4,
                xpReward: 20,
                tags: ["#check", "Nat", "类型系统"],
                concepts: [
                    ConceptCard(
                        id: "c1_1_1",
                        title: "Lean 4 既是编程语言，也是定理证明器",
                        body: "在 Lean 4 的世界里，每一个表达式都拥有严格的类型，写作 `值 : 类型`。我们可以用 `#check` 指令查看任意表达式的类型，用 `#eval` 计算表达式的值。",
                        codeSnippet: """
                        #check 42          -- 42 : Nat
                        #check true        -- true : Bool
                        #check "Lean 4"    -- "Lean 4" : String
                        #eval 2 + 3 * 4    -- 14
                        """,
                        callout: "Lean 4 中自然数 Nat 也可以写作 ℕ（输入 \\N 即可自动转换）。"
                    ),
                    ConceptCard(
                        id: "c1_1_2",
                        title: "函数也是一等公民（柯里化箭头 →）",
                        body: "输入类型 `A`、输出类型 `B` 的函数，其类型写作 `A → B`。多参数函数在 Lean 4 中默认采用柯里化（Currying），箭头 `→` 是右结合的，所以 `Nat → Nat → Nat` 等价于 `Nat → (Nat → Nat)`。",
                        codeSnippet: """
                        #check Nat.add     -- Nat → Nat → Nat
                        #check (Nat.add 3) -- Nat → Nat
                        """,
                        callout: "记住箭头 `→` 右结合，这在后面证明逻辑蕴含 `P → Q → P` 时完全一致！"
                    )
                ],
                exercise: .quiz(
                    QuizExercise(questions: [
                        QuizQuestion(
                            id: "q1_1_1",
                            prompt: "在 Lean 4 中，`#check Nat.add` 返回的类型是 `Nat → Nat → Nat`。那么 `#check (Nat.add 5)` 的类型是什么？",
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
                            explanation: "因为 `→` 右结合，`Nat → (Nat → Nat)` 接收一个 `Nat` 参数 `5` 后，返回一个等待第二个 `Nat` 参数的函数 `Nat → Nat`。"
                        ),
                        QuizQuestion(
                            id: "q1_1_2",
                            prompt: "下面哪个指令用于在 Lean 4 中检查表达式的类型，而不实际求值？",
                            codeContext: nil,
                            options: [
                                "#eval",
                                "#check",
                                "#print",
                                "#reduce"
                            ],
                            correctIndex: 1,
                            explanation: "`#check` 用于静态检查表达式的类型；`#eval` 用于实际运行并输出结果。"
                        )
                    ])
                )
            ),
            Lesson(
                id: "l1_2",
                chapterId: "ch1",
                code: "1.2",
                title: "定义函数与匿名表达式",
                subtitle: "掌握 def、参数注解与 fun / λ 表达式",
                estimatedMinutes: 5,
                xpReward: 25,
                tags: ["def", "fun", "λ"],
                concepts: [
                    ConceptCard(
                        id: "c1_2_1",
                        title: "用 def 定义函数",
                        body: "使用 `def` 可以定义常量与函数。参数放在圆括号中并注明类型，返回值类型写在冒号 `:` 后，函数体写在 `:=` 之后。",
                        codeSnippet: """
                        def addOne (n : ℕ) : ℕ := n + 1

                        #eval addOne 41   -- 42
                        """,
                        callout: "Lean 4 的所有函数默认都是纯函数（无副作用）且必须保证停机。"
                    ),
                    ConceptCard(
                        id: "c1_2_2",
                        title: "匿名函数 fun 与 λ",
                        body: "不想给函数起名时，可以用 `fun x => ...`（或者数学风格 `λ x => ...`）来直接构造匿名函数。",
                        codeSnippet: """
                        #check fun (x : ℕ) => x * 2   -- ℕ → ℕ
                        #eval (λ x => x + 10) 5       -- 15
                        """
                    )
                ],
                exercise: .codeCompletion(
                    CodeCompletionExercise(
                        prompt: "请补全函数 `double` 的函数体，使它接收一个自然数 `n : ℕ` 并返回它的两倍。",
                        codePrefix: "def double (n : ℕ) : ℕ :=\n  ",
                        codeSuffix: "\n\n#eval double 21  -- 期望输出: 42",
                        placeholder: "输入表达式，例如 n + n 或 2 * n",
                        acceptedAnswers: ["n + n", "2 * n", "n * 2"],
                        chips: ["n + n", "2 * n", "n * 2", "n + 1"],
                        hints: [
                            "函数参数名为 `n`，类型为 `ℕ`。",
                            "自然数的两倍可以写成 `n + n` 或 `2 * n`。"
                        ],
                        sampleOutput: "42",
                        explanation: "`def double (n : ℕ) : ℕ := n + n`（或 `2 * n`）简洁地定义了加倍函数。在 Lean 4 中甚至可以随后定理证明 `double n = 2 * n`！"
                    )
                )
            ),
            Lesson(
                id: "l1_3",
                chapterId: "ch1",
                code: "1.3",
                title: "命题即类型（第一条定理）",
                subtitle: "理解 Prop、证明项与 exact 策略",
                estimatedMinutes: 5,
                xpReward: 30,
                tags: ["Prop", "theorem", "exact"],
                concepts: [
                    ConceptCard(
                        id: "c1_3_1",
                        title: "Curry-Howard 同构：命题即类型，证明即程序",
                        body: "Lean 4 最迷人的设计在于统一了编程与数学证明：\n• 数学命题 `P` 本身是一种类型（类型为 `Prop`）。\n• 如果你构造出了一个类型为 `P` 的值 `hp : P`，你就证明了命题 `P`！",
                        codeSnippet: """
                        -- hp 是“命题 P 成立”的证据（类型为 P 的值）
                        theorem id_prop (P : Prop) (hp : P) : P := by
                          exact hp
                        """,
                        callout: "进入 `by` 之后就是 Tactic（策略）模式，Infoview 会实时展示你的上下文假设与 `⊢` 后的待证目标。"
                    )
                ],
                exercise: .proof(
                    ProofChallenge(
                        theoremName: "id_prop",
                        declaration: "theorem id_prop (P : Prop) (hp : P) : P := by",
                        goalDescription: "已知假设 `hp : P`，请用 `exact` 策略直接提交该证明项，完成你的第一条 Lean 4 定理！",
                        initialGoal: ProofGoal(
                            hypotheses: [
                                Hypothesis(name: "P", type: "Prop"),
                                Hypothesis(name: "hp", type: "P")
                            ],
                            target: "P"
                        ),
                        suggestedTactics: [
                            TacticChip(label: "exact hp", brief: "直接用假设 hp 关闭目标"),
                            TacticChip(label: "assumption", brief: "自动在上下文查找匹配假设")
                        ],
                        hints: [
                            "观察上方 Infoview：假设里有 `hp : P`，待证目标 `⊢ P` 与之一模一样。",
                            "输入 `exact hp` 即可将 `hp` 作为证明提交。"
                        ],
                        referenceSolution: ["exact hp"]
                    )
                )
            ),
            Lesson(
                id: "l1_4",
                chapterId: "ch1",
                code: "1.4",
                title: "相等的本质与 rfl",
                subtitle: "理解反射性与定义相等（Definitional Equality）",
                estimatedMinutes: 5,
                xpReward: 30,
                tags: ["rfl", "定义相等", "Nat"],
                concepts: [
                    ConceptCard(
                        id: "c1_4_1",
                        title: "rfl：定义上完全相同的两边",
                        body: "`rfl`（reflexivity，自反性）可以证明一切“经计算/展开定义后两边完全一致”的等式，例如 `2 + 3 = 5` 或 `x = x`。",
                        codeSnippet: """
                        example : 2 + 3 = 5 := by
                          rfl
                        """
                    ),
                    ConceptCard(
                        id: "c1_4_2",
                        title: "Lean 4 中 `n + 0 = n` 为什么也能直接 rfl？",
                        body: "Lean 4 标准库中，自然数加法 `Nat.add` 是对第二个参数做递归定义的：\n`Nat.add n 0 = n`\n因此 `n + 0` 按定义直接化简为 `n`，一步 `rfl` 就能证毕！（但反过来 `0 + n = n` 却不行，第 4 章你会亲自用归纳法证明它！）",
                        callout: "这就是为什么在 Lean 4 中理解底层定义非常关键。"
                    )
                ],
                exercise: .proof(
                    ProofChallenge(
                        theoremName: "add_zero_def",
                        declaration: "theorem add_zero_def (n : ℕ) : n + 0 = n := by",
                        goalDescription: "利用 Lean 4 中 `Nat.add` 的定义相等性质，一行关闭等式目标。",
                        initialGoal: ProofGoal(
                            hypotheses: [
                                Hypothesis(name: "n", type: "ℕ")
                            ],
                            target: "n + 0 = n"
                        ),
                        suggestedTactics: [
                            TacticChip(label: "rfl", brief: "定义相等直接证毕"),
                            TacticChip(label: "simp", brief: "使用默认化简规则")
                        ],
                        hints: [
                            "`n + 0` 在 Lean 4 中按定义直接化简为 `n`。",
                            "输入 `rfl` 即可关闭该目标！"
                        ],
                        referenceSolution: ["rfl"]
                    )
                )
            )
        ]
    )

    // MARK: - 第 2 章：命题逻辑与核心推理

    private static let chapter2 = Chapter(
        id: "ch2",
        number: 2,
        title: "命题逻辑与核心 Tactics",
        subtitle: "掌握 intro、apply、constructor、cases，玩转蕴含、与、或",
        iconName: "point.3.connected.trianglepath.dotted",
        accentHex: "#5E5CE6",
        difficulty: .elementary,
        lessons: [
            Lesson(
                id: "l2_1",
                chapterId: "ch2",
                code: "2.1",
                title: "蕴含引入：intro",
                subtitle: "把目标里的假设移到上下文中",
                estimatedMinutes: 5,
                xpReward: 35,
                tags: ["intro", "→", "exact"],
                concepts: [
                    ConceptCard(
                        id: "c2_1_1",
                        title: "如何证明 `P → Q`？",
                        body: "要证明“如果 `P` 成立，那么 `Q` 成立”，自然思路是先假设 `P` 成立，再去证 `Q`。在 Lean 4 中，`intro hp` 会把箭头左侧的 `P` 收入上下文并命名为 `hp`，目标随之化简为 `Q`。",
                        codeSnippet: """
                        example (P : Prop) : P → P := by
                          intro hp   -- 上下文新增 hp : P，目标变为 ⊢ P
                          exact hp
                        """,
                        callout: "`intro hp hq` 可以一次性连续引入多个前提！"
                    )
                ],
                exercise: .proof(
                    ProofChallenge(
                        theoremName: "imp_const",
                        declaration: "theorem imp_const (P Q : Prop) : P → Q → P := by",
                        goalDescription: "连续引入前提 `hp : P` 和 `hq : Q`，然后完成证明。",
                        initialGoal: ProofGoal(
                            hypotheses: [
                                Hypothesis(name: "P", type: "Prop"),
                                Hypothesis(name: "Q", type: "Prop")
                            ],
                            target: "P → Q → P"
                        ),
                        suggestedTactics: [
                            TacticChip(label: "intro hp", brief: "引入前提 hp : P"),
                            TacticChip(label: "intro hq", brief: "引入前提 hq : Q"),
                            TacticChip(label: "intro hp hq", brief: "一次性引入两个前提"),
                            TacticChip(label: "exact hp", brief: "提交证明 hp")
                        ],
                        hints: [
                            "目标 `P → Q → P` 是右结合的，即 `P → (Q → P)`。",
                            "先执行 `intro hp hq`（或分两行 `intro hp` 和 `intro hq`）。",
                            "此时目标变为 `⊢ P`，使用 `exact hp` 即可完结！"
                        ],
                        referenceSolution: ["intro hp hq", "exact hp"]
                    )
                )
            ),
            Lesson(
                id: "l2_2",
                chapterId: "ch2",
                code: "2.2",
                title: "逆向推理：apply",
                subtitle: "从待证结论倒推所需前提",
                estimatedMinutes: 6,
                xpReward: 40,
                tags: ["apply", "逆向推理", "Modus Ponens"],
                concepts: [
                    ConceptCard(
                        id: "c2_2_1",
                        title: "倒推思维的利器：apply",
                        body: "假如你要证明 `R`，手上有一条蕴含假设 `h2 : Q → R`。执行 `apply h2` 后，Lean 4 明白“只要证明了 `Q` 就能推出 `R`”，于是把当前目标替换为 `⊢ Q`！",
                        codeSnippet: """
                        -- 目标: ⊢ R，假设 h2 : Q → R
                        apply h2   -- 目标瞬间变为 ⊢ Q
                        """,
                        callout: "向前推导也可以用 `exact h2 (h1 hp)`，但 `apply` 在复杂多步证明中更清晰直观。"
                    )
                ],
                exercise: .proof(
                    ProofChallenge(
                        theoremName: "imp_chain",
                        declaration: "theorem imp_chain (P Q R : Prop) (hp : P) (h1 : P → Q) (h2 : Q → R) : R := by",
                        goalDescription: "运用 `apply` 从目标 `R` 逐步倒推回已知前提 `hp : P`。",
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
                            TacticChip(label: "apply h2", brief: "从 R 倒推到 Q"),
                            TacticChip(label: "apply h1", brief: "从 Q 倒推到 P"),
                            TacticChip(label: "exact hp", brief: "用 hp 关闭目标 P")
                        ],
                        hints: [
                            "要证 `R`，看哪条假设的箭头右边是 `R`？答案是 `h2 : Q → R`。",
                            "执行 `apply h2` 后目标变为 `⊢ Q`，再执行 `apply h1` 把目标变成 `⊢ P`。",
                            "最后 `exact hp` 即可证毕！"
                        ],
                        referenceSolution: ["apply h2", "apply h1", "exact hp"]
                    )
                )
            ),
            Lesson(
                id: "l2_3",
                chapterId: "ch2",
                code: "2.3",
                title: "逻辑与（∧）：拆解与构造",
                subtitle: "用 rcases / obtain 拆假设，用 constructor 裂目标",
                estimatedMinutes: 7,
                xpReward: 45,
                tags: ["∧", "constructor", "rcases"],
                concepts: [
                    ConceptCard(
                        id: "c2_3_1",
                        title: "拆解合取假设：rcases / obtain",
                        body: "当上下文中有 `h : P ∧ Q` 时，使用 `rcases h with ⟨hp, hq⟩`（或 Lean 4 核心语法 `obtain ⟨hp, hq⟩ := h`）可以把它拆成两条独立假设 `hp : P` 和 `hq : Q`。",
                        codeSnippet: """
                        rcases h with ⟨hp, hq⟩
                        -- 上下文现在同时拥有 hp : P 和 hq : Q
                        """,
                        callout: "尖括号 `⟨` `⟩` 可通过底部符号键盘栏一键输入（桌面端用 \\< 和 \\>）。"
                    ),
                    ConceptCard(
                        id: "c2_3_2",
                        title: "构造合取目标：constructor",
                        body: "当目标形如 `⊢ Q ∧ P` 时，执行 `constructor` 会将目标分裂成两个子目标：`case left`（`⊢ Q`）与 `case right`（`⊢ P`），逐一证明即可！",
                        codeSnippet: """
                        constructor
                        · exact hq   -- 证完左目标
                        · exact hp   -- 证完右目标
                        """
                    )
                ],
                exercise: .proof(
                    ProofChallenge(
                        theoremName: "and_comm_demo",
                        declaration: "theorem and_comm_demo (P Q : Prop) : P ∧ Q → Q ∧ P := by",
                        goalDescription: "证明逻辑与的交换律：先引入并拆解 `P ∧ Q`，再用 `constructor` 分别证明 `Q` 和 `P`。",
                        initialGoal: ProofGoal(
                            hypotheses: [
                                Hypothesis(name: "P", type: "Prop"),
                                Hypothesis(name: "Q", type: "Prop")
                            ],
                            target: "P ∧ Q → Q ∧ P"
                        ),
                        suggestedTactics: [
                            TacticChip(label: "intro h", brief: "引入 h : P ∧ Q"),
                            TacticChip(label: "rcases h with ⟨hp, hq⟩", brief: "将合取拆分为 hp 与 hq"),
                            TacticChip(label: "constructor", brief: "将目标 Q ∧ P 拆为两子目标"),
                            TacticChip(label: "exact hq", brief: "关闭子目标 Q"),
                            TacticChip(label: "exact hp", brief: "关闭子目标 P")
                        ],
                        hints: [
                            "第 1 步：`intro h` 引入 `h : P ∧ Q`。",
                            "第 2 步：`rcases h with ⟨hp, hq⟩` 得到 `hp : P` 和 `hq : Q`。",
                            "第 3 步：`constructor` 拆分为 `Q` 和 `P`，再依次 `exact hq` 和 `exact hp`！"
                        ],
                        referenceSolution: [
                            "intro h",
                            "rcases h with ⟨hp, hq⟩",
                            "constructor",
                            "exact hq",
                            "exact hp"
                        ],
                        usesMathlibNote: "提示：rcases 是 Mathlib 扩展；在纯 Lean 4 核心中也可用 `obtain ⟨hp, hq⟩ := h` 或 `cases h`。"
                    )
                )
            ),
            Lesson(
                id: "l2_4",
                chapterId: "ch2",
                code: "2.4",
                title: "逻辑或（∨）：分情况讨论",
                subtitle: "用 cases 分类讨论，用 left / right 选择分支",
                estimatedMinutes: 7,
                xpReward: 45,
                tags: ["∨", "cases", "left", "right"],
                concepts: [
                    ConceptCard(
                        id: "c2_4_1",
                        title: "证明 `A ∨ B`：二选一（left / right）",
                        body: "要证明析取目标 `⊢ Q ∨ P`，你只需证明其中之一即可！`left` 选择证左侧 `Q`，`right` 选择证右侧 `P`。",
                        codeSnippet: """
                        -- 目标: ⊢ Q ∨ P，假设 hp : P
                        right      -- 决定证明右侧 P
                        exact hp
                        """
                    ),
                    ConceptCard(
                        id: "c2_4_2",
                        title: "使用 `P ∨ Q`：分情况讨论（cases / rcases）",
                        body: "如果假设是 `h : P ∨ Q`，你不知道究竟是 `P` 成立还是 `Q` 成立，因此需要 `rcases h with hp | hq`（或 `cases h`）分成两个分支分别完成证明。",
                        callout: "观察 Infoview 中的多目标计数器：当有两个分支时，先关闭 `case inl`，Lean 4 会自动切换到 `case inr`！"
                    )
                ],
                exercise: .proof(
                    ProofChallenge(
                        theoremName: "or_comm_demo",
                        declaration: "theorem or_comm_demo (P Q : Prop) : P ∨ Q → Q ∨ P := by",
                        goalDescription: "证明逻辑或的交换律：引入 `h : P ∨ Q` 后分类讨论，在两个分支中分别用 `right` 和 `left` 完成证明。",
                        initialGoal: ProofGoal(
                            hypotheses: [
                                Hypothesis(name: "P", type: "Prop"),
                                Hypothesis(name: "Q", type: "Prop")
                            ],
                            target: "P ∨ Q → Q ∨ P"
                        ),
                        suggestedTactics: [
                            TacticChip(label: "intro h", brief: "引入 h : P ∨ Q"),
                            TacticChip(label: "rcases h with hp | hq", brief: "按 P 或 Q 分成两个分支"),
                            TacticChip(label: "right", brief: "选择证明 Q ∨ P 的右侧 P"),
                            TacticChip(label: "left", brief: "选择证明 Q ∨ P 的左侧 Q"),
                            TacticChip(label: "exact hp", brief: "用 hp 关闭目标"),
                            TacticChip(label: "exact hq", brief: "用 hq 关闭目标")
                        ],
                        hints: [
                            "先 `intro h`，再用 `rcases h with hp | hq` 分出 `case inl`（有 `hp : P`）和 `case inr`（有 `hq : Q`）。",
                            "在第一个分支 `case inl` 中手头有 `hp : P`，所以对 `⊢ Q ∨ P` 先执行 `right`，再 `exact hp`。",
                            "切换到第二个分支 `case inr` 后，有 `hq : Q`，执行 `left` 再 `exact hq`！"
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

    // MARK: - 第 3 章：等价、否定与量词

    private static let chapter3 = Chapter(
        id: "ch3",
        number: 3,
        title: "等价、否定与量词",
        subtitle: "攻克双向等价 ↔、否定 ¬、全称 ∀ 与存在量词 ∃",
        iconName: "function",
        accentHex: "#AF52DE",
        difficulty: .intermediate,
        lessons: [
            Lesson(
                id: "l3_1",
                chapterId: "ch3",
                code: "3.1",
                title: "双向等价（↔）",
                subtitle: "用 constructor 拆解为正向与反向蕴含",
                estimatedMinutes: 7,
                xpReward: 50,
                tags: ["↔", "constructor", "对称性"],
                concepts: [
                    ConceptCard(
                        id: "c3_1_1",
                        title: "当且仅当 `P ↔ Q`",
                        body: "`P ↔ Q` 本质上是 `(P → Q) ∧ (Q → P)`。因此遇到 `⊢ A ↔ B`，第一反应就是 `constructor`，它会拆出正向 `case mp` (`A → B`) 和反向 `case mpr` (`B → A`)。",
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
                        goalDescription: "用 `constructor` 将双向等价拆分为两个方向，并分别证明交换律。",
                        initialGoal: ProofGoal(
                            hypotheses: [
                                Hypothesis(name: "P", type: "Prop"),
                                Hypothesis(name: "Q", type: "Prop")
                            ],
                            target: "P ∧ Q ↔ Q ∧ P"
                        ),
                        suggestedTactics: [
                            TacticChip(label: "constructor", brief: "拆分等价或合取"),
                            TacticChip(label: "intro h", brief: "引入蕴含前提"),
                            TacticChip(label: "rcases h with ⟨hp, hq⟩", brief: "拆解 P ∧ Q"),
                            TacticChip(label: "rcases h with ⟨hq, hp⟩", brief: "拆解 Q ∧ P"),
                            TacticChip(label: "exact ⟨hq, hp⟩", brief: "直接构造 Q ∧ P"),
                            TacticChip(label: "exact ⟨hp, hq⟩", brief: "直接构造 P ∧ Q")
                        ],
                        hints: [
                            "先用 `constructor` 得到 `case mp: P ∧ Q → Q ∧ P` 和 `case mpr: Q ∧ P → P ∧ Q`。",
                            "小技巧：在拆出 `hp` 和 `hq` 后，可以直接写 `exact ⟨hq, hp⟩` 一步构造合取证明！",
                            "另一侧同理：`intro h`、`rcases h with ⟨hq, hp⟩`、`exact ⟨hp, hq⟩`。"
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
                title: "否定（¬）与矛盾推导",
                subtitle: "理解 ¬ P 即 P → False，掌握 contradiction",
                estimatedMinutes: 6,
                xpReward: 50,
                tags: ["¬", "False", "contradiction"],
                concepts: [
                    ConceptCard(
                        id: "c3_2_1",
                        title: "否定不是神秘符号，而是 `P → False`",
                        body: "在直觉主义类型论与 Lean 4 中，`¬ P` 直接定义为 `P → False`。因此：\n• 要证明 `⊢ ¬ P`，只需 `intro hp`，目标就变成 `⊢ False`！\n• 如果手上同时拥有 `hp : P` 和 `hnp : ¬ P`，既可以 `apply hnp; exact hp`，也可以直接用 `contradiction` 一步关闭！",
                        codeSnippet: """
                        theorem not_not_intro (P : Prop) : P → ¬ ¬ P := by
                          intro hp hnp
                          apply hnp
                          exact hp
                        """,
                        callout: "`exfalso` 可以把任意目标切换为 `⊢ False`（由假可推出一切）。"
                    )
                ],
                exercise: .proof(
                    ProofChallenge(
                        theoremName: "not_not_intro",
                        declaration: "theorem not_not_intro (P : Prop) : P → ¬ ¬ P := by",
                        goalDescription: "引入 `hp : P` 与 `hnp : ¬ P`，从二者导出矛盾 `False`。",
                        initialGoal: ProofGoal(
                            hypotheses: [
                                Hypothesis(name: "P", type: "Prop")
                            ],
                            target: "P → ¬ ¬ P"
                        ),
                        suggestedTactics: [
                            TacticChip(label: "intro hp", brief: "引入 hp : P"),
                            TacticChip(label: "intro hnp", brief: "展开外层否定，引入 hnp : ¬ P"),
                            TacticChip(label: "apply hnp", brief: "将 False 归约为证明 P"),
                            TacticChip(label: "exact hp", brief: "用 hp 关闭 P"),
                            TacticChip(label: "contradiction", brief: "从矛盾假设直接闭环")
                        ],
                        hints: [
                            "第一步 `intro hp` 后目标变为 `⊢ ¬ ¬ P`。",
                            "因为 `¬ (¬ P)` 就是 `(¬ P) → False`，再执行 `intro hnp` 后目标变为 `⊢ False`。",
                            "此时上下文同时有 `hp : P` 与 `hnp : ¬ P`，使用 `apply hnp` + `exact hp` 或直接 `contradiction` 均可通关！"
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
                title: "全称量词（∀）",
                subtitle: "用 intro 任取元素，将全称假设实例化",
                estimatedMinutes: 6,
                xpReward: 55,
                tags: ["∀", "依赖函数", "apply"],
                concepts: [
                    ConceptCard(
                        id: "c3_3_1",
                        title: "全称量词 `∀` 与 `intro` 的统一",
                        body: "要证明“对任意 `x`，`Q x` 成立”，只需说“任取一个 `x`”，在 Lean 4 中用的依然是 `intro x`！而要使用全称假设 `hp : ∀ x, P x`，只需像调用函数一样传入 `x`：`hp x` 就是一个 `P x` 的证明。",
                        codeSnippet: """
                        -- hp : ∀ x, P x 且 x : α
                        exact hp x   -- 将全称假设实例化到具体元素 x
                        """,
                        callout: "在依赖类型论中，`→` 其实就是不依赖变量值的特殊 `∀`！"
                    )
                ],
                exercise: .proof(
                    ProofChallenge(
                        theoremName: "forall_imp",
                        declaration: "theorem forall_imp (α : Type) (P Q : α → Prop) (h : ∀ x, P x → Q x) (hp : ∀ x, P x) : ∀ x, Q x := by",
                        goalDescription: "任取元素 `x : α`，结合两个全称假设推导 `Q x`。",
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
                            TacticChip(label: "intro x", brief: "任取元素 x : α"),
                            TacticChip(label: "apply h", brief: "实例化 h 并倒推到 P x"),
                            TacticChip(label: "exact hp x", brief: "实例化 hp 得到 P x"),
                            TacticChip(label: "apply hp", brief: "自动实例化 hp 关闭目标")
                        ],
                        hints: [
                            "首先 `intro x`，将目标化简为 `⊢ Q x`。",
                            "执行 `apply h`，Lean 4 会自动实例化 `x` 并将目标归约为 `⊢ P x`。",
                            "最后输入 `exact hp x`（或 `apply hp`）即可！"
                        ],
                        referenceSolution: ["intro x", "apply h", "exact hp x"]
                    )
                )
            ),
            Lesson(
                id: "l3_4",
                chapterId: "ch3",
                code: "3.4",
                title: "存在量词（∃）与见证者",
                subtitle: "用 exists / use 给出具体构造",
                estimatedMinutes: 5,
                xpReward: 55,
                tags: ["∃", "exists", "use", "rfl"],
                concepts: [
                    ConceptCard(
                        id: "c3_4_1",
                        title: "证明存在性：交出你的见证者（Witness）",
                        body: "要证明 `∃ n : ℕ, n + n = 8`，最直接的方式就是亮出具体的数 `4`！\n在 Lean 4 核心中可使用 `exists 4`（在 Mathlib 中常见 `use 4`），目标立刻变成 `⊢ 4 + 4 = 8`，再用 `rfl` 收尾。",
                        codeSnippet: """
                        theorem exists_even : ∃ n : ℕ, n + n = 8 := by
                          exists 4
                          rfl
                        """,
                        callout: "也可以一行写成 `exact ⟨4, rfl⟩`！"
                    )
                ],
                exercise: .proof(
                    ProofChallenge(
                        theoremName: "exists_even",
                        declaration: "theorem exists_even : ∃ n : ℕ, n + n = 8 := by",
                        goalDescription: "提供合适的自然数见证者，并用 `rfl` 验证等式成立。",
                        initialGoal: ProofGoal(
                            hypotheses: [],
                            target: "∃ n : ℕ, n + n = 8"
                        ),
                        suggestedTactics: [
                            TacticChip(label: "exists 4", brief: "Lean 4 核心写法：给出见证者 4"),
                            TacticChip(label: "use 4", brief: "Mathlib 写法：给出见证者 4"),
                            TacticChip(label: "rfl", brief: "验证 4 + 4 = 8"),
                            TacticChip(label: "exact ⟨4, rfl⟩", brief: "匿名构造子一步证毕")
                        ],
                        hints: [
                            "哪一个自然数满足 `n + n = 8`？显然是 `4`。",
                            "输入 `exists 4`（或 `use 4`）把目标替换为 `4 + 4 = 8`。",
                            "接着输入 `rfl` 完成计算验证！"
                        ],
                        referenceSolution: ["exists 4", "rfl"]
                    )
                )
            )
        ]
    )

    // MARK: - 第 4 章：等式重写、自然数与数学归纳法

    private static let chapter4 = Chapter(
        id: "ch4",
        number: 4,
        title: "等式重写与数学归纳法",
        subtitle: "掌握 rw、induction、have、simp 与 ring，迈入真实数学证明",
        iconName: "infinity",
        accentHex: "#FF9F0A",
        difficulty: .advanced,
        lessons: [
            Lesson(
                id: "l4_1",
                chapterId: "ch4",
                code: "4.1",
                title: "等式重写：rw 与 ←",
                subtitle: "用已知等式正向与反向替换目标表达式",
                estimatedMinutes: 6,
                xpReward: 60,
                tags: ["rw", "←", "等式推理"],
                concepts: [
                    ConceptCard(
                        id: "c4_1_1",
                        title: "rw [h] 与反向重写 rw [← h]",
                        body: "如果有等式假设 `h : a = b`：\n• `rw [h]` 会把目标中的 `a` 替换成 `b`。\n• `rw [← h]` 会反向把目标中的 `b` 替换成 `a`。\n而且 Lean 4 的 `rw` 在替换结束后如果发现等式两边完全一致，会自动调用 `rfl` 关闭目标！",
                        codeSnippet: """
                        -- h1 : a = b, h2 : c = b, 目标 ⊢ a = c
                        rw [h1]     -- 目标变为 ⊢ b = c
                        rw [← h2]   -- 目标变为 ⊢ c = c，自动关闭！
                        """,
                        callout: "反向箭头 `←` 在底部符号栏“证明”分组中可一键点击插入。"
                    )
                ],
                exercise: .proof(
                    ProofChallenge(
                        theoremName: "eq_trans_demo",
                        declaration: "theorem eq_trans_demo (a b c : ℕ) (h1 : a = b) (h2 : c = b) : a = c := by",
                        goalDescription: "利用 `h1 : a = b` 和 `h2 : c = b` 进行等式重写，证明 `a = c`。",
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
                            TacticChip(label: "rw [h1]", brief: "将 a 替换为 b"),
                            TacticChip(label: "rw [← h2]", brief: "反向将 b 替换为 c"),
                            TacticChip(label: "rw [h2]", brief: "将 c 替换为 b"),
                            TacticChip(label: "rw [h1, h2]", brief: "连续重写两个等式")
                        ],
                        hints: [
                            "先执行 `rw [h1]`，把目标 `a = c` 改写成 `b = c`。",
                            "接着用 `rw [← h2]`（把 `b` 换成 `c`）或 `rw [h2]`（把 `c` 换成 `b`），两边相等后 `rw` 会自动结束证明！"
                        ],
                        referenceSolution: ["rw [h1]", "rw [← h2]"]
                    )
                )
            ),
            Lesson(
                id: "l4_2",
                chapterId: "ch4",
                code: "4.2",
                title: "归纳法首战：证明 0 + n = n",
                subtitle: "经典 Natural Number Game 入门里程碑",
                estimatedMinutes: 8,
                xpReward: 70,
                tags: ["induction", "Nat.add_succ", "归纳假设"],
                concepts: [
                    ConceptCard(
                        id: "c4_2_1",
                        title: "为什么 `0 + n = n` 不能直接 rfl？",
                        body: "还记得第 1.4 课吗？`Nat.add` 是对右参数递归的，因此 `n + 0` 按定义就是 `n`，而 `0 + n` 必须等知道 `n` 是 `0` 还是 `k + 1` 才能展开！你可以先试试直接输 `rfl`，看看 Lean 4 的精准反馈。",
                        callout: "这时就需要自然数最强大的工具：数学归纳法 `induction n`！"
                    ),
                    ConceptCard(
                        id: "c4_2_2",
                        title: "归纳法的两个子目标",
                        body: "执行 `induction n` 后，Infoview 会瞬间分裂出两个子目标：\n1. `case zero`（奠基步）：`⊢ 0 + 0 = 0`，直接 `rfl`。\n2. `case succ`（归纳步）：获得 `k : ℕ` 与归纳假设 `ih : 0 + k = k`，目标为 `⊢ 0 + (k + 1) = k + 1`。\n用 `rw [Nat.add_succ]` 把括号外移得到 `(0 + k) + 1 = k + 1`，再 `rw [ih]` 大功告成！",
                        codeSnippet: """
                        theorem zero_add_demo (n : ℕ) : 0 + n = n := by
                          induction n
                          · rfl
                          · rw [Nat.add_succ]
                            rw [ih]
                        """
                    )
                ],
                exercise: .proof(
                    ProofChallenge(
                        theoremName: "zero_add_demo",
                        declaration: "theorem zero_add_demo (n : ℕ) : 0 + n = n := by",
                        goalDescription: "对自然数 `n` 使用 `induction n`，分别完成 `case zero` 与 `case succ` 两个子目标！",
                        initialGoal: ProofGoal(
                            hypotheses: [
                                Hypothesis(name: "n", type: "ℕ")
                            ],
                            target: "0 + n = n"
                        ),
                        suggestedTactics: [
                            TacticChip(label: "induction n", brief: "对 n 展开数学归纳法"),
                            TacticChip(label: "rfl", brief: "关闭奠基步 0 + 0 = 0"),
                            TacticChip(label: "rw [Nat.add_succ]", brief: "展开 a + (k + 1) = (a + k) + 1"),
                            TacticChip(label: "rw [ih]", brief: "应用归纳假设 0 + k = k")
                        ],
                        hints: [
                            "第一步输入 `induction n`，观察 Infoview 中出现的 `case zero` 和 `case succ`。",
                            "对于 `case zero` (`0 + 0 = 0`)，输入 `rfl` 关闭它。",
                            "进入 `case succ` 后，先执行 `rw [Nat.add_succ]`，再执行 `rw [ih]` 即可证毕！"
                        ],
                        referenceSolution: [
                            "induction n",
                            "rfl",
                            "rw [Nat.add_succ]",
                            "rw [ih]"
                        ]
                    )
                )
            ),
            Lesson(
                id: "l4_3",
                chapterId: "ch4",
                code: "4.3",
                title: "加法结合律（add_assoc）",
                subtitle: "选对归纳变量，优雅攻克三元自然数定理",
                estimatedMinutes: 9,
                xpReward: 80,
                tags: ["induction", "add_assoc", "Nat.add_succ"],
                concepts: [
                    ConceptCard(
                        id: "c4_3_1",
                        title: "对哪一个变量归纳最省力？",
                        body: "要证明 `(a + b) + c = a + (b + c)`，因为 Lean 4 的 `+` 是对右操作数递归的，所以对最右侧的 `c` 做归纳是最优雅的选择！\n• 当 `c = 0` 时，两边分别是 `(a + b) + 0` 与 `a + (b + 0)`，定义上都是 `a + b`，直接 `rfl`！\n• 当 `c = k + 1` 时，连用三次 `Nat.add_succ` 把 `+ 1` 都提到最外层，再用 `ih` 一步闭环！",
                        codeSnippet: """
                        -- 归纳步目标: (a + b) + (k + 1) = a + (b + (k + 1))
                        rw [Nat.add_succ]
                        rw [Nat.add_succ]
                        rw [Nat.add_succ]
                        rw [ih]
                        """
                    )
                ],
                exercise: .proof(
                    ProofChallenge(
                        theoremName: "my_add_assoc",
                        declaration: "theorem my_add_assoc (a b c : ℕ) : (a + b) + c = a + (b + c) := by",
                        goalDescription: "对 `c` 展开数学归纳，结合 `Nat.add_succ` 与归纳假设 `ih` 证明自然数加法结合律。",
                        initialGoal: ProofGoal(
                            hypotheses: [
                                Hypothesis(name: "a", type: "ℕ"),
                                Hypothesis(name: "b", type: "ℕ"),
                                Hypothesis(name: "c", type: "ℕ")
                            ],
                            target: "(a + b) + c = a + (b + c)"
                        ),
                        suggestedTactics: [
                            TacticChip(label: "induction c", brief: "对最右侧变量 c 归纳"),
                            TacticChip(label: "rfl", brief: "奠基步两边均化简为 a + b"),
                            TacticChip(label: "rw [Nat.add_succ]", brief: "向外提取一次 + 1"),
                            TacticChip(label: "rw [Nat.add_succ, Nat.add_succ, Nat.add_succ]", brief: "连续提取三次 + 1"),
                            TacticChip(label: "rw [ih]", brief: "用归纳假设闭合证明")
                        ],
                        hints: [
                            "先输入 `induction c` 生成 `case zero` 和 `case succ`。",
                            "`case zero` 中 `(a + b) + 0 = a + (b + 0)` 直接 `rfl` 关闭。",
                            "`case succ` 中连续应用三次 `rw [Nat.add_succ]`，将两边整理为 `((a + b) + k) + 1 = (a + (b + k)) + 1`，最后 `rw [ih]`！"
                        ],
                        referenceSolution: [
                            "induction c",
                            "rfl",
                            "rw [Nat.add_succ]",
                            "rw [Nat.add_succ]",
                            "rw [Nat.add_succ]",
                            "rw [ih]"
                        ]
                    )
                )
            ),
            Lesson(
                id: "l4_4",
                chapterId: "ch4",
                code: "4.4",
                title: "现代自动化策略：ring、omega 与 simp",
                subtitle: "把繁琐代数化简交给 Lean 4 自动化引擎",
                estimatedMinutes: 7,
                xpReward: 90,
                tags: ["ring", "omega", "simp", "rw"],
                concepts: [
                    ConceptCard(
                        id: "c4_4_1",
                        title: "工业级形式化的秘密武器",
                        body: "掌握底层推理后，真实数学工程中我们不会手写几十步交换律与分配律，而是交给自动化策略：\n• `simp [h]`：按内置化简集与指定引理自动重写。\n• `ring`（Mathlib）：自动验证交换环/半环上的任意多项式恒等式，如 `(a + b) * (a + b) = a * a + 2 * a * b + b * b`。\n• `omega`（Lean 4 核心）：自动判定自然数与整数的线性算术等式与不等式。",
                        codeSnippet: """
                        theorem algebra_combo (a b : ℕ) (h : a = b + 1) :
                            a * a = b * b + 2 * b + 1 := by
                          rw [h]
                          ring
                        """,
                        callout: "注意：`ring` 只看等式本身的多项式结构，不会自动读取上下文假设 `h`，因此常与 `rw [h]` 黄金搭档使用！"
                    )
                ],
                exercise: .proof(
                    ProofChallenge(
                        theoremName: "algebra_combo",
                        declaration: "theorem algebra_combo (a b : ℕ) (h : a = b + 1) : a * a = b * b + 2 * b + 1 := by",
                        goalDescription: "先用 `rw [h]` 将等式中的 `a` 替换为 `b + 1`，再调用 `ring` 自动展开并完成毕业挑战！",
                        initialGoal: ProofGoal(
                            hypotheses: [
                                Hypothesis(name: "a", type: "ℕ"),
                                Hypothesis(name: "b", type: "ℕ"),
                                Hypothesis(name: "h", type: "a = b + 1")
                            ],
                            target: "a * a = b * b + 2 * b + 1"
                        ),
                        suggestedTactics: [
                            TacticChip(label: "rw [h]", brief: "将目标中的 a 全部替换为 b + 1"),
                            TacticChip(label: "ring", brief: "展开多项式验证两边恒等"),
                            TacticChip(label: "simp [h]", brief: "带假设化简")
                        ],
                        hints: [
                            "直接写 `ring` 会失败，因为 `ring` 不会自动使用上下文中的等式假设 `h : a = b + 1`。",
                            "先执行 `rw [h]`，把目标中的 `a * a` 替换为 `(b + 1) * (b + 1)`。",
                            "最后输入 `ring`，内置多项式引擎会自动验证两边完全相等！"
                        ],
                        referenceSolution: [
                            "rw [h]",
                            "ring"
                        ],
                        usesMathlibNote: "提示：`ring` 来自 Mathlib；线性算术问题也可使用 Lean 4 核心内置的 `omega`。"
                    )
                )
            )
        ]
    )
}
