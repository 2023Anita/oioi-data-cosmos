// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.
//
// 变量雷达（示意）。目录没有变量级字段，所以这里**不**判断某库是否含某变量：
// 1.0.1 起关键词会筛选——只留下名称/简介/选题文字里提到该词（或其中英日同义词）的库；
// 专科、数据类型只有用户点选后才参与筛选。直接命中为零时，若该词有“上位类别”（如 乳酸→检验），
// 按类别词再找一次，并在界面明说是按类别显示。界面始终标注“示意”。

import Foundation

public struct RadarQuery: Equatable, Sendable {
    public var keyword: String = ""
    public var specialty: String? = nil
    public var dataTypes: Set<DataType> = []
    public var quick: QuickFilter = .all

    public enum QuickFilter: String, CaseIterable, Sendable, Identifiable {
        case all, chinaApplicable, free, tierAtMost3, llmAllowed
        public var id: String { rawValue }
        public var titleKey: String {
            switch self {
            case .all: return "全部"
            case .chinaApplicable: return "中国可申请"
            case .free: return "学术免费"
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
        case .free: return d.feeTier.isFreeForAcademic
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
        let keywordMatched = !kw.isEmpty && RadarKeyword.matches(kw, in: d)
        var s = (fit?.weight ?? 1) * 10
        if !query.dataTypes.isEmpty && query.dataTypes.contains(d.primaryType) { s += 5 }
        if keywordMatched { s += 8 }
        s += max(0, 5 - (d.accessTier?.rawValue ?? 5))
        return (s, fit, typeMatched, keywordMatched)
    }

    /// 兼容旧调用：只返回命中列表。
    public static func run(_ query: RadarQuery, on datasets: [Dataset], limit: Int = 24) -> [RadarHit] {
        search(query, on: datasets, limit: limit).hits
    }

    /// 关键词非空时只保留文字命中的库；直接命中为零且有上位类别时，按类别词再找（fallbackTerms 非空）。
    public static func search(_ query: RadarQuery, on datasets: [Dataset], limit: Int = 24) -> RadarResult {
        let kw = query.keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        var all = candidates(query, on: datasets, keywordFilter: kw.isEmpty ? nil : { RadarKeyword.matches(kw, in: $0) })
        var fallback: [String] = []
        if !kw.isEmpty && all.isEmpty {
            let broader = RadarKeyword.broader(kw)
            if !broader.isEmpty {
                fallback = broader
                all = candidates(query, on: datasets, keywordFilter: { d in
                    let hay = SearchText.normalize(SearchText.haystack(d))
                    return broader.contains { RadarKeyword.contains(hay, SearchText.normalize($0)) }
                })
            }
        }
        return RadarResult(hits: Array(all.prefix(limit)), total: all.count, fallbackTerms: fallback)
    }

    static func candidates(_ query: RadarQuery, on datasets: [Dataset], keywordFilter: ((Dataset) -> Bool)?) -> [RadarHit] {
        var hits: [RadarHit] = []
        for d in datasets where passesQuick(query.quick, d) {
            if let f = keywordFilter, !f(d) { continue }
            guard let (s0, fit, tm, km) = score(d, query: query) else { continue }
            let s = s0 + (keywordFilter != nil ? SearchText.rank(query.keyword, in: d) : 0)
            let tier = Double(d.accessTier?.rawValue ?? 5)
            let sector = Double(d.galaxyNo - 1) / 11.0 * 2 * Double.pi
            let jitter = (Double(StableHash.fnv1a(d.id) % 1000) / 1000.0 - 0.5) * (2 * Double.pi / 11.0) * 0.8
            hits.append(RadarHit(dataset: d, score: s, fit: fit, typeMatched: tm, keywordMatched: km || keywordFilter != nil,
                                 radius: 0.18 + 0.16 * (tier - 1), angle: sector + jitter))
        }
        hits.sort { $0.score != $1.score ? $0.score > $1.score : $0.dataset.nameEn < $1.dataset.nameEn }
        return hits
    }
}

public struct RadarResult: Sendable {
    public let hits: [RadarHit]
    /// 过滤后的全部命中数（hits 只取前 limit 个）。
    public let total: Int
    /// 非空 = 关键词没有直接命中，改按这些上位类别词显示。
    public let fallbackTerms: [String]
}

/// 雷达关键词：中英日同义词（等价词）+ 少量“变量 → 上位类别”。只做文字匹配，不代表库内含该变量。
public enum RadarKeyword {
    /// 每组是等价写法；目录正文以中文为主，组里放中文写法，英/日输入也能命中。
    static let groups: [[String]] = [
        ["病理", "pathology", "病理学", "histopathology", "wsi", "切片", "digital pathology", "組織病理"],
        ["血压", "blood pressure", "血圧", "高血压", "hypertension", "高血圧"],
        ["心电", "心电图", "ecg", "ekg", "electrocardiogram", "心電図"],
        ["脑电", "eeg", "electroencephalogram", "脳波"],
        ["心率", "heart rate", "心拍数"],
        ["血氧", "spo2", "oxygen saturation", "血中酸素", "氧饱和度"],
        ["生命体征", "vital signs", "vitals", "バイタル", "バイタルサイン"],
        ["脓毒症", "败血症", "sepsis", "敗血症"],
        ["死亡", "死亡率", "mortality", "death", "死亡率"],
        ["重症", "icu", "intensive care", "critical care", "集中治療"],
        ["麻醉", "anesthesia", "anaesthesia", "麻酔"],
        ["手术", "术后", "surgery", "surgical", "postoperative", "perioperative", "围术期", "手術", "術後"],
        ["影像", "imaging", "画像"],
        ["胸片", "chest x-ray", "cxr", "x线", "x光", "胸部x線"],
        ["ct", "computed tomography"],
        ["mri", "磁共振", "magnetic resonance"],
        ["超声", "ultrasound", "超音波", "エコー"],
        ["放射", "radiology", "放射線"],
        ["基因", "基因组", "gene", "genome", "genomic", "genomics", "遺伝子", "ゲノム"],
        ["转录组", "transcriptome", "rna-seq", "トランスクリプトーム"],
        ["蛋白", "protein", "proteomics", "タンパク"],
        ["单细胞", "single-cell", "single cell", "シングルセル"],
        ["肿瘤", "癌", "cancer", "tumor", "tumour", "oncology", "がん", "腫瘍"],
        ["卒中", "中风", "stroke", "脳卒中"],
        ["痴呆", "阿尔茨海默", "dementia", "alzheimer", "認知症", "アルツハイマー"],
        ["抑郁", "depression", "うつ"],
        ["睡眠", "sleep", "睡眠"],
        ["呼吸", "respiratory", "呼吸器"],
        ["机械通气", "mechanical ventilation", "ventilator", "人工呼吸"],
        ["药物", "用药", "处方", "drug", "medication", "prescription", "薬", "処方"],
        ["检验", "实验室", "laboratory", "lab test", "検査"],
        ["糖尿病", "diabetes", "糖尿病"],
        ["血糖", "glucose", "blood glucose"],
        ["肌酐", "creatinine", "クレアチニン"],
        ["肾", "kidney", "renal", "腎"],
        ["心衰", "心力衰竭", "heart failure", "心不全"],
        ["房颤", "atrial fibrillation", "afib", "心房細動"],
        ["儿童", "pediatric", "paediatric", "children", "小児"],
        ["新生儿", "neonatal", "newborn", "新生児"],
        ["妊娠", "孕", "pregnancy", "maternal", "妊娠"],
        ["老年", "elderly", "aging", "older adults", "高齢"],
        ["新冠", "covid", "covid-19", "sars-cov-2", "新型コロナ"],
        ["吸烟", "smoking", "喫煙"],
        ["骨折", "fracture"],
        ["疼痛", "pain", "疼痛"],
        ["视网膜", "眼", "retina", "retinal", "ophthalmology", "眼底", "網膜"],
        ["皮肤", "dermatology", "skin", "皮膚"],
        ["病历", "笔记", "clinical notes", "ehr", "emr", "electronic health record", "カルテ", "電子カルテ"],
        ["文本", "text", "nlp", "テキスト"],
        ["波形", "waveform", "波形"],
    ]

