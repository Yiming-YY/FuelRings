import Foundation

public enum ResolvedLanguage: String, Equatable, Sendable {
    case zhHans = "zh-Hans"
    case en = "en"
    case ja = "ja"
}

public enum AppLanguage: String, CaseIterable, Codable, Identifiable, Sendable {
    case system
    case zhHans
    case en
    case ja

    public var id: String { rawValue }

    public func resolved(preferredLanguages: [String] = Locale.preferredLanguages) -> ResolvedLanguage {
        switch self {
        case .zhHans:
            return .zhHans
        case .en:
            return .en
        case .ja:
            return .ja
        case .system:
            guard let first = preferredLanguages.first?.lowercased() else {
                return .en
            }
            if first.hasPrefix("zh") {
                return .zhHans
            }
            if first.hasPrefix("ja") {
                return .ja
            }
            return .en
        }
    }

    public func optionLabel(for uiLang: ResolvedLanguage) -> String {
        switch self {
        case .system:
            return L10n.string(.langSystem, language: uiLang)
        case .zhHans:
            return "中文"
        case .en:
            return "EN"
        case .ja:
            return "日本語"
        }
    }
}

public enum L10n {
    public enum Key {
        case tabOverview
        case tabAppearance
        case tabSettings
        case widgetTitle
        case syncPrefix
        case widgetSyncing
        case widgetUpdated
        case syncFailed
        case refreshing
        case lastSync
        case quit
        case refreshTooltip
        case fullQuota
        case noData
        case staleReading, keychainError
        case waitSync
        case shortWindow5h
        case longWindow7d
        case resetSuffix
        case voucherBadge
        case extraBalanceBadge
        case guideTitle
        case guideDone
        case guideStep1
        case guideStep2
        case agNotReady
        case codexNotReady
        case claudeCodeNotReady
        case pickAgy
        case styleSeparate
        case styleConcentric
        case saturationLabel
        case depthLabel
        case themeSunsetPlum
        case themeWeatherSlate
        case themeSoftCharcoal
        case themeMidnightViolet
        case themePineTeal
        case themeAmberDusk
        case themeCustom
        case sectionGeneral
        case launchAtLogin
        case launchAtLoginDesc
        case launchAtLoginAppOnly
        case refreshFrequency
        case activityDebounceHint
        case sec30
        case min1
        case min3
        case min5
        case showMenuBarIcon
        case showMenuBarIconDesc
        case menuBarDisplay
        case menuBarIconOnly
        case menuBarLowDot
        case languageLabel
        case langSystem
        case sectionProviders
        case providersHint
        case sectionAlerts
        case lowQuotaAlert
        case lowQuotaAlertDesc
        case belowPercent
        case fullRecoveryAlert
        case fullRecoveryAlertDesc
        case alertsFootnote
        case sectionDataAndConfig
        case claudeSourceTitle
        case claudeSourceAuto
        case claudeSourceAntigravity
        case claudeSourceClaudeCode
        case claudeSourceKeychainHint
        case agyExecutableLabel
        case agyAutoDetected
        case agyNotFound
        case changeButton
        case resetButton
        case demoMode
        case demoModeDesc
        case configFolder
        case openFolder
        case desktopGuideSetting
        case desktopGuideSettingDesc
        case viewButton
        case watcherActive
        case alertLowTitle
        case alertLowBodyPrefix
        case alertLowResetPrefix
        case alertFullTitle
        case alertFullBodySuffix
        case previewMediumTooltip
        case previewSmallTooltip
        case smallWidgetCaption
        case smallWidgetEditTip
        case dataSourceLabel
        case connectedStatus
        case useClaudeCode
        case pickAgyPanelTitle
        case launchAtLoginErrorTitle
        case bgModeAuto
        case bgModeLight
        case bgModeDark
        case bgModeCustom
        case bgModeAutoDesc
        case bgModeLightDesc
        case bgModeDarkDesc
        case bgModeCustomHint
        case feedbackTitle
        case feedbackDesc
        case reportBugButton
        case suggestFeatureButton
        case statusBarTooltip
        case weeklyExhausted
        case accountRestricted
        case resetTimeDisplayLabel
        case resetTimeCountdown
        case resetTimeWeekday
        case resetTimeDate
        case barkPushTitle
        case barkPushDesc
        case barkURLPlaceholder
        case barkTestButton
        case barkTestSending
        case barkTestSuccess
        case barkTestInvalidURL
        case barkTestTitle
        case barkTestBody
        case iCloudMirrorTitle
        case iCloudMirrorDesc
        case iCloudMirrorScriptableTarget
        case iCloudMirrorDriveTarget
        case iCloudMirrorUnavailable
    }

