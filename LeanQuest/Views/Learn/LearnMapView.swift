import SwiftUI

/// 闯关式 Lean 4 学习地图首页
public struct LearnMapView: View {
    @Environment(AppStore.self) private var store
    @Binding public var navigationPath: NavigationPath

    public init(navigationPath: Binding<NavigationPath>) {
        self._navigationPath = navigationPath
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                heroProgressCard

                ForEach(CurriculumData.chapters) { chapter in
                    chapterSection(chapter)
                }
            }
            .padding()
        }
        .background(Color.surfaceBackground)
        .navigationTitle("LeanQuest")
    }

    // MARK: - 顶部每日打卡与继续学习 Hero 卡片

    private var heroProgressCard: some View {
        let nextLesson = store.nextRecommendedLesson

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Lv.\(store.currentLevel) · \(store.levelTitle)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.accentColor)
                    Text("Lean 4 证明工坊")
                        .font(.title2.bold())
                    Text("已完成 \(store.completedCount)/\(store.totalLessonCount) 关 · 累计 \(store.progress.totalXP) XP")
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
                    Text("连续天数")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.orange.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            // 今日 XP 目标进度条
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("今日打卡目标")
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

            // 一键继续学习 CTA
            Button {
                PlatformHaptics.tap()
                navigationPath.append(nextLesson)
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(store.completedCount == 0 ? "开始第一课" : "继续下一关")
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

    // MARK: - 章节与闯关节点卡片

    private func chapterSection(_ chapter: Chapter) -> some View {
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
                        Text("第 \(chapter.number) 章 · \(chapter.difficulty.rawValue)")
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
                    lessonRow(lesson: lesson, tint: tint, isLast: idx == chapter.lessons.count - 1)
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

    private func lessonRow(lesson: Lesson, tint: Color, isLast: Bool) -> some View {
        let completed = store.isCompleted(lesson)
        let isNext = store.nextRecommendedLesson.id == lesson.id

        return Button {
            PlatformHaptics.tap()
            navigationPath.append(lesson)
        } label: {
            HStack(spacing: 12) {
                // 节点图标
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
                            Text("推荐")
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
