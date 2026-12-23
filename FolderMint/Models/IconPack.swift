import Foundation
import SwiftData

@Model
final class IconPack {
    var id: String = ""
    var name: String = ""
    var packDescription: String = ""
    var coverImagePath: String = ""
    var sortOrder: Int = 0
    var isBundled: Bool = true
    var downloadURL: String? = nil
    var downloadSizeBytes: Int? = nil
    var sha256: String? = nil
    @Relationship(deleteRule: .nullify, inverse: \FolderIcon.pack)
    var icons: [FolderIcon] = []

    init(
        id: String,
        name: String,
        packDescription: String,
        coverImagePath: String,
        sortOrder: Int = 0,
        isBundled: Bool = true,
        downloadURL: String? = nil,
        downloadSizeBytes: Int? = nil,
        sha256: String? = nil
    ) {
        self.id = id
        self.name = name
        self.packDescription = packDescription
        self.coverImagePath = coverImagePath
        self.sortOrder = sortOrder
        self.isBundled = isBundled
        self.downloadURL = downloadURL
        self.downloadSizeBytes = downloadSizeBytes
        self.sha256 = sha256
    }
}
