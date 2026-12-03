// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.
//
// 品牌头像徽章：OiOi 水豚宇航员放在圆形玻璃徽章里。
// 资源 CapybaraAvatar 是方形透明画布（1x/2x/3x），人物四周已留约 6% 透明边；
// 视图只用 scaledToFit、再留内边距，绝不 clip 人物（裁切只作用于背景圆），
// 所以头盔、耳朵、脚都完整显示。人物外接矩形的角落离圆心 < 0.43×边长，始终落在圆内。

import SwiftUI

struct CapybaraBadge: View {
    /// 徽章外径（pt）。
    var size: CGFloat = 44
    /// 徽章底色的淡淡色调（默认品牌紫）。
    var tint: Color = DesignTokens.Colors.accent

    var body: some View {
        Image("CapybaraAvatar")
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(width: size * 0.8, height: size * 0.8)
            .frame(width: size, height: size)
            .background { BadgeBackdrop(tint: tint) }
            .accessibilityHidden(true)
    }
}

private struct BadgeBackdrop: View {
    var tint: Color

    var body: some View {
        if #available(iOS 26.0, *) {
            Circle()
                .fill(tint.opacity(0.10))
                .glassEffect(.regular.tint(tint.opacity(0.14)), in: Circle())
                .overlay(Circle().strokeBorder(Color.white.opacity(0.16), lineWidth: 0.75))
        } else {
            Circle()
                .fill(.ultraThinMaterial)
                .overlay(Circle().fill(tint.opacity(0.12)))
                .overlay(
                    Circle().strokeBorder(
                        LinearGradient(colors: [.white.opacity(0.34), .white.opacity(0.06)],
                                       startPoint: .top, endPoint: .bottom),
                        lineWidth: 1)
                )
        }
    }
}
