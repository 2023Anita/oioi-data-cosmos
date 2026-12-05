// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.
//
// 无账号、无分析/追踪 SDK。唯一的网络请求：启动时读取 GitHub Pages 上公开的 news.json（数据动态），不带标识、不上传数据。
// 外部链接只在用户点击时交给系统浏览器打开。

import SwiftUI

@main
struct DataCosmosApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            LocalizedRoot()
                .environment(model)
                .preferredColorScheme(.dark)
                // 内容仍随系统字号缩放，但到 xxLarge 封顶，避免大字号下爆版（按钮 / 徽章另有更低上限）。
                .dynamicTypeSize(...DesignTokens.TypeCap.content)
                .tint(DesignTokens.Colors.ink)
        }
    }
}

/// 按 App 内语言注入 locale；切换语言时以语言为 id 重建界面，所有文字即时换成新语言。
struct LocalizedRoot: View {
    @AppStorage(AppLanguage.storageKey) private var languageRaw = AppLanguage.system.rawValue

    var body: some View {
        let language = AppLanguage.from(languageRaw)
        let _ = L10n.apply(language)
        RootView()
            .environment(\.locale, language.locale)
            .id(language.resolvedCode)
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        TabView(selection: $model.selectedTab) {
            Tab("星图", systemImage: "sparkles", value: AppTab.cosmos) {
                TabStack(tab: .cosmos) { HomeView() }
            }
            Tab("变量雷达", systemImage: "dot.radiowaves.left.and.right", value: AppTab.radar) {
                TabStack(tab: .radar) { RadarView() }
            }
            Tab("对比台", systemImage: "square.split.3x1", value: AppTab.compare) {
                TabStack(tab: .compare) { CompareView() }
            }
            .badge(model.compare.ids.count)
            Tab("注册指南", systemImage: "list.number", value: AppTab.guide) {
                TabStack(tab: .guide) { GuideTabView() }
            }
            Tab("收藏", systemImage: "star", value: AppTab.favorites) {
                TabStack(tab: .favorites) { FavoritesView() }
            }
        }
        .tabViewStyle(.sidebarAdaptable)   // iPad：可切换侧边栏；iPhone：底部标签栏（iOS 26 自动 Liquid Glass）
        .alert(Text("对比台最多 3 个库"), isPresented: $model.compareFullNotice) {
            Button("好", role: .cancel) {}
        } message: {
            Text("先在对比台移除一个，再加入新的数据库。")
        }
        .sheet(isPresented: Binding(get: { model.news.showSheet }, set: { model.news.showSheet = $0 })) {
            NewsSheet { id in
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { model.open(.dataset(id), in: .cosmos) }
            }
            .presentationDetents([.large])
            .presentationBackground(.ultraThinMaterial)
        }
        .task {
            try? await Task.sleep(for: .seconds(1.2))
            await model.news.refreshAndPresent()
        }
        .overlay(alignment: .top) {
            if let err = model.loadError {
                Text("目录加载失败：\(err)")
                    .font(.footnote)
                    .padding()
                    .glassCard(cornerRadius: 14, stroke: DesignTokens.Colors.redLine)
                    .padding()
            }
        }
    }
}

/// 每个页签一个导航栈，共享同一套路由。
struct TabStack<Root: View>: View {
    let tab: AppTab
    @ViewBuilder var root: () -> Root
    @Environment(AppModel.self) private var model

    var body: some View {
        NavigationStack(path: model.path(for: tab)) {
            root()
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .dataset(let id):
                        if let d = model.catalog[id] { DatasetDetailView(dataset: d) } else { MissingDatasetView(id: id) }
                    case .guide(let id):
                        if let d = model.catalog[id] { GuideDetailView(dataset: d) } else { MissingDatasetView(id: id) }
                    case .about:
                        AboutView()
                    }
                }
        }
    }
}

struct MissingDatasetView: View {
    let id: String
    var body: some View {
        ContentUnavailableView(LocalizedStringKey("目录中找不到该数据库"), systemImage: "questionmark.circle",
                               description: Text(verbatim: id))
    }
}
