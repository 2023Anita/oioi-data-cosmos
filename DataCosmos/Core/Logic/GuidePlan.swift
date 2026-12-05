// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.
//
// 注册指南 = 分步（access_steps_zh）+ 所需材料（requirements_zh 按分号拆分）+ 坑点（从目录已有备注中挑出）。
// 坑点只引用目录原文，不生成新事实。

import Foundation

public struct GuidePitfall: Identifiable, Hashable, Sendable {
    public enum Kind: String, Sendable, CaseIterable {
        case institutionOnly, approvalTime, chinaAccess, llm, fee, ethics
        public var titleKey: String {
            switch self {
            case .institutionOnly: return "须机构申请"
            case .approvalTime: return "审批周期"
            case .chinaAccess: return "中国用户注意"
            case .llm: return "云端大模型红线"
            case .fee: return "费用"
            case .ethics: return "伦理与合规"
            }
        }
    }
    public let kind: Kind
    public let textZh: String
    public var id: String { kind.rawValue }
}

public struct GuidePlan: Sendable {
    public let datasetID: String
    public let steps: [String]
    public let materials: [String]
    public let pitfalls: [GuidePitfall]

    public init(_ d: Dataset) {
        datasetID = d.id
        steps = d.accessStepsZh
        materials = GuidePlan.splitMaterials(d.requirementsZh)
        var p: [GuidePitfall] = []
        if d.individualEligible == false {
            p.append(GuidePitfall(kind: .institutionOnly, textZh: d.requirementsZh ?? ""))
        }
        if let a = d.approvalTime { p.append(GuidePitfall(kind: .approvalTime, textZh: a)) }
        if let c = d.chinaAccess?.noteZh ?? d.chinaAccessNoteZh, d.ring != .green {
            p.append(GuidePitfall(kind: .chinaAccess, textZh: c))
        }
        if d.llmCloudUse == .restricted || d.llmCloudUse == .prohibited, let n = d.llmNoteZh {
            p.append(GuidePitfall(kind: .llm, textZh: n))
        }
        if let f = d.fee, !(d.feeTier == .unknown ? GuidePlan.isFree(f) : d.feeTier == .free) { p.append(GuidePitfall(kind: .fee, textZh: f)) }
        if let e = d.ethicsNoteZh { p.append(GuidePitfall(kind: .ethics, textZh: e)) }
        pitfalls = p.filter { !$0.textZh.isEmpty }
    }

    static func splitMaterials(_ s: String?) -> [String] {
        guard let s, !s.isEmpty else { return [] }
        return s.components(separatedBy: CharacterSet(charactersIn: "；;"))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    /// “免费”开头且没有括号外的金额，视为免费。
    static func isFree(_ fee: String) -> Bool {
        fee.hasPrefix("免费") || fee.lowercased().hasPrefix("free")
    }

    /// 下一步（第一个未完成的步骤，0 起）。全部完成返回 nil。
    public func nextStep(completed: Set<Int>) -> Int? {
        steps.indices.first { !completed.contains($0) }
    }

    public func progress(completed: Set<Int>) -> Double {
        steps.isEmpty ? 0 : Double(completed.intersection(Set(steps.indices)).count) / Double(steps.count)
    }
}

/// 首页“馆长推荐”：当前星系中准入最低、置信最高、被外部验证引用最多的一库。纯规则，不含编辑观点。
public enum CuratorPick {
    public static func pick(in datasets: [Dataset]) -> Dataset? {
        datasets.min { a, b in
            let ka = key(a), kb = key(b)
            return ka.lexicographicallyPrecedes(kb)
        }
    }

    static func key(_ d: Dataset) -> [Int] {
        let conf: Int
        switch d.confidence { case .high: conf = 0; case .medium: conf = 1; case .low: conf = 2 }
        return [d.accessTier?.rawValue ?? 9, conf, -(d.derived?.validatedByCount ?? 0), Int(StableHash.fnv1a(d.id) % 997)]
    }
}
