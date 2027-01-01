import AppKit
import Foundation
import Observation

/// Persistent, app-scoped background session for Bulk AI Sort so scanning,
/// Apple Intelligence classification, pack downloads, and icon application
/// continue running uninterrupted when the user switches pages.
@MainActor
@Observable
final class BulkSortSession {
    // Persistent workflow state
    var currentStep: Int = 1
    var parentFolderURL: URL? = nil
    var scannedSnapshots: [FirstLevelFolderSnapshot] = []
    var excludedFolderIDs: Set<String> = []

    var iconSourceMode: BulkIconSourceMode = .readyLibrary
    var selectedTexture: CustomTextureStyle = .smooth
    var preferAppleIntelligence: Bool = FolderCategorizer.isAppleIntelligenceAvailable
    var skipExistingCustomIcons: Bool = false
    var groupByCategory: Bool = true
    var useGridLayout: Bool = true

    // Live background task state (actual counts & bytes, never scaled guesses)
    var isPreviewScanning = false
    var isAnalyzing = false
    var analyzeCompletedCount: Int = 0
    var analyzeTotalCount: Int = 0
    var analyzeStatusText: String = ""
    var analyzeError: String? = nil

    var planItems: [BulkFolderPlanItem] = []
    var categoryOverrideChoices: [BulkFolderCategory: BulkIconChoice] = [:]

    var isDownloadingPacks = false
    var downloadBytesReceived: Int64 = 0
    var downloadBytesTotal: Int64 = 0
    var downloadCompletedPacks: Int = 0
    var downloadTotalPacks: Int = 0

    var isApplying = false
    var applyCompletedCount: Int = 0
    var applyTotalCount: Int = 0
    var applyStatusText: String = ""
    var results: [FolderActionResult]? = nil

    var analyzeProgress: Double? {
        guard analyzeTotalCount > 0, analyzeCompletedCount > 0 else { return nil }
        return min(1.0, Double(analyzeCompletedCount) / Double(analyzeTotalCount))
    }

    var downloadProgress: Double? {
        guard downloadBytesTotal > 0, downloadBytesReceived > 0 else { return nil }
        return min(1.0, Double(downloadBytesReceived) / Double(downloadBytesTotal))
    }

    var applyProgress: Double? {
        guard applyTotalCount > 0, applyCompletedCount > 0 else { return nil }
        return min(1.0, Double(applyCompletedCount) / Double(applyTotalCount))
    }

    // Unread background completion indicators for sidebar badge
    var isViewVisible = false
    var hasReadyReview = false
    var hasUnreadResults = false

    private var previewScanTask: Task<Void, Never>? = nil
    private var classifyTask: Task<Void, Never>? = nil
    private var applyTask: Task<Void, Never>? = nil

    // MARK: - Computed Status

    var isBusy: Bool {
        isPreviewScanning || isAnalyzing || isDownloadingPacks || isApplying
    }

    var applicableSnapshots: [FirstLevelFolderSnapshot] {
        scannedSnapshots.filter { isSnapshotApplicable($0) }
    }

    var selectedValidItems: [BulkFolderPlanItem] {
        planItems.filter { $0.isSelected && $0.snapshot.isValid }
    }

    var distinctCategories: [BulkFolderCategory] {
        let used = Set(planItems.map(\.category))
        return BulkFolderCategory.allCases.filter { used.contains($0) }
    }

    var aiClassifiedCount: Int {
        planItems.filter { $0.source == .appleIntelligence }.count
    }

    var sidebarProgressValue: Double? {
        if isDownloadingPacks {
            return downloadProgress
        }
        if isApplying {
            return applyProgress
        }
        if isAnalyzing {
            return analyzeProgress
        }
        return nil // Indeterminate spinner while actual count is 0 or preview scanning
    }

