import FuelRingsCore
import SwiftUI

public struct HollowHueRingView: View {
    @Binding public var color: ThemeColor
    public let themeName: String
    public var diameter: CGFloat = 176
    public var ringWidth: CGFloat = 20
    public var onCommit: (() -> Void)?

    public init(
        color: Binding<ThemeColor>,
        themeName: String,
        diameter: CGFloat = 176,
        ringWidth: CGFloat = 20,
        onCommit: (() -> Void)? = nil
    ) {
        self._color = color
        self.themeName = themeName
        self.diameter = diameter
        self.ringWidth = ringWidth
        self.onCommit = onCommit
    }

    public var body: some View {
        let radius = diameter / 2.0
        let centerlineRadius = radius - (ringWidth / 2.0)
        let angle = color.hue * 2.0 * .pi
        let knobOffset = CGSize(
            width: cos(angle) * centerlineRadius,
            height: sin(angle) * centerlineRadius
        )
        let displayColor = color.clampedForCardContrast()
        let pureHueColor = Color(hue: color.hue, saturation: 1.0, brightness: 0.92)
        let centerDiameter = max(diameter - ringWidth * 2.0 - 20.0, 56.0)

        ZStack {
            // Hollow hue spectrum ring
            Circle()
                .stroke(
                    AngularGradient(
                        gradient: Gradient(colors: [
                            Color(hue: 0.0 / 6.0, saturation: 0.92, brightness: 0.95),
                            Color(hue: 1.0 / 6.0, saturation: 0.92, brightness: 0.95),
                            Color(hue: 2.0 / 6.0, saturation: 0.92, brightness: 0.95),
                            Color(hue: 3.0 / 6.0, saturation: 0.92, brightness: 0.95),
                            Color(hue: 4.0 / 6.0, saturation: 0.92, brightness: 0.95),
                            Color(hue: 5.0 / 6.0, saturation: 0.92, brightness: 0.95),
                            Color(hue: 6.0 / 6.0, saturation: 0.92, brightness: 0.95)
                        ]),
                        center: .center
                    ),
                    lineWidth: ringWidth
                )
                .frame(width: centerlineRadius * 2, height: centerlineRadius * 2)

            // Outer & inner crisp glass borders
            Circle()
                .strokeBorder(Color.white.opacity(0.20), lineWidth: 1)
                .frame(width: diameter, height: diameter)

            Circle()
                .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
                .frame(width: diameter - ringWidth * 2, height: diameter - ringWidth * 2)

            // Hollow center: glowing circular glass swatch + #HEX + active theme name
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(
                                    hue: displayColor.hue,
                                    saturation: displayColor.saturation,
                                    brightness: min(displayColor.brightness + 0.06, 0.52)
                                ),
                                Color(
                                    hue: displayColor.hue,
                                    saturation: displayColor.saturation,
                                    brightness: max(displayColor.brightness - 0.08, 0.10)
                                )
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.white.opacity(0.18), Color.clear],
                            center: .topTrailing,
                            startRadius: 2,
                            endRadius: centerDiameter * 0.8
                        )
                    )

                Circle()
                    .strokeBorder(Color.white.opacity(0.24), lineWidth: 1)

                if diameter <= 112 {
                    Text(displayColor.hexString)
                        .font(.system(size: 11.0, weight: .semibold, design: .monospaced))
                        .foregroundStyle(Color.white.opacity(0.95))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                        .padding(.horizontal, 4)
                } else {
                    VStack(spacing: 2) {
                        Text(displayColor.hexString)
                            .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(Color.white.opacity(0.95))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)

                        Text(themeName)
                            .font(.system(size: 9.5, weight: .medium))
                            .foregroundStyle(Color.white.opacity(0.70))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .padding(.horizontal, 6)
                }
            }
            .frame(width: centerDiameter, height: centerDiameter)
            .shadow(color: Color.black.opacity(0.32), radius: 8, x: 0, y: 3)

            // Draggable circular indicator riding along the hollow hue ring
            Circle()
                .fill(pureHueColor)
                .frame(width: 22, height: 22)
                .overlay(
                    Circle()
                        .strokeBorder(Color.white, lineWidth: 2.5)
                )
                .shadow(color: Color.black.opacity(0.45), radius: 3, x: 0, y: 1)
                .offset(knobOffset)
        }
        .frame(width: diameter, height: diameter)
        .contentShape(Circle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    updateHue(at: value.location, radius: radius)
                }
                .onEnded { value in
                    updateHue(at: value.location, radius: radius)
                    onCommit?()
                }
        )
    }

    private func updateHue(at location: CGPoint, radius: CGFloat) {
        let dx = location.x - radius
        let dy = location.y - radius
        // Ignore drags directly inside the center preview circle so accidental clicks in center don't jump hue.
        let dist = hypot(dx, dy)
        let innerThreshold = (diameter / 2.0) - ringWidth - 10.0
        guard dist >= innerThreshold * 0.45 else { return }

        var angle = atan2(dy, dx)
        if angle < 0 {
            angle += 2.0 * .pi
        }
        let nextHue = angle / (2.0 * .pi)
        color = ThemeColor(hue: nextHue, saturation: max(color.saturation, 0.12), brightness: color.brightness)
    }
}

