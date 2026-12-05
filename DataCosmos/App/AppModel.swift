// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.

import Observation
import SwiftUI

enum AppTab: String, Hashable, CaseIterable {
    case cosmos, radar, compare, guide, favorites
}

/// 导航目标
enum Route: Hashable {
    case dataset(String)
    case guide(String)
    case about
}

@MainActor
@Observable
final class AppModel {
    let catalog: Catalog
    let loadError: String?
    private let store: LocalStore

    var selectedTab: AppTab = .cosmos
    private(set) var selectedGalaxy: Int
    private(set) var favorites: [String]
    private(set) var compare: CompareSelection
    /// 注册指南页签当前选中的库
    var guideDatasetID: String?
    /// 指南勾选变化计数（让依赖进度的视图刷新）
    private(set) var progressRevision = 0
    /// 首页 / 雷达 / 对比 / 指南 / 收藏 各自的导航栈
    var paths: [AppTab: NavigationPath] = [:]
    /// 最近一次对比台加入失败（已满）——用于提示
    var compareFullNotice = false
    /// 数据动态（重大变化 / 即将更新）
    let news: NewsCenter

    init(store: LocalStore = LocalStore(), bundle: Bundle = .main) {
        self.store = store
        var loadErr: String?
        let loaded: Catalog
        do {
            loaded = try Catalog.loadBundled(bundle)
        } catch {
            loadErr = String(describing: error)
            loaded = (try? Catalog.decode(Data("[]".utf8)))!
        }
        let catalog = loaded
        self.catalog = catalog
        self.loadError = loadErr
        self.news = NewsCenter(validIDs: Set(catalog.datasets.map(\.id)), bundle: bundle)
        store.prune(validIDs: Set(catalog.datasets.map(\.id)))
        self.selectedGalaxy = store.lastGalaxy
        self.favorites = store.favorites
        self.compare = store.compare
        self.guideDatasetID = store.compare.ids.first ?? catalog["mimic-iv"]?.id ?? catalog.datasets.first?.id
        #if DEBUG
        applyQALaunchArguments()
        #endif
    }

    #if DEBUG
    /// 仅 Debug 构建：App Store 截图用启动参数（-dc.qa.tab guide / -dc.qa.guide <id> / -dc.qa.open <id>）。
    /// Release（上架包）不编译这段。
    private func applyQALaunchArguments() {
        let d = UserDefaults.standard
        if let g = d.string(forKey: "dc.qa.guide"), catalog[g] != nil { guideDatasetID = g }
        if let t = d.string(forKey: "dc.qa.tab"), let tab = AppTab(rawValue: t) { selectedTab = tab }
        if let id = d.string(forKey: "dc.qa.open"), catalog[id] != nil {
            var p = NavigationPath()
            p.append(Route.dataset(id))
            paths[.cosmos] = p
            selectedTab = .cosmos
        }
    }
    #endif

    // MARK: 星系

    func selectGalaxy(_ no: Int) {
        guard no != selectedGalaxy else { return }
        selectedGalaxy = no
        store.lastGalaxy = no
    }

    var datasetsInSelectedGalaxy: [Dataset] { catalog.datasets(inGalaxy: selectedGalaxy) }

    // MARK: 收藏

    func isFavorite(_ id: String) -> Bool { favorites.contains(id) }

    func toggleFavorite(_ id: String) {
        store.toggleFavorite(id)
        favorites = store.favorites
    }

    // MARK: 对比台

    @discardableResult
    func addToCompare(_ id: String) -> CompareSelection.AddResult {
        var c = compare
        let r = c.add(id)
        if r == .full { compareFullNotice = true }
        compare = c
        store.compare = c
        return r
    }

    func removeFromCompare(_ id: String) {
        var c = compare
        c.remove(id)
        compare = c
        store.compare = c
    }

    var compareDatasets: [Dataset] { compare.ids.compactMap { catalog[$0] } }

    // MARK: 注册指南进度

    func completedSteps(_ id: String) -> Set<Int> {
        _ = progressRevision
        return store.completedSteps(id)
    }

    func setStep(_ step: Int, done: Bool, for id: String) {
        store.setStep(step, done: done, for: id)
        progressRevision += 1
    }

    // MARK: 导航

    func path(for tab: AppTab) -> Binding<NavigationPath> {
        Binding(get: { self.paths[tab] ?? NavigationPath() }, set: { self.paths[tab] = $0 })
    }

    func open(_ route: Route, in tab: AppTab? = nil) {
        let t = tab ?? selectedTab
        var p = paths[t] ?? NavigationPath()
        p.append(route)
        paths[t] = p
        selectedTab = t
    }

    func openGuide(_ id: String) {
        guideDatasetID = id
        open(.guide(id), in: selectedTab)
    }

    // MARK: 本地数据

    func resetLocalData() {
        store.resetAll()
        favorites = []
        compare = CompareSelection()
        progressRevision += 1
    }
}

extension Locale {
    /// 中文界面优先显示中文库名
    var prefersChinese: Bool { language.languageCode?.identifier == "zh" }
}
