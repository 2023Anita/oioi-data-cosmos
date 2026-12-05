// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License.
//
// 数据动态：数据库的重大变化（准入、收费、暂停、新版本）与即将更新。
// 内置 news.json；App 启动时另读 GitHub Pages 上的公开 news.json（不发送任何用户数据），按 id 合并。

import Foundation

public struct NewsText: Codable, Hashable, Sendable {
    public let zh: String
    public let en: String
    public let ja: String

    public init(zh: String, en: String, ja: String) {
        self.zh = zh; self.en = en; self.ja = ja
    }

    /// 按 lproj 代码取文字（zh-Hans / en / ja）；未知语言回退中文。
    public func text(for languageCode: String) -> String {
        if languageCode.hasPrefix("en") { return en }
        if languageCode.hasPrefix("ja") { return ja }
        return zh
    }
}

public struct NewsItem: Codable, Hashable, Identifiable, Sendable {
    public enum Kind: String, Codable, Sendable {
        case major, upcoming
    }

    public enum Category: String, Codable, Sendable {
        case access, fee, paused, release, policy, other

        public init(from decoder: Decoder) throws {
            let raw = try decoder.singleValueContainer().decode(String.self)
            self = Category(rawValue: raw) ?? .other
        }
    }

    public let id: String
    /// YYYY-MM-DD
    public let date: String
    public let kind: Kind
    public let category: Category
    public let datasetIDs: [String]
    public let title: NewsText
    public let body: NewsText
    public let source: String?
    public let verifiedAt: String?

    enum CodingKeys: String, CodingKey {
        case id, date, kind, category, title, body, source
        case datasetIDs = "dataset_ids", verifiedAt = "verified_at"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        date = try c.decode(String.self, forKey: .date)
        kind = (try? c.decode(Kind.self, forKey: .kind)) ?? .major
        category = (try? c.decode(Category.self, forKey: .category)) ?? .other
        datasetIDs = (try? c.decode([String].self, forKey: .datasetIDs)) ?? []
        title = try c.decode(NewsText.self, forKey: .title)
        body = try c.decode(NewsText.self, forKey: .body)
        source = try c.decodeIfPresent(String.self, forKey: .source)
        verifiedAt = try c.decodeIfPresent(String.self, forKey: .verifiedAt)
    }

    public var sourceURL: URL? {
        guard let s = source, s.hasPrefix("https://") else { return nil }
        return URL(string: s)
    }
}

public struct NewsFeed: Codable, Sendable {
    public let schema: Int
    public let updated: String
    public let items: [NewsItem]

    public static func decode(_ data: Data) throws -> NewsFeed {
        try JSONDecoder().decode(NewsFeed.self, from: data)
    }

    /// 按 id 合并：remote 覆盖同 id 的内置条目；结果按日期倒序（同日按 id）。
    public static func merge(bundled: [NewsItem], remote: [NewsItem]) -> [NewsItem] {
        var byID: [String: NewsItem] = [:]
        for i in bundled { byID[i.id] = i }
        for i in remote { byID[i.id] = i }
        return byID.values.sorted { a, b in a.date != b.date ? a.date > b.date : a.id < b.id }
    }

    /// 未读条目：不在已读集合里，且关联库至少有一个在目录中（没有关联库的政策类也算）。
    public static func unseen(_ items: [NewsItem], seen: Set<String>, validIDs: Set<String>) -> [NewsItem] {
        items.filter { item in
            !seen.contains(item.id) && (item.datasetIDs.isEmpty || item.datasetIDs.contains(where: validIDs.contains))
        }
    }
}
