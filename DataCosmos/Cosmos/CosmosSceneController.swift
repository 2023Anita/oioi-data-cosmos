// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.
//
// SceneKit 渲染层：把 CosmosLayout 的布局变成 3D 旋臂星系。
// b7：自建轨道相机（单指拖动旋转、双指缩放、点击选中飞近），星系持续缓慢自转（减少动态效果时不转），
// 星球名称不再画进 3D 场景，改由 CosmosHostView 在屏幕空间叠加 UILabel 并做碰撞检测。
// 说明：SceneKit 自 iOS 26 起软弃用（继续可用、仅维护）；布局/数据与渲染解耦，后续可迁 RealityKit。

import SceneKit
import UIKit

@MainActor
final class CosmosSceneController: NSObject {
    let scene = SCNScene()
    let cameraNode = SCNNode()
    /// 轨道相机：rig（焦点位置）→ yaw（绕 Y）→ pitch（绕 X）→ camera（沿 +Z 后退 distance）
    private let rig = SCNNode()
    private let yawNode = SCNNode()
    private let pitchNode = SCNNode()
    private let galaxyRoot = SCNNode()

    private(set) var planetNodes: [String: SCNNode] = [:]
    private(set) var specs: [String: PlanetSpec] = [:]
    private(set) var galaxyNo: Int = 0
    private(set) var datasetIDs: [String] = []
    private(set) var selectedID: String?
    private var haloNode: SCNNode?

    /// 布局最外缘（世界单位），用于让整个星系正好放进视口
    private(set) var galaxyExtent: Float = 8
    private(set) var yaw: Float = 0
    private(set) var pitch: Float = CosmosSceneController.homePitch
    private(set) var distance: Float = 14
    /// 用户是否手动缩放过（缩放过就不再随视口自动适配距离）
    private var userZoomed = false

    var reduceMotion = false
    var isInteracting = false
    private var lastInteraction: CFTimeInterval = 0

    /// 选中变化（nil = 取消选中）
    var onSelectionChange: ((String?) -> Void)?

    static let homePitch: Float = 0.92          // 约 53°，偏俯视：星球不前后叠压
    static let minPitch: Float = 0.18
    static let maxPitch: Float = 1.45
    static let fieldOfView: CGFloat = 60        // 水平视角
    static let focusDistance: Float = 4.6

    override init() {
        super.init()
        let camera = SCNCamera()
        camera.projectionDirection = .horizontal
        camera.fieldOfView = Self.fieldOfView
        camera.zNear = 0.05
        camera.zFar = 300
        camera.wantsHDR = true
        camera.bloomIntensity = 0.9
        camera.bloomThreshold = 0.6
        camera.bloomBlurRadius = 8
        camera.wantsExposureAdaptation = false
        cameraNode.camera = camera
        cameraNode.name = "camera"

        scene.rootNode.addChildNode(rig)
        rig.addChildNode(yawNode)
        yawNode.addChildNode(pitchNode)
        pitchNode.addChildNode(cameraNode)
        scene.rootNode.addChildNode(galaxyRoot)
        applyOrbit()

        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.intensity = 420
        scene.rootNode.addChildNode(ambient)

        let key = SCNNode()
        key.light = SCNLight()
        key.light?.type = .omni
        key.light?.intensity = 900
        key.position = SCNVector3(0, 1.4, 0) // 星系核心发光
        scene.rootNode.addChildNode(key)
    }

    // MARK: - 构建

