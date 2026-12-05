// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.

import Foundation

/// 目录筛选条件。所有条件取交集；空集合 = 不限。
public struct DatasetFilter: Equatable, Sendable {
    public var query: String = ""
    public var galaxies: Set<Int> = []
    public var dataTypes: Set<DataType> = []
    /// 准入等级上限（含）。nil = 不限；准入等级未知的库在设了上限时被排除。
    public var maxTier: AccessTier? = nil
    public var rings: Set<RingLevel> = []
    public var llmUse: Set<UseLevel> = []
    public var individualOnly: Bool = false
    /// 收费分级；空 = 不限
    public var feeTiers: Set<FeeTier> = []
    /// 「我能用」：个人可申请 + 中国可申请（绿）+ 学术免费 + 云端大模型可以
    public var usableForMe: Bool = false
    public var specialty: String? = nil
    public var minFit: Fit = .low

    public init() {}

    public var isEmpty: Bool { self == DatasetFilter() }

    public func matches(_ d: Dataset) -> Bool {
        if !galaxies.isEmpty && !galaxies.contains(where: { d.belongs(toGalaxy: $0) }) { return false }
        if !dataTypes.isEmpty && dataTypes.isDisjoint(with: d.dataTypes) { return false }
        if let maxTier {
            guard let t = d.accessTier, t <= maxTier else { return false }
        }
        if !rings.isEmpty && !rings.contains(d.ring) { return false }
        if !llmUse.isEmpty && !llmUse.contains(d.llmCloudUse) { return false }
        if individualOnly && d.individualEligible != true { return false }
        if !feeTiers.isEmpty && !feeTiers.contains(d.feeTier) { return false }
        if usableForMe && !DatasetFilter.isUsableForMe(d) { return false }
        if let specialty {
            guard let f = d.fit(for: specialty), f >= minFit else { return false }
        }
        if !query.isEmpty && !SearchText.matches(query, in: d) { return false }
        return true
    }

    /// 「我能用」组合条件（只用已核验字段；任何一项未知都不算）。
    public static func isUsableForMe(_ d: Dataset) -> Bool {
        d.individualEligible == true && d.ring == .green && d.feeTier.isFreeForAcademic && d.llmCloudUse == .allowed
    }

    /// 筛选并排序：有专科时按匹配度，其次按搜索相关度，再按准入等级（低在前）与英文名。
    public func apply(to datasets: [Dataset]) -> [Dataset] {
        let hits = datasets.filter(matches)
        return hits.sorted { a, b in
            if let s = specialty {
                let fa = a.fit(for: s)?.weight ?? 0, fb = b.fit(for: s)?.weight ?? 0
                if fa != fb { return fa > fb }
            }
            if !query.isEmpty {
                let ra = SearchText.rank(query, in: a), rb = SearchText.rank(query, in: b)
                if ra != rb { return ra > rb }
            }
            let ta = a.accessTier?.rawValue ?? 9, tb = b.accessTier?.rawValue ?? 9
            if ta != tb { return ta < tb }
            return a.nameEn.localizedCaseInsensitiveCompare(b.nameEn) == .orderedAscending
        }
    }
}

/// 本地全文匹配（不联网）。大小写、全角半角、变音符不敏感。
public enum SearchText {
    public static func normalize(_ s: String) -> String {
        s.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func tokens(_ q: String) -> [String] {
        normalize(q).split(whereSeparator: { $0 == " " || $0 == "　" }).map(String.init)
    }

    /// 所有词都要命中某个字段。
    public static func matches(_ q: String, in d: Dataset) -> Bool {
        let toks = tokens(q)
        guard !toks.isEmpty else { return true }
        let hay = normalize(haystack(d))
        return toks.allSatisfy { hay.contains($0) }
    }

    /// 相关度：完全等于 ID/英文名 > 名称/ID 命中 > 摘要/选题命中。
    public static func rank(_ q: String, in d: Dataset) -> Int {
        let toks = tokens(q)
        let whole = normalize(q)
        let exact = [d.id, d.nameEn, d.nameZh].map(normalize).contains(whole) ? 100 : 0
        let names = normalize([d.id, d.nameEn, d.nameZh].joined(separator: " "))
        let body = normalize(haystack(d))
        return exact + toks.reduce(0) { acc, t in
            acc + (names.contains(t) ? 10 : 0) + (names.hasPrefix(t) ? 5 : 0) + (body.contains(t) ? 1 : 0)
        }
    }

    static func haystack(_ d: Dataset) -> String {
        ([d.id, d.nameEn, d.nameZh, d.publisher ?? "", d.summaryZh ?? "", d.populationRegion ?? "", d.galaxyName]
         + d.exampleTopicsZh + d.specialties.map(\.name)).joined(separator: " ")
    }
}
