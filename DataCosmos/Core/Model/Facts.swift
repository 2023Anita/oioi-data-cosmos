// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.
//
// 详情页“事实与来源”表：每条事实 = 标签 + 原文值 + 来源（字段级优先，否则库级）+ 核验日期。
// 目录 v0 只有库级 sources，所以绝大多数事实显示“库级来源”；不替事实猜具体是哪条链接支撑的。

import Foundation

public enum FactField: String, CaseIterable, Sendable {
    case publisher, homepage, sampleSize = "sample_size", timeSpan = "time_span"
    case populationRegion = "population_region", latestVersion = "latest_version", lastUpdate = "last_update"
    case dataVolume = "data_volume", accessTier = "access_tier", fee, approvalTime = "approval_time"
    case individualEligible = "individual_eligible", accessMode = "access_mode", license
    case commercialUse = "commercial_use", llmCloudUse = "llm_cloud_use", chinaAccess = "china_access_note_zh"
    case citation = "citation_zh", ethics = "ethics_note_zh"

    /// String Catalog 键
    public var titleKey: String {
        switch self {
        case .publisher: return "发布机构"
        case .homepage: return "官方主页"
        case .sampleSize: return "样本量"
        case .timeSpan: return "时间跨度"
        case .populationRegion: return "人群/地区"
        case .latestVersion: return "最新版本"
        case .lastUpdate: return "最近更新"
        case .dataVolume: return "数据体量"
        case .accessTier: return "准入等级"
        case .fee: return "费用"
        case .approvalTime: return "审批周期"
        case .individualEligible: return "个人可申请"
        case .accessMode: return "获取方式"
        case .license: return "许可"
        case .commercialUse: return "商业使用"
        case .llmCloudUse: return "云端大模型"
        case .chinaAccess: return "中国可及性"
        case .citation: return "引用要求"
        case .ethics: return "伦理与合规"
        }
    }
}

public enum Provenance: Hashable, Sendable {
    /// 覆盖文件给出的字段级来源
    case field(sources: [String], verifiedAt: String?, overlay: String?)
    /// 目录只有库级来源
    case dataset(sources: [String], verifiedAt: String?)

    public var sources: [String] {
        switch self {
        case .field(let s, _, _), .dataset(let s, _): return s
        }
    }

    public var verifiedAt: String? {
        switch self {
        case .field(_, let v, _), .dataset(_, let v): return v
        }
    }

    public var isFieldLevel: Bool {
        if case .field = self { return true }
        return false
    }
}

public struct Fact: Identifiable, Hashable, Sendable {
    public let field: FactField
    /// 原文值（中文，来自目录；枚举类取值返回 String Catalog 键，由界面本地化）
    public let value: String
    public let valueIsLocalizationKey: Bool
    public let provenance: Provenance
    public var id: String { field.rawValue }
}

public extension Dataset {
    func provenance(for field: FactField) -> Provenance {
        if let fs = fieldSources[field.rawValue], !fs.sources.isEmpty {
            return .field(sources: fs.sources, verifiedAt: fs.verifiedAt ?? verifiedAt, overlay: fs.overlay)
        }
        if field == .chinaAccess, let ca = chinaAccess, !ca.sources.isEmpty {
            return .field(sources: ca.sources, verifiedAt: ca.verifiedAt ?? verifiedAt, overlay: "china_access.json")
        }
        return .dataset(sources: sources, verifiedAt: verifiedAt)
    }

    /// 有值的事实（null 不显示，避免“空事实”）。
    var facts: [Fact] {
        var out: [Fact] = []
        func add(_ f: FactField, _ v: String?, key: Bool = false) {
            guard let v, !v.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
            out.append(Fact(field: f, value: v, valueIsLocalizationKey: key, provenance: provenance(for: f)))
        }
        add(.publisher, publisher)
        add(.homepage, homepage)
        add(.sampleSize, sampleSize)
        add(.timeSpan, timeSpan)
        add(.populationRegion, populationRegion)
        add(.latestVersion, latestVersion)
        add(.lastUpdate, lastUpdate)
        add(.dataVolume, dataVolume)
        add(.accessTier, accessTier.map { "\($0.rawValue)" })
        add(.fee, fee)
        add(.approvalTime, approvalTime)
        add(.individualEligible, individualEligible.map { $0 ? "是" : "否" }, key: true)
        add(.accessMode, accessMode.isEmpty ? nil : accessMode.map(\.rawValue).joined(separator: " · "))
        add(.license, license)
        add(.commercialUse, commercialUse.commercialTitleKey, key: true)
        add(.llmCloudUse, llmCloudUse.llmTitleKey, key: true)
        add(.chinaAccess, chinaAccessNoteZh)
        add(.citation, citationZh)
        add(.ethics, ethicsNoteZh)
        return out
    }
}