    func build(galaxyNo: Int, datasets: [Dataset]) {
        self.galaxyNo = galaxyNo
        self.datasetIDs = datasets.map(\.id)
        galaxyRoot.childNodes.forEach { $0.removeFromParentNode() }
        galaxyRoot.removeAllActions()
        galaxyRoot.eulerAngles = SCNVector3Zero
        planetNodes.removeAll()
        specs.removeAll()
        selectedID = nil
        haloNode = nil

        let tint = Palette.galaxy(galaxyNo).uiColor
        scene.background.contents = Self.backgroundImage(tint: tint)

        let layout = CosmosLayout.planets(for: datasets, galaxyNo: galaxyNo)
        var extent: Float = 6
        for spec in layout {
            let x = spec.position.x, z = spec.position.z
            extent = max(extent, (x * x + z * z).squareRoot() + spec.radius)
        }
        galaxyExtent = extent

        galaxyRoot.addChildNode(starCloud(galaxyNo: galaxyNo, tint: tint))
        galaxyRoot.addChildNode(core(tint: tint))

        let byID = Dictionary(datasets.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        for spec in layout {
            guard byID[spec.id] != nil else { continue }
            let node = planetNode(spec: spec, tint: tint)
            galaxyRoot.addChildNode(node)
            planetNodes[spec.id] = node
            specs[spec.id] = spec
        }
        resetCamera(animated: false)
    }

    // MARK: - 相机

    /// 让整个星系水平方向放进视口的距离（水平视角 60°）。
    var homeDistance: Float {
        let halfFov = Float(Self.fieldOfView / 2) * .pi / 180
        // 按宽度适配（竖屏较高的视口也够用）
        return galaxyExtent * 1.2 / tan(halfFov)   // 近处星球透视放大，留 20% 边距
    }

    var minDistance: Float { 1.6 }
    var maxDistance: Float { homeDistance * 1.7 }

    func setViewAspect(_ aspect: Float) {
        if !userZoomed && selectedID == nil {
            distance = homeDistance
            applyOrbit()
        }
    }

    private func applyOrbit() {
        yawNode.eulerAngles = SCNVector3(0, yaw, 0)
        pitchNode.eulerAngles = SCNVector3(-pitch, 0, 0)
        cameraNode.position = SCNVector3(0, 0, distance)
    }

    func orbit(dx: CGFloat, dy: CGFloat) {
        markInteraction()
        yaw -= Float(dx) * 0.0065
        pitch = min(Self.maxPitch, max(Self.minPitch, pitch + Float(dy) * 0.0045))
        applyOrbit()
    }

    func zoom(to d: Float) {
        markInteraction()
        userZoomed = true
        distance = min(maxDistance, max(minDistance, d))
        applyOrbit()
    }

    func markInteraction() { lastInteraction = CACurrentMediaTime() }

    func resetCamera(animated: Bool = true) {
        userZoomed = false
        SCNTransaction.begin()
        SCNTransaction.animationDuration = (animated && !reduceMotion) ? 0.8 : (animated ? 0.2 : 0)
        SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        rig.position = SCNVector3Zero
        yaw = 0
        pitch = Self.homePitch
        distance = homeDistance
        applyOrbit()
        for node in planetNodes.values { node.opacity = 1 }
        SCNTransaction.commit()
    }

    // MARK: - 每帧（由 CosmosHostView 的 CADisplayLink 驱动）

    func step(dt: CFTimeInterval) {
        guard !reduceMotion, selectedID == nil, !isInteracting,
              CACurrentMediaTime() - lastInteraction > 2.5 else { return }
        let speed = Float(2 * Double.pi / DesignTokens.Motion.galaxySpinPeriod)
        galaxyRoot.eulerAngles.y += speed * Float(min(dt, 0.1))
    }

    /// 星球当前世界坐标（考虑自转动画）
    func worldPosition(of id: String) -> SCNVector3? { planetNodes[id]?.presentation.worldPosition }

    var cameraWorldPosition: SCNVector3 { cameraNode.presentation.worldPosition }

    // MARK: - 选中

    func select(_ id: String) {
        guard let target = planetNodes[id] else { return }
        markInteraction()
        let changed = selectedID != id
        selectedID = id
        haloNode?.removeFromParentNode()
        haloNode = makeHalo(for: id)
        if let haloNode { target.addChildNode(haloNode) }

        SCNTransaction.begin()
        SCNTransaction.animationDuration = reduceMotion ? 0.2 : DesignTokens.Motion.flyDuration
        SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        distance = Self.focusDistance + Float(specs[id]?.radius ?? 0.3) * 2
        pitch = min(max(pitch, 0.6), 1.1)
        // 焦点略低于星球：星球落在视口上部，不被底部小卡片挡住
        let p = target.presentation.worldPosition
        let up = SCNVector3(-sin(pitch) * sin(yaw), cos(pitch), -sin(pitch) * cos(yaw))
        let k = distance * 0.24
        rig.position = SCNVector3(p.x - up.x * k, p.y - up.y * k, p.z - up.z * k)
        applyOrbit()
        for (pid, node) in planetNodes { node.opacity = pid == id ? 1 : 0.32 }
        SCNTransaction.commit()
        if changed { onSelectionChange?(id) }
    }

    func deselect(notify: Bool = true) {
        guard selectedID != nil else { return }
        selectedID = nil
        haloNode?.removeFromParentNode()
        haloNode = nil
        resetCamera(animated: true)
        markInteraction()
        if notify { onSelectionChange?(nil) }
    }

    func planetID(at point: CGPoint, in view: SCNView) -> String? {
        let hits = view.hitTest(point, options: [.searchMode: SCNHitTestSearchMode.all.rawValue,
                                                  .ignoreHiddenNodes: true])
        for h in hits {
            var n: SCNNode? = h.node
            while let cur = n {
                if let name = cur.name, name.hasPrefix("planet:") { return String(name.dropFirst(7)) }
                n = cur.parent
            }
        }
        return nil
    }

    // MARK: - 节点

    private func makeHalo(for id: String) -> SCNNode? {
        guard let spec = specs[id] else { return nil }
        let r = CGFloat(spec.radius)
        let holder = SCNNode()
        holder.constraints = [SCNBillboardConstraint()]
        let torus = SCNTorus(ringRadius: r * 1.55, pipeRadius: 0.018)
        let m = SCNMaterial()
        m.lightingModel = .constant
        m.diffuse.contents = UIColor.white
        m.emission.contents = UIColor.white
        m.emission.intensity = 1.4
        torus.materials = [m]
        let t = SCNNode(geometry: torus)
        t.eulerAngles.x = .pi / 2
        holder.addChildNode(t)
        if !reduceMotion {
            let pulse = SCNAction.sequence([.scale(to: 1.15, duration: 0.7), .scale(to: 1.0, duration: 0.7)])
            pulse.timingMode = .easeInEaseOut
            t.runAction(.repeatForever(pulse))
        }
        return holder
    }

    private func starCloud(galaxyNo: Int, tint: UIColor) -> SCNNode {
        let stars = CosmosLayout.stars(galaxyNo: galaxyNo)
        var tr: CGFloat = 0, tg: CGFloat = 0, tb: CGFloat = 0, ta: CGFloat = 0
        tint.getRed(&tr, green: &tg, blue: &tb, alpha: &ta)
        var vertices: [SCNVector3] = []
        var colors: [Float] = []
        vertices.reserveCapacity(stars.count)
        colors.reserveCapacity(stars.count * 4)
        for s in stars {
            vertices.append(SCNVector3(s.position.x * 1.15, s.position.y, s.position.z * 1.15))
            let mix = s.tint
            colors += [Float(1 - mix + mix * Float(tr)) * s.brightness,
                       Float(1 - mix + mix * Float(tg)) * s.brightness,
                       Float(1 - mix + mix * Float(tb)) * s.brightness, 1]
        }
        let vSource = SCNGeometrySource(vertices: vertices)
        let colorData = colors.withUnsafeBufferPointer { Data(buffer: $0) }
        let cSource = SCNGeometrySource(data: colorData, semantic: .color, vectorCount: stars.count,
                                        usesFloatComponents: true, componentsPerVector: 4,
                                        bytesPerComponent: MemoryLayout<Float>.size, dataOffset: 0,
                                        dataStride: MemoryLayout<Float>.size * 4)
        let element = SCNGeometryElement(indices: (0..<Int32(stars.count)).map { $0 }, primitiveType: .point)
        element.pointSize = 3
        element.minimumPointScreenSpaceRadius = 0.6
        element.maximumPointScreenSpaceRadius = 2.2
        let geo = SCNGeometry(sources: [vSource, cSource], elements: [element])
        let m = SCNMaterial()
        m.lightingModel = .constant
        m.diffuse.contents = UIColor.white
        m.blendMode = .add
        m.writesToDepthBuffer = false
        geo.materials = [m]
        let node = SCNNode(geometry: geo)
        node.name = "stars"
        node.opacity = 0.75   // 背景星点稍暗，让星球更突出
        return node
    }

    private func core(tint: UIColor) -> SCNNode {
        let sphere = SCNSphere(radius: 0.5)
        let m = SCNMaterial()
        m.lightingModel = .constant
        m.diffuse.contents = UIColor.white
        m.emission.contents = tint.withAlphaComponent(1)
        m.emission.intensity = 1.3
        sphere.materials = [m]
        let n = SCNNode(geometry: sphere)
        n.name = "core"
        return n
    }

    private func planetNode(spec: PlanetSpec, tint: UIColor) -> SCNNode {
        let container = SCNNode()
        container.name = "planet:\(spec.id)"
        container.position = SCNVector3(spec.position.x, spec.position.y, spec.position.z)

        let r = CGFloat(spec.radius)
        let sphere = SCNSphere(radius: r)
        if spec.material == .benchmark {
            sphere.isGeodesic = true
            sphere.segmentCount = 2
        } else {
            sphere.segmentCount = 40
        }
        let m = SCNMaterial()
        m.lightingModel = .lambert
        m.diffuse.contents = Self.whiteTexture
        m.shaderModifiers = [.surface: PlanetShaders.surface(for: spec.material)]
        var tr: CGFloat = 0, tg: CGFloat = 0, tb: CGFloat = 0, ta: CGFloat = 0
        tint.getRed(&tr, green: &tg, blue: &tb, alpha: &ta)
        m.setValue(NSValue(scnVector3: SCNVector3(Float(tr), Float(tg), Float(tb))), forKey: "tint")
        m.setValue(NSNumber(value: spec.phase), forKey: "phase")
        if spec.material == .imaging { m.isDoubleSided = true }
        sphere.materials = [m]
        let body = SCNNode(geometry: sphere)
        body.name = "body"
        if !reduceMotion {
            body.runAction(.repeatForever(.rotateBy(x: 0, y: .pi * 2, z: 0, duration: 18 + Double(spec.phase) * 10)))
        }
        container.addChildNode(body)

        if spec.material == .benchmark { // 晶体棱线
            let wire = SCNSphere(radius: r * 1.01)
            wire.isGeodesic = true
            wire.segmentCount = 2
            let wm = SCNMaterial()
            wm.lightingModel = .constant
            wm.fillMode = .lines
            wm.diffuse.contents = UIColor.white.withAlphaComponent(0.8)
            wm.emission.contents = tint
            wire.materials = [wm]
            body.addChildNode(SCNNode(geometry: wire))
        }

        if spec.material == .waveform { // 脉动双光环
            for (i, k) in [1.3, 1.5].enumerated() {
                let torus = SCNTorus(ringRadius: r * CGFloat(k), pipeRadius: 0.01)
                let tm = SCNMaterial()
                tm.lightingModel = .constant
                tm.diffuse.contents = tint
                tm.emission.contents = tint
                torus.materials = [tm]
                let tn = SCNNode(geometry: torus)
                tn.eulerAngles.x = .pi / 2
                if !reduceMotion {
                    let pulse = SCNAction.sequence([.scale(to: 1.1, duration: 0.6 + 0.2 * Double(i)),
                                                    .scale(to: 1.0, duration: 0.6 + 0.2 * Double(i))])
                    tn.runAction(.repeatForever(pulse))
                }
                container.addChildNode(tn)
            }
        }

        // 中国可及性光环（倾斜）
        let ringColor = Palette.ring(spec.ring).uiColor
        let ring = SCNTorus(ringRadius: r * 1.7, pipeRadius: spec.ring == .unknown ? 0.010 : 0.016)
        let rm = SCNMaterial()
        rm.lightingModel = .constant
        rm.diffuse.contents = ringColor
        rm.emission.contents = ringColor
        rm.emission.intensity = spec.ring == .unknown ? 0.45 : 1.0
        ring.materials = [rm]
        let ringNode = SCNNode(geometry: ring)
        ringNode.name = "ring"
        ringNode.eulerAngles = SCNVector3(1.2, 0, 0.35)   // 竖起来一些：俯视时是椭圆光环，不是一圈圆
        container.addChildNode(ringNode)

        // 命中区域放大，小星球也好点
        let hit = SCNNode(geometry: SCNSphere(radius: max(r * 2.0, 0.55)))
        hit.geometry?.firstMaterial?.colorBufferWriteMask = []
        hit.geometry?.firstMaterial?.writesToDepthBuffer = false
        hit.name = "hit"
        container.addChildNode(hit)
        return container
    }

    // MARK: - 贴图

    private static let whiteTexture: UIImage = {
        UIGraphicsImageRenderer(size: CGSize(width: 4, height: 4)).image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 4, height: 4))
        }
    }()

    private static func backgroundImage(tint: UIColor) -> UIImage {
        let size = CGSize(width: 512, height: 1024)
        return UIGraphicsImageRenderer(size: size).image { ctx in
            let cg = ctx.cgContext
            let space = CGColorSpaceCreateDeviceRGB()
            let top = Palette.background1.uiColor.cgColor, bottom = Palette.background0.uiColor.cgColor
            if let g = CGGradient(colorsSpace: space, colors: [top, bottom] as CFArray, locations: [0, 1]) {
                cg.drawLinearGradient(g, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
            }
            if let neb = CGGradient(colorsSpace: space,
                                    colors: [tint.withAlphaComponent(0.26).cgColor, UIColor.clear.cgColor] as CFArray,
                                    locations: [0, 1]) {
                cg.drawRadialGradient(neb, startCenter: CGPoint(x: size.width * 0.5, y: size.height * 0.45), startRadius: 0,
                                      endCenter: CGPoint(x: size.width * 0.5, y: size.height * 0.45), endRadius: size.width * 0.9,
                                      options: [])
            }
        }
    }
}
