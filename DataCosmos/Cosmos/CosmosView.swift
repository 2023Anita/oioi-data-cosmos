// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.
//
// 星图容器（b7）：3D 星系持续缓慢自转；单指拖动旋转、双指缩放、轻点星球 → 镜头飞近 + 高亮 + 底部小卡片。
// 名称标签在屏幕空间绘制：默认只显示最重要 / 离镜头最近、且互不重叠的 6 个；选中的星球一定显示名称。
// “减少动态效果”打开时不自转、不脉动，飞近改为短淡入。另有“列表”视图（CosmosListView）按星系分组浏览。

import SceneKit
import SwiftUI
import UIKit

// MARK: - SwiftUI 容器

struct CosmosContainer: View {
    let galaxy: GalaxyInfo?
    let datasets: [Dataset]
    /// 外部请求选中某库（如搜索结果），处理后清空
    @Binding var flyRequest: String?
    var onOpen: (String) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale
    @State private var selectedID: String?
    @State private var resetToken = 0
    @State private var hasInteracted = false

    private var galaxyNo: Int { galaxy?.no ?? 1 }
    private var selected: Dataset? { selectedID.flatMap { id in datasets.first { $0.id == id } } }

    var body: some View {
        CosmosSceneView(galaxyNo: galaxyNo, datasets: datasets,
                        selectedID: $selectedID, flyRequest: $flyRequest,
                        resetToken: resetToken, reduceMotion: reduceMotion,
                        preferChinese: locale.prefersChinese,
                        onInteract: { if !hasInteracted { withAnimation { hasInteracted = true } } })
            .accessibilityElement()
            .accessibilityLabel(Text("3D 星图"))
            .accessibilityHint(Text("切换到“列表”可逐个浏览本星系全部数据库"))
            .overlay(alignment: .topLeading) { galaxyCaption }
            .overlay(alignment: .topTrailing) { resetButton }
            .overlay(alignment: .bottom) { bottomOverlay }
            .onChange(of: galaxyNo) { _, _ in selectedID = nil; hasInteracted = false }
    }

    @ViewBuilder
    private var galaxyCaption: some View {
        if let g = galaxy {
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 4) {
                    Text("星系 \(g.no)").foregroundStyle(DesignTokens.Colors.galaxy(g.no))
                    Text(verbatim: "·").foregroundStyle(DesignTokens.Colors.ink3)
                    Text("\(g.count) 个库")
                        .foregroundStyle(DesignTokens.Colors.ink3)
                }
                .font(.caption2.weight(.semibold))
                Text(loc(g.nameZh))
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(.black.opacity(0.28), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .padding(10)
            .allowsHitTesting(false)
            .dynamicTypeSize(...DesignTokens.TypeCap.controls)
        }
    }

    private var resetButton: some View {
        Button {
            selectedID = nil
            resetToken &+= 1
        } label: {
            Image(systemName: "scope")
                .font(.subheadline.weight(.semibold))
                .frame(width: 36, height: 36)
                .background(.black.opacity(0.32), in: Circle())
                .overlay(Circle().strokeBorder(.white.opacity(0.16), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .padding(10)
        .opacity(hasInteracted || selectedID != nil ? 1 : 0)
        .accessibilityLabel(Text("复位视角"))
        .dynamicTypeSize(...DesignTokens.TypeCap.controls)
    }

    @ViewBuilder
    private var bottomOverlay: some View {
        if let d = selected {
            SelectedPlanetCard(dataset: d,
                               onOpen: { onOpen(d.id) },
                               onClose: { selectedID = nil })
                .padding(10)
                .transition(.move(edge: .bottom).combined(with: .opacity))
        } else if !hasInteracted {
            Label { Text("拖动旋转 · 双指缩放 · 轻点星球") } icon: { Image(systemName: "hand.draw") }
                .font(.caption2.weight(.medium))
                .foregroundStyle(DesignTokens.Colors.ink2)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(.black.opacity(0.3), in: Capsule())
                .padding(.bottom, 10)
                .allowsHitTesting(false)
                .transition(.opacity)
                .dynamicTypeSize(...DesignTokens.TypeCap.controls)
        }
    }
}

/// 选中星球后底部浮出的小卡片：名称 + 三枚徽章（自动换行）+ 查看详情。
struct SelectedPlanetCard: View {
    let dataset: Dataset
    var onOpen: () -> Void
    var onClose: () -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: dataset.nameEn)
                        .font(.subheadline.weight(.bold))
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                    if locale.prefersChinese {
                        Text(verbatim: dataset.nameZh)
                            .font(.caption)
                            .foregroundStyle(DesignTokens.Colors.ink2)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 4)
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.caption.weight(.bold))
                        .frame(width: 28, height: 28)
                        .background(.white.opacity(0.1), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("关闭"))
            }
            FlowLayout(spacing: 6) {
                TierBadge(tier: dataset.accessTier)
                LLMBadge(use: dataset.llmCloudUse)
                RingBadge(ring: dataset.ring)
            }
            Button(action: onOpen) {
                Label("查看详情", systemImage: "arrow.right.circle.fill")
                    .frame(maxWidth: .infinity)
            }
            .actionButton(prominent: true, compact: true)
        }
        .padding(12)
        .background(DesignTokens.Colors.bg0.opacity(0.72), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(.white.opacity(0.14), lineWidth: 1))
        .dynamicTypeSize(...DesignTokens.TypeCap.controls)
    }
}

