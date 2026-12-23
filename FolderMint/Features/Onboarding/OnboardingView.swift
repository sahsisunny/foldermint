import SwiftUI

struct OnboardingView: View {
    @Environment(AppState.self) private var appState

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

            HStack {
                Button("Skip") {
                    appState.completeOnboarding()
                }
                .keyboardShortcut(.cancelAction)

                Spacer()

                Button("Get Started") {
                    appState.completeOnboarding()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .keyboardShortcut(.defaultAction)
            }
            .padding(.top, 6)
        }
        .padding(32)
        .frame(width: 560)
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
