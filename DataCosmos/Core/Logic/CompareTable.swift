// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.

import Foundation

/// 对比台选择：最多 3 个库，保持加入顺序，不重复。
public struct CompareSelection: Equatable, Sendable, Codable {
    public static let capacity = 3
    public private(set) var ids: [String] = []

    public init(ids: [String] = []) {
        for id in ids { _ = add(id) }
    }

    public var isFull: Bool { ids.count >= Self.capacity }
    public func contains(_ id: String) -> Bool { ids.contains(id) }

    public enum AddResult: Equatable, Sendable { case added, alreadyPresent, full }

    @discardableResult
    public mutating func add(_ id: String) -> AddResult {
        if ids.contains(id) { return .alreadyPresent }
        if isFull { return .full }
        ids.append(id)
        return .added
    }

    public mutating func remove(_ id: String) { ids.removeAll { $0 == id } }

    @discardableResult
    public mutating func toggle(_ id: String) -> AddResult {
        if contains(id) { remove(id); return .alreadyPresent }
        return add(id)
    }

    public mutating func clear() { ids.removeAll() }
}

/// 对比台的行定义。值为原文（中文），枚举值返回 String Catalog 键。
public enum CompareRow: String, CaseIterable, Sendable, Identifiable {
    case galaxy, sampleSize, timeSpan, region, accessTier, fee, approvalTime, individual
    case accessMode, license, commercial, llm, china, lastUpdate, gem

    public var id: String { rawValue }

    public var titleKey: String {
        switch self {
        case .galaxy: return "星系"
        case .sampleSize: return "样本量"
        case .timeSpan: return "时间跨度"
        case .region: return "人群/地区"
        case .accessTier: return "准入"
        case .fee: return "费用"
        case .approvalTime: return "审批周期"
        case .individual: return "个人可申请"
        case .accessMode: return "获取方式"
        case .license: return "许可"
        case .commercial: return "商业使用"
        case .llm: return "云端大模型"
        case .china: return "中国可及性"
        case .lastUpdate: return "最近更新"
        case .gem: return "含金量宝石"
        }
    }

    public struct Cell: Equatable, Sendable {
        public let text: String
        public let isKey: Bool
        public static let missing = Cell(text: "—", isKey: false)
    }

    public func cell(for d: Dataset) -> Cell {
        func raw(_ s: String?) -> Cell { s.map { Cell(text: $0, isKey: false) } ?? .missing }
        switch self {
        case .galaxy: return Cell(text: "\(d.galaxyNo) · \(d.galaxyName)", isKey: false)
        case .sampleSize: return raw(d.sampleSize)
        case .timeSpan: return raw(d.timeSpan)
        case .region: return raw(d.populationRegion)
        case .accessTier: return d.accessTier.map { Cell(text: $0.titleKey, isKey: true) } ?? .missing
        case .fee: return raw(d.fee)
        case .approvalTime: return raw(d.approvalTime)
        case .individual: return d.individualEligible.map { Cell(text: $0 ? "是" : "否", isKey: true) } ?? .missing
        case .accessMode: return d.accessMode.isEmpty ? .missing : Cell(text: d.accessMode.map(\.rawValue).joined(separator: " · "), isKey: false)
        case .license: return raw(d.license)
        case .commercial: return Cell(text: d.commercialUse.commercialTitleKey, isKey: true)
        case .llm: return Cell(text: d.llmCloudUse.llmTitleKey, isKey: true)
        case .china: return Cell(text: d.ring.titleKey, isKey: true)
        case .lastUpdate: return raw(d.lastUpdate)
        case .gem:
            let g = d.gem
            let parts = GemFacets.Facet.allCases.map { g.value($0).map(String.init) ?? "–" }
            return Cell(text: parts.joined(separator: "·"), isKey: false)
        }
    }

    /// 某行在所选库之间是否有差异（对比台可只看差异）。
    public func differs(across ds: [Dataset]) -> Bool {
        Set(ds.map { cell(for: $0).text }).count > 1
    }
}
