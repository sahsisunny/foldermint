import AppKit
import ImageIO
import SwiftData
import SwiftUI
import UniformTypeIdentifiers
import XCTest
@testable import FolderMint

@MainActor
final class FolderMintTests: XCTestCase {
    nonisolated(unsafe) private var tempRoot: URL!

    override func setUpWithError() throws {
        tempRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("FolderMintTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempRoot, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        if let tempRoot {
            try? FileManager.default.removeItem(at: tempRoot)
        }
    }

    private func makeTestPNG(at url: URL, color: NSColor, size: Int = 256) throws {
        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        let ctx = CGContext(
            data: nil,
            width: size,
            height: size,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        ctx.setFillColor(color.cgColor)
        ctx.fill(CGRect(x: 0, y: 0, width: size, height: size))
        let img = ctx.makeImage()!
        let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(dest, img, nil)
        XCTAssertTrue(CGImageDestinationFinalize(dest))
    }

    private func makeTestJPEG(at url: URL, size: Int = 128) throws {
        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        let ctx = CGContext(
            data: nil,
            width: size,
            height: size,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: cs,
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        )!
        ctx.setFillColor(NSColor.systemOrange.cgColor)
        ctx.fill(CGRect(x: 0, y: 0, width: size, height: size))
        let img = ctx.makeImage()!
        let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.jpeg.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(dest, img, nil)
        XCTAssertTrue(CGImageDestinationFinalize(dest))
    }

    private func makeTestHEIC(at url: URL, size: Int = 128) throws {
        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        let ctx = CGContext(
            data: nil,
            width: size,
            height: size,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: cs,
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        )!
        ctx.setFillColor(NSColor.systemIndigo.cgColor)
        ctx.fill(CGRect(x: 0, y: 0, width: size, height: size))
        let img = ctx.makeImage()!
        let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.heic.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(dest, img, nil)
        XCTAssertTrue(CGImageDestinationFinalize(dest))
    }

    private func makeInMemoryContainer() throws -> ModelContainer {
        let schema = Schema([FolderIcon.self, FolderItem.self, IconPack.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, configurations: [config])
    }

    // MARK: - Image Validation

    func testImageProcessorImportsValidPNGAndJPEGAndHEIC() throws {
        let processor = ImageProcessor()
        let importsDir = tempRoot.appendingPathComponent("Imports", isDirectory: true)
        let pngURL = tempRoot.appendingPathComponent("sample.png")
        let jpgURL = tempRoot.appendingPathComponent("photo.jpg")
        let heicURL = tempRoot.appendingPathComponent("shot.heic")
        try makeTestPNG(at: pngURL, color: .systemBlue)
        try makeTestJPEG(at: jpgURL)
        try makeTestHEIC(at: heicURL)

        let importedPNG = try processor.validateAndImport(sourceURL: pngURL, into: importsDir)
        let importedJPG = try processor.validateAndImport(sourceURL: jpgURL, into: importsDir)
        let importedHEIC = try processor.validateAndImport(sourceURL: heicURL, into: importsDir)

        XCTAssertTrue(FileManager.default.fileExists(atPath: importedPNG.savedURL.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: importedJPG.savedURL.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: importedHEIC.savedURL.path))
        XCTAssertEqual(importedPNG.displayName, "sample")
        XCTAssertEqual(importedJPG.displayName, "photo")
        XCTAssertEqual(importedHEIC.displayName, "shot")
    }

    func testImageProcessorRejectsUnsupportedAndCorruptFiles() throws {
        let processor = ImageProcessor()
        let importsDir = tempRoot.appendingPathComponent("Imports", isDirectory: true)

        let txtURL = tempRoot.appendingPathComponent("notes.txt")
        try "hello".write(to: txtURL, atomically: true, encoding: .utf8)
        XCTAssertThrowsError(try processor.validateAndImport(sourceURL: txtURL, into: importsDir))

        let fakePNG = tempRoot.appendingPathComponent("fake.png")
        try "not actually a png".write(to: fakePNG, atomically: true, encoding: .utf8)
        XCTAssertThrowsError(try processor.validateAndImport(sourceURL: fakePNG, into: importsDir))
    }

    // MARK: - Permissions

    func testPermissionManagerRejectsSystemAndMissingAndFiles() throws {
        let pm = PermissionManager()

        switch pm.validateFolderURL(URL(fileURLWithPath: "/System")) {
        case .success: XCTFail("Expected /System to be rejected")
        case .failure(let err): XCTAssertNotNil(err.errorDescription)
        }

        switch pm.validateFolderURL(tempRoot.appendingPathComponent("does-not-exist")) {
        case .success: XCTFail("Expected missing folder to be rejected")
        case .failure: break
        }

        let fileURL = tempRoot.appendingPathComponent("file.txt")
        try "x".write(to: fileURL, atomically: true, encoding: .utf8)
        switch pm.validateFolderURL(fileURL) {
        case .success: XCTFail("Expected regular file to be rejected")
        case .failure: break
        }

        let validDir = tempRoot.appendingPathComponent("ValidProject", isDirectory: true)
        try FileManager.default.createDirectory(at: validDir, withIntermediateDirectories: true)
        switch pm.validateFolderURL(validDir) {
        case .success(let resolved): XCTAssertEqual(resolved.path, validDir.standardizedFileURL.path)
        case .failure(let err): XCTFail("Expected valid folder, got \(err)")
        }
    }

    // MARK: - Icon Apply, Backup & Restore

    func testIconApplyBackupAndRestoreDefaultAndPreviousCustom() throws {
        let iconManager = IconManager()
        let backupsDir = tempRoot.appendingPathComponent("Backups", isDirectory: true)
        let folderURL = tempRoot.appendingPathComponent("TargetFolder", isDirectory: true)
        try FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)

        let icon1URL = tempRoot.appendingPathComponent("icon1.png")
        let icon2URL = tempRoot.appendingPathComponent("icon2.png")
        try makeTestPNG(at: icon1URL, color: .systemRed)
        try makeTestPNG(at: icon2URL, color: .systemGreen)

        XCTAssertFalse(iconManager.hasCustomIcon(at: folderURL))

        // First apply: folder had NO previous custom icon.
        let firstBackup = try iconManager.applyIcon(from: icon1URL, to: folderURL, backupsDirectory: backupsDir)
        XCTAssertFalse(firstBackup.hadPreviousCustomIcon)
        XCTAssertNil(firstBackup.previousBackupURL)
        XCTAssertTrue(iconManager.hasCustomIcon(at: folderURL))

        // Second apply: folder NOW has a custom icon (red), so a backup PNG should be saved.
        let secondBackup = try iconManager.applyIcon(from: icon2URL, to: folderURL, backupsDirectory: backupsDir)
        XCTAssertTrue(secondBackup.hadPreviousCustomIcon)
        let savedBackup = try XCTUnwrap(secondBackup.previousBackupURL)
        XCTAssertTrue(FileManager.default.fileExists(atPath: savedBackup.path))

        // Restore previous custom icon (should keep custom icon set).
        try iconManager.restoreIcon(at: folderURL, hadPreviousCustomIcon: true, previousBackupPath: savedBackup.path)
        XCTAssertTrue(iconManager.hasCustomIcon(at: folderURL))

        // Restore macOS default icon (should clear custom icon marker).
        try iconManager.restoreIcon(at: folderURL, hadPreviousCustomIcon: false, previousBackupPath: nil)
        XCTAssertFalse(iconManager.hasCustomIcon(at: folderURL))
    }

    // MARK: - Bookmark Tracking for Moved Folders

    func testBookmarkTracksMovedFolder() throws {
        let fm = FolderManager()
        let original = tempRoot.appendingPathComponent("OriginalName", isDirectory: true)
        let moved = tempRoot.appendingPathComponent("RenamedFolder", isDirectory: true)
        try FileManager.default.createDirectory(at: original, withIntermediateDirectories: true)

        let bookmark = try XCTUnwrap(fm.makeBookmark(for: original))
        try FileManager.default.moveItem(at: original, to: moved)

        let info = fm.resolveFolder(bookmark: bookmark, fallbackPath: original.path)
        XCTAssertEqual(info.status, .moved)
        XCTAssertEqual(info.url.path, moved.standardizedFileURL.path)
    }

    // MARK: - Repository Seeding & Apply Record Semantics

    func testCatalogSeedingAndIdempotencyAndReapplyPreservesOriginalBackupFlag() throws {
        let container = try makeInMemoryContainer()
        let storage = StoragePaths(rootURL: tempRoot.appendingPathComponent("AppSupport", isDirectory: true))
        let repo = FolderRepository(modelContext: container.mainContext, storagePaths: storage)

        repo.seedBundledCatalogIfNeeded()
        let firstIcons = repo.fetchIcons()
        let firstPacks = repo.fetchPacks()
        XCTAssertEqual(firstPacks.count, 28)
        XCTAssertEqual(firstIcons.count, 320)

        // Toggle favorite and re-seed — favorites must persist.
        let slate = try XCTUnwrap(firstIcons.first(where: { $0.id == "minimal-slate" }))
        repo.toggleFavorite(slate)
        repo.seedBundledCatalogIfNeeded()
        XCTAssertEqual(repo.fetchIcons().count, 320)
        XCTAssertTrue(repo.fetchFavorites().contains(where: { $0.id == "minimal-slate" }))

        // Apply twice to the same folder; second apply must preserve original hadPreviousCustomIcon == false!
        let folder = tempRoot.appendingPathComponent("ProjectA", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let dummyIconURL = tempRoot.appendingPathComponent("dummy.png")
        try makeTestPNG(at: dummyIconURL, color: .systemTeal)
        let strayBackup = tempRoot.appendingPathComponent("stray.png")
        try makeTestPNG(at: strayBackup, color: .systemPurple)

        let item1 = repo.recordSuccessfulApply(
            folderURL: folder,
            bookmark: nil,
            appliedIcon: slate,
            resolvedIconURL: dummyIconURL,
            hadPreviousCustomIcon: false,
            newBackupURL: nil
        )
        XCTAssertFalse(item1.hadPreviousCustomIcon)

        let item2 = repo.recordSuccessfulApply(
            folderURL: folder,
            bookmark: nil,
            appliedIcon: slate,
            resolvedIconURL: dummyIconURL,
            hadPreviousCustomIcon: true,
            newBackupURL: strayBackup
        )
        XCTAssertEqual(item1.id, item2.id)
        XCTAssertFalse(item2.hadPreviousCustomIcon)
        XCTAssertNil(item2.previousIconPath)
        XCTAssertFalse(FileManager.default.fileExists(atPath: strayBackup.path))

        // Clear history cleans records.
        repo.clearHistoryAndBackups()
        XCTAssertTrue(repo.fetchFolderItems().isEmpty)
    }

    // MARK: - Bundled WebP Assets & Update Comparison

    func testBundledCatalogWebPAssetsLoadAndApplyLosslessly() throws {
        let container = try makeInMemoryContainer()
        let storage = StoragePaths(rootURL: tempRoot.appendingPathComponent("AppSupportWebP", isDirectory: true))
        let repo = FolderRepository(modelContext: container.mainContext, storagePaths: storage)
        repo.seedBundledCatalogIfNeeded()

        let packs = repo.fetchPacks()
        let icons = repo.fetchIcons()
        XCTAssertEqual(packs.count, 28)
        XCTAssertEqual(icons.count, 320)

        let packsByID = Dictionary(uniqueKeysWithValues: packs.map { ($0.id, $0) })
        let processor = ImageProcessor()
        for pack in packs {
            XCTAssertTrue(pack.coverImagePath.hasSuffix(".webp"), "Expected WebP cover: \(pack.coverImagePath)")
            let url = try XCTUnwrap(storage.resolveIconURL(imagePath: pack.coverImagePath, isImported: false))
            XCTAssertNotNil(ThumbnailCache.loadDownsampledImage(from: url, maxPixelSize: 256), "Failed cover decode: \(pack.id)")
            if !pack.isBundled {
                let dl = try XCTUnwrap(pack.downloadURL, "Missing downloadURL for remote pack: \(pack.id)")
                XCTAssertTrue(dl.hasPrefix("https://"), "Expected HTTPS downloadURL for \(pack.id)")
                XCTAssertGreaterThan(pack.downloadSizeBytes ?? 0, 0, "Expected downloadSizeBytes for \(pack.id)")
                XCTAssertEqual(pack.sha256?.count, 64, "Expected 64-char SHA-256 for \(pack.id)")
            }
        }
        for icon in icons {
            XCTAssertTrue(icon.imagePath.hasSuffix(".webp"), "Expected WebP icon: \(icon.imagePath)")
            let pack = icon.packID.flatMap { packsByID[$0] }
            if pack?.isBundled ?? true {
                XCTAssertNotNil(storage.resolveIconURL(imagePath: icon.imagePath, isImported: false), "Missing bundled icon file: \(icon.id)")
            } else {
                let previewPath = try XCTUnwrap(icon.previewImagePath, "Missing previewImagePath for remote icon: \(icon.id)")
                XCTAssertTrue(previewPath.hasSuffix(".webp"), "Expected WebP preview: \(previewPath)")
                let previewURL = try XCTUnwrap(storage.resolveIconURL(imagePath: previewPath, isImported: false), "Missing preview file: \(icon.id)")
                XCTAssertNotNil(ThumbnailCache.loadDownsampledImage(from: previewURL, maxPixelSize: 256), "Failed preview decode: \(icon.id)")
            }
        }

        let sample = try XCTUnwrap(icons.first(where: { $0.id == "minimal-slate" }))
        let sampleURL = try XCTUnwrap(storage.resolveIconURL(imagePath: sample.imagePath, isImported: false))
        let loaded = try XCTUnwrap(processor.loadFullImage(from: sampleURL))
        let rep = try XCTUnwrap(loaded.representations.first)
        XCTAssertEqual(rep.pixelsWide, 1024)
        XCTAssertEqual(rep.pixelsHigh, 1024)

        let folderURL = tempRoot.appendingPathComponent("WebPTarget", isDirectory: true)
        try FileManager.default.createDirectory(at: folderURL, withIntermediateDirectories: true)
        let iconManager = IconManager(imageProcessor: processor)
        _ = try iconManager.applyIcon(from: sampleURL, to: folderURL, backupsDirectory: storage.backupsURL)
        XCTAssertTrue(iconManager.hasCustomIcon(at: folderURL))
    }

    func testUpdateVersionComparison() {
        XCTAssertTrue(UpdateManager.isNewerVersion("1.1.0", than: "1.0.0"))
        XCTAssertTrue(UpdateManager.isNewerVersion("1.0.1", than: "1.0.0"))
        XCTAssertFalse(UpdateManager.isNewerVersion("1.0.0", than: "1.0.0"))
        XCTAssertFalse(UpdateManager.isNewerVersion("0.9.9", than: "1.0.0"))
    }

    func testCustomImageComposerRendersAllModes() throws {
        let processor = ImageProcessor()
        let srcURL = tempRoot.appendingPathComponent("art.png")
        let outDir = tempRoot.appendingPathComponent("Composed", isDirectory: true)
        try makeTestPNG(at: srcURL, color: .systemPink, size: 400)

        for mode in CustomImageFitMode.allCases {
            var cfg = CustomImageEditConfig()
            cfg.mode = mode
            cfg.offsetX = 0.08
            cfg.offsetY = -0.05
            cfg.scale = 1.2
            cfg.rotationDegrees = 12
            let saved = try processor.renderCustomComposition(
                sourceURL: srcURL,
                config: cfg,
                outputDirectory: outDir,
                preferredName: "Custom-\(mode.rawValue)"
            )
            XCTAssertTrue(FileManager.default.fileExists(atPath: saved.savedURL.path))
            XCTAssertEqual(saved.displayName, "Custom-\(mode.rawValue)")
            let img = try XCTUnwrap(NSImage(contentsOf: saved.savedURL))
            XCTAssertEqual(Int(img.size.width), 1024)
            XCTAssertEqual(Int(img.size.height), 1024)
        }
    }

    func testCustomIconRendererGeneratesAllTypesAndPersistsSubtypes() throws {
        let outDir = tempRoot.appendingPathComponent("CustomTypes", isDirectory: true)
        let container = try makeInMemoryContainer()
        let storage = StoragePaths(rootURL: tempRoot.appendingPathComponent("AppSupportCustom", isDirectory: true))
        let repo = FolderRepository(modelContext: container.mainContext, storagePaths: storage)

        let kinds: [(CustomIconKind, CustomTextureStyle)] = [
            (.symbol, .smooth),
            (.emoji, .leather),
            (.monogram, .denim),
            (.color, .carbon),
        ]
        for (kind, tex) in kinds {
            var spec = CustomFolderSpec()
            spec.kind = kind
            spec.texture = tex
            spec.emojiText = "🚀"
            spec.monogramText = "MEDIA"
            let saved = try CustomIconRenderer.saveCustomFolderPNG(
                spec: spec,
                outputDirectory: outDir,
                preferredName: "Test \(kind.rawValue)"
            )
            XCTAssertTrue(FileManager.default.fileExists(atPath: saved.savedURL.path))
            let icon = repo.addCustomIcon(name: saved.displayName, subtype: kind.rawValue, savedURL: saved.savedURL)
            XCTAssertEqual(icon.category, "Custom")
            XCTAssertEqual(icon.customSubtype, kind.rawValue)
            XCTAssertTrue(icon.isImported)
        }

        let all = repo.fetchIcons()
        XCTAssertEqual(all.count, 4)

        let copy = try XCTUnwrap(repo.duplicateCustomIcon(all[0]))
        XCTAssertEqual(copy.category, "Custom")
        XCTAssertTrue(copy.name.hasSuffix("Copy"))
        XCTAssertEqual(repo.fetchIcons().count, 5)
    }

    // MARK: - Appearance Switching

    func testAppearanceManagerResetsToSystemFromLightAndDark() throws {
        struct ColorSchemeProbe: View {
            @Environment(\.colorScheme) private var colorScheme
            let onUpdate: (ColorScheme) -> Void

            var body: some View {
                Color.clear
                    .frame(width: 40, height: 40)
                    .onAppear { onUpdate(colorScheme) }
                    .onChange(of: colorScheme) { _, newValue in onUpdate(newValue) }
            }
        }

        let suiteName = "com.foldermint.tests.appearance.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let previousAppearance = NSApp.appearance
        defer { NSApp.appearance = previousAppearance }

        NSApp.appearance = nil
        let systemMatch = NSApp.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua])
        let expectedSystemScheme: ColorScheme = systemMatch == .darkAqua ? .dark : .light

        var observedScheme: ColorScheme?
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 80, height: 80),
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        window.isReleasedWhenClosed = false
        defer { window.close() }
        window.contentView = NSHostingView(rootView: ColorSchemeProbe { observedScheme = $0 })
        window.orderFront(nil)

