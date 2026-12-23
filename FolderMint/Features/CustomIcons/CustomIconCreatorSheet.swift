import AppKit
import SwiftUI

struct CustomIconCreatorSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    let initialKind: CustomIconKind
    let initialSourceURL: URL?
    let existingIconToEdit: FolderIcon?
    let suggestedNameOverride: String?
    let subtypeOverride: String?
    var isEmbedded: Bool = false
    var hideHeader: Bool = false
    var onClose: (() -> Void)? = nil
    var onRegenerateAI: (() -> Void)? = nil
    var onSavedIcon: ((FolderIcon, Bool) -> Void)? = nil

    @State private var spec: CustomFolderSpec
    @State private var iconName: String
    @State private var sourceImageURL: URL?
    @State private var sourceCGImage: CGImage?
    @State private var previewImage: NSImage?
    @State private var isDragging = false
    @State private var dragBaseX: CGFloat = 0
    @State private var dragBaseY: CGFloat = 0
    @State private var backdrop: BackdropMode = .dark
    @State private var didInitBackdrop = false
    @State private var isImageDropTargeted = false
    @State private var isSaving = false
    @State private var errorMessage: String?

    @State private var primaryColor = Color(red: 0.310, green: 0.275, blue: 0.898)
    @State private var secondaryColor = Color(red: 0.055, green: 0.647, blue: 0.914)
    @State private var accentColor = Color.white

    enum BackdropMode: CaseIterable { case light, dark, checker }

    private let colorPalettes: [(name: String, primary: UInt32, secondary: UInt32)] = [
        ("Indigo Sky", 0x4F46E5, 0x0EA5E9),
        ("Sunset", 0xF97316, 0xE11D74),
        ("Emerald", 0x10B981, 0x047857),
        ("Slate", 0x475569, 0x1E293B),
        ("Crimson", 0xDC2626, 0x7F1D1D),
        ("Leather", 0x925432, 0x562D18),
        ("Denim", 0x325288, 0x182C50),
        ("Rose Gold", 0xF472B6, 0xA855F7),
    ]

    private let accentPresets: [UInt32] = [0xFFFFFF, 0xFDE68A, 0xBAE6FD, 0x1E293B, 0xFCA5A5, 0xA7F3D0]

    private let curatedSymbols: [String] = [
        "sparkles", "star.fill", "heart.fill", "bolt.fill", "flame.fill", "moon.stars.fill",
        "chevron.left.forwardslash.chevron.right", "terminal", "cpu.fill", "server.rack",
        "cloud.fill", "network", "hammer.fill", "wrench.and.screwdriver.fill",
        "paintbrush.pointed.fill", "camera.fill", "film.fill", "music.note",
        "book.closed.fill", "doc.text.fill", "briefcase.fill", "creditcard.fill",
        "gamecontroller.fill", "leaf.fill", "airplane", "lock.fill", "archivebox.fill", "gift.fill",
    ]

    private let curatedEmojis: [String] = [
        "🚀", "🎨", "🎵", "📸", "🎮", "📚", "💼", "⚡️",
        "🔥", "🌟", "💎", "🧠", "🛠️", "❤️", "✈️", "🎬",
        "🎧", "📁", "🏠", "☕️", "🎄", "🪔", "🌈", "🌙",
    ]

    init(
        initialKind: CustomIconKind = .symbol,
        sourceURL: URL? = nil,
        existingIcon: FolderIcon? = nil,
        suggestedName: String? = nil,
        subtypeOverride: String? = nil,
        isEmbedded: Bool = false,
        hideHeader: Bool = false,
        onClose: (() -> Void)? = nil,
        onRegenerateAI: (() -> Void)? = nil,
        onSavedIcon: ((FolderIcon, Bool) -> Void)? = nil
    ) {
        self.initialKind = initialKind
        self.initialSourceURL = sourceURL
        self.existingIconToEdit = existingIcon
        self.suggestedNameOverride = suggestedName
        self.subtypeOverride = subtypeOverride
        self.isEmbedded = isEmbedded
        self.hideHeader = hideHeader
        self.onClose = onClose
        self.onRegenerateAI = onRegenerateAI
        self.onSavedIcon = onSavedIcon

        var s = CustomFolderSpec()
        s.kind = initialKind
        if initialKind == .image {
            s.scale = subtypeOverride == "AI" ? 1.0 : 1.05
            s.imageMode = subtypeOverride == "AI" ? .folderMask : .folderMask
        } else if initialKind == .leatherPreset {
            s.texture = .leather
        }
        _spec = State(initialValue: s)
        _sourceImageURL = State(initialValue: sourceURL)

        let defaultName: String
        if let existingIcon {
            defaultName = existingIcon.name
        } else if let suggestedName, !suggestedName.isEmpty {
            defaultName = suggestedName
        } else if let sourceURL {
            defaultName = sourceURL.deletingPathExtension().lastPathComponent
        } else {
            defaultName = "My \(initialKind.title) Folder"
        }
        _iconName = State(initialValue: defaultName)
    }

    var body: some View {
        let base = studioLayout
            .modifier(OptionalSheetFrame(isEmbedded: isEmbedded, width: 860, height: 648))
            .navigationTitle(existingIconToEdit == nil ? "Custom Icon Studio" : "Edit Custom Icon")
            .onAppear {
                if !didInitBackdrop {
                    backdrop = colorScheme == .dark ? .dark : .light
                    didInitBackdrop = true
                }
                if let sourceImageURL {
                    loadSourceImage(from: sourceImageURL)
                }
                refreshPreview()
            }
            .onChange(of: spec.kind) { _, newKind in
                if existingIconToEdit == nil && iconName.hasPrefix("My ") && iconName.hasSuffix(" Folder") {
                    iconName = "My \(newKind.title) Folder"
                }
                if newKind == .image, sourceCGImage == nil, let url = sourceImageURL {
                    loadSourceImage(from: url)
                }
                spec.resetTransform()
                dragBaseX = 0
                dragBaseY = 0
                refreshPreview()
            }
        let withStyle = applyStyleObservers(to: base)
        let withContent = applyContentObservers(to: withStyle)
        return applyColorObservers(to: withContent)
    }

    private var studioLayout: some View {
        VStack(spacing: 0) {
            if !hideHeader {
                header
                Divider()
            }
            HStack(spacing: 0) {
                previewColumn
                    .frame(minWidth: isEmbedded ? 420 : 400, idealWidth: isEmbedded ? 480 : 400, maxWidth: isEmbedded ? 540 : 400)
                    .padding(isEmbedded ? 28 : 22)
                Divider()
                controlsColumn
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(22)
            }
            Divider()
            footer
        }
    }

    private func applyStyleObservers<V: View>(to view: V) -> some View {
        view
            .onChange(of: spec.texture) { _, _ in refreshPreview() }
            .onChange(of: spec.useGradient) { _, _ in refreshPreview() }
            .onChange(of: spec.showPaperTab) { _, _ in refreshPreview() }
            .onChange(of: spec.showShadow) { _, _ in refreshPreview() }
            .onChange(of: spec.showMedallion) { _, _ in refreshPreview() }
            .onChange(of: spec.showVignette) { _, _ in refreshPreview() }
    }

    private func applyContentObservers<V: View>(to view: V) -> some View {
        view
            .onChange(of: spec.symbolName) { _, _ in refreshPreview() }
            .onChange(of: spec.emojiText) { _, _ in refreshPreview() }
            .onChange(of: spec.monogramText) { _, _ in refreshPreview() }
            .onChange(of: spec.monogramFont) { _, _ in refreshPreview() }
            .onChange(of: spec.scale) { _, _ in refreshPreview() }
            .onChange(of: spec.rotationDegrees) { _, _ in refreshPreview() }
            .onChange(of: spec.imageMode) { _, _ in refreshPreview() }
            .onChange(of: spec.cornerRadiusRatio) { _, _ in refreshPreview() }
            .onChange(of: spec.badgeScale) { _, _ in refreshPreview() }
    }

    private func applyColorObservers<V: View>(to view: V) -> some View {
        view
            .onChange(of: primaryColor) { _, val in
                if let h = hexFromColor(val) { spec.primaryColorHex = h; refreshPreview() }
            }
            .onChange(of: secondaryColor) { _, val in
                if let h = hexFromColor(val) { spec.secondaryColorHex = h; refreshPreview() }
            }
            .onChange(of: accentColor) { _, val in
                if let h = hexFromColor(val) { spec.accentColorHex = h; refreshPreview() }
            }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            StudioPageHeader(
                title: existingIconToEdit == nil
                    ? (spec.kind == .image ? "Import & Frame Image" : "Custom Icon Studio")
                    : "Edit Custom Icon",
                subtitle: "Choose a style, drag directly on the canvas to position, and inspect live at 32px and 64px.",
                badgeIcon: spec.kind == .image ? "photo.badge.plus" : "wand.and.stars",
                badgeGradient: spec.kind == .image ? [.pink, .purple] : [.indigo, .blue],
                pillText: subtypeOverride == "AI" ? "AI Artwork" : nil,
                pillTint: .purple,
                showBackButton: true,
                onBack: { closeView() }
            ) {
                if spec.kind == .image {
                    Button(sourceCGImage == nil ? "Choose Image…" : "Replace Image…") {
                        pickImageForStudio()
                    }
                    .buttonStyle(.bordered)
                }
            }

            HStack(spacing: 8) {
                ForEach(CustomIconKind.allCases) { kind in
                    Button {
                        withAnimation(.easeInOut(duration: 0.14)) {
                            spec.kind = kind
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: kind.sfSymbol)
                                .font(.caption.weight(.semibold))
                            Text(kind.title)
                                .font(.caption.weight(.semibold))
                        }
                        .padding(.horizontal, 13)
                        .padding(.vertical, 6)
                        .background(
                            Capsule(style: .continuous)
                                .fill(spec.kind == kind ? Color.accentColor : Color.primary.opacity(0.065))
                        )
                        .foregroundStyle(spec.kind == kind ? .white : .primary)
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 14)
        }
    }

    private var previewColumn: some View {
        VStack(spacing: 16) {
            GeometryReader { geo in
                let canvasSize = min(geo.size.width * 0.78, geo.size.height * 0.78, 340)
                ZStack {
                    backdropView
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .strokeBorder(
                                    isImageDropTargeted ? Color.accentColor : Color.primary.opacity(0.08),
                                    style: isImageDropTargeted ? StrokeStyle(lineWidth: 2, dash: [8, 6]) : StrokeStyle(lineWidth: 1)
                                )
                        )

                    if spec.kind == .image && sourceCGImage == nil {
                        VStack(spacing: 14) {
                            ZStack {
                                Circle()
                                    .fill(Color.accentColor.opacity(0.14))
                                    .frame(width: 72, height: 72)
                                Image(systemName: "photo.badge.plus")
                                    .font(.system(size: 30, weight: .medium))
                                    .foregroundStyle(Color.accentColor)
                            }
                            VStack(spacing: 4) {
                                Text("Drop an image here")
                                    .font(.callout.weight(.semibold))
                                Text("PNG, JPEG, or HEIC — framed live at 1024×1024")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Button("Choose Image…") {
                                pickImageForStudio()
                            }
                            .buttonStyle(.borderedProminent)
                        }
                        .padding(24)
                    } else if let previewImage {
                        ZStack {
                            Circle()
                                .fill(
                                    RadialGradient(
                                        colors: [Color.accentColor.opacity(backdrop == .dark ? 0.16 : 0.08), Color.clear],
                                        center: .center,
                                        startRadius: 24,
                                        endRadius: canvasSize * 0.62
                                    )
                                )
                                .frame(width: canvasSize * 1.1, height: canvasSize * 1.1)

                            Image(nsImage: previewImage)
                                .resizable()
                                .interpolation(.high)
                                .aspectRatio(contentMode: .fit)
                                .frame(width: canvasSize, height: canvasSize)
                                .allowsHitTesting(false)
                        }
                    }

                    if isDragging {
                        Path { p in
                            p.move(to: CGPoint(x: geo.size.width / 2, y: 20))
                            p.addLine(to: CGPoint(x: geo.size.width / 2, y: geo.size.height - 20))
                            p.move(to: CGPoint(x: 20, y: geo.size.height / 2))
                            p.addLine(to: CGPoint(x: geo.size.width - 20, y: geo.size.height / 2))
                        }
                        .stroke(Color.accentColor.opacity(0.6), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                        .allowsHitTesting(false)
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { val in
                            if spec.kind == .image && sourceCGImage == nil { return }
                            if !isDragging {
                                isDragging = true
                                dragBaseX = spec.offsetX
                                dragBaseY = spec.offsetY
                            }
                            let divisor = max(200, canvasSize * 0.8)
                            spec.offsetX = max(-0.85, min(0.85, dragBaseX + val.translation.width / divisor))
                            spec.offsetY = max(-0.85, min(0.85, dragBaseY + val.translation.height / divisor))
                            refreshPreview()
                        }
                        .onEnded { _ in
                            isDragging = false
                            dragBaseX = spec.offsetX
                            dragBaseY = spec.offsetY
                        }
                )
                .onDrop(of: [.fileURL], isTargeted: $isImageDropTargeted) { providers in
                    FileDropHelper.extractFileURLs(from: providers) { urls in
                        Task { @MainActor in
                            guard let first = urls.first else { return }
                            spec.kind = .image
                            sourceImageURL = first
                            if existingIconToEdit == nil {
                                iconName = first.deletingPathExtension().lastPathComponent
                            }
                            loadSourceImage(from: first)
                        }
                    }
                    return true
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay(alignment: .topTrailing) {
                HStack(spacing: 4) {
                    backdropButton(.light, icon: "sun.max.fill")
                    backdropButton(.dark, icon: "moon.fill")
                    backdropButton(.checker, icon: "checkerboard.rectangle")
                }
                .padding(12)
            }
            .overlay(alignment: .bottomLeading) {
                if !(spec.kind == .image && sourceCGImage == nil) {
                    HStack(spacing: 5) {
                        Image(systemName: "hand.draw")
                            .font(.system(size: 10))
                        Text("Drag to reposition")
                            .font(.caption2.weight(.medium))
                    }
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(.regularMaterial, in: Capsule())
                    .padding(12)
                    .allowsHitTesting(false)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Finder size preview")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                HStack(spacing: 10) {
                    miniTile(title: "Light 64", size: 48, dark: false)
                    miniTile(title: "Dark 64", size: 48, dark: true)
                    miniTile(title: "32px", size: 28, dark: false)
                    miniTile(title: "32px", size: 28, dark: true)
                }
            }
            .padding(14)
            .studioCard(cornerRadius: 14)
        }
    }

    private func miniTile(title: String, size: CGFloat, dark: Bool) -> some View {
        VStack(spacing: 4) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(dark ? Color(white: 0.14) : Color(white: 0.94))
                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color.primary.opacity(0.08), lineWidth: 1))
                if let previewImage, !(spec.kind == .image && sourceCGImage == nil) {
                    Image(nsImage: previewImage)
                        .resizable()
                        .interpolation(.high)
                        .aspectRatio(contentMode: .fit)
                        .frame(width: size, height: size)
                }
            }
            .frame(height: 64)
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private var backdropView: some View {
        switch backdrop {
        case .light: Color(white: 0.95)
        case .dark: Color(white: 0.12)
        case .checker:
            Canvas { ctx, size in
                let step: CGFloat = 14
                var y: CGFloat = 0; var r = 0
                while y < size.height {
                    var x: CGFloat = 0; var c = 0
                    while x < size.width {
                        ctx.fill(Path(CGRect(x: x, y: y, width: step, height: step)), with: .color((r + c) % 2 == 0 ? Color(white: 0.92) : Color(white: 0.80)))
                        x += step; c += 1
                    }
                    y += step; r += 1
                }
            }
        }
    }

    private func backdropButton(_ mode: BackdropMode, icon: String) -> some View {
        Button { backdrop = mode } label: {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(backdrop == mode ? Color.accentColor : .secondary)
                .padding(6)
                .background(.regularMaterial, in: Circle())
        }
        .buttonStyle(.plain)
    }

    private var controlsColumn: some View {
        ScrollView {
            VStack(spacing: 16) {
                StudioSectionCard(title: "Icon name", stepNumber: 1) {
                    TextField("My Custom Folder", text: $iconName)
                        .textFieldStyle(.plain)
                        .font(.body)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(Color.primary.opacity(0.045))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(Color.primary.opacity(0.10), lineWidth: 1)
                        )
                }

                // Step 2: Type-specific artwork controls
                switch spec.kind {
                case .symbol:
                    StudioSectionCard(title: "Pick symbol", stepNumber: 2, trailingText: "28 curated glyphs") {
                        symbolControls
                    }
                case .emoji:
                    StudioSectionCard(title: "Pick emoji", stepNumber: 2) {
                        emojiControls
                    }
                case .monogram:
                    StudioSectionCard(title: "Monogram label", stepNumber: 2) {
                        monogramControls
                    }
                case .color:
                    EmptyView()
                case .image:
                    StudioSectionCard(title: "Image frame", stepNumber: 2) {
                        imageControls
                    }
                }

                if !(spec.kind == .image && spec.imageMode == .standalone) {
                    StudioSectionCard(
                        title: spec.kind == .image ? "Folder tint" : "Colors & texture",
                        stepNumber: spec.kind == .color ? 2 : 3
                    ) {
                        colorAndTextureControls
                    }
                }

                StudioSectionCard(
                    title: "Transform",
                    stepNumber: (spec.kind == .image && spec.imageMode == .standalone) ? 3 : (spec.kind == .color ? 3 : 4),
                    trailingActionTitle: "Reset",
                    onTrailingAction: {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            spec.resetTransform()
                            dragBaseX = 0
                            dragBaseY = 0
                            refreshPreview()
                        }
                    }
                ) {
                    transformControls
                }

                StudioSectionCard(
                    title: "Finish options",
                    stepNumber: (spec.kind == .image && spec.imageMode == .standalone) ? 4 : (spec.kind == .color ? 4 : 5),
                    trailingText: "Toggle to preview live"
                ) {
                    finishOptionCards
                }

                if let errorMessage {
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.trailing, 4)
        }
    }

    private var symbolControls: some View {
        VStack(alignment: .leading, spacing: 12) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 7), spacing: 8) {
                ForEach(curatedSymbols, id: \.self) { sym in
                    let active = spec.symbolName == sym
                    Button {
                        spec.symbolName = sym
                    } label: {
                        Image(systemName: sym)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(active ? Color.accentColor : .primary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 36)
                            .background(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .fill(active ? Color.accentColor.opacity(0.18) : Color.primary.opacity(0.05))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .strokeBorder(active ? Color.accentColor : Color.primary.opacity(0.06), lineWidth: active ? 1.5 : 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            accentColorRow(label: "Symbol color")
        }
    }

    private var emojiControls: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Emoji")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                TextField("🚀", text: $spec.emojiText)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 84)
                    .multilineTextAlignment(.center)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 8), spacing: 6) {
                ForEach(curatedEmojis, id: \.self) { em in
                    Button {
                        spec.emojiText = em
                    } label: {
                        Text(em)
                            .font(.system(size: 18))
                            .frame(width: 36, height: 32)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(spec.emojiText == em ? Color.accentColor.opacity(0.18) : Color.primary.opacity(0.05))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var monogramControls: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Label (1–4 chars)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    TextField("APP", text: $spec.monogramText)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 110)
                        .onChange(of: spec.monogramText) { _, newValue in
                            if newValue.count > 4 {
                                spec.monogramText = String(newValue.prefix(4))
                            }
                        }
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("Font")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Picker("Font", selection: $spec.monogramFont) {
                        ForEach(CustomMonogramFont.allCases) { f in
                            Text(f.rawValue).tag(f)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                }
            }
            accentColorRow(label: "Text Color")
        }
    }

    private var imageControls: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                ForEach(CustomImageFitMode.allCases) { m in
                    let active = spec.imageMode == m
                    let icon: String = m == .folderMask ? "folder.fill" : (m == .badge ? "square.inset.filled" : "photo")
                    let hint: String = m == .folderMask ? "Edge-to-edge" : (m == .badge ? "Sticker badge" : "Standalone")
                    Button {
                        spec.imageMode = m
                    } label: {
                        VStack(spacing: 5) {
                            Image(systemName: icon)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(active ? Color.accentColor : .secondary)
                            Text(m.title)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.primary)
                            Text(hint)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .fill(active ? Color.accentColor.opacity(0.14) : Color.primary.opacity(0.04))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .strokeBorder(active ? Color.accentColor : Color.primary.opacity(0.08), lineWidth: active ? 1.5 : 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            if spec.imageMode != .folderMask {
                sliderRow(label: "Corners", value: $spec.cornerRadiusRatio, range: 0...0.5, display: "\(Int(spec.cornerRadiusRatio * 200))%")
            }
            if spec.imageMode == .badge {
                sliderRow(label: "Badge", value: $spec.badgeScale, range: 0.35...0.82, display: "\(Int(spec.badgeScale * 100))%")
            }
        }
    }

    private var colorAndTextureControls: some View {
        VStack(alignment: .leading, spacing: 12) {
            if spec.kind != .image {
                HStack(spacing: 8) {
                    ForEach(CustomTextureStyle.allCases) { t in
                        let active = spec.texture == t
                        Button {
                            spec.texture = t
                        } label: {
                            Text(t.rawValue)
                                .font(.caption.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(
                                    Capsule(style: .continuous)
                                        .fill(active ? Color.accentColor : Color.primary.opacity(0.06))
                                )
                                .foregroundStyle(active ? .white : .primary)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 8), spacing: 8) {
                ForEach(colorPalettes, id: \.name) { pal in
                    Button {
                        spec.primaryColorHex = pal.primary
                        spec.secondaryColorHex = pal.secondary
                        primaryColor = colorFromHex(pal.primary)
                        secondaryColor = colorFromHex(pal.secondary)
                        refreshPreview()
                    } label: {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [colorFromHex(pal.primary), colorFromHex(spec.useGradient && spec.kind != .image ? pal.secondary : pal.primary)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 26, height: 26)
                            .overlay(
                                Circle()
                                    .strokeBorder(spec.primaryColorHex == pal.primary ? Color.accentColor : Color.primary.opacity(0.16), lineWidth: spec.primaryColorHex == pal.primary ? 2.5 : 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .help(pal.name)
                }
            }

            HStack(spacing: 16) {
                HStack(spacing: 6) {
                    Text(spec.useGradient && spec.kind != .image ? "Top" : "Tint")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    ColorPicker("", selection: $primaryColor, supportsOpacity: false)
                        .labelsHidden()
                        .frame(width: 34, height: 24)
                }
                if spec.useGradient && spec.kind != .image {
                    HStack(spacing: 6) {
                        Text("Bottom")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        ColorPicker("", selection: $secondaryColor, supportsOpacity: false)
                            .labelsHidden()
                            .frame(width: 34, height: 24)
                    }
                }
                Spacer()
                if spec.kind != .image {
                    Toggle("Gradient", isOn: $spec.useGradient)
                        .toggleStyle(.checkbox)
                        .font(.caption)
                }
            }
        }
    }

    private func accentColorRow(label: String) -> some View {
        HStack(spacing: 8) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            ForEach(accentPresets, id: \.self) { hex in
                Button {
                    spec.accentColorHex = hex
                    accentColor = colorFromHex(hex)
                } label: {
                    Circle()
                        .fill(colorFromHex(hex))
                        .frame(width: 22, height: 22)
                        .overlay(
                            Circle()
                                .strokeBorder(spec.accentColorHex == hex ? Color.accentColor : Color.primary.opacity(0.22), lineWidth: spec.accentColorHex == hex ? 2.5 : 1)
                        )
                }
                .buttonStyle(.plain)
            }
            ColorPicker("", selection: $accentColor, supportsOpacity: false)
                .labelsHidden()
                .frame(width: 34, height: 24)
            Spacer()
        }
    }

    private var finishOptionCards: some View {
        let showPaper = !(spec.kind == .image && spec.imageMode == .standalone)
        let showRing = spec.kind == .symbol || spec.kind == .emoji || spec.kind == .monogram
        return LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 10)], spacing: 10) {
            finishToggleCard(
                title: "Shadow",
                subtitle: "Soft depth",
                symbol: "shadow",
                isOn: $spec.showShadow
            )
            if showPaper {
                finishToggleCard(
                    title: "Paper tab",
                    subtitle: "Top sheet",
                    symbol: "doc.on.doc",
                    isOn: $spec.showPaperTab
                )
            }
            if showRing {
                finishToggleCard(
                    title: "Ring",
                    subtitle: "Glass halo",
                    symbol: "circle.circle",
                    isOn: $spec.showMedallion
                )
            }
            finishToggleCard(
                title: "Vignette",
                subtitle: "Edge fade",
                symbol: "circle.dashed",
                isOn: $spec.showVignette
            )
        }
    }

    private func finishToggleCard(title: String, subtitle: String, symbol: String, isOn: Binding<Bool>) -> some View {
        let active = isOn.wrappedValue
        return Button {
            withAnimation(.easeInOut(duration: 0.14)) {
                isOn.wrappedValue.toggle()
            }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: symbol)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(active ? Color.accentColor : .secondary)
                    .frame(width: 28, height: 28)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(active ? Color.accentColor.opacity(0.18) : Color.primary.opacity(0.06))
                    )

                VStack(alignment: .leading, spacing: 1) {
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

                Image(systemName: active ? "checkmark.circle.fill" : "circle")
                    .font(.caption)
                    .foregroundStyle(active ? Color.accentColor : Color.secondary.opacity(0.45))
            }
            .padding(10)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(active ? Color.accentColor.opacity(0.11) : Color.primary.opacity(0.035))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(active ? Color.accentColor : Color.primary.opacity(0.08), lineWidth: active ? 1.5 : 1)
            )
        }
        .buttonStyle(.plain)
    }

    private var transformControls: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "plus.magnifyingglass")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 18)
                Text("Zoom")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .frame(width: 44, alignment: .leading)
                Slider(value: $spec.scale, in: 0.4...3.0)
                Text("\(Int(spec.scale * 100))%")
                    .font(.caption2.monospacedDigit().weight(.semibold))
                    .foregroundStyle(.primary)
                    .frame(width: 44)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Color.primary.opacity(0.08)))
            }

            HStack(spacing: 10) {
                Image(systemName: "rotate.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 18)
                Text("Rotate")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .frame(width: 44, alignment: .leading)
                Slider(value: $spec.rotationDegrees, in: -180...180)
                Text("\(Int(spec.rotationDegrees))°")
                    .font(.caption2.monospacedDigit().weight(.semibold))
                    .foregroundStyle(.primary)
                    .frame(width: 44)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Color.primary.opacity(0.08)))
                HStack(spacing: 4) {
                    Button { spec.rotationDegrees = normalizeAngle(spec.rotationDegrees - 90) } label: {
                        Image(systemName: "rotate.left")
                            .font(.caption)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .help("Rotate 90° left")

                    Button { spec.rotationDegrees = normalizeAngle(spec.rotationDegrees + 90) } label: {
                        Image(systemName: "rotate.right")
                            .font(.caption)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .help("Rotate 90° right")
                }
            }
        }
    }

    private func sliderRow(label: String, value: Binding<CGFloat>, range: ClosedRange<CGFloat>, display: String) -> some View {
        HStack(spacing: 8) {
            Text(label).font(.caption).foregroundStyle(.secondary).frame(width: 52, alignment: .leading)
            Slider(value: value, in: range)
            Text(display).font(.caption.monospacedDigit()).foregroundStyle(.secondary).frame(width: 40, alignment: .trailing)
        }
    }

    private func sliderRow(label: String, value: Binding<Double>, range: ClosedRange<Double>, display: String) -> some View {
        HStack(spacing: 8) {
            Text(label).font(.caption).foregroundStyle(.secondary).frame(width: 52, alignment: .leading)
            Slider(value: value, in: range)
            Text(display).font(.caption.monospacedDigit()).foregroundStyle(.secondary).frame(width: 40, alignment: .trailing)
        }
    }

    private func closeView() {
        if let onClose {
            onClose()
        } else {
            dismiss()
        }
    }

    private var footer: some View {
        StudioFooterBar(
            statusIcon: (spec.kind == .image && sourceCGImage == nil) ? "photo" : "checkmark.circle.fill",
            statusText: (spec.kind == .image && sourceCGImage == nil)
                ? "Drop a PNG, JPEG, or HEIC onto the canvas or click Choose Image…"
                : "Saves as a crisp 1024×1024 transparent PNG in your Custom Icons library.",
            statusTint: (spec.kind == .image && sourceCGImage == nil) ? .secondary : .green
        ) {
            if let onRegenerateAI {
                Button {
                    onRegenerateAI()
                } label: {
                    Label("Regenerate", systemImage: "arrow.clockwise")
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
            }

            Button("Save to Library") {
                saveCustomIcon(openApplyAfter: false)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .disabled(isSaving || (spec.kind == .image && sourceCGImage == nil))

            Button {
                saveCustomIcon(openApplyAfter: true)
            } label: {
                if isSaving { ProgressView().controlSize(.small) }
                else { Text(onSavedIcon != nil ? "Save & Continue →" : (existingIconToEdit == nil ? "Save & Apply…" : "Save Changes")) }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .keyboardShortcut(.defaultAction)
            .disabled(isSaving || (spec.kind == .image && sourceCGImage == nil))
        }
    }

    private func pickImageForStudio() {
        guard let url = appState.folderManager.pickImage() else { return }
        sourceImageURL = url
        if existingIconToEdit == nil {
            iconName = url.deletingPathExtension().lastPathComponent
        }
        loadSourceImage(from: url)
    }

    private func loadSourceImage(from url: URL) {
        errorMessage = nil
        if let ns = ThumbnailCache.loadDownsampledImage(from: url, maxPixelSize: 1024),
           let cg = ns.cgImage(forProposedRect: nil, context: nil, hints: nil) {
            sourceCGImage = cg
            refreshPreview()
        } else {
            errorMessage = FolderMintError.corruptImage(url.lastPathComponent).localizedDescription
        }
    }

    private func refreshPreview() {
        if spec.kind == .image && sourceCGImage == nil {
            previewImage = nil
            return
        }
        if let rendered = try? CustomIconRenderer.render(spec: spec, sourceImage: sourceCGImage, canvasSize: 512) {
            previewImage = NSImage(cgImage: rendered, size: NSSize(width: 512, height: 512))
        }
    }

    private func saveCustomIcon(openApplyAfter: Bool) {
        isSaving = true
        errorMessage = nil
        let currentSpec = spec
        let name = iconName
        let url = sourceImageURL
        let importsDir = appState.repository.storagePaths.importsURL
        let existing = existingIconToEdit

        Task { @MainActor in
            do {
                let saved = try await Task.detached(priority: .userInitiated) {
                    try CustomIconRenderer.saveCustomFolderPNG(
                        spec: currentSpec,
                        sourceImageURL: url,
                        outputDirectory: importsDir,
                        preferredName: name
                    )
                }.value

                if let existing {
                    let oldPath = existing.imagePath
                    existing.name = saved.displayName
                    existing.imagePath = saved.savedURL.path
                    existing.customSubtype = currentSpec.kind.rawValue
                    try? appState.repository.modelContext.save()
                    if oldPath != saved.savedURL.path {
                        try? FileManager.default.removeItem(atPath: oldPath)
                    }
                    ThumbnailCache.shared.clearAll()
                    appState.reloadAll()
                    appState.showToast("Updated “\(existing.name)”")
                    isSaving = false
                    closeView()
                } else {
                    let created = appState.repository.addCustomIcon(
                        name: saved.displayName,
                        subtype: subtypeOverride ?? currentSpec.kind.rawValue,
                        savedURL: saved.savedURL
                    )
                    ThumbnailCache.shared.clearAll()
                    appState.reloadAll()
                    appState.showToast("Created “\(created.name)”")
                    isSaving = false
                    if let onSavedIcon {
                        onSavedIcon(created, openApplyAfter)
                    } else if openApplyAfter {
                        appState.presentPreview(for: created)
                    } else {
                        appState.selectedSection = .customIcons
                        closeView()
                    }
                }
            } catch {
                errorMessage = error.localizedDescription
                isSaving = false
            }
        }
    }

    private func normalizeAngle(_ angle: Double) -> Double {
        var a = angle.truncatingRemainder(dividingBy: 360)
        if a > 180 { a -= 360 }
        if a < -180 { a += 360 }
        return a
    }

    private func colorFromHex(_ hex: UInt32) -> Color {
        Color(red: Double((hex >> 16) & 0xFF) / 255.0, green: Double((hex >> 8) & 0xFF) / 255.0, blue: Double(hex & 0xFF) / 255.0)
    }

    private func hexFromColor(_ color: Color) -> UInt32? {
        guard let ns = NSColor(color).usingColorSpace(.sRGB) else { return nil }
        let r = UInt32(max(0, min(255, Int((ns.redComponent * 255).rounded()))))
        let g = UInt32(max(0, min(255, Int((ns.greenComponent * 255).rounded()))))
        let b = UInt32(max(0, min(255, Int((ns.blueComponent * 255).rounded()))))
        return (r << 16) | (g << 8) | b
    }
}

private extension CustomIconKind {
    static let leatherPreset = CustomIconKind.color
}