public struct HollowRingPaletteSectionView: View {
    @Binding public var theme: WidgetTheme
    @Binding public var customColor: ThemeColor
    public var ringDiameter: CGFloat
    public var ringWidth: CGFloat
    public var language: ResolvedLanguage
    public var onChanged: (_ commitImmediately: Bool) -> Void

    public init(
        theme: Binding<WidgetTheme>,
        customColor: Binding<ThemeColor>,
        ringDiameter: CGFloat = 126,
        ringWidth: CGFloat = 17,
        language: ResolvedLanguage = .zhHans,
        onChanged: @escaping (_ commitImmediately: Bool) -> Void
    ) {
        self._theme = theme
        self._customColor = customColor
        self.ringDiameter = ringDiameter
        self.ringWidth = ringWidth
        self.language = language
        self.onChanged = onChanged
    }

    private var activeColor: ThemeColor {
        theme == .custom ? customColor : theme.presetColor
    }

    public var body: some View {
        let color = activeColor
        let isCompact = ringDiameter <= 112
        let presetSize: CGFloat = isCompact ? 22 : 25
        let presetOuter: CGFloat = isCompact ? 26 : 30

        VStack(spacing: isCompact ? 5.0 : 8) {
            HollowHueRingView(
                color: Binding(
                    get: { color },
                    set: { next in
                        theme = .custom
                        customColor = next
                        onChanged(false)
                    }
                ),
                themeName: theme.localizedName(language),
                diameter: ringDiameter,
                ringWidth: ringWidth
            ) {
                onChanged(true)
            }

            VStack(spacing: isCompact ? 3.5 : 6) {
                // Saturation slider
                HStack(spacing: 10) {
                    Text(L10n.string(.saturationLabel, language: language))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.72))
                        .frame(width: 32, alignment: .leading)

                    CircularRangeSliderView(
                        value: Binding(
                            get: { color.saturation },
                            set: { nextSat in
                                theme = .custom
                                customColor = ThemeColor(
                                    hue: color.hue,
                                    saturation: nextSat,
                                    brightness: color.brightness
                                )
                                onChanged(false)
                            }
                        ),
                        range: 0.0...0.85,
                        startColor: Color(hue: color.hue, saturation: 0.0, brightness: max(color.brightness, 0.35)),
                        endColor: Color(hue: color.hue, saturation: 0.85, brightness: max(color.brightness, 0.50)),
                        thumbColor: Color(hue: color.hue, saturation: color.saturation, brightness: max(color.brightness, 0.42)),
                        onCommit: { onChanged(true) }
                    )
                }

                // Brightness / Depth slider
                HStack(spacing: 10) {
                    Text(L10n.string(.depthLabel, language: language))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.72))
                        .frame(width: 32, alignment: .leading)

