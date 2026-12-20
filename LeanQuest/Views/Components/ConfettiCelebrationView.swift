import SwiftUI

/// Lesson completion celebration card (Goals accomplished! 🎉)
public struct ConfettiCelebrationView: View {
    public let title: String
    public let xpEarned: Int
    public let hasNextLesson: Bool
    public let onNextLesson: () -> Void
    public let onDismiss: () -> Void

    @Environment(AppStore.self) private var store
    @State private var pulse = false

    public var body: some View {
        let lang = store.language

        VStack(spacing: 14) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color.green.opacity(0.16))
                        .frame(width: 48, height: 48)
                        .scaleEffect(pulse ? 1.08 : 0.96)
                    Image(systemName: "checkmark.seal.fill")
                        .font(.title2)
                        .foregroundStyle(.green)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("Goals accomplished! 🎉")
                        .font(.headline)
                        .foregroundStyle(.green)
                    Text(lang.t("Completed \"\(title)\" · +\(xpEarned) XP", "已证毕「\(title)」 · 获得 +\(xpEarned) XP"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }

            HStack(spacing: 10) {
                Button(action: onDismiss) {
                    Text(lang.t("Stay & Review", "留在本关复盘"))
                        .font(.subheadline.weight(.medium))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.bordered)

                if hasNextLesson {
                    Button(action: onNextLesson) {
                        Label(lang.t("Next Lesson", "下一关"), systemImage: "arrow.right")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.green)
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.cardBackground)
                .shadow(color: Color.green.opacity(0.15), radius: 12, y: 4)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.green.opacity(0.45), lineWidth: 1.5)
        )
        .onAppear {
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}
