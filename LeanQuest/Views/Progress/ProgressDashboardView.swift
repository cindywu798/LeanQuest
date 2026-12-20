import SwiftUI

/// Daily streaks, study analytics, chapter mastery, achievements, mistake notes & settings
public struct ProgressDashboardView: View {
    @Environment(AppStore.self) private var store
    @State private var showSettings = false
    @State private var showResetConfirm = false

    public init() {}

    public var body: some View {
        let lang = store.language

        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                summaryMetricsGrid(lang)
                weeklyCheckInCard(lang)
                dailyGoalSettingCard(lang)
                languageSettingCard(lang)
                chapterMasteryCard(lang)
                achievementsCard(lang)
                mistakeNotebookCard(lang)
            }
            .padding()
        }
        .background(Color.surfaceBackground)
        .navigationTitle(lang.t("Progress & Streaks", "打卡与统计"))
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    PlatformHaptics.tap()
                    showSettings = true
                } label: {
                    Image(systemName: "gearshape")
                }
                .accessibilityLabel(lang.t("Settings", "设置"))
            }
            ToolbarItem(placement: .automatic) {
                Button(role: .destructive) {
                    showResetConfirm = true
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                }
                .help(lang.t("Reset local progress", "重置本地学习进度"))
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsSheetView()
        }
        .confirmationDialog(
            lang.t("Reset all local study progress and streaks?", "确定要重置所有学习进度与打卡记录吗？"),
            isPresented: $showResetConfirm
        ) {
            Button(lang.t("Reset Progress", "重置进度"), role: .destructive) {
                store.resetProgress()
            }
            Button(lang.t("Cancel", "取消"), role: .cancel) {}
        }
    }

    // MARK: - Top Metrics Grid

    private func summaryMetricsGrid(_ lang: AppLanguage) -> some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            metricTile(
                title: lang.t("Day Streak", "连续打卡"),
                value: lang.t("\(store.currentStreakDays)d", "\(store.currentStreakDays) 天"),
                icon: "flame.fill",
                tint: .orange
            )
            metricTile(
                title: lang.t("Total XP", "累计经验"),
                value: "\(store.progress.totalXP) XP",
                icon: "bolt.fill",
                tint: .yellow
            )
            metricTile(
                title: lang.t("Lessons", "通关进度"),
                value: "\(store.completedCount) / \(store.totalLessonCount)",
                icon: "checkmark.seal.fill",
                tint: .green
            )
            metricTile(
                title: lang.t("Rank", "当前段位"),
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
                .minimumScaleFactor(0.75)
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

    // MARK: - 7-Day Activity Chart

    private func weeklyCheckInCard(_ lang: AppLanguage) -> some View {
        let days = store.recentSevenDays
        let maxXP = max(store.progress.dailyGoalXP, days.map(\.record.xpEarned).max() ?? 60)

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(lang.t("Last 7 Days", "近 7 天学习打卡"), systemImage: "calendar")
                    .font(.headline)
                Spacer()
                Text(lang.t("Today +\(store.todayRecord.xpEarned) XP", "今日 +\(store.todayRecord.xpEarned) XP"))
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

    // MARK: - Daily XP Goal Selector

    private func dailyGoalSettingCard(_ lang: AppLanguage) -> some View {
        let presets: [(Int, String)] = [
            (30, lang.t("Casual", "轻松")),
            (60, lang.t("Regular", "标准")),
            (100, lang.t("Serious", "进阶")),
            (150, lang.t("Intense", "硬核"))
        ]
        return VStack(alignment: .leading, spacing: 10) {
            Label(lang.t("Daily XP Goal", "每日 XP 目标"), systemImage: "target")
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

    // MARK: - Inline Language Switcher Card

    private func languageSettingCard(_ lang: AppLanguage) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(lang.t("Language / 语言", "语言 / Language"), systemImage: "globe")
                .font(.headline)

            HStack(spacing: 8) {
                ForEach(AppLanguage.allCases) { option in
                    let isSelected = store.language == option
                    Button {
                        PlatformHaptics.tap()
                        store.language = option
                    } label: {
                        Text(option.displayName)
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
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

    // MARK: - Chapter Mastery

    private func chapterMasteryCard(_ lang: AppLanguage) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(lang.t("Course Mastery", "课程掌握度"), systemImage: "chart.bar.fill")
                .font(.headline)

            ForEach(store.chapters) { chapter in
                let ratio = store.chapterProgress(chapter)
                let tint = Color(hex: chapter.accentHex)
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text(lang.t("Ch. \(chapter.number) · \(chapter.title)", "第 \(chapter.number) 章 · \(chapter.title)"))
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

    // MARK: - Achievements

    private func achievementsCard(_ lang: AppLanguage) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(lang.t("Achievements", "证明成就徽章"), systemImage: "rosette")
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

    // MARK: - Mistake Notebook

    private func mistakeNotebookCard(_ lang: AppLanguage) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(
                    lang.t("Mistake Notes (\(store.progress.mistakeNotes.count))", "错题本 (\(store.progress.mistakeNotes.count))"),
                    systemImage: "bookmark.slash"
                )
                .font(.headline)
                Spacer()
            }

            if store.progress.mistakeNotes.isEmpty {
                Text(
                    lang.t(
                        "When a tactic error appears in the workbench, tap \"Save Note\" to keep it here for review.",
                        "在证明工作台遇到策略报错时，点击「记入错题本」即可沉淀在这里随时复盘。"
                    )
                )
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

// MARK: - Settings Sheet (Language Switcher, Daily Goal, Reset & About)

public struct SettingsSheetView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var showResetConfirm = false

    public init() {}

    public var body: some View {
        let lang = store.language

        NavigationStack {
            Form {
                Section(header: Text(lang.t("Language / 语言", "语言 / Language"))) {
                    ForEach(AppLanguage.allCases) { option in
                        Button {
                            PlatformHaptics.tap()
                            store.language = option
                        } label: {
                            HStack {
                                Text(option.displayName)
                                    .foregroundStyle(.primary)
                                Spacer()
                                if store.language == option {
                                    Image(systemName: "checkmark")
                                        .fontWeight(.semibold)
                                        .foregroundStyle(Color.accentColor)
                                }
                            }
                        }
                    }
                }

                Section(header: Text(lang.t("Daily XP Goal", "每日 XP 目标"))) {
                    Picker(
                        lang.t("Target XP", "目标 XP"),
                        selection: Binding(
                            get: { store.progress.dailyGoalXP },
                            set: { store.updateDailyGoalXP($0) }
                        )
                    ) {
                        Text(lang.t("30 XP · Casual", "30 XP · 轻松")).tag(30)
                        Text(lang.t("60 XP · Regular", "60 XP · 标准")).tag(60)
                        Text(lang.t("100 XP · Serious", "100 XP · 进阶")).tag(100)
                        Text(lang.t("150 XP · Intense", "150 XP · 硬核")).tag(150)
                    }
                }

                Section(header: Text(lang.t("Data & Privacy", "数据与隐私"))) {
                    Text(
                        lang.t(
                            "100% offline. All study progress, drafts, and notes are stored locally on your device. No account or tracking.",
                            "100% 离线运行。所有学习进度、草稿与错题均仅保存在本机设备，无账号注册、无数据追踪。"
                        )
                    )
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                    Button(role: .destructive) {
                        showResetConfirm = true
                    } label: {
                        Label(lang.t("Reset Local Progress", "重置本地学习进度"), systemImage: "arrow.counterclockwise")
                    }
                }

                Section(header: Text(lang.t("About", "关于"))) {
                    HStack {
                        Text(lang.t("App", "应用"))
                        Spacer()
                        Text("LeanQuest (Lean4Quest)")
                            .foregroundStyle(.secondary)
                    }
                    HStack {
                        Text(lang.t("Version", "版本"))
                        Spacer()
                        Text("1.0")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle(lang.t("Settings", "设置"))
            .inlineTitleDisplayModeIfiOS()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(lang.t("Done", "完成")) {
                        dismiss()
                    }
                }
            }
            .confirmationDialog(
                lang.t("Reset all local study progress and streaks?", "确定要重置所有学习进度与打卡记录吗？"),
                isPresented: $showResetConfirm
            ) {
                Button(lang.t("Reset Progress", "重置进度"), role: .destructive) {
                    store.resetProgress()
                }
                Button(lang.t("Cancel", "取消"), role: .cancel) {}
            }
        }
    }
}
