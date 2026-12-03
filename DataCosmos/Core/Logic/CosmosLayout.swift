// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.
//
// 与渲染引擎无关的星系布局：对数螺旋旋臂上的星球位置、背景星点。纯函数、可复现（固定种子），
// SceneKit 渲染层与静态降级星图共用同一份布局；将来迁移 RealityKit 时只换渲染层。

import Foundation

public struct PlanetSpec: Identifiable, Sendable, Equatable {
    public let id: String
    public var position: SIMD3<Float>
    public let radius: Float
    public let material: PlanetMaterial
    public let ring: RingLevel
    public let tier: AccessTier?
    /// 0…1，用于着色器相位，避免同类星球同步闪烁
    public let phase: Float
}

public struct StarPoint: Sendable, Equatable {
    public let position: SIMD3<Float>
    public let brightness: Float
    /// 0 = 白，1 = 星系主色
    public let tint: Float
}

/// SplitMix64：跨平台确定性随机数。
public struct SeededRandom: RandomNumberGenerator, Sendable {
    private var state: UInt64
    public init(seed: UInt64) { state = seed }
    public mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
    public mutating func unit() -> Float { Float(next() >> 40) / Float(1 << 24) }
    public mutating func gaussian() -> Float {
        let u1 = max(unit(), 1e-6), u2 = unit()
        return (-2 * log(u1)).squareRoot() * cos(2 * .pi * u2)
    }
}

public enum CosmosLayout {
    public static let innerRadius: Float = 1.7
    public static let outerRadius: Float = 7.4
    /// 星球最小间距（b7 放大：星球更大、更疏，减少拥挤）
    public static let minSeparation: Float = 1.05
    public static let armCount = 2
    /// 对数螺旋 r = a·e^(bθ) 的 b；越小旋臂越紧
    public static let pitch: Float = 0.32

    static func armAngle(radius r: Float, arm: Int) -> Float {
        let base = Float(arm) * (2 * .pi / Float(armCount))
        return base + log(r / innerRadius) / pitch
    }

    /// 星球排序：准入越容易越靠近核心（视觉上“先看到最好拿的库”）。
    public static func planets(for datasets: [Dataset], galaxyNo: Int) -> [PlanetSpec] {
        // 布局半径按库数自适应：库多的星系（如 43 个）旋臂更长，避免挤成一团
        let spread = max(1, min(1.35, (Float(datasets.count) / 30).squareRoot()))
        let sorted = datasets.sorted {
            let ta = $0.accessTier?.rawValue ?? 6, tb = $1.accessTier?.rawValue ?? 6
            return ta != tb ? ta < tb : $0.id < $1.id
        }
        let n = max(sorted.count, 1)
        var specs: [PlanetSpec] = []
        for (i, d) in sorted.enumerated() {
            var rng = SeededRandom(seed: StableHash.fnv1a(d.id) ^ UInt64(galaxyNo))
            let arm = i % armCount
            let t = (Float(i) + 0.5) / Float(n)
            let r = innerRadius + (outerRadius * spread - innerRadius) * t
            let theta = armAngle(radius: r, arm: arm) + (rng.unit() - 0.5) * 0.35
            let y = (rng.unit() - 0.5) * 0.6
            let scale = Float(d.gem.scale ?? 2)
            specs.append(PlanetSpec(id: d.id,
                                    position: SIMD3(r * cos(theta), y, r * sin(theta)),
                                    radius: 0.24 + 0.06 * min(max(scale, 0), 5),
                                    material: d.material,
                                    ring: d.ring,
                                    tier: d.accessTier,
                                    phase: rng.unit()))
        }
        relax(&specs)
        return specs
    }

    /// 简单斥力松弛，保证星球之间不重叠（只在水平面推开）。
    static func relax(_ specs: inout [PlanetSpec], iterations: Int = 80) {
        guard specs.count > 1 else { return }
        for _ in 0..<iterations {
            var moved = false
            for i in 0..<specs.count {
                for j in (i + 1)..<specs.count {
                    var d = specs[j].position - specs[i].position
                    d.y = 0
                    let dist = (d.x * d.x + d.z * d.z).squareRoot()
                    let need = minSeparation + specs[i].radius + specs[j].radius - 0.32
                    if dist < need {
                        let dir: SIMD3<Float> = dist > 1e-4 ? d / dist : SIMD3(1, 0, 0)
                        let push = (need - dist) / 2
                        specs[i].position -= dir * push
                        specs[j].position += dir * push
                        moved = true
                    }
                }
            }
            if !moved { break }
        }
    }

    /// 背景星点：核球 + 两条旋臂 + 盘面散点。
    public static func stars(galaxyNo: Int, count: Int = 2600) -> [StarPoint] {
        var rng = SeededRandom(seed: 0xDA7A_C05E ^ UInt64(galaxyNo) &* 2654435761)
        var out: [StarPoint] = []
        out.reserveCapacity(count)
        for k in 0..<count {
            let roll = rng.unit()
            let p: SIMD3<Float>
            let tint: Float
            if roll < 0.18 { // 核球
                let r = abs(rng.gaussian()) * 0.9
                let a = rng.unit() * 2 * .pi
                p = SIMD3(r * cos(a), rng.gaussian() * 0.25, r * sin(a))
                tint = 0.25
            } else if roll < 0.82 { // 旋臂
                let arm = k % armCount
                let r = innerRadius * 0.6 + rng.unit() * (outerRadius * 1.15 - innerRadius * 0.6)
                let a = armAngle(radius: max(r, 0.4), arm: arm) + rng.gaussian() * 0.22
                let spread = rng.gaussian() * 0.28 * (0.5 + r / outerRadius)
                p = SIMD3(r * cos(a) + spread, rng.gaussian() * 0.12, r * sin(a) + spread)
                tint = 0.55 + rng.unit() * 0.45
            } else { // 盘面
                let r = rng.unit() * outerRadius * 1.4
                let a = rng.unit() * 2 * .pi
                p = SIMD3(r * cos(a), rng.gaussian() * 0.35, r * sin(a))
                tint = rng.unit() * 0.4
            }
            out.append(StarPoint(position: p, brightness: 0.25 + rng.unit() * 0.75, tint: tint))
        }
        return out
    }
}
