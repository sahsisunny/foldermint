import AppKit
import CoreGraphics
import Foundation
import ImageIO

@main
struct ArtGeneratorMain {
    static func main() throws {
        let cwd = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        let resourcesDir = cwd.appendingPathComponent("FolderMint/Resources")
        let iconPacksDir = resourcesDir.appendingPathComponent("IconPacks")
        let coversDir = iconPacksDir.appendingPathComponent("Covers")
        try ensureDir(coversDir)

        let catalogURL = iconPacksDir.appendingPathComponent("catalog.json")
        let existingData = try Data(contentsOf: catalogURL)
        let existingManifest = try JSONDecoder().decode(CatalogManifest.self, from: existingData)

        let corePackIDs: Set<String> = [
            "pack-minimal", "pack-gradient", "pack-aesthetic",
            "pack-leather", "pack-denim", "pack-developer",
            "pack-armored-tech", "pack-heroic", "pack-festivals",
        ]
        var allPacks = existingManifest.packs.filter { corePackIDs.contains($0.id) }.sorted { $0.sortOrder < $1.sortOrder }
        var allIcons = existingManifest.icons.filter { corePackIDs.contains($0.packID) }

        print("Generating 20 new icon packs (200 icons)...")
        var outputs: [PackOutput] = [
            try WorkOfficePack.generate(resourcesDir: resourcesDir, coversDir: coversDir),
            try StudentPack.generate(resourcesDir: resourcesDir, coversDir: coversDir),
            try CreatorPack.generate(resourcesDir: resourcesDir, coversDir: coversDir),
            try IndianFolkArtPack.generate(resourcesDir: resourcesDir, coversDir: coversDir),
            try TravelRidesPack.generate(resourcesDir: resourcesDir, coversDir: coversDir),
            try BlossomPack.generate(resourcesDir: resourcesDir, coversDir: coversDir),
            try CutePastelPack.generate(resourcesDir: resourcesDir, coversDir: coversDir),
            try StyleSelfPack.generate(resourcesDir: resourcesDir, coversDir: coversDir),
            try DevotionPack.generate(resourcesDir: resourcesDir, coversDir: coversDir),
            try NorseMythPack.generate(resourcesDir: resourcesDir, coversDir: coversDir),
            try DarkSorceryPack.generate(resourcesDir: resourcesDir, coversDir: coversDir),
            try NightCityPack.generate(resourcesDir: resourcesDir, coversDir: coversDir),
            try NatureSeasonsPack.generate(resourcesDir: resourcesDir, coversDir: coversDir),
            try RetroTechPack.generate(resourcesDir: resourcesDir, coversDir: coversDir),
            try PaperCraftPack.generate(resourcesDir: resourcesDir, coversDir: coversDir),
            try SpacePack.generate(resourcesDir: resourcesDir, coversDir: coversDir),
            try GamingPack.generate(resourcesDir: resourcesDir, coversDir: coversDir),
            try FoodKitchenPack.generate(resourcesDir: resourcesDir, coversDir: coversDir),
            try FitnessSportsPack.generate(resourcesDir: resourcesDir, coversDir: coversDir),
            try WeddingPack.generate(resourcesDir: resourcesDir, coversDir: coversDir),
            try LegendsOnePack.generate(resourcesDir: resourcesDir, coversDir: coversDir),
            try LegendsTwoPack.generate(resourcesDir: resourcesDir, coversDir: coversDir),
        ]

        let suitsA = try IronManSuitsA.generate(resourcesDir: resourcesDir)
        let suitsAMap = Dictionary(uniqueKeysWithValues: suitsA.rendered)
        let suitsB = try IronManSuitsB.generate(
            resourcesDir: resourcesDir,
            coversDir: coversDir,
            mark3: suitsAMap["im-mark-3"],
            mark6: suitsAMap["im-mark-6"],
            mark85: nil
        )
        outputs.append(PackOutput(
            pack: suitsB.pack,
            icons: suitsA.specs + suitsB.icons,
            rendered: suitsA.rendered + suitsB.rendered
        ))

        for output in outputs {
            print("  ✓ \(output.pack.name): \(output.icons.count) icons")
            allPacks.append(output.pack)
            allIcons.append(contentsOf: output.icons)
        }

        // Consolidate similar packs and drop visual/concept duplicates.
        let dropIconIDs: Set<String> = [
            "armor-crimson", "armor-tri-core", "armor-titanium", "armor-gold", "armor-nano",
            "heroic-shield", "heroic-portal", "heroic-crimson-web", "heroic-gamma", "heroic-nova",
        ]
        let dropPackIDs: Set<String> = ["pack-armored-tech", "pack-heroic", "pack-legends-two", "pack-blossom"]
        let movePack: [String: (String, String)] = [
            "pack-armored-tech": ("pack-iron-man-suits", "Iron Man Suits"),
            "pack-heroic": ("pack-legends-one", "Marvel"),
            "pack-legends-one": ("pack-legends-one", "Marvel"),
            "pack-legends-two": ("pack-legends-one", "Marvel"),
            "pack-blossom": ("pack-nature-seasons", "Nature & Blossom"),
            "pack-nature-seasons": ("pack-nature-seasons", "Nature & Blossom"),
        ]
        let renameIcon: [String: String] = [
            "study-notes": "Class Notes",
            "fest-hanami": "Hanami",
            "blossom-lavender": "Lavender Bloom",
        ]

        let cleanIcons = allIcons.filter { !dropIconIDs.contains($0.id) }.map { ic -> IconSpec in
            let target = movePack[ic.packID]
            return IconSpec(
                id: ic.id,
                name: renameIcon[ic.id] ?? ic.name,
                category: target?.1 ?? ic.category,
                packID: target?.0 ?? ic.packID,
                imagePath: ic.imagePath,
                isPaid: ic.isPaid
            )
        }

        let cleanPacks = allPacks.filter { !dropPackIDs.contains($0.id) }
            .sorted { $0.sortOrder < $1.sortOrder }
            .enumerated()
            .map { idx, p -> PackSpec in
                if p.id == "pack-legends-one" {
                    return PackSpec(id: p.id, name: "Marvel", description: "Twenty-five hero folders uniting Iron Man, Captain America, Thor, Hulk, Spider-Man, Wolverine, Deadpool, and cosmic icons.", coverImagePath: p.coverImagePath, isPaid: p.isPaid, sortOrder: idx)
                } else if p.id == "pack-iron-man-suits" {
                    return PackSpec(id: p.id, name: p.name, description: "Twenty-five armor folders spanning Mark I to Mark LXXXV, Hulkbuster, Starboost, Stealth Carbon, Cobalt, and Tactical HUD.", coverImagePath: p.coverImagePath, isPaid: p.isPaid, sortOrder: idx)
                } else if p.id == "pack-nature-seasons" {
                    return PackSpec(id: p.id, name: "Nature & Blossom", description: "Twenty organic outdoor and botanical folders spanning seasons, forests, deserts, sakura, lotus, rose, and wildflowers.", coverImagePath: p.coverImagePath, isPaid: p.isPaid, sortOrder: idx)
                }
                return PackSpec(id: p.id, name: p.name, description: p.description, coverImagePath: p.coverImagePath, isPaid: p.isPaid, sortOrder: idx)
            }

        let merged = CatalogManifest(version: 6, packs: cleanPacks, icons: cleanIcons)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(merged).write(to: catalogURL)
        print("Wrote catalog.json: \(cleanPacks.count) packs, \(cleanIcons.count) icons.")

        if let sheetA = ProcessInfo.processInfo.environment["CONTACT_SHEET_A"] {
            try saveContactSheet(entries: Array(outputs.prefix(10)).flatMap(\.rendered), to: URL(fileURLWithPath: sheetA))
        }
        if let sheetB = ProcessInfo.processInfo.environment["CONTACT_SHEET_B"] {
            try saveContactSheet(entries: Array(outputs.dropFirst(10)).flatMap(\.rendered), to: URL(fileURLWithPath: sheetB))
        }
    }