    private static func pick(_ zhHans: String, _ en: String, _ ja: String, for language: ResolvedLanguage) -> String {
        switch language {
        case .zhHans: return zhHans
        case .en: return en
        case .ja: return ja
        }
    }

    public static func string(_ key: Key, language: ResolvedLanguage) -> String {
        let pair: (String, String, String)
        switch key {
        case .tabOverview: pair = ("概览", "Overview", "概要")
        case .tabAppearance: pair = ("外观", "Style", "外観")
        case .tabSettings: pair = ("设置", "Settings", "設定")
        case .widgetTitle: pair = ("AI 额度", "AI Quota", "AI クォータ")
        case .syncPrefix: pair = ("同步", "Sync", "同期")
        case .widgetSyncing: pair = ("同步中…", "Syncing…", "同期中…")
        case .widgetUpdated: pair = ("已更新", "Updated", "更新済")
        case .syncFailed: pair = ("异常", "Error", "エラー")
        case .refreshing: pair = ("正在同步...", "Syncing...", "同期中...")
        case .lastSync: pair = ("上次同步", "Synced", "最終同期")
        case .quit: pair = ("退出", "Quit", "終了")
        case .refreshTooltip: pair = ("立即同步最新额度", "Refresh quotas now", "今すぐクォータを同期")
        case .fullQuota: pair = ("满额", "Full", "満額")
        case .noData: pair = ("无数据", "No data", "データなし")
        case .staleReading: pair = ("已过期", "Stale", "古いデータ")
        case .keychainError: pair = ("无法访问钥匙串，请重试", "Keychain unavailable. Please retry.", "キーチェーンを確認してください")
        case .waitSync: pair = ("等待同步", "Pending", "同期待ち")
        case .shortWindow5h: pair = ("5h 窗口", "5h Window", "5時間枠")
        case .longWindow7d: pair = ("7天窗口", "Weekly Window", "週間枠")
        case .resetSuffix: pair = ("恢复", "Reset", "回復")
        case .voucherBadge: pair = ("重置券", "Reset Credits", "リセット券")
        case .extraBalanceBadge: pair = ("余额", "Credits", "残高")
        case .guideTitle: pair = ("如何添加到 macOS 桌面？", "Add Widget to macOS Desktop", "デスクトップへの追加方法")
        case .guideDone: pair = ("知道了", "Got it", "閉じる")
        case .guideStep1: pair = (
            "1. 保持本应用在菜单栏运行（或开启「开机自启动」）。",
            "1. Keep FuelRings running in the Menu Bar (or enable Launch at Login).",
            "1. メニューバーでアプリを起動したままにします（自動起動を推奨）。"
        )
        case .guideStep2: pair = (
            "2. 桌面空白处右键 → 「编辑小组件...」→ 搜索 FuelRings 拖到桌面。",
            "2. Right-click desktop → Edit Widgets... → search FuelRings and drag it.",
            "2. デスクトップを右クリック → 「ウィジェットを編集...」→ FuelRings を追加。"
        )
        case .agNotReady: pair = ("Antigravity 未就绪", "Antigravity Unavailable", "Antigravity 未接続")
        case .codexNotReady: pair = ("OpenAI Codex 未就绪", "OpenAI Codex Unavailable", "OpenAI Codex 未接続")
        case .claudeCodeNotReady: pair = ("Claude Code 未就绪", "Claude Code Unavailable", "Claude Code 未接続")
        case .pickAgy: pair = ("选择 agy...", "Locate agy...", "agy を選択...")
        case .styleSeparate: pair = ("独立环", "Individual", "個別リング")
        case .styleConcentric: pair = ("同心双环", "Concentric", "二重リング")
        case .saturationLabel: pair = ("饱和", "Sat", "彩度")
        case .depthLabel: pair = ("深浅", "Tone", "明度")
        case .themeSunsetPlum: pair = ("暮光玻璃", "Twilight Plum", "トワイライト")
        case .themeWeatherSlate: pair = ("深蓝天气", "Weather Slate", "スレートブルー")
        case .themeSoftCharcoal: pair = ("柔和石墨", "Soft Charcoal", "チャコール")
        case .themeMidnightViolet: pair = ("极夜深紫", "Midnight Violet", "ミッドナイト")
        case .themePineTeal: pair = ("松石青绿", "Pine Teal", "パインティール")
        case .themeAmberDusk: pair = ("暖琥珀棕", "Amber Dusk", "アンバーダスク")
        case .themeCustom: pair = ("自定义调色盘", "Custom Palette", "カスタム配色")
        case .sectionGeneral: pair = ("常规", "General", "一般")
        case .launchAtLogin: pair = ("开机自启动", "Launch at Login", "ログイン時に起動")
        case .launchAtLoginDesc: pair = (
            "登录 macOS 时自动启动同步服务",
            "Start menu bar sync automatically on login",
            "macOS ログイン時に同期サービスを自動起動"
        )
        case .launchAtLoginAppOnly: pair = (
            "仅以 .app 形态运行时可用",
            "Available when running as .app bundle",
            ".app バンドル起動時のみ利用可能"
        )
        case .refreshFrequency: pair = ("自动刷新频率", "Refresh Interval", "自動更新間隔")
        case .activityDebounceHint: pair = (
            "检测到 Codex / Claude / Antigravity 活动后约 6 秒自动同步",
            "Auto-syncs ~6s after Codex / Claude / Antigravity activity",
            "Codex / Claude / Antigravity の操作約6秒後に自動同期"
        )
        case .sec30: pair = ("30秒", "30s", "30秒")
        case .min1: pair = ("1分", "1m", "1分")
        case .min3: pair = ("3分", "3m", "3分")
        case .min5: pair = ("5分", "5m", "5分")
        case .showMenuBarIcon: pair = ("在菜单栏显示图标", "Show Menu Bar Icon", "メニューバーにアイコンを表示")
        case .showMenuBarIconDesc: pair = ("关闭后可通过点击桌面小组件或 Spotlight 搜索打开面板", "When off, click a desktop widget or use Spotlight to open", "オフ時もデスクトップウィジェットや Spotlight から開けます")
        case .menuBarDisplay: pair = ("菜单栏显示", "Menu Bar Indicator", "メニューバー表示")
        case .menuBarIconOnly: pair = ("仅图标", "Icon", "アイコン")
        case .menuBarLowDot: pair = ("低额橙点", "Alert Dot", "警告ドット")
        case .languageLabel: pair = ("界面语言", "Language", "言語")
        case .langSystem: pair = ("跟随系统", "Auto", "自動")
        case .sectionProviders: pair = ("显示厂商", "Providers", "表示プロバイダー")
        case .providersHint: pair = (
            "关闭后桌面小组件将自动重排，至少保留 1 项",
            "Desktop widgets reflow automatically; keep at least 1",
            "オフにするとウィジェットを自動再配置（最低1つ有効）"
        )
        case .sectionAlerts: pair = ("额度提醒", "Notifications", "通知")
        case .lowQuotaAlert: pair = ("低额度预警", "Low Quota Alert", "残量低下アラート")
        case .lowQuotaAlertDesc: pair = (
            "任一启用窗口跌破阈值时发送系统通知",
            "Notify when any enabled window drops below threshold",
            "表示中のいずれかの枠がしきい値以下になった時に通知"
        )
        case .belowPercent: pair = ("低于", "Under", "以下")
        case .fullRecoveryAlert: pair = ("满血恢复提醒", "Full Recovery Alert", "満額回復通知")
        case .fullRecoveryAlertDesc: pair = (
            "窗口恢复至 100% 时及时提醒",
            "Notify when a window refills to 100%",
            "100% に回復したタイミングでお知らせ"
        )
        case .alertsFootnote: pair = (
            "每个重置周期最多提醒一次，开启时申请系统通知权限",
            "At most once per reset cycle; requests permission when enabled",
            "各リセット周期につき1回のみ通知（オン時に権限を要求）"
        )
        case .sectionDataAndConfig: pair = ("数据源与本地配置", "Sources & Storage", "データソースと設定")
        case .claudeSourceTitle: pair = ("Claude 数据源", "Claude Source", "Claude ソース")
        case .claudeSourceAuto: pair = ("自动", "Auto", "自動")
        case .claudeSourceAntigravity: pair = ("Antigravity", "Antigravity", "Antigravity")
        case .claudeSourceClaudeCode: pair = ("Claude Code", "Claude Code", "Claude Code")
        case .claudeSourceKeychainHint: pair = (
            "首次选择 Claude Code 可能需要授权读取系统钥匙串凭证",
            "May prompt once for macOS Keychain access (Claude Code-credentials)",
            "初回はキーチェーン（Claude Code-credentials）の許可が必要です"
        )
        case .agyExecutableLabel: pair = ("Antigravity CLI (agy)", "Antigravity CLI (agy)", "Antigravity CLI (agy)")
        case .agyAutoDetected: pair = ("自动探测:", "Detected:", "自動検出:")
        case .agyNotFound: pair = ("未在 PATH 中检测到 agy", "agy not found in PATH", "PATH 内に agy が見つかりません")
        case .changeButton: pair = ("更改...", "Browse...", "変更...")
        case .resetButton: pair = ("重置", "Reset", "リセット")
        case .demoMode: pair = ("演示模式", "Demo Mode", "デモモード")
        case .demoModeDesc: pair = (
            "使用示例数据预览桌面小组件",
            "Preview widgets with sample quota data",
            "サンプルデータでウィジェットをプレビュー"
        )
        case .configFolder: pair = ("配置目录", "Config Folder", "設定フォルダ")
        case .openFolder: pair = ("打开目录", "Open", "開く")
        case .desktopGuideSetting: pair = ("桌面添加指南", "Desktop Widget Guide", "デスクトップ追加ガイド")
        case .desktopGuideSettingDesc: pair = (
            "在概览页重新显示桌面添加步骤",
            "Show setup steps again on Overview tab",
            "概要タブに追加手順を再表示する"
        )
        case .viewButton: pair = ("查看", "Show", "表示")
        case .watcherActive: pair = ("实时活动监听已开启", "Live Activity Watcher On", "リアルタイム監視中")
        case .alertLowTitle: pair = ("AI 额度偏低", "Low AI Quota", "AI クォータ残量低下")
        case .alertLowBodyPrefix: pair = ("仅剩", "remaining:", "残り")
        case .alertLowResetPrefix: pair = ("预计", "resets", "回復予定")
        case .alertFullTitle: pair = ("AI 额度已满血恢复", "AI Quota Restored", "AI クォータ回復完了")
        case .alertFullBodySuffix: pair = ("已恢复至 100%", "refilled to 100%", "が 100% に回復しました")
        case .previewMediumTooltip: pair = ("中号卡片预览", "Medium widget preview", "中サイズプレビュー")
        case .previewSmallTooltip: pair = ("小号卡片预览", "Small widget preview", "小サイズプレビュー")
        case .smallWidgetCaption: pair = ("小号双环 · 155×155", "Small Rings · 155×155", "小サイズ · 155×155")
        case .smallWidgetEditTip: pair = (
            "桌面右键「编辑小组件」可独立切换厂商",
            "Right-click desktop widget to pick provider",
            "デスクトップで右クリックして切替可能"
        )
        case .dataSourceLabel: pair = ("数据源", "Source", "データソース")
        case .connectedStatus: pair = ("已连接", "Connected", "接続済み")
        case .useClaudeCode: pair = ("改用 Claude Code", "Use Claude Code", "Claude Code を使用")
        case .pickAgyPanelTitle: pair = (
            "选择 Antigravity CLI (agy) 可执行文件",
            "Choose Antigravity CLI (agy) Executable",
            "Antigravity CLI (agy) を選択"
        )
        case .launchAtLoginErrorTitle: pair = (
            "无法更新开机自启动设置",
            "Unable to Update Launch at Login",
            "自動起動の設定を更新できません"
        )
        case .bgModeAuto: pair = ("自动", "Auto", "自動")
        case .bgModeLight: pair = ("浅色", "Light", "ライト")
        case .bgModeDark: pair = ("深色", "Dark", "ダーク")
        case .bgModeCustom: pair = ("自定义", "Custom", "カスタム")
        case .bgModeAutoDesc: pair = (
            "自动跟随 macOS 系统深浅色切换纯白与深炭卡片",
            "Automatically matches macOS Light & Dark appearance",
            "macOS のライト／ダーク外観に自動で切り替えます"
        )
        case .bgModeLightDesc: pair = (
            "苹果日历风格纯白卡片，适合浅色与明亮桌面壁纸",
            "Clean Apple Calendar white surface for bright wallpapers",
            "明るい壁紙に馴染む純白 Apple カレンダー風スタイル"
        )
        case .bgModeDarkDesc: pair = (
            "纯净深炭黑卡片，减少夜间炫光，突出能量圆环",
            "Pure deep charcoal surface that makes the energy rings pop",
            "深みのあるチャコール背景でエネルギーリングを際立たせます"
        )
        case .bgModeCustomHint: pair = (
            "自由调色或使用六款渐变主题色",
            "Dial any hue or pick a preset gradient",
            "カラーホイールやプリセットで背景を自由に調整"
        )
        case .feedbackTitle: pair = ("反馈与建议", "Feedback", "フィードバック")
        case .feedbackDesc: pair = (
            "通过 GitHub Issues 提交问题或视觉设计建议",
            "Report bugs or suggest features via GitHub Issues",
            "GitHub Issues でバグ報告や機能提案を送る"
        )
        case .reportBugButton: pair = ("报告 Bug", "Report a Bug", "バグを報告")
        case .suggestFeatureButton: pair = ("功能建议", "Suggest a Feature", "機能を提案")
        case .statusBarTooltip: pair = (
            "FuelRings · AI 额度小组件",
            "FuelRings · AI Quota Widget",
            "FuelRings · AI クォータウィジェット"
        )
        case .weeklyExhausted: pair = ("周限已尽", "Weekly 0%", "週次上限")
        case .accountRestricted: pair = ("已受限", "Limited", "制限中")
        case .resetTimeDisplayLabel: pair = ("重置时间显示", "Reset Time Format", "リセット時刻表示")
        case .resetTimeCountdown: pair = ("倒计时", "Countdown", "カウントダウン")
        case .resetTimeWeekday: pair = ("星期", "Weekday", "曜日")
        case .resetTimeDate: pair = ("日期", "Date", "日付")
        case .barkPushTitle: pair = ("手机推送 (Bark)", "Mobile Push (Bark)", "スマホ通知 (Bark)")
        case .barkPushDesc: pair = (
            "低额预警与满血恢复时同步推送到 iPhone",
            "Forward low-quota and recovery alerts to iPhone",
            "残量低下・回復アラートを iPhone に転送"
        )
        case .barkURLPlaceholder: pair = (
            "https://api.day.app/你的Key",
            "https://api.day.app/your-key",
            "https://api.day.app/あなたのKey"
        )
        case .barkTestButton: pair = ("测试", "Test", "テスト")
        case .barkTestSending: pair = ("发送中...", "Sending...", "送信中...")
        case .barkTestSuccess: pair = ("测试推送已发送", "Test push sent", "テスト通知を送信しました")
        case .barkTestInvalidURL: pair = (
            "请输入有效的 Bark 链接（如 https://api.day.app/Key）",
            "Enter a valid Bark URL (e.g. https://api.day.app/key)",
            "有効な Bark URL を入力してください（例: https://api.day.app/key）"
        )
        case .barkTestTitle: pair = ("FuelRings 测试推送", "FuelRings Test Push", "FuelRings テスト通知")
        case .barkTestBody: pair = (
            "Bark 推送已连通，额度预警与满血恢复将同步到手机",
            "Bark push is connected. Quota alerts will appear here.",
            "Bark 通知が接続されました。クォータ通知がここに届きます。"
        )
        case .iCloudMirrorTitle: pair = ("iCloud 同步（iOS 小组件）", "iCloud Sync (iOS Widget)", "iCloud 同期（iOS ウィジェット）")
        case .iCloudMirrorDesc: pair = (
            "将脱敏后的额度快照同步至 iCloud 供 Scriptable 读取",
            "Mirror sanitized quota snapshot to iCloud for Scriptable",
            "認証情報を含まないクォータ情報を Scriptable 用に iCloud 同期"
        )
        case .iCloudMirrorScriptableTarget: pair = (
            "目标: Scriptable iCloud",
            "Target: Scriptable iCloud",
            "同期先: Scriptable iCloud"
        )
        case .iCloudMirrorDriveTarget: pair = (
            "目标: iCloud Drive / FuelRings",
            "Target: iCloud Drive / FuelRings",
            "同期先: iCloud Drive / FuelRings"
        )
        case .iCloudMirrorUnavailable: pair = (
            "未检测到 iCloud Drive（请先登录 iCloud）",
            "iCloud Drive not found (sign in to iCloud first)",
            "iCloud Drive が見つかりません（iCloud にサインインしてください）"
        )
        }
        return pick(pair.0, pair.1, pair.2, for: language)
    }

