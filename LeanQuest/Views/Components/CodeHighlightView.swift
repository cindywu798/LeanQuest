import SwiftUI

/// Syntax-highlighted read-only Lean 4 code card with line numbers and copy button
public struct CodeHighlightView: View {
    public let code: String
    public var showLineNumbers: Bool = true
    public var showCopyButton: Bool = true

    @Environment(AppStore.self) private var store
    @Environment(\.colorScheme) private var colorScheme
    @State private var copied = false

    public init(code: String, showLineNumbers: Bool = true, showCopyButton: Bool = true) {
        self.code = code
        self.showLineNumbers = showLineNumbers
        self.showCopyButton = showCopyButton
    }

    public var body: some View {
        let lines = code.components(separatedBy: .newlines)
        let lang = store.language

        VStack(alignment: .leading, spacing: 0) {
            if showCopyButton {
                HStack {
                    Label("Lean 4", systemImage: "chevron.left.forwardslash.chevron.right")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button {
                        PlatformClipboard.copy(code)
                        PlatformHaptics.tap()
                        copied = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                            copied = false
                        }
                    } label: {
                        Label(
                            copied ? lang.t("Copied", "已复制") : lang.t("Copy", "复制"),
                            systemImage: copied ? "checkmark" : "doc.on.doc"
                        )
                        .font(.caption2.weight(.medium))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(copied ? .green : .secondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Color.primary.opacity(0.04))
                Divider()
            }

            ScrollView(.horizontal, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 3) {
                    ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            if showLineNumbers {
                                Text("\(index + 1)")
                                    .font(.system(.caption2, design: .monospaced))
                                    .foregroundStyle(.tertiary)
                                    .frame(width: 18, alignment: .trailing)
                            }
                            Text(LeanSyntaxHighlighter.highlight(line.isEmpty ? " " : line, colorScheme: colorScheme))
                                .font(.system(.footnote, design: .monospaced))
                                .textSelection(.enabled)
                        }
                    }
                }
                .padding(12)
            }
        }
        .background(Color.codeSurface)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.10), lineWidth: 1)
        )
    }
}
