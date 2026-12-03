# OiOi 数据星图 · Data Cosmos — iOS v1（SwiftUI）

243 个医学研究数据库 × 11 个星系的 3D 星图。iPhone + iPad，iOS 18+，zh-Hans 为主（en / ja）。
无账号、无网络请求、无分析追踪 —— App Store 隐私标签 **Data Not Collected**。

© 2026 Lixin Yin · 代码 MIT（`LICENSE`）· 美术保留所有权利（`ART_LICENSE.md`）· Bundle ID `com.oioiacademy.datacosmos`

## 构建
```bash
python3 ../catalog/merge_overlays.py      # 目录 + work/overlays → DataCosmos/Resources/catalog.json
python3 tools/build_strings.py            # 翻译表 → Localizable.xcstrings / InfoPlist.xcstrings
python3 tools/palette_check.py            # 星系色 vs 语义色 ΔE 检查
brew install xcodegen && xcodegen generate
open DataCosmos.xcodeproj                 # Xcode 26（iOS 26 SDK；最低部署 iOS 18）
```
没有 Xcode 时：`SWIFT_BIN=… tools/linux_check.sh` —— 在 Linux 上编译并运行 Core + 全部单元测试，并对所有 Swift 文件做语法解析。

## 结构
| 路径 | 内容 |
|---|---|
| `DataCosmos/Core/` | 纯 Foundation：Codable 模型（对齐 catalog/SCHEMA.md + 合并字段）、筛选/搜索、变量雷达匹配、对比台、注册指南、本机存储、星系布局、色板（含 CIEDE2000）。可在 Linux 编译测试。 |
| `DataCosmos/Cosmos/` | SceneKit 3D 旋臂星系：点精灵星云、按数据类型的 shader 星球、中国可及性光环、点击飞入；减少动效 / 2D 模式下的静态星图。 |
| `DataCosmos/Design/` | DesignTokens、Liquid Glass（iOS 26 `glassEffect`，旧系统 `.ultraThinMaterial`）、徽章、宝石、准入阶梯、专科雷达。 |
| `DataCosmos/Features/` | 五个页签（星图 / 变量雷达 / 对比台 / 注册指南 / 收藏）+ 数据库档案页 + 关于与隐私。 |
| `DataCosmosTests/` | 解码、覆盖合并结果、筛选、雷达、对比、指南、存储、布局、色板（28 个测试）。 |
| `.github/workflows/` | CI（模拟器编译 + 单元测试）；推 `ios-v*` tag → fastlane 签名上传 TestFlight 内部测试。 |
| `fastlane/` | TestFlight lane 草稿（密钥全部来自环境变量）。 |
| `tools/` | 字符串目录生成/校验、色板检查、Linux 校验脚本。 |

## 星系主色 v2（`Core/Design/Palette.swift`，图示 `docs/palette_v2.png`）
红/黄/绿只留给准入阶梯与中国可及性光环；星系色全部在青—蓝—紫—品红—珍珠区间。
验收：每个星系色与任一语义色 ΔE00 ≥ 15（v1 最差 6.9），星系两两 ΔE00 ≥ 10.5。

| # | 星系 | v1 | v2 |
|---|---|---|---|
| 1 | 临床与重症/围术期 | #FF6B6B 珊瑚 | **#3D63FF 钴蓝** |
| 2 | 人群队列与调查 | #FFB547 琥珀 | **#FFB3E1 樱粉** |
| 3 | 肿瘤与组学 | #FF5FB4 玫红 | #FF5FB4（保留） |
| 4 | 医学影像 | #45D4FF 青 | #45D4FF（保留） |
| 5 | 睡眠与生理信号 | #8F7CFF 薰衣草 | #8F7CFF（保留） |
| 6 | 药物与临床试验 | #7FE07A 绿 | **#1FA0F0 天青** |
| 7 | 医学 AI 基准与竞赛 | #C266FF 紫 | #C266FF（保留） |
| 8 | 医学文本与多模态语料 | #2EE6C8 青绿 | **#8AFBFF 极光青** |
| 9 | 可迁移的通用 AI 数据与平台 | #A9BCFF 长春花 | **#E2B8FF 丁香** |
| 10 | 术语、本体与数据标准 | #F3D36B 金 | **#FF7AF0 霓虹品红** |
| 11 | 跨界资源 | #D7E3F4 珍珠银 | #D7E3F4（保留） |