    public static func voucherText(count: Int, language: ResolvedLanguage) -> String {
        switch language {
        case .zhHans: return "重置券 \(count) 张"
        case .en: return "\(count) Reset Credit\(count == 1 ? "" : "s")"
        case .ja: return "リセット券 \(count)枚"
        }
    }

    public static func lowThresholdPill(percent: Int, language: ResolvedLanguage) -> String {
        switch language {
        case .zhHans: return "≤ \(percent)%"
        case .en: return "≤ \(percent)%"
        case .ja: return "\(percent)%以下"
        }
    }

    public static func localizedSubtitleOverride(_ raw: String, language: ResolvedLanguage) -> String {
        switch raw {
        case "满额": return string(.fullQuota, language: language)
        case "无数据": return string(.noData, language: language)
        case "待同步": return string(.waitSync, language: language)
        case "未配置": return pick("未配置", "Not Set", "未設定", for: language)
        case "离线": return pick("离线", "Offline", "オフライン", for: language)
        case "已过期": return pick("已过期", "Expired", "期限切れ", for: language)
        case "读取失败": return pick("读取失败", "Read Error", "読込失敗", for: language)
        case "网络异常": return pick("网络异常", "Net Error", "通信エラー", for: language)
        case "格式错误": return pick("格式错误", "Bad Format", "形式エラー", for: language)
        case "同步失败": return pick("同步失败", "Sync Error", "同期失敗", for: language)
        case "周限已尽": return string(.weeklyExhausted, language: language)
        case "已受限": return string(.accountRestricted, language: language)
        default: return raw
        }
    }

