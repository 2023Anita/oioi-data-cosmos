// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.
//
// 数据动态：内置 news.json + 启动时读一次 GitHub Pages 上的公开 news.json。
// 只是 GET 一个静态文件：不带任何标识、不上传任何数据；失败时静默用内置/缓存版本。

import Foundation
import Observation

@MainActor
@Observable
final class NewsCenter {
    static let remoteURL = URL(string: "https://2023anita.github.io/oioi-data-cosmos/news.json")!
    private static let seenKey = "dc.news.seen"

    private(set) var items: [NewsItem] = []
    private(set) var unseen: [NewsItem] = []
    var showSheet = false

    private let bundled: [NewsItem]
    private let validIDs: Set<String>
    private let defaults: UserDefaults
    private var presentedThisSession = false

    init(validIDs: Set<String>, bundle: Bundle = .main, defaults: UserDefaults = .standard) {
        self.validIDs = validIDs
        self.defaults = defaults
        if let u = bundle.url(forResource: "news", withExtension: "json"),
           let d = try? Data(contentsOf: u), let f = try? NewsFeed.decode(d) {
            bundled = f.items
        } else {
            bundled = []
        }
        let cached = (try? Data(contentsOf: Self.cacheURL)).flatMap { try? NewsFeed.decode($0) }?.items ?? []
        apply(NewsFeed.merge(bundled: bundled, remote: cached))
    }

    private static var cacheURL: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("news.json")
    }

    private var seen: Set<String> { Set(defaults.stringArray(forKey: Self.seenKey) ?? []) }

    private func apply(_ merged: [NewsItem]) {
        items = merged.filter { $0.datasetIDs.isEmpty || $0.datasetIDs.contains(where: validIDs.contains) }
        unseen = NewsFeed.unseen(items, seen: seen, validIDs: validIDs)
    }

    /// 启动后调用：拉一次远端（8 秒超时），有未读就弹一次。
    func refreshAndPresent() async {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 8
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        config.httpCookieAcceptPolicy = .never
        config.httpShouldSetCookies = false
        if let result = try? await URLSession(configuration: config).data(from: Self.remoteURL),
           (result.1 as? HTTPURLResponse)?.statusCode == 200,
           let feed = try? NewsFeed.decode(result.0) {
            try? result.0.write(to: Self.cacheURL, options: .atomic)
            apply(NewsFeed.merge(bundled: bundled, remote: feed.items))
        }
        presentIfNeeded()
    }

    func presentIfNeeded() {
        // 截图 / QA 启动参数（-dc.qa.*）时不自动弹，避免遮住画面
        let qa = ProcessInfo.processInfo.arguments.contains { $0.hasPrefix("-dc.qa.") }
        guard !qa, !presentedThisSession, !unseen.isEmpty else { return }
        presentedThisSession = true
        showSheet = true
    }

    func isUnseen(_ item: NewsItem) -> Bool { unseen.contains { $0.id == item.id } }

    func markAllSeen() {
        defaults.set(Array(seen.union(items.map(\.id))).sorted(), forKey: Self.seenKey)
        unseen = []
    }
}
