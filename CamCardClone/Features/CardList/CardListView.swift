import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct CardListView: View {
    @EnvironmentObject private var environment: AppEnvironment
    @State private var searchText = ""
    @State private var selectedTagID: UUID?
    @State private var activeSheet: ActiveSheet?
    @State private var path = NavigationPath()
    @State private var showSavedBanner = false
    @State private var pendingDelete: BusinessCard?

    /// 单一 sheet 枚举：iOS 16 上同一视图挂多个 .sheet 只有最后一个生效。
    private enum ActiveSheet: Identifiable {
        case scanner
        case manualEntry
        case tags

        var id: Int {
            switch self {
            case .scanner: return 0
            case .manualEntry: return 1
            case .tags: return 2
            }
        }
    }

    private var visibleCards: [BusinessCard] {
        var cards = environment.store.search(searchText)
        if let selectedTagID {
            cards = cards.filter { $0.tagIDs.contains(selectedTagID) }
        }
        return cards
    }

    /// 按创建日期分组（今天 / 昨天 / 具体日期），组内按时间倒序。
    private var groupedCards: [(date: Date, cards: [BusinessCard])] {
        let calendar = Calendar.current
        let groups = Dictionary(grouping: visibleCards) {
            calendar.startOfDay(for: $0.createdAt)
        }
        return groups.keys.sorted(by: >).map { date in
            (date, groups[date]!.sorted { $0.createdAt > $1.createdAt })
        }
    }

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if environment.store.cards.isEmpty {
                    EmptyCardListView(
                        onScan: { activeSheet = .scanner },
                        onManualEntry: { activeSheet = .manualEntry }
                    )
                } else {
                    cardList
                }
            }
            .navigationTitle("名片夹")
            .searchable(text: $searchText, prompt: "搜索姓名、公司、职位、电话、邮箱")
            .toolbar {
                // iOS 16 兼容：不使用 .topBarLeading/.topBarTrailing（iOS 17+）。
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        activeSheet = .tags
                    } label: {
                        Label("标签", systemImage: "tag")
                    }
                    .accessibilityIdentifier("tags-button")
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        activeSheet = .scanner
                    } label: {
                        Label("扫描名片", systemImage: "camera.viewfinder")
                    }
                    .accessibilityIdentifier("scan-button")
                }
            }
            .overlay(alignment: .top) {
                if showSavedBanner {
                    Text("已保存")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(Color.accentColor.opacity(0.9)))
                        .foregroundStyle(.white)
                        .padding(.top, 8)
                        .accessibilityIdentifier("save-success-banner")
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .navigationDestination(for: UUID.self) { id in
                CardDetailView(cardID: id)
            }
            .sheet(item: $activeSheet, onDismiss: { activeSheet = nil }) { sheet in
                switch sheet {
                case .scanner:
                    ScannerView(onSaved: handleSaved)
                case .manualEntry:
                    CardEditView(draft: CardDraft(), isNew: true, onSaved: handleSaved)
                case .tags:
                    TagManagementView(selectedTagID: $selectedTagID)
                }
            }
            .alert("删除这张名片？", isPresented: deleteAlertPresented) {
                Button("删除", role: .destructive) {
                    if let pendingDelete {
                        environment.store.delete(cardID: pendingDelete.id)
                    }
                    pendingDelete = nil
                }
                Button("取消", role: .cancel) { pendingDelete = nil }
            } message: {
                Text("删除后无法恢复")
            }
        }
    }

    private var deleteAlertPresented: Binding<Bool> {
        Binding(
            get: { pendingDelete != nil },
            set: { if !$0 { pendingDelete = nil } }
        )
    }

    private var cardList: some View {
        VStack(spacing: 0) {
            if let selectedTagID, let tag = environment.store.tags.first(where: { $0.id == selectedTagID }) {
                // 筛选横幅放在 List 外，搜索无结果时不会被空视图遮住（审核反馈 C F5）。
                HStack {
                    Label("标签：\(tag.name)", systemImage: "tag.fill")
                    Spacer()
                    Button("清除") { self.selectedTagID = nil }
                        .accessibilityIdentifier("clear-tag-filter")
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.accentColor.opacity(0.08))
            }

            List {
                ForEach(groupedCards, id: \.date) { group in
                    Section {
                        ForEach(group.cards) { card in
                            NavigationLink(value: card.id) {
                                CardRow(
                                    card: card,
                                    thumbnailData: environment.store.images
                                        .data(forRelativePath: card.processedImagePath)
                                )
                            }
                            .accessibilityIdentifier("card-row-\(card.displayName)")
                            // 列表内滑动删除（T14）；与详情页一致，先确认再删除。
                            .swipeActions {
                                Button(role: .destructive) {
                                    pendingDelete = card
                                } label: {
                                    Label("删除", systemImage: "trash")
                                }
                            }
                        }
                    } header: {
                        Text(dayTitle(group.date))
                            .accessibilityIdentifier("card-section-\(group.date.timeIntervalSince1970)")
                    }
                }
            }
            .listStyle(.plain)
            .accessibilityIdentifier("card-list")
            .overlay {
                if visibleCards.isEmpty {
                    SearchEmptyView(
                        onClearFilter: selectedTagID == nil ? nil : { selectedTagID = nil }
                    )
                }
            }
        }
    }

    private func dayTitle(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "今天" }
        if calendar.isDateInYesterday(date) { return "昨天" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日 EEEE"
        return formatter.string(from: date)
    }

    /// 保存成功：关闭当前 sheet，提示成功，并进入新名片详情（审核反馈 A-5 / B #4）。
    private func handleSaved(_ id: UUID) {
        activeSheet = nil
        showSavedBanner = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            path.append(id)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
            showSavedBanner = false
        }
    }
}

