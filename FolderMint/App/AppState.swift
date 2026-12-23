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
        return icons.filter { icon in
            let matchesCategory = selectedCategory == "All" || icon.category == selectedCategory
            let matchesQuery = query.isEmpty
                || icon.name.lowercased().contains(query)
                || icon.category.lowercased().contains(query)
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
