// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.
//
// 页签 5：收藏（仅本机，UserDefaults）。另含“关于与隐私”页。

import SwiftUI

struct FavoritesView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let items = model.favorites.compactMap { model.catalog[$0] }
        ZStack {
            DeepSpaceBackground(tint: Color(red: 1, green: 0.7, blue: 0.88))
            List {
                Section {
                    ForEach(items) { d in
                        Button { model.open(.dataset(d.id), in: .favorites) } label: { DatasetRow(dataset: d) }
                            .listRowBackground(Color.clear)
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) { model.toggleFavorite(d.id) } label: {
                                    Label("取消收藏", systemImage: "star.slash")
                                }
                                Button { model.addToCompare(d.id) } label: {
                                    Label("加入对比", systemImage: "square.split.3x1")
                                }
                                .tint(DesignTokens.Colors.galaxy(5))
                            }
                    }
                } header: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("收藏").font(DesignTokens.Typography.hero).foregroundStyle(.white)
                        Text("只保存在这台设备上 · 不需要账号").font(.caption).foregroundStyle(DesignTokens.Colors.ink2)
                    }
                    .textCase(nil)
                    .padding(.bottom, 8)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .overlay {
                if items.isEmpty {
                    ContentUnavailableView(LocalizedStringKey("还没有收藏"), systemImage: "star",
                                           description: Text("在数据库档案页点右上角的星标即可收藏。"))
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}

struct AboutView: View {
    @Environment(AppModel.self) private var model
    @State private var confirmReset = false

    var body: some View {
        ZStack {
            DeepSpaceBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.section) {
                    Image("AppIconPreview")
                        .resizable().scaledToFit()
                        .frame(width: 96, height: 96)
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .accessibilityHidden(true)
                    Text("OiOi 数据星图 · Data Cosmos").font(DesignTokens.Typography.title)
                    Card {
                        SectionTitle(title: "语言", systemImage: "globe")
                        LanguagePicker()
                        Text("库的描述与申请步骤目前只有中文原文；界面、星系名、准入等级、可及性与大模型许可等标签已有中英日三语。")
                            .font(.caption)
                            .foregroundStyle(DesignTokens.Colors.ink3)
                    }
                    Card {
                        SectionTitle(title: "隐私", systemImage: "hand.raised")
                        Text("不需要账号，不收集任何数据，没有分析或追踪。收藏、对比台与指南进度只保存在本机。外部链接由系统浏览器打开。")
                            .font(.callout)
                        Button(role: .destructive) { confirmReset = true } label: { Text("清除本机数据") }
                    }
                    Card {
                        SectionTitle(title: "数据", systemImage: "books.vertical")
                        Text("\(model.catalog.datasets.count) 个数据库，目录核验于 \(model.catalog.verifiedAt ?? "—")。")
                            .font(.callout)
                        ForEach(model.catalog.file.overlaysApplied, id: \.file) { o in
                            Text(verbatim: "• \(o.file)：\(o.matched)/\(o.records)").font(.caption).foregroundStyle(DesignTokens.Colors.ink3)
                        }
                        Text("光环颜色与含金量宝石为规则估算；准入、费用、许可等以各库官方页面为准。")
                            .font(.caption)
                            .foregroundStyle(DesignTokens.Colors.ink3)
                    }
                    Card {
                        SectionTitle(title: "版权", systemImage: "c.circle")
                        Text(verbatim: "© 2026 Lixin Yin · OiOi MedAI Academy").font(.callout)
                        Text("代码以 MIT 许可开源；图标、星图馆长水豚等美术作品保留所有权利。").font(.caption)
                            .foregroundStyle(DesignTokens.Colors.ink2)
                    }
                }
                .padding(DesignTokens.Spacing.page)
                .readableColumn()
            }
        }
        .navigationTitle(Text("关于与隐私"))
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog(Text("清除本机数据？"), isPresented: $confirmReset, titleVisibility: .visible) {
            Button("清除", role: .destructive) { model.resetLocalData() }
        } message: {
            Text("将清空收藏、对比台与指南勾选进度。")
        }
    }
}
