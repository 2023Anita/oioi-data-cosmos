// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.
//
// 徽章组件（对应 work/v1build/ui.js）：准入等级、大模型许可、中国可及性光环、通用小标签。

import SwiftUI

/// 运行时键 → 本地化文本（键来自 Core 枚举，已手工写入 Localizable.xcstrings）。
func loc(_ key: String) -> LocalizedStringKey { LocalizedStringKey(key) }

/// 运行时键 → 本地化 String（用于无障碍朗读、分享文本等）。
func locString(_ key: String) -> String { NSLocalizedString(key, bundle: L10n.bundle, comment: "") }

struct TierBadge: View {
    let tier: AccessTier?
    var compact = false

    var body: some View {
        let c = DesignTokens.Colors.tier(tier)
        HStack(spacing: 5) {
            Text(tier.map { "\($0.rawValue)" } ?? "?")
                .font(.caption2.weight(.heavy))
                .foregroundStyle(Color(red: 0.02, green: 0.04, blue: 0.12))
                .frame(width: 16, height: 16)
                .background(c, in: Circle())
            if !compact {
                Text(loc(tier?.titleKey ?? "准入未知"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(c)
            }
        }
        .padding(.leading, 3)
        .padding(.trailing, compact ? 3 : 9)
        .padding(.vertical, 2)
        .frame(minHeight: 22)
        .background(c.opacity(0.16), in: Capsule())
        .fixedSize()
        .dynamicTypeSize(...DesignTokens.TypeCap.controls)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("准入等级"))
        .accessibilityValue(Text(loc(tier?.titleKey ?? "准入未知")))
    }
}

struct LLMBadge: View {
    let use: UseLevel
    var showPrefix = true

    var body: some View {
        let c = DesignTokens.Colors.llm(use)
        HStack(spacing: 4) {
            Text(use.glyph).font(.caption.weight(.heavy))
            if showPrefix { Text("大模型") .font(.caption.weight(.semibold)) }
            Text(loc(use.llmTitleKey)).font(.caption.weight(.semibold))
        }
        .foregroundStyle(c)
        .lineLimit(1)
        .padding(.horizontal, 8)
        .padding(.vertical, 2)
        .frame(minHeight: 22)
        .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(c.opacity(0.8), lineWidth: 1))
        .fixedSize()
        .dynamicTypeSize(...DesignTokens.TypeCap.controls)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("云端大模型"))
        .accessibilityValue(Text(loc(use.llmTitleKey)))
    }
}

struct FeeBadge: View {
    let tier: FeeTier
    var compact = false

    var body: some View {
        let c = DesignTokens.Colors.fee(tier)
        HStack(spacing: 4) {
            Text(verbatim: tier.glyph).font(.caption.weight(.heavy))
            if !compact { Text(loc(tier.titleKey)).font(.caption.weight(.semibold)) }
        }
        .foregroundStyle(c)
        .lineLimit(1)
        .padding(.horizontal, 8)
        .padding(.vertical, 2)
        .frame(minHeight: 22)
        .background(c.opacity(0.14), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
        .fixedSize()
        .dynamicTypeSize(...DesignTokens.TypeCap.controls)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("费用"))
        .accessibilityValue(Text(loc(tier.titleKey)))
    }
}

/// “3 年以上未更新”提示（最近更新 ≤ 2022）。
struct StaleBadge: View {
    let year: Int?
    var body: some View {
        let c = Color(red: 0.6, green: 0.64, blue: 0.78)
        HStack(spacing: 4) {
            Image(systemName: "clock.badge.exclamationmark").imageScale(.small)
            Text("3 年以上未更新").font(.caption.weight(.semibold))
        }
        .foregroundStyle(c)
        .lineLimit(1)
        .padding(.horizontal, 8)
        .padding(.vertical, 2)
        .frame(minHeight: 22)
        .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(c.opacity(0.6), style: StrokeStyle(lineWidth: 1, dash: [3, 2])))
        .fixedSize()
        .dynamicTypeSize(...DesignTokens.TypeCap.controls)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("3 年以上未更新"))
    }
}

struct RingBadge: View {
    let ring: RingLevel
    var showText = true

    var body: some View {
        let c = DesignTokens.Colors.ring(ring)
        HStack(spacing: 5) {
            Circle()
                .strokeBorder(c, lineWidth: 2.5)
                .frame(width: 13, height: 13)
                .shadow(color: c.opacity(0.8), radius: 4)
            if showText {
                Text(loc(ring.titleKey)).font(.caption.weight(.semibold)).foregroundStyle(c).lineLimit(1)
            }
        }
        .dynamicTypeSize(...DesignTokens.TypeCap.controls)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("中国可及性"))
        .accessibilityValue(Text(loc(ring.titleKey)))
    }
}

struct Chip: View {
    let text: LocalizedStringKey
    var color: Color = DesignTokens.Colors.ink2
    var selected = false
    var dot: Color? = nil

    var body: some View {
        HStack(spacing: 6) {
            if let dot { Circle().fill(dot).frame(width: 8, height: 8) }
            Text(text).font(.footnote.weight(.medium)).lineLimit(1)
        }
        .foregroundStyle(selected ? Color.white : color)
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
        .frame(minHeight: 30)
        .background(selected ? Color.white.opacity(0.18) : Color.white.opacity(0.06), in: Capsule())
        .overlay(Capsule().strokeBorder(Color.white.opacity(selected ? 0.35 : 0.1), lineWidth: 1))
        .dynamicTypeSize(...DesignTokens.TypeCap.controls)
    }
}

/// “示意 / 规则估算”标注。
struct DisclaimerTag: View {
    let text: LocalizedStringKey
    var body: some View {
        Text(text)
            .font(.caption2.weight(.bold))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .foregroundStyle(Color(red: 0.02, green: 0.04, blue: 0.12))
            .background(Color.white.opacity(0.85), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
            .fixedSize()
            .dynamicTypeSize(...DesignTokens.TypeCap.controls)
    }
}

struct SectionTitle: View {
    let title: LocalizedStringKey
    var systemImage: String? = nil
    var trailing: LocalizedStringKey? = nil

    var body: some View {
        HStack(spacing: 6) {
            if let systemImage { Image(systemName: systemImage).imageScale(.small) }
            Text(title).font(DesignTokens.Typography.section)
            Spacer(minLength: 4)
            if let trailing {
                Text(trailing).font(.caption2).foregroundStyle(DesignTokens.Colors.ink3)
            }
        }
        .foregroundStyle(DesignTokens.Colors.ink)
        .accessibilityAddTraits(.isHeader)
    }
}
