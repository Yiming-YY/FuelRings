import FuelRingsCore
import SwiftUI

extension QuotaMenuPopoverView {
    func settingsContent(language: ResolvedLanguage) -> some View {
        VStack(spacing: 11) {
            generalSettingsCard(language: language)
            providersSettingsCard(language: language)
            alertsSettingsCard(language: language)
            sourcesSettingsCard(language: language)
        }
    }

    private func settingsPillButton(
        _ title: String,
        selected: Bool,
        enabled: Bool = true,
        fontSize: CGFloat = 11,
        verticalPadding: CGFloat = 6,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: fontSize, weight: selected ? .semibold : .medium))
                .foregroundStyle(selected ? Color.white : Color.white.opacity(0.68))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity)
                .padding(.vertical, verticalPadding)
                .background(
                    Capsule(style: .continuous)
                        .fill(selected ? Color.white.opacity(0.20) : Color.white.opacity(0.06))
                )
                .contentShape(Capsule(style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    private func generalSettingsCard(language: ResolvedLanguage) -> some View {
        let intervalItems: [(Int, String)] = [
            (30, L10n.string(.sec30, language: language)),
            (60, L10n.string(.min1, language: language)),
            (180, L10n.string(.min3, language: language)),
            (300, L10n.string(.min5, language: language))
        ]

        return VStack(spacing: 11) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.string(.launchAtLogin, language: language))
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.92))
                    Text(model.canToggleLaunchAtLogin
                        ? L10n.string(.launchAtLoginDesc, language: language)
                        : L10n.string(.launchAtLoginAppOnly, language: language))
                        .font(.system(size: 10.5))
                        .foregroundStyle(Color.white.opacity(0.70))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                PureCapsuleSwitch(
                    isOn: model.launchAtLoginEnabled,
                    isEnabled: model.canToggleLaunchAtLogin
                ) {
                    actions.onToggleLaunchAtLogin()
                }
            }

            Divider().overlay(Color.white.opacity(0.08))

            VStack(alignment: .leading, spacing: 8) {
                Text(L10n.string(.refreshFrequency, language: language))
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.92))

                HStack(spacing: 6) {
                    ForEach(intervalItems, id: \.0) { seconds, label in
                        settingsPillButton(
                            label,
                            selected: model.settings.refreshIntervalSeconds == seconds
                        ) {
                            actions.onIntervalChange(seconds)
                        }
                    }
                }

                Text(L10n.string(.activityDebounceHint, language: language))
                    .font(.system(size: 10.5))
                    .foregroundStyle(Color.white.opacity(0.70))
                    .fixedSize(horizontal: false, vertical: true)
            }

            Divider().overlay(Color.white.opacity(0.08))

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.string(.showMenuBarIcon, language: language))
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.92))
                    Text(L10n.string(.showMenuBarIconDesc, language: language))
                        .font(.system(size: 10.5))
                        .foregroundStyle(Color.white.opacity(0.70))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                PureCapsuleSwitch(isOn: model.settings.showMenuBarIcon, isEnabled: true) {
                    actions.onToggleShowMenuBarIcon()
                }
            }

            VStack(alignment: .leading, spacing: 7) {
                Text(L10n.string(.menuBarDisplay, language: language))
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.92))

                HStack(spacing: 6) {
                    ForEach(MenuBarDisplayMode.allCases, id: \.self) { mode in
                        settingsPillButton(
                            mode.localizedName(language),
                            selected: model.settings.menuBarMode == mode,
                            enabled: model.settings.showMenuBarIcon
                        ) {
                            actions.onMenuBarModeChange(mode)
                        }
                    }
                }
                .opacity(model.settings.showMenuBarIcon ? 1 : 0.45)
            }

            Divider().overlay(Color.white.opacity(0.08))

            VStack(alignment: .leading, spacing: 7) {
                Text(L10n.string(.resetTimeDisplayLabel, language: language))
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.92))

                HStack(spacing: 6) {
                    ForEach(ResetTimeDisplayMode.allCases) { mode in
                        settingsPillButton(
                            mode.localizedName(language),
                            selected: model.settings.resetTimeDisplayMode == mode
                        ) {
                            actions.onResetTimeDisplayModeChange(mode)
                        }
                    }
                }
            }

            Divider().overlay(Color.white.opacity(0.08))

            VStack(alignment: .leading, spacing: 7) {
                Text(L10n.string(.languageLabel, language: language))
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.92))

                HStack(spacing: 6) {
                    ForEach(AppLanguage.allCases) { option in
                        settingsPillButton(
                            option.optionLabel(for: language),
                            selected: model.settings.language == option
                        ) {
                            actions.onLanguageChange(option)
                        }
                    }
                }
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.75)
        )
    }

    private func providersSettingsCard(language: ResolvedLanguage) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.string(.sectionProviders, language: language))
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.92))

            ForEach(RingCategory.allCases) { category in
                let isEnabled = activeEnabledCategories.contains(category)
                let canTurnOff = !isEnabled || activeEnabledCategories.count > 1
                let brandColor = QuotaRingColorPalette.primaryColor(
                    for: category,
                    themeColor: model.settings.resolvedThemeColor
                )

                HStack(spacing: 8) {
                    categoryGlyph(category, size: 13, color: brandColor)
                    Text(category.displayName)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.90))
                    Spacer()
                    PureCapsuleSwitch(isOn: isEnabled, isEnabled: canTurnOff) {
                        actions.onToggleCategory(category)
                    }
                }
            }

            Text(L10n.string(.providersHint, language: language))
                .font(.system(size: 10.5))
                .foregroundStyle(Color.white.opacity(0.70))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.75)
        )
    }

    private func alertsSettingsCard(language: ResolvedLanguage) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.string(.lowQuotaAlert, language: language))
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.92))
                    Text(L10n.string(.lowQuotaAlertDesc, language: language))
                        .font(.system(size: 10.5))
                        .foregroundStyle(Color.white.opacity(0.70))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                PureCapsuleSwitch(isOn: model.settings.lowQuotaAlertEnabled, isEnabled: true) {
                    actions.onToggleLowQuotaAlert()
                }
            }

            HStack(spacing: 6) {
                ForEach([10, 20, 30], id: \.self) { threshold in
                    settingsPillButton(
                        L10n.lowThresholdPill(percent: threshold, language: language),
                        selected: model.settings.lowQuotaThresholdPercent == threshold,
                        enabled: model.settings.lowQuotaAlertEnabled,
                        verticalPadding: 5.5
                    ) {
                        actions.onLowQuotaThresholdChange(threshold)
                    }
                }
            }
            .opacity(model.settings.lowQuotaAlertEnabled ? 1.0 : 0.45)

            Divider().overlay(Color.white.opacity(0.08))

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.string(.fullRecoveryAlert, language: language))
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.92))
                    Text(L10n.string(.fullRecoveryAlertDesc, language: language))
                        .font(.system(size: 10.5))
                        .foregroundStyle(Color.white.opacity(0.70))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                PureCapsuleSwitch(isOn: model.settings.fullRecoveryAlertEnabled, isEnabled: true) {
                    actions.onToggleFullRecoveryAlert()
                }
            }

            Divider().overlay(Color.white.opacity(0.08))

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.string(.barkPushTitle, language: language))
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.92))
                    Text(L10n.string(.barkPushDesc, language: language))
                        .font(.system(size: 10.5))
                        .foregroundStyle(Color.white.opacity(0.70))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                PureCapsuleSwitch(isOn: model.settings.barkPushEnabled, isEnabled: true) {
                    actions.onToggleBarkPush()
                }
            }

            if model.settings.barkPushEnabled {
                BarkEndpointRow(
                    savedURL: model.settings.barkServerURL,
                    language: language,
                    isSending: model.barkTestInFlight,
                    isDemoMode: model.settings.demoMode,
                    statusMessage: model.barkTestMessage,
                    statusSucceeded: model.barkTestSucceeded,
                    onCommit: actions.onBarkURLChange,
                    onTest: actions.onTestBarkPush
                )
            }

            Text(L10n.string(.alertsFootnote, language: language))
                .font(.system(size: 10.5))
                .foregroundStyle(Color.white.opacity(0.70))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.75)
        )
    }

    private func sourcesSettingsCard(language: ResolvedLanguage) -> some View {
        VStack(alignment: .leading, spacing: 11) {
            VStack(alignment: .leading, spacing: 7) {
                Text(L10n.string(.claudeSourceTitle, language: language))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.90))

                HStack(spacing: 6) {
                    ForEach(ClaudeDataSource.allCases, id: \.self) { source in
                        settingsPillButton(
                            source.localizedName(language),
                            selected: model.settings.claudeDataSource == source,
                            fontSize: 10.5,
                            verticalPadding: 5.5
                        ) {
                            actions.onClaudeDataSourceChange(source)
                        }
                    }
                }

                if model.settings.claudeDataSource == .claudeCode {
                    Text(L10n.string(.claudeSourceKeychainHint, language: language))
                        .font(.system(size: 10))
                        .foregroundStyle(Color.white.opacity(0.54))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Divider().overlay(Color.white.opacity(0.08))

            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(L10n.string(.agyExecutableLabel, language: language))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.90))
                    Spacer()
                    Button {
                        actions.onPickAgyPath()
                    } label: {
                        Text(L10n.string(.changeButton, language: language))
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(Color.white.opacity(0.88))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3.5)
                            .background(Color.white.opacity(0.12), in: Capsule())
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    if !model.settings.agyPath.isEmpty {
                        Button {
                            actions.onResetAgyPath()
                        } label: {
                            Text(L10n.string(.resetButton, language: language))
                                .font(.system(size: 10.5))
                                .foregroundStyle(Color.white.opacity(0.64))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3.5)
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }

                Text(agySummaryText(language: language))
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(Color.white.opacity(0.70))
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Divider().overlay(Color.white.opacity(0.08))

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.string(.demoMode, language: language))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.90))
                    Text(L10n.string(.demoModeDesc, language: language))
                        .font(.system(size: 10.5))
                        .foregroundStyle(Color.white.opacity(0.70))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                PureCapsuleSwitch(isOn: model.settings.demoMode, isEnabled: true) {
                    actions.onToggleDemo()
                }
            }

            Divider().overlay(Color.white.opacity(0.08))

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.string(.iCloudMirrorTitle, language: language))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color.white.opacity(0.90))
                        Text(L10n.string(.iCloudMirrorDesc, language: language))
                            .font(.system(size: 10.5))
                            .foregroundStyle(Color.white.opacity(0.70))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer()
                    PureCapsuleSwitch(
                        isOn: model.settings.iCloudMirrorEnabled,
                        isEnabled: model.iCloudMirrorTarget != nil || model.settings.iCloudMirrorEnabled
                    ) {
                        actions.onToggleICloudMirror()
                    }
                }

                HStack {
                    Text(iCloudTargetSummaryText(language: language))
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(
                            model.iCloudMirrorTarget == nil
                                ? Color(red: 1.0, green: 0.68, blue: 0.24)
                                : Color.white.opacity(0.68)
                        )
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Spacer()
                    if model.iCloudMirrorTarget != nil {
                        Button {
                            actions.onOpenICloudMirrorFolder()
                        } label: {
                            Text(L10n.string(.openFolder, language: language))
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(Color.white.opacity(0.88))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4.5)
                                .background(Color.white.opacity(0.12), in: Capsule())
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Divider().overlay(Color.white.opacity(0.08))

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.string(.configFolder, language: language))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.90))
                    Text("~/.config/fuel-rings")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(Color.white.opacity(0.70))
                }
                Spacer()
                Button {
                    actions.onOpenConfigFolder()
                } label: {
                    Text(L10n.string(.openFolder, language: language))
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.88))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4.5)
                        .background(Color.white.opacity(0.12), in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }

            Divider().overlay(Color.white.opacity(0.08))

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.string(.desktopGuideSetting, language: language))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.90))
                    Text(L10n.string(.desktopGuideSettingDesc, language: language))
                        .font(.system(size: 10.5))
                        .foregroundStyle(Color.white.opacity(0.70))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                Button {
                    actions.onReopenDesktopGuide()
                } label: {
                    Text(L10n.string(.viewButton, language: language))
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.88))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4.5)
                        .background(Color.white.opacity(0.12), in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }

            Divider().overlay(Color.white.opacity(0.08))

            VStack(alignment: .leading, spacing: 7) {
                Text(L10n.string(.feedbackTitle, language: language))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.90))

                Text(L10n.string(.feedbackDesc, language: language))
                    .font(.system(size: 10.5))
                    .foregroundStyle(Color.white.opacity(0.68))
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 6) {
                    Button {
                        if let url = URL(string: "https://github.com/Yiming-YY/FuelRings/issues/new?template=bug_report.yml") {
                            actions.onOpenFeedbackURL(url)
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "ladybug.fill")
                                .font(.system(size: 10))
                            Text(L10n.string(.reportBugButton, language: language))
                                .font(.system(size: 10.5, weight: .medium))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .foregroundStyle(Color.white.opacity(0.90))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5.5)
                        .background(Color.white.opacity(0.10), in: Capsule())
                        .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)

                    Button {
                        if let url = URL(string: "https://github.com/Yiming-YY/FuelRings/issues/new?template=feature_request.yml") {
                            actions.onOpenFeedbackURL(url)
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "lightbulb.fill")
                                .font(.system(size: 10))
                            Text(L10n.string(.suggestFeatureButton, language: language))
                                .font(.system(size: 10.5, weight: .medium))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .foregroundStyle(Color.white.opacity(0.90))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5.5)
                        .background(Color.white.opacity(0.10), in: Capsule())
                        .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }

            Divider().overlay(Color.white.opacity(0.08))

            HStack(spacing: 7) {
                Circle()
                    .fill(Color(red: 0.17, green: 0.89, blue: 0.64))
                    .frame(width: 7, height: 7)
                Text(L10n.string(.watcherActive, language: language))
                    .font(.system(size: 11))
                    .foregroundStyle(Color.white.opacity(0.72))
                Spacer()
                Text(appVersionBadgeText)
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundStyle(Color.white.opacity(0.68))
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.75)
        )
    }

    private var appVersionBadgeText: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "1.8.2"
        let build = info?["CFBundleVersion"] as? String ?? "25"
        return "FuelRings v\(version) (\(build))"
    }

    private func agySummaryText(language: ResolvedLanguage) -> String {
        if !model.settings.agyPath.isEmpty {
            return model.settings.agyPath
        }
        if let resolved = model.resolvedAgyPath {
            return "\(L10n.string(.agyAutoDetected, language: language)) \(resolved)"
        }
        return L10n.string(.agyNotFound, language: language)
    }

    private func iCloudTargetSummaryText(language: ResolvedLanguage) -> String {
        switch model.iCloudMirrorTarget {
        case .scriptable:
            return L10n.string(.iCloudMirrorScriptableTarget, language: language)
        case .icloudDrive:
            return L10n.string(.iCloudMirrorDriveTarget, language: language)
        case nil:
            return L10n.string(.iCloudMirrorUnavailable, language: language)
        }
    }
}

