// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.
//
// 仅本机持久化（UserDefaults）：收藏、对比台、注册指南勾选进度、最近星系。
// 无账号、无云同步、无分析 —— App Store 隐私标签为 Data Not Collected。

import Foundation

public final class LocalStore: @unchecked Sendable {
    public enum Key: String, CaseIterable {
        case favorites = "dc.favorites.v1"
        case compare = "dc.compare.v1"
        case guideProgress = "dc.guideProgress.v1"
        case lastGalaxy = "dc.lastGalaxy.v1"
    }

    private let defaults: UserDefaults
    private let lock = NSLock()

    public init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    // MARK: 收藏（保持收藏顺序，新的在前）

    public var favorites: [String] {
        get { defaults.stringArray(forKey: Key.favorites.rawValue) ?? [] }
        set { defaults.set(Self.dedup(newValue), forKey: Key.favorites.rawValue) }
    }

    public func isFavorite(_ id: String) -> Bool { favorites.contains(id) }

    @discardableResult
    public func toggleFavorite(_ id: String) -> Bool {
        lock.lock(); defer { lock.unlock() }
        var f = favorites
        if let i = f.firstIndex(of: id) {
            f.remove(at: i)
            favorites = f
            return false
        }
        f.insert(id, at: 0)
        favorites = f
        return true
    }

    // MARK: 对比台

    public var compare: CompareSelection {
        get { CompareSelection(ids: defaults.stringArray(forKey: Key.compare.rawValue) ?? []) }
        set { defaults.set(newValue.ids, forKey: Key.compare.rawValue) }
    }

    // MARK: 注册指南进度：datasetID → 已完成步骤序号

    public func completedSteps(_ datasetID: String) -> Set<Int> {
        let all = defaults.dictionary(forKey: Key.guideProgress.rawValue) as? [String: [Int]] ?? [:]
        return Set(all[datasetID] ?? [])
    }

    public func setStep(_ step: Int, done: Bool, for datasetID: String) {
        lock.lock(); defer { lock.unlock() }
        var all = defaults.dictionary(forKey: Key.guideProgress.rawValue) as? [String: [Int]] ?? [:]
        var s = Set(all[datasetID] ?? [])
        if done { s.insert(step) } else { s.remove(step) }
        all[datasetID] = s.isEmpty ? nil : s.sorted()
        defaults.set(all, forKey: Key.guideProgress.rawValue)
    }

    // MARK: 最近查看的星系

    public var lastGalaxy: Int {
        get {
            let v = defaults.integer(forKey: Key.lastGalaxy.rawValue)
            return (1...11).contains(v) ? v : 1
        }
        set { defaults.set(newValue, forKey: Key.lastGalaxy.rawValue) }
    }

    /// 去掉已不在目录中的 id（目录更新后调用）。
    public func prune(validIDs: Set<String>) {
        favorites = favorites.filter(validIDs.contains)
        compare = CompareSelection(ids: compare.ids.filter(validIDs.contains))
    }

    public func resetAll() {
        for k in Key.allCases { defaults.removeObject(forKey: k.rawValue) }
    }

    static func dedup(_ ids: [String]) -> [String] {
        var seen = Set<String>()
        return ids.filter { seen.insert($0).inserted }
    }
}
