// OiOi 数据星图 · Data Cosmos
// Copyright (c) 2026 Lixin Yin. Code: MIT License. Artwork: all rights reserved.
//
// App 内语言切换：跟随系统 / 中文 / English / 日本語。即时生效：
// - SwiftUI 文本：根视图注入 .environment(\.locale) 并以语言为 id 重建界面；
// - locString()（无障碍朗读、分享文本、Canvas 文字）：从对应 .lproj 取字符串。
// 系统“设置 → 数据星图 → 语言”的单 App 语言设置在“跟随系统”时同样生效（Info.plist 声明了 zh-Hans/en/ja）。

import Foundation
import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
    case system
    case zhHans = "zh-Hans"
    case en
    case ja

    var id: String { rawValue }

    static let storageKey = "dc.language"
    static let supportedCodes = ["zh-Hans", "en", "ja"]

    /// 选项名：每种语言用自己的文字，“跟随系统”随当前界面语言本地化。
    var nativeName: String? {
        switch self {
        case .system: return nil
        case .zhHans: return "中文"
        case .en: return "English"
        case .ja: return "日本語"
        }
    }

    /// 实际使用的 lproj 代码
    var resolvedCode: String {
        if self != .system { return rawValue }
        return Bundle.preferredLocalizations(from: Self.supportedCodes, forPreferences: Locale.preferredLanguages).first
            ?? "zh-Hans"
    }

    var locale: Locale { Locale(identifier: resolvedCode) }

    static func from(_ raw: String) -> AppLanguage { AppLanguage(rawValue: raw) ?? .system }
}

enum L10n {
    /// locString() 使用的字符串包；随 App 内语言切换更新。
    private(set) static var bundle: Bundle = .main

    static func apply(_ language: AppLanguage) {
        let code = language.resolvedCode
        if let path = Bundle.main.path(forResource: code, ofType: "lproj"), let b = Bundle(path: path) {
            bundle = b
        } else {
            bundle = .main
        }
    }
}

/// 语言选择（关于页 / 图例页共用）。
struct LanguagePicker: View {
    @AppStorage(AppLanguage.storageKey) private var raw = AppLanguage.system.rawValue

    var body: some View {
        Picker(selection: $raw) {
            ForEach(AppLanguage.allCases) { lang in
                if let name = lang.nativeName {
                    Text(verbatim: name).tag(lang.rawValue)
                } else {
                    Text("跟随系统").tag(lang.rawValue)
                }
            }
        } label: {
            Label("语言", systemImage: "globe")
        }
        .pickerStyle(.segmented)
        .accessibilityLabel(Text("语言"))
    }
}
