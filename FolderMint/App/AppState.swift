import AppKit
import Foundation
import Observation
import SwiftData
import SwiftUI

@MainActor
@Observable
final class AppState {
    // Navigation & selection
    var selectedSection: SidebarSection = .browse
    var selectedPackID: String? = nil
    var searchText: String = ""
    var selectedCategory: String = "All"

    // Cached observable snapshots from SwiftData
    var packs: [IconPack] = []
    var icons: [FolderIcon] = []
    var folderItems: [FolderItem] = []

    // Full-page inline workspace routes (replaces modal popups for core flows)
    var activeInlineRoute: InlineWorkspaceRoute? = nil
    var showOnboarding: Bool = false
    var showAIGeneratorSheet: Bool = false
    var activePreviewIcon: FolderIcon? = nil
    var preselectedFoldersForPreview: [SelectedFolder] = []
    var targetItemToReplace: FolderItem? = nil
    var pendingCustomImageEditor: CustomImageEditorPayload? = nil
    var pendingBulkParentFolder: URL? = nil

    // Feedback banners / alerts
    var alertTitle: String? = nil
    var alertMessage: String? = nil
    var showErrorAlert: Bool = false
    var toastMessage: String? = nil

    // Services
    let repository: FolderRepository
    let folderManager: FolderManager
    let iconManager: IconManager
    let imageProcessor: ImageProcessor
    let updateManager: UpdateManager
    let appearanceManager: AppearanceManager
    let packDownloadManager: PackDownloadManager
    let bulkSort = BulkSortSession()

    private let defaults: UserDefaults

    init(
        repository: FolderRepository,
        folderManager: FolderManager = FolderManager(),
        iconManager: IconManager = IconManager(),
        imageProcessor: ImageProcessor = ImageProcessor(),
        updateManager: UpdateManager? = nil,
        appearanceManager: AppearanceManager? = nil,
        defaults: UserDefaults = .standard
    ) {
        self.repository = repository
        self.folderManager = folderManager
        self.iconManager = iconManager
        self.imageProcessor = imageProcessor
        self.updateManager = updateManager ?? UpdateManager()
        self.appearanceManager = appearanceManager ?? AppearanceManager(defaults: defaults)
        self.packDownloadManager = PackDownloadManager(storagePaths: repository.storagePaths)
        self.defaults = defaults

        self.showOnboarding = !defaults.bool(forKey: DefaultsKey.hasCompletedOnboarding)

        repository.seedBundledCatalogIfNeeded()
        reloadAll()
        refreshFolderStatuses()
    }

    func reloadAll() {
        packs = repository.fetchPacks()
        icons = repository.fetchIcons()
        folderItems = repository.fetchFolderItems()
        packDownloadManager.refreshStates(for: packs)
    }

    func refreshFolderStatuses() {
        repository.refreshStatuses(using: folderManager)
        folderItems = repository.fetchFolderItems()
    }

    func completeOnboarding() {
        defaults.set(true, forKey: DefaultsKey.hasCompletedOnboarding)
        showOnboarding = false
    }

    // MARK: - Computed Filters

    var availableCategories: [String] {
        var cats = ["All"]
        let packCategories = packs.map(\.name)
        for name in packCategories where !cats.contains(name) {
            cats.append(name)
        }
        if !cats.contains("Custom") {
            cats.append("Custom")
        }
        return cats
    }

    var customIcons: [FolderIcon] {
        icons.filter(\.isImported).sorted { $0.createdAt > $1.createdAt }
    }

