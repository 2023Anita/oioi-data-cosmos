// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.
//
// 色板的“数值真相”（与 UI 框架无关，可单元测试）。SwiftUI/SceneKit 颜色由 DesignTokens 从这里生成。
//
// 规则：红/黄/绿语义只留给“准入阶梯”和“中国可及性光环”；11 个星系主色全部落在青—蓝—紫—品红—珍珠区间。
// 验收指标（CIEDE2000，脚本 app/tools/palette_check.py）：
//   每个星系主色与任一语义色 ΔE00 ≥ 15（v1 视觉稿最差 6.9：1 号珊瑚 vs 红）
//   星系之间两两 ΔE00 ≥ 10.5（与 v1 视觉稿保留的 5 薰衣草 / 7 紫 这对相同）

import Foundation

public struct RGBHex: Hashable, Sendable, CustomStringConvertible {
    public let value: UInt32
    public init(_ value: UInt32) { self.value = value }
    public var r: Double { Double((value >> 16) & 0xFF) / 255 }
    public var g: Double { Double((value >> 8) & 0xFF) / 255 }
    public var b: Double { Double(value & 0xFF) / 255 }
    public var description: String { String(format: "#%06X", value) }
}

public enum Palette {
    public struct GalaxyColor: Sendable {
        public let no: Int
        public let hex: RGBHex
        /// 色名（String Catalog 键）
        public let nameKey: String
        /// v1 视觉稿原色（便于对照）
        public let v1Hex: RGBHex
    }

    /// v2 星系主色（2026-12-03 定稿草案）
    public static let galaxies: [GalaxyColor] = [
        GalaxyColor(no: 1, hex: RGBHex(0x3D63FF), nameKey: "钴蓝", v1Hex: RGBHex(0xFF6B6B)),
        GalaxyColor(no: 2, hex: RGBHex(0xFFB3E1), nameKey: "樱粉", v1Hex: RGBHex(0xFFB547)),
        GalaxyColor(no: 3, hex: RGBHex(0xFF5FB4), nameKey: "玫红", v1Hex: RGBHex(0xFF5FB4)),
        GalaxyColor(no: 4, hex: RGBHex(0x45D4FF), nameKey: "青", v1Hex: RGBHex(0x45D4FF)),
        GalaxyColor(no: 5, hex: RGBHex(0x8F7CFF), nameKey: "薰衣草", v1Hex: RGBHex(0x8F7CFF)),
        GalaxyColor(no: 6, hex: RGBHex(0x1FA0F0), nameKey: "天青", v1Hex: RGBHex(0x7FE07A)),
        GalaxyColor(no: 7, hex: RGBHex(0xC266FF), nameKey: "紫", v1Hex: RGBHex(0xC266FF)),
        GalaxyColor(no: 8, hex: RGBHex(0x8AFBFF), nameKey: "极光青", v1Hex: RGBHex(0x2EE6C8)),
        GalaxyColor(no: 9, hex: RGBHex(0xE2B8FF), nameKey: "丁香", v1Hex: RGBHex(0xA9BCFF)),
        GalaxyColor(no: 10, hex: RGBHex(0xFF7AF0), nameKey: "霓虹品红", v1Hex: RGBHex(0xF3D36B)),
        GalaxyColor(no: 11, hex: RGBHex(0xD7E3F4), nameKey: "珍珠银", v1Hex: RGBHex(0xD7E3F4)),
    ]

    public static func galaxy(_ no: Int) -> RGBHex {
        galaxies.first { $0.no == no }?.hex ?? RGBHex(0xD7E3F4)
    }

    // 语义色（与 v1 视觉稿 common.css 一致）
    public static func tier(_ t: AccessTier?) -> RGBHex {
        switch t {
        case .openDownload?: return RGBHex(0x34D399)
        case .registration?: return RGBHex(0xA3E635)
        case .training?: return RGBHex(0xFACC15)
        case .institutional?: return RGBHex(0xFB923C)
        case .paidOrCommittee?: return RGBHex(0xF43F5E)
        case nil: return RGBHex(0x9AA3C7)
        }
    }

    public static func ring(_ r: RingLevel) -> RGBHex {
        switch r {
        case .green: return RGBHex(0x34D399)
        case .yellow: return RGBHex(0xFBBF24)
        case .red: return RGBHex(0xFB4F6B)
        case .unknown: return RGBHex(0x9AA3C7)
        }
    }

