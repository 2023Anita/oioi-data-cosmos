// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.

import Foundation

public struct GalaxyInfo: Codable, Hashable, Sendable, Identifiable {
    public let no: Int
    public let nameZh: String
    public let count: Int
    public var id: Int { no }
    enum CodingKeys: String, CodingKey { case no, nameZh = "name_zh", count }
    public init(no: Int, nameZh: String, count: Int) { self.no = no; self.nameZh = nameZh; self.count = count }
}

public struct OverlayApplied: Codable, Hashable, Sendable {
    public let file: String
    public let records: Int
    public let matched: Int
    public let unmatched: Int
    public let generatedAt: String?
    enum CodingKeys: String, CodingKey { case file, records, matched, unmatched, generatedAt = "generated_at" }
}

/// 打包资源 catalog.json 的顶层结构（由 catalog/merge_overlays.py 生成）。
/// 为容错，也接受 catalog_v0.json 那样的裸数组。
public struct CatalogFile: Decodable, Sendable {
    public let schemaVersion: Int
    public let catalogBase: String?
    public let overlaysApplied: [OverlayApplied]
    public let verifiedAtMax: String?
    public let galaxies: [GalaxyInfo]
    public let datasets: [Dataset]

    enum CodingKeys: String, CodingKey {
        case schemaVersion = "schema_version", catalogBase = "catalog_base", overlaysApplied = "overlays_applied"
        case verifiedAtMax = "verified_at_max", galaxies, datasets
    }

    public init(from decoder: Decoder) throws {
        if let array = try? decoder.singleValueContainer().decode([Dataset].self) {
            schemaVersion = 0
            catalogBase = nil
            overlaysApplied = []
            datasets = array
            verifiedAtMax = array.compactMap(\.verifiedAt).max()
            galaxies = CatalogFile.galaxies(from: array)
            return
        }
        let c = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try c.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? 1
        catalogBase = try c.decodeIfPresent(String.self, forKey: .catalogBase)
        overlaysApplied = try c.decodeIfPresent([OverlayApplied].self, forKey: .overlaysApplied) ?? []
        verifiedAtMax = try c.decodeIfPresent(String.self, forKey: .verifiedAtMax)
        let ds = try c.decode([Dataset].self, forKey: .datasets)
        datasets = ds
        galaxies = try c.decodeIfPresent([GalaxyInfo].self, forKey: .galaxies) ?? CatalogFile.galaxies(from: ds)
    }

    static func galaxies(from ds: [Dataset]) -> [GalaxyInfo] {
        var names: [Int: String] = [:]
        var counts: [Int: Int] = [:]
        for d in ds {
            names[d.galaxyNo] = names[d.galaxyNo] ?? d.galaxyName
            counts[d.galaxyNo, default: 0] += 1
        }
        return names.keys.sorted().map { GalaxyInfo(no: $0, nameZh: names[$0]!, count: counts[$0] ?? 0) }
    }
}

public enum CatalogError: Error, Equatable {
    case resourceMissing(String)
}

/// 只读目录 + 索引。值类型，可在任何线程使用。
public struct Catalog: Sendable {
    public let file: CatalogFile
    public let datasets: [Dataset]
    public let galaxies: [GalaxyInfo]
    private let index: [String: Int]

    public init(file: CatalogFile) {
        self.file = file
        self.datasets = file.datasets
        self.galaxies = file.galaxies
        var idx: [String: Int] = [:]
        for (i, d) in file.datasets.enumerated() where idx[d.id] == nil { idx[d.id] = i }
        self.index = idx
    }

    public static func decode(_ data: Data) throws -> Catalog {
        Catalog(file: try JSONDecoder().decode(CatalogFile.self, from: data))
    }

    public static func load(url: URL) throws -> Catalog {
        try decode(try Data(contentsOf: url))
    }

    public static func loadBundled(_ bundle: Bundle = .main, resource: String = "catalog") throws -> Catalog {
        guard let url = bundle.url(forResource: resource, withExtension: "json") else {
            throw CatalogError.resourceMissing("\(resource).json")
        }
        return try load(url: url)
    }

    public subscript(id: String) -> Dataset? { index[id].map { datasets[$0] } }

    public func datasets(inGalaxy no: Int) -> [Dataset] {
        datasets.filter { $0.belongs(toGalaxy: no) }
    }

    /// 外部验证目标中，目录内存在的库（可点）与目录外 id（显示为纯文本）。
    public func externalValidation(for d: Dataset) -> (inCatalog: [Dataset], outside: [String]) {
        var inside: [Dataset] = []
        var outside: [String] = []
        for id in d.externalValidation {
            if let x = self[id] { inside.append(x) } else { outside.append(id) }
        }
        return (inside, outside)
    }

    /// 被多少个其他库列为外部验证对象。
    public func validatedByCount(_ d: Dataset) -> Int {
        d.derived?.validatedByCount ?? datasets.reduce(0) { $0 + ($1.externalValidation.contains(d.id) ? 1 : 0) }
    }

    public var verifiedAt: String? { file.verifiedAtMax }
}
