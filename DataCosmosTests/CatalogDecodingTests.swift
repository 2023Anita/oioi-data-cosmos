// OiOi 数据星图 · Data Cosmos — 模型解码测试
// Copyright (c) 2026 Lixin Yin. MIT License.

import Foundation
import XCTest
#if canImport(DataCosmosCore)
@testable import DataCosmosCore
#endif

final class CatalogDecodingTests: XCTestCase {

    func testBundledCatalogDecodes() throws {
        let c = try Fixtures.bundledCatalog()
        XCTAssertGreaterThanOrEqual(c.datasets.count, 243)
        XCTAssertEqual(c.galaxies.map(\.no), Array(1...11))
        XCTAssertEqual(c.galaxies.reduce(0) { $0 + $1.count }, c.datasets.count)
        XCTAssertEqual(Set(c.datasets.map(\.id)).count, c.datasets.count, "id 必须唯一")
        XCTAssertEqual(c.file.schemaVersion, 1)
    }

    func testMimicIVFields() throws {
        let c = try Fixtures.bundledCatalog()
        let m = try XCTUnwrap(c["mimic-iv"])
        XCTAssertEqual(m.nameEn, "MIMIC-IV")
        XCTAssertEqual(m.galaxyNo, 1)
        XCTAssertEqual(m.galaxyName, "临床与重症/围术期")
        XCTAssertEqual(m.accessTier, .training)
        XCTAssertEqual(m.llmCloudUse, .restricted)
        XCTAssertEqual(m.commercialUse, .restricted)
        XCTAssertEqual(m.accessMode, [.download, .cloudEnclave])
        XCTAssertEqual(m.fit(for: "重症"), .high)
        XCTAssertEqual(m.individualEligible, true)
        XCTAssertFalse(m.accessStepsZh.isEmpty)
        XCTAssertNotNil(m.homepageURL)
        XCTAssertEqual(m.gem.accessibility, 3)
        XCTAssertNotEqual(m.ring, .unknown)
        XCTAssertTrue(m.externalValidation.contains("eicu-crd"))
        XCTAssertEqual(m.verifiedAt, "2026-12-03")
    }

    func testEveryDatasetHasCoreFields() throws {
        let c = try Fixtures.bundledCatalog()
        for d in c.datasets {
            XCTAssertFalse(d.nameEn.isEmpty, d.id)
            XCTAssertTrue((1...11).contains(d.galaxyNo), d.id)
            XCTAssertFalse(d.sources.isEmpty, "\(d.id) 缺官方来源")
            XCTAssertNotNil(d.derived, "\(d.id) 缺派生字段：重新运行 merge_overlays.py")
            for s in d.specialties { XCTAssertTrue(Specialty.all.contains(s.name), "\(d.id) 专科 \(s.name)") }
            XCTAssertFalse(d.dataTypes.contains(.unknown), "\(d.id) 未知数据类型")
        }
    }

    func testUnknownEnumValuesFallBackInsteadOfFailing() throws {
        let d = try Fixtures.dataset(id: "x", extra: #""llm_cloud_use_extra":1"#)
        XCTAssertEqual(d.llmCloudUse, .restricted)
        let json = Fixtures.datasetJSON(id: "y")
            .replacingOccurrences(of: #""llm_cloud_use":"restricted""#, with: #""llm_cloud_use":"maybe""#)
            .replacingOccurrences(of: #""data_types":["ehr"]"#, with: #""data_types":["ehr","hologram"]"#)
            .replacingOccurrences(of: #""access_tier":3"#, with: #""access_tier":7"#)
        let y = try JSONDecoder().decode(Dataset.self, from: Data(json.utf8))
        XCTAssertEqual(y.llmCloudUse, .unclear)
        XCTAssertEqual(y.dataTypes, [.ehr, .unknown])
        XCTAssertNil(y.accessTier)
    }

    func testMissingOptionalKeysAndNulls() throws {
        let json = #"{"id":"min","name_en":"Min","galaxy":"11 跨界资源","sample_size":null,"access_tier":null}"#
        let d = try JSONDecoder().decode(Dataset.self, from: Data(json.utf8))
        XCTAssertEqual(d.galaxyNo, 11)          // 没有 galaxy_no 时从 galaxy 文本解析
        XCTAssertEqual(d.nameZh, "Min")          // 回退到英文名
        XCTAssertNil(d.accessTier)
        XCTAssertEqual(d.confidence, .low)
        XCTAssertEqual(d.ring, .unknown)
        XCTAssertNil(d.gem.accessibility)
        XCTAssertTrue(d.facts.allSatisfy { !$0.value.isEmpty })
    }

    func testBareArrayCatalogIsAccepted() throws {
        let c = try Fixtures.catalog([Fixtures.datasetJSON(id: "a"), Fixtures.datasetJSON(id: "b")])
        XCTAssertEqual(c.file.schemaVersion, 0)
        XCTAssertEqual(c.galaxies, [GalaxyInfo(no: 1, nameZh: "临床与重症/围术期", count: 2)])
        XCTAssertNotNil(c["b"])
        XCTAssertNil(c["zzz"])
    }

    func testAlsoInGalaxy() throws {
        let d = try Fixtures.dataset(id: "note", extra: #""also_in_galaxy_no":8"#)
        XCTAssertTrue(d.belongs(toGalaxy: 1))
        XCTAssertTrue(d.belongs(toGalaxy: 8))
        XCTAssertFalse(d.belongs(toGalaxy: 2))
    }
}