    var sidebarBadgeText: String? {
        if isDownloadingPacks {
            if let pct = downloadProgress {
                return "\(Int((pct * 100).rounded()))%"
            }
            if downloadTotalPacks > 0 {
                return "\(downloadCompletedPacks)/\(downloadTotalPacks)"
            }
            return "DL"
        }
        if isApplying {
            if applyTotalCount > 0 {
                return "\(applyCompletedCount)/\(applyTotalCount)"
            }
            return "Apply"
        }
        if isAnalyzing {
            if analyzeTotalCount > 0 {
                return "\(analyzeCompletedCount)/\(analyzeTotalCount)"
            }
            return "Scan"
        }
        if isPreviewScanning {
            return "Scan"
        }
        if hasUnreadResults {
            return "Done"
        }
        if hasReadyReview {
            return "Ready"
        }
        return nil
    }

    var sidebarHelpText: String? {
        if isDownloadingPacks || isApplying {
            return applyStatusText.isEmpty ? "Applying icons…" : applyStatusText
        }
        if isAnalyzing {
            return analyzeStatusText.isEmpty ? "Analyzing folders…" : analyzeStatusText
        }
        if isPreviewScanning {
            return "Scanning first-level subfolders…"
        }
        if hasUnreadResults {
            return "Bulk AI Sort finished — click to view results."
        }
        if hasReadyReview {
            return "Folders categorized — click to review & apply."
        }
        return nil
    }

    // MARK: - Selection & Scanning

    func markViewed() {
        isViewVisible = true
        hasReadyReview = false
        hasUnreadResults = false
    }

    func markHidden() {
        isViewVisible = false
    }

    func isSnapshotApplicable(_ snap: FirstLevelFolderSnapshot) -> Bool {
        guard snap.isValid else { return false }
        if skipExistingCustomIcons && snap.hasExistingCustomIcon { return false }
        return !excludedFolderIDs.contains(snap.id)
    }

    func selectParentFolder(_ url: URL) {
        let standardized = url.standardizedFileURL
        previewScanTask?.cancel()
        classifyTask?.cancel()

        parentFolderURL = standardized
        planItems = []
        scannedSnapshots = []
        excludedFolderIDs = []
        categoryOverrideChoices = [:]
        results = nil
        hasReadyReview = false
        hasUnreadResults = false
        analyzeError = nil
        isAnalyzing = false
        isPreviewScanning = true
        currentStep = 1

        previewScanTask = Task { @MainActor in
            do {
                let snapshots = try await Task.detached(priority: .userInitiated) {
                    try FolderCategorizer.scanFirstLevelSubfolders(in: standardized)
                }.value
                guard !Task.isCancelled, self.parentFolderURL == standardized else { return }
                self.scannedSnapshots = snapshots
                self.isPreviewScanning = false
            } catch {
                guard !Task.isCancelled, self.parentFolderURL == standardized else { return }
                self.scannedSnapshots = []
                self.isPreviewScanning = false
                self.analyzeError = error.localizedDescription
            }
        }
    }

    func clearParentFolder() {
        previewScanTask?.cancel()
        classifyTask?.cancel()
        parentFolderURL = nil
        scannedSnapshots = []
        excludedFolderIDs = []
        planItems = []
        categoryOverrideChoices = [:]
        results = nil
        hasReadyReview = false
        hasUnreadResults = false
        analyzeError = nil
        isPreviewScanning = false
        isAnalyzing = false
        analyzeCompletedCount = 0
        analyzeTotalCount = 0
        analyzeStatusText = ""
        currentStep = 1
    }

    func resetForAnotherFolder() {
        results = nil
        planItems = []
        scannedSnapshots = []
        excludedFolderIDs = []
        parentFolderURL = nil
        categoryOverrideChoices = [:]
        hasReadyReview = false
        hasUnreadResults = false
        analyzeError = nil
        downloadBytesReceived = 0
        downloadBytesTotal = 0
        downloadCompletedPacks = 0
        downloadTotalPacks = 0
        applyCompletedCount = 0
        applyTotalCount = 0
        applyStatusText = ""
        analyzeCompletedCount = 0
        analyzeTotalCount = 0
        analyzeStatusText = ""
        currentStep = 1
    }

    func handleSkipExistingChanged(_ skip: Bool) {
        guard skip else { return }
        for idx in planItems.indices where planItems[idx].snapshot.hasExistingCustomIcon {
            planItems[idx].isSelected = false
        }
    }

    // MARK: - Background Classification

