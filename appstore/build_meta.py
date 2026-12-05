#!/usr/bin/env python3
"""Writes appstore/metadata.json (App Store text for OiOi Data Cosmos 1.0.2) and checks Apple's length limits."""
import json, os

EN_DESC = """OiOi Data Cosmos is a pocket atlas of 243 public medical and cross-disciplinary research databases, arranged as 11 galaxies you can explore in 3D. It helps researchers, clinicians and students answer the practical questions that come before any analysis: Which database fits my question? How authoritative is it? How do I get access, and how long will it take?

11 galaxies
Clinical, ICU & Perioperative · Population Cohorts & Surveys · Oncology & Omics · Medical Imaging · Sleep & Physiological Signals · Drugs & Clinical Trials · Medical AI Benchmarks & Challenges · Medical Text & Multimodal Corpora · Transferable General AI Data & Platforms · Terminologies, Ontologies & Standards · Cross-domain Resources

What each entry covers
· Authority and impact: publisher, sample size, time span, and citation counts of the reference paper from OpenAlex
· Freshness: latest version and last update as stated on the official site
· Access: a 1-5 access level, fee, approval time, and whether individuals can apply
· Step-by-step registration: what to prepare, the steps in order, and common pitfalls
· Access from China: an availability note for researchers based in China
· Large language models: what the official terms say about sending the data to cloud LLMs
· Official source links and the date each entry was checked

Tools
· 3D cosmos: drag to rotate, pinch to zoom, tap a planet to fly in; or switch to a list of all 11 galaxies
· Search across all 243 databases
· Variable radar (illustrative): find candidate databases by keyword (with Chinese, English and Japanese synonyms), specialty and data type; it does not guarantee a database contains a given variable
· Compare: put up to 3 databases side by side
· Access guide: tick off registration steps; your progress stays on your device
· Saved: keep a shortlist

Languages
The interface is in English, Japanese and Simplified Chinese. The detailed write-ups for each database (summaries, access steps, notes) are currently in Chinese and are labelled as such; names, access levels, links and other structured fields are shown in your language.

Privacy
No account, no sign-in, no ads, no analytics, no tracking. The catalogue is built into the app and works offline. Official links open in your browser.

Please note
The information is for research reference only and is not medical advice. Access rules and policies change, so always confirm on the official website before applying. OiOi Data Cosmos is an independent tool; it does not represent any data provider and is not an official partner of any of them. Spotted an error? Email ylx3020129@gmail.com."""

JA_DESC = """OiOi データ星図は、世界の公開医学・学際研究データベース 243 件を 11 の「星系」に整理し、3D で探索できるポケット版アトラスです。解析を始める前の現実的な疑問――どのデータベースが研究課題に合うのか、どれほど信頼できるのか、どう申請し、どれくらい時間がかかるのか――に答えるためのツールです。研究者、臨床医、学生の方へ。

11 の星系
臨床・集中治療・周術期 / 集団コホートと調査 / 腫瘍とオミクス / 医用画像 / 睡眠と生体信号 / 医薬品と臨床試験 / 医療 AI ベンチマークとコンペ / 医療テキストとマルチモーダルコーパス / 転用可能な汎用 AI データと基盤 / 用語・オントロジー・データ標準 / 分野横断リソース

各データベースの情報
・権威性と影響力：提供機関、サンプルサイズ、期間、代表論文の被引用数（OpenAlex）
・更新状況：公式サイトに記載の最新バージョンと最終更新
・アクセス：5 段階のアクセスレベル、費用、審査期間、個人で申請できるか
・申請手順：準備するもの、手順、つまずきやすい点
・中国からのアクセス：中国を拠点とする研究者向けの利用可否メモ
・大規模言語モデル：クラウド LLM にデータを送ることについて公式規約が何と言っているか
・公式の出典リンクと確認日

機能
・3D 星図：ドラッグで回転、ピンチで拡大、惑星をタップして接近。11 星系のリスト表示にも切り替え可能
・243 件の横断検索
・変数レーダー（目安）：キーワード（日中英の同義語に対応）、専門分野、データの種類から候補を絞り込み（特定の変数を含むことを保証するものではありません）
・比較台：最大 3 件を並べて比較
・申請ガイド：手順にチェックを付けて進捗を管理（端末内に保存）
・お気に入り

言語について
画面は日本語・英語・簡体字中国語に対応しています。各データベースの詳しい説明（概要、申請手順、注意点）は現在中国語で、その旨を表示しています。名称、アクセスレベル、リンクなどの項目はお使いの言語で表示されます。

プライバシー
アカウント・ログイン・広告・解析・トラッキングはありません。カタログはアプリに内蔵され、オフラインで使えます。公式リンクはブラウザで開きます。

ご注意
内容は研究の参考情報であり、医療上の助言ではありません。規定や方針は変わるため、申請前に必ず公式サイトでご確認ください。本アプリは独立したツールであり、各データ提供者を代表するものでも公式提携でもありません。誤りのご連絡：ylx3020129@gmail.com"""

