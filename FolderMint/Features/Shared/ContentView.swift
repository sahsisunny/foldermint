import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @Environment(AppState.self) private var appState
    @State private var isDropTargeted = false

    var body: some View {
        @Bindable var state = appState

        NavigationSplitView {
            sidebar
                .navigationSplitViewColumnWidth(min: 224, ideal: 242, max: 280)
        } detail: {
            ZStack(alignment: .bottom) {
                detailContent
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                if let toast = appState.toastMessage {
                    toastBanner(toast)
                        .padding(.bottom, 20)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .background(.background)
            .overlay {
                if isDropTargeted {
                    dropOverlay
                }
            }
            .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
                FileDropHelper.extractFileURLs(from: providers) { urls in
                    Task { @MainActor in
                        appState.handleDroppedURLsOnBrowse(urls)
                    }
                }
                return true
            }
        }
        .sheet(isPresented: $state.showOnboarding) {
            OnboardingView()
                .environment(appState)
                .interactiveDismissDisabled()
        }
        .alert(appState.alertTitle ?? "Notice", isPresented: $state.showErrorAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(appState.alertMessage ?? "")
        }
    }

    private var sidebar: some View {
        List {
            Section("Library") {
                ForEach(SidebarSection.librarySections, id: \.self) { section in
                    sidebarLibraryRow(section)
                }
            }

            Section("Quick Actions") {
                sidebarActionRow(id: "chooseFolders", title: "Choose Folders", symbol: "folder.badge.plus", tint: .blue) {
                    appState.openChooseFoldersPage()
                }

                sidebarActionRow(id: "aiGenerate", title: "AI Generate", symbol: "apple.intelligence", tint: .purple) {
                    appState.presentAIGenerator()
                }

                sidebarActionRow(id: "createCustom", title: "Create Custom", symbol: "wand.and.stars", tint: .indigo) {
                    appState.presentCustomCreator(kind: .symbol)
                }
            }
        }
        .listStyle(.sidebar)
        .studioSoftScrollEdgeEffect(for: .bottom)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 2) {
                sidebarBottomRow(.settings)
                sidebarBottomRow(.about)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
        }
        .onChange(of: appState.selectedSection) { _, newValue in
            appState.closeInlineRoute()
            if newValue == .myFolders {
                appState.refreshFolderStatuses()
            }
            if newValue != .iconPacks {
                appState.selectedPackID = nil
            }
        }
    }

    private func sidebarLibraryRow(_ section: SidebarSection) -> some View {
        let isActive = appState.activeInlineRoute == nil && appState.selectedSection == section
        let count = sidebarBadgeCount(for: section)
        return Button {
            appState.selectedSection = section
            appState.closeInlineRoute()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: section.symbolName)
                    .font(.system(size: 14, weight: isActive ? .semibold : .regular))
                    .foregroundStyle(Color.accentColor)
                    .frame(width: 20)
                Text(section.title)
                    .font(.callout.weight(isActive ? .semibold : .regular))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                if count > 0 {
                    Text("\(count)")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(isActive ? Color.accentColor : .secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1)
                        .background(
                            Capsule(style: .continuous)
                                .fill(isActive ? Color.accentColor.opacity(0.18) : Color.primary.opacity(0.08))
                        )
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                Capsule(style: .continuous)
                    .fill(isActive ? Color.accentColor.opacity(0.14) : Color.clear)
            )
            .contentShape(Capsule(style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func sidebarBadgeCount(for section: SidebarSection) -> Int {
        switch section {
        case .myFolders:
            return appState.folderItems.count
        case .customIcons:
            return appState.customIcons.count
        case .favorites:
            return appState.favoriteIcons.count
        default:
            return 0
        }
    }

    private func sidebarBottomRow(_ section: SidebarSection) -> some View {
        let isActive = appState.activeInlineRoute == nil && appState.selectedSection == section
        return Button {
            appState.selectedSection = section
            appState.closeInlineRoute()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: section.symbolName)
                    .font(.system(size: 14, weight: isActive ? .semibold : .regular))
                    .foregroundStyle(isActive ? Color.accentColor : .secondary)
                    .frame(width: 20)
                Text(section.title)
                    .font(.callout.weight(isActive ? .semibold : .regular))
                    .foregroundStyle(.primary)
                Spacer()
                if section == .about {
                    Text("v\(AppConfig.versionString)")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                Capsule(style: .continuous)
                    .fill(isActive ? Color.accentColor.opacity(0.14) : Color.clear)
            )
            .contentShape(Capsule(style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func sidebarActionRow(id: String, title: String, symbol: String, tint: Color, action: @escaping () -> Void) -> some View {
        let isActive = appState.activeInlineRoute?.sidebarActionID == id
        return Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.system(size: 14, weight: isActive ? .semibold : .regular))
                    .foregroundStyle(tint)
                    .frame(width: 20)
                Text(title)
                    .font(.callout.weight(isActive ? .semibold : .regular))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Spacer(minLength: 4)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                Capsule(style: .continuous)
                    .fill(isActive ? tint.opacity(0.16) : Color.clear)
            )
            .contentShape(Capsule(style: .continuous))
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var detailContent: some View {
        if let route = appState.activeInlineRoute {
            switch route {
            case .previewApply(let icon, let folders):
                ApplyPreviewSheet(
                    initialIcon: icon,
                    initialFolders: folders,
                    isEmbedded: true,
                    onClose: { appState.closeInlineRoute() }
                )
                .id(route.id)
            case .customCreator(let payload):
                CustomIconCreatorSheet(
                    initialKind: payload.initialKind,
                    sourceURL: payload.sourceURL,
                    existingIcon: payload.existingIcon,
                    suggestedName: payload.suggestedName,
                    subtypeOverride: payload.subtypeOverride,
                    isEmbedded: true,
                    onClose: { appState.closeInlineRoute() }
                )
                .id(route.id)
            case .aiGenerator:
                AppleIntelligenceGeneratorSheet(
                    isEmbedded: true,
                    onClose: { appState.closeInlineRoute() }
                )
                .id(route.id)
            }
        } else {
            switch appState.selectedSection {
            case .browse:
                BrowseView()
            case .myFolders:
                MyFoldersView()
            case .iconPacks:
                IconPacksView()
            case .customIcons:
                CustomIconsView()
            case .favorites:
                FavoritesView()
            case .recentlyUsed:
                RecentlyUsedView()
            case .settings:
                SettingsView()
            case .about:
                AboutView()
            }
        }
    }

    private func toastBanner(_ text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
            Text(text)
                .font(.callout.weight(.medium))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .studioGlassSurface(in: Capsule(style: .continuous))
    }

    private var dropOverlay: some View {
        ZStack {
            Color.accentColor.opacity(0.10)
                .ignoresSafeArea()
            VStack(spacing: 12) {
                Image(systemName: "folder.badge.plus")
                    .font(.system(size: 46, weight: .light))
                    .foregroundStyle(Color.accentColor)
                Text("Drop a folder to customise, or an image to import")
                    .font(.title3.weight(.semibold))
                Text("PNG, JPEG, and HEIC images supported")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            .padding(34)
            .studioGlassSurface(in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(Color.accentColor, style: StrokeStyle(lineWidth: 2, dash: [8, 6]))
            )
        }
        .allowsHitTesting(false)
    }
}
