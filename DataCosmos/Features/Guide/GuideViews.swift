// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.
//
// 页签 4：注册指南 —— 分步（可勾选，进度只存在本机）+ 所需材料 + 坑点（目录原文）。

import SwiftUI

struct GuideTabView: View {
    @Environment(AppModel.self) private var model
    @State private var showPicker = false

    var body: some View {
        Group {
            if let id = model.guideDatasetID, let d = model.catalog[id] {
                GuideDetailView(dataset: d, embedded: true) { showPicker = true }
            } else {
                ContentUnavailableView(LocalizedStringKey("选择一个数据库"), systemImage: "list.number",
                                       description: Text("从档案页点“开始注册指南”，或在这里选择。"))
            }
        }
        .sheet(isPresented: $showPicker) {
            GuidePicker { id in
                model.guideDatasetID = id
                showPicker = false
            }
        }
    }
}

struct GuideDetailView: View {
    let dataset: Dataset
    var embedded = false
    var onSwitch: (() -> Void)? = nil
    @Environment(AppModel.self) private var model

    private var plan: GuidePlan { GuidePlan(dataset) }

    var body: some View {
        let plan = self.plan
        let done = model.completedSteps(dataset.id)
        let next = plan.nextStep(completed: done)
        ZStack {
            DeepSpaceBackground(tint: DesignTokens.Colors.galaxy(dataset.galaxyNo))
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.section) {
                    header(plan: plan, done: done)
                    stepsCard(plan: plan, done: done, next: next)
                    if !plan.materials.isEmpty { materialsCard(plan) }
                    if !plan.pitfalls.isEmpty { pitfallsCard(plan) }
                    Text("步骤与材料取自目录（核验 \(dataset.verifiedAt ?? "—")），以官方页面为准。勾选进度只保存在本机。")
                        .font(.caption2)
                        .foregroundStyle(DesignTokens.Colors.ink3)
                }
                .padding(.horizontal, DesignTokens.Spacing.page)
                .padding(.bottom, 16)
                .readableColumn()
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        // 页签内嵌时不要导航栏（“换一个库”改为标题区的小按钮），推入时保留返回按钮。
        .toolbar(embedded ? .hidden : .automatic, for: .navigationBar)
        .safeAreaInset(edge: .bottom) { bottomBar(plan: plan, next: next) }
    }

