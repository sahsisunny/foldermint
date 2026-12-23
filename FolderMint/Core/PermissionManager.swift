import Foundation

struct PermissionManager: Sendable {
    private let protectedPrefixes: [String] = [
        "/System",
        "/usr",
        "/bin",
        "/sbin",
        "/etc",
        "/private/etc",
        "/dev",
        "/var/db",
        "/var/root",
        "/private/var/db",
        "/private/var/root",
        "/Library/Apple",
    ]

    func validateFolderURL(_ url: URL) -> Result<URL, FolderMintError> {
        let fm = FileManager.default
        let standardized = url.standardizedFileURL
        let path = standardized.path
        let displayName = standardized.lastPathComponent.isEmpty ? path : standardized.lastPathComponent

        var isDir: ObjCBool = false
        guard fm.fileExists(atPath: path, isDirectory: &isDir) else {
            return .failure(.folderMissing(path))
        }
        guard isDir.boolValue else {
            return .failure(.notAFolder(displayName))
        }

        // Block filesystem root and macOS SIP/system directories.
        if path == "/" || protectedPrefixes.contains(where: { path == $0 || path.hasPrefix($0 + "/") }) {
            return .failure(.systemProtected(displayName))
        }

        // Detect iCloud-synced Desktop or Documents root folders.
        if let iCloudBlockedName = checkICloudRootProtection(url: standardized) {
            return .failure(.iCloudRootBlocked(iCloudBlockedName))
        }

        // Check volume read-only status.
        if let resourceValues = try? standardized.resourceValues(forKeys: [.volumeIsReadOnlyKey]),
           resourceValues.volumeIsReadOnly == true {
            return .failure(.readOnlyLocation(displayName))
        }

        // Check user immutable flag (Finder "Locked" checkbox).
        if let resourceValues = try? standardized.resourceValues(forKeys: [.isUserImmutableKey]),
           resourceValues.isUserImmutable == true {
            return .failure(.readOnlyLocation(displayName))
        }

        // Check writability.
        if !fm.isWritableFile(atPath: path) {
            let recovery = "Grant access in System Settings → Privacy & Security → Files and Folders, or choose a folder you own."
            return .failure(.permissionDenied(displayName, recovery: recovery))
        }

        return .success(standardized)
    }

    func checkICloudRootProtection(url: URL) -> String? {
        let home = FileManager.default.homeDirectoryForCurrentUser.standardizedFileURL
        let path = url.standardizedFileURL.path
        let desktop = home.appendingPathComponent("Desktop").path
        let documents = home.appendingPathComponent("Documents").path

        let isDesktopRoot = path == desktop
        let isDocumentsRoot = path == documents
        guard isDesktopRoot || isDocumentsRoot else { return nil }

        let targetName = isDesktopRoot ? "Desktop" : "Documents"
        // Detect active iCloud Drive Desktop & Documents sync by checking ubiquity container or Desktop/Documents symlink/cloud marker.
        let iCloudDocsRoot = home.appendingPathComponent("Library/Mobile Documents/com~apple~CloudDocs/\(targetName)").path
        let fm = FileManager.default
        if fm.fileExists(atPath: iCloudDocsRoot) {
            // Check whether Desktop/Documents actually shares the iCloud item or reports ubiquitous status.
            if let values = try? url.resourceValues(forKeys: [.isUbiquitousItemKey]),
               values.isUbiquitousItem == true {
                return targetName
            }
            if let attrs = try? fm.attributesOfItem(atPath: path),
               let cloudAttrs = try? fm.attributesOfItem(atPath: iCloudDocsRoot),
               let id1 = attrs[.systemFileNumber] as? NSNumber,
               let id2 = cloudAttrs[.systemFileNumber] as? NSNumber,
               id1 == id2 {
                return targetName
            }
        }
        return nil
    }
}
