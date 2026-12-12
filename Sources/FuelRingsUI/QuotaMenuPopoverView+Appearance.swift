import FuelRingsCore
import SwiftUI

extension QuotaMenuPopoverView {
    func paletteContent(language: ResolvedLanguage) -> some View {
        VStack(spacing: 7) {
            widgetPreviewStage(language: language)

            HStack(spacing: 6) {
                ringStyleSegmentedControl(language: language)
                previewSizeToggle(language: language)
            }

            backgroundModeSegmentedControl(language: language)

            if model.settings.backgroundMode == .custom {
                HollowRingPaletteSectionView(
                    theme: $model.settings.theme,
                    customColor: $model.settings.customColor,
                    ringDiameter: 96,
                    ringWidth: 13.5,
                    language: language
                ) { commitNow in
                    actions.onThemeChange(model.settings.theme, model.settings.customColor, commitNow)
                }
            } else {
                backgroundModeSummaryCard(
                    mode: model.settings.backgroundMode,
                    language: language
                )
            }
        }
    }

    private func backgroundModeSegmentedControl(language: ResolvedLanguage) -> some View {
        HStack(spacing: 3) {
            ForEach(WidgetBackgroundMode.allCases) { mode in
                let isSelected = (model.settings.backgroundMode == mode)
                Button {
                    guard model.settings.backgroundMode != mode else { return }
                    withAnimation(.easeInOut(duration: 0.16)) {
                        model.settings.backgroundMode = mode
                    }
                    actions.onBackgroundModeChange(mode)
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: backgroundModeIcon(for: mode))
                            .font(.system(size: 10, weight: .semibold))
                        Text(mode.localizedName(language))
                            .font(.system(size: 11, weight: isSelected ? .semibold : .medium))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .foregroundStyle(isSelected ? Color.white : Color.white.opacity(0.68))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(
                        Capsule(style: .continuous)
                            .fill(isSelected ? Color.white.opacity(0.18) : Color.clear)
                    )
                    .contentShape(Capsule(style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .frame(height: 28)
        .padding(3)
        .background(Color.white.opacity(0.08), in: Capsule(style: .continuous))
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.75)
        )
    }

    private func backgroundModeSummaryCard(
        mode: WidgetBackgroundMode,
        language: ResolvedLanguage
    ) -> some View {
        VStack(spacing: 12) {
            Spacer(minLength: 4)

            Image(systemName: backgroundModeIcon(for: mode))
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.90))
                .frame(width: 50, height: 50)
                .background(Color.white.opacity(0.09), in: Circle())
                .overlay(Circle().strokeBorder(Color.white.opacity(0.14), lineWidth: 0.75))

            VStack(spacing: 5) {
                Text(mode.localizedName(language))
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.95))

                Text(mode.localizedDescription(language))
                    .font(.system(size: 11.5))
                    .foregroundStyle(Color.white.opacity(0.72))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 12)
            }

            Button {
                withAnimation(.easeInOut(duration: 0.16)) {
                    model.settings.backgroundMode = .custom
                }
                actions.onBackgroundModeChange(.custom)
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "paintpalette")
                        .font(.system(size: 11, weight: .semibold))
                    Text(L10n.string(.themeCustom, language: language))
                        .font(.system(size: 11, weight: .medium))
                }
                .foregroundStyle(Color.white.opacity(0.90))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.white.opacity(0.12), in: Capsule())
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.14), lineWidth: 0.75))
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)

            Spacer(minLength: 4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(14)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.75)
        )
    }

    private func backgroundModeIcon(for mode: WidgetBackgroundMode) -> String {
        switch mode {
        case .auto: return "circle.lefthalf.filled"
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        case .custom: return "paintpalette.fill"
        }
    }

    private func ringStyleSegmentedControl(language: ResolvedLanguage) -> some View {
        HStack(spacing: 4) {
            ForEach(RingDisplayStyle.allCases, id: \.self) { style in
                let isSelected = (model.settings.ringStyle == style)
                Button {
                    if model.previewSize == .small {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            model.previewSize = .medium
                        }
                    }
                    guard model.settings.ringStyle != style else { return }
                    model.settings.ringStyle = style
                    actions.onRingStyleChange(style)
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: style == .concentric ? "circle.circle" : "circle.grid.2x2")
                            .font(.system(size: 10.5, weight: .semibold))
                        Text(style.localizedName(language))
                            .font(.system(size: 11.5, weight: isSelected ? .semibold : .medium))
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                    }
                    .foregroundStyle(isSelected ? Color.white : Color.white.opacity(0.64))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(
                        Capsule(style: .continuous)
                            .fill(isSelected ? Color.white.opacity(0.18) : Color.clear)
                    )
                    .contentShape(Capsule(style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .frame(height: 28)
        .padding(3)
        .background(Color.white.opacity(0.08), in: Capsule(style: .continuous))
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.75)
        )
    }
}
