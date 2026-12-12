import FuelRingsCore
import SwiftUI

extension QuotaMenuPopoverView {
    func paletteContent(language: ResolvedLanguage) -> some View {
        VStack(spacing: 8) {
            widgetPreviewStage(language: language)

            HStack(spacing: 6) {
                ringStyleSegmentedControl(language: language)
                previewSizeToggle(language: language)
            }

            HollowRingPaletteSectionView(
                theme: $model.settings.theme,
                customColor: $model.settings.customColor,
                ringDiameter: 126,
                ringWidth: 17,
                language: language
            ) { commitNow in
                actions.onThemeChange(model.settings.theme, model.settings.customColor, commitNow)
            }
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
