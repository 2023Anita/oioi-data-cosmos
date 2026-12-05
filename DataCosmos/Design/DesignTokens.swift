// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.
//
// 设计令牌（SwiftUI）。数值来源：Core/Design/Palette.swift（色值可测）+ design/v1/README_设计说明.md。

import SwiftUI
import UIKit

extension RGBHex {
    var color: Color { Color(.sRGB, red: r, green: g, blue: b, opacity: 1) }
    var uiColor: UIColor { UIColor(red: r, green: g, blue: b, alpha: 1) }
}

enum DesignTokens {
    // MARK: 颜色
    enum Colors {
        static let bg0 = Palette.background0.color
        static let bg1 = Palette.background1.color
        static let ink = Palette.ink.color
        static let ink2 = Color(red: 232 / 255, green: 236 / 255, blue: 1).opacity(0.74)
        static let ink3 = Color(red: 220 / 255, green: 226 / 255, blue: 1).opacity(0.52)
        static let hairline = Color.white.opacity(0.12)
        static let redLine = Palette.llm(.prohibited).color
        /// 主行动按钮（品牌粉，非语义色）
        static let accent = Color(red: 1, green: 0.42, blue: 0.62)
        /// “当前/下一步”高亮（冰蓝，避开红黄绿语义）
        static let focus = Color(red: 0.55, green: 0.85, blue: 1)

        static func galaxy(_ no: Int) -> Color { Palette.galaxy(no).color }
        static func tier(_ t: AccessTier?) -> Color { Palette.tier(t).color }
        static func ring(_ r: RingLevel) -> Color { Palette.ring(r).color }
        static func llm(_ u: UseLevel) -> Color { Palette.llm(u).color }
        static func fee(_ f: FeeTier) -> Color { Palette.fee(f).color }
        static func compareSlot(_ i: Int) -> Color { Palette.compareSlots[i % Palette.compareSlots.count].color }
    }

    // MARK: 尺寸
    enum Radius {
        static let card: CGFloat = 28       // 26–32pt
        static let cardSmall: CGFloat = 18
        static let chip: CGFloat = 15
    }

    enum Spacing {
        static let page: CGFloat = 16
        static let section: CGFloat = 14
        static let inner: CGFloat = 12
    }

    /// iPad / 大屏的阅读宽度上限
    static let readableWidth: CGFloat = 720

    // MARK: 字体（系统 SF Pro + PingFang SC，随动态字体缩放）
    enum Typography {
        static let hero = Font.system(.largeTitle, design: .default).weight(.heavy)
        static let title = Font.system(.title2).weight(.bold)
        static let section = Font.system(.subheadline).weight(.semibold)
        static let body = Font.system(.callout)
        static let caption = Font.system(.caption).weight(.medium)
        static let capsLabel = Font.system(.caption2).weight(.semibold)
        static let number = Font.system(.title3, design: .rounded).weight(.bold).monospacedDigit()
        /// 主/次操作按钮（约 15pt，单行）
        static let button = Font.system(.subheadline).weight(.semibold)
        /// 小号按钮 / 工具按钮（约 13pt）
        static let buttonSmall = Font.system(.footnote).weight(.semibold)
        /// 分步、材料等阅读正文（约 15pt）
        static let reading = Font.system(.subheadline)
        /// 页面标题（档案 / 指南），比 hero 小一档
        static let pageTitle = Font.system(.title).weight(.heavy)
    }

    // MARK: 控件尺寸
    enum Control {
        /// 底部操作栏按钮高度
        static let height: CGFloat = 46
        /// 小号按钮高度（换一个库、添加…）
        static let smallHeight: CGFloat = 34
        /// 进度环直径
        static let ring: CGFloat = 50
    }

    /// 动态字体上限：仍随系统字号缩放，但超过上限不再放大，避免大字号下按钮折行、徽章溢出。
    enum TypeCap {
        /// 全 App 内容
        static let content: DynamicTypeSize = .xxLarge
        /// 阅读正文（指南分步 / 材料）
        static let reading: DynamicTypeSize = .xLarge
        /// 按钮、徽章、chip、进度环
        static let controls: DynamicTypeSize = .xLarge
    }

    // MARK: 动效
    enum Motion {
        static let spring = Animation.spring(response: 0.45, dampingFraction: 0.82)
        static let flyDuration: Double = 1.1
        /// 星系自转一周（秒）
        static let galaxySpinPeriod: Double = 90
    }
}

/// 深空背景：渐变 + 星系主色星云。只依赖 SwiftUI，减少动效时仍可用（本身静态）。
struct DeepSpaceBackground: View {
    var tint: Color = DesignTokens.Colors.galaxy(1)

    var body: some View {
        ZStack {
            LinearGradient(colors: [DesignTokens.Colors.bg1, DesignTokens.Colors.bg0],
                           startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [tint.opacity(0.28), .clear], center: .init(x: 0.25, y: 0.3),
                           startRadius: 10, endRadius: 420)
            RadialGradient(colors: [Color(red: 0.45, green: 0.3, blue: 1).opacity(0.18), .clear],
                           center: .init(x: 0.85, y: 0.75), startRadius: 10, endRadius: 380)
            StarDust()
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// 静态双层星点（Canvas，一次绘制）。
private struct StarDust: View {
    var body: some View {
        Canvas { ctx, size in
            var rng = SeededRandom(seed: 0x5EED)
            for layer in 0..<2 {
                let n = layer == 0 ? 160 : 60
                for _ in 0..<n {
                    let x = CGFloat(rng.unit()) * size.width
                    let y = CGFloat(rng.unit()) * size.height
                    let r = CGFloat(layer == 0 ? 0.6 : 1.1) * CGFloat(0.6 + rng.unit() * 0.8)
                    let a = Double(0.25 + rng.unit() * 0.6)
                    ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r * 2, height: r * 2)),
                             with: .color(.white.opacity(a)))
                }
            }
        }
    }
}