    func startScanAndClassify(appState: AppState) {
        guard let parentURL = parentFolderURL, !isAnalyzing, !isApplying, !isDownloadingPacks else { return }
        classifyTask?.cancel()

        analyzeError = nil
        hasReadyReview = false
        isAnalyzing = true
        analyzeCompletedCount = 0
        analyzeTotalCount = 0
        analyzeStatusText = "Scanning first-level folders…"

        let useAI = preferAppleIntelligence && FolderCategorizer.isAppleIntelligenceAvailable
        let candidates = appState.bulkIconCandidates()
        let mode = iconSourceMode
        let skipCustom = skipExistingCustomIcons
        let cachedSnapshots = scannedSnapshots
        let excludedIDs = excludedFolderIDs

        classifyTask = Task { @MainActor in
            do {
                let snapshots: [FirstLevelFolderSnapshot]
                if !cachedSnapshots.isEmpty {
                    snapshots = cachedSnapshots
                } else {
                    snapshots = try await Task.detached(priority: .userInitiated) {
                        try FolderCategorizer.scanFirstLevelSubfolders(in: parentURL)
                    }.value
                    guard !Task.isCancelled else { return }
                    self.scannedSnapshots = snapshots
                }

                let selectedSnapshots = snapshots.filter { snap in
                    snap.isValid && (!skipCustom || !snap.hasExistingCustomIcon) && !excludedIDs.contains(snap.id)
                }

                guard !selectedSnapshots.isEmpty else {
                    self.isAnalyzing = false
                    self.planItems = []
                    self.analyzeError = "No applicable first-level folders selected in “\(parentURL.lastPathComponent)”."
                    return
                }

                self.analyzeCompletedCount = 0
                self.analyzeTotalCount = selectedSnapshots.count
                self.analyzeStatusText = useAI
                    ? "Analyzing with Apple Intelligence — 0/\(selectedSnapshots.count) folders…"
                    : "Classifying 0/\(selectedSnapshots.count) folders by name & rules…"

                let classifications = await FolderCategorizer.classifyFolders(
                    selectedSnapshots,
                    preferAppleIntelligence: useAI,
                    onProgress: { [weak self] completed, total, status in
                        Task { @MainActor in
                            guard let self, self.isAnalyzing else { return }
                            self.analyzeCompletedCount = completed
                            self.analyzeTotalCount = total
                            self.analyzeStatusText = status
                        }
                    }
                )

                guard !Task.isCancelled else { return }

                var built: [BulkFolderPlanItem] = []
                built.reserveCapacity(selectedSnapshots.count)

                for snap in selectedSnapshots {
                    let result = classifications[snap.id] ?? BulkClassificationOutput(
                        category: .other,
                        confidence: 0.25,
                        source: .smartRules,
                        reason: "Placed in General"
                    )

                    let assignedID: String?
                    switch mode {
                    case .generatedSet:
                        assignedID = nil
                    case .readyLibrary:
                        assignedID = FolderCategorizer.assignIconID(
                            for: result.category,
                            folderName: snap.name,
                            candidates: candidates,
                            availableOnly: true
                        )
                    case .fullCatalog:
                        assignedID = FolderCategorizer.assignIconID(
                            for: result.category,
                            folderName: snap.name,
                            candidates: candidates,
                            availableOnly: false
                        )
                    }

                    let assignedPresetID = FolderCategorizer.assignPresetID(
                        for: result.category,
                        folderName: snap.name,
                        extensions: snap.topExtensions
                    )

                    built.append(
                        BulkFolderPlanItem(
                            snapshot: snap,
                            isSelected: true,
                            category: result.category,
                            confidence: result.confidence,
                            source: result.source,
                            reason: result.reason,
                            assignedIconID: assignedID,
                            assignedPresetID: assignedPresetID,
                            iconChoice: .inherit
                        )
                    )
                }

                self.categoryOverrideChoices = [:]
                self.planItems = built
                self.analyzeCompletedCount = selectedSnapshots.count
                self.analyzeTotalCount = selectedSnapshots.count
                self.isAnalyzing = false
                self.currentStep = 2

                if !self.isViewVisible {
                    self.hasReadyReview = true
                    appState.showToast("Bulk AI Sort ready — \(built.count) folders categorized")
                }
            } catch {
                guard !Task.isCancelled else { return }
                self.isAnalyzing = false
                self.analyzeError = error.localizedDescription
            }
        }
    }

