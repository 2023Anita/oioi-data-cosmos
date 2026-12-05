// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.
//
// 页签 1：星图。搜索 → 星系切换 → 3D 旋臂星系（点击星球飞入）→ 馆长推荐卡。

import SwiftUI

enum CosmosMode: String, CaseIterable, Identifiable {
    case cosmos3D = "3d"
    case list
    var id: String { rawValue }
}

struct HomeView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.horizontalSizeClass) private var hSize
    @AppStorage("dc.cosmosMode") private var modeRaw = CosmosMode.cosmos3D.rawValue

    @State private var query = ""
    @State private var flyRequest: String?
    @State private var showList = false
    @State private var showLegend = false
    @State private var listFilter = DatasetFilter()
    @State private var listTitle: LocalizedStringKey = "数据库"

    private var mode: CosmosMode { CosmosMode(rawValue: modeRaw) ?? .cosmos3D }
    private var galaxy: GalaxyInfo? { model.catalog.galaxies.first { $0.no == model.selectedGalaxy } }

    var body: some View {
        ZStack(alignment: .top) {
            DeepSpaceBackground(tint: DesignTokens.Colors.galaxy(model.selectedGalaxy))
            VStack(spacing: 10) {
                header
                searchField
                if query.isEmpty {
                    quickChips
                    switch mode {
                    case .cosmos3D:
                        CosmosContainer(galaxy: galaxy,
                                        datasets: model.datasetsInSelectedGalaxy,
                                        flyRequest: $flyRequest) { id in
                            model.open(.dataset(id), in: .cosmos)
                        }
                        .frame(maxWidth: .infinity, minHeight: 260, maxHeight: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.card, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: DesignTokens.Radius.card, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.08), lineWidth: 1))
                        GalaxySwitcher(selected: model.selectedGalaxy, galaxies: model.catalog.galaxies) {
                            model.selectGalaxy($0)
                        }
                        if let pick = CuratorPick.pick(in: model.datasetsInSelectedGalaxy) {
                            CuratorCard(dataset: pick) { model.open(.dataset(pick.id), in: .cosmos) }
                        }
                    case .list:
                        GalaxySwitcher(selected: model.selectedGalaxy, galaxies: model.catalog.galaxies) {
                            model.selectGalaxy($0)
                        }
                        CosmosListView(galaxies: model.catalog.galaxies, selectedGalaxy: model.selectedGalaxy) { id in
                            model.open(.dataset(id), in: .cosmos)
                        }
                    }
                } else {
                    SearchResultsList(query: query) { id in
                        model.open(.dataset(id), in: .cosmos)
                    }
                }
            }
            .padding(.horizontal, DesignTokens.Spacing.page)
            .padding(.bottom, 8)
            .frame(maxWidth: hSize == .regular ? 980 : .infinity)
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear(perform: applyQALaunchArguments)
        .sheet(isPresented: $showList) {
            DatasetListSheet(title: listTitle, filter: listFilter) { id in
                showList = false
                model.open(.dataset(id), in: .cosmos)
            }
            .presentationDetents([.medium, .large])
            .presentationBackground(.ultraThinMaterial)
        }
        .sheet(isPresented: $showLegend) {
            LegendSheet {
                showLegend = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { model.open(.about, in: .cosmos) }
            }
            .presentationDetents([.large])
            .presentationBackground(.ultraThinMaterial)
        }
    }

    /// 仅供截图核对（启动参数 -dc.qa.legend YES / -dc.qa.select <库 id>）；正常使用不会设置。
    private func applyQALaunchArguments() {
        let d = UserDefaults.standard
        if d.bool(forKey: "dc.qa.legend") { showLegend = true }
        if let id = d.string(forKey: "dc.qa.select"), !id.isEmpty {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { flyRequest = id }
        }
    }

    /// 顶栏：标题完整显示优先；放不下时“图例”按钮先收成图标，再不行标题才缩小。
    private var header: some View {
        ViewThatFits(in: .horizontal) {
            headerRow(titleFixed: true, legendText: true)
            headerRow(titleFixed: true, legendText: false)
            headerRow(titleFixed: false, legendText: false)
        }
        .padding(.top, 6)
    }

    private func headerRow(titleFixed: Bool, legendText: Bool) -> some View {
        HStack(alignment: .center, spacing: 8) {
            // 品牌头像：完整显示（不裁切），圆形玻璃徽章；左缘与下方搜索框同一页边距。
            CapybaraBadge(size: 44)
            VStack(alignment: .leading, spacing: 0) {
                Text("OiOi 数据星图").font(.subheadline.weight(.bold)).lineLimit(1).minimumScaleFactor(0.75)
                Text(verbatim: "DATA COSMOS").font(.caption2.weight(.semibold)).kerning(1.2)
                    .foregroundStyle(DesignTokens.Colors.ink3)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .fixedSize(horizontal: titleFixed, vertical: false)
            Spacer(minLength: 4)
            ModeToggle(mode: Binding(get: { mode }, set: { m in withAnimation(DesignTokens.Motion.spring) { modeRaw = m.rawValue } }))
                .layoutPriority(1)
            NewsBellButton()
                .layoutPriority(1)
            legendButton(text: legendText)
                .layoutPriority(1)
        }
    }

    /// “图例”按钮（图例与关于）：带文字或只显示图标。
    private func legendButton(text: Bool) -> some View {
        Button { showLegend = true } label: {
            Group {
                if text {
                    Label("图例", systemImage: "info.circle")
                        .font(DesignTokens.Typography.buttonSmall)
                        .lineLimit(1)
                        .fixedSize()
                        .padding(.horizontal, 12)
                        .frame(height: 36)
                } else {
                    Image(systemName: "info.circle")
                        .font(.body.weight(.semibold))
                        .frame(width: 36, height: 36)
                }
            }
            .glassCard(cornerRadius: 18, interactive: true)
        }
        .buttonStyle(.plain)
        .dynamicTypeSize(...DesignTokens.TypeCap.controls)
        .accessibilityLabel(Text("图例与关于"))
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(DesignTokens.Colors.ink3)
            TextField("搜索库名、变量、专科…", text: $query)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
            if !query.isEmpty {
                Button { query = "" } label: { Image(systemName: "xmark.circle.fill") }
                    .buttonStyle(.plain)
                    .foregroundStyle(DesignTokens.Colors.ink3)
                    .accessibilityLabel(Text("清除搜索"))
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 44)
        .glassCard(cornerRadius: 22, interactive: true)
    }

    /// 全目录快捷筛选（点开为列表）
    private var quickChips: some View {
        let all = model.catalog.datasets
        let open = all.filter { $0.accessTier == .openDownload }.count
        let cn = all.filter { $0.ring == .green }.count
        let llm = all.filter { $0.llmCloudUse == .allowed }.count
        let freeCount = all.filter { $0.feeTier.isFreeForAcademic }.count
        let paidCount = all.filter { $0.feeTier == .paid || $0.feeTier == .conditional }.count
        let mineCount = all.filter(DatasetFilter.isUsableForMe).count
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                quickChip(Text("我能用 \(mineCount)"), title: "我能用", color: DesignTokens.Colors.fee(.free)) { f in f.usableForMe = true }
                quickChip(Text("学术免费 \(freeCount)"), title: "学术免费", color: DesignTokens.Colors.fee(.academicFreeCommercialPaid)) { f in f.feeTiers = [.free, .freeCloudCosts, .academicFreeCommercialPaid] }
                quickChip(Text("收费 \(paidCount)"), title: "收费", color: DesignTokens.Colors.fee(.paid)) { f in f.feeTiers = [.paid, .conditional] }
                quickChip(Text("直接下载 \(open)"), title: "直接下载", color: DesignTokens.Colors.tier(.openDownload)) { f in f.maxTier = .openDownload }
                quickChip(Text("中国可申请 \(cn)"), title: "中国可申请", color: DesignTokens.Colors.ring(.green)) { f in f.rings = [.green] }
                quickChip(Text("大模型可以 \(llm)"), title: "大模型可以", color: DesignTokens.Colors.llm(.allowed)) { f in f.llmUse = [.allowed] }
            }
        }
        .scrollClipDisabled()
    }

    private func quickChip(_ label: Text, title: LocalizedStringKey, color: Color,
                           configure: @escaping (inout DatasetFilter) -> Void) -> some View {
        Button {
            var f = DatasetFilter()
            configure(&f)
            listFilter = f
            listTitle = title
            showList = true
        } label: {
            HStack(spacing: 6) {
                Circle().fill(color).frame(width: 8, height: 8)
                label.font(.footnote.weight(.medium)).lineLimit(1)
            }
            .padding(.horizontal, 12)
            .frame(height: DesignTokens.Control.smallHeight - 2)
            .glassCard(cornerRadius: 16, interactive: true)
        }
        .buttonStyle(.plain)
        .dynamicTypeSize(...DesignTokens.TypeCap.controls)
    }
}

