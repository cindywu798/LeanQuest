import SwiftUI

/// Custom mobile Lean 4 math symbol toolbar with backslash shortcut hints
public struct LeanSymbolToolbar: View {
    public let onInsert: (String) -> Void

    @Environment(AppStore.self) private var store
    @State private var selectedCategory: SymbolCategory = .logic

    public init(onInsert: @escaping (String) -> Void) {
        self.onInsert = onInsert
    }

    public var body: some View {
        let lang = store.language

        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Label(lang.t("Lean 4 Symbols", "Lean 4 符号栏"), systemImage: "keyboard")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                Spacer()

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(SymbolCategory.allCases) { category in
                            let isSelected = selectedCategory == category
                            Button {
                                PlatformHaptics.tap()
                                selectedCategory = category
                            } label: {
                                Text(category.localizedTitle(lang))
                                    .font(.caption2.weight(.semibold))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(isSelected ? Color.accentColor : Color.primary.opacity(0.06))
                                    .foregroundStyle(isSelected ? .white : .secondary)
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(LeanSymbolCatalog.symbols(for: selectedCategory)) { item in
                        Button {
                            PlatformHaptics.tap()
                            onInsert(item.symbol)
                        } label: {
                            VStack(spacing: 2) {
                                Text(item.symbol)
                                    .font(.system(.body, design: .monospaced).weight(.semibold))
                                    .foregroundStyle(.primary)
                                Text(item.shortcut)
                                    .font(.system(size: 10, design: .monospaced))
                                    .foregroundStyle(.secondary)
                            }
                            .frame(minWidth: 50)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 7)
                            .background(Color.codeSurface)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(Color.primary.opacity(0.10), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(item.localizedName(lang)) \(item.symbol)")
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