除要求的 2/6/10 外，1（珊瑚 vs 红 ΔE 6.9）、8（青绿 vs 绿 9.2）、9（长春花 vs 未标注灰 10.1）也撞语义色，一并改了。
对比台槽位色改为 #7FDBFF / #B79CFF / #FFC6E8（原珊瑚也撞红）。主按钮用品牌粉 #FF6B9E，“下一步”高亮用冰蓝。

## 关键设计决策
- **3D 用 SceneKit**：iOS 18 上点精灵、命中测试、相机动画、`preferredFramesPerSecond = 120` 都成熟。SceneKit 自 iOS 26 起被 Apple 软弃用（继续可用、只做维护），所以布局（`CosmosLayout`）与渲染解耦，日后只需替换 `Cosmos/` 两个文件迁到 RealityKit。
- **数据只读打包**：`catalog.json` 由 `catalog/merge_overlays.py` 生成（目录 + 三个覆盖文件 + 派生字段）。App 不联网，也不在运行时合并。
- **派生值标注依据**：光环颜色有 `basis`（结构化核验 / 关键词规则 v0 / 无）；宝石标“v0 规则估算”。当前打包目录已合并三个覆盖文件：光环 243 库全部来自 china_access 结构化判定；“学术影响”243 库全部改用 OpenAlex `impact_score`（档案页显示方法、被引数、DOI 与匹配置信）；13 个低置信条目按复核结果覆盖并显示复核说明。
- **来源诚实**：目录 v0 只有库级 `sources`。档案页每条事实显示“库级来源 + 核验日期”，有字段级来源（来自覆盖文件）时才显示“字段来源”及链接，不替事实猜对应链接。
- **变量雷达 = 示意**：目录无变量字段，只按专科 + 数据类型筛选，关键词只影响排序（有单元测试保证不增减候选）。
- **本地化**：界面文案三语；目录事实文本（摘要、步骤、条款摘录）保持中文原文不机翻。中文界面显示中文库名，en/ja 显示英文库名。
- **无障碍**：3D 星图对 VoiceOver 不可读，提供 2D 星图（每颗星球是按钮）与列表；“减少动效”时自动用静态 2D 星图、宝石与阶梯不做动画；动态字体下详情页卡片改为上下排。
- **本机存储**：收藏、对比台（≤3）、指南勾选进度、最近星系 → UserDefaults（PrivacyInfo 声明 CA92.1）。

## 本地已验证 / 无法在本地验证
已验证（Linux，Swift 6.1.2 工具链）：Core 全部源码 + 28 个 XCTest 用 `-warnings-as-errors` 编译通过并全部通过；全部 28 个 Swift 文件 `swiftc -parse` 语法通过；Python 合并脚本 8 个测试通过；String Catalog 键与源码同步（235 键 × zh-Hans/en/ja）；色板 ΔE 检查通过；plist / YAML 可解析。

无法在本地验证（需要 Mac + Xcode 26）：
1. SwiftUI / SceneKit / UIKit 代码的**类型检查与编译**（Linux 无这些框架，只做了语法解析 + 人工自查）。
2. SceneKit **着色器字符串**（Metal shader modifier）只在运行时编译；写错会在控制台报错、星球变洋红色，需要真机目测 8 种材质。
3. Liquid Glass 实际观感（iOS 26）与 iOS 18 降级效果；120Hz 是否生效（Instruments / 真机）。
4. 3D 命中测试、飞入动画、轨道相机与 SwiftUI 导航的配合；iPad 侧边栏布局、横屏。
5. `xcodegen generate`、模拟器单元测试、fastlane 签名与 TestFlight 上传（均未运行，也未碰 App Store Connect）。
6. 中文以外语言下的排版长度（en/ja 文案较长处可能截断）。
