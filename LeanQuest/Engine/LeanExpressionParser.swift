import Foundation

// MARK: - Lean 4 表达式解析、归一化与代数验证工具

public enum LeanExpressionParser {

    /// 将常见 ASCII / 反斜杠 Lean 4 快捷写法归一化为标准 Unicode
    public static func normalizeUnicode(_ input: String) -> String {
        var result = input
        let replacements: [(String, String)] = [
            ("\\leftrightarrow", "↔"),
            ("\\iff", "↔"),
            ("<->", "↔"),
            ("\\rightarrow", "→"),
            ("\\to", "→"),
            ("->", "→"),
            ("\\leftarrow", "←"),
            ("\\l ", "← "),
            ("<-", "←"),
            ("\\forall", "∀"),
            ("\\exists", "∃"),
            ("\\and", "∧"),
            ("/\\", "∧"),
            ("\\or", "∨"),
            ("\\/", "∨"),
            ("\\not", "¬"),
            ("\\neg", "¬"),
            ("\\le", "≤"),
            ("<=", "≤"),
            ("\\ge", "≥"),
            (">=", "≥"),
            ("\\ne", "≠"),
            ("!=", "≠"),
            ("\\<", "⟨"),
            ("\\>", "⟩"),
            ("\\fun", "λ"),
            ("\\N", "ℕ"),
            ("\\Z", "ℤ"),
            ("\\R", "ℝ")
        ]
        for (source, target) in replacements {
            result = result.replacingOccurrences(of: source, with: target)
        }
        return collapseSpaces(result)
    }

