// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.
//
// 页签 2：变量雷达（v1 示意）。目录无变量级字段：候选库按“专科匹配 + 数据类型”筛出，关键词只影响排序，
// 界面始终显示“示意”并说明不代表库内一定含该变量。

import SwiftUI

struct RadarView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var query = RadarQuery()
    @State private var sweep = false

    private var hits: [RadarHit] { RadarMatcher.run(query, on: model.catalog.datasets) }

    var body: some View {
        let hits = self.hits
        ZStack {
            DeepSpaceBackground(tint: Color(red: 0.27, green: 0.83, blue: 1))
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.section) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("变量雷达").font(DesignTokens.Typography.hero)
                        Text("按变量找库 · 星图里标出 · 准入越近越容易").font(.caption).foregroundStyle(DesignTokens.Colors.ink2)
                    }
                    keywordField
                    illustrativeBanner
                    pickers
                    radarPlot(hits)
                        .frame(maxWidth: 420)
                        .frame(maxWidth: .infinity)
                    quickFilter
                    LazyVStack(spacing: 8) {
                        ForEach(hits) { h in
                            Button { model.open(.dataset(h.dataset.id), in: .radar) } label: {
                                DatasetRow(dataset: h.dataset, trailing: AnyView(fitTag(h)))
                                    .glassCard(cornerRadius: 20)
                            }
                            .buttonStyle(.plain)
                        }
                        if hits.isEmpty {
                            ContentUnavailableView(LocalizedStringKey("没有符合条件的库"), systemImage: "scope",
                                                   description: Text("换一个专科或数据类型试试"))
                        }
                    }
                }
                .padding(.horizontal, DesignTokens.Spacing.page)
                .padding(.bottom, 24)
                .readableColumn()
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private var keywordField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(DesignTokens.Colors.ink3)
            TextField("变量关键词，如 乳酸 / lactate", text: $query.keyword)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        }
        .padding(.horizontal, 14)
        .frame(height: 44)
        .glassCard(cornerRadius: 22, interactive: true)
    }

    private var illustrativeBanner: some View {
        HStack(alignment: .top, spacing: 8) {
            DisclaimerTag(text: "示意")
            Text("目录 v0 尚无变量级字段：以下按专科与数据类型匹配，关键词只用于排序，不代表库内一定含该变量。")
                .font(.caption)
                .foregroundStyle(DesignTokens.Colors.ink2)
        }
        .padding(12)
        .glassCard(cornerRadius: DesignTokens.Radius.cardSmall, stroke: Color.white.opacity(0.4))
    }

    private var pickers: some View {
        VStack(alignment: .leading, spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(Specialty.all, id: \.self) { s in
                        Button { query.specialty = query.specialty == s ? nil : s } label: {
                            Chip(text: loc(s), selected: query.specialty == s)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(DataType.selectable) { t in
                        Button {
                            if query.dataTypes.contains(t) { query.dataTypes.remove(t) } else { query.dataTypes.insert(t) }
                        } label: {
                            Chip(text: loc(t.titleKey), selected: query.dataTypes.contains(t))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var quickFilter: some View {
        Picker(selection: $query.quick) {
            ForEach(RadarQuery.QuickFilter.allCases) { q in Text(loc(q.titleKey)).tag(q) }
        } label: { Text("快捷筛选") }
        .pickerStyle(.segmented)
    }

    private func fitTag(_ h: RadarHit) -> some View {
        VStack(alignment: .trailing, spacing: 2) {
            if let f = h.fit {
                Text(loc(f.titleKey)).font(.caption.weight(.bold))
                Text("匹配").font(.caption2).foregroundStyle(DesignTokens.Colors.ink3)
            }
            if h.keywordMatched { Image(systemName: "text.magnifyingglass").font(.caption2) }
        }
    }

    /// 雷达图：同心圆 = 准入 1–5 级（内易外难），扇区 = 11 个星系。
    private func radarPlot(_ hits: [RadarHit]) -> some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let c = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            let R = size / 2 - 8
            ZStack {
                Canvas { ctx, _ in
                    for i in 1...5 {
                        let r = R * (0.18 + 0.16 * CGFloat(i - 1)) + 6
                        ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                                   with: .color(DesignTokens.Colors.tier(AccessTier(rawValue: i)).opacity(0.35)), lineWidth: 0.8)
                    }
                    for g in 0..<11 {
                        let a = Double(g) / 11 * 2 * .pi
                        var p = Path(); p.move(to: c)
                        p.addLine(to: CGPoint(x: c.x + R * CGFloat(cos(a)), y: c.y + R * CGFloat(sin(a))))
                        ctx.stroke(p, with: .color(DesignTokens.Colors.galaxy(g + 1).opacity(0.25)), lineWidth: 0.6)
                    }
                }
                if !reduceMotion {
                    AngularGradient(colors: [.clear, Color(red: 0.27, green: 0.83, blue: 1).opacity(0.35)],
                                    center: .center, startAngle: .degrees(0), endAngle: .degrees(60))
                        .clipShape(Circle())
                        .frame(width: R * 2, height: R * 2)
                        .rotationEffect(.degrees(sweep ? 360 : 0))
                        .position(c)
                        .onAppear {
                            withAnimation(.linear(duration: 4).repeatForever(autoreverses: false)) { sweep = true }
                        }
                        .allowsHitTesting(false)
                }
                ForEach(Array(hits.prefix(14))) { h in
                    let p = CGPoint(x: c.x + R * CGFloat(h.radius * cos(h.angle)), y: c.y + R * CGFloat(h.radius * sin(h.angle)))
                    Button { model.open(.dataset(h.dataset.id), in: .radar) } label: {
                        VStack(spacing: 2) {
                            Circle()
                                .fill(DesignTokens.Colors.galaxy(h.dataset.galaxyNo))
                                .frame(width: 10, height: 10)
                                .overlay(Circle().stroke(DesignTokens.Colors.ring(h.dataset.ring), lineWidth: 1.5).padding(-3))
                            Text(verbatim: h.dataset.nameEn).font(.system(size: 9, weight: .semibold)).lineLimit(1).fixedSize()
                        }
                    }
                    .buttonStyle(.plain)
                    .position(p)
                    .accessibilityLabel(Text(verbatim: h.dataset.nameEn))
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .glassCard(cornerRadius: DesignTokens.Radius.card)
    }
}
