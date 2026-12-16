import AppKit
import Foundation
import FuelRingsCore
import FuelRingsUI
import SwiftUI

@MainActor
private func renderViewToPNG<V: View>(_ view: V, to outputPath: String) -> Int32 {
    let renderer = ImageRenderer(content: view)
    renderer.scale = 2.0

    guard let nsImage = renderer.nsImage,
          let cgImage = nsImage.cgImage(forProposedRect: nil, context: nil, hints: nil),
          let pngData = NSBitmapImageRep(cgImage: cgImage).representation(using: .png, properties: [:]) else {
        fputs("Failed to render PNG\n", stderr)
        return 1
    }

    let outURL = URL(fileURLWithPath: SettingsStore.expandTilde(outputPath))
    do {
        try FileManager.default.createDirectory(at: outURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try pngData.write(to: outURL, options: .atomic)
        print("Saved snapshot to \(outURL.path)")
        return 0
    } catch {
        fputs("Write PNG error: \(error.localizedDescription)\n", stderr)
        return 1
    }
}

@MainActor
private func runSnapshotCLI() async -> Int32 {
    let args = CommandLine.arguments
    var forceDemo = false
    var layout: QuotaWidgetLayout = .gridMedium
    var theme: WidgetTheme = .weatherSlate
    var customHex: String?
    var snapshotPath: String?
    var heroBannerPath: String?
    var hideDemoBadge = false
    var palettePreviewPath: String?
    var popoverPreviewPath: String?
    var popoverTab: PopoverTab = .overview
    var ringStyleOverride: RingDisplayStyle?
    var categoriesOverride: [RingCategory]?
    var languageOverride: AppLanguage?
    var backgroundModeOverride: WidgetBackgroundMode?
    var systemSchemeOverride: ColorScheme = .dark
    var previewSize: PopoverPreviewSize = .medium
    var smallPageIndex: Int = 0
    var writeShared = false

    var idx = 1
    while idx < args.count {
        switch args[idx] {
        case "--demo":
            forceDemo = true
        case "--write-shared":
            writeShared = true
        case "--style":
            if idx + 1 < args.count {
                switch args[idx + 1].lowercased() {
                case "small": layout = .small
                case "grid-medium", "bar-medium", "bar-xl", "grid-large": layout = .gridMedium
                default: break
                }
                idx += 1
            }
        case "--theme":
            if idx + 1 < args.count {
                switch args[idx + 1].lowercased() {
                case "sunset": theme = .sunsetPlum
                case "weather": theme = .weatherSlate
                case "charcoal": theme = .softCharcoal
                case "midnight": theme = .midnightViolet
                case "teal": theme = .pineTeal
                case "amber": theme = .amberDusk
                default:
                    if let parsed = WidgetTheme(rawValue: args[idx + 1]) {
                        theme = parsed
                    }
                }
                idx += 1
            }
        case "--hex":
            if idx + 1 < args.count {
                customHex = args[idx + 1]
                idx += 1
            }
        case "--snapshot":
            if idx + 1 < args.count {
                snapshotPath = args[idx + 1]
                idx += 1
            }
        case "--hero-banner":
            if idx + 1 < args.count {
                heroBannerPath = args[idx + 1]
                idx += 1
            }
        case "--hide-demo-badge":
            hideDemoBadge = true
        case "--palette-preview":
            if idx + 1 < args.count {
                palettePreviewPath = args[idx + 1]
                popoverTab = .palette
                idx += 1
            }
        case "--popover-preview":
            if idx + 1 < args.count {
                popoverPreviewPath = args[idx + 1]
                idx += 1
            }
        case "--popover-tab":
            if idx + 1 < args.count {
                switch args[idx + 1].lowercased() {
                case "overview": popoverTab = .overview
                case "palette": popoverTab = .palette
                case "settings": popoverTab = .settings
                default: break
                }
                idx += 1
            }
        case "--ring-style":
            if idx + 1 < args.count {
                switch args[idx + 1].lowercased() {
                case "separate": ringStyleOverride = .separate
                case "concentric": ringStyleOverride = .concentric
                default: break
                }
                idx += 1
            }
        case "--categories":
            if idx + 1 < args.count {
                let parsed = args[idx + 1]
                    .split(separator: ",")
                    .compactMap { RingCategory(rawValue: String($0).trimmingCharacters(in: .whitespacesAndNewlines).lowercased()) }
                if !parsed.isEmpty {
                    categoriesOverride = parsed
                }
                idx += 1
            }
        case "--lang":
            if idx + 1 < args.count {
                switch args[idx + 1].lowercased() {
                case "system", "auto": languageOverride = .system
                case "zh", "zh-hans", "zhhans": languageOverride = .zhHans
                case "en": languageOverride = .en
                case "ja", "jp": languageOverride = .ja
                default: break
                }
                idx += 1
            }
        case "--preview-size":
            if idx + 1 < args.count {
                switch args[idx + 1].lowercased() {
                case "small": previewSize = .small
                case "medium": previewSize = .medium
                default: break
                }
                idx += 1
            }
        case "--bg":
            if idx + 1 < args.count {
                switch args[idx + 1].lowercased() {
                case "auto": backgroundModeOverride = .auto
                case "light": backgroundModeOverride = .light
                case "dark": backgroundModeOverride = .dark
                case "custom": backgroundModeOverride = .custom
                default: break
                }
                idx += 1
            }
        case "--system-scheme":
            if idx + 1 < args.count {
                switch args[idx + 1].lowercased() {
                case "light": systemSchemeOverride = .light
                case "dark": systemSchemeOverride = .dark
                default: break
                }
                idx += 1
            }
        case "--page":
            if idx + 1 < args.count, let val = Int(args[idx + 1]) {
                smallPageIndex = max(val, 0)
                idx += 1
            }
        default:
            break
        }
        idx += 1
    }

    var settings = forceDemo ? WidgetSettings(demoMode: true, hasDismissedDesktopGuide: true) : SettingsStore().load()
    settings.theme = theme
    if let customHex, let parsedColor = ThemeColor(hex: customHex) {
        settings.theme = .custom
        settings.customColor = parsedColor
    } else {
        settings.customColor = theme.presetColor
    }
    if let ringStyleOverride {
        settings.ringStyle = ringStyleOverride
    }
    if let categoriesOverride {
        settings.enabledCategories = categoriesOverride
    }
    if let languageOverride {
        settings.language = languageOverride
    }
    if let backgroundModeOverride {
        settings.backgroundMode = backgroundModeOverride
    } else if customHex != nil || args.contains("--theme") {
        settings.backgroundMode = .custom
    }

    let aggregator = QuotaAggregator()
    let snapshot = await aggregator.refresh(settings: settings, now: Date())
    let renderSnapshot = hideDemoBadge
        ? QuotaSnapshot(
            readings: snapshot.readings,
            diagnostics: snapshot.diagnostics,
            fetchedAt: snapshot.fetchedAt,
            isDemo: false,
            theme: snapshot.theme,
            backgroundMode: snapshot.backgroundMode,
            customColor: snapshot.customColor,
            ringStyle: snapshot.ringStyle,
            visibleCategories: snapshot.visibleCategories,
            codexExtras: snapshot.codexExtras,
            language: snapshot.language,
            resetTimeDisplayMode: snapshot.resetTimeDisplayMode
        )
        : snapshot

    for diag in snapshot.diagnostics {
        print(diag.shortSummary)
    }

    if writeShared {
        do {
            try SharedSnapshotStore.save(snapshot)
            print("Wrote shared snapshot to \(SharedSnapshotStore.snapshotFileURL().path)")
        } catch {
            fputs("Shared snapshot save error: \(error.localizedDescription)\n", stderr)
            return 1
        }
    }

    let targetPopoverPath = popoverPreviewPath ?? palettePreviewPath
    if let targetPopoverPath {
        let app = NSApplication.shared
        app.setActivationPolicy(.prohibited)

        let model = QuotaPopoverModel(
            selectedTab: popoverTab,
            snapshot: snapshot,
            settings: settings,
            isRefreshing: false,
            launchAtLoginEnabled: true,
            canToggleLaunchAtLogin: true,
            resolvedAgyPath: "/usr/local/bin/agy",
            previewSize: previewSize,
            previewSystemColorScheme: systemSchemeOverride
        )
        let popoverCard = QuotaMenuPopoverView(
            model: model,
            actions: PopoverActions(),
            usesStaticSnapshotLayout: true
        )
            .background(
                LinearGradient(
                    colors: [
                        Color(red: 0.14, green: 0.15, blue: 0.18).opacity(0.92),
                        Color(red: 0.10, green: 0.11, blue: 0.14).opacity(0.94)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.42), radius: 16, x: 0, y: 8)
            .padding(20)
            .background(
                LinearGradient(
                    colors: [
                        Color(red: 0.22, green: 0.18, blue: 0.30),
                        Color(red: 0.12, green: 0.16, blue: 0.24)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )

        let status = renderViewToPNG(popoverCard, to: targetPopoverPath)
        if status != 0 { return status }
    }

    if let snapshotPath {
        let app = NSApplication.shared
        app.setActivationPolicy(.prohibited)

        let size = layout.idealSize
        let cardContent: AnyView
        if layout == .small {
            let cats = renderSnapshot.activeCategories
            let targetCategory = cats[smallPageIndex % max(cats.count, 1)]
            cardContent = AnyView(
                QuotaSmallWidgetCanvasView(
                    snapshot: renderSnapshot,
                    category: targetCategory,
                    now: renderSnapshot.fetchedAt,
                    isDemo: settings.demoMode && !hideDemoBadge,
                    systemColorSchemeOverride: systemSchemeOverride
                )
            )
        } else {
            cardContent = AnyView(
                FuelRingsWidgetCanvasView(
                    snapshot: renderSnapshot,
                    now: renderSnapshot.fetchedAt,
                    layout: layout,
                    isDemo: settings.demoMode && !hideDemoBadge,
                    systemColorSchemeOverride: systemSchemeOverride
                )
            )
        }

        let isLightCard = WidgetSurfaceAppearance.resolve(
            mode: snapshot.backgroundMode,
            systemColorScheme: systemSchemeOverride,
            customColor: snapshot.resolvedThemeColor
        ).isLightSurface

        let cardView = cardContent
            .frame(width: size.width, height: size.height)
            .background(
                QuotaWidgetThemeBackground(
                    mode: snapshot.backgroundMode,
                    customColor: snapshot.resolvedThemeColor,
                    systemColorScheme: systemSchemeOverride
                )
            )
            .containerShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .shadow(color: Color.black.opacity(isLightCard ? 0.14 : 0.32), radius: 14, x: 0, y: 6)
            .environment(\.colorScheme, systemSchemeOverride)

        let backdropColors: [Color] = isLightCard
            ? [
                Color(red: 0.90, green: 0.93, blue: 0.97),
                Color(red: 0.85, green: 0.89, blue: 0.95),
                Color(red: 0.82, green: 0.86, blue: 0.93)
            ]
            : [
                Color(red: 0.18, green: 0.24, blue: 0.34),
                Color(red: 0.26, green: 0.20, blue: 0.32),
                Color(red: 0.12, green: 0.16, blue: 0.24)
            ]

        let preview = ZStack {
            LinearGradient(
                colors: backdropColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            cardView.padding(24)
        }

        let status = renderViewToPNG(preview, to: snapshotPath)
        if status != 0 { return status }
    }

    if let heroBannerPath {
        let app = NSApplication.shared
        app.setActivationPolicy(.prohibited)

        let cats = renderSnapshot.activeCategories
        let targetCategory = cats[smallPageIndex % max(cats.count, 1)]
        let mediumSize = QuotaWidgetLayout.gridMedium.idealSize
        let smallSize = QuotaWidgetLayout.small.idealSize
        let showDemo = settings.demoMode && !hideDemoBadge
        let isLightCard = WidgetSurfaceAppearance.resolve(
            mode: renderSnapshot.backgroundMode,
            systemColorScheme: systemSchemeOverride,
            customColor: renderSnapshot.resolvedThemeColor
        ).isLightSurface

        let mediumCard = FuelRingsWidgetCanvasView(
            snapshot: renderSnapshot,
            now: renderSnapshot.fetchedAt,
            layout: .gridMedium,
            isDemo: showDemo,
            systemColorSchemeOverride: systemSchemeOverride
        )
        .frame(width: mediumSize.width, height: mediumSize.height)
        .background(
            QuotaWidgetThemeBackground(
                mode: renderSnapshot.backgroundMode,
                customColor: renderSnapshot.resolvedThemeColor,
                systemColorScheme: systemSchemeOverride
            )
        )
        .containerShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(
                    isLightCard ? Color.white.opacity(0.88) : Color.white.opacity(0.14),
                    lineWidth: 0.75
                )
        )
        .shadow(
            color: Color(red: 0.08, green: 0.14, blue: 0.28).opacity(isLightCard ? 0.09 : 0.34),
            radius: 22,
            x: 0,
            y: 12
        )
        .shadow(
            color: Color(red: 0.08, green: 0.14, blue: 0.28).opacity(isLightCard ? 0.06 : 0.20),
            radius: 5,
            x: 0,
            y: 2
        )
        .environment(\.colorScheme, systemSchemeOverride)

        let smallCard = QuotaSmallWidgetCanvasView(
            snapshot: renderSnapshot,
            category: targetCategory,
            now: renderSnapshot.fetchedAt,
            isDemo: showDemo,
            systemColorSchemeOverride: systemSchemeOverride
        )
        .frame(width: smallSize.width, height: smallSize.height)
        .background(
            QuotaWidgetThemeBackground(
                mode: renderSnapshot.backgroundMode,
                customColor: renderSnapshot.resolvedThemeColor,
                systemColorScheme: systemSchemeOverride
            )
        )
        .containerShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(
                    isLightCard ? Color.white.opacity(0.88) : Color.white.opacity(0.14),
                    lineWidth: 0.75
                )
        )
        .shadow(
            color: Color(red: 0.08, green: 0.14, blue: 0.28).opacity(isLightCard ? 0.09 : 0.34),
            radius: 22,
            x: 0,
            y: 12
        )
        .shadow(
            color: Color(red: 0.08, green: 0.14, blue: 0.28).opacity(isLightCard ? 0.06 : 0.20),
            radius: 5,
            x: 0,
            y: 2
        )
        .environment(\.colorScheme, systemSchemeOverride)

        let heroStage = HStack(spacing: 22) {
            mediumCard
            smallCard
        }
        .padding(.horizontal, 44)
        .padding(.vertical, 34)
        .background(
            ZStack {
                LinearGradient(
                    colors: isLightCard
                        ? [
                            Color(red: 0.93, green: 0.95, blue: 0.985),
                            Color(red: 0.90, green: 0.93, blue: 0.975),
                            Color(red: 0.945, green: 0.925, blue: 0.965)
                        ]
                        : [
                            Color(red: 0.18, green: 0.24, blue: 0.34),
                            Color(red: 0.26, green: 0.20, blue: 0.32),
                            Color(red: 0.12, green: 0.16, blue: 0.24)
                        ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                if isLightCard {
                    RadialGradient(
                        colors: [Color(red: 1.0, green: 0.78, blue: 0.68).opacity(0.16), .clear],
                        center: .topLeading,
                        startRadius: 0,
                        endRadius: 340
                    )
                    RadialGradient(
                        colors: [Color(red: 0.52, green: 0.78, blue: 1.0).opacity(0.16), .clear],
                        center: .bottomTrailing,
                        startRadius: 0,
                        endRadius: 360
                    )
                }
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(Color.black.opacity(0.06), lineWidth: 0.75)
        )

        let status = renderViewToPNG(heroStage, to: heroBannerPath)
        if status != 0 { return status }
    }

    return 0
}

let code = await runSnapshotCLI()
if code != 0 {
    exit(code)
}
