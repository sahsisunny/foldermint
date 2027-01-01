import SwiftUI

struct BrowseView: View {
    @Environment(AppState.self) private var appState

    private let columns = [
        GridItem(.adaptive(minimum: 152, maximum: 196), spacing: 16),
    ]

    var body: some View {
        @Bindable var state = appState

        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                headerSection

                if appState.packDownloadManager.isBulkDownloading {
                    HStack(spacing: 12) {
                        ProgressView(value: appState.packDownloadManager.bulkProgress)
                            .frame(maxWidth: 220)
                        Text(appState.packDownloadManager.bulkStatusText ?? "Downloading packs…")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Stop") {
                            appState.packDownloadManager.cancelBulkDownload()
                        }
                        .studioGlassButton()
                    }
                    .padding(12)
                    .studioCard(cornerRadius: 12)
                }

                if appState.searchText.trimmingCharacters(in: .whitespaces).isEmpty && appState.selectedCategory == "All" {
                    featuredPacksSection
                    if !appState.recentFolders.isEmpty {
                        recentFoldersSection
                    }
                }

                iconLibrarySection(selectedCategory: $state.selectedCategory)
            }
            .padding(24)
        }
        .studioSoftScrollEdgeEffect(for: [.top, .bottom])
        .navigationTitle("Browse")
        .searchable(text: $state.searchText, placement: .toolbar, prompt: "Search icons, styles, or #tags")
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(AppConfig.tagline)
                .font(.title2.weight(.semibold))
            Text("Pick an icon, drop a folder anywhere in this window, and preview before applying.")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
    }

    private var featuredPacksSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Featured Packs")
                    .font(.headline)
                Spacer()
                Button("View All") {
                    appState.selectedSection = .iconPacks
                }
                .buttonStyle(.plain)
                .font(.caption.weight(.medium))
                .foregroundStyle(Color.accentColor)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    ForEach(appState.packs) { pack in
                        Button {
                            appState.selectedPackID = pack.id
                            appState.selectedSection = .iconPacks
                        } label: {
                            packCard(pack)
                                .frame(width: 248)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private func packCard(_ pack: IconPack) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            LocalThumbnailImage(url: appState.coverURL(for: pack), maxPixelSize: 640)
                .aspectRatio(16 / 9.6, contentMode: .fill)
                .clipped()

            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(pack.name)
                        .font(.callout.weight(.semibold))
                    Spacer()
                    Text("\(pack.icons.count) icons")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Text(pack.packDescription)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            .padding(12)
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .studioCard(cornerRadius: 16)
    }

    private var recentFoldersSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Recent Folders")
                    .font(.headline)
                Spacer()
                Button("Manage") {
                    appState.selectedSection = .myFolders
                }
                .buttonStyle(.plain)
                .font(.caption.weight(.medium))
                .foregroundStyle(Color.accentColor)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(appState.recentFolders) { item in
                        Button {
                            appState.presentChangeIcon(for: item)
                        } label: {
                            HStack(spacing: 10) {
                                LocalThumbnailImage(
                                    url: item.appliedImagePath.map { URL(fileURLWithPath: $0) },
                                    maxPixelSize: 96
                                )
                                .frame(width: 36, height: 36)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.folderName)
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)
                                    Text(item.status.displayLabel)
                                        .font(.caption2)
                                        .foregroundStyle(item.status.isHealthy ? Color.secondary : Color.orange)
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .frame(minWidth: 164, alignment: .leading)
                            .studioCard(cornerRadius: 12)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private func iconLibrarySection(selectedCategory: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Text("Icon Library")
                    .font(.headline)
                Text("\(appState.filteredIcons.count)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(.quaternary))
                Spacer()
            }

            StudioFilterPillBar(
                items: appState.availableCategories,
                selection: selectedCategory,
                title: { $0 }
            )

            if appState.filteredIcons.isEmpty {
                if appState.selectedCategory == "Custom" && appState.searchText.trimmingCharacters(in: .whitespaces).isEmpty {
                    ContentUnavailableView {
                        Label("No custom icons yet", systemImage: "wand.and.stars")
                    } description: {
                        Text("Create a custom symbol, emoji, monogram, color/gradient, or image icon — it will appear right here and in Custom Icons.")
                    } actions: {
                        Button("Create Custom Icon") {
                            appState.presentCustomCreator(kind: .symbol)
                        }
                        .studioGlassProminentButton()
                    }
                    .frame(maxWidth: .infinity, minHeight: 240)
                } else {
                    ContentUnavailableView.search(text: appState.searchText)
                        .frame(maxWidth: .infinity, minHeight: 240)
                }
            } else {
                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(appState.filteredIcons) { icon in
                        IconCardView(icon: icon) {
                            appState.presentPreview(for: icon)
                        }
                    }
                }
            }
        }
    }
}
