import SwiftUI

struct IconPacksView: View {
    @Environment(AppState.self) private var appState

    private let columns = [
        GridItem(.adaptive(minimum: 152, maximum: 196), spacing: 16),
    ]

    private var activePack: IconPack? {
        guard let id = appState.selectedPackID else { return nil }
        return appState.packs.first { $0.id == id }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if let pack = activePack {
                    packDetailView(pack)
                } else {
                    packsOverview
                }
            }
            .padding(24)
        }
        .studioSoftScrollEdgeEffect(for: [.top, .bottom])
        .navigationTitle(activePack?.name ?? "Icon Packs")
    }

    private var packsOverview: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Curated collections")
                    .font(.title2.weight(.semibold))
                Text("Every icon is 1024×1024, transparent, and checked for both light and dark appearances.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            bulkDownloadCard

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 320, maximum: 480), spacing: 20)], spacing: 20) {
                ForEach(appState.packs) { pack in
                    Button {
                        appState.selectedPackID = pack.id
                    } label: {
                        VStack(alignment: .leading, spacing: 0) {
                            LocalThumbnailImage(url: appState.coverURL(for: pack), maxPixelSize: 800)
                                .aspectRatio(16 / 9.6, contentMode: .fill)
                                .clipped()

                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(pack.name)
                                        .font(.title3.weight(.semibold))
                                    Spacer()
                                    Text("\(pack.icons.count) icons")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Text(pack.packDescription)
                                    .font(.callout)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.leading)

                                packStatusBadgeRow(pack)
                                    .padding(.top, 2)
                            }
                            .padding(16)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .studioCard(cornerRadius: 18)
                    }
                    .buttonStyle(.plain)
                }
            }

            comingSoonBanner
        }
    }

    private func packDetailView(_ pack: IconPack) -> some View {
        let packIcons = pack.icons.sorted { $0.name < $1.name }

        return VStack(alignment: .leading, spacing: 20) {
            Button {
                appState.selectedPackID = nil
            } label: {
                Label("All Icon Packs", systemImage: "chevron.left")
                    .font(.callout.weight(.medium))
            }
            .studioGlassButton()

            HStack(spacing: 20) {
                LocalThumbnailImage(url: appState.coverURL(for: pack), maxPixelSize: 600)
                    .frame(width: 240, height: 144)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .shadow(color: .black.opacity(0.12), radius: 10, y: 4)

                VStack(alignment: .leading, spacing: 8) {
                    Text(pack.name)
                        .font(.largeTitle.weight(.bold))
                    Text(pack.packDescription)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: 480, alignment: .leading)

                    packDetailActionBar(pack)
                        .padding(.top, 4)
                }
                Spacer()
            }

            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(packIcons) { icon in
                    IconCardView(icon: icon) {
                        appState.presentPreview(for: icon)
                    }
                }
            }
        }
    }

    private var bulkDownloadCard: some View {
        let mgr = appState.packDownloadManager
        let ready = mgr.readyPackCount(from: appState.packs)
        let total = appState.packs.count
        let remaining = mgr.remainingPacks(from: appState.packs)
        let remainingSize = PackDownloadManager.formatBytes(mgr.remainingDownloadBytes(from: appState.packs))
        let remoteDownloaded = mgr.downloadedRemoteCount(from: appState.packs)

        return HStack(spacing: 14) {
            Image(systemName: remaining.isEmpty ? "checkmark.icloud.fill" : "icloud.and.arrow.down.fill")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(remaining.isEmpty ? Color.green : Color.accentColor)
                .frame(width: 36, height: 36)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill((remaining.isEmpty ? Color.green : Color.accentColor).opacity(0.14))
                )

            VStack(alignment: .leading, spacing: 4) {
                if mgr.isBulkDownloading {
                    Text(mgr.bulkStatusText ?? "Downloading packs…")
                        .font(.callout.weight(.semibold))
                    ProgressView(value: mgr.bulkProgress)
                        .frame(maxWidth: 340)
                } else if remaining.isEmpty {
                    Text("All \(total) packs ready offline")
                        .font(.callout.weight(.semibold))
                    Text("Every 1024×1024 lossless icon is saved locally on this Mac.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text("\(ready) of \(total) packs ready offline")
                        .font(.callout.weight(.semibold))
                    Text("Download all \(remaining.count) remaining packs (\(remainingSize)) at once, or pick individual packs below.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: 12)

            StudioGlassContainer(spacing: 8) {
                if mgr.isBulkDownloading {
                    Button("Stop") {
                        mgr.cancelBulkDownload()
                    }
                    .studioGlassButton()
                } else {
                    HStack(spacing: 8) {
                        if remoteDownloaded > 0 {
                            Button("Remove All", role: .destructive) {
                                appState.removeAllDownloadedPacks()
                            }
                            .studioGlassButton()
                        }
                        if !remaining.isEmpty {
                            Button {
                                appState.startDownloadAllRemainingPacks()
                            } label: {
                                Label("Download All (\(remainingSize))", systemImage: "icloud.and.arrow.down")
                            }
                            .studioGlassProminentButton()
                        }
                    }
                }
            }
        }
        .padding(14)
        .studioCard(cornerRadius: 14)
    }

    @ViewBuilder
    private func packStatusBadgeRow(_ pack: IconPack) -> some View {
        let state = appState.packDownloadManager.state(for: pack)
        switch state {
        case .bundled:
            PillBadge(text: "Included", symbol: "checkmark.circle.fill", tint: .green)
        case .downloaded:
            PillBadge(text: "Downloaded", symbol: "checkmark.icloud.fill", tint: .teal)
        case .downloading(let progress):
            HStack(spacing: 6) {
                ProgressView(value: progress)
                    .frame(maxWidth: 120)
                Text("\(Int(progress * 100))%")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        case .notDownloaded:
            let sizeText = pack.downloadSizeBytes.map { PackDownloadManager.formatBytes(Int64($0)) } ?? "Download"
            PillBadge(text: "GitHub · \(sizeText)", symbol: "icloud.and.arrow.down", tint: .secondary)
        case .failed:
            PillBadge(text: "Retry download", symbol: "exclamationmark.triangle.fill", tint: .orange)
        }
    }

    @ViewBuilder
    private func packDetailActionBar(_ pack: IconPack) -> some View {
        let state = appState.packDownloadManager.state(for: pack)
        switch state {
        case .bundled:
            PillBadge(text: "Built into app", symbol: "checkmark.circle.fill", tint: .green)
        case .downloaded:
            HStack(spacing: 10) {
                let bytes = appState.packDownloadManager.downloadedBytes(for: pack)
                PillBadge(text: "Ready offline · \(PackDownloadManager.formatBytes(bytes))", symbol: "checkmark.icloud.fill", tint: .green)
                StudioGlassContainer(spacing: 8) {
                    Button("Remove Download", role: .destructive) {
                        appState.packDownloadManager.removeDownload(for: pack)
                        ThumbnailCache.shared.clearAll()
                        appState.reloadAll()
                        appState.showToast("Removed \(pack.name) local files")
                    }
                    .studioGlassButton()
                }
            }
        case .downloading(let progress):
            HStack(spacing: 10) {
                ProgressView(value: progress)
                    .frame(width: 180)
                Text("Downloading from GitHub… \(Int(progress * 100))%")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        case .notDownloaded, .failed:
            HStack(spacing: 10) {
                let sizeLabel = pack.downloadSizeBytes.map { " (\(PackDownloadManager.formatBytes(Int64($0))))" } ?? ""
                StudioGlassContainer(spacing: 8) {
                    Button {
                        Task {
                            let ok = await appState.packDownloadManager.downloadPack(pack)
                            if ok {
                                ThumbnailCache.shared.clearAll()
                                appState.reloadAll()
                                appState.showToast("Downloaded \(pack.name) pack")
                            }
                        }
                    } label: {
                        Label("Download Pack\(sizeLabel)", systemImage: "icloud.and.arrow.down")
                    }
                    .studioGlassProminentButton()
                }

                if case .failed(let msg) = state {
                    Text(msg)
                        .font(.caption)
                        .foregroundStyle(.orange)
                } else {
                    Text("Fetches full 1024×1024 lossless icons from GitHub Releases")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var comingSoonBanner: some View {
        HStack(spacing: 14) {
            Image(systemName: "sparkles.rectangle.stack")
                .font(.system(size: 22))
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 2) {
                Text("More packs planned after launch")
                    .font(.callout.weight(.semibold))
                Text("Nature, Technology, Professional, Colorful, and Seasonal collections.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(16)
        .studioCard(cornerRadius: 14)
    }
}