    public static func localizedDiagnosticMessage(_ raw: String, language: ResolvedLanguage) -> String {
        guard language != .zhHans else { return raw }

        if raw == "未找到 Claude Code OAuth Token" {
            return pick(raw, "Claude Code OAuth token not found", "Claude Code の OAuth トークンが見つかりません", for: language)
        }
        if raw.hasPrefix("未检测到 agy 或 ") {
            let path = String(raw.dropFirst("未检测到 agy 或 ".count))
            return pick("未检测到 agy 或 \(path)", "agy CLI or \(path) not found", "agy または \(path) が見つかりません", for: language)
        }
        if raw.hasPrefix("未找到 ") {
            let path = String(raw.dropFirst("未找到 ".count))
            return pick("未找到 \(path)", "Not found: \(path)", "\(path) が見つかりません", for: language)
        }
        if raw == "未登录 Claude Code，请运行 claude login" {
            return pick(raw, "Not signed in to Claude Code. Run claude login", "Claude Code 未ログインです（claude login を実行）", for: language)
        }
        if raw.hasPrefix("凭证过期 (") && raw.hasSuffix("，请运行 codex login") {
            let codePart = raw
                .replacingOccurrences(of: "凭证过期 (", with: "")
                .replacingOccurrences(of: ")，请运行 codex login", with: "")
            return pick(raw, "Session expired (\(codePart)). Run codex login", "認証切れ（\(codePart)）: codex login を実行", for: language)
        }
        if raw.hasPrefix("凭证过期 (") && raw.hasSuffix("，请运行 claude login") {
            let codePart = raw
                .replacingOccurrences(of: "凭证过期 (", with: "")
                .replacingOccurrences(of: ")，请运行 claude login", with: "")
            return pick(raw, "Session expired (\(codePart)). Run claude login", "認証切れ（\(codePart)）: claude login を実行", for: language)
        }
        if raw == "OAuth Token 已过期，请重新登录" {
            return pick(raw, "OAuth token expired. Please sign in again", "OAuth トークンの期限切れです。再ログインしてください", for: language)
        }
        if raw == "无效响应" || raw == "无效网络响应" {
            return pick(raw, "Invalid network response", "無効なネットワーク応答", for: language)
        }
        if raw == "无法获取额度" {
            return pick(raw, "Unable to fetch quota", "クォータを取得できません", for: language)
        }
        if raw == "oauth_creds.json 中缺少 access_token" {
            return pick(raw, "Missing access_token in oauth_creds.json", "oauth_creds.json に access_token がありません", for: language)
        }
        if raw == "auth.json 中缺少 access_token" {
            return pick(raw, "Missing access_token in auth.json", "auth.json に access_token がありません", for: language)
        }
        if raw == "Antigravity JSON 格式无法解析" {
            return pick(raw, "Unable to parse Antigravity JSON", "Antigravity JSON を解析できません", for: language)
        }
        if raw == "Claude Code 返回格式无法解析" {
            return pick(raw, "Unable to parse Claude Code response", "Claude Code の応答を解析できません", for: language)
        }
        if raw == "Codex 返回 JSON 格式无法解析" {
            return pick(raw, "Unable to parse Codex JSON response", "Codex の JSON 応答を解析できません", for: language)
        }
        if raw.hasPrefix("agy 执行失败: ") {
            let detail = String(raw.dropFirst("agy 执行失败: ".count))
            let enDetail = detail.replacingOccurrences(of: "退出码 ", with: "exit code ")
            let jaDetail = detail.replacingOccurrences(of: "退出码 ", with: "終了コード ")
            return pick(raw, "agy failed: \(enDetail)", "agy 実行エラー: \(jaDetail)", for: language)
        }
        if raw == "自定义 JSON 解析失败" {
            return pick(raw, "Failed to parse custom JSON", "カスタム JSON の解析に失敗", for: language)
        }
        if raw == "agy /usage 返回格式无法解析" {
            return pick(raw, "Unrecognized agy /usage output format", "agy /usage の出力形式を解析できません", for: language)
        }
        if raw == "网络离线，已跳过 agy 同步" {
            return pick(raw, "Offline — skipped agy sync", "オフラインのため agy 同期をスキップしました", for: language)
        }
        if raw == "网络离线，已跳过同步" {
            return pick(raw, "Offline — skipped sync", "オフラインのため同期をスキップしました", for: language)
        }
        if raw == "agy 未登录，请先在终端运行 agy login" {
            return pick(raw, "Not signed in to agy. Run agy login in Terminal", "agy に未ログインです（ターミナルで agy login を実行）", for: language)
        }
        return raw
    }
}
