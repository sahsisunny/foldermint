import SwiftUI

struct CustomIconsView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedSubtype = "All"

    private let columns = [
        GridItem(.adaptive(minimum: 152, maximum: 196), spacing: 16),
    ]

    private var subtypes: [String] {
        ["All", "AI"] + CustomIconKind.allCases.map(\.rawValue)
    }

    private var filteredCustomIcons: [FolderIcon] {
        let all = appState.customIcons
        guard selectedSubtype != "All" else { return all }
        return all.filter { ($0.customSubtype ?? "Image") == selectedSubtype }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Create your own icons")
                        .font(.title2.weight(.semibold))
                    Text("Design symbol, emoji, monogram, color/gradient, or image-based folder icons right on your Mac.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }

                // Featured Apple Intelligence hero banner (macOS 26+)
                aiGeneratorBanner

                // 5 creation type launcher cards
                HStack(spacing: 14) {
                    ForEach(CustomIconKind.allCases) { kind in
                        Button {
                            if kind == .image {
                                appState.handleImportImageFlow()
                            } else {
                                appState.presentCustomCreator(kind: kind)
                            }
                        } label: {
                            creatorTypeCard(kind)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Divider()

                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 10) {
                        Text("Your Custom Icons")
                            .font(.headline)
                        Text("\(appState.customIcons.count)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(.quaternary))
                        Spacer()
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(subtypes, id: \.self) { subtype in
                                Button {
                                    withAnimation(.easeInOut(duration: 0.14)) {
                                        selectedSubtype = subtype
                                    }
                                } label: {
                                    Text(subtype)
                                        .font(.caption.weight(.medium))
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 5)
                                        .background(
                                            Capsule(style: .continuous)
                                                .fill(selectedSubtype == subtype ? Color.accentColor : Color.primary.opacity(0.07))
                                        )
                                        .foregroundStyle(selectedSubtype == subtype ? .white : .primary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 2)
                    }

                    if filteredCustomIcons.isEmpty {
                        ContentUnavailableView {
                            Label(
                                selectedSubtype == "All" ? "No custom icons saved yet" : "No \(selectedSubtype.lowercased()) icons yet",
                                systemImage: "wand.and.stars"
                            )
                        } description: {
                            Text("Pick any creator type above to build a custom folder icon — it will appear here and in Browse → Custom.")
                        } actions: {
                            Button("Create Symbol Icon") {
                                appState.presentCustomCreator(kind: .symbol)
                            }
                            .buttonStyle(.borderedProminent)
                        }
                        .frame(maxWidth: .infinity, minHeight: 230)
                    } else {
                        LazyVGrid(columns: columns, spacing: 16) {
                            ForEach(filteredCustomIcons) { icon in
                                IconCardView(icon: icon) {
                                    appState.presentPreview(for: icon)
                                }
                            }
                        }
                    }
                }
            }
            .padding(24)
        }
        .navigationTitle("Custom Icons")
    }

    private var aiGeneratorBanner: some View {
        Button {
            appState.presentAIGenerator()
        } label: {
            HStack(spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color.purple, Color.indigo, Color.cyan],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 48, height: 48)
                    Image(systemName: "apple.intelligence")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Text("Generate with Apple Intelligence")
                            .font(.callout.weight(.semibold))
                            .foregroundStyle(.primary)
                        PillBadge(text: "On-device · macOS 26+", symbol: "sparkles", tint: .purple)
                    }
                    Text("Turn any prompt into a custom folder icon right on your Mac — automatically styled and framed for Finder.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.purple.opacity(0.10), Color.indigo.opacity(0.06), Color.cyan.opacity(0.06)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Color.purple.opacity(0.24), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func creatorTypeCard(_ kind: CustomIconKind) -> some View {
        let tint = Color(
            red: Double((kind.accentHex >> 16) & 0xFF) / 255.0,
            green: Double((kind.accentHex >> 8) & 0xFF) / 255.0,
            blue: Double(kind.accentHex & 0xFF) / 255.0
        )
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: kind.sfSymbol)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 36, height: 36)
                    .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(tint.opacity(0.14)))
                Spacer()
                Image(systemName: "plus")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(kind.title)
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(.primary)
                Text(kind.subtitle)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .studioCard(cornerRadius: 14)
    }
}
