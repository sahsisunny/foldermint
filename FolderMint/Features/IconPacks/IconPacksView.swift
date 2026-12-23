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
            .buttonStyle(.plain)
            .foregroundStyle(Color.accentColor)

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