// MARK: - UIKit 桥接

struct CosmosSceneView: UIViewRepresentable {
    let galaxyNo: Int
    let datasets: [Dataset]
    @Binding var selectedID: String?
    @Binding var flyRequest: String?
    var resetToken: Int
    var reduceMotion: Bool
    var preferChinese: Bool
    var onInteract: () -> Void

    func makeCoordinator() -> CosmosSceneController { CosmosSceneController() }

    func makeUIView(context: Context) -> CosmosHostView {
        let c = context.coordinator
        c.reduceMotion = reduceMotion
        let host = CosmosHostView(controller: c)
        host.resetToken = resetToken
        host.onInteract = onInteract
        c.build(galaxyNo: galaxyNo, datasets: datasets)
        host.configureLabels(datasets: datasets, preferChinese: preferChinese)
        // 只由手势（轻点选中 / 轻点空白取消）触发，不在视图更新期间，可同步写回
        c.onSelectionChange = { id in if selectedID != id { selectedID = id } }
        return host
    }

    func updateUIView(_ host: CosmosHostView, context: Context) {
        let c = context.coordinator
        c.reduceMotion = reduceMotion
        host.onInteract = onInteract
        c.onSelectionChange = { id in if selectedID != id { selectedID = id } }
        if c.galaxyNo != galaxyNo || c.datasetIDs != datasets.map(\.id) {
            c.build(galaxyNo: galaxyNo, datasets: datasets)
            host.configureLabels(datasets: datasets, preferChinese: preferChinese)
            host.setNeedsLayout()
        } else if host.preferChinese != preferChinese {
            host.configureLabels(datasets: datasets, preferChinese: preferChinese)
        }
        if host.resetToken != resetToken {
            host.resetToken = resetToken
            c.deselect(notify: false)
            c.resetCamera(animated: true)
        }
        if let id = flyRequest {
            // 外部选中：改 SwiftUI 侧状态，下一次更新再同步到场景（避免与下方同步逻辑互相覆盖）
            let known = c.planetNodes[id] != nil
            DispatchQueue.main.async {
                flyRequest = nil
                if known { selectedID = id }
            }
        }
        // SwiftUI 侧的选中状态（关闭卡片 / 外部选中）同步到场景
        if selectedID != c.selectedID {
            if let id = selectedID { c.select(id) } else { c.deselect(notify: false) }
        }
    }

    static func dismantleUIView(_ host: CosmosHostView, coordinator: CosmosSceneController) {
        host.teardown()
    }
}

