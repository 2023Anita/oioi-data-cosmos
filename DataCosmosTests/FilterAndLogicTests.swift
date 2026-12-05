// OiOi 数据星图 · Data Cosmos — 筛选、雷达、对比台、注册指南、本地存储、布局与色板测试
// Copyright (c) 2026 Lixin Yin. MIT License.

import Foundation
import XCTest
#if canImport(DataCosmosCore)
@testable import DataCosmosCore
#endif

final class FilterTests: XCTestCase {

    func testGalaxyFilterMatchesCatalogCounts() throws {
        let c = try Fixtures.bundledCatalog()
        for g in c.galaxies {
            var f = DatasetFilter()
            f.galaxies = [g.no]
            let primary = f.apply(to: c.datasets).filter { $0.galaxyNo == g.no }
            XCTAssertEqual(primary.count, g.count, "星系 \(g.no)")
        }
    }

    func testTierCeilingExcludesUnknownTier() throws {
        let c = try Fixtures.bundledCatalog()
        var f = DatasetFilter()
        f.maxTier = .registration
        let hits = f.apply(to: c.datasets)
        XCTAssertFalse(hits.isEmpty)
        XCTAssertTrue(hits.allSatisfy { ($0.accessTier?.rawValue ?? 99) <= 2 })
        XCTAssertEqual(hits.first?.accessTier, .openDownload, "按准入从低到高排序")
    }

    func testCombinedFilters() throws {
        let c = try Fixtures.bundledCatalog()
        var f = DatasetFilter()
        f.galaxies = [1]
        f.dataTypes = [.ehr]
        f.rings = [.green]
        f.llmUse = [.allowed, .restricted]
        let hits = f.apply(to: c.datasets)
        for d in hits {
            XCTAssertTrue(d.belongs(toGalaxy: 1))
            XCTAssertTrue(d.dataTypes.contains(.ehr))
            XCTAssertEqual(d.ring, .green)
            XCTAssertNotEqual(d.llmCloudUse, .prohibited)
        }
    }

    func testSpecialtySortsByFit() throws {
        let c = try Fixtures.bundledCatalog()
        var f = DatasetFilter()
        f.specialty = "麻醉"
        f.minFit = .medium
        let hits = f.apply(to: c.datasets)
        XCTAssertFalse(hits.isEmpty)
        XCTAssertTrue(hits.allSatisfy { ($0.fit(for: "麻醉") ?? .low) >= .medium })
        let weights = hits.map { $0.fit(for: "麻醉")!.weight }
        XCTAssertEqual(weights, weights.sorted(by: >))
    }

    func testSearchIsCaseAndWidthInsensitiveAndRanksNames() throws {
        let c = try Fixtures.bundledCatalog()
        var f = DatasetFilter()
        f.query = "ｍｉｍｉｃ-iv"            // 全角 + 大小写
        let hits = f.apply(to: c.datasets)
        XCTAssertEqual(hits.first?.id, "mimic-iv")
        f.query = "脓毒症"
        XCTAssertTrue(f.apply(to: c.datasets).contains { $0.id == "mimic-iv" })
        f.query = "mimic 不存在的词xyz"
        XCTAssertTrue(f.apply(to: c.datasets).isEmpty, "多个词取交集")
    }

    func testEmptyFilterReturnsAll() throws {
        let c = try Fixtures.bundledCatalog()
        XCTAssertTrue(DatasetFilter().isEmpty)
        XCTAssertEqual(DatasetFilter().apply(to: c.datasets).count, c.datasets.count)
    }
}

final class RadarAndCompareTests: XCTestCase {

    func testRadarRequiresSpecialtyAndTypeAndRespectsQuickFilter() throws {
        let c = try Fixtures.bundledCatalog()
        var q = RadarQuery()
        q.specialty = "重症"
        q.dataTypes = [.ehr]
        let all = RadarMatcher.run(q, on: c.datasets, limit: 500)
        XCTAssertFalse(all.isEmpty)
        for h in all {
            XCTAssertNotNil(h.dataset.fit(for: "重症"))
            XCTAssertTrue(h.dataset.dataTypes.contains(.ehr))
            XCTAssertTrue((0...1).contains(h.radius))
        }
        XCTAssertEqual(all.map(\.score), all.map(\.score).sorted(by: >))
        q.quick = .llmAllowed
        XCTAssertTrue(RadarMatcher.run(q, on: c.datasets, limit: 500).allSatisfy { $0.dataset.llmCloudUse == .allowed })
        q.quick = .tierAtMost3
        XCTAssertTrue(RadarMatcher.run(q, on: c.datasets, limit: 500).allSatisfy { ($0.dataset.accessTier?.rawValue ?? 9) <= 3 })
        XCTAssertTrue(RadarMatcher.isIllustrative)
    }