    public static func collapseSpaces(_ input: String) -> String {
        input
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// 规范化用于语义比较（统一空格、去除多余外层括号、统一 ℕ 与 Nat）
    public static func canonical(_ expr: String) -> String {
        var s = stripOuterParens(normalizeUnicode(expr))
        s = replaceWholeWord(in: s, word: "Nat", with: "ℕ")
        // 规范 ¬ P 的空格
        s = s.replacingOccurrences(of: "¬(", with: "¬ (")
        s = collapseSpaces(s)
        return s
    }

    public static func semanticallyEqual(_ lhs: String, _ rhs: String) -> Bool {
        if canonical(lhs) == canonical(rhs) {
            return true
        }
        // 处理 ¬ P 与 P → False 的定义等价
        if let innerL = parseNegation(lhs),
           let (a, b) = splitTopLevel(rhs, by: "→"),
           canonical(b) == "False",
           semanticallyEqual(innerL, a) {
            return true
        }
        if let innerR = parseNegation(rhs),
           let (a, b) = splitTopLevel(lhs, by: "→"),
           canonical(b) == "False",
           semanticallyEqual(innerR, a) {
            return true
        }
        return false
    }

    /// 仅当首尾括号成对匹配时剥离外层括号
    public static func stripOuterParens(_ input: String) -> String {
        var s = input.trimmingCharacters(in: .whitespacesAndNewlines)
        while s.hasPrefix("(") && s.hasSuffix(")") {
            var depth = 0
            var matchesWhole = true
            let chars = Array(s)
            for i in 0..<chars.count {
                if chars[i] == "(" { depth += 1 }
                else if chars[i] == ")" { depth -= 1 }
                if depth == 0 && i < chars.count - 1 {
                    matchesWhole = false
                    break
                }
            }
            if matchesWhole && depth == 0 {
                s = String(s.dropFirst().dropLast()).trimmingCharacters(in: .whitespacesAndNewlines)
            } else {
                break
            }
        }
        return s
    }

    /// 逻辑连接词优先级（从最松到最紧）：∀/∃ < ↔ < → < ∨ < ∧ < =
    private static func looserOperators(than op: String) -> [String] {
        switch op {
        case "↔": return []
        case "→": return ["↔"]
        case "∨": return ["↔", "→"]
        case "∧": return ["↔", "→", "∨"]
        case "=": return ["↔", "→", "∨", "∧"]
        case "+", "-": return ["↔", "→", "∨", "∧", "="]
        case "*": return ["↔", "→", "∨", "∧", "=", "+", "-"]
        case "^": return ["↔", "→", "∨", "∧", "=", "+", "-", "*"]
        default: return []
        }
    }

    /// 在括号深度为 0 处按二元运算符拆分表达式（严格遵守 Lean 4 运算符优先级）
    /// - Parameter preferLast: false 为右结合（取首个运算符，如 →），true 为左结合（取末个运算符）
    public static func splitTopLevel(
        _ input: String,
        by op: String,
        preferLast: Bool = false
    ) -> (lhs: String, rhs: String)? {
        let s = stripOuterParens(normalizeUnicode(input))
        // 顶层量词作用域覆盖其后整个表达式，除逗号外不得用二元运算符切开量词体
        if op != "," && (s.hasPrefix("∀") || s.hasPrefix("∃")) {
            return nil
        }
        // 若顶层存在更低优先级的运算符，则当前运算符不是顶层主连接词
        for looser in looserOperators(than: op) {
            if rawSplitTopLevel(s, by: looser, preferLast: false) != nil {
                return nil
            }
        }
        return rawSplitTopLevel(s, by: op, preferLast: preferLast)
    }

    private static func rawSplitTopLevel(
        _ s: String,
        by op: String,
        preferLast: Bool
    ) -> (lhs: String, rhs: String)? {
        let chars = Array(s)
        let opChars = Array(op)
        guard chars.count >= opChars.count else { return nil }

        var parenDepth = 0
        var angleDepth = 0
        var bracketDepth = 0
        var foundIndex: Int?

        var i = 0
        while i <= chars.count - opChars.count {
            let ch = chars[i]
            if ch == "(" { parenDepth += 1 }
            else if ch == ")" { parenDepth = max(0, parenDepth - 1) }
            else if ch == "⟨" { angleDepth += 1 }
            else if ch == "⟩" { angleDepth = max(0, angleDepth - 1) }
            else if ch == "[" { bracketDepth += 1 }
            else if ch == "]" { bracketDepth = max(0, bracketDepth - 1) }

            if parenDepth == 0 && angleDepth == 0 && bracketDepth == 0 {
                var matched = true
                for j in 0..<opChars.count {
                    if chars[i + j] != opChars[j] {
                        matched = false
                        break
                    }
                }
                if matched {
                    // 避免把 `:=`、`!=`、`<=`、`>=` 或 `=>` 误识别为 `=`
                    if op == "=" {
                        let prev: Character? = i > 0 ? chars[i - 1] : nil
                        let next: Character? = (i + 1) < chars.count ? chars[i + 1] : nil
                        if prev == ":" || prev == "!" || prev == "<" || prev == ">" || next == ">" {
                            i += 1
                            continue
                        }
                    }
                    foundIndex = i
                    if !preferLast { break }
                }
            }
            i += 1
        }

        guard let splitIdx = foundIndex else { return nil }
        let lhs = String(chars[0..<splitIdx]).trimmingCharacters(in: .whitespacesAndNewlines)
        let rhs = String(chars[(splitIdx + opChars.count)...]).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !lhs.isEmpty && !rhs.isEmpty else { return nil }
        return (lhs, rhs)
    }

    /// 解析 `¬ P`（仅当 `¬` 是顶层主连接词时，避免把 `¬ P → Q` 误解析为 `¬ (P → Q)`）
    public static func parseNegation(_ input: String) -> String? {
        let s = stripOuterParens(normalizeUnicode(input))
        guard s.hasPrefix("¬") else { return nil }
        for looser in ["↔", "→", "∨", "∧", "="] {
            if rawSplitTopLevel(s, by: looser, preferLast: false) != nil {
                return nil
            }
        }
        let rest = String(s.dropFirst()).trimmingCharacters(in: .whitespacesAndNewlines)
        return rest.isEmpty ? nil : stripOuterParens(rest)
    }

    /// 解析 `∀ x, body` 或 `∀ (x : T), body` 或 `∀ x : T, body`
    public static func parseForall(_ input: String) -> (binder: String, binderType: String?, body: String)? {
        parseQuantifier(input, symbol: "∀")
    }

    /// 解析 `∃ x, body` 或 `∃ x : T, body`
    public static func parseExists(_ input: String) -> (binder: String, binderType: String?, body: String)? {
        parseQuantifier(input, symbol: "∃")
    }

    private static func parseQuantifier(
        _ input: String,
        symbol: Character
    ) -> (binder: String, binderType: String?, body: String)? {
        let s = stripOuterParens(normalizeUnicode(input))
        guard s.first == symbol else { return nil }
        let after = String(s.dropFirst()).trimmingCharacters(in: .whitespacesAndNewlines)
        guard let (head, body) = splitTopLevel(after, by: ",") else { return nil }
        let cleanedHead = stripOuterParens(head)
        if let (name, typePart) = splitTopLevel(cleanedHead, by: ":") {
            return (name.trimmingCharacters(in: .whitespaces), typePart.trimmingCharacters(in: .whitespaces), body)
        }
        return (cleanedHead, nil, body)
    }

    /// 按单词边界替换标识符（不会误替换 Nat 中的 n 或 in 中的 n）
    public static func replaceWholeWord(in expr: String, word: String, with replacement: String) -> String {
        guard !word.isEmpty else { return expr }
        let escaped = NSRegularExpression.escapedPattern(for: word)
        let pattern = "(?<![\\p{L}\\p{N}_'✝])" + escaped + "(?![\\p{L}\\p{N}_'✝])"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return expr }
        let range = NSRange(expr.startIndex..<expr.endIndex, in: expr)
        let needsParens = replacement.contains(" ") || replacement.contains("+") || replacement.contains("*")
        let formattedReplacement = needsParens ? "(\(replacement))" : replacement
        return regex.stringByReplacingMatches(
            in: expr,
            range: range,
            withTemplate: NSRegularExpression.escapedTemplate(for: formattedReplacement)
        )
    }