/// 视图切换：「3D / 列表」带文字的分段胶囊。
struct ModeToggle: View {
    @Binding var mode: CosmosMode
    @Namespace private var ns

    var body: some View {
        HStack(spacing: 2) {
            segment(.cosmos3D, icon: "cube.transparent") { Text(verbatim: "3D") }
            segment(.list, icon: "list.bullet") { Text("列表") }
        }
        .padding(3)
        .glassCard(cornerRadius: 20)
        .dynamicTypeSize(...DesignTokens.TypeCap.controls)
        .sensoryFeedback(.selection, trigger: mode)
    }

    private func segment(_ m: CosmosMode, icon: String, @ViewBuilder title: () -> Text) -> some View {
        let on = mode == m
        return Button { mode = m } label: {
            HStack(spacing: 4) {
                Image(systemName: icon).imageScale(.small)
                title()
            }
            .font(DesignTokens.Typography.buttonSmall)
            .lineLimit(1)
            .fixedSize()
            .foregroundStyle(on ? Color(red: 0.02, green: 0.04, blue: 0.12) : DesignTokens.Colors.ink2)
            .padding(.horizontal, 10)
            .frame(height: 30)
            .background {
                if on { Capsule().fill(Color.white.opacity(0.92)).matchedGeometryEffect(id: "seg", in: ns) }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// 图例与关于：光环 / 准入 / 大模型许可的含义、操作说明、语言、目录信息、关于与隐私入口。
struct LegendSheet: View {
    var onAbout: () -> Void
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.section) {
                    Card {
                        SectionTitle(title: "光环颜色 = 中国可及性", systemImage: "circle.circle")
                        FlowLayout(spacing: 10) {
                            ForEach(RingLevel.allCases) { r in RingBadge(ring: r) }
                        }
                    }
                    Card {
                        SectionTitle(title: "准入等级", systemImage: "stairs")
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(AccessTier.allCases) { t in TierBadge(tier: t) }
                        }
                    }
                    Card {
                        SectionTitle(title: "费用", systemImage: "dollarsign.circle")
                        FlowLayout(spacing: 8) {
                            ForEach(FeeTier.allCases) { f in FeeBadge(tier: f) }
                        }
                        Text("按官方费用页归类；金额和条件以详情页原文为准")
                            .font(.caption2).foregroundStyle(DesignTokens.Colors.ink3)
                        Text("「我能用」= 个人可申请 + 中国可申请 + 学术免费 + 大模型可以")
                            .font(.caption2).foregroundStyle(DesignTokens.Colors.ink3)
                    }
                    Card {
                        SectionTitle(title: "云端大模型", systemImage: "exclamationmark.shield")
                        FlowLayout(spacing: 8) {
                            ForEach(UseLevel.allCases) { u in LLMBadge(use: u, showPrefix: false) }
                        }
                        Text("仅依据官方条款；不确定时请用本地部署模型")
                            .font(.caption2).foregroundStyle(DesignTokens.Colors.ink3)
                    }
                    Card {
                        SectionTitle(title: "星图怎么看", systemImage: "sparkles")
                        legendLine("arrow.triangle.2.circlepath", "拖动旋转 · 双指缩放 · 轻点星球")
                        legendLine("circle.dashed", "星球越大，数据规模越大")
                        legendLine("scope", "越靠近星系中心，越容易申请")
                        legendLine("textformat.size", "默认只显示最重要的几个名称，轻点星球显示名称")
                    }
                    Card {
                        SectionTitle(title: "语言", systemImage: "globe")
                        LanguagePicker()
                    }
                    Card {
                        SectionTitle(title: "数据", systemImage: "books.vertical")
                        Text("\(model.catalog.datasets.count) 个医学数据库 · \(model.catalog.galaxies.count) 个星系 · 核验于 \(model.catalog.verifiedAt ?? "—")")
                            .font(.caption)
                            .foregroundStyle(DesignTokens.Colors.ink2)
                        Button(action: onAbout) {
                            Label("关于与隐私", systemImage: "hand.raised")
                        }
                        .actionButton(compact: true)
                    }
                }
                .padding(DesignTokens.Spacing.page)
                .readableColumn()
            }
            .navigationTitle(Text("图例与关于"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("完成") { dismiss() } }
            }
        }
    }

    private func legendLine(_ icon: String, _ text: LocalizedStringKey) -> some View {
        Label { Text(text).font(.footnote) } icon: { Image(systemName: icon).foregroundStyle(DesignTokens.Colors.focus) }
            .foregroundStyle(DesignTokens.Colors.ink2)
    }
}