    /// 变量 → 上位类别（直接命中为零时才用）。
    static let broaderMap: [String: [String]] = {
        let lab = ["检验", "实验室"]
        let vital = ["生命体征", "重症"]
        var m: [String: [String]] = [:]
        for k in ["乳酸", "lactate", "乳酸値", "肌酐", "creatinine", "血红蛋白", "hemoglobin", "hb", "白细胞", "wbc",
                  "血小板", "platelet", "胆红素", "bilirubin", "钾", "potassium", "钠", "sodium", "血气", "blood gas",
                  "降钙素原", "pct", "procalcitonin", "crp", "c反应蛋白", "白蛋白", "albumin", "血糖", "glucose", "hba1c", "糖化血红蛋白"] {
            m[k] = lab
        }
        for k in ["体温", "temperature", "呼吸频率", "respiratory rate", "血氧", "spo2", "心率", "heart rate", "血压", "blood pressure", "平均动脉压"] {
            m[k] = vital
        }
        return m
    }()

    static func equivalents(_ token: String) -> [String] {
        let t = SearchText.normalize(token)
        var out = [t]
        for g in groups where g.contains(where: { SearchText.normalize($0) == t }) {
            out.append(contentsOf: g.map(SearchText.normalize))
        }
        return out
    }

    /// 所有词都要命中（每个词可用任一等价写法）。
    public static func matches(_ q: String, in d: Dataset) -> Bool {
        let toks = SearchText.tokens(q)
        guard !toks.isEmpty else { return true }
        let hay = SearchText.normalize(SearchText.haystack(d))
        return toks.allSatisfy { t in equivalents(t).contains { contains(hay, $0) } }
    }

    /// 3 个字母以内的纯英文缩写（ct、icu、ecg…）按整词匹配，避免 ct 命中 project 之类。
    static func contains(_ hay: String, _ term: String) -> Bool {
        let isShortAscii = term.count <= 3 && term.unicodeScalars.allSatisfy { $0.isASCII && CharacterSet.alphanumerics.contains($0) }
        guard isShortAscii else { return hay.contains(term) }
        func isWordChar(_ c: Character?) -> Bool { c.map { $0.isASCII && ($0.isLetter || $0.isNumber) } ?? false }
        var start = hay.startIndex
        while let r = hay.range(of: term, range: start..<hay.endIndex) {
            let before: Character? = r.lowerBound == hay.startIndex ? nil : hay[hay.index(before: r.lowerBound)]
            let after: Character? = r.upperBound == hay.endIndex ? nil : hay[r.upperBound]
            if !isWordChar(before) && !isWordChar(after) { return true }
            start = hay.index(after: r.lowerBound)
        }
        return false
    }

    public static func broader(_ q: String) -> [String] {
        let toks = SearchText.tokens(q)
        guard toks.count == 1, let b = broaderMap[toks[0]] else { return [] }
        return b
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
