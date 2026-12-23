import AppKit
import Foundation
import UniformTypeIdentifiers

@MainActor
final class FolderManager {
    private let permissionManager: PermissionManager

    init(permissionManager: PermissionManager = PermissionManager()) {
        self.permissionManager = permissionManager
    }

    func pickFolders(allowMultiple: Bool = true) -> [URL] {
        let panel = NSOpenPanel()
        panel.title = allowMultiple ? "Choose Folders" : "Choose a Folder"
        panel.prompt = "Select"
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = allowMultiple
        panel.canCreateDirectories = true
        panel.showsHiddenFiles = false
        return panel.runModal() == .OK ? panel.urls.map(\.standardizedFileURL) : []
    }

    func pickImage() -> URL? {
        let panel = NSOpenPanel()
        panel.title = "Import Image"
        panel.message = "Supported formats: PNG, JPEG, and HEIC."
        panel.prompt = "Import"
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = [.png, .jpeg, .heic, .heif]
        return panel.runModal() == .OK ? panel.url?.standardizedFileURL : nil
    }

    func validateSelection(_ urls: [URL]) -> [SelectedFolder] {
        urls.map { url in
            switch permissionManager.validateFolderURL(url) {
            case .success(let validURL):
                return SelectedFolder(url: validURL, isValid: true, validationMessage: nil)
            case .failure(let error):
                return SelectedFolder(url: url, isValid: false, validationMessage: error.localizedDescription)
            }
        }
    }

    func makeBookmark(for url: URL) -> Data? {
        try? url.standardizedFileURL.bookmarkData(
            options: [],
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )
    }

    /// Resolves a stored folder record via bookmark first, falling back to its last known path.
    func resolveFolder(bookmark: Data?, fallbackPath: String) -> ResolvedFolderInfo {
        let fm = FileManager.default
        let fallbackURL = URL(fileURLWithPath: fallbackPath).standardizedFileURL

        if let bookmark {
            var isStale = false
            if let resolved = try? URL(
                resolvingBookmarkData: bookmark,
                options: [.withoutUI, .withoutMounting],
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            ) {
                let standardized = resolved.standardizedFileURL
                if fm.fileExists(atPath: standardized.path) {
                    let moved = standardized.path != fallbackURL.path
                    let refreshed = isStale ? makeBookmark(for: standardized) : nil
                    return ResolvedFolderInfo(
                        url: standardized,
                        status: moved ? .moved : .active,
                        refreshedBookmark: refreshed,
                        note: moved ? "Located moved folder at \(standardized.path)" : nil
                    )
                }
            }
        }

        if fm.fileExists(atPath: fallbackURL.path) {
            return ResolvedFolderInfo(
                url: fallbackURL,
                status: .active,
                refreshedBookmark: makeBookmark(for: fallbackURL),
                note: nil
            )
        }

        return ResolvedFolderInfo(
            url: fallbackURL,
            status: .missing,
            refreshedBookmark: nil,
            note: "Folder missing or deleted."
        )
    }

    func revealInFinder(_ url: URL) {
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }
}
