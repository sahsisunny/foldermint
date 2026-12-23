import SwiftUI

struct FavoritesView: View {
    @Environment(AppState.self) private var appState

    private let columns = [
        GridItem(.adaptive(minimum: 152, maximum: 196), spacing: 16),
    ]

    var body: some View {
        Group {
            if appState.favoriteIcons.isEmpty {
                ContentUnavailableView {
                    Label("No favourite icons yet", systemImage: "heart")
                } description: {
                    Text("Hover any icon in Browse and click the heart to save it here for quick reuse.")
                } actions: {
                    Button("Browse Icons") {
                        appState.selectedSection = .browse
                    }
                    .studioGlassProminentButton()
                }
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Your saved icons stay here across restarts.")
                            .font(.callout)
                            .foregroundStyle(.secondary)

                        LazyVGrid(columns: columns, spacing: 16) {
                            ForEach(appState.favoriteIcons) { icon in
                                IconCardView(icon: icon) {
                                    appState.presentPreview(for: icon)
                                }
                            }
                        }
                    }
                    .padding(24)
                }
                .studioSoftScrollEdgeEffect(for: [.top, .bottom])
            }
        }
        .navigationTitle("Favourites")
    }
}
