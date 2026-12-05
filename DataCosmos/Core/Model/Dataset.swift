// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.
//
// 一条数据库目录记录。字段与 catalog/SCHEMA.md 一一对应（显式 CodingKeys，不用 convertFromSnakeCase，
// 因为那会连 field_sources 这类字典的键一起改写）。合并脚本追加的字段：galaxy_no、also_in_galaxy_no、
// impact、china_access、field_sources、overlays、derived —— 全部可缺省。

import Foundation

public struct SpecialtyFit: Codable, Hashable, Sendable {
    public let name: String
    public let fit: Fit
    public init(name: String, fit: Fit) { self.name = name; self.fit = fit }
}

/// 覆盖文件 openalex_impact.json 带来的学术影响数据（OpenAlex）。
public struct Impact: Codable, Hashable, Sendable {
    /// 覆盖文件按分位切点算好的 1–5 分（有则宝石“学术影响”直接用）
    public let impactScore: Int?
    public let citedByCount: Int?
    public let worksCount: Int?
    /// 全文短语命中的论文数（找不到描述论文时的退路）
    public let worksCountFulltext: Int?
    /// 退路条目换算的“等效被引”
    public let citationEquivalent: Int?
    public let openalexId: String?
    public let doi: String?
    public let title: String?
    public let publicationYear: Int?
    /// descriptor_paper / official_citation_paper / dataset_doi_record / proxy_paper / fulltext_phrase_count
    public let method: String?
    public let fulltextPhrase: String?
    public let matchConfidence: Confidence?
    public let note: String?
    public let sources: [String]
    public let asOf: String?

    enum CodingKeys: String, CodingKey {
        case impactScore = "impact_score", citedByCount = "cited_by_count", worksCount = "works_count"
        case worksCountFulltext = "works_count_fulltext", citationEquivalent = "citation_equivalent"
        case openalexId = "openalex_id", doi, title, publicationYear = "publication_year", method
        case fulltextPhrase = "fulltext_phrase", matchConfidence = "match_confidence", note, sources, asOf = "as_of"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        impactScore = try c.decodeIfPresent(Int.self, forKey: .impactScore)
        citedByCount = try c.decodeIfPresent(Int.self, forKey: .citedByCount)
        worksCount = try c.decodeIfPresent(Int.self, forKey: .worksCount)
        worksCountFulltext = try c.decodeIfPresent(Int.self, forKey: .worksCountFulltext)
        citationEquivalent = try c.decodeIfPresent(Int.self, forKey: .citationEquivalent)
        openalexId = try c.decodeIfPresent(String.self, forKey: .openalexId)
        doi = try c.decodeIfPresent(String.self, forKey: .doi)
        title = try c.decodeIfPresent(String.self, forKey: .title)
        publicationYear = try c.decodeIfPresent(Int.self, forKey: .publicationYear)
        method = try c.decodeIfPresent(String.self, forKey: .method)
        fulltextPhrase = try c.decodeIfPresent(String.self, forKey: .fulltextPhrase)
        matchConfidence = try c.decodeIfPresent(Confidence.self, forKey: .matchConfidence)
        note = try c.decodeIfPresent(String.self, forKey: .note)
        sources = try c.decodeIfPresent([String].self, forKey: .sources) ?? []
        asOf = try c.decodeIfPresent(String.self, forKey: .asOf)
    }

    /// 方法的 String Catalog 键
    public var methodTitleKey: String {
        switch method {
        case "descriptor_paper": return "描述论文被引"
        case "official_citation_paper": return "官方指定引用论文被引"
        case "dataset_doi_record": return "数据集 DOI 被引"
        case "proxy_paper": return "上级项目论文被引（代理）"
        case "fulltext_phrase_count": return "全文提及论文数（换算）"
        default: return "OpenAlex"
        }
    }
}

