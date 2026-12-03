// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.
//
// 页签 1：星图。搜索 → 星系切换 → 3D 旋臂星系（点击星球飞入）→ 馆长推荐卡。

import SwiftUI

struct HomeView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.locale) private var locale
    @Environment(\.horizontalSizeClass) private var hSize
    @AppStorage("dc.prefer2D") private var prefer2D = false

    @State private var query = ""
    @State private var flyRequest: String?
    @State private var showList = false
    @State private var listFilter = DatasetFilter()
    @State private var listTitle: LocalizedStringKey = "数据库"

    private var galaxy: GalaxyInfo? { model.catalog.galaxies.first { $0.no == model.selectedGalaxy } }

    var body: some View {
        ZStack(alignment: .top) {
            DeepSpaceBackground(tint: DesignTokens.Colors.galaxy(model.selectedGalaxy))
            VStack(spacing: 10) {
                header
                searchField
                if query.isEmpty {
                    quickChips
                    galaxyHeader
                    CosmosContainer(galaxyNo: model.selectedGalaxy,
                                    datasets: model.datasetsInSelectedGalaxy,
                                    flyRequest: $flyRequest,
                                    prefer2D: prefer2D) { id in
                        model.open(.dataset(id), in: .cosmos)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.card, style: .continuous))
                    GalaxySwitcher(selected: model.selectedGalaxy, galaxies: model.catalog.galaxies) {
                        model.selectGalaxy($0)
                    }
                    if let pick = CuratorPick.pick(in: model.datasetsInSelectedGalaxy) {
                        CuratorCard(dataset: pick) { model.open(.dataset(pick.id), in: .cosmos) }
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
        .sheet(isPresented: $showList) {
            DatasetListSheet(title: listTitle, filter: listFilter) { id in
                showList = false
                model.open(.dataset(id), in: .cosmos)
            }
            .presentationDetents([.medium, .large])
            .presentationBackground(.ultraThinMaterial)
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 10) {
            Image("CuratorCapybara")
                .resizable().scaledToFill()
                .frame(width: 40, height: 40)
                .clipShape(Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                Text("OiOi 数据星图").font(.subheadline.weight(.bold))
                Text(verbatim: "DATA COSMOS").font(.caption2.weight(.semibold)).kerning(1.5)
                    .foregroundStyle(DesignTokens.Colors.ink3)
            }
            Spacer()
            Button { prefer2D.toggle() } label: {
                Image(systemName: prefer2D ? "cube.transparent" : "square.grid.3x3.topleft.filled")
                    .frame(width: 40, height: 40)
            }
            .glassButton()
            .dynamicTypeSize(...DesignTokens.TypeCap.controls)
            .accessibilityLabel(prefer2D ? Text("切换到 3D 星图") : Text("切换到 2D 星图"))
            Button { model.open(.about, in: .cosmos) } label: {
                Image(systemName: "info.circle").frame(width: 40, height: 40)
            }
            .glassButton()
            .dynamicTypeSize(...DesignTokens.TypeCap.controls)
            .accessibilityLabel(Text("关于与隐私"))
        }
        .padding(.top, 6)
    }

    private var searchField: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("星图").font(DesignTokens.Typography.hero)
            Text("\(model.catalog.datasets.count) 个医学数据库 · \(model.catalog.galaxies.count) 个星系 · 核验于 \(model.catalog.verifiedAt ?? "—")")
                .font(.caption)
                .foregroundStyle(DesignTokens.Colors.ink2)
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
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// 全目录快捷筛选（点开为列表）
    private var quickChips: some View {
        let all = model.catalog.datasets
        let open = all.filter { $0.accessTier == .openDownload }.count
        let cn = all.filter { $0.ring == .green }.count
        let llm = all.filter { $0.llmCloudUse == .allowed }.count
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                quickChip(Text("直接下载 \(open)"), title: "直接下载", color: DesignTokens.Colors.tier(.openDownload)) { f in f.maxTier = .openDownload }
                quickChip(Text("中国可申请 \(cn)"), title: "中国可申请", color: DesignTokens.Colors.ring(.green)) { f in f.rings = [.green] }
                quickChip(Text("大模型可以 \(llm)"), title: "大模型可以", color: DesignTokens.Colors.llm(.allowed)) { f in f.llmUse = [.allowed] }
                quickChip(Text("本星系列表"), title: LocalizedStringKey(galaxy?.nameZh ?? "数据库"), color: DesignTokens.Colors.galaxy(model.selectedGalaxy)) { f in
                    f.galaxies = [model.selectedGalaxy]
                }
            }
        }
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

    @ViewBuilder
    private var galaxyHeader: some View {
        if let g = galaxy {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("星系 \(g.no) / 11")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(DesignTokens.Colors.galaxy(g.no))
                    Text(loc(g.nameZh)).font(DesignTokens.Typography.title)
                    Text("\(g.count) 个库 · 光环颜色 = 中国可及性")
                        .font(.caption)
                        .foregroundStyle(DesignTokens.Colors.ink3)
                }
                Spacer()
                RingLegend()
            }
        }
    }
}

struct RingLegend: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("中国可及性").font(.caption2.weight(.semibold)).foregroundStyle(DesignTokens.Colors.ink3)
            ForEach(RingLevel.allCases) { r in RingBadge(ring: r) }
        }
        .padding(8)
        .glassCard(cornerRadius: 14)
        .scaleEffect(0.9, anchor: .topTrailing)
    }
}

/// 11 个星系的编号圆钮。
struct GalaxySwitcher: View {
    let selected: Int
    let galaxies: [GalaxyInfo]
    var onSelect: (Int) -> Void

    var body: some View {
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
                    }
                }
                .padding(6)
                .glassCard(cornerRadius: 26)
            }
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
            HStack(spacing: 12) {
                Image("CuratorCapybara")
                    .resizable().scaledToFit()
                    .frame(width: 64, height: 64)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text("馆长推荐 · 本星系准入最低")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(DesignTokens.Colors.ink3)
                    Text(verbatim: dataset.nameEn).font(.headline)
                    Text(verbatim: dataset.summaryZh ?? dataset.nameZh)
                        .font(.caption)
                        .foregroundStyle(DesignTokens.Colors.ink2)
                        .lineLimit(2)
                    HStack(spacing: 6) {
                        TierBadge(tier: dataset.accessTier)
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
