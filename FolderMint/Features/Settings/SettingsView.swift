import AppKit
import SwiftUI

struct SettingsView: View {
    @Environment(AppState.self) private var appState
    @State private var showClearHistoryConfirm = false
    @State private var backupsSizeBytes: Int64?
    @State private var totalStorageBytes: Int64?

    private var storageDisplayPath: String {
        appState.repository.storagePaths.rootURL.path
            .replacingOccurrences(of: FileManager.default.homeDirectoryForCurrentUser.path, with: "~")
    }

    var body: some View {
        @Bindable var appearance = appState.appearanceManager

        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                headerSection

                appearanceCard(selection: $appearance.appearance)
                storageAndHistoryCard
                helpAndAboutCard
            }
            .padding(24)
            .frame(maxWidth: 760, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .studioSoftScrollEdgeEffect(for: [.top, .bottom])
        .navigationTitle("Settings")
        .task(id: appState.folderItems.count) {
            await refreshStorageSizes()
        }
        .confirmationDialog(
            "Clear history and delete all icon backups?",
            isPresented: $showClearHistoryConfirm,
            titleVisibility: .visible
        ) {
            Button("Restore All First") {
                let results = appState.restoreAll()
                let failed = results.filter { !$0.succeeded }
                if failed.isEmpty {
                    appState.clearHistory()
                } else {
                    appState.presentError(
                        title: "Some Folders Couldn’t Be Restored",
                        message: "\(failed.count) \(failed.count == 1 ? "folder" : "folders") failed to restore, so history was kept. Review them in My Folders before clearing."
                    )
                    appState.selectedSection = .myFolders
                }
            }
            Button("Clear History Without Restoring", role: .destructive) {
                appState.clearHistory()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Clearing history permanently deletes backed-up custom icons, so you won’t be able to restore folders back to their earlier icons. You can restore all tracked folders first.")
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Settings")
                .font(.title2.weight(.semibold))
            Text("Customise appearance and local backups.")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .padding(.bottom, 2)
    }

    // MARK: - Appearance

    private func appearanceCard(selection: Binding<AppAppearance>) -> some View {
        StudioSectionCard(
            title: "Appearance",
            trailingText: "Applies immediately"
        ) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    ForEach(AppAppearance.allCases) { option in
                        ThemePreviewCard(
                            option: option,
                            isSelected: selection.wrappedValue == option
                        ) {
                            withAnimation(.snappy(duration: 0.2)) {
                                selection.wrappedValue = option
                            }
                        }
                    }
                }

                Text("Choose how FolderMint looks. System automatically follows your macOS appearance.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - Storage & History

    private var storageAndHistoryCard: some View {
        StudioSectionCard(title: "Storage & History") {
            VStack(alignment: .leading, spacing: 0) {
                SettingsRow(
                    icon: "internaldrive.fill",
                    tint: .teal,
                    title: "Local Data Folder",
                    subtitle: localStorageSubtitle,
                    subtitleTruncation: .middle
                ) {
                    Button {
                        NSWorkspace.shared.activateFileViewerSelecting([appState.repository.storagePaths.rootURL])
                    } label: {
                        Label("Reveal", systemImage: "folder")
                    }
                    .studioGlassButton()
                }

                Divider()
                    .padding(.vertical, 8)

                SettingsRow(
                    icon: "clock.arrow.circlepath",
                    tint: .red,
                    title: "Folder History & Backups",
                    subtitle: historySubtitle
                ) {
                    StudioGlassContainer(spacing: 8) {
                        HStack(spacing: 8) {
                            if !appState.folderItems.isEmpty {
                                Button("View") {
                                    appState.selectedSection = .myFolders
                                }
                                .studioGlassButton()
                            }

                            Button("Clear History…", role: .destructive) {
                                showClearHistoryConfirm = true
                            }
                            .studioGlassButton()
                            .disabled(appState.folderItems.isEmpty)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Help & About

    private var helpAndAboutCard: some View {
        StudioSectionCard(title: "Help & About") {
            VStack(alignment: .leading, spacing: 0) {
                SettingsRow(
                    icon: "hand.wave.fill",
                    tint: .purple,
                    title: "Welcome Guide",
                    subtitle: "Revisit the quick overview of how FolderMint works."
                ) {
                    Button("Show Again") {
                        appState.showOnboarding = true
                    }
                    .studioGlassButton()
                }

                Divider()
                    .padding(.vertical, 8)

                SettingsRow(
                    icon: "questionmark.circle.fill",
                    tint: .teal,
                    title: "Support & Help",
                    subtitle: "Troubleshooting, FAQs, and release notes on \(AppConfig.websiteDisplayLabel)."
                ) {
                    StudioGlassContainer(spacing: 8) {
                        HStack(spacing: 8) {
                            Link("Release Notes", destination: AppConfig.changelogURL)
                                .studioGlassButton()
                            Link("Support", destination: AppConfig.supportURL)
                                .studioGlassButton()
                        }
                    }
                }

                Divider()
                    .padding(.vertical, 8)

                SettingsRow(
                    icon: "info.circle.fill",
                    tint: .secondary,
                    title: AppConfig.appName,
                    subtitle: AppConfig.tagline
                ) {
                    StudioGlassContainer(spacing: 8) {
                        HStack(spacing: 8) {
                            Link("Website", destination: AppConfig.websiteURL)
                                .studioGlassButton()
                            Button("Open About") {
                                appState.selectedSection = .about
                            }
                            .studioGlassButton()
                        }
                    }
                }

                Divider()
                    .padding(.vertical, 8)

                SettingsRow(
                    icon: "person.crop.circle.fill",
                    tint: .indigo,
                    title: "Developer",
                    subtitle: "\(AppConfig.developerName) · \(AppConfig.developerWebsiteDisplayLabel)"
                ) {
                    StudioGlassContainer(spacing: 8) {
                        HStack(spacing: 8) {
                            Link(AppConfig.developerWebsiteDisplayLabel, destination: AppConfig.developerWebsiteURL)
                                .studioGlassButton()
                            Link("GitHub", destination: AppConfig.developerGitHubURL)
                                .studioGlassButton()
                            Link("X", destination: AppConfig.developerTwitterURL)
                                .studioGlassButton()
                        }
                    }
                }
            }
        }
    }

    // MARK: - Helpers

    private var localStorageSubtitle: String {
        if let totalStorageBytes, totalStorageBytes > 0 {
            let formatted = ByteCountFormatter.string(fromByteCount: totalStorageBytes, countStyle: .file)
            return "\(storageDisplayPath) · \(formatted)"
        }
        return storageDisplayPath
    }

    private var historySubtitle: String {
        let count = appState.folderItems.count
        if count == 0 {
            return "No tracked folders or icon backups stored yet."
        }
        let label = count == 1 ? "1 tracked folder" : "\(count) tracked folders"
        if let backupsSizeBytes, backupsSizeBytes > 0 {
            let formatted = ByteCountFormatter.string(fromByteCount: backupsSizeBytes, countStyle: .file)
            return "\(label) · \(formatted) in backups."
        }
        return "\(label) with local restore support."
    }

    private func refreshStorageSizes() async {
        let rootURL = appState.repository.storagePaths.rootURL
        let backupsURL = appState.repository.storagePaths.backupsURL
        let (total, backups) = await Task.detached(priority: .utility) {
            (Self.directorySize(at: rootURL), Self.directorySize(at: backupsURL))
        }.value
        totalStorageBytes = total
        backupsSizeBytes = backups
    }

    nonisolated private static func directorySize(at url: URL) -> Int64 {
        let fm = FileManager.default
        guard let enumerator = fm.enumerator(
            at: url,
            includingPropertiesForKeys: [.isRegularFileKey, .fileSizeKey],
            options: [.skipsHiddenFiles]
        ) else {
            return 0
        }
        var total: Int64 = 0
        for case let fileURL as URL in enumerator {
            guard let values = try? fileURL.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey]),
                  values.isRegularFile == true,
                  let size = values.fileSize else {
                continue
            }
            total += Int64(size)
        }
        return total
    }
}

// MARK: - Supporting Views

private struct SettingsRow<Trailing: View>: View {
    let icon: String
    let tint: Color
    let title: String
    let subtitle: String
    var subtitleTruncation: Text.TruncationMode? = nil
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 32, height: 32)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(tint.opacity(0.14))
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.callout.weight(.medium))
                if let subtitleTruncation {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(subtitleTruncation)
                } else {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Spacer(minLength: 16)

            trailing()
        }
        .padding(.vertical, 2)
    }
}

private struct ThemePreviewCard: View {
    let option: AppAppearance
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovered = false

    private var subtitle: String {
        switch option {
        case .system: return "Match macOS"
        case .light: return "Always bright"
        case .dark: return "Always dark"
        }
    }

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                previewWindow
                    .frame(height: 58)
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.12), lineWidth: 1)
                    )

                HStack(spacing: 6) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(option.title)
                            .font(.callout.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text(subtitle)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }

                    Spacer(minLength: 4)

                    ZStack {
                        Circle()
                            .strokeBorder(
                                isSelected ? Color.accentColor : Color.primary.opacity(0.22),
                                lineWidth: 1.5
                            )
                            .frame(width: 18, height: 18)

                        if isSelected {
                            Circle()
                                .fill(Color.accentColor)
                                .frame(width: 18, height: 18)
                            Image(systemName: "checkmark")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(.white)
                        }
                    }
                }
            }
            .padding(9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(isSelected ? Color.accentColor.opacity(0.08) : Color.primary.opacity(isHovered ? 0.04 : 0.02))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(
                        isSelected
                            ? Color.accentColor
                            : (isHovered ? Color.primary.opacity(0.20) : Color.primary.opacity(0.09)),
                        lineWidth: isSelected ? 2 : 1
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(option.title) theme, \(subtitle)")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : [.isButton])
    }

    @ViewBuilder
    private var previewWindow: some View {
        switch option {
        case .light:
            MiniWindowMock(isDark: false)
        case .dark:
            MiniWindowMock(isDark: true)
        case .system:
            ZStack {
                MiniWindowMock(isDark: false)
                MiniWindowMock(isDark: true)
                    .mask(
                        GeometryReader { geo in
                            Path { path in
                                path.move(to: CGPoint(x: geo.size.width, y: 0))
                                path.addLine(to: CGPoint(x: geo.size.width, y: geo.size.height))
                                path.addLine(to: CGPoint(x: 0, y: geo.size.height))
                                path.closeSubpath()
                            }
                        }
                    )
            }
        }
    }
}