/// 覆盖文件 lowconf_recheck.json 的复核说明。
public struct Recheck: Codable, Hashable, Sendable {
    public let reasonZh: String?
    public let unresolvedZh: [String]
    public let confidenceOld: Confidence?
    public let verifiedAt: String?
    public let changedFields: [String]

    enum CodingKeys: String, CodingKey {
        case reasonZh = "reason_zh", unresolvedZh = "unresolved_zh", confidenceOld = "confidence_old"
        case verifiedAt = "verified_at", changedFields = "changed_fields"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        reasonZh = try c.decodeIfPresent(String.self, forKey: .reasonZh)
        unresolvedZh = try c.decodeIfPresent([String].self, forKey: .unresolvedZh) ?? []
        confidenceOld = try c.decodeIfPresent(Confidence.self, forKey: .confidenceOld)
        verifiedAt = try c.decodeIfPresent(String.self, forKey: .verifiedAt)
        changedFields = try c.decodeIfPresent([String].self, forKey: .changedFields) ?? []
    }
}

/// 覆盖文件 china_access.json 带来的结构化判定。
public struct ChinaAccess: Codable, Hashable, Sendable {
    public let level: RingLevel?
    public let noteZh: String?
    public let sources: [String]
    public let verifiedAt: String?
    public let confidence: Confidence?

    enum CodingKeys: String, CodingKey {
        case level, noteZh = "note_zh", sources, verifiedAt = "verified_at", confidence
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        level = try c.decodeIfPresent(RingLevel.self, forKey: .level)
        noteZh = try c.decodeIfPresent(String.self, forKey: .noteZh)
        sources = try c.decodeIfPresent([String].self, forKey: .sources) ?? []
        verifiedAt = try c.decodeIfPresent(String.self, forKey: .verifiedAt)
        confidence = try c.decodeIfPresent(Confidence.self, forKey: .confidence)
    }
}

/// 字段级来源（目前只有覆盖文件会提供；目录 v0 只有库级 sources）。
public struct FieldSource: Codable, Hashable, Sendable {
    public let sources: [String]
    public let verifiedAt: String?
    public let overlay: String?
    enum CodingKeys: String, CodingKey { case sources, verifiedAt = "verified_at", overlay }
    public init(sources: [String], verifiedAt: String?, overlay: String?) {
        self.sources = sources; self.verifiedAt = verifiedAt; self.overlay = overlay
    }
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        sources = try c.decodeIfPresent([String].self, forKey: .sources) ?? []
        verifiedAt = try c.decodeIfPresent(String.self, forKey: .verifiedAt)
        overlay = try c.decodeIfPresent(String.self, forKey: .overlay)
    }
}

/// 含金量宝石五切面（0–5；nil = 数据不足）。规则见 merge_overlays.py derive()，App 内标注“v0 规则估算”。
public struct GemFacets: Codable, Hashable, Sendable {
    public var authority: Int?
    public var scale: Int?
    public var impact: Int?
    public var freshness: Int?
    public var accessibility: Int?
    public var impactBasis: String?

    enum CodingKeys: String, CodingKey {
        case authority, scale, impact, freshness, accessibility, impactBasis = "impact_basis"
    }

    public init(authority: Int?, scale: Int?, impact: Int?, freshness: Int?, accessibility: Int?, impactBasis: String? = nil) {
        self.authority = authority; self.scale = scale; self.impact = impact
        self.freshness = freshness; self.accessibility = accessibility; self.impactBasis = impactBasis
    }

    /// 五切面固定顺序（宝石从顶点顺时针）。
    public enum Facet: String, CaseIterable, Sendable {
        case authority, scale, impact, freshness, accessibility
        public var titleKey: String {
            switch self {
            case .authority: return "权威"
            case .scale: return "规模"
            case .impact: return "学术影响"
            case .freshness: return "新鲜度"
            case .accessibility: return "可及性"
            }
        }
    }

    public func value(_ f: Facet) -> Int? {
        switch f {
        case .authority: return authority
        case .scale: return scale
        case .impact: return impact
        case .freshness: return freshness
        case .accessibility: return accessibility
        }
    }

