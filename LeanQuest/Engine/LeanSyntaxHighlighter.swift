import SwiftUI

// MARK: - Lean 4 语法高亮引擎

public enum LeanSyntaxHighlighter {

    private static let keywords: Set<String> = [
        "theorem", "lemma", "def", "example", "by", "fun", "with", "match",
        "if", "then", "else", "let", "in", "where", "import", "open",
        "structure", "inductive", "case", "sorry", "#check", "#eval"
    ]

    private static let tactics: Set<String> = [
        "intro", "intros", "exact", "apply", "rfl", "rw", "rewrite",
        "constructor", "left", "right", "cases", "rcases", "obtain",
        "induction", "have", "exists", "use", "simp", "ring", "omega",
        "exfalso", "contradiction", "assumption", "trivial"
    ]

    private static let types: Set<String> = [
        "Prop", "Type", "Nat", "Int", "Bool", "String", "True", "False",
        "ℕ", "ℤ", "ℝ", "α", "β"
    ]

    private static let symbols: Set<Character> = [
        "→", "↔", "←", "∧", "∨", "¬", "∀", "∃", "⊢", "λ", "⟨", "⟩", "≤", "≥", "≠", "·"
    ]

    /// 将 Lean 4 源码转换为带颜色高亮的 SwiftUI `AttributedString`
    public static func highlight(_ code: String, colorScheme: ColorScheme) -> AttributedString {
        var result = AttributedString()
        let lines = code.components(separatedBy: .newlines)

        let keywordColor = colorScheme == .dark ? Color(red: 0.78, green: 0.56, blue: 0.99) : Color(red: 0.55, green: 0.16, blue: 0.78)
        let tacticColor = colorScheme == .dark ? Color(red: 0.35, green: 0.76, blue: 1.0) : Color(red: 0.04, green: 0.44, blue: 0.78)
        let typeColor = colorScheme == .dark ? Color(red: 0.36, green: 0.87, blue: 0.72) : Color(red: 0.05, green: 0.54, blue: 0.44)
        let symbolColor = colorScheme == .dark ? Color(red: 1.0, green: 0.70, blue: 0.36) : Color(red: 0.80, green: 0.38, blue: 0.04)
        let numberColor = colorScheme == .dark ? Color(red: 0.99, green: 0.84, blue: 0.44) : Color(red: 0.70, green: 0.42, blue: 0.0)
        let commentColor = Color.secondary

        for (lineIdx, line) in lines.enumerated() {
            let parts = splitComment(line)
            result.append(
                highlightCodeSegment(
                    parts.code,
                    keywordColor: keywordColor,
                    tacticColor: tacticColor,
                    typeColor: typeColor,
                    symbolColor: symbolColor,
                    numberColor: numberColor
                )
            )
            if let comment = parts.comment {
                var attrComment = AttributedString(comment)
                attrComment.foregroundColor = commentColor
                result.append(attrComment)
            }
            if lineIdx < lines.count - 1 {
                result.append(AttributedString("\n"))
            }
        }
        return result
    }

    private static func splitComment(_ line: String) -> (code: String, comment: String?) {
        if let range = line.range(of: "--") {
            return (String(line[..<range.lowerBound]), String(line[range.lowerBound...]))
        }
        return (line, nil)
    }

    private static func highlightCodeSegment(
        _ segment: String,
        keywordColor: Color,
        tacticColor: Color,
        typeColor: Color,
        symbolColor: Color,
        numberColor: Color
    ) -> AttributedString {
        var output = AttributedString()
        let chars = Array(segment)
        var i = 0

        while i < chars.count {
            let ch = chars[i]

            if symbols.contains(ch) {
                var token = AttributedString(String(ch))
                token.foregroundColor = symbolColor
                output.append(token)
                i += 1
                continue
            }

            if ch.isNumber {
                var j = i
                while j < chars.count && chars[j].isNumber { j += 1 }
                var token = AttributedString(String(chars[i..<j]))
                token.foregroundColor = numberColor
                output.append(token)
                i = j
                continue
            }

            if ch.isLetter || ch == "_" || ch == "#" {
                var j = i + 1
                while j < chars.count && (chars[j].isLetter || chars[j].isNumber || chars[j] == "_" || chars[j] == "'" || chars[j] == ".") {
                    j += 1
                }
                let word = String(chars[i..<j])
                var token = AttributedString(word)
                if keywords.contains(word) {
                    token.foregroundColor = keywordColor
                } else if tactics.contains(word) {
                    token.foregroundColor = tacticColor
                } else if types.contains(word) || word.hasPrefix("Nat.") {
                    token.foregroundColor = typeColor
                }
                output.append(token)
                i = j
                continue
            }

            output.append(AttributedString(String(ch)))
            i += 1
        }

        return output
    }
}
