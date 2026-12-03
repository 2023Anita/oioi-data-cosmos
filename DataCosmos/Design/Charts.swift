// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.

import SwiftUI

/// 准入五级阶梯：5 在上、1 在下，当前级发光。
struct TierLadder: View {
    let current: AccessTier?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var glow = false

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            ForEach(AccessTier.allCases.reversed()) { t in
                let isCurrent = t == current
                let c = DesignTokens.Colors.tier(t)
                HStack(spacing: 8) {
                    Text("\(t.rawValue)")
                        .font(.caption2.weight(.heavy))
                        .foregroundStyle(Color(red: 0.02, green: 0.04, blue: 0.12))
                        .frame(width: 18, height: 18)
                        .background(c.opacity(isCurrent ? 1 : 0.45), in: Circle())
                    Text(loc(t.titleKey))
                        .font(.caption.weight(isCurrent ? .bold : .regular))
                        .foregroundStyle(isCurrent ? Color.white : DesignTokens.Colors.ink3)
                    Spacer(minLength: 0)
                    if isCurrent {
                        Text("当前").font(.caption2.weight(.bold)).foregroundStyle(c)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                // 阶梯：越高级越往右缩进
                .padding(.leading, CGFloat(t.rawValue - 1) * 6)
                .background {
                    if isCurrent {
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(c.opacity(0.18))
                            .shadow(color: c.opacity(glow ? 0.9 : 0.4), radius: glow ? 10 : 4)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(isCurrent ? .isSelected : [])
            }
        }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) { glow = true }
        }
    }
}

/// 专科雷达：本库列出的专科（最多 8 个轴），半径 = 匹配度 高3/中2/低1。
struct SpecialtyRadarChart: View {
    let specialties: [SpecialtyFit]
    var tint: Color = DesignTokens.Colors.galaxy(1)

    private var axes: [SpecialtyFit] {
        Array(specialties.sorted { $0.fit.weight > $1.fit.weight }.prefix(8))
    }

    var body: some View {
        GeometryReader { geo in
            let n = max(axes.count, 3)
            let c = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            let r = min(geo.size.width, geo.size.height) * 0.33
            ZStack {
                Canvas { ctx, _ in
                    for level in 1...3 {
                        ctx.stroke(polygon(n: n, center: c, radius: r * CGFloat(level) / 3) { _ in 1 },
                                   with: .color(.white.opacity(0.14)), lineWidth: 0.8)
                    }
                    for i in 0..<n {
                        var p = Path(); p.move(to: c); p.addLine(to: point(i, n: n, center: c, radius: r))
                        ctx.stroke(p, with: .color(.white.opacity(0.1)), lineWidth: 0.6)
                    }
                    let shape = polygon(n: n, center: c, radius: r) { i in
                        i < axes.count ? CGFloat(axes[i].fit.weight) / 3 : 0
                    }
                    ctx.fill(shape, with: .color(tint.opacity(0.35)))
                    ctx.stroke(shape, with: .color(tint), lineWidth: 1.5)
                }
                ForEach(Array(axes.enumerated()), id: \.offset) { i, s in
                    Text(loc(s.name))
                        .font(.caption2)
                        .foregroundStyle(DesignTokens.Colors.ink2)
                        .fixedSize()
                        .position(point(i, n: n, center: c, radius: r + 22))
                }
            }
        }
        .aspectRatio(1.15, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("专科雷达"))
        .accessibilityValue(Text(axes.map { "\(locString($0.name)) \(locString($0.fit.titleKey))" }.joined(separator: "，")))
    }

    private func point(_ i: Int, n: Int, center: CGPoint, radius: CGFloat) -> CGPoint {
        let a = -CGFloat.pi / 2 + CGFloat(i) * 2 * .pi / CGFloat(n)
        return CGPoint(x: center.x + radius * cos(a), y: center.y + radius * sin(a))
    }

    private func polygon(n: Int, center: CGPoint, radius: CGFloat, scale: (Int) -> CGFloat) -> Path {
        var p = Path()
        for i in 0..<n {
            let pt = point(i, n: n, center: center, radius: radius * scale(i))
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }
}
