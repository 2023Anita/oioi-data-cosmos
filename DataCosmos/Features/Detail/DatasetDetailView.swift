// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.
//
// 数据库档案页：宝石五切面、准入五级阶梯、中国可及性、云端大模型许可、专科雷达、选题、联用配方、外部验证、
// 每条事实的来源链接与核验日期。所有文字值都是目录原文；派生值（光环、宝石）标注规则版本。

import SwiftUI

struct DatasetDetailView: View {
    let dataset: Dataset
    @Environment(AppModel.self) private var model
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.horizontalSizeClass) private var hSize

    private var tint: Color { DesignTokens.Colors.galaxy(dataset.galaxyNo) }
    private var galaxyName: String { model.catalog.galaxies.first { $0.no == dataset.galaxyNo }?.nameZh ?? dataset.galaxyName }

    var body: some View {
        ZStack {
            DeepSpaceBackground(tint: tint)
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.section) {
                    hero
                    statTiles
                    pair(first: { gemCard }, second: { accessCard })
                    pair(first: { chinaCard }, second: { llmCard })
                    specialtyAndTopics
                    linkageCard
                    resourcesCard
                    factsCard
                }
                .padding(.horizontal, DesignTokens.Spacing.page)
                .padding(.bottom, 16)
                .readableColumn()
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button { model.toggleFavorite(dataset.id) } label: {
                    Image(systemName: model.isFavorite(dataset.id) ? "star.fill" : "star")
                }
                .accessibilityLabel(model.isFavorite(dataset.id) ? Text("取消收藏") : Text("收藏"))
                .sensoryFeedback(.success, trigger: model.isFavorite(dataset.id))
                if let url = dataset.homepageURL {
                    ShareLink(item: url, subject: Text(verbatim: dataset.nameEn)) {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .accessibilityLabel(Text("分享官网链接"))
                }
            }
        }
        .safeAreaInset(edge: .bottom) { bottomBar }
    }

    // MARK: - 布局辅助：iPad 并排、iPhone / 大字号上下排

    @ViewBuilder
    private func pair<A: View, B: View>(@ViewBuilder first a: () -> A, @ViewBuilder second b: () -> B) -> some View {
        // iPhone（紧凑宽度）上下排：并排时每列只有约 165pt，中文长段落会被挤成细长条
        if typeSize.isAccessibilitySize || hSize != .regular {
            VStack(spacing: DesignTokens.Spacing.section) { a(); b() }
        } else {
            HStack(alignment: .top, spacing: 10) { a(); b() }
        }
    }

    // MARK: - 头部

    private var hero: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Text("星系 \(dataset.galaxyNo)")
                Text(verbatim: "·")
                Text(loc(galaxyName))
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(tint)
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: dataset.nameEn)
                        .font(.system(size: 38, weight: .heavy))
                        .minimumScaleFactor(0.5)
                        .lineLimit(2)
                    Text(verbatim: dataset.nameZh)
                        .font(.subheadline)
                        .foregroundStyle(DesignTokens.Colors.ink2)
                }
                Spacer(minLength: 8)
                PlanetDot(galaxyNo: dataset.galaxyNo, ring: dataset.ring, size: 64)
            }
            FlowChips(items: [dataset.latestVersion.map { "v\($0)" }, dataset.timeSpan,
                              dataset.lastUpdate.map { "\(locString("更新")) \($0)" }, dataset.populationRegion]
                .compactMap { $0 })
            if let s = dataset.summaryZh {
                Text(verbatim: s).font(DesignTokens.Typography.reading).lineSpacing(2).foregroundStyle(DesignTokens.Colors.ink2)
            }
            OriginalChineseNote()
            FlowLayout(spacing: 6) {
                TierBadge(tier: dataset.accessTier)
                FeeBadge(tier: dataset.feeTier)
                LLMBadge(use: dataset.llmCloudUse)
                RingBadge(ring: dataset.ring)
                if dataset.isStale { StaleBadge(year: dataset.derived?.lastUpdateYear) }
            }
        }
        .padding(.top, 8)
    }

    private var statTiles: some View {
        HStack(spacing: 8) {
            StatTile(value: dataset.sampleSize, caption: "样本量")
            StatTile(value: dataset.dataVolume, caption: "数据体量")
            StatTile(value: dataset.feeText(languageCode: locale.language.languageCode?.identifier), caption: "费用")
        }
    }

    // MARK: - 宝石 / 准入

    private var gemCard: some View {
        Card {
            HStack {
                SectionTitle(title: "含金量宝石", systemImage: "diamond")
                DisclaimerTag(text: "v0 规则估算")
            }
            GemView(facets: dataset.gem, tint: tint)
                .frame(maxWidth: 220)
                .frame(maxWidth: .infinity)
            impactNote
                .font(.caption2)
                .foregroundStyle(DesignTokens.Colors.ink3)
        }
    }

    @ViewBuilder
    private var impactNote: some View {
        if let imp = dataset.impact, dataset.gem.usesCitationData {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text("学术影响 · OpenAlex")
                    Text(loc(imp.methodTitleKey))
                }
                if let n = imp.citedByCount {
                    Text("被引 \(n)")
                } else if let n = imp.worksCountFulltext {
                    Text("全文提及 \(n) 篇")
                }
                if let mc = imp.matchConfidence {
                    HStack(spacing: 4) { Text("匹配"); Text(loc(mc.titleKey)) }
                }
                if let doi = imp.doi, let u = URL(string: doi) {
                    Link(destination: u) { Text(verbatim: imp.title ?? doi).lineLimit(2).underline() }
                }
                if let a = imp.asOf { Text("核验 \(a)") }
            }
        } else {
            Text("学术影响 = 被列为外部验证次数 + 代码资源（代理指标）")
        }
    }

    private var accessCard: some View {
        Card {
            SectionTitle(title: "准入阶梯", systemImage: "stairs")
            TierLadder(current: dataset.accessTier)
            VStack(alignment: .leading, spacing: 3) {
                if let a = dataset.approvalTime {
                    LabeledLine(label: "审批周期", value: a)
                }
                if let e = dataset.individualEligible {
                    LabeledLine(label: "个人可申请", value: locString(e ? "是" : "否"))
                }
            }
        }
    }

    // MARK: - 中国可及性 / 大模型

    private var chinaCard: some View {
        Card(stroke: dataset.ring == .red ? DesignTokens.Colors.ring(.red) : nil) {
            SectionTitle(title: "中国可及性", systemImage: "globe.asia.australia")
            RingBadge(ring: dataset.ring)
            if let n = dataset.chinaAccess?.noteZh {
                Text(verbatim: n).font(.caption).foregroundStyle(DesignTokens.Colors.ink2)
            }
            if let n = dataset.chinaAccessNoteZh, n != dataset.chinaAccess?.noteZh {
                Text(verbatim: n).font(.caption).foregroundStyle(DesignTokens.Colors.ink3).lineLimit(6)
            }
            if dataset.chinaAccess == nil && dataset.chinaAccessNoteZh == nil {
                Text("目录未标注；以官方条款为准").font(.caption).foregroundStyle(DesignTokens.Colors.ink3)
            }
            Text(ringBasisText).font(.caption2).foregroundStyle(DesignTokens.Colors.ink3)
            ProvenanceFooter(provenance: dataset.provenance(for: .chinaAccess))
        }
    }

    private var ringBasisText: LocalizedStringKey {
        switch dataset.ringBasis {
        case "overlay": return "判定依据：结构化核验"
        case "none": return "判定依据：无"
        default: return "判定依据：目录备注关键词（v0 规则）"
        }
    }

    private var llmCard: some View {
        let red = dataset.llmCloudUse == .prohibited || dataset.llmCloudUse == .restricted
        return Card(stroke: red ? DesignTokens.Colors.redLine : nil) {
            SectionTitle(title: "云端大模型红线", systemImage: "exclamationmark.shield")
            LLMBadge(use: dataset.llmCloudUse)
            if let n = dataset.llmNoteZh {
                Text(verbatim: n).font(.caption).foregroundStyle(DesignTokens.Colors.ink2).lineLimit(10)
            }
            Text("仅依据官方条款；不确定时请用本地部署模型").font(.caption2).foregroundStyle(DesignTokens.Colors.ink3)
            ProvenanceFooter(provenance: dataset.provenance(for: .llmCloudUse))
        }
    }

    // MARK: - 专科 / 选题

    private var specialtyAndTopics: some View {
        Card {
            SectionTitle(title: "专科雷达", systemImage: "scope")
            SpecialtyRadarChart(specialties: dataset.specialties, tint: tint)
                .frame(maxWidth: 320)
                .frame(maxWidth: .infinity)
            if !dataset.exampleTopicsZh.isEmpty {
                SectionTitle(title: "可直接做的选题", systemImage: "lightbulb")
                ForEach(Array(dataset.exampleTopicsZh.enumerated()), id: \.offset) { i, t in
                    HStack(alignment: .top, spacing: 8) {
                        Text(verbatim: "\(i + 1)")
                            .font(.caption.weight(.bold))
                            .frame(width: 20, height: 20)
                            .background(tint.opacity(0.3), in: Circle())
                        Text(verbatim: t).font(.callout)
                    }
                }
            }
        }
    }

    // MARK: - 联用 / 外部验证

    private var linkageCard: some View {
        let ev = model.catalog.externalValidation(for: dataset)
        return Card {
            SectionTitle(title: "联用配方", systemImage: "link")
            Text(verbatim: dataset.linkageZh ?? "—").font(.callout).foregroundStyle(DesignTokens.Colors.ink2)
            if !ev.inCatalog.isEmpty || !ev.outside.isEmpty {
                SectionTitle(title: "外部验证", systemImage: "checkmark.seal")
                FlowLayout(spacing: 6) {
                    ForEach(ev.inCatalog) { d in
                        Button { model.open(.dataset(d.id)) } label: {
                            Chip(text: LocalizedStringKey(d.nameEn), dot: DesignTokens.Colors.galaxy(d.galaxyNo))
                        }
                        .buttonStyle(.plain)
                    }
                    ForEach(ev.outside, id: \.self) { id in
                        Chip(text: LocalizedStringKey(id), color: DesignTokens.Colors.ink3)
                    }
                }
            }
        }
    }

    private var resourcesCard: some View {
        Card {
            SectionTitle(title: "代码与引用", systemImage: "chevron.left.forwardslash.chevron.right")
            ForEach(dataset.codeResources, id: \.self) { s in
                if let u = URL(string: s) {
                    Link(destination: u) {
                        Label { Text(verbatim: s.replacingOccurrences(of: "https://", with: "")).lineLimit(1) }
                            icon: { Image(systemName: "chevron.left.forwardslash.chevron.right") }
                            .font(.caption)
                    }
                }
            }
            if let c = dataset.citationZh {
                LabeledLine(label: "引用要求", value: c)
            }
            if let e = dataset.ethicsNoteZh {
                LabeledLine(label: "伦理与合规", value: e)
            }
        }
    }

    // MARK: - 事实与来源

    private var factsCard: some View {
        Card {
            HStack {
                SectionTitle(title: "事实与来源", systemImage: "checklist")
                Text(loc(dataset.confidence.titleKey)).font(.caption2.weight(.bold)).foregroundStyle(DesignTokens.Colors.ink3)
            }
            if let r = dataset.recheck {
                VStack(alignment: .leading, spacing: 3) {
                    Label("低置信条目已复核", systemImage: "checkmark.seal").font(.caption.weight(.bold))
                    if let reason = r.reasonZh {
                        Text(verbatim: reason).font(.caption).foregroundStyle(DesignTokens.Colors.ink2)
                    }
                    if !r.unresolvedZh.isEmpty {
                        Text("仍待核实").font(.caption2.weight(.semibold)).foregroundStyle(DesignTokens.Colors.ink3)
                        ForEach(r.unresolvedZh, id: \.self) { u in
                            Text(verbatim: "· \(u)").font(.caption2).foregroundStyle(DesignTokens.Colors.ink3)
                        }
                    }
                }
                .padding(10)
                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            ForEach(dataset.facts) { f in
                VStack(alignment: .leading, spacing: 3) {
                    Text(loc(f.field.titleKey)).font(.caption.weight(.semibold)).foregroundStyle(DesignTokens.Colors.ink3)
                    if f.valueIsLocalizationKey {
                        Text(loc(f.value)).font(.callout)
                    } else if f.field == .accessTier, let t = dataset.accessTier {
                        TierBadge(tier: t)
                    } else {
                        Text(verbatim: f.value).font(.callout).textSelection(.enabled)
                    }
                    ProvenanceFooter(provenance: f.provenance)
                }
                .padding(.vertical, 4)
                Divider().overlay(DesignTokens.Colors.hairline)
            }
            SectionTitle(title: "官方来源", systemImage: "books.vertical",
                         trailing: dataset.verifiedAt.map { LocalizedStringKey("核验 \($0)") })
            ForEach(dataset.sources, id: \.self) { s in
                if let u = URL(string: s) {
                    Link(destination: u) {
                        Text(verbatim: s).font(.caption).lineLimit(2).multilineTextAlignment(.leading)
                    }
                }
            }
            Text("目录 v0 只有库级来源：每条事实标注“库级来源”，意为以上官方页面共同支撑，非逐字段对应。")
                .font(.caption2)
                .foregroundStyle(DesignTokens.Colors.ink3)
        }
    }

    // MARK: - 底栏

    private var bottomBar: some View {
        ActionBar {
            Button {
                if model.compare.contains(dataset.id) { model.removeFromCompare(dataset.id) }
                else { model.addToCompare(dataset.id) }
            } label: {
                Label {
                    model.compare.contains(dataset.id) ? Text("已在对比台") : Text("加入对比")
                } icon: {
                    Image(systemName: model.compare.contains(dataset.id) ? "checkmark" : "plus")
                }
            }
            .actionButton()
            Button { model.openGuide(dataset.id) } label: {
                Label("开始注册指南", systemImage: "arrow.right")
            }
            .actionButton(prominent: true)
            .layoutPriority(1)
            if let u = dataset.homepageURL {
                Link(destination: u) { Image(systemName: "globe") }
                    .actionButton()
                    .frame(width: DesignTokens.Control.height)
                    .accessibilityLabel(Text("打开官网"))
            }
        }
    }
}

