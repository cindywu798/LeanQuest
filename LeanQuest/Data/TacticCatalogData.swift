import Foundation

// MARK: - Lean 4 Tactic Reference Manual Data (English default + Simplified Chinese)

public enum TacticCatalogData {

    public static var all: [TacticDoc] {
        all(for: .english)
    }

    public static func all(for lang: AppLanguage) -> [TacticDoc] {
        [
            // MARK: Intro & Closing
            TacticDoc(
                id: "intro",
                name: "intro",
                signature: "intro h₁ h₂ ...",
                category: .intro,
                isCoreLean4: true,
                summary: lang.t(
                    "Introduce premises of an implication (→), universal quantifier (∀), or negation (¬) into the context",
                    "将目标中的蕴含前提 (→)、全称变量 (∀) 或否定前提 (¬) 引入上下文"
                ),
                detail: lang.t(
                    "When the goal is `A → B`, `∀ x, P x`, or `¬ A`, `intro` moves the leftmost premise or variable into the hypothesis context above. You can pass multiple names at once to introduce several premises in one step.",
                    "当待证目标是 `A → B`、`∀ x, P x` 或 `¬ A` 时，`intro` 把最左侧的前提或变量移动到上方假设区。可以一次传入多个名称连续引入。"
                ),
                beforeGoal: "⊢ P → Q → P",
                afterGoal: "hp : P\nhq : Q\n⊢ P",
                exampleCode: "intro hp hq\nexact hp",
                relatedTactics: ["exact", "rintro"]
            ),
            TacticDoc(
                id: "exact",
                name: "exact",
                signature: lang.t("exact <proof term>", "exact <证明项>"),
                category: .intro,
                isCoreLean4: true,
                summary: lang.t(
                    "Close the goal by providing a proof term whose type matches the goal exactly",
                    "提交一个类型与当前目标完全匹配的证明项并关闭目标"
                ),
                detail: lang.t(
                    "The most direct closing tactic. Supply a hypothesis name (`exact hp`), a function application (`exact h hp`), or an anonymous constructor (`exact ⟨hp, hq⟩`).",
                    "最直接的完结策略。既可以填上下文中的假设名（如 `exact hp`），也可以填函数应用（`exact h hp`）或匿名构造子（`exact ⟨hp, hq⟩`）。"
                ),
                beforeGoal: "hp : P\n⊢ P",
                afterGoal: "No goals 🎉",
                exampleCode: "exact hp",
                relatedTactics: ["assumption", "apply"]
            ),
            TacticDoc(
                id: "assumption",
                name: "assumption",
                signature: "assumption",
                category: .intro,
                isCoreLean4: true,
                summary: lang.t(
                    "Automatically search the context for a hypothesis matching the goal and close it",
                    "自动在上下文中搜索与目标完全一致的假设并关闭目标"
                ),
                detail: lang.t(
                    "Use `assumption` when a hypothesis in the context already has the exact same type as `⊢` and you don't need to name it explicitly.",
                    "当你不想手动敲出假设名字，且上下文中已存在类型与 `⊢` 完全相同的假设时，直接调用 `assumption`。"
                ),
                beforeGoal: "h1 : Q\nh2 : P\n⊢ P",
                afterGoal: "No goals 🎉",
                exampleCode: "assumption",
                relatedTactics: ["exact", "trivial"]
            ),
            TacticDoc(
                id: "rfl",
                name: "rfl",
                signature: "rfl",
                category: .intro,
                isCoreLean4: true,
                summary: lang.t(
                    "Prove an equality or equivalence whose two sides are definitionally equal",
                    "证明等式或等价式两边在定义上完全相等"
                ),
                detail: lang.t(
                    "`rfl` stands for reflexivity. Any equality whose two sides reduce to the same term by Lean 4's definitions (such as `2 + 3 = 5`, `n + 0 = n`, or `a = a`) closes in one step.",
                    "rfl 代表 reflexivity（自反性）。凡是按 Lean 4 定义化简后左右两侧一致的等式（如 `2 + 3 = 5`、`n + 0 = n`、`a = a`），都可以一步关闭。"
                ),
                beforeGoal: "n : ℕ\n⊢ n + 0 = n",
                afterGoal: "No goals 🎉",
                exampleCode: "rfl",
                relatedTactics: ["rw", "simp"]
            ),

            // MARK: Logic
            TacticDoc(
                id: "apply",
                name: "apply",
                signature: lang.t("apply <lemma or hyp>", "apply <引理或假设>"),
                category: .logic,
                isCoreLean4: true,
                summary: lang.t(
                    "Backward reasoning: match the goal with a lemma's conclusion and reduce to its premises",
                    "逆向推理：将目标与假设的结论统一，把目标归约为其前提"
                ),
                detail: lang.t(
                    "If the goal is `⊢ B` and you have `h : A → B`, `apply h` turns the task of proving `B` into proving `A`. Multiple premises produce multiple subgoals.",
                    "如果目标是 `⊢ B` 且手上有 `h : A → B`，`apply h` 会把证明 `B` 的任务转化为证明 `A`。若假设有多个前提，则会依次生成对应数量的子目标。"
                ),
                beforeGoal: "h : P → Q\n⊢ Q",
                afterGoal: "h : P → Q\n⊢ P",
                exampleCode: "apply h\nexact hp",
                relatedTactics: ["exact", "have"]
            ),
            TacticDoc(
                id: "constructor",
                name: "constructor",
                signature: "constructor",
                category: .logic,
                isCoreLean4: true,
                summary: lang.t(
                    "Split a conjunction (∧) or biconditional (↔) goal into two subgoals",
                    "对合取 (∧) 或双向等价 (↔) 目标应用构造子，拆分为两个子目标"
                ),
                detail: lang.t(
                    "For `A ∧ B`, generates `case left` (`⊢ A`) and `case right` (`⊢ B`). For `A ↔ B`, generates `case mp` (`⊢ A → B`) and `case mpr` (`⊢ B → A`).",
                    "证明 `A ∧ B` 时生成 `case left` (`⊢ A`) 和 `case right` (`⊢ B`)；证明 `A ↔ B` 时生成 `case mp` (`⊢ A → B`) 和 `case mpr` (`⊢ B → A`)。"
                ),
                beforeGoal: "⊢ P ∧ Q",
                afterGoal: "case left ⊢ P\ncase right ⊢ Q",
                exampleCode: "constructor\n· exact hp\n· exact hq",
                relatedTactics: ["left", "right", "rcases"]
            ),
            TacticDoc(
                id: "left",
                name: "left",
                signature: "left",
                category: .logic,
                isCoreLean4: true,
                summary: lang.t(
                    "When proving a disjunction A ∨ B, choose to prove the left branch A",
                    "证明析取命题 A ∨ B 时，选择证明左支 A"
                ),
                detail: lang.t(
                    "Use `left` when you have evidence for `A` to prove `A ∨ B`. It discards the right branch and focuses on proving `A`.",
                    "当你拥有 `A` 的证据来证明 `A ∨ B` 时，使用 `left` 放弃右侧并专注证明 `A`。注意：该决定不可逆（除非撤销）。"
                ),
                beforeGoal: "hp : P\n⊢ P ∨ Q",
                afterGoal: "hp : P\n⊢ P",
                exampleCode: "left\nexact hp",
                relatedTactics: ["right", "cases"]
            ),
            TacticDoc(
                id: "right",
                name: "right",
                signature: "right",
                category: .logic,
                isCoreLean4: true,
                summary: lang.t(
                    "When proving a disjunction A ∨ B, choose to prove the right branch B",
                    "证明析取命题 A ∨ B 时，选择证明右支 B"
                ),
                detail: lang.t(
                    "Symmetric to `left`: use `right` when you plan to prove `A ∨ B` by proving `B`.",
                    "与 `left` 相对，当你决定通过证明 `B` 来完成 `A ∨ B` 时使用。"
                ),
                beforeGoal: "hq : Q\n⊢ P ∨ Q",
                afterGoal: "hq : Q\n⊢ Q",
                exampleCode: "right\nexact hq",
                relatedTactics: ["left", "cases"]
            ),
            TacticDoc(
                id: "exists",
                name: "exists / use",
                signature: lang.t("exists <witness>  |  use <witness>", "exists <见证者>  |  use <见证者>"),
                category: .logic,
                isCoreLean4: true,
                summary: lang.t(
                    "Provide a concrete witness for an existential goal ∃ x, P x",
                    "为存在量词 ∃ x, P x 提供具体实例（见证者）"
                ),
                detail: lang.t(
                    "`exists` is built into Lean 4 core, while `use` is Mathlib's enhanced version. Both substitute your witness into `P x` and then automatically try to close the remaining goal (`exists` runs `trivial`, `use` runs `rfl`), so simple goals like `4 + 4 = 8` are finished immediately.",
                    "`exists` 是 Lean 4 核心内置策略，`use` 是 Mathlib 提供的增强版本。两者都会把存在变量替换为具体值，并自动尝试关闭剩余目标（`exists` 会运行 `trivial`，`use` 会运行 `rfl`），因此 `4 + 4 = 8` 这类简单目标会当场证毕。"
                ),
                beforeGoal: "⊢ ∃ n : ℕ, n + n = 8",
                afterGoal: "No goals (4 + 4 = 8 closed automatically)",
                exampleCode: "exists 4",
                relatedTactics: ["rfl", "rcases"]
            ),
            TacticDoc(
                id: "have",
                name: "have",
                signature: lang.t("have h : T := <proof>", "have h : T := <证明>"),
                category: .logic,
                isCoreLean4: true,
                summary: lang.t(
                    "Forward reasoning: assert and prove a local intermediate lemma",
                    "正向推理：在证明过程中声明并推导一个局部中间结论"
                ),
                detail: lang.t(
                    "Ideal for breaking long proofs into readable steps. Once proved, `h : T` appears in the Infoview context for later tactics.",
                    "非常适合将长证明拆分成清晰的小步骤。推导成功后，新的假设 `h : T` 会立刻出现在 Infoview 上下文中供后续使用。"
                ),
                beforeGoal: "hp : P, h1 : P → Q\n⊢ R",
                afterGoal: "hp : P, h1 : P → Q, hq : Q\n⊢ R",
                exampleCode: "have hq : Q := h1 hp",
                relatedTactics: ["apply", "exact"]
            ),
            TacticDoc(
                id: "exfalso",
                name: "exfalso",
                signature: "exfalso",
                category: .logic,
                isCoreLean4: true,
                summary: lang.t(
                    "Principle of explosion: replace any current goal with ⊢ False",
                    "由假推出一切（爆炸原理），将任意当前目标替换为 ⊢ False"
                ),
                detail: lang.t(
                    "When your hypotheses contradict each other, use `exfalso` to switch the target to `False` and derive the contradiction directly.",
                    "当你发现上下文假设互相矛盾时，可以先用 `exfalso` 把目标改成 `False`，再逐步导出矛盾。"
                ),
                beforeGoal: "h : False\n⊢ 1 = 2",
                afterGoal: "h : False\n⊢ False",
                exampleCode: "exfalso\nexact h",
                relatedTactics: ["contradiction", "cases"]
            ),
            TacticDoc(
                id: "contradiction",
                name: "contradiction",
                signature: "contradiction",
                category: .logic,
                isCoreLean4: true,
                summary: lang.t(
                    "Close the goal by finding a contradiction in the context (False, or both P and ¬ P)",
                    "自动寻找上下文中的矛盾（如 False 或同时存在 P 与 ¬ P）关闭目标"
                ),
                detail: lang.t(
                    "If the context contains `False`, or both `P` and `¬ P`, `contradiction` immediately closes the active branch.",
                    "一旦上下文里存在 `False`，或同时拥有某命题 `P` 与其否定 `¬ P`，`contradiction` 即可立即结束当前分支。"
                ),
                beforeGoal: "hp : P, hnp : ¬ P\n⊢ Q",
                afterGoal: "No goals 🎉",
                exampleCode: "contradiction",
                relatedTactics: ["exfalso", "cases"]
            ),

            // MARK: Rewriting
            TacticDoc(
                id: "rw",
                name: "rw",
                signature: "rw [h₁, ← h₂, ...]",
                category: .rewriting,
                isCoreLean4: true,
                summary: lang.t(
                    "Rewrite subexpressions in the goal using equality hypotheses or lemmas (use ← for reverse)",
                    "按等式假设或引理重写目标中的子表达式（支持 ← 反向重写）"
                ),
                detail: lang.t(
                    "The workhorse of equational reasoning in Lean 4. List multiple rules in brackets; prefix `←` to replace the right side with the left side. If both sides become equal afterward, `rw` automatically closes the goal with `rfl`.",
                    "Lean 4 中最常用的等式推理策略。方括号内可按顺序写入多条规则；加上 `←` 表示将等式右侧替换为左侧。重写后若两边定义相等，会自动调用 `rfl` 关闭目标。"
                ),
                beforeGoal: "h1 : a = b, h2 : c = b\n⊢ a = c",
                afterGoal: "No goals 🎉",
                exampleCode: "rw [h1]\nrw [← h2]",
                relatedTactics: ["rfl", "simp"]
            ),

            // MARK: Cases & Induction
            TacticDoc(
                id: "cases",
                name: "cases",
                signature: "cases h",
                category: .structure,
                isCoreLean4: true,
                summary: lang.t(
                    "Destructure an inductive hypothesis, conjunction (∧), disjunction (∨), or existential",
                    "对归纳类型、合取 (∧)、析取 (∨) 或存在量词假设进行结构拆解"
                ),
                detail: lang.t(
                    "Core Lean 4 case analysis tactic. Splitting `P ∨ Q` creates `case inl` and `case inr`; splitting `False` closes the goal immediately. New hypotheses are inaccessible (`h✝`) unless you name them with `cases h with | inl hp => … | inr hq => …`, `case inl hp => …`, or `rename_i`.",
                    "Lean 4 核心内置的结构分情况讨论策略。对 `P ∨ Q` 会产生 `case inl` 与 `case inr` 两个子目标；对 `False` 则直接关闭目标。新生成的假设是无法引用的匿名名字（`h✝`），需要用 `cases h with | inl hp => … | inr hq => …`、`case inl hp => …` 或 `rename_i` 命名。"
                ),
                beforeGoal: "h : P ∨ Q\n⊢ Q ∨ P",
                afterGoal: "case inl (h✝ : P) ⊢ Q ∨ P\ncase inr (h✝ : Q) ⊢ Q ∨ P",
                exampleCode: "cases h with\n| inl hp => exact Or.inr hp\n| inr hq => exact Or.inl hq",
                relatedTactics: ["rcases", "induction"]
            ),
            TacticDoc(
                id: "rcases",
                name: "rcases / obtain",
                signature: "rcases h with ⟨hp, hq⟩  |  hp | hq",
                category: .structure,
                isCoreLean4: false,
                summary: lang.t(
                    "Recursive pattern-matching destructuring that names sub-hypotheses in one step",
                    "带模式匹配的递归拆解，一步给子假设命名"
                ),
                detail: lang.t(
                    "`rcases` (Mathlib) and `obtain` let you unpack conjunctions/existentials with `⟨a, b⟩` and split disjunctions with `a | b`, keeping proofs concise and clean.",
                    "`rcases`（Mathlib）和 `obtain` 允许你用 `⟨a, b⟩` 拆合取/存在，用 `a | b` 拆析取，一步到位命名所有拆出的新假设，代码极其简洁。"
                ),
                beforeGoal: "h : P ∧ Q\n⊢ Q ∧ P",
                afterGoal: "hp : P\nhq : Q\n⊢ Q ∧ P",
                exampleCode: "rcases h with ⟨hp, hq⟩",
                relatedTactics: ["cases", "constructor"]
            ),
            TacticDoc(
                id: "induction",
                name: "induction",
                signature: "induction n with | zero => … | succ k ih => …",
                category: .structure,
                isCoreLean4: true,
                summary: lang.t(
                    "Perform mathematical induction on ℕ or any inductive data type",
                    "对自然数 ℕ 或任意归纳数据类型展开数学归纳法"
                ),
                detail: lang.t(
                    "Running `induction n with` on `n : ℕ` produces the base case `zero` (`n := 0`) and the inductive step `succ`, where the pattern `| succ k ih =>` names the predecessor `k : ℕ` and the inductive hypothesis `ih`. Plain `induction n` only provides inaccessible names (`n✝`, `a✝`).",
                    "对自然数 `n : ℕ` 执行 `induction n with`，生成奠基步 `zero`（将 `n` 替换为 `0`）和归纳步 `succ`，模式 `| succ k ih =>` 为前驱 `k : ℕ` 与归纳假设 `ih` 命名。若只写 `induction n`，得到的是无法引用的匿名名字（`n✝`、`a✝`）。"
                ),
                beforeGoal: "n : ℕ\n⊢ 0 + n = n",
                afterGoal: "case zero ⊢ 0 + 0 = 0\ncase succ (ih : 0 + k = k) ⊢ 0 + (k + 1) = k + 1",
                exampleCode: "induction n with\n| zero => rfl\n| succ k ih => rw [Nat.add_succ, ih]",
                relatedTactics: ["cases", "rw"]
            ),

            // MARK: Automation
            TacticDoc(
                id: "simp",
                name: "simp",
                signature: "simp  |  simp [h₁, h₂]",
                category: .automation,
                isCoreLean4: true,
                summary: lang.t(
                    "Automatically simplify the goal using standard `@[simp]` lemmas",
                    "基于大量标准引理集自动化简目标表达式"
                ),
                detail: lang.t(
                    "`simp` repeatedly applies `@[simp]` rewrite lemmas (such as `n + 0 = n`, `0 + n = n`, `n * 1 = n`) and accepts local hypotheses via `simp [h]`.",
                    "`simp` 会反复应用标记为 `@[simp]` 的等式引理（如 `n + 0 = n`、`0 + n = n`、`n * 1 = n`），并支持在方括号中附加局部假设 `simp [h]`。"
                ),
                beforeGoal: "n : ℕ\n⊢ 0 + (n + 0) = n",
                afterGoal: "No goals 🎉",
                exampleCode: "simp",
                relatedTactics: ["rw", "ring", "omega"]
            ),
            TacticDoc(
                id: "ring",
                name: "ring",
                signature: "ring",
                category: .automation,
                isCoreLean4: false,
                summary: lang.t(
                    "Automatically prove polynomial identities over commutative rings and semirings",
                    "自动证明交换环/半环上的任意多项式恒等式"
                ),
                detail: lang.t(
                    "From Mathlib. Expands both sides into canonical polynomial normal form to verify commutativity, associativity, and distributivity instantly. Note: `ring` ignores local hypotheses—pair it with `rw [h]`.",
                    "来自 Mathlib。内部将左右两边多项式展开为规范形式并比较系数，瞬间处理交换律、结合律、分配律与乘方展开。注意：不会自动使用上下文假设，常配合 `rw [h]` 使用。"
                ),
                beforeGoal: "a b : ℕ\n⊢ (a + b) * (a + b) = a * a + 2 * a * b + b * b",
                afterGoal: "No goals 🎉",
                exampleCode: "ring",
                relatedTactics: ["omega", "simp", "rw"]
            ),
            TacticDoc(
                id: "omega",
                name: "omega",
                signature: "omega",
                category: .automation,
                isCoreLean4: true,
                summary: lang.t(
                    "Automatically decide linear arithmetic equalities and inequalities over ℕ and ℤ",
                    "自动判定自然数与整数的线性算术等式与不等式"
                ),
                detail: lang.t(
                    "Built into Lean 4 core. Automatically uses linear equality and inequality hypotheses from the context (like `h : a = b + 1`) without needing manual `rw` steps.",
                    "Lean 4 核心内置的线性整数算术决策过程。能自动利用上下文中的所有线性等式与不等式假设（如 `h : a = b + 1`），无需手动 `rw`！"
                ),
                beforeGoal: "a b : ℕ, h : a = b + 1\n⊢ a + a = 2 * b + 2",
                afterGoal: "No goals 🎉",
                exampleCode: "omega",
                relatedTactics: ["ring", "simp"]
            )
        ]
    }
}
