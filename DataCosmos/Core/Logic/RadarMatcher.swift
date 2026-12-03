// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.
//
// 变量雷达（v1 示意）。目录没有变量级字段，所以这里**不**判断某库是否含某变量：
// 只按“专科匹配度 + 数据类型 + 关键词在名称/摘要/选题中的文本命中”给候选库排序，界面必须标注“示意”。

import Foundation

public struct RadarQuery: Equatable, Sendable {
    public var keyword: String = ""
    public var specialty: String? = "重症"
    public var dataTypes: Set<DataType> = [.ehr]
    public var quick: QuickFilter = .all

    public enum QuickFilter: String, CaseIterable, Sendable, Identifiable {
        case all, chinaApplicable, tierAtMost3, llmAllowed
        public var id: String { rawValue }
        public var titleKey: String {
            switch self {
            case .all: return "全部"
            case .chinaApplicable: return "中国可申请"
            case .tierAtMost3: return "≤3 级准入"
            case .llmAllowed: return "大模型可以"
            }
        }
    }

    public init() {}
}

public struct RadarHit: Identifiable, Hashable, Sendable {
    public let dataset: Dataset
    public let score: Int
    public let fit: Fit?
    public let typeMatched: Bool
    public let keywordMatched: Bool
    /// 极坐标（0…1 半径，0…2π 角度）：半径 = 准入等级（近 = 易申请），角度 = 星系扇区 + 稳定抖动。
    public let radius: Double
    public let angle: Double
    public var id: String { dataset.id }
}

public enum RadarMatcher {
    public static let isIllustrative = true

    public static func passesQuick(_ q: RadarQuery.QuickFilter, _ d: Dataset) -> Bool {
        switch q {
        case .all: return true
        case .chinaApplicable: return d.ring == .green
        case .tierAtMost3: return (d.accessTier?.rawValue ?? 9) <= 3
        case .llmAllowed: return d.llmCloudUse == .allowed
        }
    }

    public static func score(_ d: Dataset, query: RadarQuery) -> (Int, Fit?, Bool, Bool)? {
        let fit = query.specialty.flatMap { d.fit(for: $0) }
        if query.specialty != nil && fit == nil { return nil }
        let typeMatched = query.dataTypes.isEmpty || !query.dataTypes.isDisjoint(with: d.dataTypes)
        if !typeMatched { return nil }
        let kw = query.keyword.trimmingCharacters(in: .whitespaces)
        let keywordMatched = !kw.isEmpty && SearchText.matches(kw, in: d)
        var s = (fit?.weight ?? 1) * 10
        if !query.dataTypes.isEmpty && query.dataTypes.contains(d.primaryType) { s += 5 }
        if keywordMatched { s += 8 }
        s += max(0, 5 - (d.accessTier?.rawValue ?? 5))
        return (s, fit, typeMatched, keywordMatched)
    }

    public static func run(_ query: RadarQuery, on datasets: [Dataset], limit: Int = 24) -> [RadarHit] {
        var hits: [RadarHit] = []
        for d in datasets where passesQuick(query.quick, d) {
            guard let (s, fit, tm, km) = score(d, query: query) else { continue }
            let tier = Double(d.accessTier?.rawValue ?? 5)
            let sector = Double(d.galaxyNo - 1) / 11.0 * 2 * Double.pi
            let jitter = (Double(StableHash.fnv1a(d.id) % 1000) / 1000.0 - 0.5) * (2 * Double.pi / 11.0) * 0.8
            hits.append(RadarHit(dataset: d, score: s, fit: fit, typeMatched: tm, keywordMatched: km,
                                 radius: 0.18 + 0.16 * (tier - 1), angle: sector + jitter))
        }
        hits.sort { $0.score != $1.score ? $0.score > $1.score : $0.dataset.nameEn < $1.dataset.nameEn }
        return Array(hits.prefix(limit))
    }
}

/// 跨平台稳定哈希（Swift 的 Hasher 每次启动随机化，不能用来布局）。
public enum StableHash {
    public static func fnv1a(_ s: String) -> UInt64 {
        var h: UInt64 = 0xcbf29ce484222325
        for b in s.utf8 {
            h ^= UInt64(b)
            h = h &* 0x100000001b3
        }
        return h
    }
}
