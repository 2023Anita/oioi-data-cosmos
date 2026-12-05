// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.

import SwiftUI

/// 星系名：目录里的中文名本身就是 String Catalog 键（en/ja 已翻译）。
struct GalaxyName: View {
    let no: Int
    let nameZh: String
    var showNumber = true
    var body: some View {
        HStack(spacing: 4) {
            if showNumber { Text(verbatim: "\(no)").monospacedDigit() }
            Text(loc(nameZh))
        }
    }
}

/// 小星球（列表用）：星系主色 + 中国可及性光环。
struct PlanetDot: View {
    let galaxyNo: Int
    let ring: RingLevel
    var size: CGFloat = 34

    var body: some View {
        let c = DesignTokens.Colors.galaxy(galaxyNo)
        ZStack {
            Circle()
                .fill(RadialGradient(colors: [.white.opacity(0.95), c, c.opacity(0.35)],
                                     center: .init(x: 0.35, y: 0.3), startRadius: 0, endRadius: size * 0.6))
                .frame(width: size, height: size)
            Ellipse()
                .stroke(DesignTokens.Colors.ring(ring), lineWidth: 1.8)
                .frame(width: size * 1.55, height: size * 0.5)
                .rotationEffect(.degrees(-18))
                .shadow(color: DesignTokens.Colors.ring(ring).opacity(0.7), radius: 3)
        }
        .frame(width: size * 1.6, height: size * 1.1)
        .accessibilityHidden(true)
    }
}

struct DatasetRow: View {
    let dataset: Dataset
    var trailing: AnyView? = nil
    @Environment(\.locale) private var locale

    var body: some View {
        HStack(spacing: 12) {
            PlanetDot(galaxyNo: dataset.galaxyNo, ring: dataset.ring)
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: dataset.nameEn)
                    .font(.headline)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(verbatim: locale.prefersChinese ? dataset.nameZh : (dataset.sampleSize ?? dataset.nameZh))
                    .font(.caption)
                    .foregroundStyle(DesignTokens.Colors.ink3)
                    .lineLimit(1)
                FlowLayout(spacing: 6) {
                    TierBadge(tier: dataset.accessTier)
                    FeeBadge(tier: dataset.feeTier)
                    LLMBadge(use: dataset.llmCloudUse, showPrefix: false)
                    if dataset.isStale { StaleBadge(year: dataset.derived?.lastUpdateYear) }
                }
            }
            Spacer(minLength: 4)
            if let trailing { trailing }
        }
        .padding(12)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

/// 来源链接 + 核验日期。字段级来源与库级来源用不同文案，避免暗示“这条事实来自这条链接”。
struct ProvenanceFooter: View {
    let provenance: Provenance
    var compact = true

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 4) {
                Image(systemName: provenance.isFieldLevel ? "link" : "books.vertical")
                Text(provenance.isFieldLevel ? "字段来源" : "库级来源")
                if let v = provenance.verifiedAt {
                    Text("核验 \(v)")
                }
            }
            .font(.caption2)
            .foregroundStyle(DesignTokens.Colors.ink3)
            if provenance.isFieldLevel || !compact {
                ForEach(provenance.sources, id: \.self) { s in
                    if let u = URL(string: s) {
                        Link(destination: u) {
                            Text(verbatim: u.host() ?? s).font(.caption2).underline()
                        }
                    }
                }
            }
        }
    }
}

/// 外部链接按钮（交给系统浏览器；App 本身不发网络请求）。
struct ExternalLinkButton: View {
    let title: LocalizedStringKey
    let url: URL
    var prominent = false

    var body: some View {
        Link(destination: url) {
            Label(title, systemImage: "arrow.up.right.square")
        }
        .actionButton(prominent: prominent)
    }
}

/// 卡片容器
struct Card<Content: View>: View {
    var stroke: Color? = nil
    var tint: Color? = nil
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) { content() }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassCard(tint: tint, stroke: stroke)
    }
}

/// 英 / 日界面下标注：库的描述、步骤等目录正文目前只有中文原文（不机翻，避免引入事实偏差）。
struct OriginalChineseNote: View {
    @Environment(\.locale) private var locale

    var body: some View {
        if !locale.prefersChinese {
            Label { Text("原文为中文") } icon: { Image(systemName: "character.bubble") }
                .font(.caption2.weight(.semibold))
                .foregroundStyle(DesignTokens.Colors.ink3)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Color.white.opacity(0.07), in: Capsule())
                .dynamicTypeSize(...DesignTokens.TypeCap.controls)
        }
    }
}
