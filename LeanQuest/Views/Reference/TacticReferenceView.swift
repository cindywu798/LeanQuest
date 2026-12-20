import SwiftUI

/// Lean 4 Tactic Reference Manual (filter, search, bookmark, Before/After Goal diffs, one-tap copy)
public struct TacticReferenceView: View {
    @Environment(AppStore.self) private var store
    @State private var searchText: String = ""
    @State private var selectedCategory: TacticCategory? = nil
    @State private var showBookmarksOnly: Bool = false
    @State private var expandedTacticId: String? = "intro"
    @State private var copiedId: String?

    private var filteredTactics: [TacticDoc] {
        store.tactics.filter { doc in
            if showBookmarksOnly && !store.isBookmarked(tacticId: doc.id) {
                return false
            }
            if let cat = selectedCategory, doc.category != cat {
                return false
            }
            if !searchText.trimmingCharacters(in: .whitespaces).isEmpty {
                let q = searchText.lowercased()
                return doc.name.lowercased().contains(q)
                    || doc.summary.lowercased().contains(q)
                    || doc.detail.lowercased().contains(q)
                    || doc.signature.lowercased().contains(q)
            }
            return true
        }
    }

    public init() {}

    public var body: some View {
        let lang = store.language

        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                // Category filter bar
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        filterPill(title: lang.t("All", "全部"), isSelected: selectedCategory == nil && !showBookmarksOnly) {
                            selectedCategory = nil
                            showBookmarksOnly = false
                        }

                        filterPill(title: lang.t("★ Saved", "★ 已收藏"), isSelected: showBookmarksOnly) {
                            showBookmarksOnly.toggle()
                            if showBookmarksOnly { selectedCategory = nil }
                        }

                        ForEach(TacticCategory.allCases) { category in
                            filterPill(title: category.localizedTitle(lang), isSelected: selectedCategory == category) {
                                showBookmarksOnly = false
                                selectedCategory = (selectedCategory == category) ? nil : category
                            }
                        }
                    }
                    .padding(.vertical, 2)
                }

                if filteredTactics.isEmpty {
                    ContentUnavailableView(
                        lang.t("No Matching Tactics", "未找到匹配的 Tactic"),
                        systemImage: "magnifyingglass",
                        description: Text(
                            lang.t(
                                "Try searching intro, rw, induction, or clear your bookmark filter.",
                                "尝试搜索 intro、rw、induction 或取消收藏筛选。"
                            )
                        )
                    )
                    .padding(.top, 40)
                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(filteredTactics) { doc in
                            tacticCard(doc, lang: lang)
                        }
                    }
                }
            }
            .padding()
        }
        .background(Color.surfaceBackground)
        .searchable(
            text: $searchText,
            prompt: lang.t("Search tactics (e.g. rw, induction, ring)", "搜索策略名称或用途（如 rw、归纳、等价）")
        )
        .navigationTitle(lang.t("Tactic Reference", "Tactic 速查手册"))
    }

    private func filterPill(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            PlatformHaptics.tap()
            action()
        } label: {
            Text(title)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(isSelected ? Color.accentColor : Color.cardBackground)
                .foregroundStyle(isSelected ? .white : .primary)
                .clipShape(Capsule())
                .overlay(
                    Capsule()
                        .strokeBorder(Color.primary.opacity(isSelected ? 0 : 0.08), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }

    private func tacticCard(_ doc: TacticDoc, lang: AppLanguage) -> some View {
        let isExpanded = expandedTacticId == doc.id
        let isStarred = store.isBookmarked(tacticId: doc.id)

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(doc.name)
                            .font(.system(.headline, design: .monospaced))
                            .foregroundStyle(Color.accentColor)

                        Text(doc.isCoreLean4 ? "Core" : "Mathlib")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background((doc.isCoreLean4 ? Color.teal : Color.purple).opacity(0.14))
                            .foregroundStyle(doc.isCoreLean4 ? .teal : .purple)
                            .clipShape(Capsule())

                        Text(doc.category.localizedTitle(lang))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }

                    Text(doc.signature)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.secondary)

                    Text(doc.summary)
                        .font(.subheadline)
                        .foregroundStyle(.primary)
                }

                Spacer()

                Button {
                    PlatformHaptics.tap()
                    store.toggleBookmark(tacticId: doc.id)
                } label: {
                    Image(systemName: isStarred ? "star.fill" : "star")
                        .foregroundStyle(isStarred ? .yellow : .secondary)
                        .padding(6)
                }
                .buttonStyle(.plain)
            }
            .contentShape(Rectangle())
            .onTapGesture {
                withAnimation(.snappy) {
                    expandedTacticId = isExpanded ? nil : doc.id
                }
            }

            if isExpanded {
                Divider()

                Text(doc.detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineSpacing(3)

                HStack(alignment: .top, spacing: 8) {
                    goalCompareBox(title: lang.t("Before Goal", "执行前 Goal"), content: doc.beforeGoal, tint: .secondary)
                    Image(systemName: "arrow.right")
                        .font(.caption.bold())
                        .foregroundStyle(Color.accentColor)
                        .padding(.top, 22)
                    goalCompareBox(title: lang.t("After Goal", "执行后 Goal"), content: doc.afterGoal, tint: .green)
                }

                HStack {
                    Text(doc.exampleCode)
                        .font(.system(.caption, design: .monospaced))
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.codeSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                    Button {
                        PlatformClipboard.copy(doc.exampleCode)
                        PlatformHaptics.tap()
                        copiedId = doc.id
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                            if copiedId == doc.id { copiedId = nil }
                        }
                    } label: {
                        Image(systemName: copiedId == doc.id ? "checkmark" : "doc.on.doc")
                            .padding(10)
                            .background(Color.accentColor.opacity(0.12))
                            .foregroundStyle(Color.accentColor)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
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

    private func goalCompareBox(title: String, content: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(tint)
            Text(content)
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(8)
        .background(Color.codeSurface)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}