    // MARK: - Icon & Category Helpers

    func reassignLibraryIcons(appState: AppState) {
        let candidates = appState.bulkIconCandidates()
        for idx in planItems.indices {
            let item = planItems[idx]
            switch iconSourceMode {
            case .generatedSet:
                planItems[idx].assignedIconID = nil
            case .readyLibrary:
                planItems[idx].assignedIconID = FolderCategorizer.assignIconID(
                    for: item.category,
                    folderName: item.snapshot.name,
                    candidates: candidates,
                    availableOnly: true
                )
            case .fullCatalog:
                planItems[idx].assignedIconID = FolderCategorizer.assignIconID(
                    for: item.category,
                    folderName: item.snapshot.name,
                    candidates: candidates,
                    availableOnly: false
                )
            }
        }
    }

    func reassignCategory(for itemID: String, to newCategory: BulkFolderCategory, appState: AppState) {
        guard let idx = planItems.firstIndex(where: { $0.id == itemID }) else { return }
        planItems[idx].category = newCategory
        planItems[idx].source = .manual
        planItems[idx].reason = "Moved to \(newCategory.displayName)"
        planItems[idx].iconChoice = .inherit
        planItems[idx].assignedPresetID = FolderCategorizer.assignPresetID(
            for: newCategory,
            folderName: planItems[idx].snapshot.name,
            extensions: planItems[idx].snapshot.topExtensions
        )

        if iconSourceMode != .generatedSet {
            let candidates = appState.bulkIconCandidates()
            planItems[idx].assignedIconID = FolderCategorizer.assignIconID(
                for: newCategory,
                folderName: planItems[idx].snapshot.name,
                candidates: candidates,
                availableOnly: iconSourceMode == .readyLibrary
            )
        } else {
            planItems[idx].assignedIconID = nil
        }
    }

    func effectiveIconChoice(for item: BulkFolderPlanItem) -> BulkIconChoice {
        if item.iconChoice != .inherit {
            return item.iconChoice
        }
        if let catChoice = categoryOverrideChoices[item.category] {
            return catChoice
        }
        if iconSourceMode != .generatedSet, let assignedID = item.assignedIconID {
            return .library(assignedID)
        }
        if let presetID = item.assignedPresetID {
            return .preset(presetID)
        }
        return .generated
    }

    func effectiveLibraryIconID(for item: BulkFolderPlanItem) -> String? {
        if case .library(let id) = effectiveIconChoice(for: item) {
            return id
        }
        return nil
    }

    func applyPickedChoice(_ choice: BulkIconChoice, toCategory cat: BulkFolderCategory) {
        if choice == .generated {
            categoryOverrideChoices.removeValue(forKey: cat)
        } else {
            categoryOverrideChoices[cat] = choice
        }
        for idx in planItems.indices where planItems[idx].category == cat {
            planItems[idx].iconChoice = choice == .generated ? .generated : .inherit
            if choice == .generated && iconSourceMode == .generatedSet {
                planItems[idx].assignedIconID = nil
            }
        }
    }

    func applyPickedChoice(_ choice: BulkIconChoice, toFolderID id: String) {
        guard let idx = planItems.firstIndex(where: { $0.id == id }) else { return }
        planItems[idx].iconChoice = choice
    }

