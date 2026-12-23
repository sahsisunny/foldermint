import SwiftUI

struct ApplyPreviewSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    var isEmbedded: Bool = false
    var hideHeader: Bool = false
    var onClose: (() -> Void)? = nil

    @State private var selectedIcon: FolderIcon
    @State private var selectedFolders: [SelectedFolder]
    @State private var switcherCategory: String
    @State private var previewOnDark = true
    @State private var previewZoom: CGFloat = 1.0
    @State private var pinchBaseZoom: CGFloat = 1.0
    @State private var didInitBackdrop = false
    @State private var isDropTargeted = false

    @State private var isApplying = false
    @State private var applyProgress: Double = 0
    @State private var results: [FolderActionResult]? = nil
    @State private var animateResults = false

    init(
        initialIcon: FolderIcon,
        initialFolders: [SelectedFolder],
        isEmbedded: Bool = false,
        hideHeader: Bool = false,
        onClose: (() -> Void)? = nil
    ) {
        self.isEmbedded = isEmbedded
        self.hideHeader = hideHeader
        self.onClose = onClose
        _selectedIcon = State(initialValue: initialIcon)
        _selectedFolders = State(initialValue: initialFolders)
        _switcherCategory = State(initialValue: initialIcon.category)
    }

    private func closeView() {
        if let onClose {
            onClose()
        } else {
            dismiss()
        }
    }

    private var switcherCategories: [String] {
        let available = appState.availableCategories
        return available.filter { cat in
            cat == "All" || appState.icons.contains(where: { $0.category == cat })
        }
    }

    private var switcherIcons: [FolderIcon] {
        if switcherCategory == "All" {
            return appState.icons
        }
        return appState.icons.filter { $0.category == switcherCategory }
    }

    private var validFolderCount: Int {
        selectedFolders.filter(\.isValid).count
    }

    var body: some View {
        VStack(spacing: 0) {
            if !hideHeader {
                StudioPageHeader(
                    title: results == nil ? "Preview & Apply" : "Results",
                    subtitle: "\(selectedIcon.name) · \(selectedIcon.category) — preview changes before touching any folder.",
                    badgeIcon: results == nil ? "folder.badge.plus" : "checkmark.seal.fill",
                    badgeGradient: results == nil ? [.blue, .indigo] : [.green, .teal],
                    showBackButton: results == nil,
                    onBack: { closeView() }
                ) {
                    Button {
                        appState.toggleFavorite(selectedIcon)
                    } label: {
                        Image(systemName: selectedIcon.isFavorite ? "heart.fill" : "heart")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(selectedIcon.isFavorite ? .pink : .secondary)
                            .frame(width: 20, height: 20)
                    }
                    .studioGlassCircleButton()
                    .tint(selectedIcon.isFavorite ? .pink : nil)
                    .help(selectedIcon.isFavorite ? "Remove from Favourites" : "Add to Favourites")
                }

                Divider()
            }

            if let results {
                resultsBody(results)
            } else {
                editorBody
            }

            Divider()

            footerBar
        }
        .modifier(OptionalSheetFrame(isEmbedded: isEmbedded, width: 840, height: 590))
        .navigationTitle(results == nil ? "Preview & Apply" : "Results")
        .onAppear {
            if !didInitBackdrop {
                previewOnDark = colorScheme == .dark
                didInitBackdrop = true
            }
        }
    }

    private var editorBody: some View {
        HStack(spacing: 0) {
            // Left preview studio stage + Step 1 switcher card
            VStack(spacing: 16) {
                GeometryReader { geo in
                    let baseIconSize = max(210, min(geo.size.width * 0.60, geo.size.height * 0.60, 310))
                    let effectiveSize = baseIconSize * previewZoom

                    ZStack {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(
                                previewOnDark
                                    ? LinearGradient(colors: [Color(white: 0.13), Color(white: 0.09)], startPoint: .topLeading, endPoint: .bottomTrailing)
                                    : LinearGradient(colors: [Color(white: 0.96), Color(white: 0.92)], startPoint: .topLeading, endPoint: .bottomTrailing)
                            )

                        VStack(spacing: 14) {
                            ZStack {
                                Circle()
                                    .fill(
                                        RadialGradient(
                                            colors: [Color.accentColor.opacity(previewOnDark ? 0.20 : 0.09), Color.clear],
                                            center: .center,
                                            startRadius: 24,
                                            endRadius: baseIconSize * 0.70
                                        )
                                    )
                                    .frame(width: effectiveSize * 1.25, height: effectiveSize * 1.25)

                                LocalThumbnailImage(url: appState.iconURL(for: selectedIcon), maxPixelSize: 768)
                                    .frame(width: effectiveSize, height: effectiveSize)
                                    .shadow(color: .black.opacity(previewOnDark ? 0.44 : 0.16), radius: 22, y: 12)
                                    .animation(.spring(response: 0.28, dampingFraction: 0.76), value: previewZoom)
                            }
                            .frame(maxHeight: geo.size.height * 0.74)

                            Text(selectedFolders.first?.name ?? "My Project")
                                .font(.callout.weight(.medium))
                                .foregroundStyle(previewOnDark ? .white : .black)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 4)
                                .background(
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .fill(previewOnDark ? Color.white.opacity(0.11) : Color.black.opacity(0.06))
                                )
                                .lineLimit(1)
                        }
                        .padding(.bottom, 16)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                    )
                    .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .gesture(
                        MagnificationGesture()
                            .onChanged { value in
                                previewZoom = max(0.5, min(2.0, pinchBaseZoom * value))
                            }
                            .onEnded { _ in
                                pinchBaseZoom = previewZoom
                            }
                    )
                }
                .overlay {
                    StudioGlassContainer(spacing: 8) {
                        VStack(alignment: .trailing) {
                            Button {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    previewOnDark.toggle()
                                }
                            } label: {
                                Image(systemName: previewOnDark ? "sun.max.fill" : "moon.fill")
                                    .font(.caption)
                                    .foregroundStyle(previewOnDark ? .yellow : .secondary)
                                    .padding(8)
                                    .contentShape(Circle())
                            }
                            .buttonStyle(.plain)
                            .studioGlassSurface(in: Circle(), interactive: true)
                            .help("Switch light/dark preview backdrop")

                            Spacer()

                            HStack(spacing: 2) {
                                Button {
                                    withAnimation(.spring(response: 0.24, dampingFraction: 0.8)) {
                                        previewZoom = max(0.5, (previewZoom - 0.2).rounded(toPlaces: 2))
                                        pinchBaseZoom = previewZoom
                                    }
                                } label: {
                                    Image(systemName: "minus")
                                        .font(.system(size: 10, weight: .bold))
                                        .frame(width: 24, height: 24)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .disabled(previewZoom <= 0.51)
                                .help("Zoom out")

                                Button {
                                    withAnimation(.spring(response: 0.24, dampingFraction: 0.8)) {
                                        previewZoom = 1.0
                                        pinchBaseZoom = 1.0
                                    }
                                } label: {
                                    Text("\(Int((previewZoom * 100).rounded()))%")
                                        .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                                        .frame(width: 40, height: 24)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .help("Reset zoom to 100%")

                                Button {
                                    withAnimation(.spring(response: 0.24, dampingFraction: 0.8)) {
                                        previewZoom = min(2.0, (previewZoom + 0.2).rounded(toPlaces: 2))
                                        pinchBaseZoom = previewZoom
                                    }
                                } label: {
                                    Image(systemName: "plus")
                                        .font(.system(size: 10, weight: .bold))
                                        .frame(width: 24, height: 24)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .disabled(previewZoom >= 1.99)
                                .help("Zoom in")
                            }
                            .padding(.horizontal, 4)
                            .studioGlassSurface(in: Capsule(style: .continuous), interactive: true)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
                        .padding(14)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                // Step 1 card: Category-filtered icon switcher
                StudioSectionCard(title: "Change icon", stepNumber: 1, trailingText: "\(switcherIcons.count) icons") {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 8) {
                            // Scrollable category pills
                            ScrollViewReader { catProxy in
                                StudioFilterPillBar(
                                    items: switcherCategories,
                                    selection: $switcherCategory,
                                    title: { $0 },
                                    scrollable: true,
                                    spacing: 6,
                                    horizontalPadding: 10,
                                    verticalPadding: 4
                                )
                                .onAppear {
                                    catProxy.scrollTo(switcherCategory, anchor: .center)
                                }
                            }

                            StudioGlassContainer(spacing: 4) {
                                HStack(spacing: 4) {
                                    Button {
                                        stepSelectedIcon(by: -1)
                                    } label: {
                                        Image(systemName: "chevron.left")
                                            .font(.system(size: 10, weight: .semibold))
                                            .frame(width: 14, height: 14)
                                    }
                                    .studioGlassCircleButton()
                                    .controlSize(.small)
                                    .disabled(switcherIcons.count <= 1)

                                    Button {
                                        stepSelectedIcon(by: 1)
                                    } label: {
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 10, weight: .semibold))
                                            .frame(width: 14, height: 14)
                                    }
                                    .studioGlassCircleButton()
                                    .controlSize(.small)
                                    .disabled(switcherIcons.count <= 1)
                                }
                            }
                        }

                        // Scrollable filtered icon thumbnails with labels
                        ScrollViewReader { iconProxy in
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(switcherIcons) { icon in
                                        Button {
                                            selectedIcon = icon
                                        } label: {
                                            VStack(spacing: 4) {
                                                LocalThumbnailImage(url: appState.iconURL(for: icon), maxPixelSize: 96)
                                                    .frame(width: 44, height: 44)
                                                    .padding(4)
                                                    .background(
                                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                            .fill(selectedIcon.id == icon.id ? Color.accentColor.opacity(0.16) : Color.primary.opacity(0.04))
                                                    )
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                            .strokeBorder(selectedIcon.id == icon.id ? Color.accentColor : Color.primary.opacity(0.06), lineWidth: selectedIcon.id == icon.id ? 2 : 1)
                                                    )
                                                Text(icon.name)
                                                    .font(.system(size: 9.5, weight: selectedIcon.id == icon.id ? .semibold : .regular))
                                                    .foregroundStyle(selectedIcon.id == icon.id ? Color.accentColor : .secondary)
                                                    .lineLimit(1)
                                                    .frame(width: 56)
                                            }
                                        }
                                        .buttonStyle(.plain)
                                        .id(icon.id)
                                        .help("\(icon.name) · \(icon.category)")
                                    }
                                }
                                .padding(.vertical, 2)
                            }
                            .onAppear {
                                iconProxy.scrollTo(selectedIcon.id, anchor: .center)
                            }
                            .onChange(of: selectedIcon.id) { _, newID in
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    iconProxy.scrollTo(newID, anchor: .center)
                                }
                            }
                            .onChange(of: switcherCategory) { _, _ in
                                if let first = switcherIcons.first, !switcherIcons.contains(where: { $0.id == selectedIcon.id }) {
                                    iconProxy.scrollTo(first.id, anchor: .leading)
                                } else {
                                    iconProxy.scrollTo(selectedIcon.id, anchor: .center)
                                }
                            }
                        }
                    }
                }
            }
            .padding(24)
            .frame(minWidth: isEmbedded ? 420 : 416, idealWidth: isEmbedded ? 520 : 416, maxWidth: isEmbedded ? 580 : 416)

            Divider()

            // Right target folders panel inside matching StudioSectionCard
            VStack(spacing: 16) {
                StudioSectionCard(
                    title: "Target folders",
                    stepNumber: 2,
                    trailingText: selectedFolders.isEmpty ? nil : "\(validFolderCount) ready"
                ) {
                    VStack(spacing: 12) {
                        HStack {
                            Text("Add one or many folders — existing custom icons are backed up automatically.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Button("Choose Folders…") {
                                addFolders(appState.folderManager.pickFolders(allowMultiple: true))
                            }
                            .studioGlassButton()
                            .controlSize(.small)
                        }

                        if selectedFolders.isEmpty {
                            dropZoneEmpty
                        } else {
                            ScrollView {
                                VStack(spacing: 8) {
                                    ForEach(selectedFolders) { folder in
                                        folderItemRow(folder)
                                    }
                                }
                            }
                            .studioSoftScrollEdgeEffect(for: [.top, .bottom])
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .padding(8)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(isDropTargeted ? Color.accentColor.opacity(0.08) : Color.primary.opacity(0.03))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(
                                        isDropTargeted ? Color.accentColor : Color.primary.opacity(0.08),
                                        style: isDropTargeted ? StrokeStyle(lineWidth: 1.5, dash: [5, 4]) : StrokeStyle(lineWidth: 1)
                                    )
                            )
                            .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
                                FileDropHelper.extractFileURLs(from: providers) { urls in
                                    Task { @MainActor in
                                        addFolders(urls)
                                    }
                                }
                                return true
                            }
                        }

                        if isApplying {
                            VStack(alignment: .leading, spacing: 4) {
                                ProgressView(value: applyProgress)
                                Text("Applying icon to folders…")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .frame(maxHeight: .infinity)
                }
                .frame(maxHeight: .infinity)
            }
            .padding(24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var dropZoneEmpty: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color.accentColor.opacity(isDropTargeted ? 0.22 : 0.12))
                    .frame(width: 68, height: 68)
                Image(systemName: "folder.badge.plus")
                    .font(.system(size: 28, weight: .medium))
                    .foregroundStyle(Color.accentColor)
            }
            VStack(spacing: 4) {
                Text("Drop one or more folders here")
                    .font(.callout.weight(.semibold))
                Text("Drag directly from Finder, or pick them below.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Button("Choose Folders…") {
                addFolders(appState.folderManager.pickFolders(allowMultiple: true))
            }
            .studioGlassProminentButton()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(isDropTargeted ? Color.accentColor.opacity(0.08) : Color.primary.opacity(0.025))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(
                    isDropTargeted ? Color.accentColor : Color.primary.opacity(0.14),
                    style: StrokeStyle(lineWidth: 1.5, dash: [7, 5])
                )
        )
        .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
            FileDropHelper.extractFileURLs(from: providers) { urls in
                Task { @MainActor in
                    addFolders(urls)
                }
            }
            return true
        }
    }

    private func folderItemRow(_ folder: SelectedFolder) -> some View {
        HStack(spacing: 10) {
            Image(systemName: folder.isValid ? "folder.fill" : "exclamationmark.triangle.fill")
                .foregroundStyle(folder.isValid ? Color.accentColor : .red)
                .font(.system(size: 16))

            VStack(alignment: .leading, spacing: 2) {
                Text(folder.name)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                Text(folder.validationMessage ?? folder.path)
                    .font(.caption2)
                    .foregroundStyle(folder.isValid ? AnyShapeStyle(.secondary) : AnyShapeStyle(.red))
                    .lineLimit(2)
                    .truncationMode(.middle)
            }

            Spacer()

            Button {
                selectedFolders.removeAll { $0.id == folder.id }
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.tertiary)
            }
            .buttonStyle(.plain)
            .help("Remove folder")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(.background)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(folder.isValid ? Color.primary.opacity(0.08) : Color.red.opacity(0.35), lineWidth: 1)
        )
    }

    private func resultsBody(_ results: [FolderActionResult]) -> some View {
        let ok = results.filter(\.succeeded).count
        let failed = results.count - ok
        let isAllSuccess = failed == 0 && ok > 0
        let accent: Color = isAllSuccess ? .green : (ok == 0 ? .red : .orange)
        let headline: String = {
            if isAllSuccess {
                return results.count == 1 ? "Icon applied!" : "Applied to \(ok) folders!"
            }
            return ok == 0
                ? "Couldn’t apply icon"
                : "Applied to \(ok) of \(results.count) folders"
        }()
        let subtitle: String = {
            if isAllSuccess {
                return "Finder now shows “\(selectedIcon.name)”. Original icon backup saved locally so you can restore anytime."
            }
            return "Failed folders created no record. Review the details below."
        }()

        return ScrollView {
            VStack(spacing: 18) {
                // Modern hero celebration banner
                VStack(spacing: 14) {
                    ZStack(alignment: .bottomTrailing) {
                        ZStack {
                            Circle()
                                .fill(
                                    RadialGradient(
                                        colors: [accent.opacity(0.24), accent.opacity(0.0)],
                                        center: .center,
                                        startRadius: 18,
                                        endRadius: 84
                                    )
                                )
                                .frame(width: 150, height: 150)

                            LocalThumbnailImage(url: appState.iconURL(for: selectedIcon), maxPixelSize: 512)
                                .frame(width: 112, height: 112)
                                .shadow(color: .black.opacity(0.16), radius: 14, y: 8)
                        }
                        .scaleEffect(animateResults ? 1.0 : 0.86)
                        .animation(.spring(response: 0.42, dampingFraction: 0.68), value: animateResults)

                        ZStack {
                            Circle()
                                .fill(.background)
                                .frame(width: 34, height: 34)
                                .shadow(color: .black.opacity(0.14), radius: 6, y: 2)
                            Image(systemName: isAllSuccess ? "checkmark.circle.fill" : (ok == 0 ? "xmark.circle.fill" : "exclamationmark.triangle.fill"))
                                .font(.system(size: 26, weight: .semibold))
                                .foregroundStyle(accent)
                        }
                        .offset(x: -10, y: -10)
                        .scaleEffect(animateResults ? 1.0 : 0.4)
                        .animation(.spring(response: 0.48, dampingFraction: 0.62).delay(0.08), value: animateResults)
                    }

                    VStack(spacing: 5) {
                        Text(headline)
                            .font(.title2.weight(.bold))
                        Text(subtitle)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 460)
                    }

                    HStack(spacing: 8) {
                        PillBadge(text: "\(ok) Applied", symbol: "checkmark", tint: .green)
                        if failed > 0 {
                            PillBadge(text: "\(failed) Failed", symbol: "xmark", tint: .red)
                        }
                        PillBadge(text: "Backup saved locally", symbol: "shield.checkered", tint: .secondary)
                    }
                }
                .padding(.vertical, 22)
                .padding(.horizontal, 20)
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [accent.opacity(0.10), Color.primary.opacity(0.025)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(accent.opacity(0.22), lineWidth: 1)
                )

                // Per-folder result cards
                VStack(alignment: .leading, spacing: 10) {
                    Text(results.count == 1 ? "UPDATED FOLDER" : "UPDATED FOLDERS (\(results.count))")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 4)

                    ForEach(Array(results.enumerated()), id: \.element.id) { index, result in
                        resultCard(result)
                            .opacity(animateResults ? 1 : 0)
                            .offset(y: animateResults ? 0 : 8)
                            .animation(.easeOut(duration: 0.28).delay(0.06 + Double(min(index, 8)) * 0.04), value: animateResults)
                    }
                }
            }
            .padding(24)
        }
        .studioSoftScrollEdgeEffect(for: [.top, .bottom])
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            animateResults = true
        }
    }

    private func resultCard(_ result: FolderActionResult) -> some View {
        HStack(spacing: 14) {
            ZStack(alignment: .bottomTrailing) {
                if result.succeeded {
                    LocalThumbnailImage(url: appState.iconURL(for: selectedIcon), maxPixelSize: 128)
                        .frame(width: 46, height: 46)
                } else {
                    Image(systemName: "folder.fill.badge.questionmark")
                        .font(.system(size: 28))
                        .foregroundStyle(.red.opacity(0.8))
                        .frame(width: 46, height: 46)
                }
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text(result.folderName)
                        .font(.callout.weight(.semibold))
                        .lineLimit(1)
                    PillBadge(
                        text: result.succeeded ? "Applied" : "Failed",
                        symbol: result.succeeded ? "checkmark" : "xmark",
                        tint: result.succeeded ? .green : .red
                    )
                }
                Text(result.succeeded ? result.folderPath.replacingOccurrences(of: FileManager.default.homeDirectoryForCurrentUser.path, with: "~") : result.message)
                    .font(.caption)
                    .foregroundStyle(result.succeeded ? AnyShapeStyle(.secondary) : AnyShapeStyle(.red))
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer()

            if result.succeeded && !result.folderPath.isEmpty {
                Button {
                    appState.folderManager.revealInFinder(URL(fileURLWithPath: result.folderPath))
                } label: {
                    Label("Finder", systemImage: "arrow.up.forward.app")
                        .font(.caption.weight(.medium))
                }
                .studioGlassButton()
                .help("Reveal in Finder")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .studioCard(cornerRadius: 14)
    }

    private var footerBar: some View {
        Group {
            if results != nil {
                StudioFooterBar(
                    statusIcon: "checkmark.circle.fill",
                    statusText: "Your originals are safely backed up on this Mac.",
                    statusTint: .green
                ) {
                    StudioGlassContainer(spacing: 10) {
                        HStack(spacing: 10) {
                            Button("Open My Folders") {
                                appState.selectedSection = .myFolders
                                closeView()
                            }
                            .studioGlassButton()
                            .controlSize(.large)

                            Button("Apply to More") {
                                animateResults = false
                                selectedFolders = []
                                results = nil
                            }
                            .studioGlassButton()
                            .controlSize(.large)

                            Button("Done") {
                                closeView()
                            }
                            .studioGlassProminentButton()
                            .controlSize(.large)
                            .keyboardShortcut(.defaultAction)
                        }
                    }
                }
            } else {
                let needsPackDownload = appState.needsDownload(for: selectedIcon)
                let targetPack = appState.pack(for: selectedIcon)
                let dlState = targetPack.map { appState.packDownloadManager.state(for: $0) }
                let sizeLabel = targetPack?.downloadSizeBytes.map { PackDownloadManager.formatBytes(Int64($0)) } ?? ""

                StudioFooterBar(
                    statusIcon: needsPackDownload
                        ? "icloud.and.arrow.down"
                        : (validFolderCount > 0 ? "folder.fill.badge.gearshape" : "hand.draw"),
                    statusText: needsPackDownload
                        ? "Previewing lightweight thumbnail — download \(selectedIcon.category)\(sizeLabel.isEmpty ? "" : " (\(sizeLabel))") from GitHub to apply full 1024×1024."
                        : (validFolderCount > 0
                            ? "\(validFolderCount) \(validFolderCount == 1 ? "folder" : "folders") ready — existing custom icons are backed up automatically."
                            : "Add or drop one or more folders on the right to preview & apply."),
                    statusTint: needsPackDownload ? .teal : (validFolderCount > 0 ? Color.accentColor : .secondary)
                ) {
                    StudioGlassContainer(spacing: 10) {
                        HStack(spacing: 10) {
                            if needsPackDownload, let targetPack {
                                if case .downloading(let progress) = dlState {
                                    HStack(spacing: 8) {
                                        ProgressView(value: progress)
                                            .frame(width: 120)
                                        Text("\(Int(progress * 100))%")
                                            .font(.caption.monospacedDigit())
                                    }
                                } else {
                                    Button {
                                        Task {
                                            let ok = await appState.downloadPack(for: selectedIcon)
                                            if ok && validFolderCount > 0 {
                                                runApply()
                                            }
                                        }
                                    } label: {
                                        Label(
                                            validFolderCount > 0
                                                ? "Download \(targetPack.name)\(sizeLabel.isEmpty ? "" : " (\(sizeLabel))") & Apply"
                                                : "Download \(targetPack.name)\(sizeLabel.isEmpty ? "" : " (\(sizeLabel))")",
                                            systemImage: "icloud.and.arrow.down"
                                        )
                                        .padding(.horizontal, 4)
                                    }
                                    .studioGlassProminentButton()
                                    .controlSize(.large)
                                }
                            } else {
                                Button {
                                    runApply()
                                } label: {
                                    Text(validFolderCount > 1 ? "Apply to \(validFolderCount) Folders" : "Apply Icon")
                                        .padding(.horizontal, 6)
                                }
                                .studioGlassProminentButton()
                                .controlSize(.large)
                                .keyboardShortcut(.defaultAction)
                                .disabled(validFolderCount == 0 || isApplying)
                            }
                        }
                    }
                }
            }
        }
    }

    private func stepSelectedIcon(by delta: Int) {
        let list = switcherIcons
        guard !list.isEmpty else { return }
        if let idx = list.firstIndex(where: { $0.id == selectedIcon.id }) {
            let next = (idx + delta + list.count) % list.count
            selectedIcon = list[next]
        } else {
            selectedIcon = list[0]
        }
    }

    private func addFolders(_ urls: [URL]) {
        let validated = appState.folderManager.validateSelection(urls)
        var existingPaths = Set(selectedFolders.map(\.path))
        for item in validated where existingPaths.insert(item.path).inserted {
            selectedFolders.append(item)
        }
    }

    private func runApply() {
        isApplying = true
        applyProgress = 0.08
        let targets = selectedFolders
        let icon = selectedIcon

        Task { @MainActor in
            var aggregated: [FolderActionResult] = []
            for (index, folder) in targets.enumerated() {
                let single = await appState.apply(icon: icon, to: [folder])
                aggregated.append(contentsOf: single)
                applyProgress = Double(index + 1) / Double(max(1, targets.count))
            }
            isApplying = false
            animateResults = false
            results = aggregated
            if aggregated.allSatisfy(\.succeeded) && !aggregated.isEmpty {
                appState.showToast("Updated \(aggregated.count) \(aggregated.count == 1 ? "folder" : "folders")")
            }
        }
    }
}

private extension CGFloat {
    func rounded(toPlaces places: Int) -> CGFloat {
        let divisor = pow(10.0, CGFloat(places))
        return (self * divisor).rounded() / divisor
    }
}
