// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License (see LICENSE). Artwork: all rights reserved (see ART_LICENSE.md).
//
// 目录里的封闭取值（SCHEMA.md）。所有枚举都容错：遇到新取值解码为 .unknown，而不是让整个目录解码失败。

import Foundation

/// 准入五级阶梯：1 直接下载 → 5 付费/委员会审批。
public enum AccessTier: Int, CaseIterable, Codable, Sendable, Comparable, Identifiable {
    case openDownload = 1
    case registration = 2
    case training = 3
    case institutional = 4
    case paidOrCommittee = 5

    public var id: Int { rawValue }
    public static func < (l: AccessTier, r: AccessTier) -> Bool { l.rawValue < r.rawValue }

    /// String Catalog 键（zh-Hans 源语言）。
    public var titleKey: String {
        switch self {
        case .openDownload: return "直接下载"
        case .registration: return "注册账号"
        case .training: return "培训认证"
        case .institutional: return "机构申请/DUA"
        case .paidOrCommittee: return "付费/审批"
        }
    }
}

/// 商业使用与云端大模型使用的许可程度。
public enum UseLevel: String, CaseIterable, Codable, Sendable, Identifiable {
    case allowed, restricted, prohibited, unclear

    public var id: String { rawValue }

    public init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = UseLevel(rawValue: raw) ?? .unclear
    }

    /// 大模型许可标签：✓可以 / !有条件 / ✕禁止 / ?未声明
    public var llmTitleKey: String {
        switch self {
        case .allowed: return "可以"
        case .restricted: return "有条件"
        case .prohibited: return "禁止"
        case .unclear: return "未声明"
        }
    }

    public var commercialTitleKey: String {
        switch self {
        case .allowed: return "允许"
        case .restricted: return "受限"
        case .prohibited: return "禁止"
        case .unclear: return "未明确"
        }
    }

    public var glyph: String {
        switch self {
        case .allowed: return "✓"
        case .restricted: return "!"
        case .prohibited: return "✕"
        case .unclear: return "?"
        }
    }
}

/// 收费分级（fee_tier）：由官方费用页归类，App 内配合原文费用说明显示。
public enum FeeTier: String, CaseIterable, Codable, Sendable, Identifiable {
    case free
    case freeCloudCosts = "free_cloud_costs"
    case academicFreeCommercialPaid = "academic_free_commercial_paid"
    case conditional
    case paid
    case unknown

    public var id: String { rawValue }

    public init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = FeeTier(rawValue: raw) ?? .unknown
    }

    public var titleKey: String {
        switch self {
        case .free: return "免费"
        case .freeCloudCosts: return "免费·云端自付"
        case .academicFreeCommercialPaid: return "学术免费·商用收费"
        case .conditional: return "部分收费"
        case .paid: return "收费"
        case .unknown: return "费用未公开"
        }
    }

    public var glyph: String {
        switch self {
        case .free: return "0"
        case .freeCloudCosts: return "☁"
        case .academicFreeCommercialPaid: return "¢"
        case .conditional: return "±"
        case .paid: return "$"
        case .unknown: return "?"
        }
    }

    /// 学术用户拿到数据本身不需要付费（云端算力/商用费用除外）。
    public var isFreeForAcademic: Bool {
        self == .free || self == .freeCloudCosts || self == .academicFreeCommercialPaid
    }
}

public enum DataType: String, CaseIterable, Codable, Sendable, Identifiable {
    case ehr, imaging, omics, waveform, text, survey, registry, benchmark, ontology,
         environment, socioeconomic, chemistry, modelReady = "model-ready", other
    case unknown

    public var id: String { rawValue }

    public init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = DataType(rawValue: raw) ?? .unknown
    }

    public static var selectable: [DataType] { allCases.filter { $0 != .unknown } }

    public var titleKey: String {
        switch self {
        case .ehr: return "电子病历"
        case .imaging: return "影像"
        case .omics: return "组学"
        case .waveform: return "波形/生理信号"
        case .text: return "文本"
        case .survey: return "调查"
        case .registry: return "登记"
        case .benchmark: return "AI 基准"
        case .ontology: return "术语本体"
        case .environment: return "环境气候"
        case .socioeconomic: return "社会经济"
        case .chemistry: return "化学"
        case .modelReady: return "模型就绪"
        case .other, .unknown: return "其他"
        }
    }
}

public enum AccessMode: String, CaseIterable, Codable, Sendable, Identifiable {
    case download, cloudEnclave = "cloud-enclave", api, webQuery = "web-query", unknown
    public var id: String { rawValue }
    public init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = AccessMode(rawValue: raw) ?? .unknown
    }
    public var titleKey: String {
        switch self {
        case .download: return "下载"
        case .cloudEnclave: return "云端飞地"
        case .api: return "API"
        case .webQuery: return "网页查询"
        case .unknown: return "其他"
        }
    }
}

public enum Fit: String, Codable, Sendable, CaseIterable, Comparable {
    case high, medium, low
    public init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = Fit(rawValue: raw) ?? .low
    }
    /// 雷达图半径与匹配分：高 3 / 中 2 / 低 1
    public var weight: Int {
        switch self { case .high: return 3; case .medium: return 2; case .low: return 1 }
    }
    public static func < (l: Fit, r: Fit) -> Bool { l.weight < r.weight }
    public var titleKey: String {
        switch self { case .high: return "高"; case .medium: return "中"; case .low: return "低" }
    }
}

public enum Confidence: String, Codable, Sendable, CaseIterable {
    case high, medium, low
    public init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = Confidence(rawValue: raw) ?? .low
    }
    public var titleKey: String {
        switch self { case .high: return "高置信"; case .medium: return "中置信"; case .low: return "低置信" }
    }
}

/// 中国可及性光环：绿/黄/红/灰（灰 = 目录未标注）。
public enum RingLevel: String, Codable, Sendable, CaseIterable, Identifiable {
    case green, yellow, red, unknown
    public var id: String { rawValue }
    public init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = RingLevel(rawValue: raw) ?? .unknown
    }
    public var titleKey: String {
        switch self {
        case .green: return "可申请"
        case .yellow: return "有条件/不确定"
        case .red: return "中国机构受限"
        case .unknown: return "未标注"
        }
    }
}

/// 星球着色器材质（由主数据类型派生，见 merge_overlays.py MATERIAL）。
public enum PlanetMaterial: String, Codable, Sendable, CaseIterable {
    case ehr, omics, imaging, waveform, benchmark, climate, survey, text
    public init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = PlanetMaterial(rawValue: raw) ?? .survey
    }

    public static func forPrimaryType(_ t: DataType?) -> PlanetMaterial {
        switch t {
        case .omics?, .chemistry?: return .omics
        case .imaging?: return .imaging
        case .waveform?: return .waveform
        case .benchmark?, .ontology?, .modelReady?: return .benchmark
        case .environment?: return .climate
        case .ehr?, .registry?: return .ehr
        case .text?: return .text
        default: return .survey
        }
    }
}

/// 20 个专科（SCHEMA.md 固定集合）。名称本身就是 String Catalog 的键。
public enum Specialty {
    public static let all: [String] = ["麻醉", "重症", "急诊", "心血管", "肿瘤", "神经", "精神心理", "呼吸", "内分泌代谢", "肾脏",
                                       "消化", "感染", "儿科", "妇产", "老年", "外科", "影像", "病理", "公共卫生/流行病", "药学"]
}
