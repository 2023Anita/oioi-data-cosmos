// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.
//
// 页签 3：对比台。最多 3 个库并排；可只看差异；若所选库之间在目录中互列为外部验证，给出“开发 → 外部验证”组合。

import SwiftUI

struct CompareView: View {
    @Environment(AppModel.self) private var model
    @State private var showPicker = false
    @State private var onlyDiff = false

    var body: some View {
        let ds = model.compareDatasets
        ZStack {
            DeepSpaceBackground(tint: Color(red: 0.76, green: 0.4, blue: 1))
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.section) {
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("对比台").font(DesignTokens.Typography.hero)
                            Text("\(ds.count) 个数据库并排 · 最多 3 个").font(.caption).foregroundStyle(DesignTokens.Colors.ink2)
                        }
                        Spacer()
                        Button { showPicker = true } label: { Label("添加", systemImage: "plus") }
                            .actionButton(compact: true)
                            .disabled(model.compare.isFull)
                    }
                    if ds.isEmpty {
                        ContentUnavailableView(LocalizedStringKey("对比台还是空的"), systemImage: "square.split.3x1",
                                               description: Text("在数据库档案页点“加入对比”，或点右上角添加。"))
                            .padding(.top, 40)
                    } else {
                        headerColumns(ds)
                        OriginalChineseNote()
                        Toggle(isOn: $onlyDiff) { Text("只看差异") }
                            .toggleStyle(.switch)
                            .font(.footnote)
                        table(ds)
                        pairingCard(ds)
                    }
                }
                .padding(.horizontal, DesignTokens.Spacing.page)
                .padding(.bottom, 24)
                .frame(maxWidth: 980)
                .frame(maxWidth: .infinity)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showPicker) {
            ComparePicker { id in
                model.addToCompare(id)
                showPicker = false
            }
            .presentationDetents([.large])
        }
    }

    private func headerColumns(_ ds: [Dataset]) -> some View {
        HStack(alignment: .top, spacing: 8) {
            ForEach(Array(ds.enumerated()), id: \.element.id) { i, d in
                VStack(spacing: 6) {
                    PlanetDot(galaxyNo: d.galaxyNo, ring: d.ring, size: 40)
                    Text(verbatim: d.nameEn).font(.subheadline.weight(.bold)).lineLimit(2).multilineTextAlignment(.center)
                    Text(verbatim: d.publisher ?? "").font(.caption2).foregroundStyle(DesignTokens.Colors.ink3).lineLimit(1)
                    GemView(facets: d.gem, tint: DesignTokens.Colors.galaxy(d.galaxyNo), showLabels: false)
                        .frame(width: 56, height: 56)
                    HStack(spacing: 10) {
                        Button { model.open(.dataset(d.id), in: .compare) } label: { Image(systemName: "doc.text.magnifyingglass") }
                            .accessibilityLabel(Text("查看档案"))
                        Button(role: .destructive) { model.removeFromCompare(d.id) } label: { Image(systemName: "minus.circle") }
                            .accessibilityLabel(Text("移出对比台"))
                    }
                    .buttonStyle(.plain)
                    .font(.callout)
                    .dynamicTypeSize(...DesignTokens.TypeCap.controls)
                }
                .padding(10)
                .frame(maxWidth: .infinity)
                .glassCard(cornerRadius: DesignTokens.Radius.cardSmall, stroke: DesignTokens.Colors.compareSlot(i))
            }
        }
    }

    private func table(_ ds: [Dataset]) -> some View {
        let rows = CompareRow.allCases.filter { !onlyDiff || $0.differs(across: ds) }
        return Grid(alignment: .topLeading, horizontalSpacing: 8, verticalSpacing: 10) {
            ForEach(rows) { row in
                GridRow {
                    Text(loc(row.titleKey))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(DesignTokens.Colors.ink3)
                        .frame(width: 64, alignment: .leading)
                    ForEach(ds) { d in
                        cellView(row, d)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                Divider().overlay(DesignTokens.Colors.hairline)
            }
        }
        .padding(12)
        .glassCard()
    }

    @ViewBuilder
    private func cellView(_ row: CompareRow, _ d: Dataset) -> some View {
        switch row {
        case .accessTier: TierBadge(tier: d.accessTier)
        case .llm: LLMBadge(use: d.llmCloudUse, showPrefix: false)
        case .china: RingBadge(ring: d.ring)
        case .galaxy:
            HStack(spacing: 4) {
                Circle().fill(DesignTokens.Colors.galaxy(d.galaxyNo)).frame(width: 7, height: 7)
                Text(loc(d.galaxyName)).font(.caption)
            }
        default:
            let cell = row.cell(for: d)
            if cell.isKey {
                Text(loc(cell.text)).font(.caption)
            } else {
                Text(verbatim: cell.text).font(.caption).lineLimit(6)
            }
        }
    }

    @ViewBuilder
    private func pairingCard(_ ds: [Dataset]) -> some View {
        let pairs: [(Dataset, Dataset)] = ds.flatMap { a in
            ds.filter { b in b.id != a.id && a.externalValidation.contains(b.id) }.map { (a, $0) }
        }
        if !pairs.isEmpty {
            Card {
                SectionTitle(title: "推荐组合 · 开发 + 外部验证", systemImage: "arrow.triangle.branch")
                ForEach(Array(pairs.enumerated()), id: \.offset) { _, p in
                    HStack(spacing: 8) {
                        Text(verbatim: p.0.nameEn).font(.callout.weight(.semibold))
                        Image(systemName: "arrow.right")
                        Text(verbatim: p.1.nameEn).font(.callout.weight(.semibold))
                    }
                }
                Text("依据：目录 external_validation 字段（左库开发、右库验证）").font(.caption2).foregroundStyle(DesignTokens.Colors.ink3)
            }
        }
    }
}

struct ComparePicker: View {
    var onPick: (String) -> Void
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    var body: some View {
        var f = DatasetFilter()
        f.query = query
        let hits = f.apply(to: model.catalog.datasets).filter { !model.compare.contains($0.id) }
        return NavigationStack {
            List(hits) { d in
                Button { onPick(d.id) } label: { DatasetRow(dataset: d) }
            }
            .listStyle(.plain)
            .searchable(text: $query, prompt: Text("搜索库名"))
            .navigationTitle(Text("加入对比台"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
            }
        }
    }
}
