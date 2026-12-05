// OiOi 数据星图 · Data Cosmos — 数据动态测试
// Copyright (c) 2026 Lixin Yin. MIT License.

import Foundation
import XCTest
#if canImport(DataCosmosCore)
@testable import DataCosmosCore
#endif

final class NewsFeedTests: XCTestCase {
    private func item(_ id: String, date: String, kind: String = "major", ids: [String] = ["a"], title: String = "T") -> String {
        let idList = ids.map { "\"\($0)\"" }.joined(separator: ",")
        return """
        {"id":"\(id)","date":"\(date)","kind":"\(kind)","category":"access","dataset_ids":[\(idList)],
         "title":{"zh":"\(title)","en":"\(title) en","ja":"\(title) ja"},"body":{"zh":"b","en":"b","ja":"b"},
         "source":"https://example.org/x","verified_at":"2026-12-05"}
        """
    }

    private func feed(_ items: [String]) throws -> NewsFeed {
        try NewsFeed.decode(Data("{\"schema\":1,\"updated\":\"2026-12-05\",\"items\":[\(items.joined(separator: ","))]}".utf8))
    }

    func testDecodeAndLanguage() throws {
        let f = try feed([item("x", date: "2026-12-05")])
        XCTAssertEqual(f.items.count, 1)
        XCTAssertEqual(f.items[0].title.text(for: "en"), "T en")
        XCTAssertEqual(f.items[0].title.text(for: "ja"), "T ja")
        XCTAssertEqual(f.items[0].title.text(for: "zh-Hans"), "T")
        XCTAssertNotNil(f.items[0].sourceURL)
    }

    func testUnknownCategoryFallsBack() throws {
        let raw = item("x", date: "2026-12-05").replacingOccurrences(of: "\"access\"", with: "\"brand-new\"")
        XCTAssertEqual(try feed([raw]).items[0].category, .other)
    }

    func testMergeRemoteWinsAndSortsNewestFirst() throws {
        let b = try feed([item("x", date: "2026-01-01", title: "old"), item("y", date: "2025-05-01")]).items
        let r = try feed([item("x", date: "2026-01-01", title: "new"), item("z", date: "2026-12-01")]).items
        let m = NewsFeed.merge(bundled: b, remote: r)
        XCTAssertEqual(m.map(\.id), ["z", "x", "y"])
        XCTAssertEqual(m[1].title.zh, "new")
    }

    func testUnseenSkipsSeenAndUnknownDatasets() throws {
        let items = try feed([item("x", date: "2026-01-01"), item("y", date: "2026-01-02", ids: ["gone"]),
                              item("z", date: "2026-01-03", ids: [])]).items
        let u = NewsFeed.unseen(items, seen: ["x"], validIDs: ["a"])
        XCTAssertEqual(u.map(\.id), ["z"])
    }
}
