// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.
//
// 含金量宝石：正五边形“切面”，五个三角切面的亮度 = 该维分数（0–5），nil 显示为暗灰虚线切面。
// 进场时切面依次点亮（减少动效时直接显示终态）。

import SwiftUI

struct GemView: View {
    let facets: GemFacets
    var tint: Color = DesignTokens.Colors.galaxy(1)
    var showLabels = true

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var revealed = 0

    private let order = GemFacets.Facet.allCases

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            let radius = size * (showLabels ? 0.32 : 0.46)
            ZStack {
                Canvas { ctx, _ in
                    let pts = vertices(center: center, radius: radius)
                    for (i, f) in order.enumerated() {
                        let a = pts[i], b = pts[(i + 1) % 5]
                        var tri = Path()
                        tri.move(to: center); tri.addLine(to: a); tri.addLine(to: b); tri.closeSubpath()
                        let shown = i < revealed
                        if let v = facets.value(f), shown {
                            let t = Double(v) / 5
                            ctx.fill(tri, with: .linearGradient(
                                Gradient(colors: [tint.opacity(0.25 + 0.65 * t), .white.opacity(0.15 + 0.6 * t)]),
                                startPoint: center, endPoint: CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)))
                        } else {
                            ctx.fill(tri, with: .color(.white.opacity(0.05)))
                            ctx.stroke(tri, with: .color(.white.opacity(0.25)), style: StrokeStyle(lineWidth: 0.8, dash: [3, 3]))
                        }
                        ctx.stroke(tri, with: .color(.white.opacity(0.45)), lineWidth: 0.8)
                    }
                    // 镜面高光
                    var hl = Path()
                    hl.move(to: pts[0]); hl.addLine(to: center); hl.addLine(to: pts[4]); hl.closeSubpath()
                    ctx.fill(hl, with: .color(.white.opacity(0.08)))
                }
                if showLabels {
                    ForEach(Array(order.enumerated()), id: \.offset) { i, f in
                        let p = labelPoint(i, center: center, radius: radius * 1.42)
                        VStack(spacing: 0) {
                            Text(facets.value(f).map { "\($0)" } ?? "–")
                                .font(.callout.weight(.bold).monospacedDigit())
                            Text(loc(f.titleKey)).font(.caption2).foregroundStyle(DesignTokens.Colors.ink2)
                        }
                        .opacity(i < revealed ? 1 : 0.25)
                        .position(p)
                    }
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .task { await reveal() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("含金量宝石"))
        .accessibilityValue(Text(accessibilitySummary))
    }

    private var accessibilitySummary: String {
        order.map { f in
            let name = locString(f.titleKey)
            return "\(name) \(facets.value(f).map(String.init) ?? "–")"
        }.joined(separator: "，")
    }

    @MainActor
    private func reveal() async {
        guard revealed == 0 else { return }
        if reduceMotion { revealed = 5; return }
        for i in 1...5 {
            try? await Task.sleep(for: .milliseconds(120))
            withAnimation(DesignTokens.Motion.spring) { revealed = i }
        }
    }

    private func vertices(center: CGPoint, radius: CGFloat) -> [CGPoint] {
        (0..<5).map { i in
            let a = -CGFloat.pi / 2 + CGFloat(i) * 2 * .pi / 5
            return CGPoint(x: center.x + radius * cos(a), y: center.y + radius * sin(a))
        }
    }

    private func labelPoint(_ i: Int, center: CGPoint, radius: CGFloat) -> CGPoint {
        // 标签放在每个切面外侧中点方向
        let a = -CGFloat.pi / 2 + (CGFloat(i) + 0.5) * 2 * .pi / 5
        return CGPoint(x: center.x + radius * cos(a), y: center.y + radius * sin(a))
    }
}