/// SCNView + 屏幕空间标签层。
final class CosmosHostView: UIView {
    let scnView = SCNView(frame: .zero)
    private let labelLayer = UIView()
    private let controller: CosmosSceneController
    private var labels: [String: PlanetLabel] = [:]
    private var importance: [String: Double] = [:]
    private var labelAlpha: [String: CGFloat] = [:]
    private var displayLink: CADisplayLink?
    private var lastTimestamp: CFTimeInterval = 0
    private var pinchStartDistance: Float = 0
    private(set) var preferChinese = true
    var resetToken = 0
    var onInteract: (() -> Void)?

    /// 默认最多显示的名称数（选中时：选中 + 4 个邻近）
    static let maxLabels = 6

    init(controller: CosmosSceneController) {
        self.controller = controller
        super.init(frame: .zero)
        backgroundColor = Palette.background0.uiColor
        scnView.scene = controller.scene
        scnView.pointOfView = controller.cameraNode
        scnView.backgroundColor = Palette.background0.uiColor
        scnView.antialiasingMode = .multisampling4X
        scnView.preferredFramesPerSecond = 60
        scnView.rendersContinuously = true          // 着色器动画依赖 scn_frame.time
        scnView.isPlaying = true
        scnView.allowsCameraControl = false         // 自建手势：拖动旋转 / 双指缩放 / 轻点选中
        addSubview(scnView)
        labelLayer.isUserInteractionEnabled = false
        addSubview(labelLayer)

        let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        pan.maximumNumberOfTouches = 1
        let pinch = UIPinchGestureRecognizer(target: self, action: #selector(handlePinch(_:)))
        let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap(_:)))
        tap.require(toFail: pan)
        [pan, pinch, tap].forEach { scnView.addGestureRecognizer($0) }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configureLabels(datasets: [Dataset], preferChinese: Bool) {
        self.preferChinese = preferChinese
        labels.values.forEach { $0.removeFromSuperview() }
        labels.removeAll()
        labelAlpha.removeAll()
        importance.removeAll()
        for d in datasets {
            let l = PlanetLabel()
            l.text = d.shortLabel(preferChinese: preferChinese)
            l.alpha = 0
            labelLayer.addSubview(l)
            labels[d.id] = l
            importance[d.id] = d.importance
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        scnView.frame = bounds
        labelLayer.frame = bounds
        if bounds.width > 0, bounds.height > 0 {
            controller.setViewAspect(Float(bounds.width / bounds.height))
        }
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil {
            if displayLink == nil {
                let proxy = DisplayLinkProxy(target: self)
                let link = CADisplayLink(target: proxy, selector: #selector(DisplayLinkProxy.tick(_:)))
                link.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
                link.add(to: .main, forMode: .common)
                displayLink = link
            }
        } else {
            displayLink?.invalidate()
            displayLink = nil
        }
    }

    func teardown() {
        displayLink?.invalidate()
        displayLink = nil
        scnView.isPlaying = false
        scnView.scene = nil
    }

    // MARK: 每帧

    func tick(_ link: CADisplayLink) {
        let dt = lastTimestamp == 0 ? 1.0 / 60 : link.timestamp - lastTimestamp
        lastTimestamp = link.timestamp
        controller.step(dt: dt)
        updateLabels(dt: dt)
    }

    private func updateLabels(dt: CFTimeInterval) {
        guard bounds.width > 0, !labels.isEmpty else { return }
        let cam = controller.cameraWorldPosition
        let halfFov = Double(CosmosSceneController.fieldOfView / 2) * .pi / 180
        let focal = Double(bounds.width / 2) / tan(halfFov)
        let selected = controller.selectedID

        struct Candidate { let id: String; let point: CGPoint; let screenR: CGFloat; let score: Double }
        var cands: [Candidate] = []
        var minD = Double.greatestFiniteMagnitude, maxD = 0.0
        var raw: [(String, CGPoint, CGFloat, Double)] = []
        for (id, _) in labels {
            guard let wp = controller.worldPosition(of: id) else { continue }
            let p = scnView.projectPoint(wp)
            guard p.z > 0, p.z < 1 else { continue }
            let pt = CGPoint(x: CGFloat(p.x), y: CGFloat(p.y))
            guard bounds.insetBy(dx: -20, dy: -20).contains(pt) else { continue }
            let dx = Double(wp.x - cam.x), dy = Double(wp.y - cam.y), dz = Double(wp.z - cam.z)
            let d = max(0.01, (dx * dx + dy * dy + dz * dz).squareRoot())
            let r = CGFloat(Double(controller.specs[id]?.radius ?? 0.3) * focal / d)
            raw.append((id, pt, r, d))
            minD = min(minD, d); maxD = max(maxD, d)
        }
        let span = max(0.001, maxD - minD)
        for (id, pt, r, d) in raw {
            let near = 1 - (d - minD) / span
            var score = (importance[id] ?? 0.3) * 0.55 + near * 0.45
            if (labelAlpha[id] ?? 0) > 0.5 { score += 0.12 }   // 迟滞：已显示的优先保留，避免闪烁
            if id == selected { score = 10 }
            cands.append(Candidate(id: id, point: pt, screenR: r, score: score))
        }
        cands.sort { $0.score > $1.score }

        // 预留左上角星系名牌、右上角复位钮；选中时预留底部小卡片区域
        var placed: [CGRect] = [CGRect(x: 0, y: 0, width: min(210, bounds.width * 0.6), height: 62),
                                CGRect(x: bounds.width - 56, y: 0, width: 56, height: 56)]
        // 底部：选中时是小卡片，否则是操作提示
        let bottomReserve: CGFloat = selected != nil ? 170 : 40
        placed.append(CGRect(x: 0, y: bounds.height - bottomReserve, width: bounds.width, height: bottomReserve))
        var visible = Set<String>()
        let limit = selected == nil ? Self.maxLabels : 5
        let safe = bounds.insetBy(dx: 4, dy: 4)
        for c in cands {
            guard visible.count < limit, let label = labels[c.id] else { continue }
            let size = label.fittingSize
            var rect = CGRect(x: c.point.x - size.width / 2,
                              y: c.point.y - c.screenR - 6 - size.height,
                              width: size.width, height: size.height)
            if rect.minY < safe.minY { rect.origin.y = c.point.y + c.screenR + 6 }   // 顶部放不下就放到星球下方
            rect.origin.x = min(max(rect.minX, safe.minX), safe.maxX - rect.width)
            guard safe.intersects(rect) else { continue }
            let padded = rect.insetBy(dx: -4, dy: -3)
            if c.id != selected, placed.contains(where: { $0.intersects(padded) }) { continue }
            placed.append(padded)
            visible.insert(c.id)
            label.frame = rect
            label.isHighlightedLabel = c.id == selected
        }
        let k = CGFloat(min(1, dt * 9))
        for (id, label) in labels {
            let target: CGFloat = visible.contains(id) ? 1 : 0
            var a = labelAlpha[id] ?? 0
            a += (target - a) * k
            if target == 0 && a < 0.02 { a = 0 }
            labelAlpha[id] = a
            label.alpha = a
        }
    }

    // MARK: 手势

    @objc private func handlePan(_ g: UIPanGestureRecognizer) {
        switch g.state {
        case .began:
            controller.isInteracting = true
            onInteract?()
        case .changed:
            let t = g.translation(in: scnView)
            controller.orbit(dx: t.x, dy: t.y)
            g.setTranslation(.zero, in: scnView)
        default:
            controller.isInteracting = false
            controller.markInteraction()
        }
    }

    @objc private func handlePinch(_ g: UIPinchGestureRecognizer) {
        switch g.state {
        case .began:
            controller.isInteracting = true
            pinchStartDistance = controller.distance
            onInteract?()
        case .changed:
            controller.zoom(to: pinchStartDistance / Float(max(g.scale, 0.05)))
        default:
            controller.isInteracting = false
            controller.markInteraction()
        }
    }

    @objc private func handleTap(_ g: UITapGestureRecognizer) {
        onInteract?()
        if let id = controller.planetID(at: g.location(in: scnView), in: scnView) {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            controller.select(id)
        } else if controller.selectedID != nil {
            controller.deselect()
        }
    }
}

/// CADisplayLink 会强引用 target；用代理打破循环。
@MainActor
final class DisplayLinkProxy: NSObject {
    weak var target: CosmosHostView?
    init(target: CosmosHostView) { self.target = target }
    @objc func tick(_ link: CADisplayLink) { target?.tick(link) }
}

/// 星球名称：≥12pt 半粗体、半透明深色底、单行截断（最宽 170pt）。
final class PlanetLabel: UILabel {
    private let insets = UIEdgeInsets(top: 3, left: 8, bottom: 3, right: 8)
    static let maxWidth: CGFloat = 170

    var isHighlightedLabel = false {
        didSet {
            guard oldValue != isHighlightedLabel else { return }
            backgroundColor = isHighlightedLabel ? UIColor.white.withAlphaComponent(0.92) : UIColor.black.withAlphaComponent(0.55)
            textColor = isHighlightedLabel ? UIColor(red: 0.02, green: 0.04, blue: 0.12, alpha: 1) : .white
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        let base = UIFont.systemFont(ofSize: 12, weight: .semibold)
        font = UIFontMetrics(forTextStyle: .caption1).scaledFont(for: base, maximumPointSize: 15)
        adjustsFontForContentSizeCategory = true
        textColor = .white
        backgroundColor = UIColor.black.withAlphaComponent(0.55)
        layer.cornerRadius = 9
        layer.masksToBounds = true
        layer.borderWidth = 0.5
        layer.borderColor = UIColor.white.withAlphaComponent(0.18).cgColor
        lineBreakMode = .byTruncatingTail
        numberOfLines = 1
        isAccessibilityElement = false
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override var text: String? { didSet { cachedSize = nil } }
    private var cachedSize: CGSize?

    var fittingSize: CGSize {
        if let cachedSize { return cachedSize }
        let s = super.sizeThatFits(CGSize(width: Self.maxWidth, height: 40))
        let size = CGSize(width: min(ceil(s.width) + insets.left + insets.right, Self.maxWidth),
                          height: ceil(s.height) + insets.top + insets.bottom)
        cachedSize = size
        return size
    }

    override func drawText(in rect: CGRect) { super.drawText(in: rect.inset(by: insets)) }
}

// MARK: - 列表视图（按星系分组、可滚动）

struct CosmosListView: View {
    let galaxies: [GalaxyInfo]
    let selectedGalaxy: Int
    var onOpen: (String) -> Void
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 8, pinnedViews: [.sectionHeaders]) {
                    ForEach(galaxies) { g in
                        Section {
                            ForEach(model.catalog.datasets(inGalaxy: g.no)) { d in
                                Button { onOpen(d.id) } label: {
                                    DatasetRow(dataset: d).glassCard(cornerRadius: 20)
                                }
                                .buttonStyle(.plain)
                            }
                        } header: {
                            GalaxySectionHeader(galaxy: g)
                                .id("galaxy-\(g.no)")
                        }
                    }
                }
                .padding(.bottom, 12)
            }
            .scrollIndicators(.hidden)
            .onAppear { proxy.scrollTo("galaxy-\(selectedGalaxy)", anchor: .top) }
            .onChange(of: selectedGalaxy) { _, no in
                withAnimation(.easeInOut(duration: 0.35)) { proxy.scrollTo("galaxy-\(no)", anchor: .top) }
            }
        }
    }
}

struct GalaxySectionHeader: View {
    let galaxy: GalaxyInfo
    var body: some View {
        let c = DesignTokens.Colors.galaxy(galaxy.no)
        HStack(spacing: 10) {
            Text(verbatim: "\(galaxy.no)")
                .font(.footnote.weight(.bold).monospacedDigit())
                .foregroundStyle(Color.black)
                .frame(width: 26, height: 26)
                .background(c, in: Circle())
            Text(loc(galaxy.nameZh))
                .font(.subheadline.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
            Spacer(minLength: 6)
            Text("\(galaxy.count) 个库")
                .font(.caption)
                .foregroundStyle(DesignTokens.Colors.ink3)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(DesignTokens.Colors.bg0.opacity(0.88), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(c.opacity(0.45), lineWidth: 1))
        .padding(.top, 6)
        .dynamicTypeSize(...DesignTokens.TypeCap.controls)
        .accessibilityAddTraits(.isHeader)
    }
}