ZH_DESC = """OiOi 数据星图收录 243 个全球公开医学及交叉学科数据库，分成 11 个星系，可以在 3D 星图里探索。它帮研究者、临床医生和学生回答动手分析之前最实际的问题：哪个库适合我的课题？它有多权威？怎么注册申请、要等多久？

11 个星系
临床与重症/围术期 · 人群队列与调查 · 肿瘤与组学 · 医学影像 · 睡眠与生理信号 · 药物与临床试验 · 医学 AI 基准与竞赛 · 医学文本与多模态语料 · 可迁移的通用 AI 数据与平台 · 术语、本体与数据标准 · 跨界资源

每个库讲清楚
· 权威性与含金量：发布机构、样本量、时间跨度，代表论文在 OpenAlex 的被引次数
· 更新时间：官网标注的最新版本与最近更新
· 准入：1–5 级准入难度、费用、审批时长、个人能否申请
· 注册方法：要准备的材料、按顺序的步骤、常见坑点
· 中国可及性：在中国开展研究的可及性说明
· 大模型许可：官方条款对把数据发送给云端大模型的规定
· 每条附官方来源链接和核验日期

功能
· 3D 星图：拖动旋转、双指缩放、轻点星球飞近；也可切换为 11 个星系的列表
· 243 个库全文搜索
· 变量雷达（示意）：按关键词（含中英日同义词）、专科和数据类型找候选库，不代表库内一定含某个变量
· 对比台：最多 3 个库并排对比
· 注册指南：逐步勾选，进度只保存在本机
· 收藏：建立自己的候选清单

语言
界面支持简体中文、English、日本語。各库的详细内容（简介、注册步骤、注意事项）目前为中文撰写。

隐私
无需账号、无登录、无广告、无统计、不追踪。目录内置在 App 中，可离线使用；官方链接由系统浏览器打开。

请注意
信息仅供科研参考，不构成医疗建议。各库政策会变化，申请前请以官网为准。本 App 为独立工具，不代表任何数据方，与各数据方均非官方合作。发现错误欢迎来信：ylx3020129@gmail.com"""

