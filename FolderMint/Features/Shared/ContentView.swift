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
        @Bindable var state = appState

        return VStack(spacing: 0) {
            List {
                Section("Library") {
                    ForEach(SidebarSection.librarySections) { section in
                        sidebarNavRow(section)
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

            Divider()

            VStack(spacing: 4) {
                sidebarBottomRow(.settings)
                sidebarBottomRow(.about)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
        }
        .onChange(of: state.selectedSection) { _, newValue in
            appState.closeInlineRoute()
            if newValue == .myFolders {
                appState.refreshFolderStatuses()
            }
            if newValue != .iconPacks {
                appState.selectedPackID = nil
            }
        }
    }

    private func sidebarNavRow(_ section: SidebarSection) -> some View {
        let isActive = appState.activeInlineRoute == nil && appState.selectedSection == section
        return Button {
            appState.selectedSection = section
            appState.closeInlineRoute()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: section.symbolName)
                    .font(.system(size: 14, weight: isActive ? .semibold : .regular))
                    .foregroundStyle(isActive ? .white : Color.accentColor)
                    .frame(width: 20)
                Text(section.title)
                    .font(.callout.weight(isActive ? .semibold : .regular))
                    .foregroundStyle(isActive ? .white : .primary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                if section == .myFolders && !appState.folderItems.isEmpty {
                    sidebarBadge(appState.folderItems.count, active: isActive)
                } else if section == .customIcons && !appState.customIcons.isEmpty {
                    sidebarBadge(appState.customIcons.count, active: isActive)
                } else if section == .favorites && !appState.favoriteIcons.isEmpty {
                    sidebarBadge(appState.favoriteIcons.count, active: isActive)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isActive ? Color.accentColor : Color.clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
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
                    .foregroundStyle(isActive ? .white : .secondary)
                    .frame(width: 20)
                Text(section.title)
                    .font(.callout.weight(isActive ? .semibold : .regular))
                    .foregroundStyle(isActive ? .white : .primary)
                Spacer()
                if section == .about {
                    Text("v\(AppConfig.versionString)")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(isActive ? Color.white.opacity(0.85) : Color.secondary)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isActive ? Color.accentColor : Color.clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func sidebarBadge(_ count: Int, active: Bool = false) -> some View {
        Text("\(count)")
            .font(.caption2.monospacedDigit())
            .foregroundStyle(active ? .white : .secondary)
            .padding(.horizontal, 6)
            .padding(.vertical, 1)
            .background(Capsule().fill(active ? Color.white.opacity(0.24) : Color.primary.opacity(0.08)))
    }

    private func sidebarActionRow(id: String, title: String, symbol: String, tint: Color, action: @escaping () -> Void) -> some View {
        let isActive = appState.activeInlineRoute?.sidebarActionID == id
        return Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.system(size: 14, weight: isActive ? .semibold : .regular))
                    .foregroundStyle(isActive ? .white : tint)
                    .frame(width: 20)
                Text(title)
                    .font(.callout.weight(isActive ? .semibold : .regular))
                    .foregroundStyle(isActive ? .white : .primary)
                    .lineLimit(1)
                Spacer(minLength: 4)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isActive ? tint : Color.clear)
            )
            .contentShape(Rectangle())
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
        .background(.regularMaterial, in: Capsule(style: .continuous))
        .overlay(Capsule().strokeBorder(Color.primary.opacity(0.12), lineWidth: 1))
        .shadow(color: .black.opacity(0.14), radius: 14, y: 6)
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
            .background(.ultraThickMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(Color.accentColor, style: StrokeStyle(lineWidth: 2, dash: [8, 6]))
            )
        }
        .allowsHitTesting(false)
    }
}
