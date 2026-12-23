import AppKit
import SwiftUI

#if canImport(ImagePlayground)
import ImagePlayground
#endif

struct AboutView: View {
    @Environment(AppState.self) private var appState
    @State private var copiedSystemInfo = false

    private var bundledIconCount: Int {
        appState.icons.filter { !$0.isImported }.count
    }

    private var architecture: String {
        #if arch(arm64)
        return "Apple Silicon (arm64)"
        #elseif arch(x86_64)
        return "Intel (x86_64)"
        #else
        return "Unknown"
        #endif
    }

    private var appleIntelligenceStatus: String {
        if #available(macOS 26.0, *) {
            #if canImport(ImagePlayground)
            return ImagePlaygroundViewController.isAvailable ? "Available on this Mac" : "Disabled or downloading"
            #else
            return "Framework unavailable"
            #endif
        }
        return "Requires macOS 26+"
    }

    private var storageDisplayPath: String {
        appState.repository.storagePaths.rootURL.path
            .replacingOccurrences(of: FileManager.default.homeDirectoryForCurrentUser.path, with: "~")
    }

    private var macOSVersionText: String {
        let v = ProcessInfo.processInfo.operatingSystemVersion
        return "macOS \(v.majorVersion).\(v.minorVersion).\(v.patchVersion)"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                heroCard
                statsRow
                highlightsCard
                systemDetailsCard
                privacyAndCreditsCard
            }
            .padding(28)
            .frame(maxWidth: 820)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("About")
    }

    private var heroCard: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.accentColor.opacity(0.22), Color.clear],
                            center: .center,
                            startRadius: 18,
                            endRadius: 96
                        )
                    )
                    .frame(width: 170, height: 170)

                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 112, height: 112)
                    .shadow(color: .black.opacity(0.22), radius: 18, y: 8)
            }

            VStack(spacing: 6) {
                Text(AppConfig.appName)
                    .font(.largeTitle.weight(.bold))
                Text(AppConfig.tagline)
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 8) {
                PillBadge(text: "Version \(AppConfig.versionString) (\(AppConfig.buildString))", symbol: "tag.fill", tint: .accentColor)
                PillBadge(text: "Native Swift · macOS 14+", symbol: "swift", tint: .orange)
            }

            HStack(spacing: 10) {
                Button {
                    appState.selectedSection = .settings
                    Task { await appState.updateManager.checkForUpdates() }
                } label: {
                    Label("Check for Updates", systemImage: "arrow.triangle.2.circlepath")
                }
                .buttonStyle(.borderedProminent)

                Button {
                    appState.showOnboarding = true
                } label: {
                    Label("Welcome Guide", systemImage: "hand.wave")
                }
                .buttonStyle(.bordered)
            }
            .padding(.top, 4)
        }
        .padding(.vertical, 28)
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color.accentColor.opacity(0.09), Color.primary.opacity(0.02)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(Color.accentColor.opacity(0.18), lineWidth: 1)
        )
    }

    private var statsRow: some View {
        HStack(spacing: 12) {
            statTile(value: "\(appState.packs.count)", label: "Icon Packs", symbol: "shippingbox.fill", tint: .indigo)
            statTile(value: "\(bundledIconCount)", label: "Built-in Icons", symbol: "square.grid.2x2.fill", tint: .blue)
            statTile(value: "\(appState.customIcons.count)", label: "Custom Icons", symbol: "wand.and.stars", tint: .purple)
            statTile(value: "\(appState.folderItems.count)", label: "Tracked Folders", symbol: "folder.fill", tint: .green)
        }
    }

    private func statTile(value: String, label: String, symbol: String, tint: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(tint)
            Text(value)
                .font(.title2.weight(.bold).monospacedDigit())
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity)
        .studioCard(cornerRadius: 14)
    }

    private var highlightsCard: some View {
        StudioSectionCard(title: "What’s inside FolderMint") {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                featureItem(
                    icon: "checkmark.shield.fill",
                    tint: .green,
                    title: "Safe Backup & Restore",
                    detail: "Existing custom icons are backed up automatically so you can restore anytime."
                )
                featureItem(
                    icon: "wand.and.stars",
                    tint: .indigo,
                    title: "Custom Icon Studio",
                    detail: "Build Symbol, Emoji, Monogram, Color/Texture, and framed Image icons."
                )
                featureItem(
                    icon: "apple.intelligence",
                    tint: .purple,
                    title: "On-Device AI (macOS 26+)",
                    detail: "Generate prompt-based folder icons locally using Apple Image Playground."
                )
                featureItem(
                    icon: "folder.badge.gearshape",
                    tint: .blue,
                    title: "Smart Folder Tracking",
                    detail: "Security bookmarks locate moved or renamed folders automatically."
                )
                featureItem(
                    icon: "lock.fill",
                    tint: .teal,
                    title: "Private & Local-First",
                    detail: "No accounts, no cloud sync, and no folder names or files leave your Mac."
                )
                featureItem(
                    icon: "bolt.fill",
                    tint: .orange,
                    title: "Bulk Apply & Native Speed",
                    detail: "Apply icons to many folders in the background with per-folder results."
                )
            }
        }
    }

    private func featureItem(icon: String, tint: Color, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 30, height: 30)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(tint.opacity(0.14)))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.callout.weight(.semibold))
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var systemDetailsCard: some View {
        StudioSectionCard(
            title: "System & Storage Details",
            trailingActionTitle: copiedSystemInfo ? "Copied!" : "Copy Info",
            onTrailingAction: { copySystemInfo() }
        ) {
            VStack(spacing: 0) {
                detailRow("App Version", value: "\(AppConfig.versionString) (build \(AppConfig.buildString))")
                Divider().padding(.vertical, 6)
                detailRow("Bundle Identifier", value: Bundle.main.bundleIdentifier ?? "com.foldermint.app", monospaced: true)
                Divider().padding(.vertical, 6)
                detailRow("Operating System", value: macOSVersionText)
                Divider().padding(.vertical, 6)
                detailRow("Architecture", value: architecture)
                Divider().padding(.vertical, 6)
                detailRow("Minimum Supported", value: "macOS 14.0 (Sonoma) or later")
                Divider().padding(.vertical, 6)
                detailRow("Apple Intelligence", value: appleIntelligenceStatus)
                Divider().padding(.vertical, 6)
                HStack {
                    Text("Local Data Folder")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(storageDisplayPath)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Button("Reveal") {
                        NSWorkspace.shared.activateFileViewerSelecting([appState.repository.storagePaths.rootURL])
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                }
            }
        }
    }

    private func detailRow(_ label: String, value: String, monospaced: Bool = false) -> some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(monospaced ? .system(.caption, design: .monospaced) : .caption.weight(.medium))
                .foregroundStyle(.primary)
        }
    }

    private var privacyAndCreditsCard: some View {
        StudioSectionCard(title: "Privacy & Credits") {
            VStack(alignment: .leading, spacing: 10) {
                Text(AppConfig.privacySummary)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Divider()

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Created by Sunny · © 2026 \(AppConfig.appName)")
                            .font(.callout.weight(.medium))
                        Text("Built with Swift, SwiftUI, AppKit, SwiftData, Core Graphics, and ImagePlayground.")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Link(destination: AppConfig.websiteURL) {
                        Label(AppConfig.websiteDisplayLabel, systemImage: "globe")
                            .font(.caption.weight(.medium))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }

                HStack(spacing: 14) {
                    Link("Download", destination: AppConfig.downloadPageURL)
                    Link("Changelog", destination: AppConfig.changelogURL)
                    Link("Support", destination: AppConfig.supportURL)
                    Link("Privacy Policy", destination: AppConfig.privacyPolicyURL)
                    Link("Terms of Use", destination: AppConfig.termsURL)
                    Spacer()
                }
                .font(.caption)
            }
        }
    }

    private func copySystemInfo() {
        let info = """
        \(AppConfig.appName) \(AppConfig.versionString) (build \(AppConfig.buildString))
        Bundle ID: \(Bundle.main.bundleIdentifier ?? "com.foldermint.app")
        OS: \(macOSVersionText)
        Architecture: \(architecture)
        Apple Intelligence: \(appleIntelligenceStatus)
        Packs: \(appState.packs.count) | Built-in Icons: \(bundledIconCount) | Custom Icons: \(appState.customIcons.count) | Tracked Folders: \(appState.folderItems.count)
        """
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(info, forType: .string)
        copiedSystemInfo = true
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2))
            copiedSystemInfo = false
        }
    }
}
