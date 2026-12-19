import Foundation

// MARK: - Lean 4 常用 Tactic 速查手册数据

public enum TacticCatalogData {

    public static let all: [TacticDoc] = [
        // MARK: 引入与完结
        TacticDoc(
            id: "intro",
            name: "intro",
            signature: "intro h₁ h₂ ...",
            category: .intro,
            isCoreLean4: true,
            summary: "将目标中的蕴含前提 (→)、全称变量 (∀) 或否定前提 (¬) 引入上下文",
            detail: "当待证目标是 `A → B`、`∀ x, P x` 或 `¬ A` 时，`intro` 把最左侧的前提或变量移动到上方假设区。可以一次传入多个名称连续引入。",
            beforeGoal: "⊢ P → Q → P",
            afterGoal: "hp : P\nhq : Q\n⊢ P",
            exampleCode: "intro hp hq\nexact hp",
            relatedTactics: ["exact", "rintro"]
        ),
        TacticDoc(
            id: "exact",
            name: "exact",
            signature: "exact <证明项>",
            category: .intro,
            isCoreLean4: true,
            summary: "提交一个类型与当前目标完全匹配的证明项并关闭目标",
            detail: "最直接的完结策略。既可以填上下文中的假设名（如 `exact hp`），也可以填函数应用（`exact h hp`）或匿名构造子（`exact ⟨hp, hq⟩`）。",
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
            summary: "自动在上下文中搜索与目标完全一致的假设并关闭目标",
            detail: "当你不想手动敲出假设名字，且上下文中已存在类型与 `⊢` 完全相同的假设时，直接调用 `assumption`。",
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
            summary: "证明等式或等价式两边在定义上完全相等",
            detail: "rfl 代表 reflexivity（自反性）。凡是按 Lean 4 定义化简后左右两侧一致的等式（如 `2 + 3 = 5`、`n + 0 = n`、`a = a`），都可以一步关闭。",
            beforeGoal: "n : ℕ\n⊢ n + 0 = n",
            afterGoal: "No goals 🎉",
            exampleCode: "rfl",
            relatedTactics: ["rw", "simp"]
        ),

        // MARK: 逻辑推理
        TacticDoc(
            id: "apply",
            name: "apply",
            signature: "apply <引理或假设>",
            category: .logic,
            isCoreLean4: true,
            summary: "逆向推理：将目标与假设的结论统一，把目标归约为其前提",
            detail: "如果目标是 `⊢ B` 且手上有 `h : A → B`，`apply h` 会把证明 `B` 的任务转化为证明 `A`。若假设有多个前提，则会依次生成对应数量的子目标。",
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
            summary: "对合取 (∧) 或双向等价 (↔) 目标应用构造子，拆分为两个子目标",
            detail: "证明 `A ∧ B` 时生成 `case left` (`⊢ A`) 和 `case right` (`⊢ B`)；证明 `A ↔ B` 时生成 `case mp` (`⊢ A → B`) 和 `case mpr` (`⊢ B → A`)。",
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
            summary: "证明析取命题 A ∨ B 时，选择证明左支 A",
            detail: "当你拥有 `A` 的证据来证明 `A ∨ B` 时，使用 `left` 放弃右侧并专注证明 `A`。注意：该决定不可逆（除非撤销）。",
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
            summary: "证明析取命题 A ∨ B 时，选择证明右支 B",
            detail: "与 `left` 相对，当你决定通过证明 `B` 来完成 `A ∨ B` 时使用。",
            beforeGoal: "hq : Q\n⊢ P ∨ Q",
            afterGoal: "hq : Q\n⊢ Q",
            exampleCode: "right\nexact hq",
            relatedTactics: ["left", "cases"]
        ),
        TacticDoc(
            id: "exists",
            name: "exists / use",
            signature: "exists <见证者>  |  use <见证者>",
            category: .logic,
            isCoreLean4: true,
            summary: "为存在量词 ∃ x, P x 提供具体实例（见证者）",
            detail: "`exists` 是 Lean 4 核心内置策略，`use` 是 Mathlib 提供的增强版本。两者都会把存在变量替换为具体值，让你可以直接证明剩余性质。",
            beforeGoal: "⊢ ∃ n : ℕ, n + n = 8",
            afterGoal: "⊢ 4 + 4 = 8",
            exampleCode: "exists 4\nrfl",
            relatedTactics: ["rfl", "rcases"]
        ),
        TacticDoc(
            id: "have",
            name: "have",
            signature: "have h : T := <证明>",
            category: .logic,
            isCoreLean4: true,
            summary: "正向推理：在证明过程中声明并推导一个局部中间结论",
            detail: "非常适合将长证明拆分成清晰的小步骤。推导成功后，新的假设 `h : T` 会立刻出现在 Infoview 上下文中供后续使用。",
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
            summary: "由假推出一切（爆炸原理），将任意当前目标替换为 ⊢ False",
            detail: "当你发现上下文假设互相矛盾时，可以先用 `exfalso` 把目标改成 `False`，再逐步导出矛盾。",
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
            summary: "自动寻找上下文中的矛盾（如 False 或同时存在 P 与 ¬ P）关闭目标",
            detail: "一旦上下文里存在 `False`，或同时拥有某命题 `P` 与其否定 `¬ P`，`contradiction` 即可立即结束当前分支。",
            beforeGoal: "hp : P, hnp : ¬ P\n⊢ Q",
            afterGoal: "No goals 🎉",
            exampleCode: "contradiction",
            relatedTactics: ["exfalso", "cases"]
        ),

        // MARK: 等式与重写
        TacticDoc(
            id: "rw",
            name: "rw",
            signature: "rw [h₁, ← h₂, ...]",
            category: .rewriting,
            isCoreLean4: true,
            summary: "按等式假设或引理重写目标中的子表达式（支持 ← 反向重写）",
            detail: "Lean 4 中最常用的等式推理策略。方括号内可按顺序写入多条规则；加上 `←` 表示将等式右侧替换为左侧。重写后若两边定义相等，会自动调用 `rfl` 关闭目标。",
            beforeGoal: "h1 : a = b, h2 : c = b\n⊢ a = c",
            afterGoal: "No goals 🎉",
            exampleCode: "rw [h1]\nrw [← h2]",
            relatedTactics: ["rfl", "simp"]
        ),

        // MARK: 拆解与归纳
        TacticDoc(
            id: "cases",
            name: "cases",
            signature: "cases h",
            category: .structure,
            isCoreLean4: true,
            summary: "对归纳类型、合取 (∧)、析取 (∨) 或存在量词假设进行结构拆解",
            detail: "Lean 4 核心内置的结构分情况讨论策略。对 `P ∨ Q` 会产生 `case inl` 与 `case inr` 两个子目标；对 `False` 则直接关闭目标。",
            beforeGoal: "h : P ∨ Q\n⊢ Q ∨ P",
            afterGoal: "case inl (hp : P) ⊢ Q ∨ P\ncase inr (hq : Q) ⊢ Q ∨ P",
            exampleCode: "cases h",
            relatedTactics: ["rcases", "induction"]
        ),
        TacticDoc(
            id: "rcases",
            name: "rcases / obtain",
            signature: "rcases h with ⟨hp, hq⟩  |  hp | hq",
            category: .structure,
            isCoreLean4: false,
            summary: "带模式匹配的递归拆解，一步给子假设命名",
            detail: "`rcases`（Mathlib）和 `obtain` 允许你用 `⟨a, b⟩` 拆合取/存在，用 `a | b` 拆析取，一步到位命名所有拆出的新假设，代码极其简洁。",
            beforeGoal: "h : P ∧ Q\n⊢ Q ∧ P",
            afterGoal: "hp : P\nhq : Q\n⊢ Q ∧ P",
            exampleCode: "rcases h with ⟨hp, hq⟩",
            relatedTactics: ["cases", "constructor"]
        ),
        TacticDoc(
            id: "induction",
            name: "induction",
            signature: "induction n",
            category: .structure,
            isCoreLean4: true,
            summary: "对自然数 ℕ 或任意归纳数据类型展开数学归纳法",
            detail: "对自然数 `n : ℕ` 执行 `induction n`，自动生成奠基步 `case zero`（将 `n` 替换为 `0`）和归纳步 `case succ`（新增 `k : ℕ` 及归纳假设 `ih`，证明 `k + 1` 的情形）。",
            beforeGoal: "n : ℕ\n⊢ 0 + n = n",
            afterGoal: "case zero ⊢ 0 + 0 = 0\ncase succ (ih : 0 + k = k) ⊢ 0 + (k + 1) = k + 1",
            exampleCode: "induction n\n· rfl\n· rw [Nat.add_succ, ih]",
            relatedTactics: ["cases", "rw"]
        ),

        // MARK: 自动化策略
        TacticDoc(
            id: "simp",
            name: "simp",
            signature: "simp  |  simp [h₁, h₂]",
            category: .automation,
            isCoreLean4: true,
            summary: "基于大量标准引理集自动化简目标表达式",
            detail: "`simp` 会反复应用标记为 `@[simp]` 的等式引理（如 `n + 0 = n`、`0 + n = n`、`n * 1 = n`），并支持在方括号中附加局部假设 `simp [h]`。",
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
            summary: "自动证明交换环/半环上的任意多项式恒等式",
            detail: "来自 Mathlib。内部将左右两边多项式展开为规范形式并比较系数，瞬间处理交换律、结合律、分配律与乘方展开。注意：不会自动使用上下文假设，常配合 `rw [h]` 使用。",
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
            summary: "自动判定自然数与整数的线性算术等式与不等式",
            detail: "Lean 4 核心内置的线性整数算术决策过程。能自动利用上下文中的所有线性等式与不等式假设（如 `h : a = b + 1`），无需手动 `rw`！",
            beforeGoal: "a b : ℕ, h : a = b + 1\n⊢ a + a = 2 * b + 2",
            afterGoal: "No goals 🎉",
            exampleCode: "omega",
            relatedTactics: ["ring", "simp"]
        )
    ]
}
