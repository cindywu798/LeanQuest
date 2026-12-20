import SwiftUI

/// Chapter & lesson roadmap home screen
public struct LearnMapView: View {
    @Environment(AppStore.self) private var store
    @Binding public var navigationPath: NavigationPath
    @State private var showSettings = false

    public init(navigationPath: Binding<NavigationPath>) {
        self._navigationPath = navigationPath
    }

    public var body: some View {
        let lang = store.language

        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                heroProgressCard(lang)

                ForEach(store.chapters) { chapter in
                    chapterSection(chapter, lang: lang)
                }
            }
            .padding()
        }
        .background(Color.surfaceBackground)
        .navigationTitle("LeanQuest")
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
        }
        .sheet(isPresented: $showSettings) {
            SettingsSheetView()
        }
    }

    // MARK: - Hero Progress & Quick Resume Card

    private func heroProgressCard(_ lang: AppLanguage) -> some View {
        let nextLesson = store.nextRecommendedLesson

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Lv.\(store.currentLevel) · \(store.levelTitle)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.accentColor)
                    Text(lang.t("Lean 4 Proof Lab", "Lean 4 证明工坊"))
                        .font(.title2.bold())
                    Text(
                        lang.t(
                            "\(store.completedCount)/\(store.totalLessonCount) Lessons · \(store.progress.totalXP) XP",
                            "已完成 \(store.completedCount)/\(store.totalLessonCount) 关 · 累计 \(store.progress.totalXP) XP"
                        )
                    )
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                }

                Spacer()

                VStack(spacing: 2) {
                    HStack(spacing: 4) {
                        Image(systemName: "flame.fill")
                            .foregroundStyle(.orange)
                        Text("\(store.currentStreakDays)")
                            .font(.title3.bold().monospacedDigit())
                    }
                    Text(lang.t("Day Streak", "连续天数"))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.orange.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            // Today's XP goal progress
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(lang.t("Daily Goal", "今日打卡目标"))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(store.todayRecord.xpEarned) / \(store.progress.dailyGoalXP) XP")
                        .font(.caption.monospacedDigit().weight(.semibold))
                        .foregroundStyle(store.todayGoalRatio >= 1 ? .green : .primary)
                }
                ProgressView(value: store.todayGoalRatio)
                    .tint(store.todayGoalRatio >= 1 ? .green : Color.accentColor)
            }

            // Primary resume CTA
            Button {
                PlatformHaptics.tap()
                navigationPath.append(nextLesson.id)
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(
                            store.completedCount == 0
                                ? lang.t("Start Lesson 1", "开始第一课")
                                : lang.t("Continue Learning", "继续下一关")
                        )
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.85))
                        Text("\(nextLesson.code) \(nextLesson.title)")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.white)
                    }
                    Spacer()
                    Image(systemName: "arrow.right.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(
                    LinearGradient(
                        colors: [Color.accentColor, Color(hex: "#5E5CE6")],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .background(Color.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
        )
    }

    // MARK: - Chapter & Lesson Cards

    private func chapterSection(_ chapter: Chapter, lang: AppLanguage) -> some View {
        let tint = Color(hex: chapter.accentHex)
        let doneCount = store.chapterCompletionCount(chapter)
        let progress = store.chapterProgress(chapter)

        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(tint.opacity(0.15))
                        .frame(width: 44, height: 44)
                    Image(systemName: chapter.iconName)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(tint)
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(
                            lang.t(
                                "Chapter \(chapter.number) · \(chapter.difficulty.localizedTitle(lang))",
                                "第 \(chapter.number) 章 · \(chapter.difficulty.localizedTitle(lang))"
                            )
                        )
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(tint)
                        Spacer()
                        Text("\(doneCount)/\(chapter.lessons.count)")
                            .font(.caption.monospacedDigit().weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    Text(chapter.title)
                        .font(.headline)
                    Text(chapter.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            ProgressView(value: progress)
                .tint(tint)

            VStack(spacing: 8) {
                ForEach(Array(chapter.lessons.enumerated()), id: \.element.id) { idx, lesson in
                    lessonRow(lesson: lesson, tint: tint, isLast: idx == chapter.lessons.count - 1, lang: lang)
                }
            }
        }
        .padding(16)
        .background(Color.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
        )
    }

    private func lessonRow(lesson: Lesson, tint: Color, isLast: Bool, lang: AppLanguage) -> some View {
        let completed = store.isCompleted(lesson)
        let isNext = store.nextRecommendedLesson.id == lesson.id

        return Button {
            PlatformHaptics.tap()
            navigationPath.append(lesson.id)
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(completed ? Color.green : (isNext ? tint : Color.primary.opacity(0.08)))
                        .frame(width: 34, height: 34)
                    if completed {
                        Image(systemName: "checkmark")
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                    } else {
                        Text(lesson.code)
                            .font(.caption2.monospaced().bold())
                            .foregroundStyle(isNext ? .white : .secondary)
                    }
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(lesson.title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        if isNext && !completed {
                            Text(lang.t("Next", "推荐"))
                                .font(.system(size: 10, weight: .bold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(tint.opacity(0.16))
                                .foregroundStyle(tint)
                                .clipShape(Capsule())
                        }
                    }

                    Text(lesson.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)

                    HStack(spacing: 6) {
                        ForEach(lesson.tags.prefix(3), id: \.self) { tag in
                            Text(tag)
                                .font(.system(size: 10, design: .monospaced))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.primary.opacity(0.05))
                                .foregroundStyle(.secondary)
                                .clipShape(Capsule())
                        }
                        Spacer()
                        Text("+\(lesson.xpReward) XP")
                            .font(.caption2.monospacedDigit().weight(.semibold))
                            .foregroundStyle(completed ? .green : .orange)
                    }
                }

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(11)
            .background(isNext && !completed ? tint.opacity(0.07) : Color.codeSurface)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(isNext && !completed ? tint.opacity(0.35) : Color.clear, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}
