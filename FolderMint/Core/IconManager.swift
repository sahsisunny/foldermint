import AppKit
import Darwin
import Foundation

struct IconManager: Sendable {
    private let imageProcessor: ImageProcessor
    private let permissionManager: PermissionManager

    init(
        imageProcessor: ImageProcessor = ImageProcessor(),
        permissionManager: PermissionManager = PermissionManager()
    ) {
        self.imageProcessor = imageProcessor
        self.permissionManager = permissionManager
    }

    /// Detects whether a folder currently carries a custom macOS icon (either `Icon\r` or `kHasCustomIcon`).
    func hasCustomIcon(at folderURL: URL) -> Bool {
        let fm = FileManager.default
        let iconFilePath = folderURL.appendingPathComponent("Icon\r").path
        if fm.fileExists(atPath: iconFilePath) {
            return true
        }

        let xattrName = "com.apple.FinderInfo"
        let path = folderURL.path
        var buffer = [UInt8](repeating: 0, count: 32)
        let bytesRead = path.withCString { cPath in
            getxattr(cPath, xattrName, &buffer, buffer.count, 0, 0)
        }
        if bytesRead >= 10 {
            let flags = (UInt16(buffer[8]) << 8) | UInt16(buffer[9])
            let kHasCustomIcon: UInt16 = 0x0400
            return (flags & kHasCustomIcon) != 0
        }
        return false
    }

    func backupExistingCustomIconIfNeeded(at folderURL: URL, backupsDirectory: URL) throws -> (hadCustom: Bool, backupURL: URL?) {
        guard hasCustomIcon(at: folderURL) else {
            return (false, nil)
        }
        let existingImage = NSWorkspace.shared.icon(forFile: folderURL.path)
        let backupURL = try imageProcessor.saveBackupPNG(of: existingImage, to: backupsDirectory)
        return (true, backupURL)
    }

    func applyIcon(from imageURL: URL, to folderURL: URL, backupsDirectory: URL) throws -> (hadPreviousCustomIcon: Bool, previousBackupURL: URL?) {
        let validURL = try permissionManager.validateFolderURL(folderURL).get()
        guard let iconImage = imageProcessor.loadFullImage(from: imageURL) else {
            throw FolderMintError.iconLoadFailed(imageURL.lastPathComponent)
        }

        let backup = try backupExistingCustomIconIfNeeded(at: validURL, backupsDirectory: backupsDirectory)

        let success = NSWorkspace.shared.setIcon(iconImage, forFile: validURL.path, options: [])
        guard success else {
            // Remove newly created backup if applying failed so no orphan file remains.
            if let url = backup.backupURL {
                try? FileManager.default.removeItem(at: url)
            }
            throw FolderMintError.applyFailed(validURL.lastPathComponent)
        }

        NSWorkspace.shared.noteFileSystemChanged(validURL.path)
        return (backup.hadCustom, backup.backupURL)
    }

    func restoreIcon(
        at folderURL: URL,
        hadPreviousCustomIcon: Bool,
        previousBackupPath: String?
    ) throws {
        let validURL = try permissionManager.validateFolderURL(folderURL).get()

        let success: Bool
        if hadPreviousCustomIcon, let backupPath = previousBackupPath {
            let backupURL = URL(fileURLWithPath: backupPath)
            guard let previousImage = imageProcessor.loadFullImage(from: backupURL) else {
                throw FolderMintError.restoreFailed(validURL.lastPathComponent)
            }
            success = NSWorkspace.shared.setIcon(previousImage, forFile: validURL.path, options: [])
        } else {
            success = NSWorkspace.shared.setIcon(nil, forFile: validURL.path, options: [])
        }

        guard success else {
            throw FolderMintError.restoreFailed(validURL.lastPathComponent)
        }

        NSWorkspace.shared.noteFileSystemChanged(validURL.path)
    }

    func defaultFolderIcon() -> NSImage {
        NSWorkspace.shared.icon(for: .folder)
    }
}
