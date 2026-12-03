// OiOi 数据星图 · Data Cosmos — 覆盖合并结果的解码与来源合并测试
// （合并本身在 catalog/merge_overlays.py，Python 侧测试见 catalog/tests/；这里验证 App 正确消费合并结果）
// Copyright (c) 2026 Lixin Yin. MIT License.

import Foundation
import XCTest
#if canImport(DataCosmosCore)
@testable import DataCosmosCore
#endif

final class OverlayMergeTests: XCTestCase {

    private let overlayExtra = #"""
    "impact":{"impact_score":4,"cited_by_count":12345,"works_count":321,"method":"descriptor_paper","match_confidence":"high","doi":"https://doi.org/10.1/x","sources":["https://openalex.org/W1"],"as_of":"2026-12-04"},
    "recheck":{"reason_zh":"已核实","unresolved_zh":["版权页未核"],"confidence_old":"low","verified_at":"2026-12-03","changed_fields":["access_tier"]},
    "china_access":{"level":"red","note_zh":"官方禁止受关注国家","sources":["https://gov.example/notice"],"verified_at":"2026-12-03","confidence":"high"},
    "field_sources":{"access_tier":{"sources":["https://official.example/terms"],"verified_at":"2026-12-04","overlay":"lowconf_recheck.json"}},
    "overlays":["openalex_impact.json","china_access.json","lowconf_recheck.json"],
    "derived":{"rule_version":"v0","china_ring":{"level":"red","basis":"overlay"},
               "gem":{"authority":5,"scale":3,"impact":4,"freshness":4,"accessibility":3,"impact_basis":"openalex_descriptor_paper"},
               "material":"ehr","sample_n":30000,"validated_by_count":2}
    """#

    func testOverlayFieldsDecode() throws {
        let d = try Fixtures.dataset(id: "ov", extra: overlayExtra)
        XCTAssertEqual(d.impact?.citedByCount, 12345)
        XCTAssertEqual(d.impact?.worksCount, 321)
        XCTAssertEqual(d.impact?.impactScore, 4)
        XCTAssertEqual(d.impact?.matchConfidence, .high)
        XCTAssertEqual(d.impact?.methodTitleKey, "描述论文被引")
        XCTAssertEqual(d.recheck?.confidenceOld, .low)
        XCTAssertEqual(d.recheck?.unresolvedZh, ["版权页未核"])
        XCTAssertEqual(d.chinaAccess?.level, .red)
        XCTAssertEqual(d.ring, .red)
        XCTAssertEqual(d.ringBasis, "overlay")
        XCTAssertTrue(d.gem.usesCitationData)
        XCTAssertEqual(d.gem.impact, 4)
        XCTAssertEqual(d.overlays.count, 3)
        // field_sources 的键保持 SCHEMA 原样（snake_case），不能被解码策略改写
        XCTAssertNotNil(d.fieldSources["access_tier"])
    }

    func testProvenancePrefersFieldLevelSources() throws {
        let d = try Fixtures.dataset(id: "ov", extra: overlayExtra)
        let tier = d.provenance(for: .accessTier)
        XCTAssertTrue(tier.isFieldLevel)
        XCTAssertEqual(tier.sources, ["https://official.example/terms"])
        XCTAssertEqual(tier.verifiedAt, "2026-12-04")

        let china = d.provenance(for: .chinaAccess)
        XCTAssertTrue(china.isFieldLevel)
        XCTAssertEqual(china.sources, ["https://gov.example/notice"])

        let fee = d.provenance(for: .fee)
        XCTAssertFalse(fee.isFieldLevel)
        XCTAssertEqual(fee.sources, ["https://example.org/a", "https://example.org/b"])
        XCTAssertEqual(fee.verifiedAt, "2026-12-03")
    }

    func testWithoutOverlaysFallsBackToDatasetLevel() throws {
        let d = try Fixtures.dataset(id: "plain")
        XCTAssertNil(d.impact)
        XCTAssertNil(d.chinaAccess)
        XCTAssertTrue(d.facts.allSatisfy { !$0.provenance.isFieldLevel })
        XCTAssertEqual(d.material, .ehr)
    }

    func testBundledCatalogOverlaysAreConsistent() throws {
        let c = try Fixtures.bundledCatalog()
        for o in c.file.overlaysApplied {
            XCTAssertLessThanOrEqual(o.matched, o.records, o.file)
        }
        for d in c.datasets where d.chinaAccess?.level != nil {
            XCTAssertEqual(d.derived?.chinaRing?.basis, "overlay", d.id)
            XCTAssertEqual(d.ring, d.chinaAccess?.level, d.id)
        }
        for d in c.datasets where d.impact?.impactScore != nil {
            XCTAssertEqual(d.gem.impact, d.impact?.impactScore, "\(d.id) 宝石学术影响应等于 OpenAlex 分")
            XCTAssertTrue(d.gem.usesCitationData, d.id)
        }
        for d in c.datasets where d.recheck != nil {
            XCTAssertNotEqual(d.confidence, .low, "\(d.id) 复核后不应仍为低置信（以覆盖文件为准）")
        }
        for d in c.datasets {
            for (field, fs) in d.fieldSources {
                XCTAssertFalse(fs.sources.isEmpty, "\(d.id).\(field) 字段级来源为空")
            }
        }
    }
}