    // MARK: - Lean 4 定义相等（Definitional Equality）与自然数运算

    /// 应用 Lean 4 核心 `Nat.add` 的定义化简（注意：仅 `x + 0 = x` 为定义相等，`0 + x = x` 不在此化简）
    public static func reduceDefinitionalNat(_ expr: String) -> String {
        var current = stripOuterParens(normalizeUnicode(expr))
        // 1. 若整体是纯数字算式，直接求值
        if let val = evaluateGroundNat(current) {
            return "\(val)"
        }
        // 2. 迭代消去 `X + 0`（Lean 4 Nat.add 按右参数递归）
        var changed = true
        var guardCount = 0
        while changed && guardCount < 10 {
            changed = false
            guardCount += 1
            let next = reduceAddZeroOnce(current)
            if next != current {
                current = stripOuterParens(next)
                changed = true
            }
        }
        return current
    }

    private static func reduceAddZeroOnce(_ expr: String) -> String {
        let s = stripOuterParens(expr)
        if let (lhs, rhs) = splitTopLevel(s, by: "+", preferLast: true) {
            let reducedL = reduceAddZeroOnce(lhs)
            let reducedR = reduceAddZeroOnce(rhs)
            if canonical(reducedR) == "0" {
                return stripOuterParens(reducedL)
            }
            if let lVal = evaluateGroundNat(reducedL), let rVal = evaluateGroundNat(reducedR),
               case let (sum, overflow) = lVal.addingReportingOverflow(rVal), !overflow {
                return "\(sum)"
            }
            let lFmt = needsAddParens(reducedL) ? "(\(reducedL))" : reducedL
            let rFmt = needsAddParens(reducedR) ? "(\(reducedR))" : reducedR
            return "\(lFmt) + \(rFmt)"
        }
        return s
    }

    private static func needsAddParens(_ expr: String) -> Bool {
        splitTopLevel(expr, by: "+", preferLast: true) != nil && !expr.hasPrefix("(")
    }

    /// 判断等式两边是否在 Lean 4 中属于定义相等（rfl 可直接关闭）
    public static func isDefinitionallyEqual(_ lhs: String, _ rhs: String) -> Bool {
        if semanticallyEqual(lhs, rhs) { return true }
        let redL = reduceDefinitionalNat(lhs)
        let redR = reduceDefinitionalNat(rhs)
        if semanticallyEqual(redL, redR) { return true }
        if let vL = evaluateGroundNat(redL), let vR = evaluateGroundNat(redR), vL == vR {
            return true
        }
        return false
    }

    /// 纯自然数常量算术求值（支持 +, *, 括号）
    public static func evaluateGroundNat(_ expr: String) -> Int? {
        let s = stripOuterParens(normalizeUnicode(expr))
        if let n = Int(s), n >= 0 {
            return n
        }
        if let (l, r) = splitTopLevel(s, by: "+", preferLast: true),
           let lv = evaluateGroundNat(l), let rv = evaluateGroundNat(r) {
            // 溢出时返回 nil（交给后续策略判定失败），而不是触发 Swift 运行时崩溃
            let (sum, overflow) = lv.addingReportingOverflow(rv)
            return overflow ? nil : sum
        }
        if let (l, r) = splitTopLevel(s, by: "*", preferLast: true),
           let lv = evaluateGroundNat(l), let rv = evaluateGroundNat(r) {
            let (product, overflow) = lv.multipliedReportingOverflow(by: rv)
            return overflow ? nil : product
        }
        return nil
    }

