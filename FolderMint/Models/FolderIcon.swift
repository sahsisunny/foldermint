import Foundation
import SwiftData

@Model
final class FolderIcon {
    var id: String = ""
    var name: String = ""
    var category: String = "Minimal"
    var imagePath: String = ""
    var previewImagePath: String? = nil
    var tagsRaw: String = ""
    var isFavorite: Bool = false
    var isImported: Bool = false
    var customSubtype: String? = nil
    var createdAt: Date = Date()
    var lastUsedAt: Date?
    var packID: String?
    var pack: IconPack?

    var tags: [String] {
        get {
            tagsRaw
                .split(separator: ",")
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
        }
        set {
            var seen = Set<String>()
            let normalized = newValue
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
                .filter { !$0.isEmpty && seen.insert($0).inserted }
            tagsRaw = normalized.joined(separator: ",")
        }
    }

    init(
        id: String,
        name: String,
        category: String,
        imagePath: String,
        previewImagePath: String? = nil,
        tags: [String] = [],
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
        self.tagsRaw = tags
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
            .filter { !$0.isEmpty }
            .joined(separator: ",")
        self.isFavorite = isFavorite
        self.isImported = isImported
        self.customSubtype = customSubtype
        self.createdAt = createdAt
        self.lastUsedAt = lastUsedAt
        self.packID = packID
        self.pack = pack
    }
}