    private static func saveContactSheet(entries: [(String, CGImage)], to url: URL) throws {
        let cols = 10
        let rows = max(1, (entries.count + cols - 1) / cols)
        let cellW: CGFloat = 128
        let cellH: CGFloat = 106
        let iconSize: CGFloat = 90
        let halfH = CGFloat(rows) * cellH + 40
        let sheetW = Int(CGFloat(cols) * cellW + 48)
        let sheetH = Int(halfH * 2)
        let ctx = makeRectContext(width: sheetW, height: sheetH)

        ctx.setFillColor(RGB(0xF3F4F6).cg)
        ctx.fill(CGRect(x: 0, y: halfH, width: CGFloat(sheetW), height: halfH))
        ctx.setFillColor(RGB(0x181A20).cg)
        ctx.fill(CGRect(x: 0, y: 0, width: CGFloat(sheetW), height: halfH))

        for (idx, item) in entries.enumerated() {
            let r = idx / cols
            let c = idx % cols
            let x = 24 + CGFloat(c) * cellW + (cellW - iconSize) / 2
            let yLight = CGFloat(sheetH) - 24 - CGFloat(r + 1) * cellH + (cellH - iconSize) / 2
            let yDark = halfH - 24 - CGFloat(r + 1) * cellH + (cellH - iconSize) / 2
            ctx.draw(item.1, in: CGRect(x: x, y: yLight, width: iconSize, height: iconSize))
            ctx.draw(item.1, in: CGRect(x: x, y: yDark, width: iconSize, height: iconSize))
        }

        if let sheetImg = ctx.makeImage() {
            try savePNG(sheetImg, to: url)
            print("Saved contact sheet to \(url.path)")
        }
    }
}
