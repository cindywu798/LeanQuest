import SwiftUI

/// 实时 Lean 4 Infoview（Goal 状态视图）
/// 模拟 VS Code Lean 4 插件的核心体验：动态展示假设上下文、新增高亮、多子目标与待证目标 ⊢
public struct InfoviewPanel: View {
    public let goals: [ProofGoal]
    public let usedSorry: Bool
    public let inspectedLine: Int?
    public let onClearInspection: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @State private var selectedGoalIndex: Int = 0

    public init(
        goals: [ProofGoal],
        usedSorry: Bool = false,
        inspectedLine: Int? = nil,
        onClearInspection: @escaping () -> Void = {}
    ) {
        self.goals = goals
        self.usedSorry = usedSorry
        self.inspectedLine = inspectedLine
        self.onClearInspection = onClearInspection
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // 顶部状态栏
            HStack(spacing: 8) {
                Label("Lean Infoview", systemImage: "scope")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                goalCountBadge

                Spacer()

                if let line = inspectedLine {
                    Button(action: onClearInspection) {
                        HStack(spacing: 4) {
                            Image(systemName: "clock.arrow.circlepath")
                            Text("第 \(line) 行 · 返回最新")
                        }
                        .font(.caption2.weight(.semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.orange.opacity(0.16))
                        .foregroundStyle(.orange)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }

            if goals.isEmpty {
                accomplishedCard
            } else {
                // 多子目标切换条（如 constructor / induction / cases 后）
                if goals.count > 1 {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(Array(goals.enumerated()), id: \.element.id) { idx, goal in
                                let isSelected = min(selectedGoalIndex, goals.count - 1) == idx
                                Button {
                                    PlatformHaptics.tap()
                                    selectedGoalIndex = idx
                                } label: {
                                    HStack(spacing: 4) {
                                        Text("#\(idx + 1)")
                                            .font(.caption2.monospaced().weight(.bold))
                                        Text(goal.caseTag ?? "goal \(idx + 1)")
                                            .font(.caption2.weight(.medium))
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(isSelected ? Color.accentColor : Color.primary.opacity(0.06))
                                    .foregroundStyle(isSelected ? .white : .primary)
                                    .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                let activeIdx = min(selectedGoalIndex, max(0, goals.count - 1))
                let activeGoal = goals[activeIdx]
                goalDetailCard(activeGoal)
            }
        }
        .padding(14)
        .background(Color.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(goals.isEmpty && !usedSorry ? Color.green.opacity(0.5) : Color.primary.opacity(0.08), lineWidth: 1)
        )
        .onChange(of: goals.count) { _, newCount in
            if selectedGoalIndex >= newCount {
                selectedGoalIndex = 0
            }
        }
    }

    @ViewBuilder
    private var goalCountBadge: some View {
        if goals.isEmpty {
            Text(usedSorry ? "含 sorry" : "No goals")
                .font(.caption2.monospaced().weight(.semibold))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background((usedSorry ? Color.orange : Color.green).opacity(0.16))
                .foregroundStyle(usedSorry ? .orange : .green)
                .clipShape(Capsule())
        } else {
            Text("\(goals.count) \(goals.count == 1 ? "goal" : "goals")")
                .font(.caption2.monospaced().weight(.semibold))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Color.accentColor.opacity(0.14))
                .foregroundStyle(Color.accentColor)
                .clipShape(Capsule())
        }
    }

    private var accomplishedCard: some View {
        HStack(spacing: 12) {
            Image(systemName: usedSorry ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                .font(.title2)
                .foregroundStyle(usedSorry ? .orange : .green)

            VStack(alignment: .leading, spacing: 2) {
                Text(usedSorry ? "证明包含 sorry（未真正证毕）" : "No goals — Goals accomplished! 🎉")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(usedSorry ? .orange : .green)
                Text(usedSorry ? "请替换 sorry 为完整策略，以通过 Lean 4 严格核验。" : "所有子目标已全部闭合，这是一份完整的形式化证明！")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(12)
        .background((usedSorry ? Color.orange : Color.green).opacity(0.09))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func goalDetailCard(_ goal: ProofGoal) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if let tag = goal.caseTag {
                Text(tag)
                    .font(.system(.caption, design: .monospaced).weight(.semibold))
                    .foregroundStyle(.orange)
            }

            // 上下文假设区
            if goal.hypotheses.isEmpty {
                Text("（当前无局部假设）")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(goal.hypotheses) { hyp in
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(hyp.name)
                                .font(.system(.footnote, design: .monospaced).weight(.semibold))
                                .foregroundStyle(hyp.isNew ? Color.green : Color.accentColor)
                            Text(":")
                                .font(.system(.footnote, design: .monospaced))
                                .foregroundStyle(.secondary)
                            Text(LeanSyntaxHighlighter.highlight(hyp.type, colorScheme: colorScheme))
                                .font(.system(.footnote, design: .monospaced))
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 4)
                            if hyp.isNew {
                                Text("NEW")
                                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 2)
                                    .background(Color.green.opacity(0.18))
                                    .foregroundStyle(.green)
                                    .clipShape(Capsule())
                            }
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(hyp.isNew ? Color.green.opacity(0.08) : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    }
                }
            }

            Divider()

            // 待证目标区 ⊢
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("⊢")
                    .font(.system(.body, design: .monospaced).weight(.bold))
                    .foregroundStyle(Color.accentColor)
                Text(LeanSyntaxHighlighter.highlight(goal.target, colorScheme: colorScheme))
                    .font(.system(.subheadline, design: .monospaced).weight(.medium))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(Color.accentColor.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .padding(10)
        .background(Color.codeSurface)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