    /// “学术影响”是否来自 OpenAlex（否则为 v0 代理指标）
    public var usesCitationData: Bool { impactBasis?.hasPrefix("openalex") ?? false }
}

public struct Derived: Codable, Hashable, Sendable {
    public struct Ring: Codable, Hashable, Sendable {
        public let level: RingLevel
        public let basis: String
    }
    public let ruleVersion: String?
    public let chinaRing: Ring?
    public let gem: GemFacets?
    public let material: PlanetMaterial?
    public let sampleN: Double?
    public let validatedByCount: Int?
    /// 最近更新年份（从 last_update 解析）
    public let lastUpdateYear: Int?
    /// 最近更新在 2022 年或更早
    public let stale: Bool

    enum CodingKeys: String, CodingKey {
        case ruleVersion = "rule_version", chinaRing = "china_ring", gem, material
        case sampleN = "sample_n", validatedByCount = "validated_by_count"
        case lastUpdateYear = "last_update_year", stale
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        ruleVersion = try c.decodeIfPresent(String.self, forKey: .ruleVersion)
        chinaRing = try c.decodeIfPresent(Ring.self, forKey: .chinaRing)
        gem = try c.decodeIfPresent(GemFacets.self, forKey: .gem)
        material = try c.decodeIfPresent(PlanetMaterial.self, forKey: .material)
        sampleN = try c.decodeIfPresent(Double.self, forKey: .sampleN)
        validatedByCount = try c.decodeIfPresent(Int.self, forKey: .validatedByCount)
        lastUpdateYear = try c.decodeIfPresent(Int.self, forKey: .lastUpdateYear)
        stale = try c.decodeIfPresent(Bool.self, forKey: .stale) ?? false
    }
}

public struct Dataset: Identifiable, Decodable, Sendable {
    public let id: String
    public let nameEn: String
    public let nameZh: String
    public let galaxy: String
    public let galaxyNo: Int
    public let alsoInGalaxyNo: Int?
    public let publisher: String?
    public let homepage: String?
    public let summaryZh: String?
    public let dataTypes: [DataType]
    public let sampleSize: String?
    public let timeSpan: String?
    public let populationRegion: String?
    public let latestVersion: String?
    public let lastUpdate: String?
    public let accessTier: AccessTier?
    public let accessStepsZh: [String]
    public let requirementsZh: String?
    public let fee: String?
    /// 收费分级（fee_tier 覆盖文件）；缺省为 .unknown
    public let feeTier: FeeTier
    /// 费用的英 / 日短句（fee_recheck.json 提供时才有），键 en / ja
    public let feeI18n: [String: String]
    public let approvalTime: String?
    public let individualEligible: Bool?
    public let accessMode: [AccessMode]
    public let dataVolume: String?
    public let license: String?
    public let commercialUse: UseLevel
    public let llmCloudUse: UseLevel
    public let llmNoteZh: String?
    public let ethicsNoteZh: String?
    public let specialties: [SpecialtyFit]
    public let exampleTopicsZh: [String]
    public let linkageZh: String?
    public let externalValidation: [String]
    public let codeResources: [String]
    public let citationZh: String?
    public let chinaAccessNoteZh: String?
    public let sources: [String]
    public let verifiedAt: String?
    public let confidence: Confidence
    // 合并脚本追加
    public let impact: Impact?
    public let recheck: Recheck?
    public let chinaAccess: ChinaAccess?
    public let fieldSources: [String: FieldSource]
    public let overlays: [String]
    public let derived: Derived?

