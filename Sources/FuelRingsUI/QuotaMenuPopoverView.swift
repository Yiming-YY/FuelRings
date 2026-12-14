import FuelRingsCore
import SwiftUI

public struct QuotaMenuPopoverView: View {
    public static let preferredSize = CGSize(width: 365, height: 540)
    private static let pageWidth: CGFloat = 365
    private static let pageHeight: CGFloat = 436

    @Bindable public var model: QuotaPopoverModel
    public let actions: PopoverActions
    public var usesStaticSnapshotLayout: Bool

    public init(
        model: QuotaPopoverModel,
        actions: PopoverActions,
        usesStaticSnapshotLayout: Bool = false
    ) {
        self.model = model
        self.actions = actions
        self.usesStaticSnapshotLayout = usesStaticSnapshotLayout
    }

    private var lang: ResolvedLanguage {
        model.settings.language.resolved()
    }

    public var body: some View {
        let currentLang = lang

        VStack(spacing: 10) {
            topSegmentedBar(language: currentLang)
                .padding(.horizontal, 16)

            // Fixed-viewport horizontal 3-page track: top bar & footer remain anchored
            HStack(alignment: .top, spacing: 0) {
                verticalPageContainer {
                    overviewContent(language: currentLang)
                        .padding(.horizontal, 16)
                        .padding(.top, 4)
                        .padding(.bottom, 8)
                }
                .frame(width: Self.pageWidth, height: Self.pageHeight, alignment: .top)
                .clipped()
                .allowsHitTesting(model.selectedTab == .overview)

                // Zero-scroll appearance tab so circular hue ring & sliders never conflict with trackpad scrolling
                paletteContent(language: currentLang)
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                    .frame(width: Self.pageWidth, height: Self.pageHeight, alignment: .top)
                    .allowsHitTesting(model.selectedTab == .palette)

                verticalPageContainer {
                    settingsContent(language: currentLang)
                        .padding(.horizontal, 16)
                        .padding(.top, 4)
                        .padding(.bottom, 8)
                }
                .frame(width: Self.pageWidth, height: Self.pageHeight, alignment: .top)
                .clipped()
                .allowsHitTesting(model.selectedTab == .settings)
            }
            .offset(x: -CGFloat(model.selectedTab.index) * Self.pageWidth)
            .animation(.spring(response: 0.30, dampingFraction: 0.88), value: model.selectedTab)
            .frame(width: Self.pageWidth, height: Self.pageHeight, alignment: .leading)
            .clipped()

            footerBar(language: currentLang)
                .padding(.horizontal, 16)
        }
        .padding(.top, 14)
        .padding(.bottom, 12)
        .frame(width: Self.preferredSize.width, height: Self.preferredSize.height, alignment: .top)
        .environment(\.colorScheme, .dark)
    }

    private func verticalPageContainer<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        Group {
            if usesStaticSnapshotLayout {
                VStack(spacing: 0) {
                    content()
                    Spacer(minLength: 0)
                }
            } else {
                ScrollView(.vertical, showsIndicators: true) {
                    content()
                        .padding(.bottom, 10)
                }
            }
        }
        .mask(alignment: .bottom) {
            VStack(spacing: 0) {
                Rectangle()
                LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                    .frame(height: 10)
            }
        }
    }

    private func topSegmentedBar(language: ResolvedLanguage) -> some View {
        let tabs = PopoverTab.allCases

        return HStack(spacing: 10) {
            ZStack(alignment: .leading) {
                GeometryReader { geo in
                    let pillWidth = geo.size.width / CGFloat(max(tabs.count, 1))
                    Capsule(style: .continuous)
                        .fill(Color.white.opacity(0.18))
                        .frame(width: pillWidth, height: geo.size.height)
                        .offset(x: CGFloat(model.selectedTab.index) * pillWidth)
                        .animation(.spring(response: 0.30, dampingFraction: 0.88), value: model.selectedTab)
                }

                HStack(spacing: 0) {
                    ForEach(tabs, id: \.self) { tab in
                        let isSelected = (model.selectedTab == tab)
                        Button {
                            guard model.selectedTab != tab else { return }
                            model.selectedTab = tab
                        } label: {
                            Text(tab.title(for: language))
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(isSelected ? Color.white : Color.white.opacity(0.62))
                                .animation(.easeInOut(duration: 0.16), value: isSelected)
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .frame(height: 30)
            .padding(3)
            .background(Color.white.opacity(0.08), in: Capsule(style: .continuous))
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.75)
            )

            Button {
                actions.onRefresh()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(model.isRefreshing ? 0.45 : 0.88))
                    .frame(width: 30, height: 30)
                    .background(Color.white.opacity(0.09), in: Circle())
                    .overlay(Circle().strokeBorder(Color.white.opacity(0.12), lineWidth: 0.75))
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .disabled(model.isRefreshing)
            .help(L10n.string(.refreshTooltip, language: language))
        }
        .frame(height: 36)
    }

    var activeEnabledCategories: [RingCategory] {
        let filtered = RingCategory.allCases.filter { model.settings.enabledCategories.contains($0) }
        return filtered.isEmpty ? RingCategory.allCases : filtered
    }

    @ViewBuilder
    func categoryGlyph(_ category: RingCategory, size: CGFloat, color: Color) -> some View {
        switch category {
        case .claude:
            ClaudeSparkShape()
                .fill(color)
                .frame(width: size, height: size)
        case .gemini:
            GeminiSparkleShape()
                .fill(color)
                .frame(width: size, height: size)
        case .codex:
            CodexGlyphView(size: size, color: color)
        }
    }

    private func footerBar(language: ResolvedLanguage) -> some View {
        HStack {
            Text(footerStatusText(language: language))
                .font(.system(size: 10.5))
                .monospacedDigit()
                .foregroundStyle(Color.white.opacity(0.68))

            Spacer()

            Button {
                actions.onQuit()
            } label: {
                Text(L10n.string(.quit, language: language))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.62))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 4)
        .padding(.top, 2)
    }

    private static let footerTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter
    }()

    private func footerStatusText(language: ResolvedLanguage) -> String {
        if model.isRefreshing {
            return L10n.string(.refreshing, language: language)
        }
        if model.snapshot.isDemo { return "DEMO" }
        guard let date = model.snapshot.lastSuccessfulSync else { return L10n.string(.waitSync, language: language) }
        return "\(L10n.string(.lastSync, language: language)) \(Self.footerTimeFormatter.string(from: date))"
    }
}