private struct MiniWindowMock: View {
    let isDark: Bool

    var body: some View {
        let chromeBg = isDark ? Color(white: 0.21) : Color(white: 0.90)
        let sidebarBg = isDark ? Color(white: 0.16) : Color(white: 0.94)
        let canvasBg = isDark ? Color(white: 0.11) : Color(white: 0.99)
        let barColor = isDark ? Color(white: 0.34) : Color(white: 0.80)
        let cardBg = isDark ? Color(white: 0.18) : Color(white: 0.94)

        VStack(spacing: 0) {
            HStack(spacing: 3.5) {
                Circle().fill(Color(red: 1.0, green: 0.37, blue: 0.34)).frame(width: 5, height: 5)
                Circle().fill(Color(red: 1.0, green: 0.74, blue: 0.18)).frame(width: 5, height: 5)
                Circle().fill(Color(red: 0.16, green: 0.78, blue: 0.25)).frame(width: 5, height: 5)
                Spacer()
            }
            .padding(.horizontal, 7)
            .frame(height: 13)
            .background(chromeBg)

            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 4) {
                    Capsule().fill(Color.accentColor.opacity(0.85)).frame(width: 24, height: 4)
                    Capsule().fill(barColor).frame(width: 20, height: 3.5)
                    Capsule().fill(barColor.opacity(0.75)).frame(width: 17, height: 3.5)
                    Spacer()
                }
                .padding(.horizontal, 6)
                .padding(.top, 6)
                .frame(width: 38)
                .frame(maxHeight: .infinity)
                .background(sidebarBg)

                Rectangle()
                    .fill(isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.07))
                    .frame(width: 1)

                VStack(alignment: .leading, spacing: 5) {
                    Capsule().fill(barColor).frame(width: 48, height: 4.5)
                    HStack(spacing: 5) {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(cardBg)
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(cardBg)
                    }
                    .frame(height: 20)
                    Spacer()
                }
                .padding(6)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(canvasBg)
            }
        }
    }
}