    public static func fee(_ f: FeeTier) -> RGBHex {
        switch f {
        case .free: return RGBHex(0x34D399)
        case .freeCloudCosts: return RGBHex(0x7FDBFF)
        case .academicFreeCommercialPaid: return RGBHex(0xA3E635)
        case .conditional: return RGBHex(0xFBBF24)
        case .paid: return RGBHex(0xFB923C)
        case .unknown: return RGBHex(0x9AA3C7)
        }
    }

    public static func llm(_ u: UseLevel) -> RGBHex {
        switch u {
        case .allowed: return RGBHex(0x34D399)
        case .restricted: return RGBHex(0xFBBF24)
        case .prohibited: return RGBHex(0xFB4F6B)
        case .unclear: return RGBHex(0x9AA3C7)
        }
    }

    public static let semantic: [RGBHex] = [0x34D399, 0xA3E635, 0xFACC15, 0xFB923C, 0xF43F5E, 0xFBBF24, 0xFB4F6B, 0x9AA3C7].map(RGBHex.init)

    /// 对比台槽位色（只区分槽位，不表示星系；避开红黄绿）
    public static let compareSlots: [RGBHex] = [RGBHex(0x7FDBFF), RGBHex(0xB79CFF), RGBHex(0xFFC6E8)]

    // 深空背景
    public static let background0 = RGBHex(0x04061A)
    public static let background1 = RGBHex(0x0B1033)
    public static let ink = RGBHex(0xF4F6FF)

    // MARK: - CIEDE2000（供测试与工具使用）

    static func lab(_ c: RGBHex) -> (Double, Double, Double) {
        func lin(_ v: Double) -> Double { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        let r = lin(c.r), g = lin(c.g), b = lin(c.b)
        let x = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047
        let y = 0.2126 * r + 0.7152 * g + 0.0722 * b
        let z = (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883
        func f(_ t: Double) -> Double { t > 0.008856 ? pow(t, 1.0 / 3) : 7.787 * t + 16.0 / 116 }
        return (116 * f(y) - 16, 500 * (f(x) - f(y)), 200 * (f(y) - f(z)))
    }

    public static func deltaE2000(_ c1: RGBHex, _ c2: RGBHex) -> Double {
        let (l1, a1, b1) = lab(c1), (l2, a2, b2) = lab(c2)
        let rad = Double.pi / 180
        let c1ab = (a1 * a1 + b1 * b1).squareRoot(), c2ab = (a2 * a2 + b2 * b2).squareRoot()
        let cb = (c1ab + c2ab) / 2
        let g = 0.5 * (1 - (pow(cb, 7) / (pow(cb, 7) + pow(25, 7))).squareRoot())
        let a1p = (1 + g) * a1, a2p = (1 + g) * a2
        let c1p = (a1p * a1p + b1 * b1).squareRoot(), c2p = (a2p * a2p + b2 * b2).squareRoot()
        func hue(_ b: Double, _ a: Double) -> Double {
            let h = atan2(b, a) / rad
            return h < 0 ? h + 360 : h
        }
        let h1p = hue(b1, a1p), h2p = hue(b2, a2p)
        let dLp = l2 - l1, dCp = c2p - c1p
        var dh = h2p - h1p
        if c1p * c2p == 0 { dh = 0 } else if dh > 180 { dh -= 360 } else if dh < -180 { dh += 360 }
        let dHp = 2 * (c1p * c2p).squareRoot() * sin(dh / 2 * rad)
        let lbp = (l1 + l2) / 2, cbp = (c1p + c2p) / 2
        var hbp: Double
        if c1p * c2p == 0 { hbp = h1p + h2p }
        else if abs(h1p - h2p) <= 180 { hbp = (h1p + h2p) / 2 }
        else if h1p + h2p < 360 { hbp = (h1p + h2p + 360) / 2 }
        else { hbp = (h1p + h2p - 360) / 2 }
        let t = 1 - 0.17 * cos((hbp - 30) * rad) + 0.24 * cos(2 * hbp * rad)
            + 0.32 * cos((3 * hbp + 6) * rad) - 0.2 * cos((4 * hbp - 63) * rad)
        let dth = 30 * exp(-pow((hbp - 275) / 25, 2))
        let rc = 2 * (pow(cbp, 7) / (pow(cbp, 7) + pow(25, 7))).squareRoot()
        let sl = 1 + 0.015 * pow(lbp - 50, 2) / (20 + pow(lbp - 50, 2)).squareRoot()
        let sc = 1 + 0.045 * cbp
        let sh = 1 + 0.015 * cbp * t
        let rt = -sin(2 * dth * rad) * rc
        let x = dLp / sl, y = dCp / sc, z = dHp / sh
        return (x * x + y * y + z * z + rt * y * z).squareRoot()
    }
}