    /// Quickly switches a folder to the next related icon (prefers icons not already used by sibling folders in the same category).
    @discardableResult
    func cycleRelatedIcon(for itemID: String, appState: AppState) -> BulkIconChoice? {
        guard let idx = planItems.firstIndex(where: { $0.id == itemID }) else { return nil }
        let item = planItems[idx]
        let current = effectiveIconChoice(for: item)

        let pool = relatedIconChoices(for: item, appState: appState)
        guard pool.count > 1 else { return nil }

        // Track icons already assigned to other folders in the same category so siblings diversify immediately.
        let siblingChoices: Set<BulkIconChoice> = Set(
            planItems.enumerated().compactMap { offset, other in
                guard offset != idx, other.category == item.category else { return nil }
                return effectiveIconChoice(for: other)
            }
        )

        let currentIndex = pool.firstIndex(of: current) ?? -1

        // Pass 1: next related choice NOT currently used by a sibling in this category.
        for step in 1...pool.count {
            let candidate = pool[(currentIndex + step) % pool.count]
            if candidate != current && !siblingChoices.contains(candidate) {
                planItems[idx].iconChoice = candidate
                return candidate
            }
        }

        // Pass 2: if every related icon is already in use, simply advance to the next related choice.
        let next = pool[(currentIndex + 1) % pool.count]
        planItems[idx].iconChoice = next
        return next
    }

    func relatedIconChoices(for item: BulkFolderPlanItem, appState: AppState) -> [BulkIconChoice] {
        var choices: [BulkIconChoice] = []
        var seen = Set<BulkIconChoice>()

        func append(_ choice: BulkIconChoice) {
            if seen.insert(choice).inserted {
                choices.append(choice)
            }
        }

        if iconSourceMode != .generatedSet {
            let candidates = appState.bulkIconCandidates()
            let availableOnly = iconSourceMode == .readyLibrary
            let filtered = availableOnly ? candidates.filter(\.isLocallyAvailable) : candidates
            let rankedIDs = FolderCategorizer.relatedLibraryIconIDs(
                for: item.category,
                folderName: item.snapshot.name,
                candidates: filtered
            )
            for id in rankedIDs {
                append(.library(id))
            }
        }

        // Follow with related offline presets (or show them first in Cohesive Set mode).
        for preset in FolderCategorizer.presets(for: item.category) {
            append(.preset(preset.id))
        }

        return choices
    }

    // MARK: - Background Download & Apply

    func startDownloadAndApply(missingPacks: [IconPack], appState: AppState) {
        guard !isApplying, !isDownloadingPacks else { return }
        applyTask?.cancel()
        isDownloadingPacks = true
        isApplying = false
        hasUnreadResults = false
        downloadBytesReceived = 0
        downloadBytesTotal = missingPacks.reduce(Int64(0)) { $0 + Int64($1.downloadSizeBytes ?? 0) }
        downloadCompletedPacks = 0
        downloadTotalPacks = missingPacks.count
        applyCompletedCount = 0
        applyTotalCount = selectedValidItems.count
        applyStatusText = "Downloading \(missingPacks.count) icon packs…"

        applyTask = Task { @MainActor in
            let dl = await appState.downloadPacks(missingPacks) { [weak self] received, totalBytes, completedPacks, totalPacks, status in
                guard let self else { return }
                self.downloadBytesReceived = received
                self.downloadBytesTotal = totalBytes
                self.downloadCompletedPacks = completedPacks
                self.downloadTotalPacks = totalPacks
                if totalBytes > 0 {
                    let pct = Int((min(1.0, Double(received) / Double(totalBytes)) * 100).rounded())
                    self.applyStatusText = "\(status) · \(PackDownloadManager.formatBytes(received)) / \(PackDownloadManager.formatBytes(totalBytes)) (\(pct)%)"
                } else {
                    self.applyStatusText = status
                }
            }
            self.isDownloadingPacks = false
            self.isApplying = true
            if dl.failed > 0 {
                appState.showToast("Downloaded \(dl.succeeded) packs · \(dl.failed) failed")
            }
            await self.executeApply(appState: appState)
        }
    }

    func startApply(appState: AppState) {
        guard !isApplying, !isDownloadingPacks else { return }
        applyTask?.cancel()
        isDownloadingPacks = false
        isApplying = true
        hasUnreadResults = false
        applyCompletedCount = 0
        applyTotalCount = selectedValidItems.count
        applyStatusText = "Preparing 0/\(applyTotalCount) folders…"

        applyTask = Task { @MainActor in
            await self.executeApply(appState: appState)
        }
    }

