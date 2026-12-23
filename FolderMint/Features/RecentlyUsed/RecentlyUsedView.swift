import SwiftUI

struct RecentlyUsedView: View {
    @Environment(AppState.self) private var appState

    private let columns = [
        GridItem(.adaptive(minimum: 152, maximum: 196), spacing: 16),
    ]

    var body: some View {
        Group {
            if appState.recentlyUsedIcons.isEmpty {
                ContentUnavailableView {
                    Label("No recently used icons", systemImage: "clock")
                } description: {
                    Text("Icons appear here automatically after you apply them to a folder.")
                } actions: {
                    Button("Browse Icons") {
                        appState.selectedSection = .browse
                    }
                    .studioGlassProminentButton()
                }
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Pick up where you left off and reuse icons on more folders.")
                            .font(.callout)
                            .foregroundStyle(.secondary)

                        LazyVGrid(columns: columns, spacing: 16) {
                            ForEach(appState.recentlyUsedIcons) { icon in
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
        .navigationTitle("Recently Used")
    }
}
