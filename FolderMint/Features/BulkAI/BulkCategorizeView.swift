import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct BulkCategorizeView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    var isEmbedded: Bool = true
    var onClose: (() -> Void)? = nil

    // Ephemeral UI-only state; all scan/review/apply workflow state lives in `appState.bulkSort`
    // so tasks continue seamlessly when switching pages.
    @State private var isDropTargeted = false
    @State private var pickerTarget: IconPickerTarget? = nil
    @State private var categoryPreviews: [String: NSImage] = [:]
    @State private var presetPreviews: [String: NSImage] = [:]
    @State private var animateResults = false

    private var session: BulkSortSession { appState.bulkSort }

    private enum IconPickerTarget: Identifiable {
        case folder(String)
        case category(BulkFolderCategory)

        var id: String {
            switch self {
            case .folder(let path): return "folder-\(path)"
            case .category(let cat): return "category-\(cat.rawValue)"
            }
        }
    }

    private let workflowSteps: [StudioStepperBar.Step] = [
        .init(id: 1, title: "Scan", icon: "folder.badge.magnifyingglass"),
        .init(id: 2, title: "Review", icon: "checklist"),
        .init(id: 3, title: "Results", icon: "checkmark.seal"),
    ]

    private var headerSubtitle: String {
        switch session.currentStep {
        case 1: return "Pick a parent folder — analyzes only first-level subfolders, never nested folders."
        case 2: return "Review AI categories, swap icons per category or folder, then apply safely."
        default: return "Original icons are backed up locally and can be restored anytime."
        }
    }

    private var activeEnginePillText: String {
        session.preferAppleIntelligence && FolderCategorizer.isAppleIntelligenceAvailable
            ? "Apple Intelligence"
            : "Name & Rules"
    }

    private var missingPacksForSelection: [IconPack] {
        let iconIDs = session.selectedValidItems.compactMap { session.effectiveLibraryIconID(for: $0) }
        return appState.missingPacks(for: iconIDs)
    }

    private var missingDownloadBytes: Int64 {
        missingPacksForSelection.reduce(Int64(0)) { $0 + Int64($1.downloadSizeBytes ?? 0) }
    }

    var body: some View {
        @Bindable var bindableSession = session

        VStack(spacing: 0) {
            StudioPageHeader(
                title: "Bulk AI Sort",
                subtitle: headerSubtitle,
                badgeIcon: "sparkles.rectangle.stack",
                badgeGradient: [.teal, .blue, .indigo],
                pillText: activeEnginePillText,
                pillTint: session.preferAppleIntelligence && FolderCategorizer.isAppleIntelligenceAvailable ? .purple : .teal
            )

            Divider()

            StudioStepperBar(
                steps: workflowSteps,
                currentStep: session.currentStep,
                onSelectStep: { step in
                    if step == 1 && !session.isApplying {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            session.currentStep = 1
                        }
                    } else if step == 2 && !session.planItems.isEmpty && !session.isApplying {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            session.currentStep = 2
                        }
                    }
                }
            )

            Divider()

            Group {
                switch session.currentStep {
                case 2:
                    reviewStepBody(session: $bindableSession)
                case 3:
                    if let results = session.results {
                        resultsStepBody(results)
                    } else {
                        scanStepBody(session: $bindableSession)
                    }
                default:
                    scanStepBody(session: $bindableSession)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()

            footerBar
        }
        .modifier(OptionalSheetFrame(isEmbedded: isEmbedded, width: 980, height: 680))
        .navigationTitle("Bulk AI Sort")
        .sheet(item: $pickerTarget) { target in
            BulkIconPickerSheet(
                title: pickerTitle(for: target),
                subtitle: pickerSubtitle(for: target),
                category: pickerCategory(for: target),
                folderName: pickerFolderName(for: target),
                texture: session.selectedTexture,
                currentChoice: pickerCurrentChoice(for: target),
                onSelectDefaultCategoryIcon: {
                    applyPickedChoice(.generated, to: target)
                    pickerTarget = nil
                },
                onSelectPreset: { preset in
                    applyPickedChoice(.preset(preset.id), to: target)
                    pickerTarget = nil
                },
                onSelectLibraryIcon: { icon in
                    applyPickedChoice(.library(icon.id), to: target)
                    pickerTarget = nil
                },
                onCancel: {
                    pickerTarget = nil
                }
            )
            .environment(appState)
        }
        .onAppear {
            session.markViewed()
            refreshCategoryPreviews(for: session.selectedTexture)
            if session.results != nil && session.currentStep == 3 {
                animateResults = true
            }
        }
        .onDisappear {
            session.markHidden()
        }
        .onChange(of: session.selectedTexture) { _, newTexture in
            refreshCategoryPreviews(for: newTexture)
        }
        .onChange(of: session.iconSourceMode) { _, _ in
            if !session.planItems.isEmpty {
                session.reassignLibraryIcons(appState: appState)
            }
        }
        .onChange(of: session.skipExistingCustomIcons) { _, skip in
            session.handleSkipExistingChanged(skip)
        }
    }

    // MARK: - Step 1: Scan

    private func scanStepBody(session bindable: Bindable<BulkSortSession>) -> some View {
        HStack(spacing: 0) {
            VStack(spacing: 16) {
                parentDropzoneCard

                HStack(spacing: 8) {
                    Image(systemName: "folder.badge.minus")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.teal)
                    Text("First-level only — subfolders inside your subfolders are never scanned or changed.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.teal.opacity(0.09))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Color.teal.opacity(0.22), lineWidth: 1)
                )

                if let analyzeError = session.analyzeError {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                        Text(analyzeError)
                            .font(.caption)
                            .foregroundStyle(.primary)
                        Spacer()
                    }
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color.orange.opacity(0.10))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(Color.orange.opacity(0.25), lineWidth: 1)
                    )
                }

                if session.isAnalyzing {
                    VStack(alignment: .leading, spacing: 6) {
                        if let progress = session.analyzeProgress {
                            ProgressView(value: progress)
                        } else {
                            ProgressView()
                                .progressViewStyle(.linear)
                        }
                        HStack {
                            Text(session.analyzeStatusText)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            if session.analyzeTotalCount > 0 {
                                Text("\(session.analyzeCompletedCount)/\(session.analyzeTotalCount)")
                                    .font(.caption.monospacedDigit().weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(14)
                    .studioCard(cornerRadius: 12)
                }
            }
            .padding(24)
            .frame(minWidth: 360, idealWidth: 420, maxWidth: 470)

            Divider()

            ScrollView {
                VStack(spacing: 16) {
                    StudioSectionCard(title: "Icon style", stepNumber: 1) {
                        VStack(spacing: 8) {
                            ForEach(BulkIconSourceMode.allCases) { mode in
                                let active = session.iconSourceMode == mode
                                Button {
                                    session.iconSourceMode = mode
                                } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: mode.symbol)
                                            .font(.callout.weight(.semibold))
                                            .foregroundStyle(active ? Color.accentColor : .secondary)
                                            .frame(width: 32, height: 32)
                                            .background(
                                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                                    .fill(active ? Color.accentColor.opacity(0.16) : Color.primary.opacity(0.05))
                                            )
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(mode.rawValue)
                                                .font(.callout.weight(.semibold))
                                                .foregroundStyle(.primary)
                                            Text(mode.subtitle)
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        Image(systemName: active ? "checkmark.circle.fill" : "circle")
                                            .foregroundStyle(active ? Color.accentColor : Color.secondary.opacity(0.4))
                                    }
                                    .padding(10)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(active ? Color.accentColor.opacity(0.10) : Color.primary.opacity(0.03))
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .strokeBorder(active ? Color.accentColor : Color.primary.opacity(0.08), lineWidth: active ? 1.5 : 1)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    if session.iconSourceMode != .fullCatalog {
                        StudioSectionCard(
                            title: session.iconSourceMode == .generatedSet ? "Folder texture" : "Fallback folder texture",
                            stepNumber: 2
                        ) {
                            VStack(alignment: .leading, spacing: 12) {
                                Picker("Texture", selection: bindable.selectedTexture) {
                                    ForEach(CustomTextureStyle.allCases) { texture in
                                        Text(texture.rawValue).tag(texture)
                                    }
                                }
                                .pickerStyle(.segmented)
                                .labelsHidden()

                                HStack(spacing: 10) {
                                    ForEach(samplePreviewCategories, id: \.self) { category in
                                        VStack(spacing: 4) {
                                            if let img = categoryPreviewImage(for: category) {
                                                Image(nsImage: img)
                                                    .resizable()
                                                    .interpolation(.high)
                                                    .aspectRatio(contentMode: .fit)
                                                    .frame(width: 52, height: 52)
                                                    .shadow(color: .black.opacity(0.16), radius: 5, y: 3)
                                            }
                                            Text(category.displayName)
                                                .font(.system(size: 9.5, weight: .medium))
                                                .foregroundStyle(.secondary)
                                                .lineLimit(1)
                                        }
                                        .frame(maxWidth: .infinity)
                                    }
                                }
                                .padding(.top, 2)
                            }
                        }
                    }

                    StudioSectionCard(title: "Scan options", stepNumber: session.iconSourceMode != .fullCatalog ? 3 : 2) {
                        VStack(alignment: .leading, spacing: 12) {
                            Toggle(isOn: bindable.preferAppleIntelligence) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Use Apple Intelligence when available")
                                        .font(.callout.weight(.medium))
                                    Text(FolderCategorizer.engineStatusDescription)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .toggleStyle(.switch)
                            .disabled(!FolderCategorizer.isAppleIntelligenceAvailable)

                            Divider()

                            Toggle(isOn: bindable.skipExistingCustomIcons) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Skip folders with custom icons")
                                        .font(.callout.weight(.medium))
                                    Text("When off, existing custom icons are backed up automatically.")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .toggleStyle(.switch)
                        }
                    }
                }
                .padding(24)
            }
            .studioSoftScrollEdgeEffect(for: [.top, .bottom])
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var samplePreviewCategories: [BulkFolderCategory] {
        [.developer, .design, .photos, .finance, .audio]
    }

    private var parentDropzoneCard: some View {
        VStack(spacing: 14) {
            if let parentFolderURL = session.parentFolderURL {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(Color.teal.opacity(0.14))
                            .frame(width: 44, height: 44)
                        Image(systemName: "folder.fill.badge.gearshape")
                            .font(.system(size: 20, weight: .medium))
                            .foregroundStyle(.teal)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(parentFolderURL.lastPathComponent)
                            .font(.headline)
                            .lineLimit(1)
                        Text(abbreviatePath(parentFolderURL.path))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }

                    Spacer(minLength: 8)

                    Button("Change…") {
                        pickParentFolder()
                    }
                    .studioGlassButton()
                    .controlSize(.small)
                    .disabled(session.isAnalyzing || session.isPreviewScanning)

                    Button("Clear") {
                        session.clearParentFolder()
                    }
                    .studioGlassButton()
                    .controlSize(.small)
                    .disabled(session.isAnalyzing || session.isPreviewScanning)
                }

                Divider()

                if session.isPreviewScanning {
                    VStack(spacing: 10) {
                        ProgressView()
                            .controlSize(.small)
                        Text("Scanning first-level subfolders…")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if session.scannedSnapshots.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "folder")
                            .font(.system(size: 28, weight: .light))
                            .foregroundStyle(.secondary)
                        Text("No first-level subfolders found")
                            .font(.callout.weight(.medium))
                        Text("Regular files, hidden folders, packages, and nested folders are skipped.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 260)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    HStack(spacing: 8) {
                        PillBadge(
                            text: "\(session.applicableSnapshots.count) of \(session.scannedSnapshots.count) applicable",
                            symbol: "folder.fill",
                            tint: session.applicableSnapshots.isEmpty ? .orange : .teal
                        )
                        Spacer()
                        Button("All") {
                            session.excludedFolderIDs.removeAll()
                        }
                        .buttonStyle(.link)
                        .font(.caption)
                        .disabled(session.excludedFolderIDs.isEmpty)

                        Button("None") {
                            session.excludedFolderIDs = Set(session.scannedSnapshots.map(\.id))
                        }
                        .buttonStyle(.link)
                        .font(.caption)
                        .disabled(session.applicableSnapshots.isEmpty)
                    }

                    ScrollView {
                        LazyVStack(spacing: 6) {
                            ForEach(session.scannedSnapshots) { snap in
                                scannedSnapshotRow(snap)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                    .studioSoftScrollEdgeEffect(for: [.top, .bottom])
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            } else {
                ZStack {
                    Circle()
                        .fill(Color.accentColor.opacity(isDropTargeted ? 0.22 : 0.12))
                        .frame(width: 80, height: 80)
                    Image(systemName: "folder.badge.plus")
                        .font(.system(size: 34, weight: .medium))
                        .foregroundStyle(Color.accentColor)
                }

                VStack(spacing: 5) {
                    Text("Choose a parent folder")
                        .font(.title3.weight(.semibold))
                    Text("Drop a folder like Documents, Desktop, or Projects — we’ll categorize only its direct subfolders.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 290)
                }

                Button("Choose Parent Folder…") {
                    pickParentFolder()
                }
                .studioGlassProminentButton()
                .controlSize(.large)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(isDropTargeted ? Color.accentColor.opacity(0.08) : Color.primary.opacity(0.025))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(
                    isDropTargeted ? Color.accentColor : Color.primary.opacity(0.14),
                    style: StrokeStyle(lineWidth: 1.5, dash: isDropTargeted || session.parentFolderURL == nil ? [8, 6] : [])
                )
        )
        .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
            FileDropHelper.extractFileURLs(from: providers) { urls in
                Task { @MainActor in
                    guard let first = urls.first else { return }
                    var isDir: ObjCBool = false
                    if FileManager.default.fileExists(atPath: first.path, isDirectory: &isDir), isDir.boolValue {
                        session.selectParentFolder(first.standardizedFileURL)
                    } else {
                        session.analyzeError = "Please drop a folder, not a file."
                    }
                }
            }
            return true
        }
    }

    private func scannedSnapshotRow(_ snap: FirstLevelFolderSnapshot) -> some View {
        let skippedForCustom = session.skipExistingCustomIcons && snap.hasExistingCustomIcon
        let isBlocked = !snap.isValid
        let isIncluded = session.isSnapshotApplicable(snap)

        return HStack(spacing: 10) {
            Toggle(
                "",
                isOn: Binding(
                    get: { isIncluded },
                    set: { checked in
                        if checked {
                            session.excludedFolderIDs.remove(snap.id)
                        } else {
                            session.excludedFolderIDs.insert(snap.id)
                        }
                    }
                )
            )
            .toggleStyle(.checkbox)
            .labelsHidden()
            .disabled(isBlocked || skippedForCustom)

            Image(systemName: isBlocked ? "exclamationmark.triangle.fill" : "folder.fill")
                .font(.system(size: 16))
                .foregroundStyle(isBlocked ? .red : (isIncluded ? .teal : .secondary.opacity(0.55)))
                .frame(width: 22)

            VStack(alignment: .leading, spacing: 1) {
                Text(snap.name)
                    .font(.callout.weight(.medium))
                    .foregroundStyle(isBlocked || !isIncluded ? .secondary : .primary)
                    .lineLimit(1)
                Text(isBlocked ? (snap.validationMessage ?? "Can’t modify folder") : snap.contentsSummary)
                    .font(.caption2)
                    .foregroundStyle(isBlocked ? AnyShapeStyle(.red) : AnyShapeStyle(.secondary))
                    .lineLimit(1)
                    .truncationMode(.tail)
            }

            Spacer(minLength: 6)

            if isBlocked {
                PillBadge(text: "Blocked", tint: .red)
            } else if snap.hasExistingCustomIcon {
                PillBadge(
                    text: skippedForCustom ? "Skipped" : "Custom icon",
                    symbol: skippedForCustom ? "minus.circle" : "checkmark.seal",
                    tint: skippedForCustom ? .orange : .secondary
                )
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(isIncluded ? Color.primary.opacity(0.032) : Color.clear)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Color.primary.opacity(isIncluded ? 0.08 : 0.04), lineWidth: 1)
        )
    }

    // MARK: - Step 2: Review

    private func reviewStepBody(session bindable: Bindable<BulkSortSession>) -> some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 10) {
                // Row 1: Parent folder summary + Re-scan action
                HStack(spacing: 10) {
                    if let parentFolderURL = session.parentFolderURL {
                        PillBadge(text: parentFolderURL.lastPathComponent, symbol: "folder.fill", tint: .teal)
                    }

                    Text("\(session.planItems.count) folders · \(session.distinctCategories.count) categories · \(session.selectedValidItems.count) selected")
                        .font(.callout.weight(.medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)

                    if session.aiClassifiedCount > 0 {
                        PillBadge(text: "\(session.aiClassifiedCount) AI", symbol: "apple.intelligence", tint: .purple)
                    } else {
                        PillBadge(text: "Name-based", symbol: "textformat", tint: .teal)
                    }

                    Spacer(minLength: 8)

                    Button {
                        session.startScanAndClassify(appState: appState)
                    } label: {
                        Label("Re-scan", systemImage: "arrow.clockwise")
                            .font(.caption.weight(.semibold))
                    }
                    .studioGlassButton()
                    .controlSize(.small)
                    .disabled(session.isAnalyzing || session.isApplying || session.isDownloadingPacks)
                    .help("Re-scan and re-categorize first-level folders")
                }

                // Row 2: Left-aligned, clearly labeled view & selection controls
                HStack(spacing: 10) {
                    Picker("Icon source", selection: bindable.iconSourceMode) {
                        ForEach(BulkIconSourceMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .controlSize(.small)
                    .fixedSize()

                    Divider()
                        .frame(height: 18)

                    StudioGlassContainer(spacing: 6) {
                        HStack(spacing: 6) {
                            // Explicit Grid / List switch
                            HStack(spacing: 2) {
                                Button {
                                    withAnimation(.easeInOut(duration: 0.16)) {
                                        session.useGridLayout = true
                                    }
                                } label: {
                                    Label("Grid", systemImage: "rectangle.grid.2x2")
                                        .font(.caption.weight(session.useGridLayout ? .semibold : .medium))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .foregroundStyle(session.useGridLayout ? Color.accentColor : .secondary)
                                        .background(
                                            Capsule(style: .continuous)
                                                .fill(session.useGridLayout ? Color.accentColor.opacity(0.14) : Color.clear)
                                        )
                                }
                                .buttonStyle(.plain)

                                Button {
                                    withAnimation(.easeInOut(duration: 0.16)) {
                                        session.useGridLayout = false
                                    }
                                } label: {
                                    Label("List", systemImage: "list.bullet")
                                        .font(.caption.weight(!session.useGridLayout ? .semibold : .medium))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .foregroundStyle(!session.useGridLayout ? Color.accentColor : .secondary)
                                        .background(
                                            Capsule(style: .continuous)
                                                .fill(!session.useGridLayout ? Color.accentColor.opacity(0.14) : Color.clear)
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(2)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(Color.primary.opacity(0.05))
                            )

                            // Clear Grouped / Flat toggle pill
                            Button {
                                withAnimation(.easeInOut(duration: 0.16)) {
                                    session.groupByCategory.toggle()
                                }
                            } label: {
                                Label(
                                    session.groupByCategory ? "Grouped" : "Flat",
                                    systemImage: session.groupByCategory ? "square.stack.3d.up.fill" : "square.stack"
                                )
                                .font(.caption.weight(.medium))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .foregroundStyle(session.groupByCategory ? Color.teal : .secondary)
                                .background(
                                    Capsule(style: .continuous)
                                        .fill(session.groupByCategory ? Color.teal.opacity(0.14) : Color.primary.opacity(0.05))
                                )
                            }
                            .buttonStyle(.plain)
                            .help(session.groupByCategory ? "Grouped by category — click for flat view" : "Flat view — click to group by category")

                            // Selection menu with clear label
                            Menu {
                                Button("Select All Valid") {
                                    for idx in session.planItems.indices where session.planItems[idx].snapshot.isValid {
                                        if !session.skipExistingCustomIcons || !session.planItems[idx].snapshot.hasExistingCustomIcon {
                                            session.planItems[idx].isSelected = true
                                        }
                                    }
                                }
                                Button("Select None") {
                                    for idx in session.planItems.indices {
                                        session.planItems[idx].isSelected = false
                                    }
                                }
                                Divider()
                                Toggle("Skip Existing Custom Icons", isOn: bindable.skipExistingCustomIcons)
                            } label: {
                                Label("Select", systemImage: "checklist")
                                    .font(.caption.weight(.medium))
                            }
                            .menuStyle(.borderlessButton)
                            .fixedSize()
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(
                                Capsule(style: .continuous)
                                    .fill(Color.primary.opacity(0.05))
                            )
                            .help("Bulk selection options")
                        }
                    }

                    Spacer(minLength: 0)
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(.background.secondary)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if session.groupByCategory {
                        ForEach(session.distinctCategories) { category in
                            categoryGroupCard(category)
                        }
                    } else if session.useGridLayout {
                        LazyVGrid(columns: reviewGridColumns, spacing: 14) {
                            ForEach(session.planItems) { item in
                                folderPlanCard(item)
                            }
                        }
                    } else {
                        StudioSectionCard(
                            title: "First-level folders",
                            trailingText: "\(session.planItems.count) folders"
                        ) {
                            VStack(spacing: 10) {
                                ForEach(session.planItems) { item in
                                    folderPlanRow(item)
                                }
                            }
                        }
                    }
                }
                .padding(24)
            }
            .studioSoftScrollEdgeEffect(for: [.top, .bottom])
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            if session.isApplying || session.isDownloadingPacks {
                VStack(alignment: .leading, spacing: 4) {
                    if session.isDownloadingPacks {
                        if let progress = session.downloadProgress {
                            ProgressView(value: progress)
                        } else {
                            ProgressView()
                                .progressViewStyle(.linear)
                        }
                    } else if let progress = session.applyProgress {
                        ProgressView(value: progress)
                    } else {
                        ProgressView()
                            .progressViewStyle(.linear)
                    }
                    HStack {
                        Text(session.applyStatusText)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        if session.isDownloadingPacks, session.downloadBytesTotal > 0 {
                            Text("\(PackDownloadManager.formatBytes(session.downloadBytesReceived)) / \(PackDownloadManager.formatBytes(session.downloadBytesTotal))")
                                .font(.caption.monospacedDigit().weight(.semibold))
                                .foregroundStyle(.secondary)
                        } else if session.isApplying, session.applyTotalCount > 0 {
                            Text("\(session.applyCompletedCount)/\(session.applyTotalCount)")
                                .font(.caption.monospacedDigit().weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 10)
                .background(.background.secondary)
            }
        }
    }

    private var reviewGridColumns: [GridItem] {
        [GridItem(.adaptive(minimum: 224, maximum: 290), spacing: 14)]
    }

    private func categoryGroupCard(_ category: BulkFolderCategory) -> some View {
        let items = session.planItems.filter { $0.category == category }
        let selectedInGroup = items.filter { $0.isSelected && $0.snapshot.isValid }.count

        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                Button {
                    pickerTarget = .category(category)
                } label: {
                    categoryThumbnail(category: category, size: 58)
                        .shadow(color: .black.opacity(0.18), radius: 8, y: 4)
                }
                .buttonStyle(.plain)
                .help("Change icon for all \(category.displayName) folders")

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Text(category.displayName)
                            .font(.title3.weight(.semibold))
                        PillBadge(
                            text: "\(selectedInGroup)/\(items.count)",
                            symbol: category.sfSymbol,
                            tint: categoryColor(category)
                        )
                    }
                    Text(categorySubtitle(for: category))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button("Set Category Icon…") {
                    pickerTarget = .category(category)
                }
                .studioGlassButton()
            }

            Divider()

            if session.useGridLayout {
                LazyVGrid(columns: reviewGridColumns, spacing: 14) {
                    ForEach(items) { item in
                        folderPlanCard(item)
                    }
                }
            } else {
                VStack(spacing: 10) {
                    ForEach(items) { item in
                        folderPlanRow(item)
                    }
                }
            }
        }
        .padding(18)
        .studioCard(cornerRadius: 18)
    }

    private func folderPlanCard(_ item: BulkFolderPlanItem) -> some View {
        let isDisabled = !item.snapshot.isValid
        let libIconID = session.effectiveLibraryIconID(for: item)
        let libIcon = libIconID.flatMap { appState.iconRecord(for: $0) }
        let needsPackDownload = libIcon.map { appState.needsDownload(for: $0) } ?? false

        return BulkFolderCardShell(
            isSelected: item.isSelected && item.snapshot.isValid,
            isDisabled: isDisabled
        ) { isHovered in
            VStack(spacing: 12) {
                HStack(spacing: 6) {
                    Toggle(
                        "",
                        isOn: Binding(
                            get: { item.isSelected && item.snapshot.isValid },
                            set: { newValue in
                                if let idx = session.planItems.firstIndex(where: { $0.id == item.id }) {
                                    session.planItems[idx].isSelected = newValue
                                }
                            }
                        )
                    )
                    .toggleStyle(.checkbox)
                    .labelsHidden()
                    .disabled(isDisabled)

                    Spacer(minLength: 4)

                    if item.snapshot.hasExistingCustomIcon {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .help("Already has a custom icon — original will be backed up")
                    }

                    if needsPackDownload && item.isSelected {
                        PillBadge(text: "Download", symbol: "icloud.and.arrow.down", tint: .teal)
                    }

                    PillBadge(
                        text: item.source.label,
                        symbol: item.source.symbol,
                        tint: sourceTint(item.source)
                    )
                }

                ZStack(alignment: .bottom) {
                    Button {
                        pickerTarget = .folder(item.id)
                    } label: {
                        folderIconThumbnail(for: item, size: 104)
                            .shadow(color: .black.opacity(isDisabled ? 0.08 : 0.24), radius: 12, y: 6)
                            .opacity(item.isSelected || !isDisabled ? 1.0 : 0.55)
                            .padding(.vertical, 4)
                            .frame(maxWidth: .infinity)
                            .frame(height: 112)
                            .contentShape(Rectangle())
                            .animation(.spring(response: 0.26, dampingFraction: 0.78), value: session.effectiveIconChoice(for: item))
                    }
                    .buttonStyle(.plain)
                    .help("Click to override icon for “\(item.snapshot.name)”")

                    if isHovered {
                        HStack(spacing: 0) {
                            Button {
                                pickerTarget = .folder(item.id)
                            } label: {
                                Text("Change Icon")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .padding(.leading, 10)
                                    .padding(.trailing, 8)
                                    .padding(.vertical, 4)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .help("Browse related icons for “\(item.snapshot.name)”")

                            Rectangle()
                                .fill(Color.white.opacity(0.28))
                                .frame(width: 1, height: 12)

                            Button {
                                withAnimation(.spring(response: 0.26, dampingFraction: 0.78)) {
                                    _ = session.cycleRelatedIcon(for: item.id, appState: appState)
                                }
                            } label: {
                                Image(systemName: "arrow.triangle.2.circlepath")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(.white)
                                    .padding(.leading, 8)
                                    .padding(.trailing, 10)
                                    .padding(.vertical, 4)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .help("Quickly pick a different related icon")
                        }
                        .background(Capsule(style: .continuous).fill(Color(white: 0.0, opacity: 0.74)))
                        .transition(.opacity.combined(with: .scale(scale: 0.92)))
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 112)

                VStack(spacing: 4) {
                    Text(item.snapshot.name)
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(isDisabled ? .secondary : .primary)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .frame(maxWidth: .infinity, minHeight: 20)

                    if let validation = item.snapshot.validationMessage, !item.snapshot.isValid {
                        Text(validation)
                            .font(.caption2)
                            .foregroundStyle(.red)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                    } else {
                        Text(item.snapshot.contentsSummary)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.tail)

                        Text(item.reason)
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                            .lineLimit(1)
                            .truncationMode(.tail)
                    }
                }

                Spacer(minLength: 0)

                categoryPickerMenu(for: item)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 268, alignment: .top)
        }
    }

    private func folderPlanRow(_ item: BulkFolderPlanItem) -> some View {
        let isDisabled = !item.snapshot.isValid
        let libIconID = session.effectiveLibraryIconID(for: item)
        let libIcon = libIconID.flatMap { appState.iconRecord(for: $0) }
        let needsPackDownload = libIcon.map { appState.needsDownload(for: $0) } ?? false

        let isHighlighted = item.isSelected && item.snapshot.isValid
        let rowFill: Color = isHighlighted ? Color.primary.opacity(0.032) : Color.clear
        let rowStroke: Color = Color.primary.opacity(isHighlighted ? 0.08 : 0.035)
        return HStack(spacing: 14) {
            Toggle(
                "",
                isOn: Binding(
                    get: { item.isSelected && item.snapshot.isValid },
                    set: { newValue in
                        if let idx = session.planItems.firstIndex(where: { $0.id == item.id }) {
                            session.planItems[idx].isSelected = newValue
                        }
                    }
                )
            )
            .toggleStyle(.checkbox)
            .labelsHidden()
            .disabled(isDisabled)

            Button {
                pickerTarget = .folder(item.id)
            } label: {
                folderIconThumbnail(for: item, size: 58)
                    .shadow(color: .black.opacity(0.18), radius: 6, y: 3)
                    .animation(.spring(response: 0.26, dampingFraction: 0.78), value: session.effectiveIconChoice(for: item))
            }
            .buttonStyle(.plain)
            .help("Click to override icon for “\(item.snapshot.name)”")

            Button {
                withAnimation(.spring(response: 0.26, dampingFraction: 0.78)) {
                    _ = session.cycleRelatedIcon(for: item.id, appState: appState)
                }
            } label: {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.system(size: 11, weight: .semibold))
            }
            .studioGlassCircleButton()
            .controlSize(.small)
            .help("Quickly pick a different related icon")

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(item.snapshot.name)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(isDisabled ? .secondary : .primary)
                        .lineLimit(1)

                    PillBadge(
                        text: item.source.label,
                        symbol: item.source.symbol,
                        tint: sourceTint(item.source)
                    )

                    if item.snapshot.hasExistingCustomIcon {
                        PillBadge(text: "Custom icon", symbol: "checkmark.seal", tint: .secondary)
                    }

                    if needsPackDownload && item.isSelected {
                        PillBadge(text: "Download needed", symbol: "icloud.and.arrow.down", tint: .teal)
                    }
                }

                if let validation = item.snapshot.validationMessage, !item.snapshot.isValid {
                    Text(validation)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .lineLimit(1)
                } else {
                    HStack(spacing: 6) {
                        Text(item.snapshot.contentsSummary)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("·")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                        Text(item.reason)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
            }

            Spacer(minLength: 10)

            categoryPickerMenu(for: item)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(rowFill)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(rowStroke, lineWidth: 1)
        )
    }

    private func categoryPickerMenu(for item: BulkFolderPlanItem) -> some View {
        Menu {
            ForEach(BulkFolderCategory.allCases) { cat in
                Button {
                    session.reassignCategory(for: item.id, to: cat, appState: appState)
                } label: {
                    Label(cat.displayName, systemImage: cat.sfSymbol)
                }
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: item.category.sfSymbol)
                    .font(.system(size: 10.5))
                Text(item.category.displayName)
                    .font(.caption.weight(.medium))
            }
            .foregroundStyle(categoryColor(item.category))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                Capsule(style: .continuous)
                    .fill(categoryColor(item.category).opacity(0.13))
            )
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
    }

    private func sourceTint(_ source: BulkClassificationSource) -> Color {
        switch source {
        case .appleIntelligence: return .purple
        case .folderName: return .teal
        case .smartRules: return .blue
        case .manual: return .orange
        }
    }

    // MARK: - Step 3: Results

    private func resultsStepBody(_ results: [FolderActionResult]) -> some View {
        let ok = results.filter(\.succeeded).count
        let failed = results.count - ok
        let isAllSuccess = failed == 0 && ok > 0
        let accent: Color = isAllSuccess ? .green : (ok == 0 ? .red : .orange)
        let headline: String = {
            if isAllSuccess {
                return "Sorted \(ok) \(ok == 1 ? "folder" : "folders")!"
            }
            return ok == 0
                ? "Couldn’t update folders"
                : "Updated \(ok) of \(results.count) folders"
        }()

        return ScrollView {
            VStack(spacing: 18) {
                VStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(accent.opacity(0.16))
                            .frame(width: 72, height: 72)
                        Image(systemName: isAllSuccess ? "checkmark.circle.fill" : (ok == 0 ? "xmark.circle.fill" : "exclamationmark.triangle.fill"))
                            .font(.system(size: 38, weight: .semibold))
                            .foregroundStyle(accent)
                    }
                    .scaleEffect(animateResults ? 1.0 : 0.8)
                    .animation(.spring(response: 0.42, dampingFraction: 0.68), value: animateResults)

                    Text(headline)
                        .font(.title2.weight(.bold))

                    Text("Only first-level folders were modified. Original icons are safely backed up on this Mac.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 480)

                    HStack(spacing: 8) {
                        PillBadge(text: "\(ok) Applied", symbol: "checkmark", tint: .green)
                        if failed > 0 {
                            PillBadge(text: "\(failed) Failed", symbol: "xmark", tint: .red)
                        }
                        PillBadge(text: "First-level only", symbol: "folder", tint: .teal)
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

                VStack(alignment: .leading, spacing: 10) {
                    Text("UPDATED FOLDERS (\(results.count))")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 4)

                    ForEach(Array(results.enumerated()), id: \.element.id) { index, result in
                        HStack(spacing: 12) {
                            Image(systemName: result.succeeded ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                .font(.title3)
                                .foregroundStyle(result.succeeded ? .green : .red)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(result.folderName)
                                    .font(.callout.weight(.semibold))
                                Text(result.message)
                                    .font(.caption)
                                    .foregroundStyle(result.succeeded ? AnyShapeStyle(.secondary) : AnyShapeStyle(.red))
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
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .studioCard(cornerRadius: 12)
                        .opacity(animateResults ? 1 : 0)
                        .offset(y: animateResults ? 0 : 8)
                        .animation(.easeOut(duration: 0.26).delay(Double(min(index, 10)) * 0.03), value: animateResults)
                    }
                }
            }
            .padding(24)
        }
        .studioSoftScrollEdgeEffect(for: [.top, .bottom])
        .onAppear { animateResults = true }
    }

    // MARK: - Footer

    @ViewBuilder
    private var footerBar: some View {
        switch session.currentStep {
        case 2:
            let missing = missingPacksForSelection
            let sizeText = missingDownloadBytes > 0 ? " (\(PackDownloadManager.formatBytes(missingDownloadBytes)))" : ""

            StudioFooterBar(
                statusIcon: missing.isEmpty ? "checkmark.shield.fill" : "icloud.and.arrow.down",
                statusText: missing.isEmpty
                    ? "Ready to apply to \(session.selectedValidItems.count) first-level \(session.selectedValidItems.count == 1 ? "folder" : "folders")."
                    : "\(missing.count) remote \(missing.count == 1 ? "pack" : "packs") needed\(sizeText) for full 1024×1024 icons.",
                statusTint: missing.isEmpty ? .green : .teal
            ) {
                HStack(spacing: 10) {
                    Button("Back") {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            session.currentStep = 1
                        }
                    }
                    .studioGlassButton()
                    .controlSize(.large)
                    .disabled(session.isApplying)

                    if !missing.isEmpty {
                        Button {
                            session.startDownloadAndApply(missingPacks: missing, appState: appState)
                        } label: {
                            Label(
                                session.isDownloadingPacks ? "Downloading…" : "Download \(missing.count) \(missing.count == 1 ? "Pack" : "Packs") & Apply",
                                systemImage: "icloud.and.arrow.down"
                            )
                            .padding(.horizontal, 4)
                        }
                        .studioGlassProminentButton()
                        .controlSize(.large)
                        .disabled(session.selectedValidItems.isEmpty || session.isApplying || session.isDownloadingPacks)
                    } else {
                        Button {
                            session.startApply(appState: appState)
                        } label: {
                            Text(
                                session.isApplying
                                    ? "Applying…"
                                    : "Apply to \(session.selectedValidItems.count) \(session.selectedValidItems.count == 1 ? "Folder" : "Folders")"
                            )
                            .padding(.horizontal, 6)
                        }
                        .studioGlassProminentButton()
                        .controlSize(.large)
                        .keyboardShortcut(.defaultAction)
                        .disabled(session.selectedValidItems.isEmpty || session.isApplying)
                    }
                }
            }

        case 3:
            StudioFooterBar(
                statusIcon: "checkmark.circle.fill",
                statusText: "Backups saved locally in FolderMint.",
                statusTint: .green
            ) {
                HStack(spacing: 10) {
                    Button("Open My Folders") {
                        appState.selectedSection = .myFolders
                        closeView()
                    }
                    .studioGlassButton()
                    .controlSize(.large)

                    Button("Sort Another Folder") {
                        animateResults = false
                        session.resetForAnotherFolder()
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

        default:
            StudioFooterBar(
                statusIcon: session.parentFolderURL == nil ? "info.circle" : (session.applicableSnapshots.isEmpty ? "exclamationmark.circle" : "sparkles"),
                statusText: {
                    if session.parentFolderURL == nil {
                        return FolderCategorizer.engineStatusDescription
                    }
                    if session.isPreviewScanning {
                        return "Scanning direct subfolders…"
                    }
                    if session.isAnalyzing {
                        return "Analyzing in background — you can switch pages freely."
                    }
                    let count = session.applicableSnapshots.count
                    return count == 0
                        ? "No applicable first-level folders selected."
                        : "Ready to categorize \(count) applicable \(count == 1 ? "folder" : "folders") in “\(session.parentFolderURL?.lastPathComponent ?? "")”."
                }(),
                statusTint: session.parentFolderURL == nil ? .secondary : (session.applicableSnapshots.isEmpty ? .orange : .teal)
            ) {
                Button {
                    session.startScanAndClassify(appState: appState)
                } label: {
                    Label(session.isAnalyzing ? "Analyzing…" : "Scan & Categorize", systemImage: "sparkles")
                        .padding(.horizontal, 6)
                }
                .studioGlassProminentButton()
                .controlSize(.large)
                .keyboardShortcut(.defaultAction)
                .disabled(session.parentFolderURL == nil || session.isPreviewScanning || session.isAnalyzing || session.applicableSnapshots.isEmpty)
            }
        }
    }

    // MARK: - Actions

    private func closeView() {
        if let onClose {
            onClose()
        } else {
            dismiss()
        }
    }

    private func pickParentFolder() {
        if let url = appState.folderManager.pickFolders(allowMultiple: false).first {
            session.selectParentFolder(url)
        }
    }

    // MARK: - Icon Picker Support

    private func pickerTitle(for target: IconPickerTarget) -> String {
        switch target {
        case .category(let cat):
            return "Choose Icon for \(cat.displayName)"
        case .folder(let id):
            let name = session.planItems.first(where: { $0.id == id })?.snapshot.name ?? "Folder"
            return "Choose Icon for “\(name)”"
        }
    }

    private func pickerSubtitle(for target: IconPickerTarget) -> String {
        switch target {
        case .category(let cat):
            let count = session.planItems.filter { $0.category == cat }.count
            return "Applies to all \(count) \(count == 1 ? "folder" : "folders") in \(cat.displayName) without individual overrides."
        case .folder:
            return "Overrides the category icon for this folder only."
        }
    }

    private func pickerCategory(for target: IconPickerTarget) -> BulkFolderCategory {
        switch target {
        case .category(let cat):
            return cat
        case .folder(let id):
            return session.planItems.first(where: { $0.id == id })?.category ?? .other
        }
    }

    private func pickerFolderName(for target: IconPickerTarget) -> String {
        switch target {
        case .category(let cat):
            return cat.displayName
        case .folder(let id):
            return session.planItems.first(where: { $0.id == id })?.snapshot.name ?? ""
        }
    }

    private func pickerCurrentChoice(for target: IconPickerTarget) -> BulkIconChoice {
        switch target {
        case .category(let cat):
            return session.categoryOverrideChoices[cat] ?? .inherit
        case .folder(let id):
            return session.planItems.first(where: { $0.id == id }).map { session.effectiveIconChoice(for: $0) } ?? .inherit
        }
    }

    private func applyPickedChoice(_ choice: BulkIconChoice, to target: IconPickerTarget) {
        switch target {
        case .category(let cat):
            session.applyPickedChoice(choice, toCategory: cat)
        case .folder(let id):
            session.applyPickedChoice(choice, toFolderID: id)
        }
    }

    // MARK: - Rendering Helpers

    private func refreshCategoryPreviews(for texture: CustomTextureStyle) {
        var nextCats: [String: NSImage] = [:]
        for cat in BulkFolderCategory.allCases {
            if let img = FolderCategorizer.renderCategoryPreviewImage(category: cat, texture: texture, size: 128) {
                nextCats["\(cat.rawValue)-\(texture.rawValue)"] = img
            }
        }
        categoryPreviews = nextCats

        var nextPresets: [String: NSImage] = [:]
        for preset in FolderCategorizer.iconPresets {
            if let img = FolderCategorizer.renderPresetPreviewImage(preset: preset, texture: texture, size: 128) {
                nextPresets["\(preset.id)-\(texture.rawValue)"] = img
            }
        }
        presetPreviews = nextPresets
    }

    private func categoryPreviewImage(for category: BulkFolderCategory) -> NSImage? {
        categoryPreviews["\(category.rawValue)-\(session.selectedTexture.rawValue)"]
    }

    private func presetPreviewImage(for presetID: String) -> NSImage? {
        presetPreviews["\(presetID)-\(session.selectedTexture.rawValue)"]
    }

    private func sharedCategoryChoice(for category: BulkFolderCategory) -> BulkIconChoice? {
        if let overrideChoice = session.categoryOverrideChoices[category] {
            return overrideChoice
        }
        let items = session.planItems.filter { $0.category == category }
        if session.iconSourceMode != .generatedSet,
           let firstLib = items.compactMap({ session.effectiveLibraryIconID(for: $0) }).first {
            return .library(firstLib)
        }
        if let firstPreset = items.first?.assignedPresetID {
            return .preset(firstPreset)
        }
        return nil
    }

    @ViewBuilder
    private func categoryThumbnail(category: BulkFolderCategory, size: CGFloat) -> some View {
        switch sharedCategoryChoice(for: category) {
        case .library(let iconID):
            if let icon = appState.iconRecord(for: iconID) {
                LocalThumbnailImage(url: appState.iconURL(for: icon), maxPixelSize: 256)
                    .frame(width: size, height: size)
            } else {
                fallbackCategoryImage(category: category, size: size)
            }
        case .preset(let presetID):
            if let img = presetPreviewImage(for: presetID) {
                Image(nsImage: img)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .frame(width: size, height: size)
            } else {
                fallbackCategoryImage(category: category, size: size)
            }
        default:
            fallbackCategoryImage(category: category, size: size)
        }
    }

    @ViewBuilder
    private func folderIconThumbnail(for item: BulkFolderPlanItem, size: CGFloat) -> some View {
        switch session.effectiveIconChoice(for: item) {
        case .library(let iconID):
            if let icon = appState.iconRecord(for: iconID) {
                LocalThumbnailImage(url: appState.iconURL(for: icon), maxPixelSize: 256)
                    .frame(width: size, height: size)
            } else {
                fallbackCategoryImage(category: item.category, size: size)
            }
        case .preset(let presetID):
            if let img = presetPreviewImage(for: presetID) {
                Image(nsImage: img)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .frame(width: size, height: size)
            } else {
                fallbackCategoryImage(category: item.category, size: size)
            }
        default:
            fallbackCategoryImage(category: item.category, size: size)
        }
    }

    @ViewBuilder
    private func fallbackCategoryImage(category: BulkFolderCategory, size: CGFloat) -> some View {
        if let img = categoryPreviewImage(for: category) {
            Image(nsImage: img)
                .resizable()
                .interpolation(.high)
                .aspectRatio(contentMode: .fit)
                .frame(width: size, height: size)
        } else {
            Image(systemName: category.sfSymbol)
                .frame(width: size, height: size)
        }
    }

    private func categorySubtitle(for category: BulkFolderCategory) -> String {
        if let overrideChoice = session.categoryOverrideChoices[category] {
            switch overrideChoice {
            case .library(let id):
                if let icon = appState.iconRecord(for: id) {
                    return "Category icon: \(icon.name) · click any folder to override"
                }
            case .preset(let pid):
                if let preset = FolderCategorizer.preset(for: pid) {
                    return "Category preset: \(preset.name) · click any folder to override"
                }
            case .generated, .inherit:
                break
            }
        }
        if case .library(let sharedID) = sharedCategoryChoice(for: category),
           let icon = appState.iconRecord(for: sharedID) {
            return "Matched from \(icon.category) · click any folder to override"
        }
        return session.iconSourceMode == .generatedSet
            ? "Cohesive \(session.selectedTexture.rawValue.lowercased()) folder presets · click any icon to override"
            : "Click any folder icon to override"
    }

    private func categoryColor(_ category: BulkFolderCategory) -> Color {
        let hex = category.primaryColorHex
        return Color(
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0
        )
    }

    private func abbreviatePath(_ path: String) -> String {
        path.replacingOccurrences(of: FileManager.default.homeDirectoryForCurrentUser.path, with: "~")
    }
}

// MARK: - Icon Picker Sheet (for Category or Single Folder)

private struct BulkIconPickerSheet: View {
    @Environment(AppState.self) private var appState

    let title: String
    let subtitle: String
    let category: BulkFolderCategory
    let folderName: String
    let texture: CustomTextureStyle
    let currentChoice: BulkIconChoice
    let onSelectDefaultCategoryIcon: () -> Void
    let onSelectPreset: (BulkFolderIconPreset) -> Void
    let onSelectLibraryIcon: (FolderIcon) -> Void
    let onCancel: () -> Void

    @State private var searchText = ""
    @State private var selectedTab = "Related"
    @State private var selectedTag: String? = nil
    @State private var onlyDownloaded = false
    @State private var presetImages: [String: NSImage] = [:]

    private var defaultPreview: NSImage? {
        FolderCategorizer.renderCategoryPreviewImage(category: category, texture: texture, size: 128)
    }

    private var filterTabs: [String] {
        var tabs = ["Related", "Presets (\(FolderCategorizer.iconPresets.count))", "All"]
        for cat in appState.availableCategories where cat != "All" {
            tabs.append(cat)
        }
        return tabs
    }

    private var quickTags: [String] {
        FolderCategorizer.relatedTags(for: category, folderName: folderName)
    }

    private var normalizedQuery: String {
        if let selectedTag {
            return selectedTag.lowercased()
        }
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return trimmed.hasPrefix("#") ? String(trimmed.dropFirst()) : trimmed
    }

    private var relatedLibraryIDs: [String] {
        FolderCategorizer.relatedLibraryIconIDs(
            for: category,
            folderName: folderName,
            candidates: appState.bulkIconCandidates()
        )
    }

    private var matchingPresets: [BulkFolderIconPreset] {
        let q = normalizedQuery
        let base: [BulkFolderIconPreset]
        if !q.isEmpty || selectedTab.hasPrefix("Presets") {
            base = FolderCategorizer.iconPresets
        } else if selectedTab == "Related" {
            base = FolderCategorizer.presets(for: category)
        } else {
            return []
        }

        guard !q.isEmpty else { return base }
        return base.filter { preset in
            preset.name.lowercased().contains(q)
                || preset.category.displayName.lowercased().contains(q)
                || preset.tags.contains(where: { $0.contains(q) })
        }
    }

    private var matchingLibraryIcons: [FolderIcon] {
        let q = normalizedQuery
        if selectedTab.hasPrefix("Presets") && q.isEmpty {
            return []
        }

        let base: [FolderIcon]
        if !q.isEmpty {
            base = appState.icons
        } else if selectedTab == "Related" {
            let order = Dictionary(uniqueKeysWithValues: relatedLibraryIDs.enumerated().map { ($1, $0) })
            base = appState.icons
                .filter { order[$0.id] != nil }
                .sorted { (order[$0.id] ?? Int.max) < (order[$1.id] ?? Int.max) }
        } else if selectedTab == "All" || selectedTab.hasPrefix("Presets") {
            base = appState.icons
        } else {
            base = appState.icons.filter { $0.category == selectedTab }
        }

        return base.filter { icon in
            if onlyDownloaded && appState.needsDownload(for: icon) {
                return false
            }
            if !q.isEmpty {
                return icon.name.lowercased().contains(q)
                    || icon.category.lowercased().contains(q)
                    || icon.tags.contains(where: { $0.contains(q) })
            }
            return true
        }
    }

    private let columns = [GridItem(.adaptive(minimum: 98, maximum: 122), spacing: 10)]

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.headline)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Cancel", action: onCancel)
                    .studioGlassButton()
                    .keyboardShortcut(.cancelAction)
            }
            .padding(20)

            Divider()

            VStack(alignment: .leading, spacing: 12) {
                Button(action: onSelectDefaultCategoryIcon) {
                    HStack(spacing: 12) {
                        if let defaultPreview {
                            Image(nsImage: defaultPreview)
                                .resizable()
                                .interpolation(.high)
                                .aspectRatio(contentMode: .fit)
                                .frame(width: 44, height: 44)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Use \(category.displayName) Default Icon (\(texture.rawValue))")
                                .font(.callout.weight(.semibold))
                                .foregroundStyle(.primary)
                            Text("Generated instantly on-device — no download needed.")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if currentChoice == .generated {
                            PillBadge(text: "Selected", symbol: "checkmark", tint: .accentColor)
                        }
                    }
                    .padding(10)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(currentChoice == .generated ? Color.accentColor.opacity(0.10) : Color.primary.opacity(0.03))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(currentChoice == .generated ? Color.accentColor : Color.primary.opacity(0.08), lineWidth: currentChoice == .generated ? 1.5 : 1)
                    )
                }
                .buttonStyle(.plain)

                HStack(spacing: 10) {
                    TextField("Search by name, category, or #tag (e.g. #dmg, #invoice, #photos)…", text: $searchText)
                        .textFieldStyle(.roundedBorder)
                        .onChange(of: searchText) { _, newValue in
                            if !newValue.isEmpty && selectedTag != nil {
                                selectedTag = nil
                            }
                        }
                    if selectedTag != nil || !searchText.isEmpty {
                        Button("Clear") {
                            selectedTag = nil
                            searchText = ""
                        }
                        .studioGlassButton()
                        .controlSize(.small)
                    }
                    Toggle("Ready only", isOn: $onlyDownloaded)
                        .toggleStyle(.checkbox)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(quickTags, id: \.self) { tag in
                            let isActive = selectedTag == tag
                            Button {
                                selectedTag = isActive ? nil : tag
                                if !isActive { searchText = "" }
                            } label: {
                                Text("#\(tag)")
                                    .font(.system(size: 11, weight: isActive ? .semibold : .medium))
                                    .foregroundStyle(isActive ? .white : .secondary)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4)
                                    .background(
                                        Capsule(style: .continuous)
                                            .fill(isActive ? Color.accentColor : Color.primary.opacity(0.06))
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                StudioFilterPillBar(
                    items: filterTabs,
                    selection: $selectedTab,
                    title: { $0 },
                    scrollable: true,
                    spacing: 6,
                    horizontalPadding: 10,
                    verticalPadding: 4
                )

                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        if !matchingLibraryIcons.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(normalizedQuery.isEmpty && selectedTab == "Related"
                                         ? "Related Library Icons (\(matchingLibraryIcons.count))"
                                         : "Library Icons (\(matchingLibraryIcons.count))")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                    if selectedTab == "Related" {
                                        PillBadge(text: "Real WebP Icons", symbol: "checkmark.seal.fill", tint: .blue)
                                    }
                                }

                                LazyVGrid(columns: columns, spacing: 10) {
                                    ForEach(matchingLibraryIcons) { icon in
                                        libraryIconCard(icon)
                                    }
                                }
                            }
                        }

                        if !matchingPresets.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(normalizedQuery.isEmpty && selectedTab == "Related"
                                         ? "Styled Texture Alternatives (\(matchingPresets.count))"
                                         : "Folder Presets (\(matchingPresets.count))")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                    PillBadge(text: "Instant · Offline", symbol: "bolt.fill", tint: .teal)
                                }

                                LazyVGrid(columns: columns, spacing: 10) {
                                    ForEach(matchingPresets) { preset in
                                        presetCard(preset)
                                    }
                                }
                            }
                        }

                        if matchingPresets.isEmpty && matchingLibraryIcons.isEmpty {
                            ContentUnavailableView(
                                "No matching icons",
                                systemImage: "magnifyingglass",
                                description: Text("Try a different keyword or clear the selected tag.")
                            )
                            .frame(maxWidth: .infinity, minHeight: 200)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .studioSoftScrollEdgeEffect(for: [.top, .bottom])
                .frame(maxHeight: .infinity)
            }
            .padding(20)
        }
        .frame(width: 760, height: 590)
        .onAppear {
            var images: [String: NSImage] = [:]
            for preset in FolderCategorizer.iconPresets {
                if let img = FolderCategorizer.renderPresetPreviewImage(preset: preset, texture: texture, size: 128) {
                    images[preset.id] = img
                }
            }
            presetImages = images
        }
    }

    private func presetCard(_ preset: BulkFolderIconPreset) -> some View {
        let isCurrent = currentChoice == .preset(preset.id)
        let tagHint = preset.tags.prefix(3).map { "#\($0)" }.joined(separator: " ")
        return Button {
            onSelectPreset(preset)
        } label: {
            VStack(spacing: 5) {
                if let img = presetImages[preset.id] {
                    Image(nsImage: img)
                        .resizable()
                        .interpolation(.high)
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 58, height: 58)
                        .shadow(color: .black.opacity(0.14), radius: 5, y: 3)
                } else {
                    Image(systemName: preset.sfSymbol)
                        .frame(width: 58, height: 58)
                }
                Text(preset.name)
                    .font(.caption2.weight(isCurrent ? .semibold : .medium))
                    .foregroundStyle(isCurrent ? Color.accentColor : .primary)
                    .lineLimit(1)
                Text(tagHint)
                    .font(.system(size: 9))
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
            }
            .padding(8)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(isCurrent ? Color.accentColor.opacity(0.14) : Color.primary.opacity(0.03))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(isCurrent ? Color.accentColor : Color.primary.opacity(0.06), lineWidth: isCurrent ? 1.5 : 1)
            )
        }
        .buttonStyle(.plain)
        .help("\(preset.name) · \(preset.category.displayName)\n\(preset.tags.map { "#\($0)" }.joined(separator: " "))")
    }

    private func libraryIconCard(_ icon: FolderIcon) -> some View {
        let isCurrent = currentChoice == .library(icon.id)
        let needsDL = appState.needsDownload(for: icon)
        let tagHint = icon.tags.prefix(3).map { "#\($0)" }.joined(separator: " ")
        return Button {
            onSelectLibraryIcon(icon)
        } label: {
            VStack(spacing: 5) {
                ZStack(alignment: .topTrailing) {
                    LocalThumbnailImage(url: appState.iconURL(for: icon), maxPixelSize: 128)
                        .frame(width: 58, height: 58)
                    if needsDL {
                        Image(systemName: "icloud.and.arrow.down")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.teal)
                            .padding(3)
                            .background(Circle().fill(.background))
                    }
                }
                Text(icon.name)
                    .font(.caption2.weight(isCurrent ? .semibold : .medium))
                    .foregroundStyle(isCurrent ? Color.accentColor : .primary)
                    .lineLimit(1)
                Text(tagHint.isEmpty ? icon.category : tagHint)
                    .font(.system(size: 9))
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
            }
            .padding(8)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(isCurrent ? Color.accentColor.opacity(0.14) : Color.primary.opacity(0.03))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(isCurrent ? Color.accentColor : Color.primary.opacity(0.06), lineWidth: isCurrent ? 1.5 : 1)
            )
        }
        .buttonStyle(.plain)
        .help("\(icon.name) · \(icon.category)\n\(icon.tags.map { "#\($0)" }.joined(separator: " "))")
    }
}

private struct BulkFolderCardShell<Content: View>: View {
    let isSelected: Bool
    let isDisabled: Bool
    @ViewBuilder var content: (Bool) -> Content

    @State private var isHovered = false

    var body: some View {
        content(isHovered)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(
                        isSelected && !isDisabled
                            ? Color.primary.opacity(isHovered ? 0.055 : 0.036)
                            : Color.primary.opacity(isHovered ? 0.03 : 0.015)
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(
                        isSelected && !isDisabled
                            ? (isHovered ? Color.accentColor.opacity(0.65) : Color.accentColor.opacity(0.32))
                            : (isHovered ? Color.primary.opacity(0.16) : Color.primary.opacity(0.06)),
                        lineWidth: isSelected && !isDisabled ? 1.5 : 1
                    )
            )
            .animation(.easeOut(duration: 0.14), value: isHovered)
            .onHover { isHovered = $0 }
    }
}