    func testRadarKeywordFiltersWithSynonymsAndFallback() throws {
        let c = try Fixtures.bundledCatalog()
        var q = RadarQuery()
        XCTAssertNil(q.specialty, "默认不预选专科")
        XCTAssertTrue(q.dataTypes.isEmpty, "默认不预选数据类型")

        q.keyword = "病理"
        let zh = RadarMatcher.search(q, on: c.datasets, limit: 500)
        XCTAssertGreaterThan(zh.total, 0)
        XCTAssertTrue(zh.fallbackTerms.isEmpty)
        XCTAssertTrue(zh.hits.allSatisfy { RadarKeyword.matches("病理", in: $0.dataset) && $0.keywordMatched })
        XCTAssertLessThan(zh.total, c.datasets.count, "关键词必须筛选，不能只排序")

        q.keyword = "pathology"
        XCTAssertEqual(Set(RadarMatcher.search(q, on: c.datasets, limit: 500).hits.map(\.id)), Set(zh.hits.map(\.id)),
                       "英文同义词与中文命中同一批库")

        q.keyword = "血压"
        XCTAssertGreaterThan(RadarMatcher.search(q, on: c.datasets, limit: 500).total, 0)

        // 乳酸没有库直接提到 → 按“检验/实验室”类别回退，并明示
        q.keyword = "乳酸"
        let lac = RadarMatcher.search(q, on: c.datasets, limit: 500)
        XCTAssertEqual(lac.fallbackTerms, ["检验", "实验室"])
        XCTAssertGreaterThan(lac.total, 0)

        // 完全无关的词：空结果、无回退
        q.keyword = "zzqqxx"
        let none = RadarMatcher.search(q, on: c.datasets, limit: 500)
        XCTAssertEqual(none.total, 0)
        XCTAssertTrue(none.fallbackTerms.isEmpty)

        // 关键词 + 点选专科：两者同时满足
        q.keyword = "病理"
        q.specialty = "肿瘤"
        let both = RadarMatcher.search(q, on: c.datasets, limit: 500)
        XCTAssertTrue(both.hits.allSatisfy { $0.dataset.fit(for: "肿瘤") != nil })
        XCTAssertLessThanOrEqual(both.total, zh.total)
    }

    func testRadarShortAbbreviationsMatchWholeWordsOnly() {
        XCTAssertTrue(RadarKeyword.contains("mimic-iv icu 数据", "icu"))
        XCTAssertTrue(RadarKeyword.contains("胸部ct影像", "ct"))
        XCTAssertFalse(RadarKeyword.contains("project electronic", "ct"))
    }

    func testCompareSelectionCapacityAndOrder() {
        var s = CompareSelection()
        XCTAssertEqual(s.add("a"), .added)
        XCTAssertEqual(s.add("a"), .alreadyPresent)
        XCTAssertEqual(s.add("b"), .added)
        XCTAssertEqual(s.add("c"), .added)
        XCTAssertEqual(s.add("d"), .full)
        XCTAssertEqual(s.ids, ["a", "b", "c"])
        s.toggle("b")
        XCTAssertEqual(s.ids, ["a", "c"])
        XCTAssertEqual(CompareSelection(ids: ["x", "x", "y", "z", "w"]).ids, ["x", "y", "z"])
    }

    func testCompareRowsAndDiff() throws {
        let c = try Fixtures.bundledCatalog()
        let ds = ["mimic-iv", "eicu-crd", "amsterdamumcdb"].compactMap { c[$0] }
        XCTAssertEqual(ds.count, 3)
        XCTAssertFalse(CompareRow.galaxy.differs(across: ds))
        for row in CompareRow.allCases {
            for d in ds { XCTAssertFalse(row.cell(for: d).text.isEmpty) }
        }
        XCTAssertEqual(CompareRow.llm.cell(for: ds[0]), .init(text: "有条件", isKey: true))
    }
}