/// 11 个星系的编号圆钮。
struct GalaxySwitcher: View {
    let selected: Int
    let galaxies: [GalaxyInfo]
    var onSelect: (Int) -> Void

    var body: some View {
        ScrollViewReader { proxy in
        ScrollView(.horizontal, showsIndicators: false) {
            GlassGroup(spacing: 6) {
                HStack(spacing: 6) {
                    ForEach(galaxies) { g in
                        let c = DesignTokens.Colors.galaxy(g.no)
                        Button { onSelect(g.no) } label: {
                            Text(verbatim: "\(g.no)")
                                .font(.callout.weight(.bold).monospacedDigit())
                                .foregroundStyle(g.no == selected ? Color.black : c)
                                .frame(width: 36, height: 36)
                                .background(g.no == selected ? c : c.opacity(0.14), in: Circle())
                                .overlay(Circle().strokeBorder(c.opacity(0.7), lineWidth: g.no == selected ? 0 : 1))
                        }
                        .buttonStyle(.plain)
                        .dynamicTypeSize(...DesignTokens.TypeCap.controls)
                        .accessibilityLabel(Text(loc(g.nameZh)))
                        .accessibilityValue(Text("\(g.count) 个库"))
                        .accessibilityAddTraits(g.no == selected ? .isSelected : [])
                        .id(g.no)
                    }
                }
                .padding(6)
                .glassCard(cornerRadius: 26)
            }
        }
        // 当前星系始终滚到可见处（之前选到 11 时，左侧会被截断成半个圆钮）
        .onAppear { proxy.scrollTo(selected, anchor: .center) }
        .onChange(of: selected) { _, no in withAnimation { proxy.scrollTo(no, anchor: .center) } }
        }
        .sensoryFeedback(.selection, trigger: selected)
    }
}