        func pumpRunLoop() {
            for _ in 0..<5 {
                RunLoop.main.run(until: Date().addingTimeInterval(0.03))
            }
        }

        let manager = AppearanceManager(defaults: defaults)
        XCTAssertEqual(manager.appearance, .system)
        manager.applyToApplication()
        pumpRunLoop()
        XCTAssertNil(NSApp.appearance)
        XCTAssertNil(window.appearance)
        XCTAssertEqual(observedScheme, expectedSystemScheme)

        // Light -> System
        manager.appearance = .light
        pumpRunLoop()
        XCTAssertEqual(defaults.string(forKey: DefaultsKey.appearance), AppAppearance.light.rawValue)
        XCTAssertEqual(NSApp.appearance?.name, .aqua)
        XCTAssertNil(window.appearance)
        XCTAssertEqual(observedScheme, .light)

        manager.appearance = .system
        pumpRunLoop()
        XCTAssertEqual(defaults.string(forKey: DefaultsKey.appearance), AppAppearance.system.rawValue)
        XCTAssertNil(NSApp.appearance)
        XCTAssertNil(window.appearance)
        XCTAssertEqual(window.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]), systemMatch)
        XCTAssertEqual(observedScheme, expectedSystemScheme)

        // Dark -> System
        manager.appearance = .dark
        pumpRunLoop()
        XCTAssertEqual(defaults.string(forKey: DefaultsKey.appearance), AppAppearance.dark.rawValue)
        XCTAssertEqual(NSApp.appearance?.name, .darkAqua)
        XCTAssertNil(window.appearance)
        XCTAssertEqual(observedScheme, .dark)

        manager.appearance = .system
        pumpRunLoop()
        XCTAssertEqual(defaults.string(forKey: DefaultsKey.appearance), AppAppearance.system.rawValue)
        XCTAssertNil(NSApp.appearance)
        XCTAssertNil(window.appearance)
        XCTAssertEqual(window.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]), systemMatch)
        XCTAssertEqual(observedScheme, expectedSystemScheme)
    }
}
