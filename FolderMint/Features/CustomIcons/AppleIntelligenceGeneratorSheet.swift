import AppKit
import SwiftUI

#if canImport(ImagePlayground)
import ImagePlayground
#endif

/// Prompt-engineered local Apple Intelligence icon generator (macOS 26+).
/// Renders as a clean 2-column inline studio page and hands generated artwork
/// straight into Custom Icon Studio for framing, tinting, and 32px/64px inspection.
struct AppleIntelligenceGeneratorSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    var isEmbedded: Bool = false
    var onClose: (() -> Void)? = nil

    @State private var currentStep: Int = 1
    @State private var generatedImageURL: URL?
    @State private var generatedTitle: String = ""
    @State private var savedAIIcon: FolderIcon?

    @State private var promptText = ""
    @State private var selectedPreset: IconPromptPreset = .sculpted3D
    @State private var selectedStyle: AIGenerationStyleChoice = .illustration
    @State private var useFolderGuide = true
    @State private var guideTintHex: UInt32 = 0x4F46E5
    @State private var guidePreviewImage: NSImage?

    enum IconPromptPreset: String, CaseIterable, Identifiable {
        case sculpted3D = "3D Icon"
        case flatVector = "Flat Vector"
        case glossyBadge = "Glass Emblem"
        case craftPatch = "Craft Patch"

        var id: String { rawValue }

        var symbol: String {
            switch self {
            case .sculpted3D: return "cube.fill"
            case .flatVector: return "square.on.circle"
            case .glossyBadge: return "sparkles.rectangle.stack"
            case .craftPatch: return "seal.fill"
            }
        }

        var tagline: String {
            switch self {
            case .sculpted3D: return "Soft matte depth"
            case .flatVector: return "Crisp minimal shapes"
            case .glossyBadge: return "Glass & metal sheen"
            case .craftPatch: return "Stitched tactile art"
            }
        }

        var conceptChips: [String] {
            switch self {
            case .sculpted3D: return ["3D minimal icon", "clean background"]
            case .flatVector: return ["flat vector icon", "clean background"]
            case .glossyBadge: return ["glass badge icon", "clean background"]
            case .craftPatch: return ["embroidered patch icon", "clean background"]
            }
        }
    }

    enum AIGenerationStyleChoice: String, CaseIterable, Identifiable {
        case illustration = "Illustration"
        case animation = "3D Animation"
        case sketch = "Sketch"
        case emoji = "Emoji"

        var id: String { rawValue }

        var symbol: String {
            switch self {
            case .illustration: return "paintbrush.pointed"
            case .animation: return "cube.transparent"
            case .sketch: return "pencil.and.outline"
            case .emoji: return "face.smiling"
            }
        }
    }

    private struct QuickIdea: Identifiable {
        let id = UUID()
        let emoji: String
        let title: String
        let subtitle: String
        let prompt: String
        let suggestedTint: UInt32
    }

    private let quickIdeas: [QuickIdea] = [
        QuickIdea(emoji: "🪔", title: "Diwali Diya", subtitle: "Warm golden flame", prompt: "Golden Diwali diya lamp with warm glowing flame", suggestedTint: 0x7C2D12),
        QuickIdea(emoji: "📸", title: "Retro Camera", subtitle: "Classic analog look", prompt: "Sleek retro film camera with subtle orange stripe", suggestedTint: 0x3B4252),
        QuickIdea(emoji: "🍵", title: "Matcha Cup", subtitle: "Calm ceramic mug", prompt: "Cozy ceramic matcha cup on warm linen", suggestedTint: 0x059669),
        QuickIdea(emoji: "⚛️", title: "Reactor Core", subtitle: "Glowing cyan rings", prompt: "Glowing cyan geometric reactor core", suggestedTint: 0x1E293B),
        QuickIdea(emoji: "🏔️", title: "Ladakh Peaks", subtitle: "Mountains & prayer flags", prompt: "Snow-capped Ladakh mountain peaks with colorful prayer flags", suggestedTint: 0x4F46E5),
        QuickIdea(emoji: "🎄", title: "Christmas Tree", subtitle: "Gold star & lights", prompt: "Crisp pine Christmas tree with warm gold star", suggestedTint: 0x14532D),
        QuickIdea(emoji: "💻", title: "Code Cube", subtitle: "Neon dev emblem", prompt: "Futuristic neon code cube floating in space", suggestedTint: 0x312E81),
        QuickIdea(emoji: "🌸", title: "Sakura Branch", subtitle: "Soft spring petals", prompt: "Delicate pink sakura cherry blossom branch", suggestedTint: 0xBE185D),
    ]

    private let guideSwatches: [(String, UInt32)] = [
        ("Indigo", 0x4F46E5),
        ("Slate", 0x3B4252),
        ("Crimson", 0xB91C1C),
        ("Emerald", 0x059669),
        ("Amber", 0xD97706),
        ("Rose", 0xDB2777),
    ]

    private var isSupportedAndAvailable: Bool {
        if #available(macOS 26.0, *) {
            #if canImport(ImagePlayground)
            return ImagePlaygroundViewController.isAvailable
            #else
            return false
            #endif
        }
        return false
    }

    private var trimmedPrompt: String {
        promptText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var composedConceptsText: [String] {
        var concepts: [String] = []
        if !trimmedPrompt.isEmpty {
            concepts.append(trimmedPrompt)
        }
        concepts.append(contentsOf: selectedPreset.conceptChips)
        return concepts
    }

    private func closeView() {
        if let onClose {
            onClose()
        } else {
            dismiss()
        }
    }

    private let workflowSteps: [StudioStepperBar.Step] = [
        .init(id: 1, title: "Describe", icon: "text.bubble"),
        .init(id: 2, title: "Customize", icon: "slider.horizontal.3"),
        .init(id: 3, title: "Apply", icon: "folder.badge.plus"),
    ]

    private var headerSubtitle: String {
        switch currentStep {
        case 1: return "Describe your icon idea — runs 100% locally on this Mac."
        case 2: return "Frame, zoom, drag, and check readability at 32px & 64px before saving."
        default: return "Pick one or more folders to apply your new AI icon."
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            StudioPageHeader(
                title: "Generate with Apple Intelligence",
                subtitle: headerSubtitle,
                badgeIcon: "apple.intelligence",
                badgeGradient: [.purple, .indigo, .cyan],
                pillText: "On-device · macOS 26+",
                pillTint: .purple,
                showBackButton: true,
                onBack: {
                    if currentStep > 1 {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            currentStep -= 1
                        }
                    } else {
                        closeView()
                    }
                }
            )

            Divider()

            if isSupportedAndAvailable {
                StudioStepperBar(
                    steps: workflowSteps,
                    currentStep: currentStep,
                    onSelectStep: { step in
                        withAnimation(.easeInOut(duration: 0.2)) {
                            currentStep = step
                        }
                    }
                )
                Divider()
            }

            if #available(macOS 26.0, *) {
                if isSupportedAndAvailable {
                    switch currentStep {
                    case 2:
                        if let generatedImageURL {
                            CustomIconCreatorSheet(
                                initialKind: .image,
                                sourceURL: generatedImageURL,
                                existingIcon: nil,
                                suggestedName: generatedTitle,
                                subtypeOverride: "AI",
                                isEmbedded: true,
                                hideHeader: true,
                                onClose: {
                                    withAnimation(.easeInOut(duration: 0.2)) { currentStep = 1 }
                                },
                                onRegenerateAI: {
                                    launchNativePlayground()
                                },
                                onSavedIcon: { created, continueToApply in
                                    savedAIIcon = created
                                    if continueToApply {
                                        withAnimation(.easeInOut(duration: 0.2)) {
                                            currentStep = 3
                                        }
                                    } else {
                                        appState.selectedSection = .customIcons
                                        closeView()
                                    }
                                }
                            )
                            .id(generatedImageURL.path)
                        } else {
                            studioBody
                        }
                    case 3:
                        if let savedAIIcon {
                            ApplyPreviewSheet(
                                initialIcon: savedAIIcon,
                                initialFolders: [],
                                isEmbedded: true,
                                hideHeader: true,
                                onClose: {
                                    appState.selectedSection = .customIcons
                                    closeView()
                                }
                            )
                            .id(savedAIIcon.id)
                        } else {
                            studioBody
                        }
                    default:
                        studioBody
                    }
                } else {
                    unavailableContent(
                        title: "Apple Intelligence isn’t active yet",
                        message: "Turn on Apple Intelligence in System Settings → Apple Intelligence & Siri and wait for Image Playground models to finish downloading, then try again."
                    )
                }
            } else {
                unavailableContent(
                    title: "Requires macOS 26 or later",
                    message: "On-device Apple Intelligence icon generation uses the macOS 26+ Image Playground API. You can still create custom Symbol, Emoji, Monogram, Color, or Image icons."
                )
            }

            if currentStep == 1 || !isSupportedAndAvailable {
                Divider()

                StudioFooterBar(
                    statusIcon: trimmedPrompt.isEmpty ? "info.circle" : "checkmark.circle.fill",
                    statusText: trimmedPrompt.isEmpty
                        ? "Enter a description or tap a Quick Idea to get started."
                        : "Ready to generate with \(selectedPreset.rawValue) · \(selectedStyle.rawValue).",
                    statusTint: trimmedPrompt.isEmpty ? .secondary : .green
                ) {
                    if isSupportedAndAvailable {
                        Button {
                            launchNativePlayground()
                        } label: {
                            Label("Generate with Apple Intelligence", systemImage: "sparkles")
                                .padding(.horizontal, 6)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .keyboardShortcut(.defaultAction)
                        .disabled(trimmedPrompt.isEmpty)
                    }
                }
            }
        }
        .modifier(OptionalSheetFrame(isEmbedded: isEmbedded, width: 920, height: 640))
        .navigationTitle("AI Generate")
        .onAppear {
            refreshGuidePreview()
        }
        .onChange(of: guideTintHex) { _, _ in
            refreshGuidePreview()
        }
    }

    private var studioBody: some View {
        HStack(spacing: 0) {
            // Left live preview & prompt summary column
            VStack(spacing: 18) {
                ZStack {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color.purple.opacity(0.11), Color.indigo.opacity(0.06), Color.primary.opacity(0.02)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                        )

                    VStack(spacing: 16) {
                        ZStack {
                            Circle()
                                .fill(
                                    RadialGradient(
                                        colors: [Color.purple.opacity(0.24), Color.clear],
                                        center: .center,
                                        startRadius: 20,
                                        endRadius: 112
                                    )
                                )
                                .frame(width: 220, height: 220)

                            if useFolderGuide, let guidePreviewImage {
                                Image(nsImage: guidePreviewImage)
                                    .resizable()
                                    .interpolation(.high)
                                    .aspectRatio(contentMode: .fit)
                                    .frame(width: 172, height: 172)
                                    .shadow(color: .black.opacity(0.22), radius: 18, y: 10)
                            } else {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 34, style: .continuous)
                                        .fill(
                                            LinearGradient(
                                                colors: [.purple.opacity(0.85), .indigo, .cyan],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                        )
                                        .frame(width: 132, height: 132)
                                        .shadow(color: .purple.opacity(0.32), radius: 22, y: 10)
                                    Image(systemName: "apple.intelligence")
                                        .font(.system(size: 52, weight: .semibold))
                                        .foregroundStyle(.white)
                                }
                            }
                        }

                        VStack(spacing: 4) {
                            Text(useFolderGuide ? "Folder shape guide active" : "Freeform icon artwork")
                                .font(.callout.weight(.semibold))
                            Text(useFolderGuide ? "Apple Intelligence uses this silhouette as inspiration." : "Generated artwork will be framed inside a folder next.")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: 260)
                        }
                    }
                    .padding(22)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                // Live concept chips preview
                VStack(alignment: .leading, spacing: 8) {
                    Text("Prompt sent to Apple Intelligence")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)

                    VStack(alignment: .leading, spacing: 6) {
                        if !trimmedPrompt.isEmpty {
                            conceptPill(trimmedPrompt, icon: "text.bubble.fill", tint: .accentColor)
                        } else {
                            conceptPill("Your description appears here", icon: "text.bubble", tint: .secondary)
                        }
                        HStack(spacing: 6) {
                            ForEach(selectedPreset.conceptChips, id: \.self) { chip in
                                conceptPill(chip, icon: "sparkles", tint: .purple)
                            }
                        }
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .studioCard(cornerRadius: 14)

                // Compact 3-step guide
                HStack(spacing: 10) {
                    flowStep(num: "1", text: "Describe")
                    Image(systemName: "chevron.right").font(.system(size: 9)).foregroundStyle(.tertiary)
                    flowStep(num: "2", text: "Generate")
                    Image(systemName: "chevron.right").font(.system(size: 9)).foregroundStyle(.tertiary)
                    flowStep(num: "3", text: "Frame & Save")
                }
                .padding(.vertical, 4)
            }
            .padding(24)
            .frame(minWidth: 340, idealWidth: 390, maxWidth: 440)

            Divider()

            // Right clean grouped controls
            ScrollView {
                VStack(spacing: 16) {
                    StudioSectionCard(title: "Describe your icon", stepNumber: 1) {
                        HStack(alignment: .top, spacing: 8) {
                            TextField("e.g. Cozy ceramic coffee cup with soft steam", text: $promptText, axis: .vertical)
                                .textFieldStyle(.plain)
                                .font(.body)
                                .lineLimit(2...4)
                                .padding(12)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(Color.primary.opacity(0.045))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .strokeBorder(Color.primary.opacity(0.10), lineWidth: 1)
                                )
                            if !promptText.isEmpty {
                                Button {
                                    promptText = ""
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundStyle(.secondary)
                                }
                                .buttonStyle(.plain)
                                .padding(.top, 12)
                                .help("Clear prompt")
                            }
                        }
                    }

                    StudioSectionCard(title: "Quick ideas", stepNumber: 2, trailingText: "Click to fill") {
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                            ForEach(quickIdeas) { idea in
                                let isSelected = promptText == idea.prompt
                                Button {
                                    promptText = idea.prompt
                                    guideTintHex = idea.suggestedTint
                                } label: {
                                    HStack(spacing: 10) {
                                        Text(idea.emoji)
                                            .font(.title3)
                                            .frame(width: 34, height: 34)
                                            .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color.primary.opacity(0.06)))
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(idea.title)
                                                .font(.callout.weight(.medium))
                                                .foregroundStyle(.primary)
                                                .lineLimit(1)
                                            Text(idea.subtitle)
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                                .lineLimit(1)
                                        }
                                        Spacer(minLength: 0)
                                    }
                                    .padding(8)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(isSelected ? Color.accentColor.opacity(0.14) : Color.primary.opacity(0.03))
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .strokeBorder(isSelected ? Color.accentColor : Color.primary.opacity(0.08), lineWidth: isSelected ? 1.5 : 1)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    StudioSectionCard(title: "Style & direction", stepNumber: 3) {
                        VStack(alignment: .leading, spacing: 12) {
                            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                                ForEach(IconPromptPreset.allCases) { preset in
                                    let active = selectedPreset == preset
                                    Button {
                                        selectedPreset = preset
                                    } label: {
                                        HStack(spacing: 10) {
                                            Image(systemName: preset.symbol)
                                                .font(.callout.weight(.semibold))
                                                .foregroundStyle(active ? Color.accentColor : .secondary)
                                                .frame(width: 28, height: 28)
                                                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(active ? Color.accentColor.opacity(0.16) : Color.primary.opacity(0.05)))
                                            VStack(alignment: .leading, spacing: 1) {
                                                Text(preset.rawValue)
                                                    .font(.caption.weight(.semibold))
                                                    .foregroundStyle(.primary)
                                                Text(preset.tagline)
                                                    .font(.caption2)
                                                    .foregroundStyle(.secondary)
                                                    .lineLimit(1)
                                            }
                                            Spacer(minLength: 0)
                                        }
                                        .padding(8)
                                        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(active ? Color.accentColor.opacity(0.10) : Color.primary.opacity(0.03)))
                                        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(active ? Color.accentColor : Color.primary.opacity(0.08), lineWidth: active ? 1.5 : 1))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                Text("Apple rendering style")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                HStack(spacing: 8) {
                                    ForEach(AIGenerationStyleChoice.allCases) { style in
                                        let active = selectedStyle == style
                                        Button {
                                            selectedStyle = style
                                        } label: {
                                            HStack(spacing: 5) {
                                                Image(systemName: style.symbol)
                                                    .font(.caption2)
                                                Text(style.rawValue)
                                                    .font(.caption.weight(.medium))
                                                    .lineLimit(1)
                                            }
                                            .padding(.horizontal, 11)
                                            .padding(.vertical, 6)
                                            .frame(maxWidth: .infinity)
                                            .background(Capsule(style: .continuous).fill(active ? Color.accentColor : Color.primary.opacity(0.06)))
                                            .foregroundStyle(active ? .white : .primary)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }

                    StudioSectionCard(title: "Folder shape guide", stepNumber: 4) {
                        HStack(spacing: 14) {
                            Toggle(isOn: $useFolderGuide) {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text("Use clean folder silhouette as reference")
                                        .font(.callout.weight(.medium))
                                    Text("Helps results blend naturally as Finder folders.")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .toggleStyle(.switch)
                        }

                        if useFolderGuide {
                            HStack(spacing: 10) {
                                Text("Base color")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                ForEach(guideSwatches, id: \.0) { name, hex in
                                    Button {
                                        guideTintHex = hex
                                    } label: {
                                        Circle()
                                            .fill(
                                                Color(
                                                    red: Double((hex >> 16) & 0xFF) / 255.0,
                                                    green: Double((hex >> 8) & 0xFF) / 255.0,
                                                    blue: Double(hex & 0xFF) / 255.0
                                                )
                                            )
                                            .frame(width: 24, height: 24)
                                            .overlay(
                                                Circle()
                                                    .strokeBorder(guideTintHex == hex ? Color.accentColor : Color.primary.opacity(0.18), lineWidth: guideTintHex == hex ? 2.5 : 1)
                                            )
                                    }
                                    .buttonStyle(.plain)
                                    .help(name)
                                }
                                Spacer()
                            }
                        }
                    }
                }
                .padding(24)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func conceptPill(_ text: String, icon: String, tint: Color) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 9, weight: .semibold))
            Text(text)
                .font(.caption2.weight(.medium))
                .lineLimit(1)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .foregroundStyle(tint == .secondary ? .secondary : tint)
        .background(Capsule(style: .continuous).fill(tint.opacity(0.14)))
    }

    private func flowStep(num: String, text: String) -> some View {
        HStack(spacing: 5) {
            Text(num)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(.secondary)
                .frame(width: 16, height: 16)
                .background(Circle().fill(Color.primary.opacity(0.08)))
            Text(text)
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
        }
    }

    private func unavailableContent(title: String, message: String) -> some View {
        ContentUnavailableView {
            Label(title, systemImage: "apple.intelligence")
        } description: {
            Text(message)
        } actions: {
            Button("Open Custom Icon Studio") {
                appState.presentCustomCreator(kind: .symbol)
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func refreshGuidePreview() {
        var spec = CustomFolderSpec()
        spec.kind = .color
        spec.primaryColorHex = guideTintHex
        spec.secondaryColorHex = guideTintHex
        spec.useGradient = false
        spec.showPaperTab = true
        spec.showShadow = true
        spec.texture = .smooth
        if let cg = try? CustomIconRenderer.render(spec: spec, canvasSize: 512) {
            guidePreviewImage = NSImage(cgImage: cg, size: NSSize(width: 512, height: 512))
        }
    }

    private func launchNativePlayground() {
        guard #available(macOS 26.0, *) else { return }
        #if canImport(ImagePlayground)
        let concepts = composedConceptsText
        let style = selectedStyle
        let guideURL = useFolderGuide ? Self.renderGuideFolderURL(tintHex: guideTintHex) : nil
        let suggestedTitle = trimmedPrompt
            .split(separator: " ")
            .prefix(3)
            .joined(separator: " ")
        let state = appState

        if isEmbedded {
            NativeImagePlaygroundPresenter.shared.present(
                conceptsText: concepts,
                styleChoice: style,
                sourceImageURL: guideURL,
                onComplete: { generatedURL in
                    let finalURL = Self.copyGeneratedImage(from: generatedURL, appState: state)
                    generatedTitle = suggestedTitle.isEmpty ? "AI Folder" : suggestedTitle
                    generatedImageURL = finalURL
                    withAnimation(.easeInOut(duration: 0.22)) {
                        currentStep = 2
                    }
                }
            )
        } else {
            dismiss()
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(260))
                NativeImagePlaygroundPresenter.shared.present(
                    conceptsText: concepts,
                    styleChoice: style,
                    sourceImageURL: guideURL,
                    onComplete: { generatedURL in
                        let finalURL = Self.copyGeneratedImage(from: generatedURL, appState: state)
                        Task { @MainActor in
                            try? await Task.sleep(for: .milliseconds(260))
                            state.presentAIGeneratedIconInStudio(sourceURL: finalURL, suggestedName: suggestedTitle)
                        }
                    }
                )
            }
        }
        #endif
    }

    private static func copyGeneratedImage(from generatedURL: URL, appState: AppState) -> URL {
        let ext = generatedURL.pathExtension.isEmpty ? "png" : generatedURL.pathExtension.lowercased()
        let copyDest = appState.repository.storagePaths.importsURL
            .appendingPathComponent("ai-raw-\(UUID().uuidString).\(ext)")
        do {
            try appState.repository.storagePaths.ensureDirectoriesExist()
            try FileManager.default.copyItem(at: generatedURL, to: copyDest)
            return copyDest
        } catch {
            return generatedURL
        }
    }

    private static func renderGuideFolderURL(tintHex: UInt32) -> URL? {
        var spec = CustomFolderSpec()
        spec.kind = .color
        spec.primaryColorHex = tintHex
        spec.secondaryColorHex = tintHex
        spec.useGradient = false
        spec.showPaperTab = true
        spec.showShadow = false
        spec.texture = .smooth
        guard let cg = try? CustomIconRenderer.render(spec: spec, canvasSize: 1024) else {
            return nil
        }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("FolderMint-AIGuide-\(tintHex).png")
        do {
            try ImageProcessor().writePNG(cg, to: url)
            return url
        } catch {
            return nil
        }
    }
}

#if canImport(ImagePlayground)
@available(macOS 26.0, *)
@MainActor
private final class NativeImagePlaygroundPresenter: NSObject, ImagePlaygroundViewController.Delegate {
    static let shared = NativeImagePlaygroundPresenter()

    private weak var hostViewController: NSViewController?
    private var activeController: ImagePlaygroundViewController?
    private var onComplete: ((URL) -> Void)?

    func present(
        conceptsText: [String],
        styleChoice: AppleIntelligenceGeneratorSheet.AIGenerationStyleChoice,
        sourceImageURL: URL?,
        onComplete: @escaping (URL) -> Void
    ) {
        guard let window = NSApp.keyWindow ?? NSApp.mainWindow ?? NSApp.windows.first(where: { $0.isVisible }),
              let host = window.contentViewController else {
            return
        }

        let controller = ImagePlaygroundViewController()
        controller.delegate = self
        controller.concepts = conceptsText.map { ImagePlaygroundConcept.text($0) }

        if let url = sourceImageURL, let image = NSImage(contentsOf: url) {
            controller.sourceImage = image
        }

        #if compiler(>=6.2)
        controller.allowedGenerationStyles = [
            .illustration,
            .animation,
            .sketch,
            .emoji,
        ]
        #else
        controller.allowedGenerationStyles = [
            .illustration,
            .animation,
            .sketch,
        ]
        #endif
        controller.selectedGenerationStyle = mapStyle(styleChoice)

        #if compiler(>=6.2)
        if #available(macOS 26.4, *) {
            var options = ImagePlaygroundOptions()
            options.personalization = .disabled
            options.creationVariety = .low
            #if compiler(>=6.4)
            if #available(macOS 27.0, *) {
                options.sizeSpecification = .closest(to: CGSize(width: 1024, height: 1024))
            }
            #endif
            controller.options = options
        }
        #endif

        self.hostViewController = host
        self.activeController = controller
        self.onComplete = onComplete
        host.presentAsSheet(controller)
    }

    private func mapStyle(_ choice: AppleIntelligenceGeneratorSheet.AIGenerationStyleChoice) -> ImagePlaygroundStyle {
        switch choice {
        case .illustration: return .illustration
        case .animation: return .animation
        case .sketch: return .sketch
        case .emoji:
            #if compiler(>=6.2)
            return .emoji
            #else
            return .illustration
            #endif
        }
    }

    private func finish(with url: URL?) {
        let callback = onComplete
        let controller = activeController
        let host = hostViewController
        onComplete = nil
        activeController = nil
        hostViewController = nil

        if let controller {
            if let host, host.presentedViewControllers?.contains(controller) == true {
                host.dismiss(controller)
            } else {
                controller.dismiss(nil)
            }
        }

        if let url {
            callback?(url)
        }
    }

    func imagePlaygroundViewController(_ imagePlaygroundViewController: ImagePlaygroundViewController, didCreateImageAt imageURL: URL) {
        finish(with: imageURL)
    }

    func imagePlaygroundViewControllerDidCancel(_ imagePlaygroundViewController: ImagePlaygroundViewController) {
        finish(with: nil)
    }
}
#endif