    // MARK: - 多元多项式规范化（供 ring / omega / simp 真实校验代数恒等式）

    /// 将代数表达式展开为规范多项式 `[单项式键: 系数]`，例如 `(a + b) * (a + b)` -> `["a*a": 1, "a*b": 2, "b*b": 1]`
    public static func expandPolynomial(_ expr: String) -> [String: Int]? {
        let s = stripOuterParens(normalizeUnicode(expr))
        guard !s.isEmpty else { return nil }

        // 先处理顶层加减（左结合）
        if let (l, r) = splitTopLevel(s, by: "+", preferLast: true) {
            guard let pl = expandPolynomial(l), let pr = expandPolynomial(r) else { return nil }
            return addPoly(pl, pr, sign: 1)
        }
        if let (l, r) = splitTopLevel(s, by: "-", preferLast: true) {
            guard let pl = expandPolynomial(l), let pr = expandPolynomial(r) else { return nil }
            return addPoly(pl, pr, sign: -1)
        }
        // 再处理顶层乘法
        if let (l, r) = splitTopLevel(s, by: "*", preferLast: true) {
            guard let pl = expandPolynomial(l), let pr = expandPolynomial(r) else { return nil }
            return multiplyPoly(pl, pr)
        }
        // 幂运算 x ^ 2
        if let (l, r) = splitTopLevel(s, by: "^", preferLast: true),
           let exp = Int(stripOuterParens(r)), exp >= 0, exp <= 6,
           let base = expandPolynomial(l) {
            var acc: [String: Int] = ["": 1]
            for _ in 0..<exp {
                guard let next = multiplyPoly(acc, base) else { return nil }
                acc = next
            }
            return acc
        }
        // 数字常量
        if let number = Int(s) {
            return number == 0 ? [:] : ["": number]
        }
        // 单变量标识符
        if isSimpleIdentifier(s) {
            return [s: 1]
        }
        return nil
    }

    public static func polynomialsEqual(_ lhs: String, _ rhs: String) -> Bool {
        guard let pl = expandPolynomial(lhs), let pr = expandPolynomial(rhs) else {
            return false
        }
        return pl == pr
    }

    /// 系数运算一旦溢出返回 nil，调用方视为“无法规范化”，避免崩溃
    private static func addPoly(_ a: [String: Int], _ b: [String: Int], sign: Int) -> [String: Int]? {
        var result = a
        for (k, v) in b {
            let (term, termOverflow) = v.multipliedReportingOverflow(by: sign)
            let (sum, sumOverflow) = (result[k] ?? 0).addingReportingOverflow(term)
            if termOverflow || sumOverflow { return nil }
            if sum == 0 {
                result.removeValue(forKey: k)
            } else {
                result[k] = sum
            }
        }
        return result
    }

    private static func multiplyPoly(_ a: [String: Int], _ b: [String: Int]) -> [String: Int]? {
        var result: [String: Int] = [:]
        for (ka, va) in a {
            for (kb, vb) in b {
                let varsA = ka.isEmpty ? [] : ka.split(separator: "*").map(String.init)
                let varsB = kb.isEmpty ? [] : kb.split(separator: "*").map(String.init)
                let mergedKey = (varsA + varsB).sorted().joined(separator: "*")
                let (product, productOverflow) = va.multipliedReportingOverflow(by: vb)
                let (sum, sumOverflow) = (result[mergedKey] ?? 0).addingReportingOverflow(product)
                if productOverflow || sumOverflow { return nil }
                if sum == 0 {
                    result.removeValue(forKey: mergedKey)
                } else {
                    result[mergedKey] = sum
                }
            }
        }
        return result
    }

    public static func isSimpleIdentifier(_ s: String) -> Bool {
        guard let first = s.first, first.isLetter || first == "_" else { return false }
        return s.allSatisfy { $0.isLetter || $0.isNumber || $0 == "_" || $0 == "'" || $0 == "✝" }
    }
}