// MARK: - 小组件

struct StatTile: View {
    let value: String?
    let caption: LocalizedStringKey
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: value ?? "—")
                .font(.subheadline.weight(.bold))
                .lineLimit(3)
                .minimumScaleFactor(0.7)
            Text(caption).font(.caption2).foregroundStyle(DesignTokens.Colors.ink3)
        }
        .padding(10)
        .frame(maxWidth: .infinity, minHeight: 72, alignment: .topLeading)
        .glassCard(cornerRadius: DesignTokens.Radius.cardSmall)
        .accessibilityElement(children: .combine)
    }
}

struct LabeledLine: View {
    let label: LocalizedStringKey
    let value: String
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.caption2.weight(.semibold)).foregroundStyle(DesignTokens.Colors.ink3)
            Text(verbatim: value).font(.caption).foregroundStyle(DesignTokens.Colors.ink2)
        }
        .accessibilityElement(children: .combine)
    }
}

/// 原文值小标签（不本地化）。
struct FlowChips: View {
    let items: [String]
    var body: some View {
        FlowLayout(spacing: 6) {
            ForEach(items, id: \.self) { s in
                Text(verbatim: s)
                    .font(.caption)
                    .lineLimit(1)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3)
                    .frame(minHeight: 24)
                    .background(Color.white.opacity(0.08), in: Capsule())
                    .dynamicTypeSize(...DesignTokens.TypeCap.controls)
            }
        }
    }
}

/// 自动换行布局。子视图按理想宽度排，超过一行宽度的子视图收窄到整行宽（不会溢出、不会被裁成“…”）。
struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    private func size(of v: LayoutSubview, maxW: CGFloat) -> CGSize {
        let ideal = v.sizeThatFits(.unspecified)
        guard ideal.width > maxW, maxW.isFinite else { return ideal }
        return v.sizeThatFits(ProposedViewSize(width: maxW, height: nil))
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxW = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0, widest: CGFloat = 0
        for v in subviews {
            let s = size(of: v, maxW: maxW)
            if x > 0 && x + s.width > maxW { y += rowH + spacing; x = 0; rowH = 0 }
            x += s.width + spacing
            rowH = max(rowH, s.height)
            widest = max(widest, x - spacing)
        }
        return CGSize(width: proposal.width ?? widest, height: y + rowH)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowH: CGFloat = 0
        for v in subviews {
            let s = size(of: v, maxW: bounds.width)
            if x > bounds.minX && x + s.width > bounds.maxX { y += rowH + spacing; x = bounds.minX; rowH = 0 }
            v.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(s))
            x += s.width + spacing
            rowH = max(rowH, s.height)
        }
    }
}
