import FuelRingsCore
import SwiftUI

extension QuotaMenuPopoverView {
    func overviewContent(language: ResolvedLanguage) -> some View {
        let now = Date()
        let categories = activeEnabledCategories

        return VStack(spacing: 8) {
            statusAlertBanners(for: categories, language: language)

            if !model.settings.hasDismissedDesktopGuide {
                desktopGuideBanner(language: language)
            }

            overviewControlBar(language: language)

            widgetPreviewStage(language: language)

            if categories.count == 1, let single = categories.first {
                singleProviderSpotlightCard(for: single, now: now, language: language)
            } else {
                // Exact reset timestamps & Codex reset voucher breakdown
                VStack(spacing: 8) {
                    ForEach(categories) { category in
                        providerDetailCard(for: category, now: now, language: language)
                    }
                }
            }
        }
    }

    private func overviewControlBar(language: ResolvedLanguage) -> some View {
        HStack(spacing: 6) {
            HStack(spacing: 5) {
                ForEach(RingCategory.allCases) { category in
                    let isEnabled = activeEnabledCategories.contains(category)
                    let canToggleOff = !isEnabled || activeEnabledCategories.count > 1
                    let brandColor = QuotaRingColorPalette.primaryColor(
                        for: category,
                        themeColor: model.settings.resolvedThemeColor
                    )
                    let isLive = hasLiveReading(for: category)

                    Button {
                        guard canToggleOff else { return }
                        actions.onToggleCategory(category)
                    } label: {
                        HStack(spacing: 4) {
                            categoryGlyph(category, size: 10, color: isEnabled ? brandColor : brandColor.opacity(0.42))
                            Text(category.displayName)
                                .font(.system(size: 11, weight: isEnabled ? .semibold : .medium))
                                .foregroundStyle(isEnabled ? Color.white.opacity(0.95) : Color.white.opacity(0.70))
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                            if isEnabled && isLive {
                                Circle()
                                    .fill(Color(red: 0.17, green: 0.89, blue: 0.64))
                                    .frame(width: 4.5, height: 4.5)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 28)
                        .padding(.horizontal, 4)
                        .background(
                            Capsule(style: .continuous)
                                .fill(isEnabled ? brandColor.opacity(0.14) : Color.white.opacity(0.05))
                        )
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(isEnabled ? brandColor.opacity(0.40) : Color.white.opacity(0.08), lineWidth: 0.75)
                        )
                        .contentShape(Capsule(style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }

            previewSizeToggle(language: language)
        }
        .frame(height: 28)
    }

    private func hasLiveReading(for category: RingCategory) -> Bool {
        model.snapshot.reading(for: category.shortWindowID).remainingFraction != nil
            || model.snapshot.reading(for: category.longWindowID).remainingFraction != nil
    }

    @ViewBuilder
    private func statusAlertBanners(for categories: [RingCategory], language: ResolvedLanguage) -> some View {
        let agDiag = model.snapshot.diagnostics.first { $0.providerName == "Antigravity" }
        let ccDiag = model.snapshot.diagnostics.first { $0.providerName == "Claude Code" }
        let codexDiag = model.snapshot.diagnostics.first { $0.providerName == "Codex" }

        let ccOK: Bool = {
            if case .ok = ccDiag?.state { return true }
            return false
        }()

        let needsAntigravityCheck: Bool = {
            if categories.contains(.gemini) { return true }
            if categories.contains(.claude) {
                switch model.settings.claudeDataSource {
                case .antigravity: return true
                case .auto: return !ccOK
                case .claudeCode: return false
                }
            }
            return false
        }()

        let needsClaudeCodeCheck = categories.contains(.claude) && model.settings.claudeDataSource == .claudeCode
        let needsCodexCheck = categories.contains(.codex)

        if needsAntigravityCheck, let agProblem = issueMessage(for: agDiag, language: language) {
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 10) {
                    Circle()
                        .fill(Color(red: 1.0, green: 0.62, blue: 0.04))
                        .frame(width: 8, height: 8)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.string(.agNotReady, language: language))
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(Color.white.opacity(0.95))
                        Text(agProblem)
                            .font(.system(size: 10.5))
                            .foregroundStyle(Color.white.opacity(0.70))
                            .lineLimit(2)
                    }

                    Spacer(minLength: 4)

                    if !(categories.contains(.claude) && model.settings.claudeDataSource != .claudeCode) {
                        bannerActionButton(L10n.string(.pickAgy, language: language)) {
                            actions.onPickAgyPath()
                        }
                    }
                }

                if categories.contains(.claude) && model.settings.claudeDataSource != .claudeCode {
                    HStack(spacing: 6) {
                        Spacer(minLength: 0)
                        bannerActionButton(L10n.string(.useClaudeCode, language: language)) {
                            actions.onClaudeDataSourceChange(.claudeCode)
                        }
                        bannerActionButton(L10n.string(.pickAgy, language: language)) {
                            actions.onPickAgyPath()
                        }
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(Color(red: 1.0, green: 0.62, blue: 0.04).opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color(red: 1.0, green: 0.62, blue: 0.04).opacity(0.32), lineWidth: 0.75)
            )
        }

        if needsClaudeCodeCheck, let ccProblem = issueMessage(for: ccDiag, language: language) {
            HStack(spacing: 10) {
                Circle()
                    .fill(Color(red: 1.0, green: 0.62, blue: 0.04))
                    .frame(width: 8, height: 8)

                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.string(.claudeCodeNotReady, language: language))
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.95))
                    Text(ccProblem)
                        .font(.system(size: 10.5))
                        .foregroundStyle(Color.white.opacity(0.70))
                        .lineLimit(2)
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(Color(red: 1.0, green: 0.62, blue: 0.04).opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color(red: 1.0, green: 0.62, blue: 0.04).opacity(0.32), lineWidth: 0.75)
            )
        }

