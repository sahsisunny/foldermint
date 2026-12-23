import Foundation
import SwiftData

@Model
final class IconPack {
    var id: String = ""
    var name: String = ""
    var packDescription: String = ""
    var coverImagePath: String = ""
    var sortOrder: Int = 0
    @Relationship(deleteRule: .nullify, inverse: \FolderIcon.pack)
    var icons: [FolderIcon] = []

    init(
        id: String,
        name: String,
        packDescription: String,
        coverImagePath: String,
        sortOrder: Int = 0
    ) {
        self.id = id
        self.name = name
        self.packDescription = packDescription
        self.coverImagePath = coverImagePath
        self.sortOrder = sortOrder
    }
}
