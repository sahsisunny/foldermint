import AppKit
import SwiftUI

struct LocalThumbnailImage: View {
    let url: URL?
    var maxPixelSize: Int = 256
    @State private var image: NSImage?

    var body: some View {
        Group {
            if let image {
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.high)
                    .antialiased(true)
                    .aspectRatio(contentMode: .fit)
            } else {
                Image(systemName: "folder.fill")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .foregroundStyle(.quaternary)
                    .padding(18)
            }
        }
        .task(id: url) {
            guard let url else {
                image = nil
                return
            }
            image = ThumbnailCache.shared.thumbnail(for: url, maxPixelSize: maxPixelSize)
        }
    }
}

struct IconCardView: View {
    @Environment(AppState.self) private var appState
    let icon: FolderIcon
    var onSelect: () -> Void

    @State private var isHovered = false

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Button(action: onSelect) {
                VStack(spacing: 10) {
                    LocalThumbnailImage(url: appState.iconURL(for: icon), maxPixelSize: 320)
                        .frame(maxWidth: .infinity)
                        .frame(height: 110)
                        .padding(.top, 14)
                        .padding(.horizontal, 12)
                        .scaleEffect(isHovered ? 1.05 : 1.0)
                        .animation(.spring(response: 0.25, dampingFraction: 0.72), value: isHovered)

                    VStack(spacing: 3) {
                        Text(icon.name)
                            .font(.callout.weight(.medium))
                            .foregroundStyle(.primary)
                            .lineLimit(1)

                        HStack(spacing: 5) {
                            Text(icon.category)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                            if icon.isImported {
                                PillBadge(text: icon.customSubtype ?? "Custom", tint: .blue)
                            } else if appState.needsDownload(for: icon) {
                                Image(systemName: "icloud.and.arrow.down")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(.secondary)
                                    .help("Download pack from GitHub to apply at full 1024×1024")
                            }
                        }
                    }
                    .padding(.bottom, 12)
                    .padding(.horizontal, 8)
                }
                .frame(maxWidth: .infinity)
                .studioCard(cornerRadius: 16, isHovered: isHovered)
            }
            .buttonStyle(.plain)

            Button {
                appState.toggleFavorite(icon)
            } label: {
                Image(systemName: icon.isFavorite ? "heart.fill" : "heart")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(icon.isFavorite ? .pink : .secondary)
                    .padding(6)
                    .studioGlassSurface(in: Circle(), interactive: true)
            }
            .buttonStyle(.plain)
            .opacity(isHovered || icon.isFavorite ? 1 : 0)
            .help(icon.isFavorite ? "Remove from Favourites" : "Add to Favourites")
            .padding(8)
        }
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.16)) {
                isHovered = hovering
            }
        }
        .contextMenu {
            Button("Preview & Apply…") {
                onSelect()
            }
            Button(icon.isFavorite ? "Remove from Favourites" : "Add to Favourites") {
                appState.toggleFavorite(icon)
            }
            if icon.isImported {
                Button("Edit Artwork…") {
                    appState.editImportedIcon(icon)
                }
                Button("Duplicate") {
                    appState.duplicateCustomIcon(icon)
                }
                Divider()
                Button("Delete Custom Icon", role: .destructive) {
                    appState.deleteImportedIcon(icon)
                }
            }
        }
    }
}
