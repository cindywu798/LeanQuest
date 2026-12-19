import SwiftUI

/// 单个关卡的沉浸式学习页（微课概念卡片 + 互动测验 / 代码补全 / 证明工作台）
public struct LessonDetailView: View {
    public let lesson: Lesson
    public let onNavigateToLesson: (Lesson) -> Void

    @Environment(AppStore.self) private var store
    @State private var session: LessonSessionViewModel

    @MainActor
    public init(lesson: Lesson, onNavigateToLesson: @escaping (Lesson) -> Void) {
        self.lesson = lesson
        self.onNavigateToLesson = onNavigateToLesson
        _session = State(initialValue: LessonSessionViewModel(lesson: lesson))
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // 概念讲解 / 互动实战 切换分段器
                if !lesson.concepts.isEmpty {
                    Picker("学习阶段", selection: $session.activePhase) {
                        ForEach(LessonSessionViewModel.LessonPhase.allCases, id: \.self) { phase in
                            Text(phase.rawValue).tag(phase)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                // 通关庆祝横幅
                if session.showCompletionBanner {
                    let next = CurriculumData.nextLesson(after: lesson.id)
                    ConfettiCelebrationView(
                        title: lesson.title,
                        xpEarned: lesson.xpReward,
                        hasNextLesson: next != nil,
                        onNextLesson: {
                            if let next {
                                onNavigateToLesson(next)
                            }
                        },
                        onDismiss: {
                            session.showCompletionBanner = false
                        }
                    )
                    .transition(.move(edge: .top).combined(with: .opacity))
                }

                if session.activePhase == .concepts {
                    conceptsSection
                } else {
                    exerciseSection
                }
            }
            .padding()
        }
        .background(Color.surfaceBackground)
        .navigationTitle("\(lesson.code) \(lesson.title)")
        .inlineTitleDisplayModeIfiOS()
        .onAppear {
            if let saved = store.savedDraft(for: lesson.id), !saved.isEmpty, session.script.isEmpty {
                session.updateScript(saved)
            }
        }
        .onChange(of: session.script) { _, newScript in
            store.saveDraft(lessonId: lesson.id, script: newScript)
        }
        .onChange(of: session.showCompletionBanner) { _, completed in
            if completed && !session.didRecordCompletionThisSession {
                session.didRecordCompletionThisSession = true
                store.markLessonCompleted(lesson, script: session.script.isEmpty ? nil : session.script)
                PlatformHaptics.success()
            }
        }
    }

    // MARK: - 概念微课区域

    private var conceptsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(Array(lesson.concepts.enumerated()), id: \.element.id) { idx, card in
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("要点 \(idx + 1)")
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.accentColor.opacity(0.14))
                            .foregroundStyle(Color.accentColor)
                            .clipShape(Capsule())
                        Spacer()
                        Text("约 \(lesson.estimatedMinutes) 分钟")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }

                    Text(card.title)
                        .font(.headline)

                    Text(card.body)
                        .font(.subheadline)
                        .foregroundStyle(.primary)
                        .lineSpacing(4)

                    if let snippet = card.codeSnippet {
                        CodeHighlightView(code: snippet)
                    }

