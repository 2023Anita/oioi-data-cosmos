// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.
//
// 星球程序化材质（SceneKit surface shader modifier，Metal 语法）。按数据类型区分：
//   EHR 流光带 · 组学 螺旋光带 · 影像 全息切片+扫描线 · 波形 脉动（+ 几何双光环）· AI 基准 网格晶体（几何：测地球+棱线）
//   气候 流动云层 · 调查 点阵马赛克 · 文本 行文虚线
// 约定：漫反射贴一张白色小纹理以保证 _surface.diffuseTexcoord 可用；主色走自定义参数 tint（float3），相位 phase（float）。
// 注意：着色器字符串只在运行时由 SceneKit 编译，Linux 语法检查无法覆盖 —— 需在真机/模拟器上目测（见 README“无法在本地验证”）。

import Foundation

enum PlanetShaders {
    static let header = """
    #pragma arguments
    float3 tint;
    float phase;
    #pragma body
    float2 uv = _surface.diffuseTexcoord;
    float t = scn_frame.time * 0.25 + phase * 6.2831;
    float3 base = tint;
    """

    static func surface(for m: PlanetMaterial) -> String {
        header + "\n" + body(for: m)
    }

    private static func body(for m: PlanetMaterial) -> String {
        switch m {
        case .ehr:
            return """
            float band = sin(uv.y * 18.0 + sin(uv.x * 12.566 + t * 3.0) * 1.2);
            float flow = smoothstep(0.55, 1.0, band) * (0.6 + 0.4 * sin(uv.x * 40.0 - t * 12.0));
            _surface.diffuse = float4(base * (0.30 + 0.20 * band), 1.0);
            _surface.emission = float4(base * flow * 1.4, 1.0);
            """
        case .omics:
            return """
            float s1 = sin(uv.x * 18.85 + uv.y * 30.0 - t * 4.0);
            float s2 = sin(uv.x * 18.85 - uv.y * 30.0 + t * 4.0 + 3.1416);
            float helix = max(smoothstep(0.86, 1.0, s1), smoothstep(0.86, 1.0, s2));
            _surface.diffuse = float4(base * 0.32, 1.0);
            _surface.emission = float4(mix(base, float3(1.0), 0.35) * helix * 1.6, 1.0);
            """
        case .imaging:
            return """
            float slices = smoothstep(0.92, 1.0, fract(uv.y * 24.0));
            float scan = exp(-abs(uv.y - fract(t * 0.3)) * 60.0);
            _surface.diffuse = float4(base * 0.22, 1.0);
            _surface.emission = float4(base * (slices * 0.9 + scan * 2.0) + float3(0.05), 1.0);
            _surface.transparent = float4(0.15 + slices * 0.5);
            """
        case .waveform:
            return """
            float pulse = 0.5 + 0.5 * sin(t * 8.0);
            float ecg = smoothstep(0.96, 1.0, sin(uv.x * 62.83 + t * 10.0)) * smoothstep(0.35, 0.5, uv.y) * smoothstep(0.65, 0.5, uv.y);
            _surface.diffuse = float4(base * (0.28 + 0.12 * pulse), 1.0);
            _surface.emission = float4(base * (0.25 * pulse + ecg * 1.8), 1.0);
            """
        case .benchmark:
            return """
            float facet = 0.5 + 0.5 * sin(t * 2.0 + uv.x * 25.0);
            _surface.diffuse = float4(base * 0.35, 1.0);
            _surface.emission = float4(mix(base, float3(1.0), 0.25) * (0.25 + 0.35 * facet), 1.0);
            """
        case .climate:
            return """
            float2 p = uv * float2(6.0, 3.0);
            float n = sin(p.x * 2.1 + t * 1.5) * 0.5 + sin(p.y * 3.3 - t * 1.1 + p.x) * 0.35 + sin((p.x + p.y) * 5.7 + t * 2.0) * 0.15;
            float cloud = smoothstep(0.1, 0.6, n);
            _surface.diffuse = float4(mix(base * 0.3, float3(0.92, 0.95, 1.0), cloud * 0.6), 1.0);
            _surface.emission = float4(base * cloud * 0.6, 1.0);
            """
        case .survey:
            return """
            float2 g = fract(uv * float2(48.0, 24.0)) - 0.5;
            float2 cell = floor(uv * float2(48.0, 24.0));
            float lit = step(0.55, fract(sin(dot(cell, float2(12.9898, 78.233))) * 43758.5453 + t * 0.05));
            float d = smoothstep(0.28, 0.18, length(g));
            _surface.diffuse = float4(base * 0.25, 1.0);
            _surface.emission = float4(base * d * (0.3 + 0.9 * lit), 1.0);
            """
        case .text:
            return """
            float row = floor(uv.y * 20.0);
            float line = smoothstep(0.78, 0.86, fract(uv.y * 20.0)) * smoothstep(1.0, 0.92, fract(uv.y * 20.0));
            float dash = step(0.35, fract(uv.x * 60.0 + row * 0.37 - t * 0.5));
            _surface.diffuse = float4(base * 0.28, 1.0);
            _surface.emission = float4(base * line * dash * 1.5, 1.0);
            """
        }
    }
}
