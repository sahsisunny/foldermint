import SwiftUI

struct OnboardingView: View {
    @Environment(AppState.self) private var appState
    @State private var downloadAllAfterSetup = false

    private var remainingPacks: [IconPack] {
        appState.packDownloadManager.remainingPacks(from: appState.packs)
    }

    private var remainingSizeLabel: String {
        PackDownloadManager.formatBytes(appState.packDownloadManager.remainingDownloadBytes(from: appState.packs))
    }

    var body: some View {
        VStack(spacing: 24) {
            ZStack {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.accentColor.opacity(0.14), Color.purple.opacity(0.10)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(height: 185)

                HStack(spacing: -24) {
                    if let left = appState.icons.first(where: { $0.id == "aesthetic-ceramic" }) {
                        LocalThumbnailImage(url: appState.iconURL(for: left), maxPixelSize: 280)
                            .frame(width: 112, height: 112)
                            .rotationEffect(.degrees(-10))
                            .offset(y: 12)
                            .shadow(color: .black.opacity(0.14), radius: 14, y: 8)
                    }
                    if let center = appState.icons.first(where: { $0.id == "gradient-aurora" }) {
                        LocalThumbnailImage(url: appState.iconURL(for: center), maxPixelSize: 320)
                            .frame(width: 132, height: 132)
                            .zIndex(2)
                            .shadow(color: .black.opacity(0.18), radius: 18, y: 10)
                    }
                    if let right = appState.icons.first(where: { $0.id == "minimal-code" }) {
                        LocalThumbnailImage(url: appState.iconURL(for: right), maxPixelSize: 280)
                            .frame(width: 112, height: 112)
                            .rotationEffect(.degrees(10))
                            .offset(y: 12)
                            .shadow(color: .black.opacity(0.14), radius: 14, y: 8)
                    }
                }
            }

            VStack(spacing: 8) {
                Text("Welcome to \(AppConfig.appName)")
                    .font(.largeTitle.weight(.bold))
                Text(AppConfig.tagline)
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 14) {
                featureRow(
                    symbol: "square.grid.2x2.fill",
                    tint: .indigo,
                    title: "Pick a curated icon or import an image",
                    subtitle: "Browse 320 curated icons across 28 packs, create custom icons, or import PNG, JPEG, and HEIC images."
                )
                featureRow(
                    symbol: "rectangle.stack.badge.plus",
                    tint: .blue,
                    title: "Preview and apply to one or many folders",
                    subtitle: "Check how your icon looks before changing anything, and drag folders straight into the window."
                )
                featureRow(
                    symbol: "arrow.uturn.backward.circle.fill",
                    tint: .green,
                    title: "Restore anytime — kept strictly on your Mac",
                    subtitle: "Existing custom icons are backed up automatically. No accounts, no cloud sync, no file edits inside folders."
                )
            }
            .padding(.horizontal, 12)

            if !remainingPacks.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Icon packs setup")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    HStack(spacing: 10) {
                        packChoiceCard(
                            selected: !downloadAllAfterSetup,
                            icon: "checkmark.circle.fill",
                            title: "Choose packs later",
                            subtitle: "Minimal ready now · pick any pack anytime"
                        ) {
                            downloadAllAfterSetup = false
                        }
                        packChoiceCard(
                            selected: downloadAllAfterSetup,
                            icon: "icloud.and.arrow.down.fill",
                            title: "Download all \(remainingPacks.count) packs",
                            subtitle: "~\(remainingSizeLabel) from GitHub in background"
                        ) {
                            downloadAllAfterSetup = true
                        }
                    }
                }
                .padding(.horizontal, 12)
            }

            StudioGlassContainer(spacing: 10) {
                HStack {
                    Button("Skip") {
                        appState.completeOnboarding()
                    }
                    .studioGlassButton()
                    .controlSize(.large)
                    .keyboardShortcut(.cancelAction)

                    Spacer()

                    Button(downloadAllAfterSetup && !remainingPacks.isEmpty ? "Get Started & Download All" : "Get Started") {
                        let shouldDownload = downloadAllAfterSetup && !remainingPacks.isEmpty
                        appState.completeOnboarding()
                        if shouldDownload {
                            appState.selectedSection = .iconPacks
                            appState.startDownloadAllRemainingPacks()
                        }
                    }
                    .studioGlassProminentButton()
                    .controlSize(.large)
                    .keyboardShortcut(.defaultAction)
                }
            }
            .padding(.top, 6)
        }
        .padding(32)
        .frame(width: 580)
    }

    private func packChoiceCard(
        selected: Bool,
        icon: String,
        title: String,
        subtitle: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(selected ? Color.accentColor : .secondary)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Text(subtitle)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(selected ? Color.accentColor.opacity(0.10) : Color.primary.opacity(0.03))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(selected ? Color.accentColor : Color.primary.opacity(0.12), lineWidth: selected ? 1.5 : 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func featureRow(symbol: String, tint: Color, title: String, subtitle: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 20))
                .foregroundStyle(tint)
                .frame(width: 30, alignment: .center)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.callout.weight(.semibold))
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
