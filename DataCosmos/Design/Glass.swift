// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.
//
// Liquid Glass：iOS 26 用系统 glassEffect；iOS 18–25 降级为 .ultraThinMaterial + 顶部高光描边。
// 原则（视觉稿）：内容永远在玻璃之上，3D 只在背景层。

import SwiftUI

struct GlassCardModifier: ViewModifier {
    var cornerRadius: CGFloat = DesignTokens.Radius.card
    var tint: Color? = nil
    var interactive: Bool = false
    var strokeColor: Color? = nil

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        Group {
            if #available(iOS 26.0, *) {
                content
                    .glassEffect(glass, in: shape)
            } else {
                content
                    .background(.ultraThinMaterial, in: shape)
                    .background {
                        if let tint { shape.fill(tint.opacity(0.12)) }
                    }
                    .overlay(
                        shape.strokeBorder(
                            LinearGradient(colors: [.white.opacity(0.32), .white.opacity(0.06)],
                                           startPoint: .top, endPoint: .bottom),
                            lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.45), radius: 18, y: 12)
            }
        }
        .overlay {
            if let strokeColor {
                shape.strokeBorder(strokeColor.opacity(0.85), lineWidth: 1.5)
            }
        }
    }

    @available(iOS 26.0, *)
    private var glass: Glass {
        var g = Glass.regular
        if let tint { g = g.tint(tint.opacity(0.18)) }
        if interactive { g = g.interactive() }
        return g
    }
}

extension View {
    /// 玻璃卡片。strokeColor 用于“云端大模型红线”等需要强调的卡片。
    func glassCard(cornerRadius: CGFloat = DesignTokens.Radius.card, tint: Color? = nil,
                   interactive: Bool = false, stroke: Color? = nil) -> some View {
        modifier(GlassCardModifier(cornerRadius: cornerRadius, tint: tint, interactive: interactive, strokeColor: stroke))
    }

    /// 玻璃按钮样式：iOS 26 .glass / .glassProminent，旧系统 bordered / borderedProminent。
    @ViewBuilder
    func glassButton(prominent: Bool = false, tint: Color? = nil) -> some View {
        if #available(iOS 26.0, *) {
            if prominent {
                self.buttonStyle(.glassProminent).tint(tint)
            } else {
                self.buttonStyle(.glass).tint(tint)
            }
        } else {
            if prominent {
                self.buttonStyle(.borderedProminent).tint(tint)
            } else {
                self.buttonStyle(.bordered).tint(tint ?? .white)
            }
        }
    }

    /// 页面内容的统一宽度（iPad 居中、限宽）。
    func readableColumn() -> some View {
        frame(maxWidth: DesignTokens.readableWidth).frame(maxWidth: .infinity)
    }
}

/// 一组需要互相融合的玻璃元素（iOS 26 GlassEffectContainer；旧系统直接排版）。
struct GlassGroup<Content: View>: View {
    var spacing: CGFloat = 8
    @ViewBuilder var content: () -> Content

    var body: some View {
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: spacing) { content() }
        } else {
            content()
        }
    }
}
