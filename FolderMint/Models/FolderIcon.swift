import Foundation
import SwiftData

@Model
final class FolderIcon {
    var id: String = ""
    var name: String = ""
    var category: String = "Minimal"
    var imagePath: String = ""
    var previewImagePath: String? = nil
    var isFavorite: Bool = false
    var isImported: Bool = false
    var customSubtype: String? = nil
    var createdAt: Date = Date()
    var lastUsedAt: Date?
    var packID: String?
    var pack: IconPack?

    init(
        id: String,
        name: String,
        category: String,
        imagePath: String,
        previewImagePath: String? = nil,
        isFavorite: Bool = false,
        isImported: Bool = false,
        customSubtype: String? = nil,
        createdAt: Date = Date(),
        lastUsedAt: Date? = nil,
        packID: String? = nil,
        pack: IconPack? = nil
    ) {
        self.id = id
        self.name = name
        self.category = category
        self.imagePath = imagePath
        self.previewImagePath = previewImagePath
        self.isFavorite = isFavorite
        self.isImported = isImported
        self.customSubtype = customSubtype
        self.createdAt = createdAt
        self.lastUsedAt = lastUsedAt
        self.packID = packID
        self.pack = pack
    }
}
