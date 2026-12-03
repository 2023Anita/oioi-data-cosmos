// OiOi 数据星图 · Data Cosmos — 测试辅助
// Copyright (c) 2026 Lixin Yin. MIT License.

import Foundation
import XCTest
#if canImport(DataCosmosCore)
@testable import DataCosmosCore   // Linux 校验包（app/tools/linux_check.sh）
#endif

enum Fixtures {
    /// 打包的 catalog.json：iOS 测试包资源优先，其次按源码相对路径找（Linux / 本地）。
    static func bundledCatalogURL() throws -> URL {
        final class Token {}
        #if !os(Linux)
        if let u = Bundle(for: Token.self).url(forResource: "catalog", withExtension: "json") { return u }
        #endif
        let here = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        let u = here.deletingLastPathComponent().appendingPathComponent("DataCosmos/Resources/catalog.json")
        guard FileManager.default.fileExists(atPath: u.path) else {
            throw XCTSkip("catalog.json 不存在：先运行 python3 catalog/merge_overlays.py")
        }
        return u
    }

    static func bundledCatalog() throws -> Catalog { try Catalog.load(url: try bundledCatalogURL()) }

    /// 最小合法记录（JSON 字符串），按需覆盖字段。
    static func datasetJSON(id: String, extra: String = "") -> String {
        """
        {"id":"\(id)","name_en":"\(id.uppercased())","name_zh":"\(id) 中文","galaxy":"1 临床与重症/围术期",
         "data_types":["ehr"],"access_tier":3,"access_steps_zh":["注册","培训","签署 DUA"],
         "requirements_zh":"CITI 报告；推荐人确认","fee":"免费","individual_eligible":true,
         "access_mode":["download"],"commercial_use":"restricted","llm_cloud_use":"restricted",
         "llm_note_zh":"不得发送到第三方","specialties":[{"name":"重症","fit":"high"},{"name":"麻醉","fit":"medium"}],
         "example_topics_zh":["脓毒症"],"external_validation":[],"code_resources":[],
         "sources":["https://example.org/a","https://example.org/b"],"verified_at":"2026-12-03","confidence":"high"\(extra.isEmpty ? "" : ",\(extra)")}
        """
    }

    static func dataset(id: String, extra: String = "") throws -> Dataset {
        try JSONDecoder().decode(Dataset.self, from: Data(datasetJSON(id: id, extra: extra).utf8))
    }

    static func catalog(_ items: [String]) throws -> Catalog {
        try Catalog.decode(Data("[\(items.joined(separator: ","))]".utf8))
    }
}