final class GuideAndStoreTests: XCTestCase {

    func testGuidePlanFromCatalog() throws {
        let c = try Fixtures.bundledCatalog()
        let m = try XCTUnwrap(c["mimic-iv"])
        let plan = GuidePlan(m)
        XCTAssertEqual(plan.steps, m.accessStepsZh)
        XCTAssertGreaterThanOrEqual(plan.materials.count, 3)
        XCTAssertTrue(plan.pitfalls.contains { $0.kind == .llm })
        XCTAssertTrue(plan.pitfalls.contains { $0.kind == .approvalTime })
        XCTAssertEqual(plan.nextStep(completed: [0, 1]), 2)
        XCTAssertEqual(plan.progress(completed: [0, 1, 99]), 2.0 / Double(plan.steps.count), accuracy: 1e-9)
        XCTAssertNil(plan.nextStep(completed: Set(plan.steps.indices)))
    }

    func testFreeFeeIsNotAPitfall() throws {
        let d = try Fixtures.dataset(id: "free")
        XCTAssertFalse(GuidePlan(d).pitfalls.contains { $0.kind == .fee })
        let paid = try Fixtures.dataset(id: "paid", extra: #""fee_note":1"#)
        XCTAssertTrue(GuidePlan.isFree(paid.fee ?? ""))
        XCTAssertFalse(GuidePlan.isFree("£ 9,000 / 年"))
    }

    func testLocalStoreRoundTrip() throws {
        let suite = "dc.tests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let s = LocalStore(defaults: defaults)
        XCTAssertTrue(s.toggleFavorite("a"))
        XCTAssertTrue(s.toggleFavorite("b"))
        XCTAssertEqual(s.favorites, ["b", "a"])
        XCTAssertFalse(s.toggleFavorite("a"))
        XCTAssertEqual(s.favorites, ["b"])

        var cmp = s.compare
        cmp.add("x"); cmp.add("y")
        s.compare = cmp
        XCTAssertEqual(LocalStore(defaults: defaults).compare.ids, ["x", "y"])

        s.setStep(2, done: true, for: "mimic-iv")
        s.setStep(0, done: true, for: "mimic-iv")
        s.setStep(2, done: false, for: "mimic-iv")
        XCTAssertEqual(s.completedSteps("mimic-iv"), [0])

        s.prune(validIDs: ["x"])
        XCTAssertEqual(s.favorites, [])
        XCTAssertEqual(s.compare.ids, ["x"])

        s.lastGalaxy = 42
        XCTAssertEqual(s.lastGalaxy, 1)
        s.lastGalaxy = 7
        XCTAssertEqual(s.lastGalaxy, 7)
    }

    func testCuratorPickIsDeterministicAndEasiest() throws {
        let c = try Fixtures.bundledCatalog()
        let g1 = c.datasets(inGalaxy: 1)
        let p = try XCTUnwrap(CuratorPick.pick(in: g1))
        XCTAssertEqual(p.accessTier?.rawValue, g1.compactMap { $0.accessTier?.rawValue }.min())
        XCTAssertEqual(CuratorPick.pick(in: g1.reversed())?.id, p.id)
    }
}

final class LayoutAndPaletteTests: XCTestCase {

    func testLayoutDeterministicAndSeparated() throws {
        let c = try Fixtures.bundledCatalog()
        for g in c.galaxies {
            let ds = c.datasets(inGalaxy: g.no)
            let a = CosmosLayout.planets(for: ds, galaxyNo: g.no)
            let b = CosmosLayout.planets(for: ds.shuffled(), galaxyNo: g.no)
            XCTAssertEqual(a, b, "布局与输入顺序无关")
            XCTAssertEqual(a.count, ds.count)
            for i in 0..<a.count {
                for j in (i + 1)..<a.count {
                    let d = a[i].position - a[j].position
                    let dist = (d.x * d.x + d.z * d.z).squareRoot()
                    XCTAssertGreaterThan(dist, a[i].radius + a[j].radius - 0.05, "星系 \(g.no): \(a[i].id) 与 \(a[j].id) 重叠")
                }
            }
        }
        XCTAssertEqual(CosmosLayout.stars(galaxyNo: 3, count: 50), CosmosLayout.stars(galaxyNo: 3, count: 50))
        XCTAssertNotEqual(CosmosLayout.stars(galaxyNo: 3, count: 50), CosmosLayout.stars(galaxyNo: 4, count: 50))
    }