    enum CodingKeys: String, CodingKey {
        case id, nameEn = "name_en", nameZh = "name_zh", galaxy, galaxyNo = "galaxy_no"
        case alsoInGalaxyNo = "also_in_galaxy_no", publisher, homepage, summaryZh = "summary_zh"
        case dataTypes = "data_types", sampleSize = "sample_size", timeSpan = "time_span"
        case populationRegion = "population_region", latestVersion = "latest_version", lastUpdate = "last_update"
        case accessTier = "access_tier", accessStepsZh = "access_steps_zh", requirementsZh = "requirements_zh"
        case fee, feeTier = "fee_tier", feeI18n = "fee_i18n", approvalTime = "approval_time", individualEligible = "individual_eligible"
        case accessMode = "access_mode", dataVolume = "data_volume", license, commercialUse = "commercial_use"
        case llmCloudUse = "llm_cloud_use", llmNoteZh = "llm_note_zh", ethicsNoteZh = "ethics_note_zh"
        case specialties, exampleTopicsZh = "example_topics_zh", linkageZh = "linkage_zh"
        case externalValidation = "external_validation", codeResources = "code_resources"
        case citationZh = "citation_zh", chinaAccessNoteZh = "china_access_note_zh", sources
        case verifiedAt = "verified_at", confidence
        case impact, recheck, chinaAccess = "china_access", fieldSources = "field_sources", overlays, derived
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        nameEn = try c.decode(String.self, forKey: .nameEn)
        nameZh = try c.decodeIfPresent(String.self, forKey: .nameZh) ?? nameEn
        galaxy = try c.decode(String.self, forKey: .galaxy)
        if let n = try c.decodeIfPresent(Int.self, forKey: .galaxyNo) {
            galaxyNo = n
        } else {
            galaxyNo = Int(galaxy.split(separator: " ").first ?? "") ?? 11
        }
        alsoInGalaxyNo = try c.decodeIfPresent(Int.self, forKey: .alsoInGalaxyNo)
        publisher = try c.decodeIfPresent(String.self, forKey: .publisher)
        homepage = try c.decodeIfPresent(String.self, forKey: .homepage)
        summaryZh = try c.decodeIfPresent(String.self, forKey: .summaryZh)
        dataTypes = try c.decodeIfPresent([DataType].self, forKey: .dataTypes) ?? []
        sampleSize = try c.decodeIfPresent(String.self, forKey: .sampleSize)
        timeSpan = try c.decodeIfPresent(String.self, forKey: .timeSpan)
        populationRegion = try c.decodeIfPresent(String.self, forKey: .populationRegion)
        latestVersion = try c.decodeIfPresent(String.self, forKey: .latestVersion)
        lastUpdate = try c.decodeIfPresent(String.self, forKey: .lastUpdate)
        accessTier = (try c.decodeIfPresent(Int.self, forKey: .accessTier)).flatMap(AccessTier.init(rawValue:))
        accessStepsZh = try c.decodeIfPresent([String].self, forKey: .accessStepsZh) ?? []
        requirementsZh = try c.decodeIfPresent(String.self, forKey: .requirementsZh)
        fee = try c.decodeIfPresent(String.self, forKey: .fee)
        feeTier = try c.decodeIfPresent(FeeTier.self, forKey: .feeTier) ?? .unknown
        feeI18n = try c.decodeIfPresent([String: String].self, forKey: .feeI18n) ?? [:]
        approvalTime = try c.decodeIfPresent(String.self, forKey: .approvalTime)
        individualEligible = try c.decodeIfPresent(Bool.self, forKey: .individualEligible)
        accessMode = try c.decodeIfPresent([AccessMode].self, forKey: .accessMode) ?? []
        dataVolume = try c.decodeIfPresent(String.self, forKey: .dataVolume)
        license = try c.decodeIfPresent(String.self, forKey: .license)
        commercialUse = try c.decodeIfPresent(UseLevel.self, forKey: .commercialUse) ?? .unclear
        llmCloudUse = try c.decodeIfPresent(UseLevel.self, forKey: .llmCloudUse) ?? .unclear
        llmNoteZh = try c.decodeIfPresent(String.self, forKey: .llmNoteZh)
        ethicsNoteZh = try c.decodeIfPresent(String.self, forKey: .ethicsNoteZh)
        specialties = try c.decodeIfPresent([SpecialtyFit].self, forKey: .specialties) ?? []
        exampleTopicsZh = try c.decodeIfPresent([String].self, forKey: .exampleTopicsZh) ?? []
        linkageZh = try c.decodeIfPresent(String.self, forKey: .linkageZh)
        externalValidation = try c.decodeIfPresent([String].self, forKey: .externalValidation) ?? []
        codeResources = try c.decodeIfPresent([String].self, forKey: .codeResources) ?? []
        citationZh = try c.decodeIfPresent(String.self, forKey: .citationZh)
        chinaAccessNoteZh = try c.decodeIfPresent(String.self, forKey: .chinaAccessNoteZh)
        sources = try c.decodeIfPresent([String].self, forKey: .sources) ?? []
        verifiedAt = try c.decodeIfPresent(String.self, forKey: .verifiedAt)
        confidence = try c.decodeIfPresent(Confidence.self, forKey: .confidence) ?? .low
        impact = try c.decodeIfPresent(Impact.self, forKey: .impact)
        recheck = try c.decodeIfPresent(Recheck.self, forKey: .recheck)
        chinaAccess = try c.decodeIfPresent(ChinaAccess.self, forKey: .chinaAccess)
        fieldSources = try c.decodeIfPresent([String: FieldSource].self, forKey: .fieldSources) ?? [:]
        overlays = try c.decodeIfPresent([String].self, forKey: .overlays) ?? []
        derived = try c.decodeIfPresent(Derived.self, forKey: .derived)
    }
}

