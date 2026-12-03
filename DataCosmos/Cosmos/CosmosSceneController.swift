// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.
//
// SceneKit 渲染层：把 CosmosLayout 的布局变成 3D 旋臂星系。
// 说明：SceneKit 自 iOS 26 起软弃用（继续可用、仅维护）。v1 选它是因为 iOS 18 上点精灵星云、命中测试、
// 相机飞入与 120Hz 控制都成熟；布局/数据与渲染解耦，后续可只替换本文件 + CosmosView 迁到 RealityKit。

import SceneKit
import UIKit

@MainActor
final class CosmosSceneController: NSObject {
    let scene = SCNScene()
    let cameraNode = SCNNode()
    private let galaxyRoot = SCNNode()
    private var planetNodes: [String: SCNNode] = [:]
    private(set) var galaxyNo: Int = 0
    private(set) var datasetIDs: [String] = []
    private var isFlying = false

    var onSelect: ((String) -> Void)?

    static let homeCameraPosition = SCNVector3(0, 6.2, 10.5)

    override init() {
        super.init()
        let camera = SCNCamera()
        camera.fieldOfView = 52
        camera.zNear = 0.05
        camera.zFar = 200
        camera.wantsHDR = true
        camera.bloomIntensity = 1.1
        camera.bloomThreshold = 0.55
        camera.bloomBlurRadius = 10
        camera.wantsExposureAdaptation = false
        cameraNode.camera = camera
        cameraNode.name = "camera"
        resetCamera(animated: false)
        scene.rootNode.addChildNode(cameraNode)
        scene.rootNode.addChildNode(galaxyRoot)

        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.intensity = 350
        scene.rootNode.addChildNode(ambient)

        let key = SCNNode()
        key.light = SCNLight()
        key.light?.type = .omni
        key.light?.intensity = 900
        key.position = SCNVector3(0, 1.2, 0) // 星系核心发光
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

        let tint = Palette.galaxy(galaxyNo).uiColor
        scene.background.contents = Self.backgroundImage(tint: tint)

        galaxyRoot.addChildNode(starCloud(galaxyNo: galaxyNo, tint: tint))
        galaxyRoot.addChildNode(core(tint: tint))

        let byID = Dictionary(datasets.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        for spec in CosmosLayout.planets(for: datasets, galaxyNo: galaxyNo) {
            guard let d = byID[spec.id] else { continue }
            let node = planetNode(spec: spec, dataset: d, tint: tint)
            galaxyRoot.addChildNode(node)
            planetNodes[spec.id] = node
        }
        startSpin()
    }

    func startSpin() {
        guard galaxyRoot.action(forKey: "spin") == nil else { return }
        let spin = SCNAction.repeatForever(.rotateBy(x: 0, y: CGFloat.pi * 2, z: 0,
                                                     duration: DesignTokens.Motion.galaxySpinPeriod))
        galaxyRoot.runAction(spin, forKey: "spin")
    }

    func stopSpin() { galaxyRoot.removeAction(forKey: "spin") }

    private func starCloud(galaxyNo: Int, tint: UIColor) -> SCNNode {
        let stars = CosmosLayout.stars(galaxyNo: galaxyNo)
        var tr: CGFloat = 0, tg: CGFloat = 0, tb: CGFloat = 0, ta: CGFloat = 0
        tint.getRed(&tr, green: &tg, blue: &tb, alpha: &ta)
        var vertices: [SCNVector3] = []
        var colors: [Float] = []
        vertices.reserveCapacity(stars.count)
        colors.reserveCapacity(stars.count * 4)
        for s in stars {
            vertices.append(SCNVector3(s.position.x, s.position.y, s.position.z))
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
        element.maximumPointScreenSpaceRadius = 2.6
        let geo = SCNGeometry(sources: [vSource, cSource], elements: [element])
        let m = SCNMaterial()
        m.lightingModel = .constant
        m.diffuse.contents = UIColor.white
        m.blendMode = .add
        m.writesToDepthBuffer = false
        geo.materials = [m]
        let node = SCNNode(geometry: geo)
        node.name = "stars"
        return node
    }

    private func core(tint: UIColor) -> SCNNode {
        let sphere = SCNSphere(radius: 0.55)
        let m = SCNMaterial()
        m.lightingModel = .constant
        m.diffuse.contents = UIColor.white
        m.emission.contents = tint.withAlphaComponent(1)
        m.emission.intensity = 1.6
        sphere.materials = [m]
        let n = SCNNode(geometry: sphere)
        n.name = "core"
        return n
    }

    private func planetNode(spec: PlanetSpec, dataset d: Dataset, tint: UIColor) -> SCNNode {
        let container = SCNNode()
        container.name = "planet:\(spec.id)"
        container.position = SCNVector3(spec.position.x, spec.position.y, spec.position.z)

        let r = CGFloat(spec.radius)
        let sphere = SCNSphere(radius: r)
        if spec.material == .benchmark {
            sphere.isGeodesic = true
            sphere.segmentCount = 2
        } else {
            sphere.segmentCount = 48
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
        body.runAction(.repeatForever(.rotateBy(x: 0, y: .pi * 2, z: 0, duration: 18 + Double(spec.phase) * 10)))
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
            for (i, k) in [1.35, 1.6].enumerated() {
                let torus = SCNTorus(ringRadius: r * CGFloat(k), pipeRadius: 0.008)
                let tm = SCNMaterial()
                tm.lightingModel = .constant
                tm.diffuse.contents = tint
                tm.emission.contents = tint
                torus.materials = [tm]
                let tn = SCNNode(geometry: torus)
                tn.eulerAngles.x = .pi / 2
                let pulse = SCNAction.sequence([.scale(to: 1.12, duration: 0.6 + 0.2 * Double(i)),
                                                .scale(to: 1.0, duration: 0.6 + 0.2 * Double(i))])
                tn.runAction(.repeatForever(pulse))
                container.addChildNode(tn)
            }
        }

        // 中国可及性光环（倾斜）
        let ringColor = Palette.ring(spec.ring).uiColor
        let ring = SCNTorus(ringRadius: r * 1.85, pipeRadius: spec.ring == .unknown ? 0.006 : 0.011)
        let rm = SCNMaterial()
        rm.lightingModel = .constant
        rm.diffuse.contents = ringColor
        rm.emission.contents = ringColor
        rm.emission.intensity = spec.ring == .unknown ? 0.4 : 1.3
        ring.materials = [rm]
        let ringNode = SCNNode(geometry: ring)
        ringNode.name = "ring"
        ringNode.eulerAngles = SCNVector3(1.15, 0, 0.35)
        container.addChildNode(ringNode)

        // 名称标签（广告牌）
        if let label = Self.labelImage(d.nameEn) {
            let h: CGFloat = 0.26
            let plane = SCNPlane(width: h * label.size.width / label.size.height, height: h)
            let lm = SCNMaterial()
            lm.lightingModel = .constant
            lm.diffuse.contents = label
            lm.isDoubleSided = true
            lm.writesToDepthBuffer = false
            plane.materials = [lm]
            let ln = SCNNode(geometry: plane)
            ln.name = "label"
            ln.position = SCNVector3(0, Float(r) + 0.28, 0)
            ln.constraints = [SCNBillboardConstraint()]
            ln.renderingOrder = 10
            container.addChildNode(ln)
        }

        // 命中区域放大一点，小星球也好点
        let hit = SCNNode(geometry: SCNSphere(radius: max(r * 1.8, 0.4)))
        hit.geometry?.firstMaterial?.colorBufferWriteMask = []
        hit.geometry?.firstMaterial?.writesToDepthBuffer = false
        hit.name = "hit"
        container.addChildNode(hit)
        return container
    }

    // MARK: - 交互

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

    /// 镜头飞向星球；完成后回调。其余星球淡出（聚焦）。
    func fly(to id: String, completion: @escaping () -> Void) {
        guard let target = planetNodes[id], !isFlying else { completion(); return }
        isFlying = true
        stopSpin()
        let p = target.worldPosition
        let dir = SCNVector3(p.x * 0.18, 0.55, 1.4)
        SCNTransaction.begin()
        SCNTransaction.animationDuration = DesignTokens.Motion.flyDuration
        SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        SCNTransaction.completionBlock = { [weak self] in
            Task { @MainActor in
                self?.isFlying = false
                completion()
            }
        }
        cameraNode.position = SCNVector3(p.x + dir.x, p.y + dir.y, p.z + dir.z)
        cameraNode.look(at: p)
        for (pid, node) in planetNodes where pid != id { node.opacity = 0.18 }
        SCNTransaction.commit()
    }

    func resetCamera(animated: Bool = true) {
        SCNTransaction.begin()
        SCNTransaction.animationDuration = animated ? 0.8 : 0
        cameraNode.position = Self.homeCameraPosition
        cameraNode.look(at: SCNVector3(0, 0, 0))
        for node in planetNodes.values { node.opacity = 1 }
        SCNTransaction.commit()
        if galaxyNo != 0 { startSpin() }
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
                                    colors: [tint.withAlphaComponent(0.30).cgColor, UIColor.clear.cgColor] as CFArray,
                                    locations: [0, 1]) {
                cg.drawRadialGradient(neb, startCenter: CGPoint(x: size.width * 0.3, y: size.height * 0.35), startRadius: 0,
                                      endCenter: CGPoint(x: size.width * 0.3, y: size.height * 0.35), endRadius: size.width * 0.9,
                                      options: [])
            }
        }
    }

    private static func labelImage(_ text: String) -> UIImage? {
        let font = UIFont.systemFont(ofSize: 28, weight: .semibold)
        let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: UIColor.white]
        let str = text as NSString
        let s = str.size(withAttributes: attrs)
        let size = CGSize(width: ceil(s.width) + 24, height: ceil(s.height) + 12)
        return UIGraphicsImageRenderer(size: size).image { _ in
            let rect = CGRect(origin: .zero, size: size)
            UIColor(white: 0, alpha: 0.35).setFill()
            UIBezierPath(roundedRect: rect, cornerRadius: size.height / 2).fill()
            str.draw(at: CGPoint(x: 12, y: 6), withAttributes: attrs)
        }
    }
}