META = {
    "version": "1.0.2",
    "build": "12",
    "copyright": "2026 Lixin Yin",
    "releaseType": "AFTER_APPROVAL",  # owner 2026-12-05 13:39: 1.0.2 release automatically once approved (this version only)
    "primaryCategory": "REFERENCE",
    "secondaryCategory": "EDUCATION",
    "privacyPolicyUrl": "https://2023anita.github.io/oioi-data-cosmos/privacy.html",
    "supportUrl": "https://2023anita.github.io/oioi-data-cosmos/support.html",
    "fallbackName": "OiOi Data Cosmos",
    "contentRights": "USES_THIRD_PARTY_CONTENT",
    "healthOrWellnessTopics": True,
    "review": {
        "contactFirstName": "Lixin",
        "contactLastName": "Yin",
        "contactPhone": "+86 17766380822",
        "contactEmail": "ylx3020129@gmail.com",
        "demoAccountRequired": False,
        "notes": (
            "No login, no account and no in-app purchases. The catalogue of 243 public medical and cross-disciplinary research databases "
            "is a static JSON file bundled in the app. The only network request: at launch the app downloads one public static file "
            "(https://2023anita.github.io/oioi-data-cosmos/news.json) for the Data Updates sheet, with no identifiers and no user data; "
            "offline it uses the bundled copy. The Data Updates sheet opens once at launch when there are unread items (bell icon on the Cosmos tab reopens it).\n\n"
            "How to review: open the app. Tab 1 (Cosmos) shows one galaxy in 3D - drag to rotate, pinch to zoom, tap a planet to see a card, "
            "then View details for the full entry. The 3D | List toggle at the top switches to a list of all 11 galaxies; the info button "
            "explains the legend and has the language switch (English / Japanese / Chinese). Other tabs: Variable Radar (illustrative shortlist by keyword, specialty and data type), Compare (up to 3), "
            "Access Guide (step checklist), Saved. Saved items, the comparison and checklist progress are stored only on the device "
            "(UserDefaults); About & Privacy > Clear on-device data removes them.\n\n"
            "External links (official websites, papers, sources) open in Safari only when the user taps them.\n\n"
            "Content: the descriptions are the developer's own short summaries written from each provider's official pages, with links "
            "to those official sources and the date checked; reference-paper titles and citation counts come from OpenAlex (CC0 open "
            "metadata). No dataset files, third-party images or copyrighted text are redistributed; database names are used only to identify them. Detailed write-ups are in Chinese (labelled \"Original text in Chinese\" in the English/Japanese UI).\n\n"
            "It is an informational reference for research planning only: not medical advice, not a medical device, no diagnosis or "
            "treatment, no health data. It does not represent any data provider and is not an official partner.\n\n"
            "Contact: Lixin Yin, ylx3020129@gmail.com, +86 17766380822."),
    },
    "locales": {
        "en-US": {
            "name": "OiOi Data Cosmos",
            "subtitle": "243 medical research databases",
            "promotionalText": "Which medical database fits your study, and how do you get access? Explore 243 public research databases in 11 galaxies, with official sources for every entry.",
            "keywords": "dataset,database,medical,research,cohort,EHR,ICU,imaging,genomics,clinical trial,data access,AI",
            "description": EN_DESC,
            "whatsNew": '• New Data Updates: get notified of major dataset changes (access, pauses, new releases) and what\'s coming, with official sources\n• Fee tiers: free, free for academic use, partly paid and paid, plus a "Usable for me" filter on Home\n• China access rechecked against the latest NIH and PhysioNet restrictions\n• Approval times and last-updated dates filled in; datasets not updated in 3+ years are flagged',
        },
        "ja": {
            "name": "OiOi データ星図",
            "subtitle": "医学研究データベース243件の星図",
            "promotionalText": "研究に合う医学データベースはどれ？どう申請する？公開研究データベース 243 件を 11 の星系で探索。各項目に公式の出典と確認日つき。",
            "keywords": "データセット,コホート,電子カルテ,ICU,医用画像,ゲノム,臨床試験,AI",
            "description": JA_DESC,
            "whatsNew": '• 「データの動き」を追加：アクセス変更・一時停止・新バージョンなどの重要な変更と今後の更新を公式ソース付きでお知らせ\n• 料金区分：無料・学術無料・一部有料・有料を表示し、ホームで「使える」絞り込みが可能に\n• NIH と PhysioNet の最新の制限に合わせて中国からのアクセス可否を再確認\n• 審査期間と最終更新日を補完し、3年以上更新のないデータベースを表示',
        },
        "zh-Hans": {
            "name": "OiOi 数据星图",
            "subtitle": "243 个医学科研数据库的星图",
            "promotionalText": "哪个医学数据库适合你的课题？怎么注册、要等多久？在 11 个星系里探索 243 个公开科研数据库，每条附官方来源与核验日期。",
            "keywords": "数据集,科研,队列,电子病历,重症,医学影像,基因组,临床试验,大模型,AI",
            "description": ZH_DESC,
            "whatsNew": '• 新增“数据动态”：数据库有重大变化（准入、暂停、新版本）或即将更新时提醒，附官方来源\n• 费用分级：免费、学术免费、部分收费、收费一目了然，首页可筛选“我能用”\n• 复核中国可及性：NIH 受控库与 PhysioNet 最新限制已更新\n• 补全审批周期与最近更新时间，3 年以上未更新的库会标出',
        },
    },
}

LIMITS = {"name": 30, "subtitle": 30, "promotionalText": 170, "description": 4000}
ok = True
for loc, d in META["locales"].items():
    for k, n in LIMITS.items():
        if len(d[k]) > n:
            ok = False
        print(f"{loc:8} {k:16} {len(d[k]):5}/{n}")
    kb = len(d["keywords"].encode("utf-8"))
    print(f"{loc:8} keywords bytes   {kb:5}/100")
    ok &= kb <= 100
print("review notes", len(META["review"]["notes"]), "/4000")
ok &= len(META["review"]["notes"]) <= 4000
json.dump(META, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "metadata.json"), "w"), ensure_ascii=False, indent=1)
print("OK" if ok else "LIMIT EXCEEDED")
