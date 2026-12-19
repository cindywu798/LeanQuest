import SwiftUI

/// 交互式 Lean 4 证明工作台（自适应 iPhone 竖屏堆叠 / iPad & Mac 左右分栏）
public struct ProofWorkbenchView: View {
    @Bindable public var session: LessonSessionViewModel
    public let challenge: ProofChallenge
    public let onRecordMistake: ((String, String) -> Void)?

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.colorScheme) private var colorScheme
    @State private var mistakeSaved = false

    public init(
        session: LessonSessionViewModel,
        challenge: ProofChallenge,
        onRecordMistake: ((String, String) -> Void)? = nil
    ) {
        self.session = session
        self.challenge = challenge
        self.onRecordMistake = onRecordMistake
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // 任务说明与定理声明头部
            theoremHeaderCard

            // 宽屏（iPad / Mac）并排展示代码区与 Infoview；iPhone 竖屏上下布局
            if isWideLayout {
                HStack(alignment: .top, spacing: 14) {
                    editorColumn
                        .frame(maxWidth: .infinity)
                    infoviewColumn
                        .frame(maxWidth: .infinity)
                }
            } else {
                infoviewColumn
                editorColumn
            }

            // 快捷拼装卡片 + 数学符号键盘栏
            if !challenge.suggestedTactics.isEmpty {
                TacticBuilderBar(chips: challenge.suggestedTactics) { chip in
                    session.appendTacticLine(chip.insertText)
                }
            }

            LeanSymbolToolbar { symbol in
                session.insertSymbol(symbol)
            }

            // 分级提示区
            hintsSection
        }
    }

    private var isWideLayout: Bool {
        #if os(macOS)
        return true
        #else
        return horizontalSizeClass == .regular
        #endif
    }

    private var theoremHeaderCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("待证定理", systemImage: "sparkles")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.accentColor)
                Spacer()
                if let note = challenge.usesMathlibNote {
                    Text(note.contains("Mathlib") ? "Core / Mathlib" : "Lean 4 Core")
                        .font(.caption2.monospaced())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.purple.opacity(0.12))
                        .foregroundStyle(.purple)
                        .clipShape(Capsule())
                }
            }

            Text(challenge.goalDescription)
                .font(.subheadline)
                .foregroundStyle(.primary)

            CodeHighlightView(code: challenge.declaration, showLineNumbers: false, showCopyButton: false)

            if let note = challenge.usesMathlibNote {
                Text(note)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .background(Color.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
        )
    }

    private var infoviewColumn: some View {
        VStack(alignment: .leading, spacing: 10) {
            InfoviewPanel(
                goals: session.displayedGoals,
                usedSorry: session.evaluation?.usedSorry ?? false,
                inspectedLine: session.inspectedLine,
                onClearInspection: {
                    session.inspectedLine = nil
                }
            )

            // 逐行推演追踪（点击任意行即可时光倒流查看该行 Infoview！）
            if let snapshots = session.evaluation?.snapshots, !snapshots.isEmpty {
                stepTraceCard(snapshots)
            }
        }
    }

    private var editorColumn: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Label("证明脚本 (by ...)", systemImage: "chevron.left.forwardslash.chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)

                    Spacer()

                    Button {
                        PlatformHaptics.tap()
                        session.undoLastLine()
                    } label: {
                        Label("撤销", systemImage: "arrow.uturn.backward")
                            .font(.caption.weight(.medium))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)

                    Button {
                        PlatformHaptics.tap()
                        session.resetScript()
                    } label: {
                        Label("重置", systemImage: "trash")
                            .font(.caption.weight(.medium))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                }

                ZStack(alignment: .topLeading) {
                    if session.script.isEmpty {
                        Text("点击下方 Tactic 卡片拼装，或直接输入 Lean 4 策略（支持 \\to \\iff 等反斜杠补全）...")
                            .font(.system(.footnote, design: .monospaced))
                            .foregroundStyle(.tertiary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 12)
                            .allowsHitTesting(false)
                    }

                    TextEditor(
                        text: Binding(
                            get: { session.script },
                            set: { session.updateScript($0) }
                        )
                    )
                    .font(.system(.subheadline, design: .monospaced))
                    .leanCodeInputBehavior()
                    .scrollContentBackground(.hidden)
                    .padding(6)
                    .frame(minHeight: 136)
                }
                .background(Color.codeSurface)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(
                            (session.evaluation?.hasErrors ?? false) ? Color.red.opacity(0.45) : Color.primary.opacity(0.10),
                            lineWidth: 1
                        )
                )

                HStack {
                    Toggle(isOn: $session.autoConvertUnicode) {
                        Text("输入 \\to 等反斜杠自动转 Unicode")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .toggleStyle(.switch)
                    .controlSize(.mini)
                }
            }
            .padding(14)
            .background(Color.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
            )

            // 诊断与错误提示面板
            if let diagnostics = session.evaluation?.diagnostics, !diagnostics.isEmpty {
                diagnosticsCard(diagnostics)
            }
        }
    }

    private func stepTraceCard(_ snapshots: [ProofLineSnapshot]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label("分步推演（点击行可回看当时 Goal）", systemImage: "list.number")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
            }

            VStack(spacing: 4) {
                ForEach(snapshots) { snap in
                    let isSelected = session.inspectedLine == snap.id
                    Button {
                        PlatformHaptics.tap()
                        session.inspectedLine = isSelected ? nil : snap.id
                    } label: {
                        HStack(alignment: .center, spacing: 8) {
                            Text("L\(snap.id)")
                                .font(.system(.caption2, design: .monospaced).weight(.bold))
                                .foregroundStyle(.secondary)
                                .frame(width: 24, alignment: .leading)

                            Text(LeanSyntaxHighlighter.highlight(snap.rawLine.trimmingCharacters(in: .whitespaces), colorScheme: colorScheme))
                                .font(.system(.caption, design: .monospaced))
                                .lineLimit(1)

                            Spacer(minLength: 4)

                            Text(snap.summary)
                                .font(.caption2)
                                .foregroundStyle(snap.diagnostic?.severity == .error ? .red : .secondary)
                                .lineLimit(1)

                            Image(systemName: snap.diagnostic?.severity == .error ? "xmark.circle.fill" : (snap.goalsAfter.isEmpty ? "checkmark.circle.fill" : "chevron.right"))
                                .font(.caption2)
                                .foregroundStyle(snap.diagnostic?.severity == .error ? .red : (snap.goalsAfter.isEmpty ? .green : .secondary))
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(isSelected ? Color.accentColor.opacity(0.14) : Color.codeSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(12)
        .background(Color.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
        )
    }

    private func diagnosticsCard(_ diagnostics: [ProofDiagnostic]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(diagnostics) { diag in
                let accent: Color = diag.severity == .error ? .red : .orange
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Image(systemName: diag.severity == .error ? "exclamationmark.octagon.fill" : "exclamationmark.triangle.fill")
                            .foregroundStyle(accent)
                        Text("第 \(diag.lineNumber) 行 · \(diag.severity == .error ? "策略错误" : "提示")")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(accent)
                        Spacer()

                        if diag.severity == .error, let onRecordMistake {
                            Button {
                                onRecordMistake(session.script, diag.message)
                                PlatformHaptics.tap()
                                mistakeSaved = true
                                DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                                    mistakeSaved = false
                                }
                            } label: {
                                Label(mistakeSaved ? "已记错题" : "记入错题本", systemImage: mistakeSaved ? "checkmark" : "bookmark.fill")
                                    .font(.caption2.weight(.medium))
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.mini)
                        }
                    }

                    Text(diag.message)
                        .font(.caption)
                        .foregroundStyle(.primary)

                    if let suggestion = diag.suggestion {
                        Text("💡 建议：\(suggestion)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(12)
                .background(accent.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(accent.opacity(0.28), lineWidth: 1)
                )
            }
        }
    }

    private var hintsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Button {
                    PlatformHaptics.tap()
                    session.revealNextHint()
                } label: {
                    Label(
                        session.revealedHintCount < challenge.hints.count
                            ? "获取提示 (\(session.revealedHintCount)/\(challenge.hints.count))"
                            : "已展示全部提示",
                        systemImage: "lightbulb.fill"
                    )
                    .font(.caption.weight(.semibold))
                }
                .buttonStyle(.bordered)
                .tint(.orange)
                .disabled(session.revealedHintCount >= challenge.hints.count)

                Spacer()

                Button {
                    PlatformHaptics.tap()
                    session.applyReferenceSolution()
                } label: {
                    Label("填入参考证明", systemImage: "wand.and.stars")
                        .font(.caption.weight(.medium))
                }
                .buttonStyle(.bordered)
            }

            if session.revealedHintCount > 0 {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(0..<min(session.revealedHintCount, challenge.hints.count), id: \.self) { idx in
                        HStack(alignment: .top, spacing: 8) {
                            Text("提示 \(idx + 1)")
                                .font(.caption2.weight(.bold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.orange.opacity(0.18))
                                .foregroundStyle(.orange)
                                .clipShape(Capsule())
                            Text(challenge.hints[idx])
                                .font(.caption)
                                .foregroundStyle(.primary)
                        }
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.orange.opacity(0.07))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
    }
}