    private func header(plan: GuidePlan, done: Set<Int>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Text("注册指南").font(.caption.weight(.semibold)).foregroundStyle(DesignTokens.Colors.ink3)
                TierBadge(tier: dataset.accessTier)
                Spacer(minLength: 8)
                if let onSwitch {
                    Button(action: onSwitch) { Label("换一个库", systemImage: "arrow.left.arrow.right") }
                        .actionButton(compact: true)
                }
            }
            .dynamicTypeSize(...DesignTokens.TypeCap.controls)
            headerBody(plan: plan, done: done)
            OriginalChineseNote()
        }
        .padding(.top, embedded ? 8 : 4)
    }

    private func headerBody(plan: GuidePlan, done: Set<Int>) -> some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text("\(dataset.nameEn) 申请路线")
                    .font(DesignTokens.Typography.pageTitle)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
                Text(verbatim: [dataset.fee, dataset.approvalTime.map { String($0.prefix(40)) }]
                    .compactMap { $0 }.joined(separator: " · "))
                    .font(.caption)
                    .foregroundStyle(DesignTokens.Colors.ink2)
                    .lineLimit(2)
                if dataset.individualEligible == false {
                    Label("须机构申请", systemImage: "building.2").font(.caption.weight(.semibold))
                        .foregroundStyle(DesignTokens.Colors.tier(.institutional))
                }
            }
            Spacer(minLength: 8)
            ProgressRing(progress: plan.progress(completed: done),
                         label: "\(done.intersection(Set(plan.steps.indices)).count)/\(plan.steps.count)")
                .frame(width: DesignTokens.Control.ring, height: DesignTokens.Control.ring)
        }
    }

    private func stepsCard(plan: GuidePlan, done: Set<Int>, next: Int?) -> some View {
        Card {
            SectionTitle(title: "分步", systemImage: "list.number")
            VStack(alignment: .leading, spacing: 2) {
            ForEach(Array(plan.steps.enumerated()), id: \.offset) { i, step in
                let isDone = done.contains(i)
                let isNext = next == i
                Button {
                    model.setStep(i, done: !isDone, for: dataset.id)
                } label: {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Image(systemName: isDone ? "checkmark.circle.fill" : (isNext ? "\(min(i + 1, 50)).circle.fill" : "\(min(i + 1, 50)).circle"))
                            .font(.body)
                            .foregroundStyle(isDone ? DesignTokens.Colors.tier(.openDownload) : (isNext ? DesignTokens.Colors.focus : DesignTokens.Colors.ink3))
                        Text(verbatim: step)
                            .font(DesignTokens.Typography.reading)
                            .lineSpacing(3)
                            .foregroundStyle(isDone ? DesignTokens.Colors.ink3 : Color.white)
                            .strikethrough(isDone, color: DesignTokens.Colors.ink3)
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                        if isNext {
                            Text("下一步").font(.caption2.weight(.bold)).foregroundStyle(DesignTokens.Colors.focus)
                                .fixedSize()
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(isNext ? DesignTokens.Colors.focus.opacity(0.08) : .clear,
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isDone ? .isSelected : [])
                .accessibilityHint(Text("轻点切换完成状态"))
            }
            }
            .dynamicTypeSize(...DesignTokens.TypeCap.reading)
        }
        .sensoryFeedback(.success, trigger: done.count)
    }

    private func materialsCard(_ plan: GuidePlan) -> some View {
        Card {
            SectionTitle(title: "所需材料", systemImage: "doc.on.clipboard")
            ForEach(plan.materials, id: \.self) { m in
                Label { Text(verbatim: m).font(DesignTokens.Typography.reading).lineSpacing(2) } icon: { Image(systemName: "checkmark.square") }
                    .dynamicTypeSize(...DesignTokens.TypeCap.reading)
            }
        }
    }

    private func pitfallsCard(_ plan: GuidePlan) -> some View {
        Card(stroke: Color(red: 0.98, green: 0.57, blue: 0.24).opacity(0.7)) {
            HStack {
                SectionTitle(title: "坑点提醒", systemImage: "exclamationmark.triangle")
                Image("CuratorCapybara").resizable().scaledToFit().frame(width: 36, height: 36).accessibilityHidden(true)
            }
            ForEach(plan.pitfalls) { p in
                VStack(alignment: .leading, spacing: 3) {
                    Text(loc(p.kind.titleKey)).font(.caption.weight(.bold))
                        .foregroundStyle(p.kind == .llm ? DesignTokens.Colors.redLine : Color.orange)
                    Text(verbatim: p.textZh).font(.caption).foregroundStyle(DesignTokens.Colors.ink2)
                }
            }
        }
    }

    private func bottomBar(plan: GuidePlan, next: Int?) -> some View {
        ActionBar {
            ShareLink(item: materialsText(plan)) {
                Label("材料清单", systemImage: "square.and.arrow.up")
            }
            .actionButton()
            if let u = dataset.homepageURL {
                Link(destination: u) {
                    if let next {
                        Label { Text("打开官网 · 第 \(next + 1) 步") } icon: { Image(systemName: "safari") }
                    } else {
                        Label("打开官网", systemImage: "safari")
                    }
                }
                .actionButton(prominent: true)
                .layoutPriority(1)
            }
        }
    }

    private func materialsText(_ plan: GuidePlan) -> String {
        var lines = ["\(dataset.nameEn) — \(locString("所需材料"))"]
        lines += plan.materials.map { "☐ \($0)" }
        lines.append("")
        lines.append(locString("分步"))
        lines += plan.steps.enumerated().map { "\($0.offset + 1). \($0.element)" }
        if let h = dataset.homepage { lines.append(h) }
        lines.append(locString("来自 OiOi 数据星图（以官方页面为准）"))
        return lines.joined(separator: "\n")
    }
}

struct ProgressRing: View {
    let progress: Double
    let label: String
    var body: some View {
        ZStack {
            Circle().stroke(Color.white.opacity(0.12), lineWidth: 5)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(DesignTokens.Colors.tier(.openDownload), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(DesignTokens.Motion.spring, value: progress)
            Text(verbatim: label)
                .font(.footnote.weight(.bold).monospacedDigit())
                .minimumScaleFactor(0.7)
                .lineLimit(1)
                .padding(.horizontal, 6)
        }
        .dynamicTypeSize(...DesignTokens.TypeCap.controls)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("进度"))
        .accessibilityValue(Text(verbatim: label))
    }
}

struct GuidePicker: View {
    var onPick: (String) -> Void
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    var body: some View {
        var f = DatasetFilter()
        f.query = query
        let pinned = (model.compare.ids + model.favorites).compactMap { model.catalog[$0] }
        let hits = query.isEmpty ? [] : f.apply(to: model.catalog.datasets)
        return NavigationStack {
            List {
                if query.isEmpty && !pinned.isEmpty {
                    Section { ForEach(Array(Set(pinned)).sorted { $0.nameEn < $1.nameEn }) { d in row(d) } } header: {
                        Text("对比台与收藏")
                    }
                }
                Section { ForEach(query.isEmpty ? Array(model.catalog.datasets.prefix(40)) : hits) { d in row(d) } }
            }
            .listStyle(.plain)
            .searchable(text: $query, prompt: Text("搜索库名"))
            .navigationTitle(Text("选择数据库"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } } }
        }
    }

    private func row(_ d: Dataset) -> some View {
        Button { onPick(d.id) } label: { DatasetRow(dataset: d) }
    }
}