    var filteredIcons: [FolderIcon] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let normalizedQuery = query.hasPrefix("#") ? String(query.dropFirst()) : query
        return icons.filter { icon in
            let matchesCategory = selectedCategory == "All" || icon.category == selectedCategory
            let matchesQuery = normalizedQuery.isEmpty
                || icon.name.lowercased().contains(normalizedQuery)
                || icon.category.lowercased().contains(normalizedQuery)
                || icon.tags.contains(where: { $0.contains(normalizedQuery) })
            return matchesCategory && matchesQuery
        }
    }

    var favoriteIcons: [FolderIcon] {
        icons.filter(\.isFavorite).sorted { $0.name < $1.name }
    }

    var recentlyUsedIcons: [FolderIcon] {
        icons
            .filter { $0.lastUsedAt != nil }
            .sorted { ($0.lastUsedAt ?? .distantPast) > ($1.lastUsedAt ?? .distantPast) }
    }

    var recentFolders: [FolderItem] {
        Array(folderItems.prefix(6))
    }

    func iconURL(for icon: FolderIcon) -> URL? {
        if let full = repository.storagePaths.resolveIconURL(imagePath: icon.imagePath, isImported: icon.isImported, bundle: repository.bundle) {
            return full
        }
        if let preview = icon.previewImagePath {
            return repository.storagePaths.resolveIconURL(imagePath: preview, isImported: false, bundle: repository.bundle)
        }
        return nil
    }

    func fullIconURL(for icon: FolderIcon) -> URL? {
        repository.storagePaths.resolveIconURL(imagePath: icon.imagePath, isImported: icon.isImported, bundle: repository.bundle)
    }

    func pack(for icon: FolderIcon) -> IconPack? {
        guard let id = icon.packID else { return nil }
        return packs.first { $0.id == id }
    }

    func needsDownload(for icon: FolderIcon) -> Bool {
        if icon.isImported { return false }
        return fullIconURL(for: icon) == nil
    }

    func downloadPack(for icon: FolderIcon) async -> Bool {
        guard let p = pack(for: icon) else { return false }
        let ok = await packDownloadManager.downloadPack(p)
        if ok {
            ThumbnailCache.shared.clearAll()
            reloadAll()
            showToast("Downloaded \(p.name) pack")
        }
        return ok
    }

    func startDownloadAllRemainingPacks() {
        let remaining = packDownloadManager.remainingPacks(from: packs)
        guard !remaining.isEmpty else {
            showToast("All icon packs are already downloaded")
            return
        }
        packDownloadManager.downloadAllRemaining(
            packs: packs,
            onPackFinished: { [weak self] in
                guard let self else { return }
                ThumbnailCache.shared.clearAll()
                self.reloadAll()
            },
            onComplete: { [weak self] succeeded, failed in
                guard let self else { return }
                ThumbnailCache.shared.clearAll()
                self.reloadAll()
                if failed == 0 {
                    self.showToast("Downloaded all \(succeeded) icon packs")
                } else {
                    self.showToast("Downloaded \(succeeded) packs · \(failed) failed (retry anytime)")
                }
            }
        )
    }

    func removeAllDownloadedPacks() {
        packDownloadManager.removeAllDownloads(packs: packs)
        ThumbnailCache.shared.clearAll()
        reloadAll()
        showToast("Removed downloaded icon packs")
    }

    func coverURL(for pack: IconPack) -> URL? {
        repository.storagePaths.resolveIconURL(imagePath: pack.coverImagePath, isImported: false, bundle: repository.bundle)
    }

    func iconRecord(for id: String?) -> FolderIcon? {
        guard let id else { return nil }
        return icons.first { $0.id == id }
    }

    // MARK: - Actions

    func toggleFavorite(_ icon: FolderIcon) {
        repository.toggleFavorite(icon)
        reloadAll()
    }

    func deleteImportedIcon(_ icon: FolderIcon) {
        repository.deleteImportedIcon(icon)
        ThumbnailCache.shared.clearAll()
        reloadAll()
    }

    func presentPreview(for icon: FolderIcon, preselectedFolders: [URL] = []) {
        targetItemToReplace = nil
        let validated = folderManager.validateSelection(preselectedFolders)
        preselectedFoldersForPreview = validated
        activeInlineRoute = .previewApply(icon: icon, folders: validated)
    }

    func presentChangeIcon(for item: FolderItem) {
        let info = folderManager.resolveFolder(bookmark: item.bookmark, fallbackPath: item.folderPath)
        guard info.status != .missing else {
            presentError(title: "Folder Missing", message: "Locate “\(item.folderName)” before changing its icon.")
            return
        }
        targetItemToReplace = item
        let validated = folderManager.validateSelection([info.url])
        preselectedFoldersForPreview = validated
        if let icon = iconRecord(for: item.appliedIconID) ?? icons.first {
            activeInlineRoute = .previewApply(icon: icon, folders: validated)
        }
    }

    func handleImportImageFlow() {
        // Open full-page Custom Studio straight on the Image tab (with drag & drop + Choose Image button).
        presentCustomCreator(kind: .image, sourceURL: nil, existingIcon: nil)
    }

    func presentCustomCreator(
        kind: CustomIconKind = .symbol,
        sourceURL: URL? = nil,
        existingIcon: FolderIcon? = nil
    ) {
        let payload = CustomImageEditorPayload(
            initialKind: kind,
            sourceURL: sourceURL,
            existingIcon: existingIcon
        )
        activeInlineRoute = .customCreator(payload)
    }

    func presentAIGeneratedIconInStudio(sourceURL: URL, suggestedName: String) {
        let payload = CustomImageEditorPayload(
            initialKind: .image,
            sourceURL: sourceURL,
            existingIcon: nil,
            suggestedName: suggestedName.isEmpty ? "AI Folder" : suggestedName,
            subtypeOverride: "AI"
        )
        activeInlineRoute = .customCreator(payload)
    }

    func presentAIGenerator() {
        activeInlineRoute = .aiGenerator
    }

    // MARK: - Live Sidebar Progress Helpers

    var activeDownloadingPacks: [(pack: IconPack, progress: Double)] {
        packs.compactMap { pack in
            if case .downloading(let progress) = packDownloadManager.state(for: pack) {
                return (pack, progress)
            }
            return nil
        }
    }

    var isAnyPackDownloading: Bool {
        packDownloadManager.isBulkDownloading || !activeDownloadingPacks.isEmpty
    }

    var activePackDownloadProgress: Double? {
        if packDownloadManager.isBulkDownloading {
            let total = packDownloadManager.bulkTotalBytes
            guard total > 0 else { return nil }
            return min(1.0, Double(packDownloadManager.bulkBytesReceived) / Double(total))
        }
        let active = activeDownloadingPacks
        guard !active.isEmpty else { return nil }
        var totalReceived: Int64 = 0
        var totalExpected: Int64 = 0
        for entry in active {
            totalReceived += packDownloadManager.bytesReceivedByPack[entry.pack.id] ?? 0
            totalExpected += packDownloadManager.totalBytesByPack[entry.pack.id] ?? Int64(entry.pack.downloadSizeBytes ?? 0)
        }
        guard totalExpected > 0 else { return nil }
        return min(1.0, Double(totalReceived) / Double(totalExpected))
    }

    var activePackDownloadLabel: String? {
        guard isAnyPackDownloading else { return nil }
        if let progress = activePackDownloadProgress {
            return "\(Int((min(1.0, max(0.0, progress)) * 100).rounded()))%"
        }
        if packDownloadManager.isBulkDownloading, packDownloadManager.bulkTotalPacks > 0 {
            return "\(packDownloadManager.bulkCompletedPacks)/\(packDownloadManager.bulkTotalPacks)"
        }
        return "DL"
    }

    var activePackDownloadHelpText: String? {
        if packDownloadManager.isBulkDownloading {
            let rec = packDownloadManager.bulkBytesReceived
            let tot = packDownloadManager.bulkTotalBytes
            let base = packDownloadManager.bulkStatusText ?? "Downloading icon packs…"
            if tot > 0 {
                return "\(base) · \(PackDownloadManager.formatBytes(rec)) / \(PackDownloadManager.formatBytes(tot))"
            }
            return base
        }
        let active = activeDownloadingPacks
        guard let first = active.first else { return nil }
        if active.count == 1 {
            let rec = packDownloadManager.bytesReceivedByPack[first.pack.id] ?? 0
            let tot = packDownloadManager.totalBytesByPack[first.pack.id] ?? Int64(first.pack.downloadSizeBytes ?? 0)
            if tot > 0 {
                let pct = Int((min(1.0, Double(rec) / Double(tot)) * 100).rounded())
                return "Downloading \(first.pack.name) · \(PackDownloadManager.formatBytes(rec)) / \(PackDownloadManager.formatBytes(tot)) (\(pct)%)"
            }
            return "Downloading \(first.pack.name)…"
        }
        return "Downloading \(active.count) icon packs…"
    }

    func presentBulkCategorize(parentFolder: URL? = nil) {
        if let parentFolder {
            bulkSort.selectParentFolder(parentFolder)
        }
        bulkSort.markViewed()
        activeInlineRoute = .bulkCategorize
    }

    func bulkIconCandidates() -> [BulkIconCandidate] {
        icons.map { icon in
            BulkIconCandidate(
                id: icon.id,
                name: icon.name,
                category: icon.category,
                packID: icon.packID,
                tags: icon.tags,
                isImported: icon.isImported,
                isLocallyAvailable: !needsDownload(for: icon)
            )
        }
    }

    func missingPacks(for iconIDs: [String]) -> [IconPack] {
        var seen = Set<String>()
        var missing: [IconPack] = []
        for id in iconIDs {
            guard let icon = iconRecord(for: id), needsDownload(for: icon), let p = pack(for: icon) else {
                continue
            }
            if seen.insert(p.id).inserted {
                missing.append(p)
            }
        }
        return missing
    }

    func downloadPacks(
        _ targetPacks: [IconPack],
        onProgress: @escaping @MainActor (_ bytesReceived: Int64, _ bytesTotal: Int64, _ completedPacks: Int, _ totalPacks: Int, _ status: String) -> Void
    ) async -> (succeeded: Int, failed: Int) {
        var okCount = 0
        var failCount = 0
        var completedBytes: Int64 = 0
        var totalExpectedBytes: Int64 = targetPacks.reduce(Int64(0)) { $0 + Int64($1.downloadSizeBytes ?? 0) }
        let totalPacks = targetPacks.count

        for (index, pack) in targetPacks.enumerated() {
            let fallbackExpected = Int64(pack.downloadSizeBytes ?? 0)
            var lastPackBytes: Int64 = 0
            let status = "Downloading \(pack.name) (\(index + 1) of \(totalPacks))…"
            onProgress(completedBytes, totalExpectedBytes, index, totalPacks, status)

            let ok = await packDownloadManager.downloadPack(pack) { received, expected in
                lastPackBytes = received
                let currentTotal = completedBytes + received
                totalExpectedBytes = max(totalExpectedBytes, currentTotal + max(0, expected - received))
                onProgress(currentTotal, totalExpectedBytes, index, totalPacks, status)
            }
            completedBytes += (lastPackBytes > 0 ? lastPackBytes : fallbackExpected)
            if ok {
                okCount += 1
            } else {
                failCount += 1
            }
            onProgress(completedBytes, max(totalExpectedBytes, completedBytes), index + 1, totalPacks, status)
        }
        ThumbnailCache.shared.clearAll()
        reloadAll()
        return (okCount, failCount)
    }

    struct BulkApplyRequest: Sendable {
        let folder: SelectedFolder
        let iconID: String?
        let iconURL: URL
        let iconName: String
    }

    func applyBulkPlan(
        _ requests: [BulkApplyRequest],
        onProgress: @escaping @MainActor (_ completed: Int, _ total: Int, _ status: String) -> Void
    ) async -> [FolderActionResult] {
        var results: [FolderActionResult] = []
        results.reserveCapacity(requests.count)

        let backupsDir = repository.storagePaths.backupsURL
        let mgr = iconManager
        let fm = folderManager
        let repo = repository
        let total = requests.count

        for (index, req) in requests.enumerated() {
            onProgress(
                index,
                total,
                "Applying “\(req.iconName)” to \(req.folder.name) (\(index + 1)/\(total))…"
            )

            if !req.folder.isValid {
                results.append(
                    FolderActionResult(
                        folderName: req.folder.name,
                        folderPath: req.folder.path,
                        succeeded: false,
                        message: req.folder.validationMessage ?? "Invalid folder location."
                    )
                )
                onProgress(index + 1, total, "Processed \(index + 1)/\(total) folders")
                continue
            }

            do {
                let targetURL = req.folder.url
                let iconURL = req.iconURL
                let backup = try await Task.detached(priority: .userInitiated) {
                    try mgr.applyIcon(from: iconURL, to: targetURL, backupsDirectory: backupsDir)
                }.value
                let bookmark = fm.makeBookmark(for: targetURL)
                let matchedIcon = iconRecord(for: req.iconID)
                _ = repo.recordSuccessfulBulkApply(
                    folderURL: targetURL,
                    bookmark: bookmark,
                    appliedIcon: matchedIcon,
                    resolvedIconURL: iconURL,
                    hadPreviousCustomIcon: backup.hadPreviousCustomIcon,
                    newBackupURL: backup.previousBackupURL
                )
                results.append(
                    FolderActionResult(
                        folderName: req.folder.name,
                        folderPath: req.folder.path,
                        succeeded: true,
                        message: "Applied “\(req.iconName)”."
                    )
                )
            } catch {
                results.append(
                    FolderActionResult(
                        folderName: req.folder.name,
                        folderPath: req.folder.path,
                        succeeded: false,
                        message: error.localizedDescription
                    )
                )
            }

            onProgress(index + 1, total, "Applied \(index + 1)/\(total) folders")
            await Task.yield()
        }

        reloadAll()
        return results
    }

    func openChooseFoldersPage() {
        guard let icon = icons.first else { return }
        presentPreview(for: icon, preselectedFolders: [])
    }

    func closeInlineRoute() {
        activeInlineRoute = nil
    }

    func importImage(from url: URL) {
        let ext = url.pathExtension.lowercased()
        guard ImageProcessor.supportedExtensions.contains(ext) else {
            presentError(
                title: "Couldn’t Import Image",
                message: FolderMintError.unsupportedImageFormat(ext).localizedDescription
            )
            return
        }
        presentCustomCreator(kind: .image, sourceURL: url, existingIcon: nil)
    }

    func editImportedIcon(_ icon: FolderIcon) {
        guard icon.isImported, let url = iconURL(for: icon) else { return }
        let kind = CustomIconKind(rawValue: icon.customSubtype ?? "") ?? .image
        presentCustomCreator(kind: kind, sourceURL: url, existingIcon: icon)
    }

    func duplicateCustomIcon(_ icon: FolderIcon) {
        if let copy = repository.duplicateCustomIcon(icon) {
            reloadAll()
            showToast("Duplicated “\(copy.name)”")
        }
    }

    func handleDroppedURLsOnBrowse(_ urls: [URL]) {
        guard !urls.isEmpty else { return }
        let fm = FileManager.default
        var folders: [URL] = []
        var images: [URL] = []

        for url in urls {
            var isDir: ObjCBool = false
            if fm.fileExists(atPath: url.path, isDirectory: &isDir) {
                if isDir.boolValue {
                    folders.append(url)
                } else {
                    images.append(url)
                }
            }
        }

        if let firstImage = images.first, folders.isEmpty {
            importImage(from: firstImage)
            return
        }

        if !folders.isEmpty {
            let icon = activePreviewIcon ?? icons.first
            if let icon {
                presentPreview(for: icon, preselectedFolders: folders)
            }
        }
    }

    // MARK: - Apply & Restore

    func apply(icon: FolderIcon, to folders: [SelectedFolder]) async -> [FolderActionResult] {
        guard let iconURL = fullIconURL(for: icon) else {
            let pName = pack(for: icon)?.name ?? icon.category
            return folders.map {
                FolderActionResult(
                    folderName: $0.name,
                    folderPath: $0.path,
                    succeeded: false,
                    message: "Download the \(pName) pack first to apply this icon at full 1024×1024 resolution."
                )
            }
        }

        var results: [FolderActionResult] = []
        let backupsDir = repository.storagePaths.backupsURL
        let mgr = iconManager
        let fm = folderManager
        let repo = repository

        for folder in folders {
            if !folder.isValid {
                results.append(
                    FolderActionResult(
                        folderName: folder.name,
                        folderPath: folder.path,
                        succeeded: false,
                        message: folder.validationMessage ?? "Invalid folder location."
                    )
                )
                continue
            }

            do {
                let targetURL = folder.url
                let backup = try await Task.detached(priority: .userInitiated) {
                    try mgr.applyIcon(from: iconURL, to: targetURL, backupsDirectory: backupsDir)
                }.value
                let bookmark = fm.makeBookmark(for: folder.url)
                _ = repo.recordSuccessfulApply(
                    folderURL: folder.url,
                    bookmark: bookmark,
                    appliedIcon: icon,
                    resolvedIconURL: iconURL,
                    hadPreviousCustomIcon: backup.hadPreviousCustomIcon,
                    newBackupURL: backup.previousBackupURL
                )
                results.append(
                    FolderActionResult(
                        folderName: folder.name,
                        folderPath: folder.path,
                        succeeded: true,
                        message: "Applied “\(icon.name)”."
                    )
                )
            } catch {
                results.append(
                    FolderActionResult(
                        folderName: folder.name,
                        folderPath: folder.path,
                        succeeded: false,
                        message: error.localizedDescription
                    )
                )
            }
            // Yield so SwiftUI updates progress bar smoothly during bulk runs.
            await Task.yield()
        }

        reloadAll()
        return results
    }

    @discardableResult
    func restoreItem(_ item: FolderItem) -> FolderActionResult {
        let info = folderManager.resolveFolder(bookmark: item.bookmark, fallbackPath: item.folderPath)
        guard info.status != .missing else {
            let msg = "Folder can’t be found. Locate it first, or remove this record."
            repository.markRestoreFailed(item, errorMessage: msg)
            reloadAll()
            return FolderActionResult(folderName: item.folderName, folderPath: item.folderPath, succeeded: false, message: msg)
        }

        do {
            try iconManager.restoreIcon(
                at: info.url,
                hadPreviousCustomIcon: item.hadPreviousCustomIcon,
                previousBackupPath: item.previousIconPath
            )
            let restoredLabel = item.hadPreviousCustomIcon ? "Restored earlier custom icon." : "Restored macOS default icon."
            repository.removeFolderRecord(item, deleteBackup: true)
            reloadAll()
            showToast(restoredLabel)
            return FolderActionResult(folderName: item.folderName, folderPath: info.url.path, succeeded: true, message: restoredLabel)
        } catch {
            let msg = error.localizedDescription
            repository.markRestoreFailed(item, errorMessage: msg)
            reloadAll()
            return FolderActionResult(folderName: item.folderName, folderPath: info.url.path, succeeded: false, message: msg)
        }
    }

    func restoreAll() -> [FolderActionResult] {
        let snapshot = folderItems
        var results: [FolderActionResult] = []
        for item in snapshot {
            results.append(restoreItem(item))
        }
        reloadAll()
        return results
    }

    func relocateItem(_ item: FolderItem) {
        let picked = folderManager.pickFolders(allowMultiple: false)
        guard let url = picked.first else { return }
        item.folderPath = url.path
        item.folderName = url.lastPathComponent
        item.bookmark = folderManager.makeBookmark(for: url)
        item.status = .active
        item.lastError = nil
        try? repository.modelContext.save()
        reloadAll()
        showToast("Updated location for “\(item.folderName)”")
    }

    func removeRecord(_ item: FolderItem) {
        repository.removeFolderRecord(item, deleteBackup: true)
        reloadAll()
    }

    func clearHistory() {
        repository.clearHistoryAndBackups()
        reloadAll()
        showToast("Cleared history and backups")
    }

    func revealFolder(_ item: FolderItem) {
        let info = folderManager.resolveFolder(bookmark: item.bookmark, fallbackPath: item.folderPath)
        guard info.status != .missing else {
            presentError(title: "Folder Missing", message: "The folder at \(item.folderPath) could not be found.")
            return
        }
        folderManager.revealInFinder(info.url)
    }

    // MARK: - Messaging

    func presentError(title: String, message: String) {
        alertTitle = title
        alertMessage = message
        showErrorAlert = true
    }

    func showToast(_ message: String) {
        toastMessage = message
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2.8))
            if self.toastMessage == message {
                withAnimation(.easeOut(duration: 0.25)) {
                    self.toastMessage = nil
                }
            }
        }
    }
}
