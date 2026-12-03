// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.
//
// 星图标签用的短名与“重要度”。纯 Foundation，便于单测。

import Foundation

public extension Dataset {
    /// 星图上的短标签：优先括号里的缩写（如 “(MIMIC-IV)”），其次冒号/破折号前的主名；中文界面且中文名不长时用中文名。
    func shortLabel(preferChinese: Bool) -> String {
        if preferChinese, nameZh.count <= 12 { return nameZh }
        if let acronym = Self.parentheticalAcronym(in: nameEn) { return acronym }
        // 去掉结尾的括号说明，如 “ERA5 reanalysis (Copernicus Climate Data Store)” → “ERA5 reanalysis”
        var base = nameEn
        if base.hasSuffix(")"), let open = base.lastIndex(of: "(") {
            let head = String(base[..<open]).trimmingCharacters(in: .whitespaces)
            if head.count >= 3 { base = head }
        }
        for sep in [": ", " – ", " — ", " - "] {
            if let r = base.range(of: sep) {
                let head = String(base[..<r.lowerBound]).trimmingCharacters(in: .whitespaces)
                if head.count >= 3 && head.count <= 28 { return head }
            }
        }
        if preferChinese, nameZh.count <= 18, nameZh.count < base.count { return nameZh }
        return base
    }

    /// 0…1：含金量宝石各切面均值（缺失切面不计），用于决定默认显示哪些标签。
    var importance: Double {
        let g = gem
        let vals = GemFacets.Facet.allCases.compactMap { g.value($0) }
        guard !vals.isEmpty else { return 0.3 }
        return min(1, max(0, Double(vals.reduce(0, +)) / Double(vals.count) / 5))
    }

    /// 括号内、无空格或很短的缩写；例：“Medical Information Mart for Intensive Care (MIMIC-IV)” → “MIMIC-IV”。
    internal static func parentheticalAcronym(in s: String) -> String? {
        guard let open = s.lastIndex(of: "("), let close = s.lastIndex(of: ")"), open < close else { return nil }
        let inner = s[s.index(after: open)..<close].trimmingCharacters(in: .whitespaces)
        guard inner.count >= 2, inner.count <= 16 else { return nil }
        let words = inner.split(separator: " ")
        let hasUpper = inner.contains { $0.isUppercase }
        guard hasUpper, words.count <= 2 else { return nil }
        return inner
    }
}