/// 搜索无结果占位视图（iOS 16 兼容版 ContentUnavailableView）。
private struct SearchEmptyView: View {
    var onClearFilter: (() -> Void)?

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 44))
                .foregroundStyle(.secondary)
            Text("没有匹配的名片")
                .font(.headline)
                .accessibilityIdentifier("search-empty-title")
            Text("换个关键词试试")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if let onClearFilter {
                Button("清除筛选", action: onClearFilter)
                    .buttonStyle(.bordered)
                    .padding(.top, 4)
                    .accessibilityIdentifier("empty-clear-tag-filter")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.background)
    }
}

struct EmptyCardListView: View {
    let onScan: () -> Void
    let onManualEntry: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "rectangle.portrait.on.rectangle.portrait.angled")
                .font(.system(size: 56))
                .foregroundStyle(.secondary)
            Text("名片夹为空")
                .font(.title3.weight(.semibold))
                .accessibilityIdentifier("empty-state-title")
            Text("拍摄或导入一张名片，开始建立你的名片夹")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            Button(action: onScan) {
                Label("扫描名片", systemImage: "camera")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .padding(.horizontal, 40)
            .accessibilityIdentifier("empty-state-scan")
            Button("手动录入", action: onManualEntry)
                .accessibilityIdentifier("empty-state-manual")
        }
    }
}

struct CardRow: View {
    let card: BusinessCard
    var thumbnailData: Data?

    var body: some View {
        HStack(spacing: 12) {
            thumbnail
            VStack(alignment: .leading, spacing: 2) {
                Text(card.displayName).font(.body.weight(.medium))
                if let subtitle = subtitle {
                    Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
                }
            }
        }
    }

    @ViewBuilder
    private var thumbnail: some View {
        if let thumbnailData, let image = UIImage(data: thumbnailData) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: 40, height: 40)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .accessibilityIdentifier("card-thumbnail-\(card.displayName)")
        } else {
            Text(card.displayInitials)
                .font(.headline)
                .frame(width: 40, height: 40)
                .background(Circle().fill(Color.accentColor.opacity(0.15)))
        }
    }

    private var subtitle: String? {
        let parts = [card.jobTitle, card.company].compactMap { $0 }
        return parts.isEmpty ? card.allPhones.first : parts.joined(separator: " · ")
    }
}
