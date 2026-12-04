// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.
//
// 页签 2：变量雷达（示意）。目录无变量级字段：关键词按库名/简介/选题文字（含中英日同义词）筛选，
// 专科与数据类型点选后才参与筛选；界面始终显示“示意”并说明不代表库内一定含该变量。

import SwiftUI

struct RadarView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale
    @State private var query = RadarQuery()
    @State private var sweep = false
    @FocusState private var keywordFocused: Bool

    private var result: RadarResult { RadarMatcher.search(query, on: model.catalog.datasets) }

    var body: some View {
        let result = self.result
        let hits = result.hits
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
                    resultSummary(result)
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
                                                   description: Text(trimmedKeyword.isEmpty ? LocalizedStringKey("换一个专科或数据类型试试") : LocalizedStringKey("换个说法，或取消专科与类型筛选再试")))
                        }
                    }
                }
                .padding(.horizontal, DesignTokens.Spacing.page)
                .padding(.bottom, 24)
                .readableColumn()
            }
        }
        .scrollDismissesKeyboard(.immediately)
        .toolbar(.hidden, for: .navigationBar)
    }

    private var trimmedKeyword: String { query.keyword.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// 命中数 + 当前条件；类别回退时明说。
    @ViewBuilder
    private func resultSummary(_ r: RadarResult) -> some View {
        let kw = trimmedKeyword
        let n = r.total
        let terms = r.fallbackTerms.joined(separator: " / ")
        VStack(alignment: .leading, spacing: 4) {
            if kw.isEmpty {
                Text("共 \(n) 个库 · 输入关键词或点选专科、类型来缩小范围")
            } else if !r.fallbackTerms.isEmpty {
                Text("没有库的简介直接提到「\(kw)」，以下按相关类别「\(terms)」显示 \(n) 个")
            } else {
                Text("「\(kw)」命中 \(n) 个库")
            }
            if r.total > r.hits.count {
                Text("雷达与列表显示前 \(r.hits.count) 个").foregroundStyle(DesignTokens.Colors.ink3)
            }
        }
        .font(.caption)
        .foregroundStyle(DesignTokens.Colors.ink2)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var keywordField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(DesignTokens.Colors.ink3)
            TextField("变量关键词，如 病理 / 血压 / sepsis", text: $query.keyword)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .focused($keywordFocused)
                .onSubmit { keywordFocused = false }
            if !query.keyword.isEmpty {
                Button { query.keyword = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(DesignTokens.Colors.ink3)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("清除"))
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 44)
        .glassCard(cornerRadius: 22, interactive: true)
    }

    private var illustrativeBanner: some View {
        HStack(alignment: .top, spacing: 8) {
            DisclaimerTag(text: "示意")
            Text("目录尚无变量级字段：关键词按库名、简介和研究选题文字匹配（含中英日同义词），不代表库内一定含该变量。")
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

    struct RadarLabel { let id: String; let text: String; let center: CGPoint }
    static let labelMaxWidth: CGFloat = 130

    /// 估算标签尺寸，按匹配顺序贪心放置，重叠或出界的不显示；最多 5 个。
    static func labelPlacements(_ hits: [RadarHit], center c: CGPoint, radius R: CGFloat, bounds: CGRect,
                                preferChinese: Bool) -> [RadarLabel] {
        var placed: [CGRect] = []
        var out: [RadarLabel] = []
        for h in hits {
            guard out.count < 5 else { break }
            let p = CGPoint(x: c.x + R * CGFloat(h.radius * cos(h.angle)), y: c.y + R * CGFloat(h.radius * sin(h.angle)))
            let text = h.dataset.shortLabel(preferChinese: preferChinese)
            let isCJK = text.unicodeScalars.contains { $0.value >= 0x3400 }
            let w = min(labelMaxWidth, CGFloat(text.count) * (isCJK ? 11.5 : 6.6) + 14)
            let hgt: CGFloat = 18
            var rect = CGRect(x: p.x - w / 2, y: p.y - 12 - hgt, width: w, height: hgt)
            if rect.minY < bounds.minY + 4 { rect.origin.y = p.y + 12 }
            rect.origin.x = min(max(rect.minX, bounds.minX + 4), bounds.maxX - 4 - w)
            let padded = rect.insetBy(dx: -3, dy: -2)
            if placed.contains(where: { $0.intersects(padded) }) { continue }
            placed.append(padded)
            out.append(RadarLabel(id: h.dataset.id, text: text, center: CGPoint(x: rect.midX, y: rect.midY)))
        }
        return out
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
                let dots = Array(hits.prefix(14))
                let labeled = Self.labelPlacements(dots, center: c, radius: R, bounds: CGRect(origin: .zero, size: geo.size),
                                                   preferChinese: locale.prefersChinese)
                ForEach(dots) { h in
                    let p = CGPoint(x: c.x + R * CGFloat(h.radius * cos(h.angle)), y: c.y + R * CGFloat(h.radius * sin(h.angle)))
                    Button { model.open(.dataset(h.dataset.id), in: .radar) } label: {
                        Circle()
                            .fill(DesignTokens.Colors.galaxy(h.dataset.galaxyNo))
                            .frame(width: 12, height: 12)
                            .overlay(Circle().stroke(DesignTokens.Colors.ring(h.dataset.ring), lineWidth: 1.5).padding(-3))
                            .frame(width: 30, height: 30)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .position(p)
                    .accessibilityLabel(Text(verbatim: h.dataset.nameEn))
                }
                // 名称只给最匹配、且互不重叠的前几个（≥11pt，半透明底）
                ForEach(labeled, id: \.id) { l in
                    Text(verbatim: l.text)
                        .font(.caption2.weight(.semibold))
                        .lineLimit(1)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.black.opacity(0.55), in: Capsule())
                        .frame(maxWidth: Self.labelMaxWidth)
                        .position(l.center)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                        .dynamicTypeSize(...DesignTokens.TypeCap.controls)
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .glassCard(cornerRadius: DesignTokens.Radius.card)
    }
}
