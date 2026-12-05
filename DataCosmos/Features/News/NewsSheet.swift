// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.
//
// 数据动态弹窗：重大变化 / 即将更新。每条附官方来源；点关联库进入详情。

import SwiftUI

struct NewsSheet: View {
    var onOpenDataset: (String) -> Void
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale

    private var major: [NewsItem] { model.news.items.filter { $0.kind == .major } }
    private var upcoming: [NewsItem] { model.news.items.filter { $0.kind == .upcoming } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.section) {
                    if model.news.items.isEmpty {
                        ContentUnavailableView(LocalizedStringKey("暂无新动态"), systemImage: "bell.slash")
                    }
                    if !major.isEmpty {
                        SectionTitle(title: "重大变化", systemImage: "exclamationmark.triangle")
                        ForEach(major) { row($0) }
                    }
                    if !upcoming.isEmpty {
                        SectionTitle(title: "即将更新", systemImage: "calendar.badge.clock")
                        ForEach(upcoming) { row($0) }
                    }
                    Text("内容按官方页面整理，以官方原文为准")
                        .font(.caption2)
                        .foregroundStyle(DesignTokens.Colors.ink3)
                }
                .padding(DesignTokens.Spacing.page)
                .readableColumn()
            }
            .navigationTitle(Text("数据动态"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("知道了") { dismiss() } }
            }
        }
        .onDisappear { model.news.markAllSeen() }
    }

    private var code: String { locale.identifier }

    private func row(_ item: NewsItem) -> some View {
        Card(stroke: item.kind == .major ? color(item.category).opacity(0.55) : nil) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Image(systemName: icon(item.category))
                    .foregroundStyle(color(item.category))
                    .imageScale(.small)
                Text(verbatim: item.title.text(for: code))
                    .font(DesignTokens.Typography.section)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 4)
                if model.news.isUnseen(item) {
                    Circle().fill(DesignTokens.Colors.accent).frame(width: 7, height: 7)
                        .accessibilityLabel(Text("新"))
                }
            }
            Text(verbatim: item.body.text(for: code))
                .font(DesignTokens.Typography.reading)
                .foregroundStyle(DesignTokens.Colors.ink2)
                .fixedSize(horizontal: false, vertical: true)
            FlowLayout(spacing: 6) {
                ForEach(item.datasetIDs.compactMap { model.catalog[$0] }) { d in
                    Button {
                        dismiss()
                        onOpenDataset(d.id)
                    } label: {
                        Label {
                            Text(verbatim: d.displayName(preferChinese: locale.prefersChinese)).lineLimit(1)
                        } icon: {
                            Image(systemName: "arrow.up.forward.circle")
                        }
                        .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }
            HStack(spacing: 8) {
                Text(verbatim: item.date).font(.caption2.monospacedDigit())
                if let url = item.sourceURL {
                    Link(destination: url) {
                        Label("官方来源", systemImage: "link").font(.caption2.weight(.semibold))
                    }
                }
            }
            .foregroundStyle(DesignTokens.Colors.ink3)
        }
    }

    private func icon(_ c: NewsItem.Category) -> String {
        switch c {
        case .access: "lock.trianglebadge.exclamationmark"
        case .policy: "building.columns"
        case .paused: "pause.circle"
        case .fee: "dollarsign.circle"
        case .release: "shippingbox"
        case .other: "info.circle"
        }
    }

    private func color(_ c: NewsItem.Category) -> Color {
        switch c {
        case .access, .policy: Color(red: 1, green: 0.55, blue: 0.45)
        case .paused: Color(red: 1, green: 0.78, blue: 0.4)
        case .fee: Color(red: 0.95, green: 0.85, blue: 0.5)
        case .release: Color(red: 0.55, green: 0.85, blue: 1)
        case .other: DesignTokens.Colors.ink2
        }
    }
}

/// 首页顶栏铃铛：有未读时带小红点。
struct NewsBellButton: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Button { model.news.showSheet = true } label: {
            Image(systemName: "bell")
                .font(DesignTokens.Typography.buttonSmall)
                .frame(width: 34, height: 34)
                .overlay(alignment: .topTrailing) {
                    if !model.news.unseen.isEmpty {
                        Circle().fill(DesignTokens.Colors.accent).frame(width: 8, height: 8).offset(x: -6, y: 6)
                    }
                }
                .glassCard(cornerRadius: 17)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("数据动态"))
    }
}