    func testShortLabelsAndImportance() throws {
        XCTAssertEqual(Dataset.parentheticalAcronym(in: "Medical Information Mart for Intensive Care (MIMIC-IV)"), "MIMIC-IV")
        XCTAssertNil(Dataset.parentheticalAcronym(in: "Something (with a long explanation inside)"))
        let c = try Fixtures.bundledCatalog()
        for d in c.datasets {
            let en = d.shortLabel(preferChinese: false)
            XCTAssertFalse(en.isEmpty, d.id)
            XCTAssertLessThanOrEqual(en.count, d.nameEn.count, d.id)
            XCTAssertTrue((0...1).contains(d.importance), d.id)
        }
    }

    func testGalaxyPaletteAvoidsSemanticColors() {
        XCTAssertEqual(Palette.galaxies.map(\.no), Array(1...11))
        for g in Palette.galaxies {
            for s in Palette.semantic {
                XCTAssertGreaterThanOrEqual(Palette.deltaE2000(g.hex, s), 15, "星系 \(g.no) \(g.hex) 与语义色 \(s) 太近")
            }
        }
        for (i, a) in Palette.galaxies.enumerated() {
            for b in Palette.galaxies[(i + 1)...] {
                XCTAssertGreaterThanOrEqual(Palette.deltaE2000(a.hex, b.hex), 10.5, "星系 \(a.no) 与 \(b.no) 太近")
            }
        }
    }

    func testDeltaEReferenceValue() {
        // v1 视觉稿：1 号珊瑚 vs 红色语义 ≈ 6.9（与 app/tools/palette_check.py 一致）
        XCTAssertEqual(Palette.deltaE2000(RGBHex(0xFF6B6B), RGBHex(0xFB4F6B)), 6.9, accuracy: 0.1)
        XCTAssertEqual(Palette.deltaE2000(RGBHex(0x123456), RGBHex(0x123456)), 0, accuracy: 1e-9)
    }

    func testFeeTierDecodingFilterAndUsableForMe() throws {
        let freeJSON = Fixtures.datasetJSON(id: "a", extra: #""fee_tier":"free","china_access":{"level":"green"}"#)
            .replacingOccurrences(of: #""llm_cloud_use":"restricted""#, with: #""llm_cloud_use":"allowed""#)
        let free = try JSONDecoder().decode(Dataset.self, from: Data(freeJSON.utf8))
        let paid = try Fixtures.dataset(id: "b", extra: #""fee_tier":"paid","fee_i18n":{"en":"From £3,000 for 3 years","ja":"3年 £3,000〜"}"#)
        let odd = try Fixtures.dataset(id: "c", extra: #""fee_tier":"something_new""#)
        let none = try Fixtures.dataset(id: "d")
        XCTAssertEqual(free.feeTier, .free)
        XCTAssertEqual(paid.feeTier, .paid)
        XCTAssertEqual(odd.feeTier, .unknown)
        XCTAssertEqual(none.feeTier, .unknown)
        XCTAssertEqual(paid.feeText(languageCode: "en"), "From £3,000 for 3 years")
        XCTAssertEqual(paid.feeText(languageCode: "ja"), "3年 £3,000〜")
        XCTAssertEqual(paid.feeText(languageCode: "zh"), "免费")
        XCTAssertEqual(none.feeText(languageCode: "en"), "免费")
        var f = DatasetFilter()
        f.feeTiers = [.paid]
        XCTAssertEqual(f.apply(to: [free, paid, odd]).map(\.id), ["b"])
        XCTAssertTrue(DatasetFilter.isUsableForMe(free))
        XCTAssertFalse(DatasetFilter.isUsableForMe(paid))
        XCTAssertTrue(RadarMatcher.passesQuick(.free, free))
        XCTAssertFalse(RadarMatcher.passesQuick(.free, paid))
    }
}