    private func executeApply(appState: AppState) async {
        let targets = selectedValidItems
        let outputDir = appState.repository.storagePaths.bulkCategoryIconsURL
        let texture = selectedTexture

        var requests: [AppState.BulkApplyRequest] = []
        var preFailures: [FolderActionResult] = []
        var renderedCategoryCache: [BulkFolderCategory: URL] = [:]
        var renderedPresetCache: [String: URL] = [:]

        for item in targets {
            let folder = SelectedFolder(
                url: item.snapshot.url,
                isValid: item.snapshot.isValid,
                validationMessage: item.snapshot.validationMessage
            )

            switch effectiveIconChoice(for: item) {
            case .library(let iconID):
                if let icon = appState.iconRecord(for: iconID) {
                    if let url = appState.fullIconURL(for: icon) {
                        requests.append(
                            AppState.BulkApplyRequest(
                                folder: folder,
                                iconID: icon.id,
                                iconURL: url,
                                iconName: icon.name
                            )
                        )
                    } else {
                        let packName = appState.pack(for: icon)?.name ?? icon.category
                        preFailures.append(
                            FolderActionResult(
                                folderName: folder.name,
                                folderPath: folder.path,
                                succeeded: false,
                                message: "Download the \(packName) pack first to apply “\(icon.name)”."
                            )
                        )
                    }
                } else {
                    preFailures.append(
                        FolderActionResult(
                            folderName: folder.name,
                            folderPath: folder.path,
                            succeeded: false,
                            message: "Selected icon could not be found."
                        )
                    )
                }

            case .preset(let presetID):
                if let preset = FolderCategorizer.preset(for: presetID) {
                    do {
                        let url: URL
                        if let cached = renderedPresetCache[preset.id] {
                            url = cached
                        } else {
                            url = try FolderCategorizer.ensurePresetIconPNG(
                                preset: preset,
                                texture: texture,
                                outputDirectory: outputDir
                            )
                            renderedPresetCache[preset.id] = url
                        }
                        requests.append(
                            AppState.BulkApplyRequest(
                                folder: folder,
                                iconID: nil,
                                iconURL: url,
                                iconName: "\(preset.name) (\(texture.rawValue))"
                            )
                        )
                    } catch {
                        preFailures.append(
                            FolderActionResult(
                                folderName: folder.name,
                                folderPath: folder.path,
                                succeeded: false,
                                message: "Couldn’t generate icon: \(error.localizedDescription)"
                            )
                        )
                    }
                }

            case .generated, .inherit:
                do {
                    let url: URL
                    if let cached = renderedCategoryCache[item.category] {
                        url = cached
                    } else {
                        url = try FolderCategorizer.ensureCategoryIconPNG(
                            category: item.category,
                            texture: texture,
                            outputDirectory: outputDir
                        )
                        renderedCategoryCache[item.category] = url
                    }
                    requests.append(
                        AppState.BulkApplyRequest(
                            folder: folder,
                            iconID: nil,
                            iconURL: url,
                            iconName: "\(item.category.displayName) (\(texture.rawValue))"
                        )
                    )
                } catch {
                    preFailures.append(
                        FolderActionResult(
                            folderName: folder.name,
                            folderPath: folder.path,
                            succeeded: false,
                            message: "Couldn’t generate icon: \(error.localizedDescription)"
                        )
                    )
                }
            }
        }

        applyCompletedCount = 0
        applyTotalCount = requests.count + preFailures.count

        let appliedResults = await appState.applyBulkPlan(requests) { [weak self] completed, total, status in
            guard let self else { return }
            self.applyCompletedCount = completed
            self.applyTotalCount = total + preFailures.count
            self.applyStatusText = status
        }

        let combined = appliedResults + preFailures
        self.applyCompletedCount = combined.count
        self.applyTotalCount = combined.count
        self.isApplying = false
        self.isDownloadingPacks = false
        self.results = combined
        self.currentStep = 3

        let ok = combined.filter(\.succeeded).count
        if !self.isViewVisible {
            self.hasUnreadResults = true
            appState.showToast("Bulk AI Sort done — updated \(ok) \(ok == 1 ? "folder" : "folders")")
        } else if ok > 0 && preFailures.isEmpty && combined.allSatisfy(\.succeeded) {
            appState.showToast("Sorted \(ok) \(ok == 1 ? "folder" : "folders")")
        }
    }
}
