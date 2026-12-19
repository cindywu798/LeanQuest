import SwiftUI

/// 每日打卡、连续学习统计、章节掌握度、成就徽章与错题本
public struct ProgressDashboardView: View {
    @Environment(AppStore.self) private var store
    @State private var showResetConfirm = false

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                summaryMetricsGrid
                weeklyCheckInCard
                dailyGoalSettingCard
                chapterMasteryCard
                achievementsCard
                mistakeNotebookCard
            }
            .padding()
        }
        .background(Color.surfaceBackground)
        .navigationTitle("打卡与统计")
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button(role: .destructive) {
                    showResetConfirm = true
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                }
                .help("重置本地学习进度")
            }
        }
        .confirmationDialog("确定要重置所有学习进度与打卡记录吗？", isPresented: $showResetConfirm) {
            Button("重置进度", role: .destructive) {
                store.resetProgress()
            }
            Button("取消", role: .cancel) {}
        }
    }

    // MARK: - 顶部四项关键指标

    private var summaryMetricsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            metricTile(
                title: "连续打卡",
                value: "\(store.currentStreakDays) 天",
                icon: "flame.fill",
                tint: .orange
            )
            metricTile(
                title: "累计经验",
                value: "\(store.progress.totalXP) XP",
                icon: "bolt.fill",
                tint: .yellow
            )
            metricTile(
                title: "通关进度",
                value: "\(store.completedCount) / \(store.totalLessonCount)",
                icon: "checkmark.seal.fill",
                tint: .green
            )
            metricTile(
                title: "当前段位",
                value: store.levelTitle,
                icon: "graduationcap.fill",
                tint: Color.accentColor
            )
        }
    }

    private func metricTile(title: String, value: String, icon: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(tint)
                Spacer()
            }
            Text(value)
                .font(.title3.bold().monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .background(Color.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
        )
    }

    // MARK: - 近 7 日打卡柱状日历

    private var weeklyCheckInCard: some View {
        let days = store.recentSevenDays
        let maxXP = max(store.progress.dailyGoalXP, days.map(\.record.xpEarned).max() ?? 60)

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("近 7 天学习打卡", systemImage: "calendar")
                    .font(.headline)
                Spacer()
                Text("今日 +\(store.todayRecord.xpEarned) XP")
                    .font(.caption.monospacedDigit().weight(.semibold))
                    .foregroundStyle(store.todayGoalRatio >= 1 ? .green : Color.accentColor)
            }

            HStack(alignment: .bottom, spacing: 10) {
                ForEach(days, id: \.key) { item in
                    let ratio = maxXP > 0 ? Double(item.record.xpEarned) / Double(maxXP) : 0
                    let reachedGoal = item.record.xpEarned >= store.progress.dailyGoalXP

                    VStack(spacing: 6) {
                        Text(item.record.xpEarned > 0 ? "\(item.record.xpEarned)" : "")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .frame(height: 14)

                        ZStack(alignment: .bottom) {
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(Color.primary.opacity(0.06))
                                .frame(height: 76)
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(reachedGoal ? Color.green : (item.record.xpEarned > 0 ? Color.accentColor : Color.clear))
                                .frame(height: max(item.record.xpEarned > 0 ? 10 : 0, CGFloat(ratio) * 76))
                        }

                        Text(item.label)
                            .font(.caption2.weight(item.isToday ? .bold : .regular))
                            .foregroundStyle(item.isToday ? Color.accentColor : .secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(16)
        .background(Color.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
        )
    }

    // MARK: - 每日目标档位设置

    private var dailyGoalSettingCard: some View {
        let presets = [(30, "轻松"), (60, "标准"), (100, "进阶"), (150, "硬核")]
        return VStack(alignment: .leading, spacing: 10) {
            Label("每日 XP 目标", systemImage: "target")
                .font(.headline)

            HStack(spacing: 8) {
                ForEach(presets, id: \.0) { xp, label in
                    let isSelected = store.progress.dailyGoalXP == xp
                    Button {
                        PlatformHaptics.tap()
                        store.updateDailyGoalXP(xp)
                    } label: {
                        VStack(spacing: 2) {
                            Text("\(xp)")
                                .font(.subheadline.bold().monospacedDigit())
                            Text(label)
                                .font(.caption2)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(isSelected ? Color.accentColor : Color.codeSurface)
                        .foregroundStyle(isSelected ? .white : .primary)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .background(Color.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
        )
    }

    // MARK: - 章节掌握度

    private var chapterMasteryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("课程掌握度", systemImage: "chart.bar.fill")
                .font(.headline)

            ForEach(CurriculumData.chapters) { chapter in
                let ratio = store.chapterProgress(chapter)
                let tint = Color(hex: chapter.accentHex)
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text("第 \(chapter.number) 章 · \(chapter.title)")
                            .font(.subheadline.weight(.medium))
                        Spacer()
                        Text("\(Int(ratio * 100))%")
                            .font(.caption.monospacedDigit().weight(.semibold))
                            .foregroundStyle(tint)
                    }
                    ProgressView(value: ratio)
                        .tint(tint)
                }
            }
        }
        .padding(16)
        .background(Color.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
        )
    }

    // MARK: - 成就徽章墙

    private var achievementsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("证明成就徽章", systemImage: "rosette")
                .font(.headline)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(store.achievements) { badge in
                    HStack(spacing: 10) {
                        Image(systemName: badge.iconName)
                            .font(.title3)
                            .foregroundStyle(badge.isUnlocked ? .orange : .secondary.opacity(0.4))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(badge.title)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(badge.isUnlocked ? .primary : .secondary)
                            Text(badge.subtitle)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(10)
                    .background(badge.isUnlocked ? Color.orange.opacity(0.09) : Color.codeSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
        .padding(16)
        .background(Color.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
        )
    }

    // MARK: - 错题笔记回顾

    private var mistakeNotebookCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("错题本 (\(store.progress.mistakeNotes.count))", systemImage: "bookmark.slash")
                    .font(.headline)
                Spacer()
            }

            if store.progress.mistakeNotes.isEmpty {
                Text("在证明工作台遇到策略报错时，点击「记入错题本」即可沉淀在这里随时复盘。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(store.progress.mistakeNotes) { note in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(note.lessonTitle)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(Color.accentColor)
                            Spacer()
                            Button {
                                store.removeMistake(id: note.id)
                            } label: {
                                Image(systemName: "trash")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                        }
                        Text(note.attemptedCode)
                            .font(.system(.caption2, design: .monospaced))
                            .padding(8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.codeSurface)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        Text(note.errorMessage)
                            .font(.caption2)
                            .foregroundStyle(.red)
                    }
                    .padding(10)
                    .background(Color.red.opacity(0.05))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
        .padding(16)
        .background(Color.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
        )
    }
}