                    CircularRangeSliderView(
                        value: Binding(
                            get: { color.brightness },
                            set: { nextBright in
                                theme = .custom
                                customColor = ThemeColor(
                                    hue: color.hue,
                                    saturation: color.saturation,
                                    brightness: nextBright
                                )
                                onChanged(false)
                            }
                        ),
                        range: 0.16...0.48,
                        startColor: Color(hue: color.hue, saturation: color.saturation, brightness: 0.16),
                        endColor: Color(hue: color.hue, saturation: color.saturation, brightness: 0.48),
                        thumbColor: color.clampedForCardContrast().swiftUIColor,
                        onCommit: { onChanged(true) }
                    )
                }
            }
            .padding(.horizontal, 4)

            if isCompact {
                Text(theme.localizedName(language))
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.76))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }

            // 6 Circular preset swatches
            HStack(spacing: isCompact ? 12 : 14) {
                ForEach(WidgetTheme.presets, id: \.self) { preset in
                    let isSelected = (theme == preset)
                    Button {
                        theme = preset
                        customColor = preset.presetColor
                        onChanged(true)
                    } label: {
                        ZStack {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            preset.presetColor.clampedForCardContrast().swiftUIColor,
                                            ThemeColor(
                                                hue: preset.presetColor.hue,
                                                saturation: preset.presetColor.saturation,
                                                brightness: max(preset.presetColor.brightness - 0.08, 0.10)
                                            ).swiftUIColor
                                        ],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: presetSize, height: presetSize)

                            Circle()
                                .strokeBorder(
                                    isSelected ? Color.white : Color.white.opacity(0.22),
                                    lineWidth: isSelected ? 2.2 : 1
                                )
                                .frame(width: isSelected ? presetOuter : presetSize, height: isSelected ? presetOuter : presetSize)
                        }
                        .frame(width: presetOuter, height: presetOuter)
                        .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .help(preset.localizedName(language))
                }
            }
        }
    }
}

private struct CircularRangeSliderView: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    let startColor: Color
    let endColor: Color
    let thumbColor: Color
    var onCommit: () -> Void

    var body: some View {
        GeometryReader { geo in
            let width = max(geo.size.width, 40)
            let knobSize: CGFloat = 16
            let trackHeight: CGFloat = 7
            let span = max(range.upperBound - range.lowerBound, 0.0001)
            let clamped = min(max(value, range.lowerBound), range.upperBound)
            let progress = (clamped - range.lowerBound) / span
            let travel = width - knobSize
            let knobX = progress * travel

            ZStack(alignment: .leading) {
                Capsule(style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [startColor, endColor],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(height: trackHeight)
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(Color.white.opacity(0.20), lineWidth: 0.75)
                    )

                Circle()
                    .fill(thumbColor)
                    .frame(width: knobSize, height: knobSize)
                    .overlay(Circle().strokeBorder(Color.white, lineWidth: 2))
                    .shadow(color: Color.black.opacity(0.45), radius: 2.5, x: 0, y: 1)
                    .offset(x: knobX)
            }
            .frame(height: 20)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        updateValue(x: gesture.location.x, knobSize: knobSize, travel: travel)
                    }
                    .onEnded { gesture in
                        updateValue(x: gesture.location.x, knobSize: knobSize, travel: travel)
                        onCommit()
                    }
            )
        }
        .frame(height: 20)
    }

    private func updateValue(x: CGFloat, knobSize: CGFloat, travel: CGFloat) {
        let ratio = travel > 0 ? min(max((x - knobSize / 2.0) / travel, 0.0), 1.0) : 0.5
        let span = range.upperBound - range.lowerBound
        value = range.lowerBound + ratio * span
    }
}
