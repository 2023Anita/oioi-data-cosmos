// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.
//
// 星图容器：默认 3D（SceneKit，120Hz），系统“减少动态效果”打开或用户选择 2D 时用静态星图。

import SceneKit
import SwiftUI

struct CosmosContainer: View {
    let galaxyNo: Int
    let datasets: [Dataset]
    /// 外部请求飞向某库（如搜索结果），飞完后清空
    @Binding var flyRequest: String?
    var prefer2D: Bool = false
    var onSelect: (String) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if reduceMotion || prefer2D {
            StaticCosmosView(galaxyNo: galaxyNo, datasets: datasets, onSelect: onSelect)
                .onChange(of: flyRequest) { _, id in
                    guard let id else { return }
                    flyRequest = nil
                    onSelect(id)
                }
        } else {
            CosmosSceneView(galaxyNo: galaxyNo, datasets: datasets, flyRequest: $flyRequest, onSelect: onSelect)
                .accessibilityElement()
                .accessibilityLabel(Text("3D 星图"))
                .accessibilityHint(Text("用下方“列表”按钮浏览本星系全部数据库"))
        }
    }
}

struct CosmosSceneView: UIViewRepresentable {
    let galaxyNo: Int
    let datasets: [Dataset]
    @Binding var flyRequest: String?
    var onSelect: (String) -> Void

    func makeCoordinator() -> CosmosSceneController { CosmosSceneController() }

    func makeUIView(context: Context) -> SCNView {
        let v = SCNView(frame: .zero)
        v.scene = context.coordinator.scene
        v.pointOfView = context.coordinator.cameraNode
        v.backgroundColor = Palette.background0.uiColor
        v.antialiasingMode = .multisampling4X
        v.preferredFramesPerSecond = 120     // ProMotion；非 ProMotion 设备自动取 60
        v.rendersContinuously = true          // 着色器动画依赖 scn_frame.time
        v.isPlaying = true
        v.allowsCameraControl = true
        v.defaultCameraController.interactionMode = .orbitTurntable
        v.defaultCameraController.inertiaEnabled = true
        v.defaultCameraController.maximumVerticalAngle = 70
        v.defaultCameraController.minimumVerticalAngle = -10
        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(CosmosSceneController.handleTap(_:)))
        v.addGestureRecognizer(tap)
        context.coordinator.onSelect = onSelect
        context.coordinator.build(galaxyNo: galaxyNo, datasets: datasets)
        return v
    }

    func updateUIView(_ v: SCNView, context: Context) {
        let c = context.coordinator
        c.onSelect = onSelect
        if c.galaxyNo != galaxyNo || c.datasetIDs != datasets.map(\.id) {
            c.build(galaxyNo: galaxyNo, datasets: datasets)
            v.pointOfView = c.cameraNode
            c.resetCamera(animated: false)
        }
        if let id = flyRequest {
            DispatchQueue.main.async { flyRequest = nil }
            v.pointOfView = c.cameraNode
            c.fly(to: id) { c.onSelect?(id) }
        }
    }

    static func dismantleUIView(_ v: SCNView, coordinator: CosmosSceneController) {
        v.isPlaying = false
        v.scene = nil
    }
}

extension CosmosSceneController {
    @objc func handleTap(_ g: UITapGestureRecognizer) {
        guard let v = g.view as? SCNView else { return }
        guard let id = planetID(at: g.location(in: v), in: v) else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        v.pointOfView = cameraNode
        fly(to: id) { [weak self] in
            self?.onSelect?(id)
            // 返回星图时复位镜头（详情页 push 之后再复位，避免可见跳变）
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { self?.resetCamera(animated: false) }
        }
    }
}

/// 减少动效 / 2D 模式：同一份布局的俯视投影，静态绘制；每颗星球是一个可点、可被 VoiceOver 朗读的按钮。
struct StaticCosmosView: View {
    let galaxyNo: Int
    let datasets: [Dataset]
    var onSelect: (String) -> Void

    @Environment(\.locale) private var locale

    var body: some View {
        GeometryReader { geo in
            let specs = CosmosLayout.planets(for: datasets, galaxyNo: galaxyNo)
            let stars = CosmosLayout.stars(galaxyNo: galaxyNo, count: 1400)
            let scale = min(geo.size.width, geo.size.height * 1.6) / (CGFloat(CosmosLayout.outerRadius) * 2.5)
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            let tint = DesignTokens.Colors.galaxy(galaxyNo)
            let byID = Dictionary(datasets.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
            ZStack {
                Canvas { ctx, _ in
                    for s in stars {
                        let p = project(s.position, center: center, scale: scale)
                        let r = CGFloat(0.5 + s.brightness)
                        ctx.fill(Path(ellipseIn: CGRect(x: p.x - r / 2, y: p.y - r / 2, width: r, height: r)),
                                 with: .color((s.tint > 0.5 ? tint : .white).opacity(Double(s.brightness) * 0.8)))
                    }
                    let core = CGRect(x: center.x - 18, y: center.y - 12, width: 36, height: 24)
                    ctx.fill(Path(ellipseIn: core), with: .radialGradient(Gradient(colors: [.white, tint.opacity(0)]),
                                                                          center: center, startRadius: 0, endRadius: 22))
                }
                .accessibilityHidden(true)
                ForEach(specs) { spec in
                    let p = project(spec.position, center: center, scale: scale)
                    let size = CGFloat(spec.radius) * scale * 2
                    Button { onSelect(spec.id) } label: {
                        VStack(spacing: 3) {
                            ZStack {
                                Circle().fill(RadialGradient(colors: [.white.opacity(0.9), tint, tint.opacity(0.4)],
                                                             center: .init(x: 0.35, y: 0.3), startRadius: 0, endRadius: size * 0.6))
                                    .frame(width: size, height: size)
                                Ellipse()
                                    .stroke(DesignTokens.Colors.ring(spec.ring), lineWidth: 1.6)
                                    .frame(width: size * 1.9, height: size * 0.75)
                                    .rotationEffect(.degrees(-18))
                            }
                            Text(byID[spec.id]?.nameEn ?? spec.id)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                                .fixedSize()
                        }
                    }
                    .buttonStyle(.plain)
                    .position(p)
                    .accessibilityLabel(Text(byID[spec.id].map { locale.language.languageCode?.identifier == "zh" ? $0.nameZh : $0.nameEn } ?? spec.id))
                    .accessibilityValue(Text(loc(spec.tier?.titleKey ?? "准入未知")))
                }
            }
        }
    }

    /// 俯视略倾斜的投影（z 压扁），与 3D 默认机位方向一致。
    private func project(_ v: SIMD3<Float>, center: CGPoint, scale: CGFloat) -> CGPoint {
        CGPoint(x: center.x + CGFloat(v.x) * scale, y: center.y + CGFloat(v.z) * scale * 0.62 - CGFloat(v.y) * scale)
    }
}
