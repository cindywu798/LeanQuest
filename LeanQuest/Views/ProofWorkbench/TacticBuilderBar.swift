import SwiftUI

/// Quick tactic chip bar for effortless mobile proof assembly
public struct TacticBuilderBar: View {
    public let chips: [TacticChip]
    public let onSelectChip: (TacticChip) -> Void

    @Environment(AppStore.self) private var store

    public init(chips: [TacticChip], onSelectChip: @escaping (TacticChip) -> Void) {
        self.chips = chips
        self.onSelectChip = onSelectChip
    }

    public var body: some View {
        let lang = store.language

        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label(
                    lang.t("Quick Tactics (tap to append)", "快捷拼装 Tactic（点击追加到证明）"),
                    systemImage: "puzzlepiece.extension.fill"
                )
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                Spacer()
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(chips) { chip in
                        Button {
                            PlatformHaptics.tap()
                            onSelectChip(chip)
                        } label: {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(chip.label)
                                    .font(.system(.footnote, design: .monospaced).weight(.semibold))
                                    .foregroundStyle(Color.accentColor)
                                Text(chip.brief)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color.accentColor.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(Color.accentColor.opacity(0.25), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 1)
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
}