extension Dataset: Hashable {
    public static func == (l: Dataset, r: Dataset) -> Bool { l.id == r.id }
    public func hash(into h: inout Hasher) { h.combine(id) }
}

// MARK: - 便捷派生（derived 缺失时的保守回退）

public extension Dataset {
    var galaxyName: String {
        let parts = galaxy.split(separator: " ", maxSplits: 1)
        return parts.count == 2 ? String(parts[1]) : galaxy
    }

    var ring: RingLevel {
        if let l = chinaAccess?.level { return l }
        return derived?.chinaRing?.level ?? .unknown
    }

    /// 光环判定依据：overlay（结构化核验）/ keyword_rule_v0（目录备注关键词）/ none
    var ringBasis: String { derived?.chinaRing?.basis ?? (chinaAccess?.level != nil ? "overlay" : "none") }

    var gem: GemFacets {
        derived?.gem ?? GemFacets(authority: nil, scale: nil, impact: nil, freshness: nil,
                                  accessibility: accessTier.map { 6 - $0.rawValue })
    }

    var material: PlanetMaterial { derived?.material ?? .forPrimaryType(dataTypes.first) }

    /// 3 年以上未更新（最近更新 ≤ 2022）
    var isStale: Bool { derived?.stale ?? false }

    var primaryType: DataType { dataTypes.first ?? .other }

    func fit(for specialty: String) -> Fit? { specialties.first { $0.name == specialty }?.fit }

    var homepageURL: URL? { homepage.flatMap(URL.init(string:)) }
    var sourceURLs: [URL] { sources.compactMap(URL.init(string:)) }

    /// 费用说明：英 / 日界面优先用对应语言短句，没有则回退中文原文。
    func feeText(languageCode: String?) -> String? {
        if let code = languageCode, code != "zh", let t = feeI18n[code] ?? (code == "ja" ? nil : feeI18n["en"]) {
            return t
        }
        return fee
    }

    /// 显示名：中文界面用中文全名，其余语言用英文名。
    func displayName(preferChinese: Bool) -> String { preferChinese ? nameZh : nameEn }

    /// 是否出现在某星系（主星系或 also_in）。
    func belongs(toGalaxy no: Int) -> Bool { galaxyNo == no || alsoInGalaxyNo == no }
}