        if needsCodexCheck, let codexProblem = issueMessage(for: codexDiag, language: language) {
            HStack(spacing: 10) {
                Circle()
                    .fill(Color(red: 1.0, green: 0.62, blue: 0.04))
                    .frame(width: 8, height: 8)

                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.string(.codexNotReady, language: language))
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.95))
                    Text(codexProblem)
                        .font(.system(size: 10.5))
                        .foregroundStyle(Color.white.opacity(0.70))
                        .lineLimit(2)
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(Color(red: 1.0, green: 0.62, blue: 0.04).opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color(red: 1.0, green: 0.62, blue: 0.04).opacity(0.32), lineWidth: 0.75)
            )
        }
    }

    private func bannerActionButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.92))
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(Color.white.opacity(0.16), in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func issueMessage(for status: ProviderStatus?, language: ResolvedLanguage) -> String? {
        guard let status else { return nil }
        switch status.state {
        case .ok:
            return nil
        case .unconfigured(let hint):
            return L10n.localizedDiagnosticMessage(hint, language: language)
        case .error(let message):
            return L10n.localizedDiagnosticMessage(message, language: language)
        }
    }

    private func desktopGuideBanner(language: ResolvedLanguage) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "sparkles")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.80))
                Text(L10n.string(.guideTitle, language: language))
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.90))
                Spacer()
                Button {
                    actions.onDismissDesktopGuide()
                } label: {
                    Text(L10n.string(.guideDone, language: language))
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.84))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.white.opacity(0.12), in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }

            VStack(alignment: .leading, spacing: 2.5) {
                Text(L10n.string(.guideStep1, language: language))
                Text(L10n.string(.guideStep2, language: language))
            }
            .font(.system(size: 10.5))
            .foregroundStyle(Color.white.opacity(0.68))
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.75)
        )
    }

    private func providerDetailCard(
        for category: RingCategory,
        now: Date,
        language: ResolvedLanguage
    ) -> some View {
        let themeColor = model.settings.resolvedThemeColor
        let shortColor = QuotaRingColorPalette.primaryColor(for: category, themeColor: themeColor)
        let longColor = QuotaRingColorPalette.secondaryColor(for: category, themeColor: themeColor)
        let visibleIDs = model.snapshot.visibleWindowIDs(for: category)
        let isRestricted = model.snapshot.isProviderRestricted(for: category)

        return VStack(spacing: 7) {
            HStack(spacing: 7) {
                categoryGlyph(category, size: 13, color: shortColor)

                Text(category.displayName)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.95))

                if category == .codex, let plan = model.snapshot.codexExtras?.planType, !plan.isEmpty {
                    Text(plan.uppercased())
                        .font(.system(size: 9.5, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.84))
                        .padding(.horizontal, 5.5)
                        .padding(.vertical, 1.5)
                        .background(Color.white.opacity(0.12), in: Capsule())
                }

                if isRestricted {
                    restrictedBadge(language: language)
                }

                Spacer(minLength: 4)

                if category == .codex, let extras = model.snapshot.codexExtras {
                    if let vouchers = extras.resetCreditsAvailable {
                        HStack(spacing: 3.5) {
                            Image(systemName: "ticket.fill")
                                .font(.system(size: 9.5))
                            Text(L10n.voucherText(count: vouchers, language: language))
                                .font(.system(size: 10, weight: .semibold))
                                .monospacedDigit()
                        }
                        .foregroundStyle(
                            vouchers > 0
                                ? Color(red: 0.26, green: 0.93, blue: 0.70)
                                : Color.white.opacity(0.76)
                        )
                        .padding(.horizontal, 7.5)
                        .padding(.vertical, 2.5)
                        .background(Color.black.opacity(0.36), in: Capsule())
                    }

                    if extras.hasExtraCredits,
                       let balance = extras.extraCreditsBalance,
                       !balance.isEmpty,
                       balance != "0" {
                        Text("\(L10n.string(.extraBalanceBadge, language: language)) \(balance)")
                            .font(.system(size: 10, weight: .medium))
                            .monospacedDigit()
                            .foregroundStyle(Color.white.opacity(0.74))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2.5)
                            .background(Color.white.opacity(0.08), in: Capsule())
                    }
                }
            }

            ForEach(visibleIDs) { id in
                let isShort = (id == category.shortWindowID)
                windowDetailRow(
                    label: L10n.string(isShort ? .shortWindow5h : .longWindow7d, language: language),
                    reading: model.snapshot.reading(for: id),
                    barColor: isShort ? shortColor : longColor,
                    now: now,
                    language: language,
                    blockReason: model.snapshot.windowBlockReason(for: id)
                )
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9.5)
        .background(Color.white.opacity(0.095), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.75)
        )
    }

    private func singleProviderSpotlightCard(
        for category: RingCategory,
        now: Date,
        language: ResolvedLanguage
    ) -> some View {
        let themeColor = model.settings.resolvedThemeColor
        let shortColor = QuotaRingColorPalette.primaryColor(for: category, themeColor: themeColor)
        let longColor = QuotaRingColorPalette.secondaryColor(for: category, themeColor: themeColor)
        let visibleIDs = model.snapshot.visibleWindowIDs(for: category)
        let isRestricted = model.snapshot.isProviderRestricted(for: category)
        let sourceSummary = providerSourceSummary(for: category, language: language)
        let intervalText = refreshIntervalBadge(language: language)

        return VStack(spacing: 11) {
            HStack(spacing: 7) {
                categoryGlyph(category, size: 15, color: shortColor)

                Text(category.displayName)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color.white.opacity(0.96))

                if category == .codex, let plan = model.snapshot.codexExtras?.planType, !plan.isEmpty {
                    Text(plan.uppercased())
                        .font(.system(size: 9.5, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.84))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.white.opacity(0.12), in: Capsule())
                }

                if isRestricted {
                    restrictedBadge(language: language)
                }

                Spacer(minLength: 4)

                if category == .codex, let extras = model.snapshot.codexExtras {
                    if let vouchers = extras.resetCreditsAvailable {
                        HStack(spacing: 3.5) {
                            Image(systemName: "ticket.fill")
                                .font(.system(size: 9.5))
                            Text(L10n.voucherText(count: vouchers, language: language))
                                .font(.system(size: 10, weight: .semibold))
                                .monospacedDigit()
                        }
                        .foregroundStyle(
                            vouchers > 0
                                ? Color(red: 0.26, green: 0.93, blue: 0.70)
                                : Color.white.opacity(0.76)
                        )
                        .padding(.horizontal, 7.5)
                        .padding(.vertical, 2.5)
                        .background(Color.black.opacity(0.36), in: Capsule())
                    }

                    if extras.hasExtraCredits,
                       let balance = extras.extraCreditsBalance,
                       !balance.isEmpty,
                       balance != "0" {
                        Text("\(L10n.string(.extraBalanceBadge, language: language)) \(balance)")
                            .font(.system(size: 10, weight: .medium))
                            .monospacedDigit()
                            .foregroundStyle(Color.white.opacity(0.74))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2.5)
                            .background(Color.white.opacity(0.08), in: Capsule())
                    }
                }
            }

            HStack(spacing: 9) {
                ForEach(visibleIDs) { id in
                    let isShort = (id == category.shortWindowID)
                    singleWindowTile(
                        label: L10n.string(isShort ? .shortWindow5h : .longWindow7d, language: language),
                        reading: model.snapshot.reading(for: id),
                        barColor: isShort ? shortColor : longColor,
                        now: now,
                        language: language,
                        blockReason: model.snapshot.windowBlockReason(for: id)
                    )
                }
            }

            Divider().overlay(Color.white.opacity(0.08))

            HStack(spacing: 6) {
                Circle()
                    .fill(sourceSummary.isHealthy
                        ? Color(red: 0.17, green: 0.89, blue: 0.64)
                        : Color(red: 1.0, green: 0.62, blue: 0.04))
                    .frame(width: 6, height: 6)

                Text("\(L10n.string(.dataSourceLabel, language: language)): \(sourceSummary.text)")
                    .font(.system(size: 10.5))
                    .foregroundStyle(Color.white.opacity(0.66))
                    .lineLimit(1)
                    .truncationMode(.tail)

                Spacer(minLength: 4)

                Text(intervalText)
                    .font(.system(size: 10, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(Color.white.opacity(0.62))
                    .padding(.horizontal, 6.5)
                    .padding(.vertical, 2)
                    .background(Color.white.opacity(0.08), in: Capsule())
            }
        }
        .padding(13)
        .background(Color.white.opacity(0.095), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.75)
        )
    }

    private func singleWindowTile(
        label: String,
        reading: RingReading,
        barColor: Color,
        now: Date,
        language: ResolvedLanguage,
        blockReason: QuotaWindowRestriction? = nil
    ) -> some View {
        let fraction = reading.remainingFraction ?? 0.0
        let pctText = reading.remainingPercentageInt.map { "\($0)%" } ?? "--"
        let isDimmed = (blockReason != nil)
        let relativeText: String = {
            if let blockReason {
                return L10n.string(blockReason == .weeklyExhausted ? .weeklyExhausted : .accountRestricted, language: language)
            }
            if let override = reading.subtitleOverride, !override.isEmpty {
                return L10n.localizedSubtitleOverride(override, language: language)
            }
            if let resetAt = reading.resetAt {
                return CountdownFormatter.format(resetAt: resetAt, now: now, language: language)
            }
            if reading.remainingPercentageInt == 100 {
                return L10n.string(.fullQuota, language: language)
            }
            return L10n.string(.waitSync, language: language)
        }()
        let exactText: String = {
            if let resetAt = reading.resetAt {
                let exact = CountdownFormatter.formatExactResetTime(resetAt: resetAt, now: now, language: language)
                switch language {
                case .zhHans, .ja:
                    return "\(exact) \(L10n.string(.resetSuffix, language: language))"
                case .en:
                    return "\(L10n.string(.resetSuffix, language: language)) \(exact)"
                }
            }
            return " "
        }()

        return VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.76))

            Text(pctText)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(
                    reading.remainingFraction == nil
                        ? Color.white.opacity(0.45)
                        : (isDimmed ? Color.white.opacity(0.76) : Color.white.opacity(0.98))
                )

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(Color.white.opacity(0.11))

                    if fraction > 0 {
                        Capsule(style: .continuous)
                            .fill(barColor)
                            .frame(width: max(geo.size.width * CGFloat(fraction), 4))
                            .saturation(isDimmed ? 0.14 : 1.0)
                            .brightness(isDimmed ? 0.06 : 0.0)
                            .opacity(isDimmed ? 0.58 : 1.0)
                    }
                }
            }
            .frame(height: 5.5)

            VStack(alignment: .leading, spacing: 1.5) {
                Text(relativeText)
                    .font(.system(size: 10.5, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(Color.white.opacity(isDimmed ? 0.68 : 0.78))
                    .lineLimit(1)

                Text(exactText)
                    .font(.system(size: 9.5))
                    .monospacedDigit()
                    .foregroundStyle(Color.white.opacity(isDimmed ? 0.60 : 0.70))
                    .lineLimit(1)
            }
        }
        .padding(11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.white.opacity(0.07), lineWidth: 0.75)
        )
    }

    func providerSourceSummary(for category: RingCategory, language: ResolvedLanguage) -> (text: String, isHealthy: Bool) {
        let diag: ProviderStatus? = {
            switch category {
            case .codex:
                return model.snapshot.diagnostics.first { $0.providerName == "Codex" }
            case .gemini:
                return model.snapshot.diagnostics.first { $0.providerName == "Antigravity" }
            case .claude:
                let antigravity = model.snapshot.diagnostics.first { $0.providerName == "Antigravity" }
                let claudeCode = model.snapshot.diagnostics.first { $0.providerName == "Claude Code" }
                switch model.settings.claudeDataSource {
                case .antigravity:
                    return antigravity
                case .claudeCode:
                    return claudeCode
                case .auto:
                    // The aggregator includes a Claude Code diagnostic in Auto only when it supplies Claude readings.
                    if case .ok = claudeCode?.state { return claudeCode }
                    if case .ok = antigravity?.state { return antigravity }
                    return antigravity ?? claudeCode
                }
            }
        }()

        let healthy = hasLiveReading(for: category)
        if let diag {
            switch diag.state {
            case .ok:
                return ("\(diag.providerName) · \(L10n.string(healthy ? .connectedStatus : .waitSync, language: language))", healthy)
            case .unconfigured(let hint):
                return ("\(diag.providerName) · \(L10n.localizedDiagnosticMessage(hint, language: language))", false)
            case .error(let msg):
                return ("\(diag.providerName) · \(L10n.localizedDiagnosticMessage(msg, language: language))", false)
            }
        }
        let fallbackName = category == .codex ? "OpenAI Codex" : (category == .gemini ? "Antigravity" : model.settings.claudeDataSource.localizedName(language))
        let demoReading = model.settings.demoMode && healthy
        return ("\(fallbackName) · \(L10n.string(demoReading ? .connectedStatus : .waitSync, language: language))", demoReading)
    }

    private func refreshIntervalBadge(language: ResolvedLanguage) -> String {
        switch model.settings.refreshIntervalSeconds {
        case 30: return L10n.string(.sec30, language: language)
        case 180: return L10n.string(.min3, language: language)
        case 300: return L10n.string(.min5, language: language)
        default: return L10n.string(.min1, language: language)
        }
    }

    private func restrictedBadge(language: ResolvedLanguage) -> some View {
        Text(L10n.string(.accountRestricted, language: language))
            .font(.system(size: 9.5, weight: .semibold))
            .foregroundStyle(Color(red: 1.0, green: 0.56, blue: 0.36))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Color(red: 1.0, green: 0.36, blue: 0.24).opacity(0.18), in: Capsule())
            .overlay(
                Capsule()
                    .strokeBorder(Color(red: 1.0, green: 0.42, blue: 0.28).opacity(0.32), lineWidth: 0.6)
            )
    }

    private func windowDetailRow(
        label: String,
        reading: RingReading,
        barColor: Color,
        now: Date,
        language: ResolvedLanguage,
        blockReason: QuotaWindowRestriction? = nil
    ) -> some View {
        let fraction = reading.remainingFraction ?? 0.0
        let pctText = reading.remainingPercentageInt.map { "\($0)%" } ?? "--"
        let isDimmed = (blockReason != nil)
        let resetText: String = {
            if let blockReason {
                return L10n.string(blockReason == .weeklyExhausted ? .weeklyExhausted : .accountRestricted, language: language)
            }
            if let override = reading.subtitleOverride, !override.isEmpty {
                return L10n.localizedSubtitleOverride(override, language: language)
            }
            if let resetAt = reading.resetAt {
                let exact = CountdownFormatter.formatExactResetTime(resetAt: resetAt, now: now, language: language)
                switch language {
                case .zhHans, .ja:
                    return "\(exact) \(L10n.string(.resetSuffix, language: language))"
                case .en:
                    return "\(L10n.string(.resetSuffix, language: language)) \(exact)"
                }
            }
            if reading.remainingPercentageInt == 100 {
                return L10n.string(.fullQuota, language: language)
            }
            return L10n.string(.waitSync, language: language)
        }()

        return VStack(spacing: 4.5) {
            HStack(spacing: 6) {
                Text(label)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.76))

                Spacer()

                Text(resetText)
                    .font(.system(size: 10.5))
                    .monospacedDigit()
                    .foregroundStyle(Color.white.opacity(isDimmed ? 0.64 : 0.56))

                Text(pctText)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(
                        reading.remainingFraction == nil
                            ? Color.white.opacity(0.45)
                            : (isDimmed ? Color.white.opacity(0.76) : Color.white.opacity(0.95))
                    )
                    .frame(minWidth: 34, alignment: .trailing)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(Color.white.opacity(0.11))

                    if fraction > 0 {
                        Capsule(style: .continuous)
                            .fill(barColor)
                            .frame(width: max(geo.size.width * CGFloat(fraction), 4))
                            .saturation(isDimmed ? 0.14 : 1.0)
                            .brightness(isDimmed ? 0.06 : 0.0)
                            .opacity(isDimmed ? 0.58 : 1.0)
                    }
                }
            }
            .frame(height: 4.5)
        }
    }
}
