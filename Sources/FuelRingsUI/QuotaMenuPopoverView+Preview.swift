import AppKit
import FuelRingsCore
import SwiftUI

extension QuotaMenuPopoverView {
    private var resolvedSystemColorScheme: ColorScheme {
        if let override = model.previewSystemColorScheme {
            return override
        }
        let appearance = NSApp?.effectiveAppearance ?? NSAppearance.currentDrawing()
        return appearance.bestMatch(from: [.darkAqua, .aqua]) == .aqua ? .light : .dark
    }

    private var resolvedSmallPreviewCategory: RingCategory {
        if let selected = model.smallPreviewCategory, activeEnabledCategories.contains(selected) {
            return selected
        }
        return activeEnabledCategories.first ?? .claude
    }

    private var previewSnapshot: QuotaSnapshot {
        QuotaSnapshot(
            readings: model.snapshot.readings,
            diagnostics: model.snapshot.diagnostics,
            fetchedAt: model.snapshot.fetchedAt,
            isDemo: model.snapshot.isDemo,
            theme: model.settings.theme,
            backgroundMode: model.settings.backgroundMode,
            customColor: model.settings.customColor,
            ringStyle: model.settings.ringStyle,
            visibleCategories: activeEnabledCategories,
            codexExtras: model.snapshot.codexExtras,
            language: model.settings.language,
            resetTimeDisplayMode: model.settings.resetTimeDisplayMode
        )
    }

    func widgetPreviewStage(language: ResolvedLanguage) -> some View {
        let snap = previewSnapshot
        let sysScheme = resolvedSystemColorScheme

        return ZStack {
            if model.previewSize == .medium {
                FuelRingsWidgetCanvasView(
                    snapshot: snap,
                    now: Date(),
                    layout: .gridMedium,
                    isDemo: model.settings.demoMode,
                    systemColorSchemeOverride: sysScheme
                )
                .frame(width: 329, height: 155)
                .background(
                    QuotaWidgetThemeBackground(
                        mode: snap.backgroundMode,
                        customColor: snap.resolvedThemeColor,
                        systemColorScheme: sysScheme
                    )
                )
                .containerShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .shadow(color: Color.black.opacity(0.32), radius: 10, x: 0, y: 4)
            } else {
                smallWidgetPreviewRow(snapshot: snap, systemColorScheme: sysScheme, language: language)
            }
        }
        .frame(width: 329, height: 155)
    }

    private func smallWidgetPreviewRow(
        snapshot snap: QuotaSnapshot,
        systemColorScheme: ColorScheme,
        language: ResolvedLanguage
    ) -> some View {
        let selectedCategory = resolvedSmallPreviewCategory

        return HStack(spacing: 12) {
            QuotaSmallWidgetCanvasView(
                snapshot: snap,
                category: selectedCategory,
                now: Date(),
                isDemo: model.settings.demoMode,
                systemColorSchemeOverride: systemColorScheme
            )
            .frame(width: 155, height: 155)
            .background(
                QuotaWidgetThemeBackground(
                    mode: snap.backgroundMode,
                    customColor: snap.resolvedThemeColor,
                    systemColorScheme: systemColorScheme
                )
            )
            .containerShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: Color.black.opacity(0.32), radius: 10, x: 0, y: 4)

            VStack(alignment: .leading, spacing: 8) {
                Text(L10n.string(.smallWidgetCaption, language: language))
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.78))
                    .lineLimit(1)

                if activeEnabledCategories.count > 1 {
                    VStack(spacing: 5) {
                        ForEach(activeEnabledCategories) { category in
                            let isChosen = (category == selectedCategory)
                            let accent = QuotaRingColorPalette.primaryColor(for: category, themeColor: model.settings.resolvedThemeColor)
                            let id = snap.visibleWindowIDs(for: category).first ?? category.shortWindowID
                            let block = snap.windowBlockReason(for: id)
                            let value = snap.reading(for: id).displayText(blockedBy: block, language: language)
                            Button {
                                model.smallPreviewCategory = category
                            } label: {
                                HStack(spacing: 6) {
                                    categoryGlyph(category, size: 10.5, color: isChosen ? accent : accent.opacity(0.75))
                                    Text(category.displayName)
                                        .font(.system(size: 11, weight: isChosen ? .semibold : .medium))
                                        .foregroundStyle(isChosen ? Color.white : Color.white.opacity(0.68))
                                    Spacer(minLength: 2)
                                    Text(value)
                                        .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                                        .monospacedDigit()
                                        .foregroundStyle(block == nil ? Color.white.opacity(isChosen ? 0.90 : 0.56) : Color(red: 1, green: 0.63, blue: 0.48))
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.75)
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(isChosen ? Color.white.opacity(0.15) : Color.white.opacity(0.04))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .strokeBorder(isChosen ? accent.opacity(0.45) : Color.white.opacity(0.06), lineWidth: 0.75)
                                )
                                .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                } else {
                    let accent = QuotaRingColorPalette.primaryColor(for: selectedCategory, themeColor: model.settings.resolvedThemeColor)
                    HStack(spacing: 6) {
                        categoryGlyph(selectedCategory, size: 13, color: accent)
                        Text(selectedCategory.displayName)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Color.white.opacity(0.95))
                    }

                    if selectedCategory == .codex, let extras = snap.codexExtras {
                        HStack(spacing: 5) {
                            if let plan = extras.planType, !plan.isEmpty {
                                Text(plan.uppercased())
                                    .font(.system(size: 9, weight: .bold, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.84))
                                    .padding(.horizontal, 5.5)
                                    .padding(.vertical, 2)
                                    .background(Color.white.opacity(0.12), in: Capsule())
                            }
                            if let vouchers = extras.resetCreditsAvailable {
                                Text(L10n.voucherText(count: vouchers, language: language))
                                    .font(.system(size: 9.5, weight: .semibold))
                                    .foregroundStyle(vouchers > 0 ? Color(red: 0.26, green: 0.93, blue: 0.70) : Color.white.opacity(0.62))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.white.opacity(0.08), in: Capsule())
                                    .lineLimit(1)
                            }
                        }
                    }

                    Spacer(minLength: 0)

                    Text(L10n.string(.smallWidgetEditTip, language: language))
                        .font(.system(size: 10))
                        .foregroundStyle(Color.white.opacity(0.56))
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)
            }
            .padding(11)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.75)
            )
        }
    }

    func previewSizeToggle(language: ResolvedLanguage) -> some View {
        HStack(spacing: 2) {
            ForEach(PopoverPreviewSize.allCases, id: \.self) { size in
                let isSelected = (model.previewSize == size)
                Button {
                    guard model.previewSize != size else { return }
                    withAnimation(.easeInOut(duration: 0.18)) {
                        model.previewSize = size
                    }
                } label: {
                    Image(systemName: size == .medium ? "rectangle.fill" : "square.fill")
                        .font(.system(size: size == .medium ? 10 : 9.5, weight: .semibold))
                        .foregroundStyle(isSelected ? Color.white : Color.white.opacity(0.70))
                        .frame(width: 24, height: 22)
                        .background(
                            Capsule(style: .continuous)
                                .fill(isSelected ? Color.white.opacity(0.20) : Color.clear)
                        )
                        .contentShape(Capsule(style: .continuous))
                }
                .buttonStyle(.plain)
                .help(L10n.string(size == .medium ? .previewMediumTooltip : .previewSmallTooltip, language: language))
            }
        }
        .padding(3)
        .background(Color.white.opacity(0.08), in: Capsule(style: .continuous))
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.75)
        )
    }
}