                    if let callout = card.callout {
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "lightbulb.fill")
                                .foregroundStyle(.orange)
                            Text(callout)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.orange.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }
                .padding(16)
                .background(Color.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                )
            }

            Button {
                PlatformHaptics.tap()
                withAnimation {
                    session.activePhase = .practice
                }
            } label: {
                HStack {
                    Text("进入互动实战")
                        .font(.headline)
                    Spacer()
                    Image(systemName: "arrow.right")
                        .font(.headline)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
                .background(Color.accentColor)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - 互动练习区（测验 / 代码补全 / 证明工作台）

    @ViewBuilder
    private var exerciseSection: some View {
        switch lesson.exercise {
        case .quiz(let quiz):
            quizView(quiz)
        case .codeCompletion(let completion):
            codeCompletionView(completion)
        case .proof(let challenge):
            ProofWorkbenchView(
                session: session,
                challenge: challenge,
                onRecordMistake: { code, err in
                    store.recordMistake(lesson: lesson, attemptedCode: code, errorMessage: err)
                }
            )
        }
    }

    private func quizView(_ quiz: QuizExercise) -> some View {
        let question = quiz.questions[min(session.currentQuizIndex, quiz.questions.count - 1)]

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("概念测验 \(session.currentQuizIndex + 1) / \(quiz.questions.count)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.accentColor)
                Spacer()
                ProgressView(value: Double(session.currentQuizIndex + 1), total: Double(quiz.questions.count))
                    .frame(width: 90)
            }

            Text(question.prompt)
                .font(.headline)
                .lineSpacing(3)

            if let context = question.codeContext {
                CodeHighlightView(code: context, showLineNumbers: false, showCopyButton: false)
            }

            VStack(spacing: 10) {
                ForEach(Array(question.options.enumerated()), id: \.offset) { idx, option in
                    let isSelected = session.selectedQuizOption == idx
                    let isCorrect = idx == question.correctIndex
                    let borderColor: Color = {
                        if !session.quizSubmitted {
                            return isSelected ? Color.accentColor : Color.primary.opacity(0.10)
                        }
                        if isCorrect { return .green }
                        if isSelected && !isCorrect { return .red }
                        return Color.primary.opacity(0.08)
                    }()

                    Button {
                        guard !session.quizSubmitted else { return }
                        PlatformHaptics.tap()
                        session.selectedQuizOption = idx
                    } label: {
                        HStack {
                            Text(option)
                                .font(.system(.subheadline, design: .monospaced))
                                .foregroundStyle(.primary)
                            Spacer()
                            if session.quizSubmitted {
                                if isCorrect {
                                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                                } else if isSelected {
                                    Image(systemName: "xmark.circle.fill").foregroundStyle(.red)
                                }
                            } else {
                                Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                                    .foregroundStyle(isSelected ? Color.accentColor : .secondary)
                            }
                        }
                        .padding(14)
                        .background(Color.codeSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(borderColor, lineWidth: isSelected || (session.quizSubmitted && isCorrect) ? 1.8 : 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            if session.quizSubmitted {
                let passed = session.selectedQuizOption == question.correctIndex
                VStack(alignment: .leading, spacing: 6) {
                    Label(passed ? "回答正确！" : "再看一眼解析：", systemImage: passed ? "checkmark.seal.fill" : "info.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(passed ? .green : .orange)
                    Text(question.explanation)
                        .font(.caption)
                        .foregroundStyle(.primary)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background((passed ? Color.green : Color.orange).opacity(0.10))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                Button {
                    PlatformHaptics.tap()
                    _ = session.advanceQuiz()
                } label: {
                    Text(session.currentQuizIndex + 1 < quiz.questions.count ? "下一题" : "完成本关")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)
            } else {
                Button {
                    let ok = session.submitQuizAnswer()
                    if ok { PlatformHaptics.success() } else { PlatformHaptics.error() }
                } label: {
                    Text("提交答案")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)
                .disabled(session.selectedQuizOption == nil)
            }
        }
        .padding(16)
        .background(Color.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func codeCompletionView(_ ex: CodeCompletionExercise) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 10) {
                Label("函数定义补全", systemImage: "curlybraces")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.accentColor)

                Text(ex.prompt)
                    .font(.subheadline)

                VStack(alignment: .leading, spacing: 6) {
                    Text(ex.codePrefix)
                        .font(.system(.footnote, design: .monospaced))
                        .foregroundStyle(.secondary)

                    TextField(ex.placeholder, text: $session.completionInput)
                        .font(.system(.subheadline, design: .monospaced))
                        .leanCodeInputBehavior()
                        .padding(10)
                        .background(Color.cardBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(Color.accentColor.opacity(0.45), lineWidth: 1.2)
                        )

                    Text(ex.codeSuffix)
                        .font(.system(.footnote, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
                .padding(12)
                .background(Color.codeSurface)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                // 候选拼装块
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(ex.chips, id: \.self) { chip in
                            Button {
                                PlatformHaptics.tap()
                                session.completionInput = chip
                            } label: {
                                Text(chip)
                                    .font(.system(.footnote, design: .monospaced).weight(.semibold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(Color.accentColor.opacity(0.10))
                                    .foregroundStyle(Color.accentColor)
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Button {
                    let ok = session.checkCodeCompletion()
                    if ok { PlatformHaptics.success() } else { PlatformHaptics.error() }
                } label: {
                    Label("运行 #eval 验证", systemImage: "play.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)

                if let feedback = session.completionFeedback {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(feedback)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(session.completionPassed ? .green : .red)
                        if session.completionPassed {
                            Text(ex.explanation)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background((session.completionPassed ? Color.green : Color.red).opacity(0.10))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
            .padding(16)
            .background(Color.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

            LeanSymbolToolbar { symbol in
                session.insertSymbol(symbol)
            }
        }
    }
}
