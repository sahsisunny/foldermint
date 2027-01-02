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
                updatesCard
                statsRow
                highlightsCard
                systemDetailsCard
                privacyAndCreditsCard
            }
            .padding(28)
            .frame(maxWidth: 820)
            .frame(maxWidth: .infinity)
        }
        .studioSoftScrollEdgeEffect(for: [.top, .bottom])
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

            Button {
                appState.showOnboarding = true
            } label: {
                Label("Welcome Guide", systemImage: "hand.wave")
            }
            .studioGlassButton()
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

    private var updatesCard: some View {
        StudioSectionCard(title: "Software Updates") {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center, spacing: 14) {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.blue)
                        .frame(width: 32, height: 32)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(Color.blue.opacity(0.14))
                        )

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Version \(AppConfig.versionString) (Build \(AppConfig.buildString))")
                            .font(.callout.weight(.medium))
                        Text(updateStatusSubtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 16)

                    HStack(spacing: 10) {
                        if let badge = updateBadge {
                            PillBadge(text: badge.text, symbol: badge.symbol, tint: badge.tint)
                        }

                        Button {
                            Task { await appState.updateManager.checkForUpdates() }
                        } label: {
                            if appState.updateManager.isChecking {
                                HStack(spacing: 6) {
                                    ProgressView()
                                        .controlSize(.small)
                                    Text("Checking…")
                                }
                            } else {
                                Text("Check for Updates")
                            }
                        }
                        .studioGlassButton()
                        .disabled(appState.updateManager.isChecking || appState.updateManager.installState.isBusy)
                    }
                }
                .padding(.vertical, 2)

                if case .updateAvailable(let payload) = appState.updateManager.lastResult?.state {
                    updateAvailableBanner(for: payload)
                }
            }
        }
    }

    private func updateAvailableBanner(for payload: UpdatePayload) -> some View {
        let installState = appState.updateManager.installState
        let editionLabel = payload.edition == .full ? "Full Offline" : "Slim"
        let zipSizeLabel = payload.zipSizeBytes.flatMap { $0 > 0 ? ByteCountFormatter.string(fromByteCount: $0, countStyle: .file) : nil }

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "sparkles")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.accentColor)
                    .padding(.top, 1)

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text("What’s new in v\(payload.version)")
                            .font(.caption.weight(.semibold))
                        PillBadge(
                            text: zipSizeLabel.map { "\(editionLabel) · \($0)" } ?? editionLabel,
                            symbol: payload.supportsInAppUpdate ? "shippingbox.fill" : "arrow.down.circle",
                            tint: .accentColor
                        )
                    }
                    Text(payload.notes)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 12)

                updateBannerActions(for: payload, installState: installState)
            }

            switch installState {
            case .downloading(let progress, let received, let total):
                VStack(alignment: .leading, spacing: 4) {
                    if let progress {
                        ProgressView(value: progress)
                            .progressViewStyle(.linear)
                    } else {
                        ProgressView()
                            .progressViewStyle(.linear)
                    }
                    HStack {
                        Text(total > 0
                            ? "Downloading update… \(ByteCountFormatter.string(fromByteCount: received, countStyle: .file)) / \(ByteCountFormatter.string(fromByteCount: total, countStyle: .file))"
                            : "Downloading update… \(ByteCountFormatter.string(fromByteCount: received, countStyle: .file))")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                        Spacer()
                        if let progress {
                            Text("\(Int((progress * 100).rounded()))%")
                                .font(.caption2.monospacedDigit().weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                    }
                }

            case .verifying:
                updateStatusRow(text: "Verifying SHA-256 checksum…")

            case .extracting:
                updateStatusRow(text: "Extracting FolderMint.app…")

            case .installing:
                updateStatusRow(text: "Installing & restarting FolderMint…")

            case .failed(let message):
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundStyle(.orange)
                        .padding(.top, 1)
                    Text(message)
                        .font(.caption)
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 8)
                }
                .padding(8)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.orange.opacity(0.10))
                )

            case .idle:
                EmptyView()
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.accentColor.opacity(0.08))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.accentColor.opacity(0.22), lineWidth: 1)
        )
    }

    @ViewBuilder
    private func updateBannerActions(for payload: UpdatePayload, installState: UpdateInstallState) -> some View {
        switch installState {
        case .downloading:
            Button("Cancel") {
                appState.updateManager.cancelInAppUpdate()
            }
            .studioGlassButton()

        case .verifying, .extracting, .installing:
            EmptyView()

        case .failed:
            HStack(spacing: 8) {
                if payload.supportsInAppUpdate {
                    Button {
                        appState.updateManager.startInAppUpdate()
                    } label: {
                        Label("Retry", systemImage: "arrow.clockwise")
                            .font(.caption.weight(.semibold))
                    }
                    .studioGlassProminentButton()
                }
                if let dmgURL = payload.dmgURL {
                    Link(destination: dmgURL) {
                        Label("Download DMG", systemImage: "arrow.down.circle")
                            .font(.caption.weight(.medium))
                    }
                    .studioGlassButton()
                }
            }

        case .idle:
            HStack(spacing: 8) {
                if payload.supportsInAppUpdate {
                    if let dmgURL = payload.dmgURL {
                        Link(destination: dmgURL) {
                            Text("DMG")
                                .font(.caption.weight(.medium))
                        }
                        .studioGlassButton()
                        .help("Download the DMG installer manually instead")
                    }
                    Button {
                        appState.updateManager.startInAppUpdate()
                    } label: {
                        Label("Update & Restart", systemImage: "arrow.down.circle.fill")
                            .font(.caption.weight(.semibold))
                    }
                    .studioGlassProminentButton()
                } else if let fallbackURL = payload.fallbackDownloadURL {
                    Link(destination: fallbackURL) {
                        Label("Download Update", systemImage: "arrow.down.circle.fill")
                            .font(.caption.weight(.semibold))
                    }
                    .studioGlassProminentButton()
                }
            }
        }
    }

    private func updateStatusRow(text: String) -> some View {
        HStack(spacing: 8) {
            ProgressView()
                .controlSize(.small)
            Text(text)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
            Spacer()
        }
    }

    private var updateStatusSubtitle: String {
        guard let result = appState.updateManager.lastResult else {
            return "Check for newer signed releases."
        }
        let checkedTime = result.checkedAt.formatted(date: .omitted, time: .shortened)
        switch result.state {
        case .upToDate(let version):
            return "You’re running the latest version (v\(version)). Checked at \(checkedTime)."
        case .updateAvailable(let payload):
            return payload.supportsInAppUpdate
                ? "Version \(payload.version) is ready to install automatically in-app. Checked at \(checkedTime)."
                : "Version \(payload.version) is ready to download. Checked at \(checkedTime)."
        case .notConfigured:
            return "Update feed isn’t configured in this build yet."
        case .failed(let message):
            return message
        }
    }

    private var updateBadge: (text: String, symbol: String, tint: Color)? {
        guard let result = appState.updateManager.lastResult else { return nil }
        switch result.state {
        case .upToDate:
            return ("Up to date", "checkmark.circle.fill", .green)
        case .updateAvailable(let payload):
            return ("v\(payload.version)", "arrow.down.circle.fill", .accentColor)
        case .notConfigured:
            return ("Local build", "wrench.and.screwdriver.fill", .secondary)
        case .failed:
            return ("Error", "exclamationmark.triangle.fill", .orange)
        }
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
                    .studioGlassButton()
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
            VStack(alignment: .leading, spacing: 12) {
                Text(AppConfig.privacySummary)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Divider()

                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Created by \(AppConfig.developerName) · © 2026 \(AppConfig.appName)")
                            .font(.callout.weight(.medium))
                        Text("Built with Swift, SwiftUI, AppKit, SwiftData, Core Graphics, and ImagePlayground.")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 12)
                    Link(destination: AppConfig.websiteURL) {
                        Label(AppConfig.websiteDisplayLabel, systemImage: "globe")
                            .font(.caption.weight(.medium))
                    }
                    .studioGlassButton()
                }

                StudioGlassContainer(spacing: 8) {
                    HStack(spacing: 8) {
                        Link(destination: AppConfig.developerWebsiteURL) {
                            Label(AppConfig.developerWebsiteDisplayLabel, systemImage: "person.crop.circle")
                                .font(.caption.weight(.medium))
                        }
                        .studioGlassButton()

                        Link(destination: AppConfig.developerGitHubURL) {
                            Label("GitHub", systemImage: "chevron.left.forwardslash.chevron.right")
                                .font(.caption.weight(.medium))
                        }
                        .studioGlassButton()

                        Link(destination: AppConfig.developerTwitterURL) {
                            Label("X / Twitter", systemImage: "at")
                                .font(.caption.weight(.medium))
                        }
                        .studioGlassButton()

                        Link(destination: AppConfig.developerEmailURL) {
                            Label("Email", systemImage: "envelope")
                                .font(.caption.weight(.medium))
                        }
                        .studioGlassButton()

                        Spacer(minLength: 0)
                    }
                }

                HStack(spacing: 14) {
                    Link("Download", destination: AppConfig.downloadPageURL)
                    Link("Changelog", destination: AppConfig.changelogURL)
                    Link("Support", destination: AppConfig.supportURL)
                    if let repoURL = AppConfig.repositoryURL {
                        Link("Source Code", destination: repoURL)
                    }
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