private struct BarkEndpointRow: View {
    let savedURL: String
    let language: ResolvedLanguage
    let isSending: Bool
    let isDemoMode: Bool
    let statusMessage: String?
    let statusSucceeded: Bool?
    let onCommit: (String) -> Void
    let onTest: () -> Void

    @State private var draftURL: String = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                SecureField(
                    L10n.string(.barkURLPlaceholder, language: language),
                    text: $draftURL
                )
                .textFieldStyle(.plain)
                .focused($isFocused)
                .onSubmit {
                    commitIfNeeded()
                }
                .onAppear {
                    draftURL = savedURL
                }
                .onChange(of: savedURL) { _, newValue in
                    if !isFocused && draftURL != newValue {
                        draftURL = newValue
                    }
                }
                .onChange(of: isFocused) { _, focused in
                    if !focused {
                        commitIfNeeded()
                    }
                }
                .onDisappear {
                    commitIfNeeded()
                }
                .simultaneousGesture(TapGesture().onEnded { NSApp.activate() })
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(Color.white.opacity(0.92))
                .padding(.horizontal, 9)
                .padding(.vertical, 6)
                .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.14), lineWidth: 0.75)
                )

                Button {
                    commitIfNeeded()
                    onTest()
                } label: {
                    Text(L10n.string(isSending ? .barkTestSending : .barkTestButton, language: language))
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.90))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.white.opacity(0.14), in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .disabled(isSending || isDemoMode)
                .opacity(isSending ? 0.55 : 1.0)
            }

            if let status = statusMessage {
                Text(status)
                    .font(.system(size: 10.5))
                    .foregroundStyle(
                        statusSucceeded == true
                            ? Color(red: 0.24, green: 0.88, blue: 0.62)
                            : Color(red: 1.0, green: 0.68, blue: 0.24)
                    )
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func commitIfNeeded() {
        let trimmed = draftURL.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed != savedURL {
            onCommit(draftURL)
        }
    }
}

private struct PureCapsuleSwitch: View {
    let isOn: Bool
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack(alignment: isOn ? .trailing : .leading) {
                Capsule(style: .continuous)
                    .fill(isOn ? Color(red: 0.17, green: 0.89, blue: 0.64) : Color.white.opacity(0.18))
                    .frame(width: 34, height: 20)

                Circle()
                    .fill(Color.white)
                    .frame(width: 16, height: 16)
                    .padding(2)
                    .shadow(color: Color.black.opacity(0.25), radius: 1.5, x: 0, y: 1)
            }
            .contentShape(Capsule(style: .continuous))
            .opacity(isEnabled ? 1.0 : 0.45)
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .animation(.easeInOut(duration: 0.16), value: isOn)
    }
}
