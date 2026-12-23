import Foundation
import SwiftData

@Model
final class FolderItem {
    var id: UUID = UUID()
    var folderName: String = ""
    var folderPath: String = ""
    var bookmark: Data?
    var appliedIconID: String?
    var appliedImagePath: String?
    var previousIconPath: String?
    var hadPreviousCustomIcon: Bool = false
    var customizedAt: Date = Date()
    var statusRaw: String = FolderItemStatus.active.rawValue
    var lastError: String?

    var status: FolderItemStatus {
        get { FolderItemStatus(rawValue: statusRaw) ?? .active }
        set { statusRaw = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        folderName: String,
        folderPath: String,
        bookmark: Data? = nil,
        appliedIconID: String? = nil,
        appliedImagePath: String? = nil,
        previousIconPath: String? = nil,
        hadPreviousCustomIcon: Bool = false,
        customizedAt: Date = Date(),
        status: FolderItemStatus = .active,
        lastError: String? = nil
    ) {
        self.id = id
        self.folderName = folderName
        self.folderPath = folderPath
        self.bookmark = bookmark
        self.appliedIconID = appliedIconID
        self.appliedImagePath = appliedImagePath
        self.previousIconPath = previousIconPath
        self.hadPreviousCustomIcon = hadPreviousCustomIcon
        self.customizedAt = customizedAt
        self.statusRaw = status.rawValue
        self.lastError = lastError
    }
}