struct CuratorCard: View {
    let dataset: Dataset
    var action: () -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                CapybaraBadge(size: 52)
                VStack(alignment: .leading, spacing: 4) {
                    Text("馆长推荐 · 本星系准入最低")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(DesignTokens.Colors.ink3)
                        .lineLimit(1)
                    Text(verbatim: dataset.nameEn)
                        .font(.subheadline.weight(.bold))
                        .lineLimit(1)
                    if locale.prefersChinese, let s = dataset.summaryZh {
                        Text(verbatim: s)
                            .font(.caption)
                            .foregroundStyle(DesignTokens.Colors.ink2)
                            .lineLimit(1)
                    }
                    FlowLayout(spacing: 6) {
                        TierBadge(tier: dataset.accessTier)
                        FeeBadge(tier: dataset.feeTier)
                        LLMBadge(use: dataset.llmCloudUse)
                        RingBadge(ring: dataset.ring)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").foregroundStyle(DesignTokens.Colors.ink3)
            }
            .padding(12)
            .glassCard(interactive: true)
        }
        .buttonStyle(.plain)
    }
}

/// 搜索结果（全目录）。
struct SearchResultsList: View {
    let query: String
    var onOpen: (String) -> Void
    @Environment(AppModel.self) private var model

    var body: some View {
        var f = DatasetFilter()
        f.query = query
        let hits = f.apply(to: model.catalog.datasets)
        return ScrollView {
            LazyVStack(spacing: 8) {
                if hits.isEmpty {
                    ContentUnavailableView.search(text: query)
                }
                ForEach(hits) { d in
                    Button { onOpen(d.id) } label: { DatasetRow(dataset: d).glassCard(cornerRadius: 20) }
                        .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 4)
        }
        .scrollDismissesKeyboard(.immediately)
    }
}

/// 列表（无障碍 / 快捷筛选结果）。
struct DatasetListSheet: View {
    let title: LocalizedStringKey
    let filter: DatasetFilter
    var onOpen: (String) -> Void
    @Environment(AppModel.self) private var model

    var body: some View {
        let hits = filter.apply(to: model.catalog.datasets)
        NavigationStack {
            List(hits) { d in
                Button { onOpen(d.id) } label: { DatasetRow(dataset: d) }
                    .listRowBackground(Color.clear)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Text("\(hits.count) 个库").font(.caption).foregroundStyle(DesignTokens.Colors.ink3)
                }
            }
        }
    }
}
